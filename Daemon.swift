import Foundation
import Darwin

func run(_ path: String, _ arguments: [String]) throws -> (Int32, String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = arguments
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    try process.run()
    let output = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: output, as: UTF8.self))
}

final class SystemBackend: Backend {
    let directory = URL(fileURLWithPath: "/var/db/local.gfn-optimizer", isDirectory: true)
    var original: URL { directory.appendingPathComponent("original.json") }
    var status: URL { directory.appendingPathComponent("status.json") }
    func readUp() -> Bool? {
        guard let (code, output) = try? run("/sbin/ifconfig", ["awdl0"]), code == 0,
              let line = output.split(separator: "\n").first,
              let start = line.firstIndex(of: "<"), let end = line.firstIndex(of: ">") else { return nil }
        return line[line.index(after: start)..<end].split(separator: ",").contains("UP")
    }
    func loadOriginal() throws -> Bool? {
        if !FileManager.default.fileExists(atPath: original.path) { return nil }
        return try JSONDecoder().decode(Bool.self, from: Data(contentsOf: original))
    }
    func saveOriginal(_ value: Bool) throws {
        try JSONEncoder().encode(value).write(to: original, options: .atomic)
    }
    func clearOriginal() throws { try FileManager.default.removeItem(at: original) }
    func changeUp(_ value: Bool) throws {
        let (code, _) = try run("/sbin/ifconfig", ["awdl0", value ? "up" : "down"])
        if code != 0 { throw NSError(domain: "ifconfig", code: Int(code)) }
    }
    func publish(_ mode: Mode) {
        do {
            try JSONEncoder().encode(Status(mode: mode, timestamp: Date())).write(to: status, options: .atomic)
        } catch { fputs("Could not publish state: \(error)\n", stderr) }
    }
}

@main struct Daemon {
    static func main() throws {
        guard getuid() == 0 else { fputs("This helper requires root. Use Install.command.\n", stderr); exit(1) }
        umask(0o022)
        let backend = SystemBackend()
        try prepareStateDirectory(backend.directory)
        let engine = Engine(backend)
        if CommandLine.arguments.contains("--restore") {
            let mode = engine.tick(running: false)
            backend.publish(mode)
            exit(mode == .idle ? 0 : 1)
        }
        signal(SIGTERM, SIG_IGN)
        signal(SIGINT, SIG_IGN)
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: 2)
        timer.setEventHandler {
            let result = try? run("/usr/bin/pgrep", ["-x", "GeForceNOW"])
            let running: Bool? = result?.0 == 0 ? true : (result?.0 == 1 ? false : nil)
            backend.publish(engine.tick(running: running))
        }
        let stop = {
            let mode = engine.tick(running: false)
            backend.publish(mode)
            exit(mode == .idle ? 0 : 1)
        }
        let term = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        term.setEventHandler(handler: stop)
        let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        interrupt.setEventHandler(handler: stop)
        timer.resume(); term.resume(); interrupt.resume()
        dispatchMain()
    }
}
