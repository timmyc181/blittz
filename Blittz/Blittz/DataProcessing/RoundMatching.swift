import Foundation
import SwiftData

@MainActor
enum RoundMatching {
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

    static func generate(for submitted: SubmittedRound, in context: ModelContext) throws -> String? {
        let round = submitted.round
        guard round.matches.isEmpty else { return nil }
        let people = try context.fetch(FetchDescriptor<Person>(sortBy: [SortDescriptor(\Person.name)]))
        try submitted.validate(roster: people)
        let bigs = people.filter { $0.role.lowercased() == "big" }
        let littles = people.filter { $0.role.lowercased() == "little" }
        guard !bigs.isEmpty && !littles.isEmpty else {
            return "Add at least one Big and one Little before making matches."
        }
        let weights = MatchWeights.load()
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
                                         requests: submitted.ranks(big: bigs[big], little: littles[little]), weights: weights)
            }
        }
        let pairs = RoundAssignment.matches(scores: scores)
        guard pairs.count == min(bigs.count, littles.count) else {
            return "Only \(pairs.count) of \(min(bigs.count, littles.count)) pairs are possible under the class-year and repeat-pair rules. No matches were saved."
        }

        let previousWeights = round.scoringWeights
        var inserted: [Match] = []
        do {
            for pair in pairs {
                // The assignment only returns eligible pairs.
                let ranks = submitted.ranks(big: bigs[pair.big], little: littles[pair.little])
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
        let matched = Set(inserted.flatMap { [$0.big.persistentModelID, $0.little.persistentModelID] })
        let unmatched = (bigs + littles).filter { !matched.contains($0.persistentModelID) }.map(\.name)
        return unmatched.isEmpty ? nil : "Unmatched this round: " + unmatched.joined(separator: ", ")
    }

    static func swap(_ first: Match, _ second: Match, at slot: ReferenceWritableKeyPath<Match, Person>,
                     in context: ModelContext) throws {
        guard first.round == second.round else { throw SwapError.ineligible }
        let submitted = try SubmittedRound(first.round, roster: context.fetch(FetchDescriptor<Person>()))
        let history = try partners(outside: first.round, in: context)
        let weights = first.round.matchWeights
        let swappingBigs = slot == \Match.big
        func newScore(big: Person, little: Person) throws -> MatchScoreBreakdown {
            guard history[big.persistentModelID]?.contains(little.persistentModelID) != true,
                  let score = PairScoring.breakdown(big: profile(big), little: profile(little), requests: submitted.ranks(big: big, little: little), weights: weights) else {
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
        let firstRanks = submitted.ranks(big: first.big, little: first.little)
        let secondRanks = submitted.ranks(big: second.big, little: second.little)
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
