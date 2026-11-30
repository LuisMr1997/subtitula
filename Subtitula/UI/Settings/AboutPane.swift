import AppKit
import SwiftUI

struct AboutPane: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
            Text(verbatim: "Subtitula").font(.largeTitle.weight(.bold))
            Text("Versión \(version)").foregroundStyle(.secondary)
            Text("Traducción en vivo de cualquier app a español, 100 % en tu Mac.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()
            Text(verbatim: "Whisper © OpenAI · TranslateGemma © Google · WhisperKit © Argmax · MLX © Apple")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
