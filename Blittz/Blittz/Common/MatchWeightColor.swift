import SwiftUI

extension MatchWeight {
    var color: Color {
        switch self {
        case .requests: Color(red: 1, green: 0.46, blue: 0.57)
        case .personality: Color(red: 1, green: 0.65, blue: 0.36)
        case .year: Color(red: 1, green: 0.84, blue: 0.32)
        case .interests: Color(red: 0.65, green: 0.91, blue: 0.40)
        case .activities: Color(red: 0.27, green: 0.85, blue: 0.74)
        case .major: Color(red: 0.40, green: 0.74, blue: 1)
        case .hometown: Color(red: 0.76, green: 0.60, blue: 1)
        }
    }
}
