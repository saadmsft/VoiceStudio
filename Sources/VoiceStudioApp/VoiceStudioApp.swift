import AppKit
import SwiftUI

final class VoiceStudioAppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

struct StudioWindowConfigurator: NSViewRepresentable {
    final class Coordinator {
        var closeObserver: NSObjectProtocol?

        deinit {
            if let closeObserver {
                NotificationCenter.default.removeObserver(closeObserver)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let coordinator = context.coordinator
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            NSApp.setActivationPolicy(.regular)
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = NSColor(red: 0.055, green: 0.065, blue: 0.090, alpha: 1.0)
            window.isMovableByWindowBackground = false
            window.titlebarAppearsTransparent = false
            window.styleMask.remove(.fullSizeContentView)
            window.minSize = NSSize(width: 920, height: 660)

            // Ensure any cramped cached frame from earlier runs expands cleanly
            var frame = window.frame
            if frame.height < 800 || frame.width < 960 {
                let targetW = max(frame.width, 980)
                let targetH = max(frame.height, 820)
                frame.origin.y -= (targetH - frame.height) * 0.5
                frame.origin.x -= (targetW - frame.width) * 0.5
                frame.size = NSSize(width: targetW, height: targetH)
                if let visible = window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
                    frame.origin.x = max(visible.minX + 16, min(frame.origin.x, visible.maxX - frame.width - 16))
                    frame.origin.y = max(visible.minY + 16, min(frame.origin.y, visible.maxY - frame.height - 16))
                }
                window.setFrame(frame, display: true, animate: false)
            }

            if coordinator.closeObserver == nil {
                coordinator.closeObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.willCloseNotification,
                    object: window,
                    queue: .main
                ) { _ in
                    // Defer until the window finishes closing, then hide the Dock icon
                    // while VoiceStudio keeps running via MenuBarExtra.
                    DispatchQueue.main.async {
                        NSApp.setActivationPolicy(.accessory)
                    }
                }
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

@main
struct VoiceStudioApp: App {
    @NSApplicationDelegateAdaptor(VoiceStudioAppDelegate.self) private var appDelegate
    @StateObject private var viewModel = StudioViewModel()

    init() {
        if ScreenshotExporter.runIfRequested() {
            exit(0)
        }
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        Window("VoiceStudio — macOS Broadcast Voice Rack", id: "studio-main") {
            MainStudioView(vm: viewModel)
                .background(StudioWindowConfigurator())
        }
        .defaultSize(width: 980, height: 810)

        MenuBarExtra {
            MenuBarPopoverView(vm: viewModel)
        } label: {
            Image(systemName: viewModel.isMuted
                  ? "mic.slash.fill"
                  : (viewModel.isEngineRunning ? "waveform.badge.mic" : "mic"))
        }
        .menuBarExtraStyle(.window)
    }
}
