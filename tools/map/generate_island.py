import math
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SEED = 20261230
SIZE = 64
CENTRE = 31.5
SHORE_RADIUS = 30.8
SHORE_EXPONENT = 3.8
BEACH_DEPTH = 2
CAMPFIRE = (31, 31)
WAREHOUSE = (36, 29)
STOCKYARD = (36, 34)
LEGACY_OFFSET = (18, 18)
CAMP = [(29, 31), (29, 32), (29, 33), (30, 34), (31, 34), (32, 34), (33, 34), (30, 29), (31, 29), (32, 29),
        (29, 30), (28, 31), (28, 32), (30, 35), (32, 35)]
MOUNTAIN_CENTRE = (31, 8)
MOUNTAIN_RADII = (10.5, 5.5)
RIVER = [(40, 11), (47, 20), (49, 33), (46, 46), (50, 62)]
FORD_ROWS = [(22, 24), (38, 40)]
POND_CENTRE = (18, 41)
POND_RADIUS = 3.2
CLEARING_RADIUS = 16.0
GROVES = [((14, 16), "oak"), ((48, 13), "birch"), ((10, 30), "maple"), ((54, 30), "oak"), ((12, 48), "birch"),
          ((25, 52), "oak"), ((39, 52), "maple"), ((55, 46), "birch"), ((19, 8), "maple"), ((44, 8), "oak"),
          ((32, 55), "birch"), ((8, 40), "oak")]
GROVE_RADIUS = 5.5
GROVE_DENSITY = 0.24
BEACH_PALMS = 26
SPOTS = [((24, 25), "branches"), ((40, 42), "branches"), ((22, 37), "branches"), ((42, 25), "loose_stone"),
         ((26, 20), "loose_stone"), ((38, 45), "loose_stone"), ((23, 16), "ore_vein"), ((39, 16), "ore_vein")]
WILLOW_REACH = 2
PINE_REACH = 7
ENCLOSED_LIMIT = 4
STEPS = ((1, 0), (-1, 0), (0, 1), (0, -1))


class Random:
    def __init__(self, seed):
        self.state = seed

    def next(self):
        self.state = (self.state * 1103515245 + 12345) % 2147483648
        return (self.state >> 8) / float(1 << 23)


def every_cell():
    return [(x, y) for y in range(SIZE) for x in range(SIZE)]


def inside(cell):
    return 0 <= cell[0] < SIZE and 0 <= cell[1] < SIZE


def near(cell, cells, reach):
    return any((cell[0] + dx, cell[1] + dy) in cells
               for dx in range(-reach, reach + 1) for dy in range(-reach, reach + 1))


def build_land(random):
    phases = [random.next() * math.tau for _ in range(3)]
    land = set()
    for x, y in every_cell():
        dx, dy = x - CENTRE, y - CENTRE
        angle = math.atan2(dy, dx)
        wobble = 0.035 * math.sin(3 * angle + phases[0]) + 0.025 * math.sin(5 * angle + phases[1]) + 0.015 * math.sin(9 * angle + phases[2])
        reach = (abs(dx) ** SHORE_EXPONENT + abs(dy) ** SHORE_EXPONENT) ** (1 / SHORE_EXPONENT) / SHORE_RADIUS
        if reach < 0.97 + wobble and 1 < x < SIZE - 2 and 1 < y < SIZE - 2:
            land.add((x, y))
    return land


def segment_cells(start, end):
    count = max(abs(end[0] - start[0]), abs(end[1] - start[1])) * 2
    for index in range(count + 1):
        share = index / count
        yield round(start[0] + (end[0] - start[0]) * share), round(start[1] + (end[1] - start[1]) * share)


def build_fresh_water(land):
    water = set()
    for start, end in zip(RIVER, RIVER[1:]):
        for x, y in segment_cells(start, end):
            water.update({(x, y), (x + 1, y)})
    water.update(cell for cell in every_cell() if math.dist(cell, POND_CENTRE) <= POND_RADIUS)
    return {cell for cell in water & land if not any(low <= cell[1] <= high and cell[0] > CENTRE for low, high in FORD_ROWS)}


def reached_from(start, open_cells):
    seen = {start}
    frontier = [start]
    while frontier:
        x, y = frontier.pop()
        for dx, dy in STEPS:
            step = (x + dx, y + dy)
            if step in open_cells and step not in seen:
                seen.add(step)
                frontier.append(step)
    return seen


