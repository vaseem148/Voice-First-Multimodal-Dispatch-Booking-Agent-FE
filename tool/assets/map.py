"""Draws assets/map/dubai.bin, the map of Dubai that ships with the app, from the data of OpenStreetMap (ODbL).

    python tool/assets/map.py osm-data        needs shapely; loads what is not in the folder `osm-data` yet from the Overpass API

What comes out are the layers land, green, small roads, roads, runways, rail and motorways, in two levels of detail, as paths in the pixels of
Web Mercator at zoom 16. The format (little endian, numbers as varints, differences in zigzag):

    "NMAP" 1 · x, y, width, height of the frame as doubles · twice: the unit in pixels, then for each layer the number of its paths, and for each
    path the number of its points and the steps from point to point

`lib/map/base_map.dart` reads it. One must name the source wherever the map is shown: `MapSource` does.
"""

import json
import math
import struct
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from shapely import STRtree
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import linemerge, polygonize, unary_union
from shapely.validation import make_valid

ROOT = Path(__file__).resolve().parents[2]
WEST, SOUTH, EAST, NORTH = 54.93, 24.86, 55.54, 25.385
WORLD = 256 * 2**16
SQUARE_METRES = 4.65  # in one square pixel, at this latitude
LAYERS = ("land", "green", "small", "mid", "air", "rail", "big")

# Asked for a little more than the frame, so that nothing ends at its edge.
MORE = "(24.84,54.90,25.40,55.56)"
QUERIES = {
    "coast": f'way["natural"="coastline"]{MORE};',
    "water": f'way["natural"="water"]{MORE};relation["natural"="water"]{MORE};',
    "green": f'way["leisure"~"^(park|golf_course|nature_reserve)$"]{MORE};way["landuse"="grass"]["name"]{MORE};',
    "big": f'way["highway"~"^(motorway|trunk)$"]{MORE};',
    "mid": f'way["highway"="primary"]{MORE};',
    "small": f'way["highway"="secondary"]{MORE};',
    "rail": f'way["railway"~"^(subway|light_rail|monorail)$"]{MORE};',
    "air": f'way["aeroway"="runway"]{MORE};',
}


def load(folder, name):
    """The elements of a query: from the folder, or from the network, with patience, because the free servers are often busy."""
    file = folder / f"{name}.json"
    if not file.exists():
        body = urllib.parse.urlencode({"data": f"[out:json][timeout:180];({QUERIES[name]});out geom;"}).encode()
        for wait in (5, 15, 30, 60, 120, 0):
            try:
                request = urllib.request.Request("https://overpass-api.de/api/interpreter", body, {"User-Agent": "map-of-dubai/1.0"})
                with urllib.request.urlopen(request, timeout=200) as answer:
                    file.write_bytes(answer.read())
                break
            except urllib.error.URLError as error:
                print(name, error, f"again in {wait} s" if wait else "giving up")
                if not wait:
                    raise
                time.sleep(wait)
    return json.loads(file.read_text(encoding="utf-8"))["elements"]


def pixels(lon, lat):
    return (lon + 180) / 360 * WORLD, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * WORLD


X, Y = pixels(WEST, NORTH)
RIGHT, BOTTOM = pixels(EAST, SOUTH)
WIDTH, HEIGHT = RIGHT - X, BOTTOM - Y
AREA = box(0, 0, WIDTH, HEIGHT)


def points(geometry):
    return [(x - X, y - Y) for x, y in (pixels(p["lon"], p["lat"]) for p in geometry if p)]


def polygons(shape):
    if shape.is_empty:
        return []
    if shape.geom_type == "Polygon":
        return [shape]
    return [p for part in getattr(shape, "geoms", []) for p in polygons(part)]


def lines(shape):
    if shape.is_empty:
        return []
    if shape.geom_type in ("LineString", "LinearRing"):
        return [LineString(shape.coords)]
    return [part for piece in getattr(shape, "geoms", []) for part in lines(piece)]


def areas(elements):
    """Closed ways and relations with holes, as polygons."""
    result = []
    for element in elements:
        if element["type"] == "way":
            ring = points(element.get("geometry", []))
            if len(ring) > 3 and ring[0] == ring[-1]:
                result.append(make_valid(Polygon(ring)))
        elif element["type"] == "relation":
            sides = {True: [], False: []}
            for member in element.get("members", []):
                if len(member.get("geometry") or []) > 1:
                    sides[member.get("role") == "inner"].append(LineString(points(member["geometry"])))
            if sides[False]:
                shape = unary_union(list(polygonize(unary_union(sides[False]))))
                if sides[True]:
                    shape = shape.difference(unary_union(list(polygonize(unary_union(sides[True])))))
                if not shape.is_empty:
                    result.append(make_valid(shape))
    return result


