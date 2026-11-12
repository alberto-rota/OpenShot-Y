import Foundation

/// One-time import of settings and history from the app's previous name (FrameGrab).
enum LegacyMigration {
    private static let doneKey = "migratedFromFrameGrab"
    private static let legacyDomain = "dev.framegrab.FrameGrab"

    static func run() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: doneKey) else { return }
        defaults.set(true, forKey: doneKey)

        if let old = defaults.persistentDomain(forName: legacyDomain) {
            for (key, value) in old where defaults.object(forKey: key) == nil {
                defaults.set(value, forKey: key)
            }
        }

        let fm = FileManager.default
        guard let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }
        let oldDir = support.appendingPathComponent("FrameGrab", isDirectory: true)
        let newDir = support.appendingPathComponent("OpenShot", isDirectory: true)
        if fm.fileExists(atPath: oldDir.path), !fm.fileExists(atPath: newDir.path) {
            try? fm.copyItem(at: oldDir, to: newDir)
        }
    }
}
