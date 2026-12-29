#!/usr/bin/env python3
"""Builds Keyboard/lexicon.bin from open Persian resources.
usage: build_dictionary.py SOURCE_DIR OUTPUT
Sources: hazm (MIT) words/verbs/iverbs, FrequencyWords 2018 fa (CC BY-SA 4.0),
UD_Persian-PerDT and UD_Persian-Seraji (CC BY-SA 4.0)."""
import sys, re, math, struct, collections, os
S, OUT = sys.argv[1], sys.argv[2]
Z = '\u200c'
# Key alphabet: index+1 is the byte used in the search key.
ALPHA = 'ابپتثجچحخدذرزژسشصضطظعغفقکگلمنوهیءئؤ'
CODE = {c: i + 1 for i, c in enumerate(ALPHA)}
FOLD = {'آ': 'ا', 'أ': 'ا', 'إ': 'ا', 'ۀ': 'ه', 'ة': 'ه'}
DROP = set('ًٌٍَُِّْٰٔ' + Z)
def norm(w):
    w = (w.replace('ي', 'ی').replace('ى', 'ی').replace('ك', 'ک').replace('ۀ', 'هٔ').replace('ة', 'ه')
          .replace('ە', 'ه').replace('ـ', '').replace('\u200f', '').replace('\u200e', '').replace('\u200d', ''))
    return re.sub(Z + '+', Z, w).strip(Z)
def key(w):
    return ''.join(FOLD.get(c, c) for c in w if c not in DROP)
OK = re.compile('^[' + ALPHA + 'آأإ\u064B\u0654' + Z + ']+$')     # no vowel marks except tanvin and hamza
valid = lambda w: bool(w) and len(w) <= 28 and bool(OK.match(w))

sub, ud, web = collections.Counter(), collections.Counter(), collections.Counter()
lex, nouns = set(), set()
for l in open(f'{S}/hazm_words.dat', encoding='utf8'):
    p = l.rstrip('\n').split('\t')
    if len(p) < 3: continue
    w = norm(p[0])
    if ' ' in w or not valid(w): continue
    lex.add(w); web[w] += int(p[1])
    if 'N' in p[2].split(','): nouns.add(w)
for l in open(f'{S}/fa_full.txt', encoding='utf8'):
    p = l.split()
    if len(p) == 2:
        w = norm(p[0])
        if valid(w): sub[w] += int(p[1])
extra = {norm(w) for w in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'extra_words.txt'), encoding='utf8').read().split()}
bi = collections.Counter(); sents = 0
def sent(tokens):
    prev = '<s>'
    for t in tokens:
        w = norm(t).replace(' ', Z)
        if not valid(w): prev = None; continue
        ud[w] += 1
        if prev: bi[(prev, w)] += 1
        prev = w
for name in ('perdt', 'seraji'):
    for part in ('train', 'dev', 'test'):
        toks, skip = [], 0
        for l in open(f'{S}/{name}_{part}', encoding='utf8'):
            l = l.rstrip('\n')
            if not l:
                if toks: sent(toks); sents += 1
                toks, skip = [], 0; continue
            if l[0] == '#': continue
            f = l.split('\t')
            if '-' in f[0]: toks.append(f[1]); skip = int(f[0].split('-')[1]); continue
            if '.' in f[0] or int(f[0]) <= skip: continue
            toks.append(f[1])

# Verb conjugations with the correct half-space.
conj = set()
E_PR, E_PA = ['م', 'ی', 'د', 'یم', 'ید', 'ند'], ['م', 'ی', '', 'یم', 'ید', 'ند']
E_CO = ['م', 'ی', 'ه', 'یم', 'ین', 'ید', 'ن']
def add_mi(stem, ends):
    for e in ends:
        for p in ('می', 'نمی'): conj.add(p + Z + stem + e)
