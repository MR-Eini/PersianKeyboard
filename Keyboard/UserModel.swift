import Foundation

/// Words and word pairs learned from the user's own typing. Stored only inside the
/// extension's private container; nothing leaves the phone.
final class UserModel {
    private struct Store: Codable {
        var words: [String: Int] = [:]
        var pairs: [String: [String: Int]] = [:]
    }
    private var store = Store()
    private(set) var keys: [String: [UInt8]] = [:]
    private let url: URL?
    private var dirty = false

    init(url: URL?) {
        self.url = url
        if let url = url, let d = try? Data(contentsOf: url), let s = try? JSONDecoder().decode(Store.self, from: d) { store = s }
        for w in store.words.keys { keys[w] = Lexicon.key(w) }
    }

    var words: [String: Int] { store.words }
    func count(_ w: String) -> Int { store.words[w] ?? 0 }
    func followers(of w: String) -> [String: Int] { store.pairs[w] ?? [:] }

    func learn(_ word: String, after previous: String?, weight: Int = 1) {
        guard word.unicodeScalars.count <= 56, let k = Lexicon.key(word), word.count <= 28 else { return }
        store.words[word, default: 0] += weight
        keys[word] = k
        if let p = previous, p.unicodeScalars.count <= 56, Lexicon.key(p) != nil {
            if store.pairs[p] != nil || store.pairs.count < 6000 {
                store.pairs[p, default: [:]][word, default: 0] += 1
                if let followers = store.pairs[p], followers.count > 16 {
                    store.pairs[p] = Dictionary(uniqueKeysWithValues: followers.sorted { $0.value > $1.value }.prefix(12).map { ($0.key, $0.value) })
                }
            }
        }
        dirty = true
        if store.words.count > 6000 { prune() }
    }
    func forget(_ word: String) {
        store.words[word] = nil; keys[word] = nil; dirty = true
    }
    func reset() { store = Store(); keys = [:]; dirty = true; save() }

    private func prune() {
        let keep = store.words.sorted { $0.value > $1.value }.prefix(4000)
        store.words = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, max(1, $0.value / 2)) })
        store.pairs = store.pairs.filter { store.words[$0.key] != nil }
        keys = keys.filter { store.words[$0.key] != nil }
    }
    func save() {
        guard dirty, let url = url, let d = try? JSONEncoder().encode(store) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try d.write(to: url, options: .atomic)
            dirty = false
        } catch { dirty = true }
    }
}
