import SwiftUI

/// Upfront episode drawer: every episode's access (FREE / UNLOCKED /
/// Ad or VIP) is labelled before the viewer taps — no surprise paywalls.
/// Current episode is highlighted; tapping jumps straight to it.
struct EpisodeDrawerView: View {
    let series: DramaSeries
    let onSelect: (Episode) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(StoreManager.self) private var store
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    private var unlockedCount: Int {
        series.episodes.filter {
            store.canWatch($0, unlockedEpisodeIDs: library.unlockedEpisodeIDs)
        }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(unlockedCount) of \(series.episodes.count) episodes available")
                                .font(.subheadline.bold())
                            Text(store.isVIP
                                 ? "VIP active — everything is unlocked."
                                 : "First \(series.freeEpisodeCount) free. Unlock the rest with one short ad each, or VIP.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if store.isVIP {
                            Image(systemName: "crown.fill").foregroundStyle(Theme.gold)
                        }
                    }
                    ProgressView(value: Double(unlockedCount),
                                 total: Double(max(series.episodes.count, 1)))
                        .tint(Theme.accent)
                }

                Section("Episodes") {
                    ForEach(series.episodes) { episode in
                        let access = store.access(for: episode,
                                                  unlockedEpisodeIDs: library.unlockedEpisodeIDs)
                        let isCurrent = appState.feedEpisodeID == episode.id
                        Button {
                            Haptics.tap()
                            onSelect(episode)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(isCurrent ? Theme.accent : Theme.card)
                                        .frame(width: 40, height: 40)
                                    if isCurrent {
                                        Image(systemName: "play.fill")
                                            .foregroundStyle(.white)
                                    } else {
                                        Text("\(episode.number)")
                                            .font(.headline.monospacedDigit())
                                            .foregroundStyle(.white)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(episode.title)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    Text(Theme.durationLabel(episode.durationSeconds))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                AccessPill(access: access)
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .listRowBackground(isCurrent ? Theme.accent.opacity(0.15) : Color.clear)
                        .accessibilityLabel("Episode \(episode.number), \(episode.title), \(access.label)\(isCurrent ? ", now playing" : "")")
                    }
                }
            }
            .navigationTitle(series.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
