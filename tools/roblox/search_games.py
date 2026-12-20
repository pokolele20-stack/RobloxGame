import json, sys, uuid, urllib.request, urllib.parse, time
sid = str(uuid.uuid4())
qs = sys.argv[1:]
for q in qs:
    url = "https://apis.roblox.com/search-api/omni-search?" + urllib.parse.urlencode(
        {"searchQuery": q, "sessionId": sid, "pageType": "all"})
    try:
        d = json.load(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=30))
    except Exception as e:
        print(f"## {q}: ERROR {e}"); continue
    rows = []
    for g in d.get("searchResults", []):
        for c in g.get("contents", []):
            if "name" in c:
                rows.append((c.get("playerCount", 0), c["name"], c.get("universeId")))
    rows.sort(reverse=True)
    print(f"## {q}  ({len(rows)} results)")
    for pc, n, u in rows[:8]:
        print(f"   {pc:>8}  {n}  [{u}]")
    time.sleep(0.4)
