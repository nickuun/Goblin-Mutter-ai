import csv, json, random, re, argparse, os

def read_csv(path):
    with open(path, encoding="utf-8") as f:
        r = csv.DictReader(f)
        return [{k:(v or "").strip() for k,v in row.items()} for row in r]

def expand(rule, gram, ctx, rng):
    s = rule
    while True:
        i = s.find("#")
        if i == -1: break
        j = s.find("#", i+1)
        if j == -1: break
        key = s[i+1:j]
        repl = ctx.get(key) or rng.choice(gram.get(key, [f"[{key}]"]))
        s = s[:i] + repl + s[j+1:]
    return s

def short_title(t):
    if t.startswith("The "): return t[4:]
    if t.startswith("Of "): return t[3:].replace(" ", "-")
    return t

def sanitize(s):
    return re.sub(r"\s+", " ", s).strip()

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--names", default="../data/goblin_names.csv")
    ap.add_argument("--titles", default="../data/goblin_titles.csv")
    ap.add_argument("--grammar", default="../data/grammar.json")
    ap.add_argument("--out", default="../out/corpus.txt")
    ap.add_argument("--n", type=int, default=50000)
    args = ap.parse_args()

    os.makedirs(os.path.dirname(args.out), exist_ok=True)

    rng = random.Random(1234)
    names = read_csv(args.names)
    titles = read_csv(args.titles)
    gram = json.load(open(args.grammar, encoding="utf-8"))

    with open(args.out, "w", encoding="utf-8") as f:
        for i in range(args.n):
            n = names[i % len(names)]
            t = titles[(i * 17) % len(titles)]
            ctx = {
                "name": n["name"],
                "haunt": n.get("haunt", "the tunnels"),
                "title_short": short_title(t["title"])
            }
            root = rng.choice(gram["root"])
            line = expand(root, gram, ctx, rng)
            header = f'{n["name"]} – {t["title"]} | mood={n.get("mood","")} quirk={n.get("quirk","")} haunt={n.get("haunt","")}: '
            # f.write(sanitize(header + line) + "\n")
            # Build a lightweight conditioning tag prefix per line
            tags = f"[n:{n['name']}][t:{short_title(t['title'])}]" \
                f"[m:{(n.get('mood','') or '').split()[0]}]" \
                f"[q:{(n.get('quirk','') or '').split()[0]}]" \
                f"[h:{ctx['haunt']}] "

            # Write ONLY the tagged content (no header / no ': ')
            f.write(tags + sanitize(line) + "\n")


if __name__ == "__main__":
    main()
