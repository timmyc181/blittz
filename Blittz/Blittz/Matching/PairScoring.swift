import Foundation

/// A snapshot of the intake answers used by the matcher.
struct MatchingProfile {
    let year: Int?
    let major: String
    let hometown: String
    let interests: Set<String>
    let activities: Set<String>
    let personality: Set<String>
    let desired: Set<String>

    init(year: String, major: String, hometown: String, interests: String, activities: String,
         personality: [String], desired: [String]) {
        let years = ["freshman": 1, "sophomore": 2, "junior": 3, "senior": 4]
        self.year = years[year.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()]
        self.major = major
        self.hometown = hometown
        self.interests = Self.tags(interests.components(separatedBy: ","))
        self.activities = Self.tags(activities.components(separatedBy: ","))
        self.personality = Self.tags(personality)
        self.desired = Self.tags(desired)
    }

    private static func tags(_ answers: [String]) -> Set<String> {
        Set(answers.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })
    }
}

enum MatchWeight: String, CaseIterable {
    case requests = "Round requests"
    case personality = "Personality"
    case year = "Class year"
    case interests = "Interests"
    case activities = "Activities"
    case major = "Major"
    case hometown = "Hometown"

    var defaultPoints: Double {
        switch self {
        case .requests: 25
        case .personality: 20
        case .year, .interests, .activities: 15
        case .major, .hometown: 5
        }
    }
}

struct MatchWeights {
    static let range: ClosedRange<Double> = 0...100
    private static let settingsKey = "matching.categoryWeights"
    private(set) var values: [String: Double]

    init(values: [String: Double] = [:]) {
        self.values = Dictionary(uniqueKeysWithValues: MatchWeight.allCases.map { category in
            let points = values[category.rawValue] ?? category.defaultPoints
            return (category.rawValue, min(max(points, Self.range.lowerBound), Self.range.upperBound))
        })
    }

    static func load() -> Self {
        Self(values: UserDefaults.standard.dictionary(forKey: settingsKey) as? [String: Double] ?? [:])
    }

    func save() { UserDefaults.standard.set(values, forKey: Self.settingsKey) }

    subscript(category: MatchWeight) -> Double {
        get { values[category.rawValue] ?? category.defaultPoints }
        set { values[category.rawValue] = min(max(newValue, Self.range.lowerBound), Self.range.upperBound) }
    }

    var total: Double { values.values.reduce(0, +) }
}

struct RequestRanks {
    let big: Int
    let little: Int

    var fraction: Double {
        if big > 0 && little > 0 { return 1 }
        return big > 0 || little > 0 ? 0.4 : 0
    }
}

enum PairScoring {
    /// A nil score excludes the pair from assignment.
    static func score(big: MatchingProfile, little: MatchingProfile,
                      requests: RequestRanks, weights: MatchWeights) -> Double? {
        guard let bigYear = big.year, let littleYear = little.year else { return nil }
        var points: Double
        switch bigYear - littleYear {
        case 0: points = weights[.year] * 0.3
        case 1: points = weights[.year]
        case 2: points = weights[.year] * 0.6
        default: return nil
        }
        let personality = overlap(big.desired, little.personality, weight: weights[.personality] / 2)
            + overlap(little.desired, big.personality, weight: weights[.personality] / 2)
        points += personality
        points += overlap(big.interests, little.interests, weight: weights[.interests])
        points += overlap(big.activities, little.activities, weight: weights[.activities])
        if !big.major.isEmpty && big.major == little.major { points += weights[.major] }
        if !big.hometown.isEmpty && big.hometown == little.hometown { points += weights[.hometown] }
        points += requests.fraction * weights[.requests]
        return (points * 100).rounded(.toNearestOrEven) / 100
    }

    private static func overlap(_ desired: Set<String>, _ actual: Set<String>, weight: Double) -> Double {
        guard !desired.isEmpty else { return 0 }
        return Double(desired.intersection(actual).count) / Double(desired.count) * weight
    }
}
