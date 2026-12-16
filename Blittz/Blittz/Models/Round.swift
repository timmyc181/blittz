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

    // Progress and eligibility must describe the same read, even if a coordinator deleted a row.
    @MainActor @discardableResult
    func recordResponses(_ responses: [RequestSubmission], roster: [Person],
                         in context: ModelContext) throws -> Result<RequestBallots, Error> {
        let validation = Result { try RequestBallots(submissions: responses, roster: roster) }
        let ballots = try? validation.get()
        let data = try ballots.map { try JSONEncoder().encode($0) }
        let previousRespondents = importedRespondents
        let previousRequests = submittedRequests
        importedRespondents = Set(responses.map(\.name)).sorted()
        submittedRequests = data
        do { try context.save() } catch {
            importedRespondents = previousRespondents
            submittedRequests = previousRequests
            throw error
        }
        return validation
    }

    func loadRequestBallots() throws -> RequestBallots {
        guard let submittedRequests else {
            throw RequestDataError("Import this round’s submitted requests before making matches.")
        }
        let ballots = try JSONDecoder().decode(RequestBallots.self, from: submittedRequests)
        guard ballots.count > 0 else { throw RequestDataError("This round has no submissions yet.") }
        return ballots
    }

    var requestCreationKey: UUID?
    var requestFormID: String?
    var requestSheetID: String?
    var requestFormURL: URL?
    @Attribute(originalName: "weekNumber")
    var roundNumber: Int

    var isInitial: Bool { roundNumber == 0 }
    var displayTitle: String { isInitial ? "Initial Matches" : "Round \(roundNumber)" }

    @Relationship(deleteRule: .cascade, inverse: \Match.round)
    var matches: [Match] = []

    init(roundNumber: Int) {
        self.roundNumber = roundNumber
    }
}
