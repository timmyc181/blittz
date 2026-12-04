import SwiftUI

struct MatchScoreCard: View {
    let score: Double
    let maximum: Double
    let breakdown: MatchScoreBreakdown?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    title
                    Spacer(minLength: 12)
                    total
                }
                VStack(alignment: .leading, spacing: 2) {
                    title
                    total
                }
            }
            .accessibilityElement(children: .combine)

            if let breakdown {
                bar(breakdown)
            }
        }
    }

    private var title: some View {
        Text("Match score").font(.headline)
    }

    private var total: some View {
        Text("\(score, format: .number.precision(.fractionLength(0...2))) of \(maximum.formatted())")
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }

    private func bar(_ breakdown: MatchScoreBreakdown) -> some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                if maximum > 0 {
                    ForEach(MatchWeight.allCases, id: \.self) { category in
                        let width = geometry.size.width * breakdown[category] / maximum
                        if width > 0 {
                            category.color
                                .frame(width: width)
                                .overlay(alignment: .trailing) {
                                    if width > 2 {
                                        Rectangle()
                                            .fill(Color(uiColor: .secondarySystemGroupedBackground))
                                            .frame(width: 1)
                                    }
                                }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Color(uiColor: .quaternarySystemFill))
            .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }
}

struct MatchCategoriesSection: View {
    let weights: MatchWeights
    let breakdown: MatchScoreBreakdown?
    let isEstimated: Bool

    var body: some View {
        Section {
            ForEach(MatchWeight.allCases, id: \.self) { category in
                LabeledContent {
                    if let breakdown {
                        let earned = breakdown[category].formatted(.number.precision(.fractionLength(0...2)))
                        let possible = weights[category].formatted()
                        Text("\(earned)/\(possible)")
                            .monospacedDigit()
                            .accessibilityLabel("\(earned) of \(possible) points")
                    } else {
                        Text("—").accessibilityLabel("Unavailable")
                    }
                } label: {
                    Label {
                        Text(category.rawValue)
                    } icon: {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(category.color)
                            .frame(width: 20, height: 20)
                            .accessibilityHidden(true)
                    }
                }
            }
        } header: {
            Text("Categories")
        } footer: {
            if isEstimated {
                Text("Category scores estimated from current profiles.")
            } else if breakdown == nil {
                Text("Category scores are unavailable for this saved match.")
            }
        }
    }
}
