import SwiftUI
import UIKit

/// A box for writing paragraphs: Return always starts a new line, on the iPhone's keyboard and on a hardware keyboard
/// (iPhone Mirroring, an iPad keyboard). A `TextField(axis: .vertical)` ends editing on a hardware Return instead, so a
/// vision could not get a blank line between paragraphs (Eddie, Nov 30 2026).
///
/// It is a UITextView that measures its own text, so the box is exactly as tall as what is written, from `minLines` up to
/// `maxLines`; only past `maxLines` does it scroll inside itself. (A TextEditor sized by a hidden copy of the text was
/// tried first: the two wrapped differently, so the box scrolled inside itself on Return and then caught the page's
/// scrolling. Build 30, Nov 30 2026.)
struct ParagraphField: View {
    @Binding var text: String
    var placeholder = ""
    /// a Fraunces face, as `Theme.serif` uses
    var fontName = "Fraunces-Regular"
    var size: CGFloat
    var lineSpacing: CGFloat = 6
    var minLines = 1
    /// nil: grows with the text without a limit
    var maxLines: Int?
    /// true puts the cursor in it (and is set while it has the cursor)
    var focused: Binding<Bool>?

    var body: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty, !placeholder.isEmpty {
                Text(placeholder).font(.custom(fontName, size: size)).lineSpacing(lineSpacing).foregroundStyle(Theme.mu2)
                    .fullWidth().allowsHitTesting(false).accessibilityHidden(true)
            }
            TextBox(text: $text, font: UIFont(name: fontName, size: size) ?? .systemFont(ofSize: size), lineSpacing: lineSpacing,
                    minLines: minLines, maxLines: maxLines, focused: focused, label: placeholder)
        }
    }
}

private struct TextBox: UIViewRepresentable {
    @Binding var text: String
    let font: UIFont
    let lineSpacing: CGFloat
    let minLines: Int
    let maxLines: Int?
    let focused: Binding<Bool>?
    let label: String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let v = UITextView()
        v.delegate = context.coordinator
        v.backgroundColor = .clear
        v.textContainerInset = .zero
        v.textContainer.lineFragmentPadding = 0
        v.isScrollEnabled = false
        v.adjustsFontForContentSizeCategory = false
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.accessibilityLabel = label
        v.typingAttributes = attributes
        v.attributedText = NSAttributedString(string: text, attributes: attributes)
        return v
    }

    func updateUIView(_ v: UITextView, context: Context) {
        context.coordinator.parent = self
        if v.text != text {
            let sel = v.selectedRange
            v.attributedText = NSAttributedString(string: text, attributes: attributes)
            v.selectedRange = NSRange(location: min(sel.location, (text as NSString).length), length: 0)
        }
        v.typingAttributes = attributes
        if let focused {
            if focused.wrappedValue, !v.isFirstResponder { DispatchQueue.main.async { v.becomeFirstResponder() } }
            else if !focused.wrappedValue, v.isFirstResponder { DispatchQueue.main.async { v.resignFirstResponder() } }
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView v: UITextView, context: Context) -> CGSize? {
        let w = proposal.width ?? 300
        let content = v.sizeThatFits(CGSize(width: w, height: .greatestFiniteMagnitude)).height
        let line = font.lineHeight + lineSpacing
        let minH = ceil(line * CGFloat(minLines) - lineSpacing)
        var h = max(content, minH)
        var scroll = false
        if let maxLines {
            let maxH = ceil(line * CGFloat(maxLines) - lineSpacing)
            if h > maxH { h = maxH; scroll = true }
        }
        if v.isScrollEnabled != scroll { DispatchQueue.main.async { v.isScrollEnabled = scroll } }
        return CGSize(width: w, height: h)
    }

    private var attributes: [NSAttributedString.Key: Any] {
        let p = NSMutableParagraphStyle()
        p.lineSpacing = lineSpacing
        return [.font: font, .paragraphStyle: p, .foregroundColor: UIColor(Theme.tx)]
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TextBox
        init(_ p: TextBox) { parent = p }
        func textViewDidChange(_ v: UITextView) {
            parent.text = v.text
            // the box grows with the text: SwiftUI measures it again
            v.invalidateIntrinsicContentSize()
        }
        func textViewDidBeginEditing(_ v: UITextView) { if parent.focused?.wrappedValue == false { parent.focused?.wrappedValue = true } }
        func textViewDidEndEditing(_ v: UITextView) { if parent.focused?.wrappedValue == true { parent.focused?.wrappedValue = false } }
    }
}
