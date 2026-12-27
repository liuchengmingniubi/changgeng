"""Build a local browser QA companion from the same Godot layout contract."""
import json
import base64
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
layout = json.loads((ROOT / "assets/art/home_reference/layout.json").read_text(encoding="utf-8"))
template = (ROOT / "tools/home_reference_preview.html").read_text(encoding="utf-8")
def data_url(relative):
    return "data:image/png;base64," + base64.b64encode((ROOT / relative).read_bytes()).decode("ascii")

assets = {"hero": data_url("assets/art/home_reference/" + layout["hero"]["texture"]), "attack": data_url("assets/art/hero_iron_attack_v5.png")}
(ROOT / "previews/home_reference/play.html").write_text(
    template.replace("/*LAYOUT*/null", json.dumps(layout, ensure_ascii=False))
    .replace("/*ASSETS*/null", json.dumps(assets))
    .replace("__ROOM_DATA_URL__", data_url("assets/art/home_reference/" + layout.get("texture", "room.png"))), encoding="utf-8"
)
print("Built previews/home_reference/play.html")