for l in open(f'{S}/verbs.dat', encoding='utf8'):
    l = norm(l.strip())
    if '#' not in l: continue
    past, pres = l.split('#')[:2]
    if past:
        add_mi(past, E_PA)
        for e in E_PA: conj.add(past + e); conj.add('ن' + (('ی' + 'ا' + past[1:]) if past[0] == 'آ' else past) + e)
        for e in ('ه', 'ه' + Z + 'ام', 'ه' + Z + 'ای', 'ه' + Z + 'ایم', 'ه' + Z + 'اید', 'ه' + Z + 'اند', 'ن'): conj.add(past + e)
    if pres:
        s = pres + 'ی' if pres[-1] in 'او' and pres not in ('رو', 'شو', 'دو', 'جو', 'شنو', 'درو') else pres
        add_mi(s, E_PR)
        for e in E_PR:
            for p in ('ب', 'ن'): conj.add(p + (('ی' + 'ا' + s[1:]) if s[0] == 'آ' else s) + e)
for l in open(f'{S}/iverbs.dat', encoding='utf8'):
    past, rest = l.strip().split('#'); stem = norm(rest.split()[1])
    if stem and stem not in ('خوا', 'خا', 'ا', 'آ', 'ار'): add_mi(stem, E_CO)
for p in ('می', 'نمی'):
    for r in ('خوام خوای خواد خوایم خواین خوان خواهم خواهی خواهد خواهیم خواهید خواهند '
              'گم گی گه گیم گین گن گید گویم گویی گوید گوییم گویید گویند '
              'دم دی ده دیم دین دن دهم دهی دهد دهیم دهید دهند رم ری ره ریم رین رن شم شی شه شیم شین شن '
              'رفته شده کرده گفته خواسته توان بایست باشد باشم باشند').split():
        conj.add(p + Z + (r.replace('آ', 'ا', 1)))
        
conj = {w for w in conj if valid(w)}

lex |= extra
words = set(lex) | {w for w in conj}
words |= {w for w, c in sub.items() if c >= 12} | {w for w, c in ud.items() if c >= 2}
# Plurals of known nouns: keep only the ones that are attested, spelled with a half-space.
SUF = ['ها', 'های', 'هایی', 'هایم', 'هایت', 'هایش', 'هایمان', 'هایتان', 'هایشان', 'هام', 'هات', 'هاش', 'هاشون', 'هامون', 'هاتون']
attested = collections.defaultdict(list)
for w in list(sub) + list(ud): attested[key(w)].append(w)
stems = {w for w in lex if len(key(w)) >= 3 and (w in nouns or web[w] > 1000 or ud[w] > 2 or sub[w] > 50)}
# Real words that merely look like a joined verb.
KEEP = set('میان میانجی میگساری میل میری میدان میلاد میرزا'.split())
ALWAYS = set('آنها اینها تنها تنهای بها منتها منتهای انتها انتهای اشتها اشتهای شانگهای علیها'.split())
moved = {}
for w in conj:
    if Z in w and w.startswith(('می', 'نمی')):
        j = w.replace(Z, '')
        if j not in KEEP: moved[j] = w
for w in stems:
    for x in SUF:
        z = w + Z + x; j = w + x
        if j in moved or (j in lex and (j in ALWAYS or not (x == 'ها' and w in nouns or x == 'های'))): continue
        if ud[z] or sub[j] >= 3 or ud[j] >= 2 or x in ('ها', 'های', 'هایی') and (web[w] > 20000 or sub[w] > 100):
            words.add(z); moved[j] = z
for j, z in moved.items():
    if j in ALWAYS: continue
    for c in (sub, ud, web):
        if c[j]: c[z] += c[j]; c[j] = 0
    words.discard(j)
# Same letters without the alef madda ("اب" for "آب"): merge the sloppy spelling into the correct one.
for w in list(words):
    if 'آ' in w:
        p = w.replace('آ', 'ا')
        if p in words and p not in lex and p not in conj and web[p] == 0:
            for c in (sub, ud): c[w] += c[p]; c[p] = 0
            words.discard(p); moved[p] = w