def land_of(coast):
    """Cuts the frame along the coast. Land lies on the left of a coast line, so every piece asks the lines at its edge."""
    ways = [LineString(points(way["geometry"])) for way in coast if len(way.get("geometry", [])) > 1]
    steps = [(a, b) for way in ways for a, b in zip(way.coords, way.coords[1:]) if a != b]
    middles = [Point((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in steps]
    tree = STRtree(middles)
    clipped = [part for part in (way.intersection(AREA) for way in ways) if not part.is_empty]
    land = []
    for piece in polygonize(unary_union([*clipped, AREA.exterior])):
        votes = 0
        for i in tree.query(piece.exterior.buffer(0.6))[:400]:
            if piece.exterior.distance(middles[i]) > 0.5:
                continue
            (ax, ay), (bx, by) = steps[i]
            length = math.hypot(bx - ax, by - ay)
            left = Point(middles[i].x + (by - ay) / length * 0.8, middles[i].y - (bx - ax) / length * 0.8)
            votes += 1 if piece.contains(left) else -1
        if votes > 0:
            land.append(piece)
    return unary_union(land)


def roads(elements, shortest=60):
    ways = [LineString(points(way["geometry"])) for way in elements if len(way.get("geometry", [])) > 1]
    return [line for line in lines(linemerge(unary_union(ways).intersection(AREA))) if line.length > shortest]


def simpler_areas(shapes, tolerance, smallest):
    result = []
    for shape in shapes:
        for part in polygons(make_valid(shape.simplify(tolerance))):
            if part.area * SQUARE_METRES > smallest:
                holes = [hole for hole in part.interiors if Polygon(hole).area * SQUARE_METRES > smallest]
                result.append(Polygon(part.exterior, holes))
    return result


def simpler_lines(shapes, tolerance, shortest):
    return [shape.simplify(tolerance) for shape in shapes if shape.length > shortest]


def with_surroundings(land):
    """Around the frame the land goes on in the east and the south, and the sea in the north-west, so that wide windows have no edge."""
    more = 3
    around = Polygon([
        (22123, 2), (31123, -9500), (31123, -more * HEIGHT), (more * WIDTH, -more * HEIGHT), (more * WIDTH, more * HEIGHT),
        (-more * WIDTH, more * HEIGHT), (-more * WIDTH, 63043), (-9000, 31043), (2, 23043), (2, HEIGHT - 2), (WIDTH - 2, HEIGHT - 2), (WIDTH - 2, 2),
    ])
    whole = unary_union([*(shape.buffer(0) for shape in land), around.buffer(3)])
    return sorted(polygons(whole), key=lambda shape: -shape.area)


def number(value):
    result = bytearray()
    while value > 127:
        result.append(value & 127 | 128)
        value >>= 7
    result.append(value)
    return bytes(result)


def step(value):
    return number(value * 2 if value >= 0 else -value * 2 - 1)


def rings(shape):
    if shape.geom_type != "Polygon":
        return [list(shape.coords)]
    return [list(ring.coords)[:-1] for ring in (shape.exterior, *shape.interiors)]


def write(levels):
    out = bytearray(b"NMAP\x01") + struct.pack("<4d", X, Y, WIDTH, HEIGHT)
    for unit, level in levels:
        out += number(unit)
        for layer in LAYERS:
            paths = []
            for ring in (ring for shape in level[layer] for ring in rings(shape)):
                path = []
                for x, y in ring:
                    point = (round(x / unit), round(y / unit))
                    if not path or path[-1] != point:
                        path.append(point)
                if len(path) > 1:
                    paths.append(path)
            out += number(len(paths))
            for path in paths:
                out += number(len(path))
                last = (0, 0)
                for point in path:
                    out += step(point[0] - last[0]) + step(point[1] - last[1])
                    last = point
    target = ROOT / "assets/map/dubai.bin"
    target.write_bytes(out)
    print(len(out), "bytes")


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    data = {name: load(folder, name) for name in QUERIES}

    lakes = [lake for lake in data["water"] if lake.get("tags", {}).get("water") not in ("fountain", "swimming_pool")]
    lakes = [lake for lake in polygons(unary_union(areas(lakes)).intersection(AREA)) if lake.area * SQUARE_METRES > 25_000]
    # Bridges and narrow moles would leave threads of land: closing the water a little takes them away.
    water = unary_union([AREA.difference(land_of(data["coast"])), *lakes]).buffer(1.2).buffer(-1.2)
    land = [piece for piece in polygons(AREA.difference(water)) if piece.area * SQUARE_METRES > 9_000]
    green = [park for park in polygons(unary_union(areas(data["green"])).intersection(AREA)) if park.area * SQUARE_METRES > 60_000]
    way = {name: roads(data[name]) for name in ("big", "mid", "small", "rail", "air")}

    far = {
        "land": with_surroundings(simpler_areas(land, 14, 60_000)),
        "green": simpler_areas(green, 16, 300_000),
        "small": [],
        "mid": simpler_lines(way["mid"], 12, 420),
        "air": simpler_lines(way["air"], 6, 100),
        "rail": simpler_lines(way["rail"], 9, 200),
        "big": simpler_lines(way["big"], 9, 200),
    }
    near = {
        "land": with_surroundings(simpler_areas(land, 3.2, 9_000)),
        "green": simpler_areas(green, 5, 60_000),
        "small": simpler_lines(way["small"], 3.4, 90),
        "mid": simpler_lines(way["mid"], 2.8, 60),
        "air": simpler_lines(way["air"], 3, 60),
        "rail": simpler_lines(way["rail"], 3, 60),
        "big": simpler_lines(way["big"], 2.4, 40),
    }
    write([(4, far), (1, near)])


if __name__ == "__main__":
    main()
