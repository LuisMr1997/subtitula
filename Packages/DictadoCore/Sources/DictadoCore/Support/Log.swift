import os

/// Unified logging (Console.app, `log stream --predicate 'subsystem == "com.luismarin.Dictado"'`).
/// Cheap on the hot path: debug messages are not persisted unless streamed.
public enum Log {
    public static let subsystem = "com.luismarin.Dictado"
    public static let app = Logger(subsystem: subsystem, category: "app")
    public static let audio = Logger(subsystem: subsystem, category: "audio")
    public static let pipeline = Logger(subsystem: subsystem, category: "pipeline")
    public static let models = Logger(subsystem: subsystem, category: "models")
}
