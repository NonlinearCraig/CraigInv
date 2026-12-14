"""Rebuild both result tables with Python 3.9+ and its standard library."""
import argparse
import csv
import hashlib
import io
import json
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOLVER = HERE.parent / "matlab" / "Benchmark2"
COMPARISON = ["CraigInv", "PolySynth", "invSDP", "BCDC", "Prajna", "LaM4Inv"]
ABLATION = ["CraigInv", "OnlyCraig", "NoCraig", "Prajna", "CraigPrajna"]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def load_json(file):
    return json.loads(file.read_text(encoding="utf-8-sig"), parse_float=Decimal)


def read_csv(name):
    with (HERE / "inputs" / (name + ".csv")).open(encoding="utf-8", newline="") as src:
        return list(csv.DictReader(src))


def render(values):
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows(values)
    return out.getvalue().encode("utf-8")


def display(t):
    return str(t.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))


def timings(directory, cases):
    """Check the run metadata and the verifier's saved primary query results."""
    log_file = directory / "candidates.json"
    run = load_json(log_file)
    check = load_json(directory / "verification.json")
    sha = digest(SOLVER / "source-18.json")
    require(run["inputSHA256"] == check["inputSHA256"] == sha, "Changed inputs")
    require(check["matlabLogSHA256"] == digest(log_file), "Mismatched log files")
    for filename, state, field in [
        ("run_benchmark.m", run, "driverSHA256"),
        ("craig_solve.m", run, "solverSHA256"),
        ("Verify.wls", check, "verifierSHA256"),
    ]:
        require(digest(SOLVER / filename) == state[field], f"Hash mismatch for {filename}")
    ids = [c["id"] for c in cases]
    require(len(set(ids)) == 18, "Expected 18 unique instances")
    for record in [run, check]:
        require([x["id"] for x in record["results"]] == ids, "Incomplete or unordered results")
    result = {}
    count = 0
    for c, a, b in zip(cases, run["results"], check["results"]):
        name = c["id"]
        require(a["status"] == "candidate" and b["verified"] and b["auditPassed"], name)
        require(a["iterations"] == b["iterations"], f"Iteration mismatch for {name}")
        cond = b["checks"]
        queries = [cond["init"], *cond["steps"], cond["exit"]]
        require(len(queries) == b["primaryCount"] == len(c["branches"]) + 2, name)
        require(all(x == "unsat" for x in queries), f"Failed check for {name}")
        count += len(queries)
        solve = Decimal(a["synthesisSeconds"])
        verify = Decimal(b["verificationSeconds"])
        require(solve >= 0 and verify >= 0, f"Negative timing for {name}")
        result[name] = (a["iterations"], solve, solve + verify)
    require(check["allPassed"] and check["verifiedCount"] == 18, "Run did not pass")
    require(count == check["primaryCountOnVerified"] == 89, "Wrong check count")
    print(f"{directory.name}: 18 verified instances, {count} primary checks")
    return result


def combined(name, methods, instances, new):
    values = {}
    for row in read_csv(name):
        key = (row["id"], row["method"])
        require(key not in values, f"Duplicate archived row {key}")
        status = row["status"]
        if status != "solved":
            require(status in {"INC", "TO", "NF"} and not row["solving_seconds"]
                    and not row["total_seconds"], f"Invalid status for {key}")
            values[key] = status
            continue
        s = Decimal(row["solving_seconds"])
        t = Decimal(row["total_seconds"]) if row["total_seconds"] else None
        require(s >= 0 and (t is None or t >= s), f"Invalid timing for {key}")
        require(t is not None or key[1] in {"PolySynth", "LaM4Inv"}, f"Missing total for {key}")
        values[key] = (s, t)
    for case, (_, s, t) in new.items():
        key = (case, "CraigInv")
        require(key not in values, f"Archived row would duplicate {key}")
        values[key] = (s, t)
    expected = {(case["id"], method) for case in instances for method in methods}
    require(set(values) == expected, f"Missing or unexpected cells in {name}")
    return values


def generate(runs):
    instances = read_csv("instances")
    require(len(instances) == len({row["id"] for row in instances}) == 33, "Invalid instance list")
    cases = load_json(SOLVER / "source-18.json")["cases"]
    require({c["id"] for c in cases} == {i["id"] for i in instances if i["set"] == "2"},
            "Benchmark 2 does not match source declarations")
    main = timings(runs / "main", cases)
    ablation = timings(runs / "ablation", cases)
    comparison = combined("comparison", COMPARISON, instances, main)
    study = combined("ablation", ABLATION, instances, ablation)
    table1 = [["Benchmark", "Instance", "Iter", *COMPARISON]]
    for row in instances:
        name = row["id"]
        it = main[name][0] if name in main else row["archived_iterations"]
        cells = [row["set"], row["label"], it]
        for method in COMPARISON:
            value = comparison[name, method]
            if isinstance(value, str):
                cells.append(value)
            else:
                s, t = value
                cells.append(display(s) + (f" ({display(t)})" if t is not None else ""))
        table1.append(cells)
    table2 = [["Metric", *ABLATION], ["Solved"], ["INC"], ["Average Time"]]
    for method in ABLATION:
        column = [study[c["id"], method] for c in instances]
        ok = [v for v in column if isinstance(v, tuple)]
        n = len(ok)
        require(n > 0 and n + column.count("INC") == 33, method)
        s, t = (display(sum(v[i] for v in ok) / n) for i in (0, 1))
        table2[1].append(n)
        table2[2].append(column.count("INC"))
        table2[3].append(f"{s} ({t})")
    return {"table1.csv": render(table1), "table2.csv": render(table2)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=Path, default=SOLVER / "evidence",
                        help="Path containing main/ and ablation/ run logs")
    parser.add_argument("--output", type=Path,
                        help="Write the CSV files to a new directory instead of checking the archive")
    args = parser.parse_args()
    result = generate(args.runs)
    if args.output:
        args.output.mkdir(parents=True, exist_ok=False)
        for name, content in result.items():
            (args.output / name).write_bytes(content)
        print(f"Saved both tables in {args.output}")
    else:
        for name, content in result.items():
            require(content == (HERE / name).read_bytes(), f"{name} does not match")
        print("Both archived tables match.")


if __name__ == "__main__":
    main()
