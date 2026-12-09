#!/usr/bin/env python3
"""Build generator URL-hash selections for the 雾隐森林 (Wuyin Forest) cast.

Reads the generator's sheet_definitions so names/variants stay in sync.

Usage:
  python3 build_characters.py /path/to/Universal-LPC-Spritesheet-Character-Generator
or set LPC_GENERATOR. Writes ../characters.json.
"""
import json, os, urllib.parse, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("LPC_GENERATOR", "")
if not ROOT or not os.path.isdir(os.path.join(ROOT, "sheet_definitions")):
    sys.exit("pass the generator clone path as argv[1] or set LPC_GENERATOR")
OUT = os.path.join(HERE, "..", "characters.json")

def item(path, variant=None, recolor=None):
    d = json.load(open(os.path.join(ROOT, path)))
    name = d["name"].replace(" ", "_")
    if variant:
        val = f"{name}_{variant.replace(' ', '_')}"
    elif recolor:
        val = f"{name}_{recolor.replace(' ', '_')}"
    else:
        val = name
    return d["type_name"], val

# bodyType, [(json, variant, recolor)], attack description
CHARS = {
 "01-skeleton": {
   "name": "骨头人", "en": "Skeleton", "bodyType": "male",
   "note": "bare skeleton + rusty dagger (no armour layers)",
   "attack": {"row": 15, "size": 64, "frames": 6, "label": "slash · rusty dagger"},
   "items": [
     ("sheet_definitions/body/special/body_skeleton.json", None, "white"),
     ("sheet_definitions/head/heads/undead/heads_skeleton.json", None, "white"),
     ("sheet_definitions/weapons/sword/weapon_sword_dagger.json", "dagger", None),
   ],
 },
 "02-minotaur": {
   "name": "牛头人", "en": "Minotaur", "bodyType": "male",
   "note": "bull head + leather armour + black pants + red sash + waraxe",
   "attack": {"extra": 576, "size": 192, "frames": 6, "label": "slash · waraxe (oversize)"},
   "items": [
     ("sheet_definitions/body/body.json", None, "brown"),
     ("sheet_definitions/head/heads/beast/heads_minotaur.json", None, "brown"),
     ("sheet_definitions/torso/armour/torso_armour_leather.json", None, "leather"),
     ("sheet_definitions/legs/pants/legs_pants2.json", None, "black"),
     ("sheet_definitions/torso/waist/belt_sash.json", "red", None),
     ("sheet_definitions/feet/shoes/feet_shoes_revised.json", None, "black"),
     ("sheet_definitions/weapons/blunt/weapon_blunt_waraxe.json", "waraxe", None),
   ],
 },
 "03-zeus-spear": {
   "name": "宙斯护卫·枪", "en": "Zeus Guard (spear)", "bodyType": "male",
   "note": "gold plate + greathelm + white cloak + crusader shield + gold spear",
   "attack": {"row": 7, "size": 64, "frames": 8, "label": "thrust · gold spear"},
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/torso/armour/torso_armour_plate.json", None, "gold"),
     ("sheet_definitions/arms/arms_armour.json", None, "gold"),
     ("sheet_definitions/headwear/helmets/helmets/hat_helmet_greathelm.json", None, "gold"),
     ("sheet_definitions/legs/legs_armour.json", None, "gold"),
     ("sheet_definitions/feet/feet_armour.json", None, "gold"),
     ("sheet_definitions/torso/cape/cape_solid.json", None, "white"),
     ("sheet_definitions/weapons/shields/engrailed/shield_crusader.json", "crusader", None),
     ("sheet_definitions/weapons/polearm/weapon_polearm_spear.json", "gold", None),
   ],
 },
 "04-zeus-blade": {
   "name": "宙斯护卫·刀", "en": "Zeus Guard (blade)", "bodyType": "male",
   "note": "same gold kit, armet, one gold arming sword (dual-wield unsupported)",
   "attack": {"extra": 384, "size": 128, "frames": 6, "label": "slash · arming sword (128 px area)"},
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/torso/armour/torso_armour_plate.json", None, "gold"),
     ("sheet_definitions/arms/arms_armour.json", None, "gold"),
     ("sheet_definitions/headwear/helmets/helmets/hat_helmet_armet.json", None, "gold"),
     ("sheet_definitions/legs/legs_armour.json", None, "gold"),
     ("sheet_definitions/feet/feet_armour.json", None, "gold"),
     ("sheet_definitions/torso/cape/cape_solid.json", None, "white"),
     ("sheet_definitions/weapons/sword/weapon_sword_arming.json", "gold", None),
   ],
 },
 "05-mist-treant": {
   "name": "雾影树人", "en": "Mist Treant", "bodyType": "muscular",
   "note": "LOOSE: troll head + forest-green muscular body + tattered bark cape (no treant body exists)",
   "attack": {"row": 15, "size": 64, "frames": 6, "label": "slash · unarmed claw"},
   "items": [
     ("sheet_definitions/body/body.json", None, "green"),
     ("sheet_definitions/head/heads/fantasy/heads_troll.json", None, None),
     ("sheet_definitions/torso/cape/cape_tattered.json", None, "walnut"),
   ],
 },
 "06-mutant-archer": {
   "name": "变异弓手", "en": "Mutant Archer", "bodyType": "male",
   "note": "black hood + black face mask + black tattered cape + iron bow",
   "attack": {"row": 19, "size": 64, "frames": 13, "label": "shoot · iron bow"},
   "items": [
     ("sheet_definitions/body/body.json", None, "light"),
     ("sheet_definitions/head/heads/human/heads_human_male.json", None, "light"),
     ("sheet_definitions/headwear/coverings/hoods/hat_hood_cloth.json", None, "black"),
     ("sheet_definitions/headwear/accessories/facial_mask_plain.json", "black", None),
     ("sheet_definitions/torso/cape/cape_tattered.json", None, "black"),
     ("sheet_definitions/legs/pants/legs_pants2.json", None, "charcoal"),
     ("sheet_definitions/feet/shoes/feet_shoes_revised.json", None, "black"),
     ("sheet_definitions/weapons/ranged/bow/weapon_ranged_bow_normal.json", "iron", None),
   ],
 },
 "07-tree-king": {
   "name": "树人之王", "en": "Tree King (boss)", "bodyType": "male",
   "note": "LOOSE: troll head + brown body + bark cape + lizard tail + hook hand (no giant/tree/cannon art)",
   "attack": {"row": 15, "size": 64, "frames": 6, "label": "slash · claw (unarmed)"},
   "items": [
     ("sheet_definitions/body/body.json", None, "brown"),
     ("sheet_definitions/head/heads/fantasy/heads_troll.json", None, None),
     ("sheet_definitions/torso/cape/cape_tattered.json", None, "green"),
     ("sheet_definitions/body/lizard/tail_lizard.json", None, None),
     ("sheet_definitions/body/prostheses/prosthesis_hook.json", None, "steel"),
   ],
 },
}

out = {}
for slug, cfg in CHARS.items():
    params = [("sex", cfg["bodyType"])]
    seen = {}
    for path, variant, recolor in cfg["items"]:
        t, v = item(path, variant, recolor)
        if t in seen:
            print(f"WARN {slug}: duplicate type {t}: {seen[t]} vs {v}", file=sys.stderr)
        seen[t] = v
        params.append((t, v))
    hashstr = "&".join(f"{urllib.parse.quote(k)}={urllib.parse.quote(v)}" for k, v in params)
    out[slug] = {"name": cfg["name"], "en": cfg["en"], "note": cfg["note"],
                 "bodyType": cfg["bodyType"], "attack": cfg["attack"],
                 "hash": hashstr, "params": params}
    print(slug, cfg["name"], "|", cfg["en"])
    for k, v in params:
        print("   ", k, "=", v)

json.dump(out, open(OUT, "w"), ensure_ascii=False, indent=1)
print("wrote", OUT)
