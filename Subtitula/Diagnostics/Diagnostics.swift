#if DIAGNOSTICS
import AppKit
import AVFoundation
import CoreAudio
import SubtitulaCore
import os
import SwiftUI

/// Headless checks, compiled only with the DIAGNOSTICS flag (Scripts/run-diagnostics.sh).
/// Results go to ~/Library/Logs/Subtitula/diagnostics.log.
///   --selftest-file <audio>   full pipeline on a file (sentences mode), one CAPTION line per result
///   --selftest-live <audio>   plays the file, taps only that process (muted), streams captions (EMIT lines)
///                             flags: --sentences (pace), --gemma (engine)
///   --selftest-tap <seconds>  captures system audio and reports what arrived
///   --selftest-ui [--marquee] [--original] [--settings] [--menu] [--backdrop]   sample captions for screenshots
enum Diagnostics {
    private static var menuWindow: NSWindow?

    static func run(arguments: [String], app: AppDelegate) -> Bool {
        func value(after flag: String) -> String? {
            guard let i = arguments.firstIndex(of: flag), i + 1 < arguments.count else { return nil }
            return arguments[i + 1]
        }
        if let path = value(after: "--selftest-file") {
            Task { await file(path, app: app) }
            return true
        }
        if let path = value(after: "--selftest-live") {
            Task { await live(path, arguments: arguments, app: app) }
            return true
        }
        if let seconds = value(after: "--selftest-tap") {
            Task { await tap(seconds: Double(seconds) ?? 5) }
            return true
        }
        if arguments.contains("--selftest-ui") {
            app.session.showSampleCaptions()
            if arguments.contains("--marquee") { app.preferences.bar.style = .marquee }
            if arguments.contains("--original") { app.preferences.bar.showOriginal = true }
            if arguments.contains("--settings") { app.showSettings(activate: false) }
            if arguments.contains("--menu") {
                // The MenuBarExtra popover cannot be opened headless; host the same view in a window.
                let window = NSWindow(contentViewController: NSHostingController(rootView: MenuView().withAppEnvironment(app)))
                window.styleMask = [.titled, .fullSizeContentView]
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
                window.isReleasedWhenClosed = false
                window.orderFrontRegardless()
                menuWindow = window
            }
            app.router.barVisible = true
            if arguments.contains("--backdrop") { showBackdrop(behind: app.barWindowNumber) }
            DiagnosticLog.write("selftest-ui bar=\(app.barWindowNumber ?? -1) settings=\(app.settingsWindowNumber ?? -1)")
            return true
        }
        return false
    }

    private static var backdrop: NSWindow?

