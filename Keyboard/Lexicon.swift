import Foundation

/// Read-only, memory-mapped word list. Words are sorted by a folded key (no half-space,
/// no diacritics, آ = ا) so the sorted array can be walked like a trie.
final class Lexicon {
    static let alphabet = Array("ابپتثجچحخدذرزژسشصضطظعغفقکگلمنوهیءئؤ".unicodeScalars)
    static let codes: [Unicode.Scalar: UInt8] = {
        var d = [Unicode.Scalar: UInt8]()
        for (i, c) in alphabet.enumerated() { d[c] = UInt8(i + 1) }
        for c in "آأإ".unicodeScalars { d[c] = d["ا"] }
        for c in "ةۀ".unicodeScalars { d[c] = d["ه"] }
        for c in "يى".unicodeScalars { d[c] = d["ی"] }
        d["ك"] = d["ک"]
        return d
    }()
    static func isIgnorable(_ s: Unicode.Scalar) -> Bool {
        s.value == 0x200C || (0x064B...0x0655).contains(s.value) || s.value == 0x0670 || s.value == 0x0640
    }
    static func isWordScalar(_ s: Unicode.Scalar) -> Bool { codes[s] != nil || isIgnorable(s) }

    /// nil when the text contains anything other than Persian letters.
    static func key(_ word: String) -> [UInt8]? {
        var out = [UInt8]()
        for s in word.unicodeScalars where !isIgnorable(s) {
            guard let c = codes[s] else { return nil }
            out.append(c)
        }
        return out.isEmpty ? nil : out
    }

    private let data: NSData          // keeps the mapping alive
    private let base: UnsafeRawPointer
    let count: Int
    private let contextCount: Int
    private let keyOff, wordOff, ctx, ctxOff, bigrams, starts: UnsafePointer<UInt32>
    private let freq, keys, words: UnsafePointer<UInt8>
    private let startCount: Int

    // A valid empty FBK1 index. The editor still works if resources are missing.
    static let empty: Lexicon = {
        let header: [UInt32] = [0x314B4246, 0, 0, 0, 52, 56, 60, 60, 60, 60, 60, 64, 64, 0, 0, 0]
        return header.withUnsafeBytes { Lexicon(data: Data($0))! }
    }()

    static func load(from url: URL?) -> Lexicon {
        guard let url = url, let bytes = try? Data(contentsOf: url, options: .mappedIfSafe),
              let dictionary = Lexicon(data: bytes) else { return empty }
        return dictionary
    }

    init?(data d: Data) {
        data = d as NSData
        guard data.length >= 64 else { return nil }
        base = data.bytes
        let h = base.assumingMemoryBound(to: UInt32.self)
        guard h[0] == 0x314B_4246 else { return nil }
        count = Int(h[1]); contextCount = Int(h[2]); startCount = Int(h[3])
        // Validate lengths before using the mapped file's offsets as pointers.
        let offsets = (4...12).map { Int(h[$0]) } + [data.length]
        guard offsets[0] == 52 else { return nil }
        for i in 0..<9 {
            guard offsets[i] % 4 == 0, offsets[i] <= offsets[i+1] else { return nil }
        }
        let sizes = (0..<9).map { offsets[$0+1] - offsets[$0] }
        guard sizes[0] == 4 * (count + 1), sizes[1] == sizes[0], sizes[2] >= count,
              sizes[5] == 4 * contextCount, sizes[6] == 4 * (contextCount + 1),
              sizes[7] % 4 == 0, sizes[8] == 4 * startCount else { return nil }
        let b = base
        func u32(_ i: Int) -> UnsafePointer<UInt32> { (b + Int(h[4 + i])).assumingMemoryBound(to: UInt32.self) }
        func u8(_ i: Int) -> UnsafePointer<UInt8> { (b + Int(h[4 + i])).assumingMemoryBound(to: UInt8.self) }
        keyOff = u32(0); wordOff = u32(1); freq = u8(2); keys = u8(3); words = u8(4)
        ctx = u32(5); ctxOff = u32(6); bigrams = u32(7); starts = u32(8)
        guard keyOff[0] == 0, wordOff[0] == 0, ctxOff[0] == 0,
              Int(keyOff[count]) <= sizes[3], Int(wordOff[count]) <= sizes[4],
              Int(ctxOff[contextCount]) == sizes[7] / 4 else { return nil }
        for i in 0..<count where keyOff[i] >= keyOff[i+1] || wordOff[i] >= wordOff[i+1] { return nil }
        for i in 0..<contextCount where ctxOff[i] > ctxOff[i+1] || Int(ctx[i]) >= count { return nil }
        for i in 0..<(sizes[7] / 4) where Int(bigrams[i] & 0xFF_FFFF) >= count { return nil }
        for i in 0..<startCount where Int(starts[i]) >= count { return nil }
    }

    func word(_ i: Int) -> String {
        let a = Int(wordOff[i]), n = Int(wordOff[i + 1]) - a
        return String(decoding: UnsafeBufferPointer(start: words + a, count: n), as: UTF8.self)
    }
    func frequency(_ i: Int) -> Int { Int(freq[i]) }
    func keyLength(_ i: Int) -> Int { Int(keyOff[i + 1] - keyOff[i]) }

    /// Byte of entry `i` at `depth`; 0 past the end, which sorts first.
    private func byte(_ i: Int, _ depth: Int) -> UInt8 {
        depth < keyLength(i) ? keys[Int(keyOff[i]) + depth] : 0
    }

    /// Narrows a range that shares `depth` leading letters to the entries whose next letter is `c`.
    func child(_ r: Range<Int>, _ depth: Int, _ c: UInt8) -> Range<Int> {
        var lo = r.lowerBound, hi = r.upperBound
        while lo < hi { let m = (lo + hi) / 2; if byte(m, depth) < c { lo = m + 1 } else { hi = m } }
        let start = lo
        hi = r.upperBound
        while lo < hi { let m = (lo + hi) / 2; if byte(m, depth) <= c { lo = m + 1 } else { hi = m } }
        return start..<lo
    }
    func range(prefix k: [UInt8]) -> Range<Int> {
        var r = 0..<count
        for (d, c) in k.enumerated() { r = child(r, d, c); if r.isEmpty { break } }
        return r
    }
    /// Entries whose key is exactly `k`, most frequent first.
    func exact(_ k: [UInt8]) -> Range<Int> { child(range(prefix: k), k.count, 0) }

    /// Index of a word as spelled, or nil.
    func index(of word: String) -> Int? {
        guard let k = Lexicon.key(word) else { return nil }
        return exact(k).first { self.word($0) == word }
    }

    func followers(of index: Int) -> [(index: Int, score: Int)] {
        var lo = 0, hi = contextCount
        while lo < hi { let m = (lo + hi) / 2; if Int(ctx[m]) < index { lo = m + 1 } else { hi = m } }
        guard lo < contextCount, Int(ctx[lo]) == index else { return [] }
        return (Int(ctxOff[lo])..<Int(ctxOff[lo + 1])).map { (Int(bigrams[$0] & 0xFF_FFFF), Int(bigrams[$0] >> 24)) }
    }
    var sentenceStarts: [Int] { (0..<startCount).map { Int(starts[$0]) } }
}
