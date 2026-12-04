import SwiftData

@Model
final class Match {
    var big: Person
    var little: Person
    var score: Double
    var scoreBreakdown: MatchScoreBreakdown?
    var bigRank: Int
    var littleRank: Int
    @Relationship(originalName: "week")
    var round: Round

    init(big: Person, little: Person, breakdown: MatchScoreBreakdown, bigRank: Int, littleRank: Int, round: Round) {
        self.big = big
        self.little = little
        self.score = breakdown.total
        self.scoreBreakdown = breakdown
        self.bigRank = bigRank
        self.littleRank = littleRank
        self.round = round
    }
}
