import json, argparse, collections

START = "\u0002"  # start-of-line sentinel

def build_markov(text, order=3, cutoff=1):
    table = {}
    for i in range(len(text)-order):
        prefix = text[i:i+order]
        nxt = text[i+order]
        table.setdefault(prefix, collections.Counter())[nxt] += 1
    model = {}
    for p, ctr in table.items():
        total = sum(v for v in ctr.values() if v >= cutoff)
        if total == 0:
            continue
        model[p] = {k: v/total for k, v in ctr.items() if v >= cutoff}
    return model

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", default="../out/corpus.txt")
    ap.add_argument("--order", type=int, default=3)
    ap.add_argument("--out", default="../godot/addons/goblin_text/data/markov_model.json")
    ap.add_argument("--cutoff", type=int, default=1, help="Prune rare transitions (<cutoff)")
    args = ap.parse_args()

    raw = open(args.corpus, "r", encoding="utf-8").read()
    # Add START sentinel per line (keeps tags, boosts beginnings)
    lines = [l.strip() for l in raw.splitlines() if l.strip()]
    txt = "".join(START + l + "\n" for l in lines)

    model = build_markov(txt, order=args.order, cutoff=args.cutoff)
    out = {"order": args.order, "model": model, "start": START}
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False)
