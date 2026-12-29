import Foundation

struct Suggestions: Equatable {
    var items: [String] = []
    /// Set only when the engine is confident enough to replace the typed word on space.
    var autocorrection: String?
}

final class Suggester {
    let lexicon: Lexicon
    private let personal: UserModel
    private let anonymous = UserModel(url: nil)
    var usePersonalData = true
    var user: UserModel { usePersonalData ? personal : anonymous }

    // Curated collocations supplement sparse corpus counts. Only the suggestion
    // strip sees these hints. They can never authorize an automatic edit.
    private static let phrases: [String: [String]] = [
        "تغییر": ["اقلیم", "کرده"], "تغییرات": ["اقلیمی"], "منابع": ["آب", "طبیعی"],
        "مدیریت": ["منابع", "آب"], "مدل": ["هیدرولوژیکی", "سازی"],
        "حوضه": ["آبریز"], "آب": ["و", "زیرزمینی"], "محیط": ["زیست"],
        "دانشگاه": ["تهران", "ورشو"], "با": ["تشکر", "احترام"],
        "سلام": ["خوبی", "وقت"], "وقت": ["بخیر"], "صبح": ["بخیر"],
        "خسته": ["نباشید"], "ممنون": ["از"], "خیلی": ["ممنون", "خوب"]
    ]
    private let neighbours: [[UInt8]]        // keys next to each letter on the keyboard
    private let soundalikes: [[UInt8]]       // س ص ث and similar

    init(lexicon: Lexicon, user: UserModel) {
        self.lexicon = lexicon; self.personal = user
        let n = Lexicon.alphabet.count + 1
        var near = [[UInt8]](repeating: [], count: n), same = near
        var pos = [(UInt8, Double, Double)]()
        for (r, row) in KeyLayout.persianRows.enumerated() {
            for (i, s) in row.enumerated() {
                guard let c = Lexicon.codes[s.unicodeScalars.first!] else { continue }
                let width = r == 2 ? 10.6 : Double(row.count)
                pos.append((c, (Double(i) + 0.5) * 12 / width, Double(r)))
            }
        }
        for a in pos { for b in pos where a.0 != b.0 && abs(a.1 - b.1) < 1.2 && abs(a.2 - b.2) <= 1 { near[Int(a.0)].append(b.0) } }
        for g in ["سصث", "زذضظ", "تط", "هح", "قغ", "اع", "ئعء", "یئ", "وؤ"] {
            let cs = g.unicodeScalars.compactMap { Lexicon.codes[$0] }
            for a in cs { same[Int(a)] += cs.filter { $0 != a && !same[Int(a)].contains($0) } }
        }
        neighbours = near; soundalikes = same
    }

    // MARK: Public

    func isKnown(_ w: String) -> Bool { lexicon.index(of: w) != nil || user.count(w) >= 2 }

    func nextWords(after previous: String?, limit: Int = 3) -> [String] {
        var score = [String: Int]()
        if let p = previous {
            for (w, c) in user.followers(of: p) { score[w] = 90 + min(c, 20) * 25 }
            if let i = lexicon.index(of: p) {
                for f in lexicon.followers(of: i) { score[lexicon.word(f.index), default: 0] += f.score }
            }
        }
        if let p = previous, let hints = Self.phrases[p] {
            for (i, w) in hints.enumerated() {
                score[w] = max(score[w] ?? 0, 260 - i * 36)
            }
        }
        var out = ranked(score).prefix(limit).map { $0 }
        for i in lexicon.sentenceStarts where out.count < limit {
            let w = lexicon.word(i)
            if w != previous && !out.contains(w) { out.append(w) }
        }
        return out
    }

