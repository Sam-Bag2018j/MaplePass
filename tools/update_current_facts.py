#!/usr/bin/env python3
"""
Refresh the BUNDLED time-sensitive facts (current_facts.json).

This runs on the BUILD machine (or CI/cron) — never on the user's device. The
output is baked into the app bundle, so the app needs no internet at runtime and
auto-selects the right answer for today's date via each fact's effectiveDate.

Usage:
    python3 tools/update_current_facts.py            # validate + stamp updatedAt = today
    python3 tools/update_current_facts.py --date 2026-07-01
    python3 tools/update_current_facts.py --check     # validate only (CI gate; non-zero on error)

To add a known FUTURE change (e.g. a scheduled new office-holder), add another
entry for the same question id with a future effectiveDate — the app will switch
to it automatically on that date, offline.

Automating further: schedule this in CI (e.g. a monthly GitHub Action) that opens
a PR updating values from an authoritative source, so refreshes ship with the
normal app update. The runtime stays 100% offline.
"""

import json, os, sys, argparse, datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "DiscoverCanadaPrep", "DiscoverCanadaPrep", "Resources", "current_facts.json")

REQUIRED_IDS = {
    "current-monarch-001", "current-pm-001", "current-gg-001",
    "current-ruling-party-001", "current-opposition-001",
    "on-premier-001", "on-lg-001", "on-opposition-leader-001", "on-mayor-toronto-001",
}

def parse_date(s):
    return datetime.datetime.strptime(s, "%Y-%m-%d").date()

def validate(doc):
    errors, ids = [], set()
    try:
        parse_date(doc["updatedAt"])
    except Exception:
        errors.append("updatedAt must be YYYY-MM-DD")
    for i, fact in enumerate(doc.get("facts", [])):
        try:
            parse_date(fact["effectiveDate"])
        except Exception:
            errors.append(f"fact[{i}]: effectiveDate must be YYYY-MM-DD")
        q = fact.get("question", {})
        qid = q.get("id", f"?{i}")
        ids.add(qid)
        opts = q.get("options", [])
        if len(opts) != 4:
            errors.append(f"{qid}: needs 4 options (has {len(opts)})")
        if not (0 <= q.get("correctIndex", -1) < len(opts)):
            errors.append(f"{qid}: correctIndex out of range")
        if len(set(opts)) != len(opts):
            errors.append(f"{qid}: duplicate option text")
        if not q.get("explanation"):
            errors.append(f"{qid}: empty explanation")
        if not q.get("isTimeSensitive"):
            errors.append(f"{qid}: should be isTimeSensitive=true")
    missing = REQUIRED_IDS - ids
    if missing:
        errors.append("missing required facts: " + ", ".join(sorted(missing)))
    return errors

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--date", help="YYYY-MM-DD to stamp as updatedAt (default: today)")
    ap.add_argument("--check", action="store_true", help="validate only; do not write")
    args = ap.parse_args()

    with open(PATH, "r", encoding="utf-8") as f:
        doc = json.load(f)

    errors = validate(doc)
    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print("  -", e)
        sys.exit(1)

    if args.check:
        print(f"OK — {len(doc['facts'])} facts valid.")
        return

    doc["updatedAt"] = args.date or datetime.date.today().isoformat()
    with open(PATH, "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=2)
        f.write("\n")

    today = datetime.date.today()
    stale = []
    for fact in doc["facts"]:
        eff = parse_date(fact["effectiveDate"])
        years = (today - eff).days / 365.25
        if years >= 4:
            stale.append((fact["question"]["id"], fact["effectiveDate"]))
    print(f"OK — stamped updatedAt = {doc['updatedAt']}, {len(doc['facts'])} facts.")
    if stale:
        print("Please double-check these (in effect 4+ years — may have changed):")
        for qid, d in stale:
            print(f"  - {qid} (since {d})")

if __name__ == "__main__":
    main()
