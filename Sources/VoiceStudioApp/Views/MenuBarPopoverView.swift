import AppKit
import CoreAudio
import SwiftUI
import VoiceStudioCore

struct MenuBarPopoverView: View {
    @ObservedObject var vm: StudioViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(vm.isEngineRunning ? StudioTheme.accentEmerald : .gray)
                    .frame(width: 8, height: 8)
                Text("VoiceStudio")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Button(vm.isEngineRunning ? "Stop" : "Start") {
                    vm.toggleEngine()
                }
                .controlSize(.small)
            }

            HStack(spacing: 6) {
                Button {
                    vm.isMuted.toggle()
                } label: {
                    Label(vm.isMuted ? "Muted" : "Mute", systemImage: vm.isMuted ? "mic.slash.fill" : "mic.fill")
                        .frame(maxWidth: .infinity)
                }
                .tint(vm.isMuted ? .red : nil)

                Button {
                    vm.echoCancellationEnabled.toggle()
                } label: {
                    Label(vm.echoCancellationEnabled ? "AEC On" : "AEC Off", systemImage: "person.wave.2.fill")
                        .frame(maxWidth: .infinity)
                }
                .tint(vm.echoCancellationEnabled ? .green : nil)

                Button {
                    vm.isBypassed.toggle()
                } label: {
                    Label(vm.isBypassed ? "Bypass" : "FX On", systemImage: "waveform")
                        .frame(maxWidth: .infinity)
                }
            }
            .controlSize(.small)

            VStack(spacing: 6) {
                fullWidthPopUpRow(
                    title: "Input",
                    items: vm.inputDevices.map(\.name),
                    selectedIndex: vm.inputDevices.firstIndex(where: { $0.id == vm.selectedInputID }) ?? -1
                ) { idx in
                    guard vm.inputDevices.indices.contains(idx) else { return }
                    vm.userChangedInputDevice(vm.inputDevices[idx].id)
                }

                fullWidthPopUpRow(
                    title: "Output",
                    items: vm.outputDevices.map(\.name),
                    selectedIndex: vm.outputDevices.firstIndex(where: { $0.id == vm.selectedOutputID }) ?? -1
                ) { idx in
                    guard vm.outputDevices.indices.contains(idx) else { return }
                    vm.userChangedOutputDevice(vm.outputDevices[idx].id)
                }

                fullWidthPopUpRow(
                    title: "Preset",
                    items: vm.allPresets.map(\.name),
                    selectedIndex: vm.allPresets.firstIndex(where: { $0.id == vm.profile.id }) ?? -1
                ) { idx in
                    guard vm.allPresets.indices.contains(idx) else { return }
                    vm.selectPreset(vm.allPresets[idx])
                }
            }

            Divider()

            VStack(spacing: 8) {
                quickSlider("Depth", value: $vm.profile.pitchCents, range: -250...150, text: vm.profile.semitonesFormatted)
                quickSlider("Warmth", value: $vm.profile.chestWarmthDb, range: -3...9, text: String(format: "%+.1f dB", vm.profile.chestWarmthDb))
                quickSlider("Crisp", value: $vm.profile.presenceDb, range: -3...9, text: String(format: "%+.1f dB", vm.profile.presenceDb))
                quickSlider("Air", value: $vm.profile.airDb, range: -3...10, text: String(format: "%+.1f dB", vm.profile.airDb))
            }

            Divider()

            HStack {
                Button("Open Full Studio Rack") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "studio-main")
                }
                .controlSize(.small)

                Spacer()

                Button("Quit") {
                    vm.stopEngine()
                    NSApp.terminate(nil)
                }
                .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 290)
    }

    private func fullWidthPopUpRow(
        title: String,
        items: [String],
        selectedIndex: Int,
        onSelect: @escaping (Int) -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)
            FullWidthPopUpButton(items: items, selectedIndex: selectedIndex, onSelect: onSelect)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
    }

    private func quickSlider(_ label: String, value: Binding<Float>, range: ClosedRange<Float>, text: String) -> some View {
        VStack(spacing: 2) {
            HStack {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                Spacer()
                Text(text)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .controlSize(.mini)
        }
    }
}

private struct FullWidthPopUpButton: NSViewRepresentable {
    let items: [String]
    let selectedIndex: Int
    let onSelect: (Int) -> Void

    final class Coordinator: NSObject {
        var onSelect: (Int) -> Void

        init(onSelect: @escaping (Int) -> Void) {
            self.onSelect = onSelect
        }

        @objc func selectionChanged(_ sender: NSPopUpButton) {
            onSelect(sender.indexOfSelectedItem)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    func makeNSView(context: Context) -> NSPopUpButton {
        let popup = NSPopUpButton(frame: .zero, pullsDown: false)
        popup.controlSize = .small
        popup.font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        popup.setContentHuggingPriority(.defaultLow, for: .horizontal)
        popup.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        popup.target = context.coordinator
        popup.action = #selector(Coordinator.selectionChanged(_:))
        return popup
    }

    func updateNSView(_ popup: NSPopUpButton, context: Context) {
        context.coordinator.onSelect = onSelect
        if popup.itemTitles != items {
            popup.removeAllItems()
            for title in items {
                popup.menu?.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: ""))
            }
        }
        if selectedIndex >= 0 && selectedIndex < items.count && popup.indexOfSelectedItem != selectedIndex {
            popup.selectItem(at: selectedIndex)
        }
    }
}
