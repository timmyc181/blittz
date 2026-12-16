import SwiftData

enum RoundReset {
    @MainActor
    static func reset(in context: ModelContext) throws -> PersistentIdentifier {
        let firstRound = Round(roundNumber: 0)
        try context.transaction {
            for round in try context.fetch(FetchDescriptor<Round>()) {
                context.delete(round) // Cascades to its matches.
            }
            context.insert(firstRound)
        }
        return firstRound.persistentModelID
    }
}
