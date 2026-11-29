import SwiftUI

/// One dictation into the plan or the review: his words as the server wrote them down, and the cleaned-up text that went
/// into the field.
struct SpokenKeep: Codable, Equatable, Identifiable {
    var id: Double
    var raw: String
    var clean: String
}

/// The words as spoken, kept on this phone (never in Firestore) until the plan is sealed or the week is closed (Eddie,
/// Nov 16 2026: "let the app keep our raw words, I can compare and take the raw version"). The clean-up removes repeats,
/// and only he can tell a repeat from a point that was dropped.
@MainActor final class Spoken: ObservableObject {
    static let shared = Spoken()
    /// sample data and practice mode keep it in memory only
    private var mem: [String: [SpokenKeep]] = [:]
    @Published private var tick = 0

    static func planKey(_ replan: String?) -> String { "plan." + (replan ?? "new") }
    static func reviewKey(_ weekId: String) -> String { "review." + weekId }
    /// one question's answer; the same question always gives the same key (`hashValue` changes every launch)
    static func answerKey(_ weekId: String, _ q: String) -> String {
        "answer.\(weekId)." + String(q.unicodeScalars.reduce(UInt64(5381)) { ($0 &* 33) ^ UInt64($1.value) }, radix: 36)
    }

    func list(_ key: String, mock: Bool) -> [SpokenKeep] {
        if mock { return mem[key] ?? [] }
        guard let d = UserDefaults.standard.data(forKey: "spoken." + key) else { return [] }
        return (try? JSONDecoder().decode([SpokenKeep].self, from: d)) ?? []
    }

    private func put(_ key: String, _ v: [SpokenKeep], mock: Bool) {
        if mock { mem[key] = v.isEmpty ? nil : v }
        else if v.isEmpty { UserDefaults.standard.removeObject(forKey: "spoken." + key) }
        else if let d = try? JSONEncoder().encode(v) { UserDefaults.standard.set(d, forKey: "spoken." + key) }
        tick += 1
    }

    /// nothing is kept when the clean-up changed nothing; the last 8 dictations of a page are enough
    func add(_ key: String, raw: String, clean: String, mock: Bool) {
        let r = raw.trimmingCharacters(in: .whitespacesAndNewlines), c = clean.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !r.isEmpty, r != c else { return }
        put(key, Array((list(key, mock: mock) + [SpokenKeep(id: Date().timeIntervalSince1970 * 1000, raw: r, clean: c)]).suffix(8)), mock: mock)
    }

    func clear(_ key: String, mock: Bool) { put(key, [], mock: mock) }

    static func words(_ s: String) -> Int { s.split(whereSeparator: { $0.isWhitespace }).count }

    /// `text` with the last place `a` stands replaced by `b`; nil when `a` is no longer there as it was (he edited it)
    static func swapped(_ text: String, from a: String, to b: String) -> String? {
        guard !a.isEmpty, let r = text.range(of: a, options: .backwards) else { return nil }
        return text.replacingCharacters(in: r, with: b)
    }
}

/// Under a dictation card: one line that opens what he said next to what was kept, with the choice to take his own words.
struct SpokenCompare: View {
    @EnvironmentObject var store: Store
    @ObservedObject private var spoken = Spoken.shared
    let key: String
    @Binding var text: String
    @State private var open = false

    var body: some View {
        let items = spoken.list(key, mock: store.isMock)
        if !items.isEmpty {
            Button { Haptic.tick(); open = true } label: {
                Text("Compare with what you said").font(Theme.ui(14)).foregroundStyle(Theme.ac).fullWidth().contentShape(Rectangle())
            }
            .buttonStyle(.plain).padding(.top, 10)
            .accessibilityIdentifier("spokenCompare")
            .sheet(isPresented: $open) {
                SpokenSheet(items: items.reversed(), text: $text)
                    .presentationDetents([.large]).presentationDragIndicator(.visible).presentationCornerRadius(28).presentationBackground(Theme.bg)
            }
        }
    }
}

private struct SpokenSheet: View {
    @Environment(\.dismiss) private var dismiss
    let items: [SpokenKeep]
    @Binding var text: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("What you said").font(Theme.serif(24)).foregroundStyle(Theme.tx)
                ForEach(items) { k in
                    let hasClean = text.contains(k.clean), hasRaw = !hasClean && text.contains(k.raw)
                    VStack(alignment: .leading, spacing: 0) {
                        Eyebrow(text: "As spoken · \(Spoken.words(k.raw)) words", color: Theme.mu, size: 12)
                        Text(k.raw).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.tx).fullWidth().textSelection(.enabled).padding(.top, 8)
                        Eyebrow(text: "Cleaned up · \(Spoken.words(k.clean)) words", color: Theme.mu, size: 12).padding(.top, 20)
                        Text(k.clean).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.mu).fullWidth().textSelection(.enabled).padding(.top, 8)
                        if hasClean || hasRaw {
                            Button {
                                if let t = Spoken.swapped(text, from: hasClean ? k.clean : k.raw, to: hasClean ? k.raw : k.clean) { text = t; Haptic.success(); dismiss() }
                            } label: {
                                Text(hasClean ? "Use as spoken" : "Use cleaned up").caps(16).foregroundStyle(Theme.onAc).frame(maxWidth: .infinity).frame(height: 48)
                                    .background(Theme.ac, in: RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous))
                            }
                            .buttonStyle(.plain).padding(.top, 18)
                            .accessibilityIdentifier(hasClean ? "useSpoken" : "useClean")
                        } else {
                            // he has edited that part since: nothing is swapped under him, but his words can still be copied
                            Text("You changed this part after it was added, so it is left as you have it.").font(Theme.ui(14)).foregroundStyle(Theme.mu).padding(.top, 16)
                        }
                        Button { UIPasteboard.general.string = k.raw; Haptic.tick() } label: {
                            Text("Copy as spoken").caps(15).foregroundStyle(Theme.tx).frame(maxWidth: .infinity).frame(height: 46)
                                .overlay(RoundedRectangle(cornerRadius: Theme.r(14), style: .continuous).stroke(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain).padding(.top, 10)
                    }
                    .padding(.top, 26)
                    if k.id != items.last?.id { Rectangle().fill(Theme.rule).frame(height: 1).padding(.top, 26) }
                }
            }
            .fullWidth().padding(.horizontal, 22).padding(.top, 34).padding(.bottom, 30)
        }
        .background(Theme.bg)
    }
}