def plant(random, land, water, mountain, blocked):
    beach = {cell for cell in land - water - mountain
             if any((cell[0] + dx, cell[1] + dy) not in land for dx in range(-BEACH_DEPTH, BEACH_DEPTH + 1) for dy in range(-BEACH_DEPTH, BEACH_DEPTH + 1))}
    trees = {}

    def free(cell):
        return (cell in land and cell not in water and cell not in mountain and cell not in blocked
                and cell not in trees and math.dist(cell, CAMPFIRE) > CLEARING_RADIUS)

    for centre, kind in GROVES:
        for cell in every_cell():
            if math.dist(cell, centre) <= GROVE_RADIUS and free(cell) and cell not in beach and random.next() < GROVE_DENSITY:
                chosen = kind
                if near(cell, water, WILLOW_REACH):
                    chosen = "willow"
                elif near(cell, mountain, PINE_REACH):
                    chosen = "pine"
                trees[cell] = chosen
    shore = sorted(cell for cell in beach if free(cell))
    for _ in range(BEACH_PALMS):
        trees[shore.pop(int(random.next() * len(shore)) % len(shore))] = "palm"
    open_cells = land - water - mountain - set(trees)
    while lost := open_cells - reached_from(CAMPFIRE, open_cells):
        felled = {(x + dx, y + dy) for x, y in lost for dx, dy in STEPS} & set(trees)
        if not felled:
            if any(not any((x + dx, y + dy) in mountain for dx, dy in STEPS) for x, y in lost) or len(lost) > ENCLOSED_LIMIT:
                sys.exit("cells cut off from the campfire: %s" % sorted(lost))
            mountain |= lost
            beach -= lost
            open_cells -= lost
        for cell in felled:
            del trees[cell]
        open_cells |= felled
    return beach, trees


def cells_text(cells):
    return "Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % cell for cell in cells)


def build():
    random = Random(SEED)
    land = build_land(random)
    mountain = {cell for cell in land
                if ((cell[0] - MOUNTAIN_CENTRE[0]) / MOUNTAIN_RADII[0]) ** 2 + ((cell[1] - MOUNTAIN_CENTRE[1]) / MOUNTAIN_RADII[1]) ** 2 < 1}
    water = build_fresh_water(land) - mountain
    blocked = set(CAMP) | {cell for cell, _ in SPOTS}
    for origin, size in ((CAMPFIRE, 3), (WAREHOUSE, 4), (STOCKYARD, 4)):
        blocked |= {(origin[0] + x, origin[1] + y) for x in range(size) for y in range(size)}
    if blocked - land or blocked & (water | mountain):
        sys.exit("start cells are not on open land: %s" % sorted((blocked - land) | (blocked & (water | mountain))))
    beach, trees = plant(random, land, water, mountain, blocked)
    sea = [cell for cell in every_cell() if cell not in land]
    lines = [
        '[gd_resource type="Resource" script_class="MapDefinition" format=3]',
        "",
        '[ext_resource type="Script" path="res://src/definitions/map_definition.gd" id="1_map"]',
        "",
        "[resource]",
        'script = ExtResource("1_map")',
        "size = Vector2i(%d, %d)" % (SIZE, SIZE),
        "campfire_cell = Vector2i(%d, %d)" % CAMPFIRE,
        "warehouse_cell = Vector2i(%d, %d)" % WAREHOUSE,
        "stockyard_cell = Vector2i(%d, %d)" % STOCKYARD,
        "legacy_offset = Vector2i(%d, %d)" % LEGACY_OFFSET,
        "camp_cells = " + cells_text(CAMP),
        "water_cells = " + cells_text(sorted(water, key=lambda c: (c[1], c[0]))),
        "sea_cells = " + cells_text(sea),
        "beach_cells = " + cells_text(sorted(beach, key=lambda c: (c[1], c[0]))),
        "mountain_cells = " + cells_text(sorted(mountain, key=lambda c: (c[1], c[0]))),
        "tree_cells = " + cells_text(sorted(trees, key=lambda c: (c[1], c[0]))),
        "tree_kinds = Array[StringName]([%s])" % ", ".join('&"%s"' % trees[cell] for cell in sorted(trees, key=lambda c: (c[1], c[0]))),
        "spot_cells = Dictionary[Vector2i, StringName]({\n%s\n})" % ",\n".join('Vector2i(%d, %d): &"%s"' % (cell[0], cell[1], kind) for cell, kind in SPOTS),
    ]
    (ROOT / "data" / "map.tres").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print("land %d water %d sea %d beach %d mountain %d trees %d" % (len(land), len(water), len(sea), len(beach), len(mountain), len(trees)))


build()
