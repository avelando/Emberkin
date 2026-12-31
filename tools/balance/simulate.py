import argparse
import csv
import json
import os
import pathlib
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
STRATEGIES = ["passive", "careless", "sensible", "planner", "offline", "exploiter", "only_food", "only_timber", "only_firewood", "only_fish", "spendthrift"]
MAXIMUM_PROCESSES = 2
MILESTONES = [
    "farm:1", "lumber_hut:1", "house:1", "textile_workshop:1", "builder_workshop:1",
    "warehouse:2", "farm:2", "lumber_hut:2", "house:2", "textile_workshop:2", "builder_workshop:2", "campfire:2",
    "warehouse:3", "farm:3", "lumber_hut:3", "house:3", "textile_workshop:3", "builder_workshop:3", "campfire:3",
    "stockyard:2", "sawmill:1", "mine:1", "sawmill:2", "mine:2", "stockyard:3", "sawmill:3", "mine:3",
    "fishing_house:1", "bandstand:1", "orchard:1", "healer_hut:1",
    "fishing_house:2", "bandstand:2", "orchard:2", "healer_hut:2",
    "fishing_house:3", "bandstand:3", "orchard:3", "healer_hut:3",
]
SERIES_COLUMNS = [
    "minute", "year", "season", "population", "grain", "fish", "fruit", "wood", "firewood", "fiber", "cloth", "winter_clothes", "plank", "stone", "iron",
    "comfort", "hunger", "cold", "idle", "unclothed",
]


def run_jobs(options, output):
    jobs = [f"{strategy}:{seed}" for seed in options.seeds for strategy in options.strategies]
    groups = [jobs[index::options.processes] for index in range(options.processes)]
    processes = [
        subprocess.Popen(
            [options.godot, "--headless", "--path", str(ROOT), "--script", "res://tools/balance/run_balance.gd", "--",
             f"--jobs={','.join(group)}", f"--years={options.years}", f"--out={output.as_posix()}"],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
        )
        for group in groups if group
    ]
    broken = False
    for process in processes:
        text = process.communicate()[0]
        errors = [line for line in text.splitlines() if "ERROR" in line]
        if process.returncode != 0 or errors:
            broken = True
            print("\n".join(errors[:20]) or text[-2000:])
    return broken


def write_csv(path, header, rows):
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(header)
        writer.writerows(rows)


def summarise(reports, output):
    write_csv(output / "series.csv", ["strategy", "seed"] + SERIES_COLUMNS,
              [[r["strategy"], r["seed"]] + row for r in reports for row in r["series"]])
    season_keys = ["year", "season", "population", "start_food", "minimum_food", "start_firewood",
                   "minimum_firewood", "maximum_hunger", "maximum_cold", "comfort_total", "minutes"]
    write_csv(output / "seasons.csv", ["strategy", "seed"] + season_keys,
              [[r["strategy"], r["seed"]] + [s[k] for k in season_keys] for r in reports for s in r["seasons"]])
    write_csv(output / "milestones.csv", ["strategy", "seed", "building", "level", "minute"],
              [[r["strategy"], r["seed"], *key.split(":"), minute] for r in reports for key, minute in r["milestones"].items()])
    run_keys = ["population", "peak_population", "mean_comfort", "minimum_comfort", "idle_share",
                "quiet_minutes_first_hour", "command_gain", "recovery_minutes", "recovery_from_minute",
                "recovery_population", "house_levels"]
    write_csv(output / "runs.csv", ["strategy", "seed"] + run_keys + ["shortages", "blocked_minutes", "stocks"],
              [[r["strategy"], r["seed"]] + [r[k] for k in run_keys]
               + [json.dumps(r[k]) for k in ("shortages", "blocked_minutes", "stocks")] for r in reports])
    lines = []
    for strategy in dict.fromkeys(r["strategy"] for r in reports):
        group = [r for r in reports if r["strategy"] == strategy]

        def mean(key):
            return statistics.mean(r[key] for r in group)

        lines.append(f"== {strategy} ({len(group)} seeds)")
        lines.append(
            f"  population {mean('population'):.0f} (peak {mean('peak_population'):.0f}), comfort mean {mean('mean_comfort'):.0f}"
            f" min {mean('minimum_comfort'):.0f}, idle {mean('idle_share') * 100:.0f}%, quiet first hour {mean('quiet_minutes_first_hour'):.1f} min,"
            f" command gain {sum(r['command_gain'] for r in group)}")
        lines.append("  house levels " + " ".join(json.dumps(r["house_levels"], sort_keys=True) for r in group))
        lines.append("  recovery minutes " + str([r["recovery_minutes"] for r in group])
                     + " from minute " + str([r["recovery_from_minute"] for r in group]))
        for key in ("stocks", "shortages", "blocked_minutes"):
            names = sorted({name for r in group for name in r[key]})
            lines.append(f"  {key} " + " ".join(f"{n}={statistics.mean(r[key].get(n, 0) for r in group):.0f}" for n in names))
        reached = []
        for key in MILESTONES:
            times = [r["milestones"][key] for r in group if key in r["milestones"]]
            if times:
                partial = "" if len(times) == len(group) else f"({len(times)}/{len(group)})"
                reached.append(f"{key}@{statistics.median(times):.0f}{partial}")
        lines.append("  milestones " + " ".join(reached))
        lines.append("  winters unclothed/population " + " ".join(
            f"y{w['year']:.0f}:{w['unclothed']:.0f}/{w['population']:.0f}" for w in group[0]["winter_clothing"]))
        for season in group[0]["seasons"]:
            lines.append(
                f"  y{season['year']:.0f} {season['season']:<6} pop {season['population']:>3.0f}"
                f" food {season['start_food']:>4.0f} min {season['minimum_food']:>4.0f}"
                f" firewood {season['start_firewood']:>4.0f} min {season['minimum_firewood']:>4.0f}"
                f" hunger {season['maximum_hunger']:>4.0f} cold {season['maximum_cold']:>4.0f}"
                f" comfort {season['comfort_total'] / season['minutes']:.0f}")
    text = "\n".join(lines) + "\n"
    (output / "summary.txt").write_text(text, encoding="utf-8")
    return text


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--strategies", nargs="+", default=STRATEGIES)
    parser.add_argument("--seeds", nargs="+", type=int, default=[1, 2, 3])
    parser.add_argument("--years", type=int, default=4)
    parser.add_argument("--processes", type=int, default=MAXIMUM_PROCESSES)
    parser.add_argument("--out", default="")
    options = parser.parse_args()
    options.processes = max(1, min(MAXIMUM_PROCESSES, options.processes))
    output = pathlib.Path(options.out or tempfile.mkdtemp(prefix="emberkin-balance-")).resolve()
    if output == ROOT or ROOT in output.parents:
        sys.exit("output directory must be outside the repository")
    output.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    broken = run_jobs(options, output)
    paths = [output / f"{strategy}_{seed}.json" for strategy in options.strategies for seed in options.seeds]
    reports = [json.loads(path.read_text(encoding="utf-8")) for path in paths if path.exists()]
    if reports:
        print(summarise(reports, output))
    print(f"{len(reports)}/{len(paths)} runs, {time.monotonic() - started:.0f}s, {output}")
    sys.exit(1 if broken or len(reports) != len(paths) else 0)


main()
