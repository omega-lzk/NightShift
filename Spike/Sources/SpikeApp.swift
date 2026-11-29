// THROWAWAY SPIKE: checks whether CBBlueLightClient (private API) works on this iPhone.
import SwiftUI
import Foundation

struct BlueLightStatus {
    var active: Int8 = 0
    var enabled: Int8 = 0
    var sunSchedulePermitted: Int8 = 0
    var mode: Int32 = 0
    var fromHour: Int32 = 0, fromMinute: Int32 = 0
    var toHour: Int32 = 0, toMinute: Int32 = 0
    var disableFlags: UInt64 = 0
    var available: Int8 = 0
}

final class NightShift {
    private let client: NSObject?
    let loadLog: String

    init() {
        let path = "/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness"
        let handle = dlopen(path, RTLD_NOW)
        guard handle != nil else {
            client = nil
            loadLog = "dlopen FAILED: \(String(cString: dlerror()))"
            return
        }
        guard let cls = NSClassFromString("CBBlueLightClient") as? NSObject.Type else {
            client = nil
            loadLog = "dlopen ok, but class CBBlueLightClient not found"
            return
        }
        client = cls.init()
        loadLog = "dlopen ok, client created"
    }

    func setEnabled(_ on: Bool) -> String {
        guard let client else { return "no client" }
        let sel = NSSelectorFromString("setEnabled:")
        guard client.responds(to: sel), let m = class_getInstanceMethod(type(of: client), sel) else {
            return "setEnabled: not available"
        }
        typealias Fn = @convention(c) (AnyObject, Selector, Bool) -> Bool
        let fn = unsafeBitCast(method_getImplementation(m), to: Fn.self)
        return "setEnabled(\(on)) returned \(fn(client, sel, on))"
    }

    func status() -> String {
        guard let client else { return "no client" }
        let sel = NSSelectorFromString("getBlueLightStatus:")
        guard client.responds(to: sel), let m = class_getInstanceMethod(type(of: client), sel) else {
            return "getBlueLightStatus: not available"
        }
        typealias Fn = @convention(c) (AnyObject, Selector, UnsafeMutableRawPointer) -> Bool
        let fn = unsafeBitCast(method_getImplementation(m), to: Fn.self)
        var s = BlueLightStatus()
        let ok = withUnsafeMutablePointer(to: &s) { fn(client, sel, UnsafeMutableRawPointer($0)) }
        return "ok=\(ok) enabled=\(s.enabled) active=\(s.active) mode=\(s.mode) schedule=\(s.fromHour):\(s.fromMinute)-\(s.toHour):\(s.toMinute) available=\(s.available)"
    }
}

@main
struct SpikeApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    private let ns = NightShift()
    @State private var log: [String] = []

    var body: some View {
        VStack(spacing: 16) {
            Text("Night Shift spike").font(.title2.bold())
            Button("Accendi") { add(ns.setEnabled(true)) }.buttonStyle(.borderedProminent)
            Button("Spegni") { add(ns.setEnabled(false)) }.buttonStyle(.bordered)
            Button("Leggi stato") { add(ns.status()) }.buttonStyle(.bordered)
            ScrollView {
                Text(log.joined(separator: "\n"))
                    .font(.system(.footnote, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .onAppear { add(ns.loadLog); add(ns.status()) }
    }

    private func add(_ s: String) { log.append(s) }
}
