import Foundation
import Testing
@testable import SubtitulaCore

@MainActor
@Suite("Preferences")
struct PreferencesTests {
    private func freshDefaults() -> UserDefaults {
        let name = "subtitula.tests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func defaultsWhenNothingIsStored() {
        let p = Preferences(defaults: freshDefaults())
        #expect(p.bar == BarSettings())
        #expect(p.general == GeneralSettings())
        #expect(p.general.forcedLanguage == nil)
    }

    @Test func changesPersistAcrossInstances() {
        let d = freshDefaults()
        let p = Preferences(defaults: d)
        p.bar.fontSize = 31
        p.bar.anchor = .free
        p.bar.freeOrigin = BarPoint(x: 10, y: 20)
        p.general.engine = .gemma
        let reloaded = Preferences(defaults: d)
        #expect(reloaded.bar.fontSize == 31)
        #expect(reloaded.bar.freeOrigin == BarPoint(x: 10, y: 20))
        #expect(reloaded.general.engine == .gemma)
    }

    @Test func legacyPerKeySettingsAreMigratedAndRemoved() {
        let d = freshDefaults()
        d.set("marquee", forKey: "bar.style")
        d.set(1490.0, forKey: "bar.width")
        d.set("free", forKey: "bar.anchor")
        d.set(0.0, forKey: "bar.freeX")
        d.set(883.0, forKey: "bar.freeY")
        d.set(false, forKey: "bar.liveMode")
        d.set("gemma", forKey: "translationEngine")
        d.set("com.google.Chrome", forKey: "sourceID")
        let p = Preferences(defaults: d)
        #expect(p.bar.style == .marquee)
        #expect(p.bar.width == 1490)
        #expect(p.bar.anchor == .free)
        #expect(p.bar.freeOrigin == BarPoint(x: 0, y: 883))
        #expect(p.general.pace == .sentences)
        #expect(p.general.engine == .gemma)
        #expect(p.general.sourceID == "com.google.Chrome")
        #expect(d.object(forKey: "bar.width") == nil)
        #expect(d.data(forKey: Preferences.storageKey) != nil)
    }

    @Test func missingFieldsInStoredJSONFallBackToDefaults() throws {
        let d = freshDefaults()
        d.set(Data(#"{"bar":{"fontSize":40},"general":{}}"#.utf8), forKey: Preferences.storageKey)
        let p = Preferences(defaults: d)
        #expect(p.bar.fontSize == 40)
        #expect(p.bar.style == .subtitles)
        #expect(p.general.engine == .apple)
    }

    @Test func resetRestoresEveryBarDefaultAndThePace() {
        let p = Preferences(defaults: freshDefaults())
        p.bar.anchor = .free
        p.bar.freeOrigin = BarPoint(x: 1, y: 2)
        p.bar.width = 700
        p.bar.style = .marquee
        p.bar.fontSize = 50
        p.bar.material = .solid
        p.bar.clickThrough = true
        p.general.pace = .sentences
        p.general.engine = .gemma
        p.resetAppearance()
        var expected = BarSettings()
        expected.freeOrigin = BarPoint(x: 1, y: 2)   // the last dragged spot is remembered, like before
        #expect(p.bar == expected)
        #expect(p.general.pace == .conversation)
        #expect(p.general.engine == .gemma)          // not an appearance setting
    }

    @Test func barHeightFitsTheFont() {
        var bar = BarSettings()
        bar.style = .marquee
        bar.fontSize = 20
        #expect(bar.barHeight == 51)
        bar.style = .subtitles
        let without = bar.barHeight
        bar.showOriginal = true
        #expect(bar.barHeight > without)
    }
}
