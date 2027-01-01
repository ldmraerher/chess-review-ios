import SwiftUI

struct PGNImportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    @State private var pgnText: String = ""
    @State private var localError: String? = nil

    private var t: L10n { store.l10n }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.145, green: 0.137, blue: 0.125).ignoresSafeArea()
                VStack(spacing: 14) {
                    Text(t.importDesc)
                        .font(.footnote)
                        .foregroundColor(.white.opacity(0.75))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    TextEditor(text: $pgnText)
                        .font(.system(size: 13, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .padding(10)
                        .background(Color.white.opacity(0.07))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.white.opacity(0.12), lineWidth: 1)
                        )

                    if let err = localError {
                        Text(err)
                            .font(.caption)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack(spacing: 12) {
                        Button {
                            if let s = UIPasteboard.general.string {
                                pgnText = s
                            }
                        } label: {
                            Label(t.pasteFromClip, systemImage: "doc.on.clipboard")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.white.opacity(0.12))
                                .cornerRadius(10)
                        }

                        Button {
                            let isLink = ChessComAPI.extractChessComGameURL(from: pgnText) != nil
                            if !isLink && PGNParser.parse(pgn: pgnText) == nil {
                                localError = t.invalidPGN
                                return
                            }
                            let textToImport = pgnText
                            dismiss()
                            Task {
                                await store.importFromInput(textToImport, openImmediately: true)
                            }
                        } label: {
                            Label(t.analyzeNow, systemImage: "sparkles")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(red: 0.51, green: 0.71, blue: 0.30))
                                .cornerRadius(10)
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle(t.importTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(t.close) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
