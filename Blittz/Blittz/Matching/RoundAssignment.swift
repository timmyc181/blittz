/// Maximum-cardinality, maximum-score assignment for a rectangular Big × Little matrix.
/// Each returned index refers to the roster order supplied by the caller.
enum RoundAssignment {
    static func matches(scores: [[Double?]]) -> [(big: Int, little: Int)] {
        guard let littleCount = scores.first?.count, littleCount > 0 else { return [] }
        precondition(scores.allSatisfy { $0.count == littleCount })
        let transpose = scores.count > littleCount
        let rowCount = min(scores.count, littleCount)
        let columnCount = max(scores.count, littleCount)
        // One forbidden edge must cost more than every possible score gain combined.
        let highestScore = scores.compactMap { row in row.compactMap { $0 }.max() }.max() ?? 0
        let forbiddenCost = rowCount * Int((highestScore * 100).rounded()) + 1
        func cost(_ row: Int, _ column: Int) -> Int {
            let score = transpose ? scores[column][row] : scores[row][column]
            return score.map { -Int(($0 * 100).rounded()) } ?? forbiddenCost
        }

        // Rectangular Hungarian algorithm. Column zero starts each augmenting path.
        var rowPotential = Array(repeating: 0, count: rowCount + 1)
        var columnPotential = Array(repeating: 0, count: columnCount + 1)
        var assignedRow = Array(repeating: 0, count: columnCount + 1)
        for row in 1...rowCount {
            assignedRow[0] = row
            var current = 0
            var slack = Array(repeating: Int.max, count: columnCount + 1)
            var predecessor = Array(repeating: 0, count: columnCount + 1)
            var visited = Array(repeating: false, count: columnCount + 1)
            repeat {
                visited[current] = true
                let activeRow = assignedRow[current]
                var delta = Int.max
                var next = 0
                for column in 1...columnCount where !visited[column] {
                    let reduced = cost(activeRow - 1, column - 1) - rowPotential[activeRow] - columnPotential[column]
                    if reduced < slack[column] {
                        slack[column] = reduced
                        predecessor[column] = current
                    }
                    if slack[column] < delta {
                        delta = slack[column]
                        next = column
                    }
                }
                for column in 0...columnCount {
                    if visited[column] {
                        rowPotential[assignedRow[column]] += delta
                        columnPotential[column] -= delta
                    } else {
                        slack[column] -= delta
                    }
                }
                current = next
            } while assignedRow[current] != 0

            repeat {
                let previous = predecessor[current]
                assignedRow[current] = assignedRow[previous]
                current = previous
            } while current != 0
        }
        return (1...columnCount).compactMap { column in
            let row = assignedRow[column]
            guard row != 0 else { return nil }
            let pair = transpose ? (column - 1, row - 1) : (row - 1, column - 1)
            return scores[pair.0][pair.1] == nil ? nil : pair
        }
    }
}
