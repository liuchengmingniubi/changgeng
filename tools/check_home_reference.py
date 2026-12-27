"""Independent layout audit. Does not replace Godot/render verification."""
import json
import math
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = json.loads((ROOT / "assets/art/home_reference/layout.json").read_text(encoding="utf-8"))
RADIUS = DATA["foot_radius"]


def inside(p, box, grow=0):
    x, y, w, h = box
    return x - grow <= p[0] < x + w + grow and y - grow <= p[1] < y + h + grow


def blocked(p):
    return not inside(p, DATA["bounds"], -RADIUS) or any(
        inside(p, obj["footprint"], RADIUS) for obj in DATA["objects"] if obj.get("solid",True)
    ) or any(inside(p, barrier, RADIUS) for barrier in DATA.get("barriers", ()))


def sweep(origin, offset):
    steps = max(1, math.ceil(math.hypot(*offset) / 3))
    x, y = origin
    dx, dy = (v / steps for v in offset)
    for _ in range(steps):
        if not blocked((x + dx, y)):
            x += dx
        if not blocked((x, y + dy)):
            y += dy
    return x, y


def audit():
    spawn = tuple(DATA["spawn"])
    assert not blocked(spawn), "Spawn blocked"
    queue = deque([spawn])
    parent = {spawn: None}
    while queue:
        p = queue.popleft()
        for dx, dy in ((10, 0), (-10, 0), (0, 10), (0, -10)):
            q = p[0] + dx, p[1] + dy
            if q in parent or blocked(q) or math.dist(sweep(p, (dx, dy)), q) > 0.01:
                continue
            parent[q] = p
            queue.append(q)
    routes = {}
    for obj in DATA["objects"]:
        x, y, w, h = obj["footprint"]
        assert blocked((x + w / 2, y + h / 2)), obj["id"]
        if "interaction" not in obj:
            continue
        goal = obj["interaction"]
        assert not blocked(goal), f"Blocked interaction: {obj['id']}"
        nearest = min(parent, key=lambda p: math.dist(p, goal))
        assert math.dist(nearest, goal) < 16, f"Unreachable interaction: {obj['id']} ({nearest})"
        route = []
        while nearest is not None:
            route.append(list(nearest))
            nearest = parent[nearest]
        routes[obj["id"]] = list(reversed(route))
        print("REACHABLE", obj["id"], "steps=", len(route))
    assert sweep((1065, 800), (0, -250))[1] >= 768, "Tea table tunnelling"
    assert math.dist(sweep((960, 600), (160, 0)), (1120, 600)) < 0.01, "Invisible old partition"
    assert not {o["id"] for o in DATA["objects"]} & {"side_desk", "chair", "partition_post", "partition_beam", "door_frame"}, "Removed objects still active"
    for y in range(450, 821, 10):
        for x in range(1280, 1401, 10):
            assert not blocked((x, y)), f"Invisible obstacle on cleared floor at {(x, y)}"
    assert not blocked((700, 700)), "Old tea table footprint still blocked"
    # Distinguish reachable floor from decorative/unusable slivers.
    total = sum(not blocked((x, y)) for y in range(410, 831, 10) for x in range(140, 1401, 10))
    assert total == len(parent), "Isolated walkable region found"
    report = {"reachable_cells": len(parent), "sampled_free_cells": total, "routes": routes}
    out = ROOT / "previews/home_reference/routes.json"
    out.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("PASS: all interaction routes; solid furniture; swept movement; reachable cells=", len(parent))


if __name__ == "__main__":
    audit()
