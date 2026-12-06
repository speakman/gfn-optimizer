import Foundation

final class Fake: Backend {
    var up: Bool? = true
    var saved: Bool?
    var writes: [Bool] = []
    var failChange = false
    var failSave = false
    func readUp() -> Bool? { up }
    func loadOriginal() throws -> Bool? { saved }
    func saveOriginal(_ value: Bool) throws {
        if failSave { throw NSError(domain: "test", code: 1) }
        saved = value
    }
    func clearOriginal() throws { saved = nil }
    func changeUp(_ value: Bool) throws {
        writes.append(value)
        if failChange { throw NSError(domain: "test", code: 2) }
        up = value
    }
}

func check(_ condition: @autoclosure () -> Bool, _ name: String) {
    if !condition() { fatalError("FAIL: \(name)") }
    print("PASS: \(name)")
}

let a = Fake(); let e = Engine(a)
check(e.tick(running: true) == .active, "activates after verified down")
check(a.saved == true && a.up == false, "saves original before change")
a.up = true
check(e.tick(running: true) == .active && a.up == false, "suppresses macOS reactivation")
check(e.tick(running: false) == .idle && a.up == true && a.saved == nil, "restores original on quit")
check(e.tick(running: false) == .idle && a.writes.count == 3, "idle does not alter interface")

let b = Fake(); b.up = false; let f = Engine(b)
_ = f.tick(running: true); _ = f.tick(running: false)
check(b.up == false && b.writes.isEmpty, "preserves initially disabled AWDL")

let c = Fake(); c.saved = true; c.up = false
check(Engine(c).tick(running: false) == .idle && c.up == true, "recovers saved original after crash")

let d = Fake(); d.failSave = true
check(Engine(d).tick(running: true) == .error && d.writes.isEmpty, "never changes interface if backup fails")

let g = Fake(); g.failChange = true
check(Engine(g).tick(running: true) == .error && g.saved == true, "failed disable never claims success")
g.up = false
check(Engine(g).tick(running: false) == .error && g.saved == true, "failed restore retains recovery state")

let h = Fake()
check(Engine(h).tick(running: nil) == .error && h.writes.isEmpty, "process detection failure never interpreted as quit")
h.up = nil
check(Engine(h).tick(running: true) == .error && h.writes.isEmpty, "missing interface does not activate")

let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
var directoryWorks = true
do {
    try prepareStateDirectory(temp)
    try prepareStateDirectory(temp)
} catch { directoryWorks = false }
try? FileManager.default.removeItem(at: temp)
check(directoryWorks, "helper starts with installer-created state directory")
