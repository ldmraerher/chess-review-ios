import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var notif = NotificationManager.shared
    @State private var copiedShortcutURL = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Chess.com Hesabı") {
                    TextField("Kullanıcı Adı", text: $store.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section {
                    Stepper("Analiz Derinliği: \(store.analysisDepth)", value: $store.analysisDepth, in: 10...20)
                    Stepper("Motor Çekirdek (Threads): \(store.engineThreads)", value: $store.engineThreads, in: 1...4)
                    Picker("Tahta Teması", selection: $store.boardTheme) {
                        ForEach(BoardTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                } header: {
                    Text("Stockfish 19 (Cihaz İçi)")
                } footer: {
                    Text("Derinlik 12–14 mobilde çok hızlı (~10-20 sn); 16–18 daha yüksek doğruluk sağlar.")
                }

                Section {
                    Toggle("Arka Plan Maç Bildirimleri", isOn: $store.notificationsEnabled)
                    Toggle("Pano PGN Otomatik Algılama", isOn: $store.clipboardAutoDetect)

                    Button("Bildirim İzni İste") {
                        notif.requestPermission()
                    }
                    Button("Test Bildirimi Gönder (3 sn)") {
                        notif.requestPermission()
                        notif.sendTestNotification()
                    }
                } header: {
                    Text("Bildirimler & Otomasyon")
                } footer: {
                    Text("Durum: \(notif.authorizationGranted ? "İzin Verildi" : "İzin Bekleniyor"). Not: iOS arka plan yenileme zamanlamasını kendisi yönetir; en hızlı açılış için aşağıdaki Kestirme veya Pano PGN özelliğini kullanabilirsin.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Chess.com uygulamasından çıktığın anda otomatik açılması için:")
                            .font(.subheadline.weight(.semibold))
                        Text("1. iPhone'da Kestirmeler (Shortcuts) → Otomasyon → +")
                            .font(.caption)
                        Text("2. 'Uygulama' seç → Chess (Kapandığında) → Hemen Çalıştır")
                            .font(.caption)
                        Text("3. İşlem: 'URL Aç' → chessreview://latest")
                            .font(.caption)
                    }
                    .padding(.vertical, 4)

                    Button {
                        UIPasteboard.general.string = "chessreview://latest"
                        copiedShortcutURL = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copiedShortcutURL = false }
                    } label: {
                        Label(copiedShortcutURL ? "Kopyalandı: chessreview://latest" : "URL Şemasını Kopyala (chessreview://latest)", systemImage: "link")
                    }
                } header: {
                    Text("iPhone Kestirmeler (0 Sn Otomasyon)")
                }

                Section("Hakkında") {
                    LabeledContent("Motor", value: "Stockfish 19 (NNUE)")
                    LabeledContent("Lisans", value: "GPL v3")
                }
            }
            .navigationTitle("Ayarlar")
        }
        .preferredColorScheme(.dark)
    }
}