    /// Neutral colorful background under the bar, so screenshots don't show the user's desktop.
    private static func showBackdrop(behind barNumber: Int?) {
        guard let barNumber, let bar = NSApp.window(withWindowNumber: barNumber) else { return }
        let frame = bar.frame.insetBy(dx: -60, dy: -40)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentViewController = NSHostingController(rootView: ZStack {
            LinearGradient(colors: [.indigo, .teal, .orange.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(.white.opacity(0.35)).frame(width: 140).offset(x: -frame.width / 4, y: -10)
            Circle().fill(.pink.opacity(0.6)).frame(width: 110).offset(x: frame.width / 3, y: 20)
        })
        window.setFrame(frame, display: true)
        window.level = NSWindow.Level(rawValue: bar.level.rawValue - 1)
        window.orderFrontRegardless()
        backdrop = window
    }

    private static func file(_ path: String, app: AppDelegate) async {
        do {
            try await app.session.loadModels()
            let audio = try loadMono16k(URL(fileURLWithPath: path))
            let captions = OSAllocatedUnfairLock(initialState: [String]())
            let pipeline = CaptionPipeline(
                recognizer: app.session.recognizer,
                translator: FallbackTranslator(primary: app.session.apple, fallback: app.session.gemma),
                mode: .sentences
            ) { event in
                if case .fragment(let f) = event {
                    captions.withLock { $0.append("[\(f.language)] \(f.original)  =>  \(f.translation)") }
                }
            }
            var i = 0
            while i < audio.count {
                await pipeline.ingest(Array(audio[i..<min(i + 1_600, audio.count)]))
                i += 1_600
            }
            await pipeline.finish()
            let lines = captions.withLock { $0 }
            lines.forEach { DiagnosticLog.write("CAPTION \($0)") }
            finish(passed: !lines.isEmpty)
        } catch {
            DiagnosticLog.write("error: \(error)")
            finish(passed: false)
        }
    }

    private static func live(_ path: String, arguments: [String], app: AppDelegate) async {
        do {
            if arguments.contains("--gemma") { app.preferences.general.engine = .gemma }
            try await app.session.loadModels()
            let player = Process()
            player.executableURL = URL(fileURLWithPath: "/usr/bin/afplay")
            player.arguments = [path]
            try player.run()
            var object: AudioObjectID?
            for _ in 0..<50 where object == nil {
                object = AudioProcesses.processObject(pid: player.processIdentifier)
                if object == nil { try await Task.sleep(for: .milliseconds(20)) }
            }
            guard let object else { throw AudioTapError.noProcesses }

            let start = Date()
            let emitted = OSAllocatedUnfairLock(initialState: 0)
            let translator: any Translator = arguments.contains("--gemma")
                ? app.session.gemma : FallbackTranslator(primary: app.session.apple, fallback: app.session.gemma)
            let pipeline = CaptionPipeline(
                recognizer: app.session.recognizer, translator: translator,
                mode: arguments.contains("--sentences") ? .sentences : .conversation
            ) { event in
                guard case .fragment(let f) = event else { return }
                emitted.withLock { $0 += 1 }
                // EMIT lines feed Scripts/measure-lag.py: source words shown at time t.
                let t = String(format: "%.2f", Date().timeIntervalSince(start))
                DiagnosticLog.write("EMIT \(t) words=\(f.original.split(separator: " ").count) [\(f.language)] \(f.original) => \(f.translation)")
            }
            let (stream, input) = AsyncStream<[Float]>.makeStream()
            let feeder = Task.detached { for await s in stream { await pipeline.ingest(s) } }
            let capture = AudioTapCapture()
            capture.muteTapped = true
            try capture.start(source: AudioSource(id: "afplay", name: "afplay", processObjectIDs: [object])) {
                input.yield($0)
            }
            while player.isRunning { try await Task.sleep(for: .milliseconds(100)) }
            try await Task.sleep(for: .seconds(1))
            capture.stop()
            input.finish()
            await feeder.value
            await pipeline.finish()
            finish(passed: emitted.withLock { $0 } > 0)
        } catch {
            DiagnosticLog.write("error: \(error)")
            finish(passed: false)
        }
    }

    private static func tap(seconds: Double) async {
        let stats = OSAllocatedUnfairLock(initialState: (samples: 0, peak: Float(0)))
        let capture = AudioTapCapture()
        do {
            try capture.start(source: .system) { samples in
                let rms = SpeechSegmenter.rms(samples)
                stats.withLock { $0 = ($0.samples + samples.count, max($0.peak, rms)) }
            }
            try await Task.sleep(for: .seconds(seconds))
            capture.stop()
            let (samples, peak) = stats.withLock { $0 }
            DiagnosticLog.write("tap samples=\(samples) (\(samples / 16_000) s) peakRMS=\(peak)")
            finish(passed: samples > 0)
        } catch {
            DiagnosticLog.write("error: \(error.localizedDescription)")
            finish(passed: false)
        }
    }

    private static func finish(passed: Bool) -> Never {
        DiagnosticLog.write("SELFTEST \(passed ? "PASS" : "FAIL")")
        exit(passed ? 0 : 1)
    }

    static func loadMono16k(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)!
        guard let input = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              let converter = AVAudioConverter(from: file.processingFormat, to: target)
        else { return [] }
        try file.read(into: input)
        let capacity = AVAudioFrameCount(Double(input.frameLength) * 16_000 / file.processingFormat.sampleRate) + 1_024
        let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity)!
        let fed = OSAllocatedUnfairLock(initialState: false)
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            let done = fed.withLock { state in
                defer { state = true }
                return state
            }
            status.pointee = done ? .endOfStream : .haveData
            return done ? nil : input
        }
        if let error { throw error }
        return Array(UnsafeBufferPointer(start: output.floatChannelData![0], count: Int(output.frameLength)))
    }
}

/// Plain-text report for diagnostics runs (not used by the shipped app).
nonisolated enum DiagnosticLog {
    static let url = AppPaths.logsDirectory.appendingPathComponent("diagnostics.log")

    static func write(_ message: String) {
        let line = "[\(ISO8601DateFormatter().string(from: Date()))] \(message)\n"
        print(line, terminator: "")
        guard let data = line.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            try? data.write(to: url)
        }
    }
}
#endif
