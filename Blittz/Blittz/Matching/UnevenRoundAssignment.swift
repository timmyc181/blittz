/// Complete assignment for unequal rosters. Scores are indexed by Big, then Little.
/// Nil scores represent class-year exclusions and previous introductions.
enum UnevenRoundAssignment {
    static func matches(scores: [[Double?]]) -> [(big: Int, little: Int)]? {
        guard let littleCount = scores.first?.count, littleCount > 0,
              scores.count != littleCount else { return nil }
        precondition(scores.allSatisfy { $0.count == littleCount })

        let bigsAreLarger = scores.count > littleCount
        let smallerCount = min(scores.count, littleCount)
        let largerCount = max(scores.count, littleCount)
        guard largerCount - smallerCount <= smallerCount else { return nil }

        let levels = Array(Set(scores.flatMap { $0.compactMap { $0 } })).sorted()
        let realRows = (0..<largerCount).map { larger in
            (0..<smallerCount).map { smaller in
                bigsAreLarger ? scores[larger][smaller] : scores[smaller][larger]
            }
        }

        // Each smaller-side person gets a required slot and an optional slot.
        // Dummy rows can fill only optional slots. A full assignment therefore
        // covers everyone on both sides, with at most two partners per person.
        let dummyRow = Array<Double?>(repeating: nil, count: smallerCount)
            + Array<Double?>(repeating: 0, count: smallerCount)
        let dummyRows = Array(repeating: dummyRow, count: 2 * smallerCount - largerCount)

        var best: [(big: Int, little: Int)]?
        var low = 0
        var high = levels.count
        // Find the highest feasible minimum real score. The Hungarian solver
        // also maximizes the total within each feasible score threshold.
        while low < high {
            let mid = low + (high - low) / 2
            let minimum = levels[mid]
            let expandedScores = realRows.map { row in
                let eligible = row.map { score in score.flatMap { $0 >= minimum ? $0 : nil } }
                return eligible + eligible
            } + dummyRows
            let allocation = RoundAssignment.matches(scores: expandedScores)
            if allocation.count == expandedScores.count {
                best = allocation.compactMap { entry in
                    guard entry.big < largerCount else { return nil }
                    let smaller = entry.little % smallerCount
                    return bigsAreLarger ? (entry.big, smaller) : (smaller, entry.big)
                }
                low = mid + 1
            } else {
                high = mid
            }
        }
        return best
    }
}
