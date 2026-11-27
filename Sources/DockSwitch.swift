import SwiftUI
import ServiceManagement

@main
struct DockSwitchApp: App {
    @StateObject private var model = DockModel()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            Image(nsImage: MenuIcon.image(dockVisible: model.dockVisible))
        }
        .menuBarExtraStyle(.window)
    }
}

/// Reads and writes the Dock's autohide setting with `defaults`, then restarts the Dock.
enum DockControl {
    private static let defaults = "/usr/bin/defaults"
    private static let killall = "/usr/bin/killall"

    /// True when the Dock stays on screen (autohide is off or unset).
    static func dockIsVisible() -> Bool {
        let result = run(defaults, ["read", "com.apple.dock", "autohide"])
        return result.output.trimmingCharacters(in: .whitespacesAndNewlines) != "1"
    }

    /// Returns nil on success, or an error message on failure.
    static func setDockVisible(_ visible: Bool) -> String? {
        // visible == true  -> defaults write com.apple.dock autohide -bool false
        // visible == false -> defaults write com.apple.dock autohide -bool true
        let write = run(defaults, ["write", "com.apple.dock", "autohide", "-bool", visible ? "false" : "true"])
        guard write.status == 0 else { return write.output }
        let restart = run(killall, ["Dock"])
        return restart.status == 0 ? nil : restart.output
    }

    private static func run(_ path: String, _ arguments: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            return (-1, error.localizedDescription)
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}

@MainActor
final class DockModel: ObservableObject {
    @Published var dockVisible = DockControl.dockIsVisible()
    @Published var errorText: String?
    @Published var busy = false
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled

    func refresh() {
        dockVisible = DockControl.dockIsVisible()
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        errorText = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            errorText = error.localizedDescription
        }
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled
        if enabled && status == .requiresApproval {
            errorText = "Approve Dock Switch in System Settings, General, Login Items."
        }
    }

    func apply(_ visible: Bool) {
        busy = true
        errorText = nil
        Task {
            let result = await Task.detached {
                let error = DockControl.setDockVisible(visible)
                return (error, DockControl.dockIsVisible())
            }.value
            errorText = result.0
            dockVisible = result.1
            busy = false
        }
    }
}

struct MenuContent: View {
    @ObservedObject var model: DockModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(get: { model.dockVisible }, set: { model.apply($0) })) {
                Text("Dock")
                    .font(.title3)
            }
            .toggleStyle(.switch)
            .disabled(model.busy)

            Text(model.dockVisible ? "The Dock stays on screen." : "The Dock hides until you point at it.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("Open at login", isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                .toggleStyle(.checkbox)

            if let errorText = model.errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            Button("Quit Dock Switch") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(14)
        .frame(width: 240)
        .onAppear { model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            model.refresh()
        }
    }
}

/// A small toggle-switch drawing for the menu bar.
/// Filled pill with the knob on the right = Dock visible. Outline pill with the knob on the left = Dock hidden.
enum MenuIcon {
    static func image(dockVisible: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 22, height: 14), flipped: false) { rect in
            let track = rect.insetBy(dx: 1, dy: 1)
            let radius = track.height / 2
            let pill = NSBezierPath(roundedRect: track, xRadius: radius, yRadius: radius)
            NSColor.black.setFill()
            NSColor.black.setStroke()

            if dockVisible {
                pill.fill()
                let pad: CGFloat = 2
                let d = track.height - pad * 2
                let knob = NSRect(x: track.maxX - pad - d, y: track.minY + pad, width: d, height: d)
                NSGraphicsContext.current?.compositingOperation = .clear
                NSBezierPath(ovalIn: knob).fill()
                NSGraphicsContext.current?.compositingOperation = .sourceOver
            } else {
                pill.lineWidth = 1.5
                pill.stroke()
                let pad: CGFloat = 3
                let d = track.height - pad * 2
                let knob = NSRect(x: track.minX + pad, y: track.minY + pad, width: d, height: d)
                NSBezierPath(ovalIn: knob).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
