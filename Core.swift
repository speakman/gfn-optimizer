import Foundation

func prepareStateDirectory(_ directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                            attributes: [.posixPermissions: 0o755])
}

enum Mode: String, Codable { case active, idle, error }
protocol Backend {
    func readUp() -> Bool?
    func loadOriginal() throws -> Bool?
    func saveOriginal(_ value: Bool) throws
    func clearOriginal() throws
    func changeUp(_ value: Bool) throws
}

final class Engine {
    let backend: Backend
    init(_ backend: Backend) { self.backend = backend }
    func tick(running: Bool?) -> Mode {
        guard let running, let current = backend.readUp() else { return .error }
        do {
            if running {
                if try backend.loadOriginal() == nil { try backend.saveOriginal(current) }
                if current { try backend.changeUp(false) }
                return backend.readUp() == false ? .active : .error
            }
            if let original = try backend.loadOriginal() {
                if current != original { try backend.changeUp(original) }
                guard backend.readUp() == original else { return .error }
                try backend.clearOriginal()
            }
            return .idle
        } catch { return .error }
    }
}

struct Status: Codable {
    let mode: Mode
    let timestamp: Date
}
