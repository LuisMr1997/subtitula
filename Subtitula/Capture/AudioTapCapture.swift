import AudioToolbox
import AVFoundation
import CoreAudio
import SubtitulaCore
import os

/// Captures app or system output with a Core Audio process tap and emits 16 kHz mono Float32.
/// Owned by the main actor (start/stop); audio callbacks run on a private serial queue and only
/// touch the immutable `TapSink`, so no mutable state is shared between threads.
final class AudioTapCapture {
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var ioProcID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "com.luismarin.Subtitula.audio-tap", qos: .userInitiated)

    /// Silences the tapped processes (diagnostics use it so nothing plays out loud).
    var muteTapped = false

    func start(source: AudioSource, onSamples: @escaping @Sendable ([Float]) -> Void) throws {
        stop()
        let description = source.isSystem
            ? CATapDescription(stereoGlobalTapButExcludeProcesses: AudioProcesses.ownProcessObjectIDs())
            : CATapDescription(stereoMixdownOfProcesses: source.processObjectIDs)
        if !source.isSystem, source.processObjectIDs.isEmpty { throw AudioTapError.noProcesses }
        description.uuid = UUID()
        description.name = "Subtitula"
        description.isPrivate = true
        description.muteBehavior = muteTapped ? .muted : .unmuted

        try check("create tap") { AudioHardwareCreateProcessTap(description, &tapID) }
        var format = try tapFormat()

        let outputUID = try AudioProcesses.defaultOutputDeviceUID()
        let aggregate: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Subtitula Tap",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceTapListKey: [[
                kAudioSubTapDriftCompensationKey: true,
                kAudioSubTapUIDKey: description.uuid.uuidString,
            ]],
        ]
        try check("create aggregate device") {
            AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &aggregateID)
        }
        // The aggregate runs at the output device's rate, which can differ from the tap format (e.g. 96 kHz).
        if let rate = nominalSampleRate(of: aggregateID), rate != format.sampleRate,
           let actual = AVAudioFormat(
               commonFormat: .pcmFormatFloat32, sampleRate: rate,
               channels: format.channelCount, interleaved: format.isInterleaved)
        {
            Log.audio.info("aggregate runs at \(rate) Hz (tap format \(format.sampleRate) Hz)")
            format = actual
        }
        guard let sink = TapSink(inputFormat: format, onSamples: onSamples) else {
            throw AudioTapError.coreAudio(step: "converter", status: -1)
        }
        try check("register IOProc") {
            AudioDeviceCreateIOProcIDWithBlock(&ioProcID, aggregateID, queue, Self.ioBlock(for: sink))
        }
        try check("start device") { AudioDeviceStart(aggregateID, ioProcID) }
        Log.audio.notice("capturing \(source.id, privacy: .public)")
    }

    func stop() {
        if aggregateID != kAudioObjectUnknown {
            if let ioProcID {
                AudioDeviceStop(aggregateID, ioProcID)
                AudioDeviceDestroyIOProcID(aggregateID, ioProcID)
            }
            AudioHardwareDestroyAggregateDevice(aggregateID)
        }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
        ioProcID = nil
        aggregateID = AudioObjectID(kAudioObjectUnknown)
        tapID = AudioObjectID(kAudioObjectUnknown)
    }

    /// Built outside the main actor: a closure written in a main-actor method inherits that
    /// isolation, and Swift aborts when Core Audio calls it on the audio thread.
    private nonisolated static func ioBlock(for sink: TapSink) -> AudioDeviceIOBlock {
        { _, input, _, _, _ in sink.handle(input) }
    }

    private func tapFormat() throws -> AVAudioFormat {
        var asbd = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        try check("read tap format") { AudioObjectGetPropertyData(tapID, &address, 0, nil, &size, &asbd) }
        guard let format = AVAudioFormat(streamDescription: &asbd) else {
            throw AudioTapError.coreAudio(step: "tap format", status: -1)
        }
        return format
    }

    private func nominalSampleRate(of device: AudioObjectID) -> Double? {
        var rate = Float64(0)
        var size = UInt32(MemoryLayout<Float64>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyNominalSampleRate, mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &rate) == noErr, rate > 0 else { return nil }
        return rate
    }

    private func check(_ step: String, _ call: () -> OSStatus) throws {
        let status = call()
        guard status == noErr else { throw AudioTapError.coreAudio(step: step, status: status) }
    }
}

/// Converts tap buffers to 16 kHz mono. Created once per capture and only used on the tap's
/// serial queue; it has no mutable state of its own beyond the converter.
private nonisolated final class TapSink: @unchecked Sendable {
    private let inputFormat: AVAudioFormat
    private let converter: AVAudioConverter
    private let outputFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)!
    private let onSamples: @Sendable ([Float]) -> Void

    init?(inputFormat: AVAudioFormat, onSamples: @escaping @Sendable ([Float]) -> Void) {
        guard let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else { return nil }
        self.inputFormat = inputFormat
        self.converter = converter
        self.onSamples = onSamples
    }

    func handle(_ bufferList: UnsafePointer<AudioBufferList>) {
        guard let input = AVAudioPCMBuffer(pcmFormat: inputFormat, bufferListNoCopy: bufferList, deallocator: nil),
              input.frameLength > 0
        else { return }
        let capacity = AVAudioFrameCount(Double(input.frameLength) * 16_000 / inputFormat.sampleRate) + 64
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return }
        let fed = OSAllocatedUnfairLock(initialState: false)
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            let alreadyFed = fed.withLock { state in
                defer { state = true }
                return state
            }
            status.pointee = alreadyFed ? .noDataNow : .haveData
            return alreadyFed ? nil : input
        }
        guard error == nil, output.frameLength > 0, let data = output.floatChannelData else { return }
        onSamples(Array(UnsafeBufferPointer(start: data[0], count: Int(output.frameLength))))
    }
}
