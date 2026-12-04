import SwiftData

@Model
final class Match {
    var big: Person
    var little: Person
    var score: Double
    var bigRank: Int
    var littleRank: Int
    @Relationship(originalName: "week")
    var round: Round

    init(big: Person, little: Person, score: Double, bigRank: Int, littleRank: Int, round: Round) {
        self.big = big
        self.little = little
        self.score = score
        self.bigRank = bigRank
        self.littleRank = littleRank
        self.round = round
    }
}
