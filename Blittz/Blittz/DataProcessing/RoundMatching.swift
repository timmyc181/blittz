import Foundation
import SwiftData

@MainActor
enum RoundMatching {
    private static let noRequests = RequestRanks(big: 0, little: 0)

    private static func profile(_ person: Person) -> MatchingProfile {
        MatchingProfile(year: person.year, major: person.major, hometown: person.hometown,
                        interests: person.interests, activities: person.extracurriculars,
                        personality: person.personalityTraits, desired: person.desiredTraits)
    }

    // Older matches saved only a total. Show a reconstruction only if it reproduces that score.
    static func breakdown(for match: Match) -> MatchScoreBreakdown? {
        if let saved = match.scoreBreakdown { return saved }
        let ranks = RequestRanks(big: match.bigRank, little: match.littleRank)
        let result = PairScoring.breakdown(big: profile(match.big), little: profile(match.little),
                                           requests: ranks, weights: match.round.matchWeights)
        return result?.total == match.score ? result : nil
    }

    // Include all other saved rounds so filling an earlier empty round cannot create a repeat.
    private static func partners(outside round: Round, in context: ModelContext) throws
        -> [PersistentIdentifier: Set<PersistentIdentifier>] {
        var result: [PersistentIdentifier: Set<PersistentIdentifier>] = [:]
        for match in try context.fetch(FetchDescriptor<Match>()) where match.round != round {
            let big = match.big.persistentModelID
            let little = match.little.persistentModelID
            result[big, default: []].insert(little)
            result[little, default: []].insert(big)
        }
        return result
    }

    // Older installs can have a weekly form open before any matches have been made.
    static func prepareInitialRound(in context: ModelContext) throws -> Round? {
        let rounds = try context.fetch(FetchDescriptor<Round>())
        guard !rounds.contains(where: \.isInitial), rounds.allSatisfy({ $0.matches.isEmpty }) else { return nil }

        let initial = Round(roundNumber: 0)
        context.insert(initial)
        do {
            try context.save()
            return initial
        } catch {
            context.delete(initial)
            throw error
        }
    }

    static func generateInitial(for round: Round, in context: ModelContext) throws -> String? {
        guard round.isInitial else {
            throw RequestDataError("Import this round’s submitted requests before making matches.")
        }
        return try generate(for: round, submitted: nil, in: context)
    }

    static func generate(for submitted: SubmittedRound, in context: ModelContext) throws -> String? {
        if submitted.round.isInitial { return try generateInitial(for: submitted.round, in: context) }
        return try generate(for: submitted.round, submitted: submitted, in: context)
    }

    private static func generate(for round: Round, submitted: SubmittedRound?,
                                 in context: ModelContext) throws -> String? {
        guard round.matches.isEmpty else { return nil }
        let people = try context.fetch(FetchDescriptor<Person>(sortBy: [SortDescriptor(\Person.name)]))
        try submitted?.validate(roster: people)
        let bigs = people.filter { $0.role.lowercased() == "big" }
        let littles = people.filter { $0.role.lowercased() == "little" }
        guard !bigs.isEmpty && !littles.isEmpty else {
            return "Add at least one Big and one Little before making matches."
        }
        let smallerCount = min(bigs.count, littles.count)
        let largerCount = max(bigs.count, littles.count)
        guard largerCount - smallerCount <= smallerCount else {
            return "A complete round needs between one and two partners per person on the smaller side. The current roster has \(bigs.count) Bigs and \(littles.count) Littles."
        }
        var weights = MatchWeights.load()
        if submitted == nil { weights[.requests] = 0 }
        let bigProfiles = bigs.map(profile)
        let littleProfiles = littles.map(profile)
        let unknownYears = zip(bigs + littles, bigProfiles + littleProfiles)
            .filter { $0.1.year == nil }.map { $0.0.name }
        guard unknownYears.isEmpty else {
            return "Check the class year for " + unknownYears.joined(separator: ", ") + "."
        }
        let history = try partners(outside: round, in: context)
        let scores: [[Double?]] = bigs.indices.map { big in
            littles.indices.map { little in
                if history[bigs[big].persistentModelID]?.contains(littles[little].persistentModelID) == true {
                    return nil
                }
                return PairScoring.score(big: bigProfiles[big], little: littleProfiles[little],
                                         requests: submitted?.ranks(big: bigs[big], little: littles[little]) ?? noRequests, weights: weights)
            }
        }
        let pairs: [(big: Int, little: Int)]
        if bigs.count == littles.count {
            pairs = RoundAssignment.matches(scores: scores)
            guard pairs.count == bigs.count else {
                return "Only \(pairs.count) of \(bigs.count) pairs are possible under the class-year and repeat-pair rules. No matches were saved."
            }
        } else {
            guard let complete = UnevenRoundAssignment.matches(scores: scores) else {
                return "No complete round is possible under the class-year and repeat-pair rules. Check the roster and previous rounds."
            }
            pairs = complete
        }

        let previousWeights = round.scoringWeights
        var inserted: [Match] = []
        do {
            for pair in pairs {
                // The assignment only returns eligible pairs.
                let ranks = submitted?.ranks(big: bigs[pair.big], little: littles[pair.little]) ?? noRequests
                let breakdown = PairScoring.breakdown(big: bigProfiles[pair.big], little: littleProfiles[pair.little],
                                                      requests: ranks, weights: weights)!
                let match = Match(big: bigs[pair.big], little: littles[pair.little],
                                  breakdown: breakdown, bigRank: ranks.big, littleRank: ranks.little, round: round)
                context.insert(match)
                inserted.append(match)
            }
            round.scoringWeights = weights.values
            round.matches = inserted
            try context.save()
        } catch {
            round.scoringWeights = previousWeights
            round.matches = []
            for match in inserted { context.delete(match) }
            throw error
        }
        return nil
    }

