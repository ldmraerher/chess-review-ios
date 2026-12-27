import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showPGNImport = false
    @State private var usernameDraft = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.145, green: 0.137, blue: 0.125).ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 14) {
                        // Clipboard Auto-Detect Banner
                        if store.clipboardDetectedPGN != nil {
                            clipboardBanner
                        }

                        // Username & Fetch Card
                        playerLookupCard

                        if let err = store.errorMessage {
                            Text(err)
                                .font(.caption)
                                .foregroundColor(Color(red: 0.95, green: 0.45, blue: 0.40))
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.14))
                                .cornerRadius(10)
                        }

                        // Action Buttons Row
                        HStack(spacing: 10) {
                            Button {
                                Task { await store.fetchGames(openLatestImmediately: true) }
                            } label: {
                                Label("Son Maçı Analiz Et", systemImage: "bolt.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                                    .cornerRadius(10)
                            }
                            .disabled(store.isLoadingGames)

                            Button {
                                showPGNImport = true
                            } label: {
                                Label("PGN Yapıştır", systemImage: "doc.text")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.12))
                                    .cornerRadius(10)
                            }
                        }

                        // Games List
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Maçlar")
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

    private var clipboardBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                .font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                Text("Panoda Chess PGN algılandı")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.white)
                Text("Maçı Stockfish 19 ile anında incele.")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
            }
            Spacer()
            Button("Analiz Et") {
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
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(red: 0.51, green: 0.71, blue: 0.30).opacity(0.5), lineWidth: 1)
        )
    }

    private var playerLookupCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Chess.com Kullanıcı Adı")
                .font(.caption.weight(.semibold))
                .foregroundColor(.white.opacity(0.65))

            HStack(spacing: 8) {
                TextField("ör. hikaru", text: $usernameDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(8)
                    .foregroundColor(.white)
                    .onSubmit {
                        store.username = usernameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        Task { await store.fetchGames() }
                    }

                Button {
                    store.username = usernameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { await store.fetchGames() }
                } label: {
                    Text("Getir")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.16))
                        .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(Color(red: 0.19, green: 0.18, blue: 0.165))
        .cornerRadius(12)
    }

    private var emptyStateCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 32))
                .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
            Text("Sınırsız Oyun İncelemesi")
                .font(.headline)
                .foregroundColor(.white)
            Text("Chess.com kullanıcı adını girip maçlarını çekebilir ya da PGN yapıştırarak Stockfish 19 ile sınırsız hamle analizi yapabilirsin.")
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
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
                RoundedRectangle(cornerRadius: 6)
                    .fill(badgeColor)
                    .frame(width: 6)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(timeClassBadge(game.timeClass))
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.12))
                            .cornerRadius(4)

                        Text(game.perspectiveResult(for: store.username))
                            .font(.caption.weight(.bold))
                            .foregroundColor(badgeColor)

                        Spacer()

                        Text(game.endTime, style: .relative)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.5))
                    }

                    Text("\(game.whiteName) (\(game.whiteRating.map(String.init) ?? "?"))  vs  \(game.blackName) (\(game.blackRating.map(String.init) ?? "?"))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if let op = game.review?.openingName ?? game.openingName {
                        Text(op)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.65))
                            .lineLimit(1)
                    }

                    if let rev = game.review {
                        HStack(spacing: 8) {
                            Text(String(format: "Beyaz %.1f%%", rev.whiteStats.accuracy))
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(4)

                            Text(String(format: "Siyah %.1f%%", rev.blackStats.accuracy))
                                .font(.caption2.weight(.bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(red: 0.25, green: 0.24, blue: 0.22))
                                .cornerRadius(4)
                        }
                    } else {
                        Text("Stockfish 19 ile incelemek için dokun →")
                            .font(.caption2.weight(.medium))
                            .foregroundColor(Color(red: 0.51, green: 0.71, blue: 0.30))
                    }
                }
            }
            .padding(12)
            .background(Color(red: 0.19, green: 0.18, blue: 0.165))
            .cornerRadius(12)
        }
        .contextMenu {
            Button(role: .destructive) {
                store.deleteGame(game)
            } label: {
                Label("Maçı Sil", systemImage: "trash")
            }
        }
    }

    private func timeClassBadge(_ tc: String) -> String {
        switch tc.lowercased() {
        case "bullet": return "⚡ Bullet"
        case "blitz": return "🔥 Blitz"
        case "rapid": return "⏱ Rapid"
        case "daily": return "☀️ Günlük"
        default: return "♟ PGN"
        }
    }
}
