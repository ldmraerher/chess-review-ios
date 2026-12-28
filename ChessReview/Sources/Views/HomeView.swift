import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showPGNImport = false
    @State private var usernameDraft = ""

    private var t: L10n { store.l10n }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.118, green: 0.114, blue: 0.106).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        if store.clipboardDetectedPGN != nil {
                            clipboardBanner
                        }

                        heroHeaderCard

                        if let err = store.errorMessage {
                            Text(err)
                                .font(.caption)
                                .foregroundColor(Color(red: 0.95, green: 0.45, blue: 0.40))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.14))
                                .cornerRadius(10)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(t.gamesHeader)
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(.white)
                                Spacer()
                                if store.isLoadingGames {
                                    ProgressView()
                                        .tint(Color(red: 0.51, green: 0.71, blue: 0.30))
                                }
                            }

                            if store.games.isEmpty {
                                emptyStateCard
                            } else {
                                LazyVStack(spacing: 10) {
                                    ForEach(store.games) { game in
                                        gameRowCard(game)
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                }
                .refreshable {
                    await store.fetchGames()
                }
            }
            .navigationTitle("ChessReview")
            .sheet(isPresented: $showPGNImport) {
                PGNImportSheet()
            }
            .onAppear {
                if usernameDraft.isEmpty {
                    usernameDraft = store.username
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var heroHeaderCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "person.crop.circle.fill")
                    .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                    .font(.title3)
                TextField(t.isTR ? "Chess.com kullanıcı adı (ör. hikaru)" : "Chess.com username (e.g. hikaru)", text: $usernameDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(.white)
                    .onSubmit {
                        store.username = usernameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        Task { await store.fetchGames() }
                    }
                Button {
                    store.username = usernameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { await store.fetchGames() }
                } label: {
                    Text(t.fetchBtn)
                        .font(.caption.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.14))
                        .cornerRadius(8)
                }
            }
            .padding(10)
            .background(Color.white.opacity(0.06))
            .cornerRadius(10)

            HStack(spacing: 10) {
                Button {
                    store.username = usernameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { await store.fetchGames(openLatestImmediately: true) }
                } label: {
                    Label(t.analyzeLatest, systemImage: "bolt.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.58, green: 0.79, blue: 0.35), Color(red: 0.45, green: 0.65, blue: 0.25)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .cornerRadius(10)
                }
                .disabled(store.isLoadingGames)

                Button {
                    showPGNImport = true
                } label: {
                    Label(t.pastePGN, systemImage: "doc.text")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.10))
                        .cornerRadius(10)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.175, green: 0.170, blue: 0.160))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.07), lineWidth: 1))
    }

    private var clipboardBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.clipboardDetected)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Text(t.clipboardSub)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
            }
            Spacer()
            Button(t.analyzeNow) {
                store.acceptClipboardPGN()
            }
            .font(.caption.weight(.bold))
            .foregroundColor(.black)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(red: 0.51, green: 0.71, blue: 0.30))
            .cornerRadius(8)

            Button {
                store.dismissClipboardBanner()
            } label: {
                Image(systemName: "xmark")
                    .foregroundColor(.white.opacity(0.6))
                    .font(.caption.weight(.bold))
            }
        }
        .padding(12)
        .background(Color(red: 0.21, green: 0.26, blue: 0.19))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.5), lineWidth: 1))
    }

    private var emptyStateCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 32))
                .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
            Text(t.emptyTitle)
                .font(.headline)
                .foregroundColor(.white)
            Text(t.emptyDesc)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
        .cornerRadius(14)
    }

    private func gameRowCard(_ game: ChessGameRecord) -> some View {
        let won = game.userWon(username: store.username)
        let badgeColor: Color = (won == true)
            ? Color(red: 0.51, green: 0.71, blue: 0.30)
            : (won == false ? Color(red: 0.79, green: 0.25, blue: 0.23) : Color.gray)

        return Button {
            store.openAndAnalyze(game: game)
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(badgeColor)
                    .frame(width: 5)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(timeClassBadge(game.timeClass))
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.11))
                            .cornerRadius(4)

                        Text(game.perspectiveResult(for: store.username, isTR: t.isTR))
                            .font(.caption.weight(.bold))
                            .foregroundColor(badgeColor)

                        Spacer()

                        Text(game.endTime, style: .relative)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.45))
                    }

                    Text("\(game.whiteName) (\(game.whiteRating.map(String.init) ?? "?"))  vs  \(game.blackName) (\(game.blackRating.map(String.init) ?? "?"))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if let op = game.review?.openingName ?? game.openingName {
                        Text(op)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.62))
                            .lineLimit(1)
                    }

                    if let rev = game.review {
                        HStack(spacing: 8) {
                            Text(String(format: "%@ %.1f%%", t.isTR ? "Beyaz" : "White", rev.whiteStats.accuracy))
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.92))
                                .cornerRadius(4)

                            Text(String(format: "%@ %.1f%%", t.isTR ? "Siyah" : "Black", rev.blackStats.accuracy))
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color(red: 0.25, green: 0.24, blue: 0.22))
                                .cornerRadius(4)
                        }
                    } else {
                        Text(t.tapToReview)
                            .font(.caption2.weight(.medium))
                            .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                    }
                }
            }
            .padding(12)
            .background(Color(red: 0.175, green: 0.170, blue: 0.160))
            .cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.06), lineWidth: 1))
        }
        .contextMenu {
            Button(role: .destructive) {
                store.deleteGame(game)
            } label: {
                Label(t.deleteGame, systemImage: "trash")
            }
        }
    }

    private func timeClassBadge(_ tc: String) -> String {
        switch tc.lowercased() {
        case "bullet": return "⚡ Bullet"
        case "blitz": return "🔥 Blitz"
        case "rapid": return "⏱ Rapid"
        case "daily": return t.isTR ? "☀️ Günlük" : "☀️ Daily"
        default: return "♟ PGN"
        }
    }
}
