import SwiftUI
import UIKit

enum Theme {
    static let accent = Color(red: 1.0, green: 0.18, blue: 0.49)   // hot pink
    static let violet = Color(red: 0.49, green: 0.23, blue: 0.93)
    static let gold = Color(red: 1.0, green: 0.78, blue: 0.25)
    static let background = Color.black
    static let card = Color(white: 0.12)

    static let brandGradient = LinearGradient(
        colors: [accent, violet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Original generated poster palettes (no licensed artwork).
    static let posterGradients: [[Color]] = [
        [Color(red: 0.55, green: 0.05, blue: 0.35), Color(red: 0.16, green: 0.02, blue: 0.30)],
        [Color(red: 0.75, green: 0.16, blue: 0.05), Color(red: 0.25, green: 0.03, blue: 0.10)],
        [Color(red: 0.05, green: 0.30, blue: 0.55), Color(red: 0.02, green: 0.05, blue: 0.25)],
        [Color(red: 0.35, green: 0.10, blue: 0.65), Color(red: 0.08, green: 0.02, blue: 0.28)],
        [Color(red: 0.02, green: 0.40, blue: 0.38), Color(red: 0.01, green: 0.12, blue: 0.18)],
        [Color(red: 0.80, green: 0.45, blue: 0.05), Color(red: 0.30, green: 0.08, blue: 0.02)],
        [Color(red: 0.10, green: 0.45, blue: 0.20), Color(red: 0.02, green: 0.16, blue: 0.08)],
        [Color(red: 0.45, green: 0.45, blue: 0.55), Color(red: 0.10, green: 0.10, blue: 0.18)],
    ]

    static func posterGradient(for series: DramaSeries) -> LinearGradient {
        let colors = posterGradients[abs(series.gradientIndex) % posterGradients.count]
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func durationLabel(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        return String(format: "%d:%02d", minutes, remainder)
    }

    static func compactCount(_ value: Int) -> String {
        if value >= 1_000_000 { return String(format: "%.1fM", Double(value) / 1_000_000) }
        if value >= 1_000 { return String(format: "%.1fK", Double(value) / 1_000) }
        return "\(value)"
    }
}

enum Haptics {
    static func tap() {
        guard UserDefaults.standard.object(forKey: "dramabite.hapticsEnabled") as? Bool ?? true else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        guard UserDefaults.standard.object(forKey: "dramabite.hapticsEnabled") as? Bool ?? true else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

/// Generated poster art: brand gradient, oversized SF Symbol, title block.
struct PosterView: View {
    let series: DramaSeries
    var showsTitle: Bool = true

    var body: some View {
        ZStack {
            Theme.posterGradient(for: series)
            Image(systemName: series.symbolName)
                .font(.system(size: 120, weight: .thin))
                .foregroundStyle(.white.opacity(0.22))
                .offset(x: 28, y: -36)
                .accessibilityHidden(true)
            if showsTitle {
                VStack(alignment: .leading, spacing: 4) {
                    Spacer()
                    Text(series.genre.uppercased())
                        .font(.caption2.bold())
                        .foregroundStyle(.white.opacity(0.75))
                    Text(series.title)
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                    Text("\(series.episodes.count) episodes · \(series.freeEpisodeCount) free")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(
                    LinearGradient(colors: [.clear, .black.opacity(0.55)],
                                   startPoint: .center, endPoint: .bottom)
                )
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(series.title), \(series.genre), \(series.episodes.count) episodes")
    }
}

struct AccessPill: View {
    let access: EpisodeAccess

    var body: some View {
        HStack(spacing: 4) {
            if access == .locked {
                Image(systemName: "lock.fill").font(.caption2)
            }
            Text(access.label)
                .font(.caption2.bold())
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.22), in: Capsule())
        .foregroundStyle(color)
    }

    private var color: Color {
        switch access {
        case .free: return .green
        case .unlocked: return Theme.gold
        case .locked: return .secondary
        }
    }
}
