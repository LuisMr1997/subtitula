import Foundation

nonisolated enum AppPaths {
    static var supportDirectory: URL {
        directory(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Subtitula", isDirectory: true))
    }

    /// Whisper Core ML models.
    static var modelsDirectory: URL {
        directory(supportDirectory.appendingPathComponent("models", isDirectory: true))
    }

    /// Hugging Face cache folder of the TranslateGemma model (MLX).
    static var gemmaDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".cache/huggingface/hub/models--mlx-community--translategemma-4b-it-4bit")
    }

    static var logsDirectory: URL {
        directory(FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Subtitula"))
    }

    /// Allocated size of a folder. Symlinks are skipped (HF snapshots link into blobs, counted once).
    static func size(of url: URL) async -> Int64 {
        await Task.detached(priority: .utility) { sizeSync(of: url) }.value
    }

    private static func sizeSync(of url: URL) -> Int64 {
        var total: Int64 = 0
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .isSymbolicLinkKey]
        guard let e = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys) else { return 0 }
        while let file = e.nextObject() as? URL {
            let v = try? file.resourceValues(forKeys: Set(keys))
            if v?.isSymbolicLink == true { continue }
            total += Int64(v?.totalFileAllocatedSize ?? 0)
        }
        return total
    }

    private static func directory(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
