import AppKit
import MaestroCore
import SwiftUI

/// The text of the command bar, one list for every project, kept in the support folder.
@MainActor @Observable final class CommandBarState {
    private let supportFolder: URL
    /// The text exactly as HP typed it; the buttons are its parse.
    private(set) var text: String

    init(supportFolder: URL) {
        self.supportFolder = supportFolder
        text = CommandBar.read(in: supportFolder)
    }

    /// Stores the text; the bar draws its buttons again.
    func save(_ text: String) {
        CommandBar.write(text, in: supportFolder)
        self.text = text
    }
}

/// The bar below the Claude column: a button per command, and the edit button on the right.
struct CommandBarView: View {
    static let height: CGFloat = 30

    let state: CommandBarState
    unowned let actions: MainWindowController

    var body: some View {
        HStack(spacing: 0) {
            // Buttons that do not fit scroll sideways, so the bar keeps its height and the edit button its place.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(CommandBar.parse(state.text).enumerated()), id: \.offset) { _, button in
                        if button.separated { Divider().frame(height: 16).padding(.horizontal, 2) }
                        if let color = button.color {
                            commandButton(button).buttonStyle(ColoredButtonStyle(hex: color))
                        } else {
                            commandButton(button)
                        }
                    }
                }
                .padding(.horizontal, 6)
            }
            Button(action: actions.editCommands) { Image(systemName: "pencil") }
                .buttonStyle(.borderless)
                .help("Knoppen bewerken")
                .padding(.horizontal, 8)
        }
        .controlSize(.small)
        .focusable(false)
        .frame(height: Self.height)
        .background(Color(hex: "#F6F8FA"))
        .overlay(alignment: .top) { Rectangle().fill(Color(hex: "#D0D7DE")).frame(height: 1) }
        .environment(\.colorScheme, .light)
    }

    private func commandButton(_ button: CommandButton) -> some View {
        Button(button.title) { actions.runCommand(button.command) }.help(button.command)
    }
}

/// A button in its own color, with black or white text by how light the color is.
private struct ColoredButtonStyle: ButtonStyle {
    let hex: String

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 5)
        return configuration.label
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .foregroundStyle(CommandBar.isLight(hex) ? Color.black : Color.white)
            .background(shape.fill(Color(hex: hex)).opacity(configuration.isPressed ? 0.7 : 1))
            .overlay(shape.stroke(Color.black.opacity(0.15)))
    }
}

/// The Claude column with the command bar below it. The bar is no pane of the column, so it gets no divider
/// and the shares of the column stay those of its panes.
final class ClaudeColumnView: NSView {
    private let column: NSView
    private let bar: NSView

    init(column: NSView, bar: NSView) {
        self.column = column
        self.bar = bar
        super.init(frame: .zero)
        [column, bar].forEach(addSubview)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        (bar.frame, column.frame) = bounds.divided(atDistance: CommandBarView.height, from: .minYEdge)
    }
}