    func suggest(typed: String, previous: String?, autocorrect: Bool, limit: Int = 3) -> Suggestions {
        guard let k = Lexicon.key(typed) else { return Suggestions(items: typed.isEmpty ? [] : [typed]) }
        var context = [String: Int]()
        if let p = previous {
            if let i = lexicon.index(of: p) { for f in lexicon.followers(of: i) { context[lexicon.word(f.index)] = 25 + f.score / 3 } }
            for (w, c) in user.followers(of: p) { context[w, default: 0] += 30 + min(c, 10) * 6 }
        }
        func bonus(_ w: String) -> Int { (context[w] ?? 0) + min(user.count(w), 12) * 5 }

        guard k.count <= 40 else { return Suggestions(items: [typed]) }
        var score = [String: Int]()
        func offer(_ w: String, _ s: Int) { if s > (score[w] ?? Int.min) { score[w] = s } }

        // Same letters (this is where the half-space and آ get fixed), then completions.
        let exact = lexicon.exact(k)
        for i in exact { let w = lexicon.word(i); offer(w, lexicon.frequency(i) + 45 + bonus(w)) }
        let prefixed = lexicon.range(prefix: k)
        for i in top(prefixed, k.count, 24) {
            let w = lexicon.word(i)
            offer(w, lexicon.frequency(i) - 8 - 4 * (lexicon.keyLength(i) - k.count) + bonus(w))
        }
        for w in context.keys {   // likely followers can be rarer than the 24 most frequent completions
            guard let wk = Lexicon.key(w), wk.count > k.count, wk.starts(with: k) else { continue }
            offer(w, (lexicon.index(of: w).map(lexicon.frequency) ?? 90) - 8 - 4 * (wk.count - k.count) + bonus(w))
        }
        for (w, wk) in user.keys where user.count(w) >= 2 && wk.starts(with: k) {
            offer(w, (lexicon.index(of: w).map(lexicon.frequency) ?? 90) - 4 * (wk.count - k.count) + bonus(w))
        }

        // Spelling corrections.
        var corrections = [(word: String, score: Int, cost: Int)]()
        if k.count >= 3 {
            var best = [Int: Int]()
            fuzzy(k, 0, 0..<lexicon.count, 0, 0, false) { r, depth, cost in
                for i in self.lexicon.child(r, depth, 0) where cost < best[i] ?? Int.max { best[i] = cost }
                if k.count >= 4 && prefixed.isEmpty && r.count < 4000 {
                    for i in self.top(r, depth, 3) {
                        let w = self.lexicon.word(i)
                        offer(w, self.lexicon.frequency(i) - cost - 25 - 4 * (self.lexicon.keyLength(i) - depth) + bonus(w))
                    }
                }
            }
            for (i, cost) in best where cost > 0 {
                let w = lexicon.word(i)
                corrections.append((w, lexicon.frequency(i) - cost + bonus(w), cost))
            }
            corrections.sort { ($0.score, $1.word) > ($1.score, $0.word) }
            for c in corrections.prefix(6) { offer(c.word, c.score) }
        }

        var result = Suggestions()
        let known = lexicon.index(of: typed) != nil || user.count(typed) >= 1
        // A half-space or vowel mark was put there on purpose.
        let deliberate = typed.unicodeScalars.contains(where: Lexicon.isIgnorable)
        // A listed but very rare spelling (اب) yields to a far more common one with the same letters (آب).
        let rare = known && user.count(typed) == 0 && exact.first.map {
            lexicon.frequency($0) - (lexicon.index(of: typed).map(lexicon.frequency) ?? 0) >= 50 } == true
        if autocorrect && (!known || rare) && !deliberate {
            if let i = exact.first, lexicon.frequency(i) >= 40 {
                result.autocorrection = lexicon.word(i)
            } else if exact.isEmpty, k.count >= 4, let c = corrections.first, c.cost <= 65, c.score >= (k.count == 4 ? 80 : k.count < 7 ? 60 : 15),
                      !isInflected(k, of: c.word),
                      corrections.count < 2 || c.score - corrections[1].score >= 12 {
                result.autocorrection = c.word
            }
        }
        if let p = previous, let hints = Self.phrases[p] {
            for (i, w) in hints.enumerated() {
                if let wk = Lexicon.key(w), wk.count > k.count, wk.starts(with: k) { offer(w, 320 - i * 25) }
            }
        }
        var items = ranked(score).filter { $0 != typed }
        if let a = result.autocorrection { items.removeAll { $0 == a }; items.insert(a, at: 0) }
        // The typed text itself is always one of the choices.
        result.items = Array(items.prefix(limit - 1))
        result.items.insert(typed, at: known && result.autocorrection == nil ? 0 : min(1, result.items.count))
        return result
    }

    // MARK: Internals

    /// "کامنتش" is an unlisted form of "کامنت", not a slip.
    private func isInflected(_ k: [UInt8], of word: String) -> Bool {
        guard let w = Lexicon.key(word), k.count == w.count + 1, k.starts(with: w), k.last != w.last else { return false }
        return Lexicon.key("متشیناوه")!.contains(k.last!)
    }

    private func ranked(_ s: [String: Int]) -> [String] {
        s.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map { $0.key }
    }

    /// Best entries of a range by frequency minus length penalty.
    private func top(_ r: Range<Int>, _ depth: Int, _ limit: Int) -> [Int] {
        var heap = [(s: Int, i: Int)](); heap.reserveCapacity(limit + 1)
        for i in r {
            let s = lexicon.frequency(i) - 4 * (lexicon.keyLength(i) - depth)
            if heap.count == limit && s <= heap[limit - 1].s { continue }
            var j = heap.count
            while j > 0 && heap[j - 1].s < s { j -= 1 }
            heap.insert((s, i), at: j)
            if heap.count > limit { heap.removeLast() }
        }
        return heap.map { $0.i }
    }

    /// Walks the word list allowing one slip (wrong, missing, extra or swapped letter)
    /// or up to three sound-alike letters.
    private func fuzzy(_ k: [UInt8], _ pos: Int, _ r: Range<Int>, _ depth: Int, _ cost: Int, _ slipped: Bool,
                       _ found: (Range<Int>, Int, Int) -> Void) {
        if r.isEmpty { return }
        if pos == k.count {
            found(r, depth, cost)
            if !slipped && cost == 0 {      // last letter missing
                for c in 1...UInt8(Lexicon.alphabet.count) { found(lexicon.child(r, depth, c), depth + 1, 65) }
            }
            return
        }
        let c = k[pos]
        fuzzy(k, pos + 1, lexicon.child(r, depth, c), depth + 1, cost, slipped, found)
        if !slipped && cost <= 44 {
            for s in soundalikes[Int(c)] { fuzzy(k, pos + 1, lexicon.child(r, depth, s), depth + 1, cost + 22, slipped, found) }
        }
        guard !slipped && cost == 0 else { return }
        let near = neighbours[Int(c)], first = pos == 0 ? 15 : 0
        for x in 1...UInt8(Lexicon.alphabet.count) where x != c {
            let ch = lexicon.child(r, depth, x)
            if ch.isEmpty { continue }
            fuzzy(k, pos + 1, ch, depth + 1, (near.contains(x) ? 45 : 85) + first, true, found)
            fuzzy(k, pos, ch, depth + 1, 60 + first, true, found)
        }
        fuzzy(k, pos + 1, r, depth, 55 + first, true, found)
        if pos + 1 < k.count && k[pos + 1] != c {
            let a = lexicon.child(r, depth, k[pos + 1])
            fuzzy(k, pos + 2, lexicon.child(a, depth + 1, c), depth + 2, 45 + first, true, found)
        }
    }
}
