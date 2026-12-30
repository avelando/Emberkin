import argparse
import ctypes
import os
import pathlib
import re
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
MEGABYTES_PER_PROCESS = 250
MAXIMUM_SHARDS = 4


class MemoryStatus(ctypes.Structure):
    _fields_ = [("length", ctypes.c_ulong), ("load", ctypes.c_ulong)] + [
        (name, ctypes.c_ulonglong)
        for name in ("total", "available", "total_page", "available_page", "total_virtual", "available_virtual", "extended")
    ]


def available_megabytes():
    if os.name != "nt":
        return os.sysconf("SC_AVPHYS_PAGES") * os.sysconf("SC_PAGE_SIZE") // 2**20
    status = MemoryStatus()
    status.length = ctypes.sizeof(status)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status))
    return status.available // 2**20


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--filter", default="")
    parser.add_argument("--shards", type=int, default=0)
    options = parser.parse_args()
    expected = [
        path for path in (ROOT / "tests").rglob("test_*.gd")
        if path.name != "test_case.gd" and options.filter in "res://" + path.relative_to(ROOT).as_posix()
    ]
    affordable = max(1, min(MAXIMUM_SHARDS, available_megabytes() // MEGABYTES_PER_PROCESS))
    shards = max(1, min(options.shards or affordable, len(expected)))
    command = [options.godot, "--headless", "--path", str(ROOT), "--script", "res://tests/run_tests.gd", "--"]
    started = time.monotonic()
    processes = [
        subprocess.Popen(
            command + [f"--filter={options.filter}", f"--shard={index}/{shards}"],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
        )
        for index in range(shards)
    ]
    outputs = [process.communicate()[0] for process in processes]
    files = tests = assertions = failed = 0
    broken = False
    for process, output in zip(processes, outputs):
        for line in output.splitlines():
            if re.search(r"^FAIL|ERROR|^PERF|leaked", line):
                print(line)
        count = re.search(r"^(\d+) test files", output, re.M)
        summary = re.search(r"^(\d+) tests, (\d+) assertions, (\d+) failed", output, re.M)
        if process.returncode != 0 or not count or not summary:
            broken = True
        if count and summary:
            files += int(count[1])
            tests += int(summary[1])
            assertions += int(summary[2])
            failed += int(summary[3])
    complete = files == len(expected)
    print(f"{files}/{len(expected)} files, {tests} tests, {assertions} assertions, {failed} failed, {shards} shards, {time.monotonic() - started:.0f}s")
    sys.exit(1 if broken or failed or not complete else 0)


main()
