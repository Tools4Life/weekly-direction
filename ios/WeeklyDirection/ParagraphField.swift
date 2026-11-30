import SwiftUI

/// A box for writing paragraphs: Return always starts a new line, on the iPhone's keyboard and on a hardware keyboard
/// (iPhone Mirroring, an iPad keyboard). A `TextField(axis: .vertical)` ends editing on a hardware Return instead, so a
/// vision could not get a blank line between paragraphs (Eddie, Nov 30 2026). It grows with the text, from `minLines`
/// up to `maxLines` (then it scrolls inside itself), like the vertical text field it replaces.
struct ParagraphField: View {
    @Binding var text: String
    var placeholder = ""
    var font: Font
    var lineSpacing: CGFloat = 6
    var minLines = 1
    /// nil: grows with the text without a limit
    var maxLines: Int?
    var focus: FocusState<Bool>.Binding?

    var body: some View {
        ZStack(alignment: .topLeading) {
            // the box's height: the same text set the same way, never shown
            Text(Self.sizing(text, minLines: minLines))
                .font(font).lineSpacing(lineSpacing).lineLimit(maxLines)
                .fullWidth().hidden().accessibilityHidden(true)
            if text.isEmpty, !placeholder.isEmpty {
                Text(placeholder).font(font).lineSpacing(lineSpacing).foregroundStyle(Theme.mu2)
                    .fullWidth().allowsHitTesting(false).accessibilityHidden(true)
            }
            editor
                // UITextView's own insets (5 pt each side, 8 pt top and bottom), so the text sits where the sizing text is
                .padding(.horizontal, -5).padding(.vertical, -8)
        }
    }

    @ViewBuilder private var editor: some View {
        let e = TextEditor(text: $text)
            .font(font).lineSpacing(lineSpacing)
            .scrollContentBackground(.hidden).background(Color.clear)
            .scrollDisabled(maxLines == nil)
            .accessibilityLabel(placeholder)
        if let focus { e.focused(focus) } else { e }
    }

    /// the text the height is measured from: at least `minLines` lines, and a last empty line counts as a line
    static func sizing(_ text: String, minLines: Int) -> String {
        var s = text.isEmpty ? " " : text
        if s.hasSuffix("\n") { s += " " }
        let lines = s.components(separatedBy: "\n").count
        if lines < minLines { s += String(repeating: "\n ", count: minLines - lines) }
        return s
    }
}
