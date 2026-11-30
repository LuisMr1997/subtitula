import CoreAudio
import Foundation

/// Where an audio tap listens: the whole system or the processes of one app.
nonisolated struct AudioSource: Identifiable, Hashable, Sendable {
    static let systemID = "system"
    static var system: AudioSource {
        AudioSource(id: systemID, name: String(localized: "Todo el audio del Mac"), processObjectIDs: [])
    }

    /// "system" or the app bundle id.
    let id: String
    let name: String
    let processObjectIDs: [AudioObjectID]

    var isSystem: Bool { id == Self.systemID }
}

nonisolated enum AudioTapError: LocalizedError {
    case coreAudio(step: String, status: OSStatus)
    case noProcesses

    var errorDescription: String? {
        switch self {
        case .coreAudio(let step, let status): String(localized: "Core Audio falló en \(step) (\(status)).")
        case .noProcesses: String(localized: "La app elegida no tiene procesos de audio activos.")
        }
    }
}
