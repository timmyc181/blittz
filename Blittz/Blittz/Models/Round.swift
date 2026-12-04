import Foundation
import SwiftData

// Keep the original SwiftData entity identity for existing stores.
typealias Round = Week

@Model
final class Week {
    var scoringWeights: [String: Double]?
    var matchWeights: MatchWeights { MatchWeights(values: scoringWeights ?? [:]) }

    private var submittedRequests: Data?
    private var importedRespondents: [String]?

    func responseProgress(for roster: [Person]) -> (pending: [Person], completed: [Person]) {
        let participants = roster.filter(\.isRoundParticipant)
        let respondents = importedRespondents.map(Set.init) ?? (try? loadRequestBallots().respondents) ?? []
        let groups = Dictionary(grouping: participants, by: \.requestLabel)
        func hasResponded(_ person: Person) -> Bool {
            respondents.contains(person.requestLabel) && groups[person.requestLabel]?.count == 1
        }
        return (participants.filter { !hasResponded($0) }, participants.filter(hasResponded))
    }

    func recordResponses(_ responses: [RequestSubmission], in context: ModelContext) throws {
        let previous = importedRespondents
        importedRespondents = Set(responses.map(\.name)).sorted()
        do { try context.save() } catch {
            importedRespondents = previous
            throw error
        }
    }

    var hasSubmittedRequests: Bool { submittedRequests != nil }

    func loadRequestBallots() throws -> RequestBallots {
        guard let submittedRequests else {
            throw RequestDataError("Import this round’s submitted requests before making matches.")
        }
        let ballots = try JSONDecoder().decode(RequestBallots.self, from: submittedRequests)
        guard ballots.count > 0 else { throw RequestDataError("This round has no submissions yet.") }
        return ballots
    }

    func saveRequestBallots(_ ballots: RequestBallots, in context: ModelContext) throws {
        let previous = submittedRequests
        submittedRequests = try JSONEncoder().encode(ballots)
        do { try context.save() } catch {
            submittedRequests = previous
            throw error
        }
    }

    var requestCreationKey: UUID?
    var requestFormID: String?
    var requestSheetID: String?
    var requestFormURL: URL?
    @Attribute(originalName: "weekNumber")
    var roundNumber: Int

    @Relationship(deleteRule: .cascade, inverse: \Match.round)
    var matches: [Match] = []

    init(roundNumber: Int) {
        self.roundNumber = roundNumber
    }
}