    static func swap(_ first: Match, _ second: Match, at slot: ReferenceWritableKeyPath<Match, Person>,
                     in context: ModelContext) throws {
        guard first.round == second.round else { throw SwapError.ineligible }
        if first[keyPath: slot] == second[keyPath: slot] { return }
        let round = first.round
        let weights = round.matchWeights
        let submitted: SubmittedRound? = round.isInitial
            ? nil
            : try SubmittedRound(round, roster: context.fetch(FetchDescriptor<Person>()))
        let history = try partners(outside: round, in: context)
        let otherMatches = round.matches.filter { $0 !== first && $0 !== second }
        let swappingBigs = slot == \Match.big
        func ranks(big: Person, little: Person) -> RequestRanks {
            submitted?.ranks(big: big, little: little) ?? noRequests
        }
        func newScore(big: Person, little: Person) throws -> MatchScoreBreakdown {
            guard history[big.persistentModelID]?.contains(little.persistentModelID) != true,
                  !otherMatches.contains(where: { $0.big == big && $0.little == little }),
                  let score = PairScoring.breakdown(big: profile(big), little: profile(little), requests: ranks(big: big, little: little), weights: weights) else {
                throw SwapError.ineligible
            }
            return score
        }
        let big = swappingBigs ? second.big : first.big
        let little = swappingBigs ? first.little : second.little
        let firstScore = try newScore(big: big, little: little)
        let secondScore = try newScore(big: swappingBigs ? first.big : second.big,
                                       little: swappingBigs ? second.little : first.little)
        let original = (first[keyPath: slot], second[keyPath: slot], first.score, second.score)
        let originalBreakdowns = (first.scoreBreakdown, second.scoreBreakdown)
        first[keyPath: slot] = original.1
        second[keyPath: slot] = original.0
        let originalRanks = (first.bigRank, first.littleRank, second.bigRank, second.littleRank)
        let firstRanks = ranks(big: first.big, little: first.little)
        let secondRanks = ranks(big: second.big, little: second.little)
        (first.bigRank, first.littleRank) = (firstRanks.big, firstRanks.little)
        (second.bigRank, second.littleRank) = (secondRanks.big, secondRanks.little)
        (first.scoreBreakdown, second.scoreBreakdown) = (firstScore, secondScore)
        (first.score, second.score) = (firstScore.total, secondScore.total)
        do {
            try context.save()
        } catch {
            (first.scoreBreakdown, second.scoreBreakdown) = originalBreakdowns
            (first.bigRank, first.littleRank, second.bigRank, second.littleRank) = originalRanks
            (first[keyPath: slot], second[keyPath: slot], first.score, second.score) = original
            throw error
        }
    }

    private enum SwapError: LocalizedError {
        case ineligible
        var errorDescription: String? { "This swap would repeat a pairing or create an ineligible class-year pairing." }
    }
}
