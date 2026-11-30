import CoreGraphics
import Foundation
import Testing
@testable import SubtitulaCore

@MainActor
@Suite("Preferences robustness")
struct PreferencesRobustnessTests {
    private func fresh() -> UserDefaults {
        let name = "subtitula.probe.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    /// Exactly what the baseline wrote: CGFloat freeX/freeY, Double sliders, raw strings, bools.
    @Test func baselineWrittenValuesMigrate() {
        let d = fresh()
        d.set(CGFloat(12.5), forKey: "bar.freeX"); d.set(CGFloat(40), forKey: "bar.freeY")
        d.set("free", forKey: "bar.anchor"); d.set("clearGlass", forKey: "bar.material"); d.set("light", forKey: "bar.tone")
        d.set(30.0, forKey: "bar.fontSize"); d.set(false, forKey: "bar.bold"); d.set(false, forKey: "bar.autoTextColor")
        d.set("#FFE45C", forKey: "bar.textHex"); d.set("#112233", forKey: "bar.backgroundHex")
        d.set(0.85, forKey: "bar.backgroundOpacity"); d.set(0.4, forKey: "bar.tintStrength"); d.set(10.0, forKey: "bar.cornerRadius")
        d.set(true, forKey: "bar.showOriginal"); d.set(true, forKey: "bar.clickThrough"); d.set(120.0, forKey: "bar.marqueeSpeed")
        d.set("fr", forKey: "language"); d.set(false, forKey: "showInDock"); d.set(true, forKey: "autoStart")
        d.set("general", forKey: "settingsPane")
        let p = Preferences(defaults: d)
        #expect(p.bar.freeOrigin == BarPoint(x: 12.5, y: 40))
        #expect(p.bar.material == .clearGlass && p.bar.tone == .light)
        #expect(p.bar.fontSize == 30 && !p.bar.bold && !p.bar.autoTextColor)
        #expect(p.bar.textHex == "#FFE45C" && p.bar.backgroundHex == "#112233")
        #expect(p.bar.backgroundOpacity == 0.85 && p.bar.tintStrength == 0.4 && p.bar.cornerRadius == 10)
        #expect(p.bar.showOriginal && p.bar.clickThrough && p.bar.marqueeSpeed == 120)
        #expect(p.general.language == "fr" && !p.general.showInDock && p.general.autoStart)
        #expect(p.general.pace == .conversation)
        #expect(d.string(forKey: "settingsPane") == "general")   // UI key must survive
        for k in LegacySettings.keys { #expect(d.object(forKey: k) == nil, "\(k) not removed") }
        // Second launch reads the blob, not defaults
        let again = Preferences(defaults: d)
        #expect(again.bar == p.bar && again.general == p.general)
    }

    /// Integer-typed numbers (e.g. `defaults write ... bar.width -int 1200`).
    @Test func integerTypedLegacyNumbers() {
        let d = fresh()
        d.set(1200, forKey: "bar.width")
        d.set(28, forKey: "bar.fontSize")
        let p = Preferences(defaults: d)
        #expect(p.bar.width == 1200)
        #expect(p.bar.fontSize == 28)
    }

    /// One unknown enum value in the stored blob (e.g. after a downgrade) must not wipe every other setting.
    @Test func unknownEnumValueInBlobKeepsOtherSettings() {
        let d = fresh()
        d.set(Data(#"{"bar":{"fontSize":40,"material":"frosted"},"general":{"engine":"gemma"}}"#.utf8),
              forKey: Preferences.storageKey)
        let p = Preferences(defaults: d)
        #expect(p.bar.fontSize == 40)
        #expect(p.general.engine == .gemma)
    }

    /// A corrupt blob plus surviving legacy keys: nothing should be thrown away silently.
    @Test func corruptBlobIsNotOverwrittenWithDefaults() {
        let d = fresh()
        let bad = Data("not json".utf8)
        d.set(bad, forKey: Preferences.storageKey)
        _ = Preferences(defaults: d)
        #expect(d.data(forKey: Preferences.storageKey) == bad)
    }
}
