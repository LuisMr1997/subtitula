import Observation

/// Calls `onChange` with the new value every time `value` changes (Observation framework).
/// The subscription lives as long as `onChange` keeps returning normally; capture owners weakly.
func observeChanges<T>(_ value: @escaping @MainActor () -> T, onChange: @escaping @MainActor (T) -> Void) {
    withObservationTracking {
        _ = value()
    } onChange: {
        Task { @MainActor in
            onChange(value())
            observeChanges(value, onChange: onChange)
        }
    }
}
