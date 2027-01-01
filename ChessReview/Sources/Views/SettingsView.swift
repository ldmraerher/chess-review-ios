import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var notif = NotificationManager.shared
    @State private var copiedShortcutURL = false

    private var t: L10n { store.l10n }

    var body: some View {
        NavigationStack {
            Form {
                Section(t.accountSection) {
                    TextField(t.usernamePlaceholder, text: $store.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section {
                    Picker(t.languageLabel, selection: $store.appLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName(lang: t.isTR ? "tr" : "en")).tag(lang)
                        }
                    }
                    Stepper("\(t.depthLabel): \(store.analysisDepth)", value: $store.analysisDepth, in: 10...20)
                    Stepper("\(t.threadsLabel): \(store.engineThreads)", value: $store.engineThreads, in: 1...4)
                    Picker(t.boardThemeLabel, selection: $store.boardTheme) {
                        ForEach(BoardTheme.allCases) { theme in
                            Text(theme.displayName(isTR: t.isTR)).tag(theme)
                        }
                    }
                    Picker(t.moveSpeedLabel, selection: $store.playbackSpeed) {
                        ForEach(PlaybackSpeed.allCases) { speed in
                            Text(speed.displayName(isTR: t.isTR)).tag(speed)
                        }
                    }
                } header: {
                    Text(t.engineSection)
                } footer: {
                    Text("\(t.engineFooter) \(t.moveSpeedFooter)")
                }

                Section {
                    Toggle(t.bgNotifToggle, isOn: $store.notificationsEnabled)
                    Toggle(t.clipToggle, isOn: $store.clipboardAutoDetect)

                    Button(t.reqNotifPerm) {
                        notif.requestPermission()
                    }
                    Button(t.sendTestNotif) {
                        notif.requestPermission()
                        notif.sendTestNotification()
                    }
                } header: {
                    Text(t.notifSection)
                } footer: {
                    Text(t.isTR
                        ? "Durum: \(notif.authorizationGranted ? "İzin Verildi" : "İzin Bekleniyor"). iOS arka plan yenilemeyi sistem zamanlamasına göre çalıştırır; anlık geçiş için aşağıdaki Kestirme veya Pano PGN özelliğini kullanabilirsin."
                        : "Status: \(notif.authorizationGranted ? "Allowed" : "Pending"). iOS schedules background refresh opportunistically; use the Shortcut or clipboard detection below for instant review.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(t.isTR
                            ? "Chess.com uygulamasından çıktığın anda otomatik açılması için:"
                            : "To auto-open right when you leave the Chess.com app:")
                            .font(.subheadline.weight(.semibold))
                        Text(t.isTR
                            ? "1. iPhone'da Kestirmeler → Otomasyon → +"
                            : "1. Open Shortcuts → Automation → +")
                            .font(.caption)
                        Text(t.isTR
                            ? "2. 'Uygulama' → Chess (Kapandığında) → Hemen Çalıştır"
                            : "2. 'App' → Chess (Is Closed) → Run Immediately")
                            .font(.caption)
                        Text(t.isTR
                            ? "3. İşlem: 'URL Aç' → chessreview://latest"
                            : "3. Action: 'Open URL' → chessreview://latest")
                            .font(.caption)
                    }
                    .padding(.vertical, 4)

                    Button {
                        UIPasteboard.general.string = "chessreview://latest"
                        copiedShortcutURL = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copiedShortcutURL = false }
                    } label: {
                        Label(
                            copiedShortcutURL
                                ? (t.isTR ? "Kopyalandı: chessreview://latest" : "Copied: chessreview://latest")
                                : (t.isTR ? "URL Şemasını Kopyala (chessreview://latest)" : "Copy URL Scheme (chessreview://latest)"),
                            systemImage: "link"
                        )
                    }
                } header: {
                    Text(t.isTR ? "iPhone Kestirmeler Otomasyonu" : "iOS Shortcuts Automation")
                }

                Section {
                    LabeledContent(t.isTR ? "Motor" : "Engine", value: "Stockfish 19 (NNUE)")
                    LabeledContent(t.isTR ? "Lisans" : "License", value: "GPL v3 (Free)")
                    Text(t.unofficialNote)
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text(t.aboutSection)
                }
            }
            .navigationTitle(t.settingsTab)
        }
        .preferredColorScheme(.dark)
    }
}
