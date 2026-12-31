import argparse
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
FIELDS = ("art_path", "door_point", "work_points", "rest_points")


def number(value):
    return str(int(value)) if value == int(value) else str(value)


def vector(point):
    return "Vector2(%s, %s)" % (number(point[0]), number(point[1]))


def rest_point(entry):
    return '{\n"feet": Vector2i(%d, %d),\n"height": %s,\n"point": %s\n}' % (
        entry["feet"][0], entry["feet"][1], number(float(entry["height"])), vector(entry["point"]))


def render(building_id, level, entry):
    return [
        'art_path = "res://assets/buildings/%s/level_%s"' % (building_id, level),
        "door_point = %s" % vector(entry["door_point"]),
        "work_points = Array[Vector2]([%s])" % ", ".join(vector(point) for point in entry["work_points"]),
        "rest_points = Array[Dictionary]([%s])" % ", ".join(rest_point(point) for point in entry["rest_points"]),
    ]


def strip(block):
    kept = []
    skipping = False
    for line in block.split("\n"):
        if skipping and not re.match(r"^\w+ = ", line):
            continue
        skipping = line.split(" = ")[0] in FIELDS
        if not skipping:
            kept.append(line)
    return "\n".join(kept).rstrip("\n")


def update(path, building_id, levels):
    text = path.read_text(encoding="utf-8")
    footprint = re.search(r"^footprint = Vector2i\((\d+), (\d+)\)$", text, re.M)
    size = [int(footprint.group(1)), int(footprint.group(2))] if footprint else [2, 2]
    order = re.findall(r'SubResource\("([^"]+)"\)', re.search(r"^levels = .*$", text, re.M).group(0))
    for number in range(1, len(order) + 1):
        level = max((known for known in levels if int(known) <= number), key=int, default=None)
        if level is None:
            continue
        entry = levels[level]
        if entry["footprint"] != size:
            sys.exit("%s level %s: art footprint %s differs from data footprint %s" % (building_id, level, entry["footprint"], size))
        header = '[sub_resource type="Resource" id="%s"]' % order[number - 1]
        start = text.index(header)
        end = text.index("\n[", start + len(header))
        block = strip(text[start:end])
        text = text[:start] + "\n".join([block] + render(building_id, level, entry)) + "\n" + text[end:]
    if int(max(levels, key=int)) > len(order):
        print("%s: the data stops at level %d" % (building_id, len(order)))
    path.write_text(text, encoding="utf-8", newline="\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=pathlib.Path, default=ROOT / "assets" / "buildings" / "interiors.json")
    parser.add_argument("--buildings", type=pathlib.Path, default=ROOT / "data" / "buildings")
    arguments = parser.parse_args()
    if not arguments.source.is_file():
        sys.exit("missing %s" % arguments.source)
    interiors = json.loads(arguments.source.read_text(encoding="utf-8"))
    for building_id, levels in sorted(interiors.items()):
        path = arguments.buildings / ("%s.tres" % building_id)
        if not path.is_file():
            print("%s: not in the data yet" % building_id)
            continue
        update(path, building_id, levels)
        print("%s: %d level(s)" % (building_id, len(levels)))


main()
