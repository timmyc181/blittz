import Foundation
import SwiftData

struct RequestSubmission: Decodable {
    let name: String
    let choices: [String]
}

struct RequestDataError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

/// A matching input can only be constructed from this round's saved submissions.
struct SubmittedRound {
    let round: Round
    private let ballots: RequestBallots

    init(_ round: Round, roster: [Person]) throws {
        self.round = round
        ballots = try round.loadRequestBallots()
        try ballots.validate(roster: roster)
    }

    @MainActor func validate(roster: [Person]) throws {
        try ballots.validate(roster: roster)
    }

    func ranks(big: Person, little: Person) -> RequestRanks {
        RequestRanks(big: ballots.rank(from: big, for: little), little: ballots.rank(from: little, for: big))
    }
}

nonisolated struct RequestBallots: Codable, Sendable {
    private var votes: [String: [String: Int]] = [:]
    var count: Int { votes.count }
    var respondents: Set<String> { Set(votes.keys) }

    @MainActor init(submissions: [RequestSubmission], roster: [Person]) throws {
        guard !submissions.isEmpty else { throw RequestDataError("This round has no submissions yet.") }
        let groups = Dictionary(grouping: roster.filter(\.isRoundParticipant), by: { $0.requestLabel })
        func person(_ label: String) throws -> Person {
            guard let group = groups[label], group.count == 1, let person = group.first else {
                throw RequestDataError("Check the roster entry for “\(label)”, then import again.")
            }
            return person
        }

        // Responses arrive oldest first. Only the latest ballot per respondent counts.
        let latest = Dictionary(submissions.map { ($0.name, $0) }, uniquingKeysWith: { _, last in last })
        for submission in latest.values {
            let respondent = try person(submission.name)
            guard submission.choices.count == 3 else { throw RequestDataError("Expected three choice fields per response.") }
            var ranks: [String: Int] = [:]
            for (index, label) in submission.choices.enumerated() where !label.isEmpty {
                let target = try person(label)
                guard target.role.lowercased() != respondent.role.lowercased(),
                      ranks[target.requestLabel] == nil else {
                    throw RequestDataError("\(respondent.name) must choose distinct people in the opposite role. Correct the submission and import again.")
                }
                ranks[target.requestLabel] = index + 1
            }
            votes[respondent.requestLabel] = ranks
        }
        try validate(roster: roster)
    }

    @MainActor func validate(roster: [Person]) throws {
        let participants = roster.filter(\.isRoundParticipant)
        guard Set(participants.map(\.requestLabel)).count == participants.count else {
            throw RequestDataError("Roster names must be unique within each role.")
        }
        let missing = participants.filter { votes[$0.requestLabel] == nil }
        guard missing.isEmpty else {
            throw RequestDataError("Still waiting for " + missing.map(\.name).sorted().joined(separator: ", ") + ".")
        }
        guard !participants.isEmpty, votes.count == participants.count else {
            throw RequestDataError("The roster has changed. Check the round submissions and import again.")
        }
    }

    func rankedChoices(for respondent: String) -> [(label: String, rank: Int)]? {
        votes[respondent]?.sorted { $0.value < $1.value }.map { ($0.key, $0.value) }
    }

    @MainActor func rank(from person: Person, for partner: Person) -> Int {
        votes[person.requestLabel]?[partner.requestLabel] ?? 0
    }
}

extension Person {
    var isRoundParticipant: Bool { ["big", "little"].contains(role.lowercased()) }
    var requestLabel: String { "\(name) (\(role))" }
}
