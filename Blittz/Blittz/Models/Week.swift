import SwiftData

@Model
final class Week {
    var weekNumber: Int

    @Relationship(deleteRule: .cascade, inverse: \Match.week)
    var matches: [Match] = []

    init(weekNumber: Int) {
        self.weekNumber = weekNumber
    }
}
