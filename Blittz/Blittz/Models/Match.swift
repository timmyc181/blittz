import SwiftData

@Model
final class Match {
    var big: Person
    var little: Person
    var score: Int
    var bigRank: Int
    var littleRank: Int
    var week: Week

    init(big: Person, little: Person, score: Int, bigRank: Int, littleRank: Int, week: Week) {
        self.big = big
        self.little = little
        self.score = score
        self.bigRank = bigRank
        self.littleRank = littleRank
        self.week = week
    }
}
