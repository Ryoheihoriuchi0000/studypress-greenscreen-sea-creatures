import json, re, sys
want = {"pro": r"iPhone (\d+) Pro$", "small": r"iPhone (\d+)e$", "pad": r"iPad Pro 13-inch \(M(\d+)\)$"}[sys.argv[1]]
have = [(d["name"], k, d["udid"]) for k, v in json.load(sys.stdin)["devices"].items() if "iOS" in k for d in v]
hit = [(int(m[1]), k, n, u) for n, k, u in have if (m := re.match(want, n))]
if not hit: sys.exit("no simulator: " + str(sorted({h[0] for h in have})))
print(max(hit)[1:3], file=sys.stderr); print(max(hit)[3])
