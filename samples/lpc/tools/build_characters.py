"""Build LPC generator URL-hash selections for the four evaluation characters.

Usage:
  python3 build_characters.py /path/to/Universal-LPC-Spritesheet-Character-Generator
or set LPC_GENERATOR. Writes characters.json next to this script's parent.
"""
import json, os, urllib.parse, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("LPC_GENERATOR", "")
if not ROOT or not os.path.isdir(os.path.join(ROOT, "sheet_definitions")):
    sys.exit("pass the generator clone path as argv[1] or set LPC_GENERATOR")
OUT_DIR = os.path.join(HERE, "..")

def load_item(path):
    return json.load(open(os.path.join(ROOT, path)))

def make_param(path, variant=None, recolor=None):
    d = load_item(path)
    name = d["name"].replace(" ", "_")
    if variant:
        val = f"{name}_{variant.replace(' ', '_')}"
    elif recolor:
        val = f"{name}_{recolor.replace(' ', '_')}"
    else:
        val = name
    return d["type_name"], val

CHARS = {
 "01-rifleman": {
   "label": "Rifleman (crossbow / trench coat)",
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/headwear/hats/caps/hat_cap_leather.json", "black", None),
     ("sheet_definitions/torso/jacket/torso_jacket_trench.json", "dark gray", None),
     ("sheet_definitions/legs/pants/legs_pants2.json", None, "charcoal"),
     ("sheet_definitions/feet/shoes/feet_shoes_revised.json", None, "black"),
     ("sheet_definitions/weapons/ranged/weapon_ranged_crossbow.json", "crossbow", None),
   ],
   "attack_row": "thrust",
 },
 "02-knight": {
   "label": "Helmeted knight (plate + greathelm)",
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/torso/armour/torso_armour_plate.json", None, "steel"),
     ("sheet_definitions/arms/arms_armour.json", None, "steel"),
     ("sheet_definitions/headwear/helmets/helmets/hat_helmet_greathelm.json", None, "steel"),
     ("sheet_definitions/legs/legs_armour.json", None, "steel"),
     ("sheet_definitions/feet/feet_armour.json", None, "steel"),
     ("sheet_definitions/weapons/shields/heater/shield_heater_revised_wood.json", None, "walnut"),
     ("sheet_definitions/weapons/sword/weapon_sword_longsword.json", "longsword", None),
   ],
   "attack_row": "slash",
 },
 "03-caster": {
   "label": "Hooded caster (hood + dress + staff)",
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/headwear/coverings/hoods/hat_hood_cloth.json", None, "black"),
     ("sheet_definitions/torso/jacket/torso_jacket_frock.json", "black", None),
     ("sheet_definitions/legs/pants/legs_pants2.json", None, "charcoal"),
     ("sheet_definitions/feet/shoes/feet_shoes_revised.json", None, "black"),
     ("sheet_definitions/weapons/magic/weapon_magic_simple.json", "simple", None),
   ],
   "attack_row": "spellcast",
 },
 "04-brute": {
   "label": "Heavy armoured brute (horned + waraxe)",
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/torso/armour/torso_armour_plate.json", None, "steel"),
     ("sheet_definitions/arms/arms_armour.json", None, "steel"),
     ("sheet_definitions/arms/shoulders/shoulders_pauldrons.json", None, "charcoal"),
     ("sheet_definitions/headwear/helmets/helmets/hat_helmet_horned.json", None, "steel"),
     ("sheet_definitions/legs/legs_armour.json", None, "steel"),
     ("sheet_definitions/feet/feet_armour.json", None, "steel"),
     ("sheet_definitions/weapons/blunt/weapon_blunt_waraxe.json", "waraxe", None),
   ],
   "attack_row": "slash",
 },
}

out = {}
for slug, cfg in CHARS.items():
    params = [("sex", "male")]
    seen = {}
    for path, variant, recolor in cfg["items"]:
        t, v = make_param(path, variant, recolor)
        if t in seen:
            print(f"WARN {slug}: duplicate type {t}: {seen[t]} vs {v}", file=sys.stderr)
        seen[t] = v
        params.append((t, v))
    hashstr = "&".join(f"{urllib.parse.quote(str(k))}={urllib.parse.quote(str(v))}" for k, v in params)
    out[slug] = {"label": cfg["label"], "attack_row": cfg["attack_row"], "hash": hashstr, "params": params}
    print(slug, cfg["label"])
    for k, v in params[1:]:
        print("   ", k, "=", v)

json.dump(out, open(os.path.join(OUT_DIR, "characters.json"), "w"), indent=1)
