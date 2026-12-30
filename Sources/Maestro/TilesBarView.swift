import AppKit
import MaestroCore
import SwiftUI

/// Whether Cmd is held down; the tiles show their shortcut meanwhile (R38).
@MainActor @Observable final class CommandKeyState {
    var isDown = false
}

/// The bar of project tiles, with the inactive dropdown and the + on the right.
struct TilesBarView: View {
    static let height: CGFloat = 67

    let store: ProjectStore
    let tracker: AttentionTracker
    let icons: IconStore
    let info: ProjectInfoStore
    let commandKey: CommandKeyState
    let janitor: JanitorState
    unowned let actions: MainWindowController

    var body: some View {
        HStack(spacing: 2) {
            // Always there and never part of the project tiles: no shortcut, no context menu (R82).
            JanitorTile(isSelected: janitor.isShown, hasIssues: JanitorIssue.needsAttention(janitor.issues))
                .onTapGesture { actions.showJanitor() }
            Rectangle().fill(Color(hex: "#D0D7DE")).frame(width: 1).padding(.vertical, 8).padding(.horizontal, 3)
            ForEach(Array(store.barProjects.enumerated()), id: \.element.id) { index, project in
                TileView(project: project, icon: icons.images[project.id],
                         shortcut: commandKey.isDown ? Self.shortcut(forTile: index) : "",
                         isRunning: store.status(of: project.id) == .running, isSelected: store.selectedID == project.id,
                         attention: tracker.state(of: project.id), dot: info.info(project.id).git?.dot)
                    .onTapGesture { actions.select(project.id) }
                    .contextMenu { contextMenu(for: project) }
            }
            Spacer(minLength: 0)
            // Always in view, so a closed strip can be opened again; dark while the strip shows.
            Button { actions.toggleStrip(nil) } label: {
                Image(systemName: "rectangle.topthird.inset.filled")
                    .foregroundStyle(TileView.ink.opacity(info.isOpen ? 1 : 0.35))
            }
            .buttonStyle(.borderless)
            .disabled(store.selectedID == nil)
            .help("Projectstrook (Cmd+I)")
            Menu {
                ForEach(store.inactiveProjects) { project in
                    Menu(project.name) {
                        Button("Terugzetten") { store.setStatus(.active, for: project.id) }
                        Button("Verwijderen") { actions.remove(project.id) }
                        openInFinderButton(for: project)
                    }
                }
            } label: {
                Image(systemName: "archivebox")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(store.inactiveProjects.isEmpty)
            .help("Inactieve projecten")
            Button(action: actions.addProject) { Image(systemName: "plus") }
                .buttonStyle(.borderless)
                .help("Project toevoegen")
        }
        .padding(.horizontal, 4)
        .frame(height: Self.height)
        .background(Color(hex: "#ECEEF1"))
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder private func contextMenu(for project: Project) -> some View {
        if store.status(of: project.id) == .running {
            Button("Stoppen") { actions.stop(project.id) }
            Button("Afsluiten") { actions.clearAndStop(project.id) }
        }
        Button("Naar inactief") { actions.deactivate(project.id) }
        if store.status(of: project.id) != .running {
            Button("Verwijderen") { actions.remove(project.id) }
        }
        Divider()
        openInFinderButton(for: project)
        Button("Hernoemen…") { actions.rename(project.id) }
        Menu("Icoon") {
            Button("Kies afbeelding…") { actions.chooseIcon(project.id) }
            Button("Website…") { actions.editWebsite(project.id) }
            Button("Opnieuw zoeken") { icons.searchAgain(project.id) }.disabled(project.iconState == .custom)
            Button("Icoon weghalen") { icons.remove(project.id) }.disabled(icons.images[project.id] == nil)
        }
        // The color shows only behind the initials (R35).
        if icons.images[project.id] == nil {
            Menu("Kleur") {
                ForEach(Array(ColorPalette.colors.enumerated()), id: \.element) { index, hex in
                    Button { store.setColor(hex, for: project.id) } label: {
                        Label { Text("Kleur \(index + 1)") } icon: { Image(nsImage: Self.swatch(hex)) }
                    }
                }
            }
        }
    }

    private func openInFinderButton(for project: Project) -> some View {
        Button("Open in Finder") { NSWorkspace.shared.open(URL(fileURLWithPath: project.path)) }
    }

    /// The key that selects a tile together with Cmd: 1...9, 0, then the same with Option (R16).
    private static func shortcut(forTile index: Int) -> String {
        index < 20 ? (index < 10 ? "" : "⌥") + String((index + 1) % 10) : ""
    }

    private static func swatch(_ hex: String) -> NSImage {
        NSImage(size: NSSize(width: 12, height: 12), flipped: false) { rect in
            NSColor(Color(hex: hex)).setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
    }
}

/// One tile: the icon area with the name below it; greyed when nothing runs, white with a dark line when selected.
private struct TileView: View {
    let project: Project
    let icon: NSImage?
    let shortcut: String
    let isRunning: Bool
    let isSelected: Bool
    let attention: AttentionState
    let dot: GitDot?

    static let ink = Color(hex: "#24292F")

    var body: some View {
        VStack(spacing: 2) {
            IconArea(project: project, icon: icon)
                .grayscale(isRunning ? 0 : 1)
                .opacity(isRunning ? 1 : 0.45)
                .overlay {
                    if !shortcut.isEmpty {
                        Text(shortcut)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Self.ink.opacity(0.6), in: IconArea.shape)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    // Half over the corner of the icon area.
                    Group {
                        if attention == .waiting { WaitingDot() }
                        if attention == .busy { BusySpinner() }
                    }
                    .offset(x: 7, y: -7)
                }
                .overlay(alignment: .bottomTrailing) {
                    // After the dimming, so the dot keeps its color on a tile that does not run.
                    if let dot { GitDotMark(dot: dot).offset(x: 3, y: 3) }
                }
            Text(project.name)
                .font(.system(size: 10, weight: isSelected ? .bold : .regular))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(Self.ink.opacity(isRunning ? 1 : 0.5))
                .padding(.horizontal, 2)
        }
        .frame(minWidth: 44, maxWidth: 64, maxHeight: .infinity)
        .background { if isSelected { SelectedBackground() } }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .help(project.name)
    }
}

/// The fixed tile that shows the Janitor page: the broom with the name below it, in the shape of a project tile;
/// greyed like a project that does not run when no issue is open.
private struct JanitorTile: View {
    /// The broom of the icon of the Janitor project (`icons/janitor.svg`), on red instead of teal.
    private static let icon = NSImage(data: Data("""
        <svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 128 128'>
        <defs><linearGradient id='g' x1='0' y1='0' x2='1' y2='1'>
        <stop offset='0' stop-color='#F0605A'/><stop offset='1' stop-color='#A8201A'/></linearGradient></defs>
        <rect width='128' height='128' fill='url(#g)'/>
        <g transform='translate(2 -5) rotate(35 64 64)'>
        <rect x='60' y='6' width='8' height='66' rx='4' fill='#C98A4B' stroke='#8A5A2B' stroke-width='1.5'/>
        <path d='M50 72 H78 L94 118 H34 Z' fill='#F4CF5A' stroke='#B8891F' stroke-width='1.5' stroke-linejoin='round'/>
        <g stroke='#B8891F' stroke-width='1.6' stroke-linecap='round'>
        <path d='M56 80 L45 116'/><path d='M61 80 L56 116'/><path d='M67 80 L72 116'/><path d='M72 80 L83 116'/></g>
        <rect x='47' y='67' width='34' height='11' rx='3.5' fill='#B5462F'/>
        <path d='M49 72.5 H79' stroke='#7F2A1A' stroke-width='1.5'/>
        </g>
        </svg>
        """.utf8)) ?? NSImage()

    let isSelected: Bool
    let hasIssues: Bool

    var body: some View {
        VStack(spacing: 2) {
            Image(nsImage: Self.icon).resizable().interpolation(.high)
                .frame(width: 36, height: 36)
                .clipShape(IconArea.shape)
                .grayscale(hasIssues ? 0 : 1)
                .opacity(hasIssues ? 1 : 0.45)
            Text("Janitor")
                .font(.system(size: 10, weight: isSelected ? .bold : .regular))
                .foregroundStyle(TileView.ink.opacity(hasIssues ? 1 : 0.5))
        }
        .frame(width: 52)
        .frame(maxHeight: .infinity)
        .background { if isSelected { SelectedBackground() } }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .help("Janitor-issues")
    }
}

/// White with a dark line below it: the tile that is in view.
private struct SelectedBackground: View {
    var body: some View {
        Color.white
            .overlay(alignment: .bottom) { Rectangle().fill(TileView.ink).frame(height: 3) }
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

/// The square of a tile: the icon, or without one the initials on the project color.
private struct IconArea: View {
    static let shape = RoundedRectangle(cornerRadius: 7)

    let project: Project
    let icon: NSImage?

    var body: some View {
        ZStack {
            if let icon {
                Image(nsImage: icon).resizable().interpolation(.high)
            } else {
                Color(hex: project.color)
                Text(project.initials)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(TileView.ink)
            }
        }
        .frame(width: 36, height: 36)
        .clipShape(Self.shape)
    }
}

/// The signal the product is about: Claude waits for HP.
private struct WaitingDot: View {
    @State private var isDimmed = false

    var body: some View {
        Circle()
            .fill(Color(hex: "#CF222E"))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
            .frame(width: 14, height: 14)
            .scaleEffect(isDimmed ? 0.6 : 1)
            .fixedSize()
            .onAppear {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { isDimmed = true }
            }
    }
}

/// Work that is not on the remote: orange when it is not committed, yellow when it is not pushed.
private struct GitDotMark: View {
    let dot: GitDot

    var body: some View {
        Circle()
            .fill(Color(hex: dot == .uncommitted ? "#BC4C00" : "#D4A72C"))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
            .frame(width: 9, height: 9)
    }
}

private struct BusySpinner: View {
    @State private var isTurned = false

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.7)
            .stroke(TileView.ink, lineWidth: 2)
            .frame(width: 9, height: 9)
            .rotationEffect(.degrees(isTurned ? 360 : 0))
            .frame(width: 14, height: 14)
            .background(.white, in: Circle())
            .fixedSize()
            .onAppear {
                withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) { isTurned = true }
            }
    }
}

extension Color {
    /// A color from '#RRGGBB'; gray when the text is not a color.
    init(hex: String) {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0x808080
        self.init(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
                  blue: Double(value & 0xFF) / 255)
    }
}