words = {w for w in words if valid(w) and key(w) and (len(key(w)) > 1 or w in ('و', 'آ'))}

ts, tu, tw = sum(sub.values()), sum(ud.values()), sum(web.values())
def pm(w):   # occurrences per million, blended conversational + written
    # hazm counts are web hit counts, useful only as a weak hint that the word is common.
    return 1e6 * (.55 * sub[w] / ts + .45 * ud[w] / tu) + min(4, web[w] / 1e7) + (3 if w in extra else 0)
rows = []
for w in words:
    f = pm(w)
    if w.endswith('هٔ'): f /= 30          # rarely typed, would crowd out better suggestions
    q = max(1, min(255, round(255 * (math.log10(f + 1e-3) + 3) / 7.6)))
    rows.append((bytes(CODE[c] for c in key(w)), -q, w, q))
rows.sort()
index = {r[2]: i for i, r in enumerate(rows)}
# Bigrams: context word -> its best followers.
foll = collections.defaultdict(collections.Counter)
for (a, b), c in bi.items():
    a, b = moved.get(a, a), moved.get(b, b)
    if b in index and (a == '<s>' or a in index): foll[a][b] += c
starts = [index[w] for w, _ in foll.pop('<s>').most_common(12)]
big = {}
for a, c in foll.items():
    best = [(b, n) for b, n in c.most_common(8) if n >= 2 or sum(c.values()) >= 4]
    if best: big[index[a]] = [(index[b], min(255, round(40 * math.log2(n + 1)))) for b, n in best]
n = len(rows)
kb, wb, ko, wo = bytearray(), bytearray(), [0], [0]
for k, _, w, q in rows:
    kb += k; wb += w.encode('utf-8'); ko.append(len(kb)); wo.append(len(wb))
fr = bytes(r[3] for r in rows)
ctx = sorted(big); bo, bd = [0], bytearray()
for a in ctx:
    for b, s in big[a]: bd += struct.pack('<I', b | s << 24)
    bo.append(len(bd) // 4)
assert n < 1 << 24
pad = lambda b: bytes(b) + b'\0' * (-len(b) % 4)
secs = [struct.pack(f'<{n+1}I', *ko), struct.pack(f'<{n+1}I', *wo), pad(fr), pad(kb), pad(wb),
        struct.pack(f'<{len(ctx)}I', *ctx), struct.pack(f'<{len(bo)}I', *bo), bytes(bd), struct.pack(f'<{len(starts)}I', *starts)]
head = struct.pack('<4I', 0x314B4246, n, len(ctx), len(starts)); off = 16 + 4 * len(secs); o = []
for s in secs: o.append(off); off += len(s)
open(OUT, 'wb').write(head + struct.pack(f'<{len(o)}I', *o) + b''.join(secs))
print('words', n, 'distinct keys', len({r[0] for r in rows}), 'contexts', len(ctx), 'bigrams', len(bd)//4, 'sentences', sents, 'MB', round(os.path.getsize(OUT)/1e6, 2))
if '-v' in sys.argv:
    print('PLURAL', ' '.join(j for j in moved if j in lex and j.endswith(('ها','های'))))
    print('CLASH', ' '.join(sorted((w.replace(Z,'') for w in conj if Z in w and w[:2] in ('می','نم') and w.replace(Z,'') in lex), key=lambda j:-sub[moved.get(j,j)])[:150]))
    r = sorted(rows, key=lambda r: -r[3]); print(' '.join(x[2] for x in r[:150]))
    print([ (w, index.get(w) is not None) for w in ('می‌روم','کتاب‌ها','میشه','می‌شه','هیدرولوژی','رواناب','خشکسالی','خشک‌سالی','آبخیز','ممنون','ورشو','لهستان','آنها','تبخیر','نمی‌خوام')])
    import random; random.seed(1); print(' '.join(x[2] for x in random.sample(rows, 60)))
