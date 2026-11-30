import SubtitulaCore
import Foundation
import Translation

/// Translation with Apple's on-device Translation framework (~0.1 s per phrase).
/// Throws `TranslatorError.languageUnavailable` when the language pack is not installed.
///
/// `TranslationSession` is not Sendable. This actor owns every session and lets only one
/// request run at a time (`acquire`/`release`), so handing the session to its async
/// `translate` call is safe even though the compiler cannot prove it.
actor AppleTranslator: Translator {
    private var sessions: [String: TranslationSession] = [:]
    private var unavailable: Set<String> = []
    private var busy = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func translate(_ text: String, from source: String, to target: String) async throws -> String {
        await acquire()
        defer { release() }
        let key = "\(source)>\(target)"
        if unavailable.contains(key) { throw TranslatorError.languageUnavailable(source: source, target: target) }
        let session: TranslationSession
        if let cached = sessions[key] {
            session = cached
        } else {
            guard await Self.status(from: source, to: target) == .installed else {
                unavailable.insert(key)
                throw TranslatorError.languageUnavailable(source: source, target: target)
            }
            session = TranslationSession(
                installedSource: Locale.Language(identifier: source), target: Locale.Language(identifier: target))
            sessions[key] = session
        }
        nonisolated(unsafe) let exclusive = session
        return try await exclusive.translate(text).targetText
    }

    /// Forgets cached availability (after the user downloads a language).
    func resetAvailability() {
        unavailable.removeAll()
    }

    /// Creates the session ahead of time so the first caption does not pay the ~2 s setup.
    func prewarm(from source: String, to target: String = SpokenLanguage.target) async {
        _ = try? await translate("Hello", from: source, to: target)
    }

    static func status(from source: String, to target: String = SpokenLanguage.target) async
        -> LanguageAvailability.Status
    {
        await LanguageAvailability().status(
            from: Locale.Language(identifier: source), to: Locale.Language(identifier: target))
    }

    private func acquire() async {
        if !busy {
            busy = true
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    private func release() {
        if waiters.isEmpty { busy = false } else { waiters.removeFirst().resume() }
    }
}
