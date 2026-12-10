"""Render the original campaign cast using Blender 4.3.

blender -b -t 4 -P art/characters/source/build_story.py
"""
from math import radians
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import block, configure, orb, pivot, plate, shaft, OUT, SOURCE

STEEL = "#8baba9"
GOLD = "#e4b767"
DARK = "#20282f"
CAST = {
    "commander": ("Rəna", "#bb8461", "#1e505a", "#163941", "#18242b"),
    "forester": ("Tural", "#ab7050", "#607855", "#293c31", "#573b2c"),
    "ferrier": ("Leyla", "#af7055", "#326b80", "#183f53", "#412d36"),
    "engineer": ("Murad", "#cf9b74", "#7e5136", "#493933", "#72594c"),
    "keeper": ("Aylin", "#815542", "#6a587f", "#353050", "#252032"),
    "merchant": ("Nigar", "#a76c50", "#823e49", "#472a43", "#28252b"),
}


def make(role, values, x):
    name, skin, coat, trim, hair = values
    root = pivot(name, None, (x, 0, 0))
    shaft("Portrait plinth", root, (0,0,.05),(0,0,.15),.68,trim,.67,12)
    shaft("Coat", root, (0,0,.15),(0,0,1.04),.53,coat,.67,10)
    for side in (-1, 1):
        orb("Shoulder",root,(side*.52,0,.86),(.29,.36,.28),coat,2)
        shaft("Lapel",root,(side*.31,-.34,1.08),(side*.10,-.53,.56),.095,trim,.065,6)
    shaft("Collar clasp",root,(-.16,-.58,.67),(.16,-.58,.67),.035,GOLD)
    shaft("Neck",root,(0,0,.97),(0,0,1.25),.20,skin,.19)
    orb("Hair silhouette",root,(0,.041,1.61),(.428,.385,.55),hair,2)
    orb("Face",root,(0,-.17,1.52),(.33,.31,.43),skin,2)
    orb("Jaw",root,(0,-.25,1.36),(.237,.22,.22),skin,2)
    for side in (-1,1):
        orb("Ear",root,(side*.325,-.11,1.47),(.075,.082,.117),skin,2)
        orb("Brow",root,(side*.137,-.405,1.64),(.105,.055,.039),hair,2)
        orb("Eye",root,(side*.128,-.44,1.575),(.072,.030,.033),"#e8cdab",2)
        orb("Pupil",root,(side*.121,-.463,1.575),(.030,.012,.027),DARK,2)
    orb("Nose",root,(0,-.461,1.493),(.079,.067,.091),skin,2)
    shaft("Mouth line",root,(-.08,-.443,1.37),(.08,-.443,1.37),.016,"#764537",sides=6)
    if role == "commander":
        orb("Watch helmet",root,(0,-.009,1.78),(.445,.432,.357),STEEL,2)
        shaft("Helmet brow plate",root,(-.36,-.355,1.747),(.36,-.355,1.747),.061,GOLD,.061,8)
        shaft("Red crest",root,(0,-.16,2.012),(0,.25,2.17),.112,"#a64542",.075)
        for side in (-1,1):
            orb("Watch pauldron",root,(side*.52,-.07,.99),(.29,.39,.133),STEEL,2)
    elif role == "forester":
        orb("Field hood",root,(0,.135,1.78),(.475,.395,.52),trim,2)
        shaft("Hood crown",root,(0,.06,1.96),(-.12,.29,2.24),.31,coat,.018,6)
        orb("Short beard",root,(0,-.216,1.295),(.254,.233,.173),hair,2)
        shaft("Oak staff",root,(.67,-.08,.12),(.82,.03,1.93),.055,"#92673c",.04)
        shaft("Staff twig",root,(.80,.01,1.68),(.96,.09,1.88),.037,"#92673c",.01)
        orb("Leaf clasp",root,(-.26,-.54,.96),(.11,.047,.07),"#a9c67b",2)
        strap = block("Trail satchel strap",root,(.09,-.532,.60),(.075,.046,.76),"#a37444")
        strap.rotation_euler.y = radians(-31)
        pouch = block("Field satchel",root,(-.30,-.46,.31),(.35,.22,.30),"#704736")
        pouch.rotation_euler.y = radians(-9)
        block("Satchel clasp",root,(-.30,-.586,.32),(.07,.031,.066),GOLD)
        for offset in (-.09,.09):
            shaft("Fletched trail marker",root,(.49+offset,.24,.57),(.60+offset,.33,1.59),.022,"#ac8361")
            shaft("Feather",root,(.59+offset,.32,1.43),(.60+offset,.33,1.60),.048,"#c7b88e",.012,5)
    elif role == "ferrier":
        orb("Sailcloth cap",root,(0,.007,1.857),(.45,.35,.279),coat,2)
        orb("Cap brim",root,(0,-.26,1.759),(.42,.285,.058),"#dbbb94",2)
        for side in (-1,1):
            for index in range(4):
                orb("Braided hair",root,(side*(.335-index*.025),-.187-index*.029,1.46-index*.15),(.10,.08,.11),hair,2)
            orb("Brass earring",root,(side*.372,-.19,1.362),(.043,.033,.075),GOLD,2)
        shaft("Oar",root,(.61,-.02,.10),(.92,.11,1.98),.05,"#8d6142",.05)
        plate("Oar blade",root,[(.87,1.79),(.98,1.8),(1.06,2.23),(.88,2.25),(.84,2.1)], .02,.083,"#ba8c5c")
    elif role == "engineer":
        for side in (-1,1):
            orb("Goggle frame",root,(side*.18,-.34,1.841),(.156,.073,.129),GOLD,2)
            orb("Goggle lens",root,(side*.18,-.4,1.841),(.106,.052,.088),"#435759",2)
        shaft("Goggle strap",root,(-.41,-.12,1.86),(.41,-.12,1.86),.066,trim)
        orb("Square beard",root,(0,-.213,1.263),(.26,.233,.208),hair,2)
        block("Leather apron",root,(0,-.49,.43),(.59,.14,.54),trim)
        shaft("Metal hammer handle",root,(.56,-.20,.24),(.82,-.16,1.42),.048,trim)
        tool=block("Rivet hammer",root,(.80,-.15,1.40),(.37,.225,.19),STEEL)
        tool.rotation_euler.y=radians(-16)
    elif role == "keeper":
        orb("Lighthouse hood",root,(0,.099,1.834),(.465,.374,.414),trim,2)
        shaft("Violet cowl",root,(-.43,-.28,1.114),(.43,-.28,1.114),.154,coat,.154)
        orb("Hood brooch",root,(0,-.446,1.093),(.087,.061,.084),GOLD,2)
        orb("Lantern amber",root,(.635,-.394,.68),(.159,.134,.203),"#ffdb77",2)
        for z in (.50,.86):
            shaft("Lantern rim",root,(.635,-.394,z),(.635,-.394,z+.053),.17,GOLD,.16,8)
        for dx,dy in ((-.13,0),(.13,0),(0,-.12),(0,.12)):
            shaft("Lantern cage",root,(.635+dx,-.394+dy,.50),(.635+dx,-.394+dy,.91),.017,trim)
    elif role == "merchant":
        orb("Silk head wrap", root, (0,.065,1.88), (.46,.40,.32), coat, 2)
        shaft("Embroidered wrap",root,(-.40,-.22,1.76),(.39,-.27,1.87),.073,"#cf9672",.055)
        orb("Wrap clasp",root,(-.26,-.32,1.80),(.087,.035,.080),GOLD,2)
        for side in (-1,1):
            orb("Copper earring",root,(side*.365,-.181,1.33),(.043,.034,.074),GOLD,2)
        ledger = block("Trade ledger",root,(-.28,-.48,.42),(.49,.17,.52),DARK)
        ledger.rotation_euler.y = radians(14)
        shaft("Ledger clasp",root,(-.39,-.57,.45),(-.12,-.57,.45),.021,GOLD)
        shaft("Scale stand",root,(.68,-.25,.28),(.68,-.25,1.25),.030,GOLD)
        shaft("Scale balance",root,(.42,-.25,1.19),(.93,-.25,1.19),.024,GOLD)
        for x in (.43,.92):
            shaft("Scale hanger",root,(x,-.25,1.17),(x,-.25,.98),.009,STEEL)
            orb("Copper pan",root,(x,-.25,.98),(.126,.113,.034),GOLD,2)
    return root


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.name = "Duman Limanı · Kampaniya personajları"
    configure(scene, 1, 1)
    scene.render.resolution_x = scene.render.resolution_y = 320
    data = bpy.data.cameras.new("Portrait camera")
    camera = bpy.data.objects.new("Portrait camera", data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    data.type = "ORTHO"
    data.ortho_scale = 2.62
    angle = Vector((1.9, -7.5, 1.35))
    camera.rotation_euler = angle.to_track_quat("Z", "Y").to_euler()
    models = {key:make(key, values, index * 3.6) for index,(key,values) in enumerate(CAST.items())}
    camera.location = Vector((0,0,1.13)) + angle
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "harbor-story.blend"), compress=True)
    selected = set(sys.argv[sys.argv.index("--") + 1:]) if "--" in sys.argv else set(models)
    for key, model in models.items():
        if key not in selected:
            continue
        camera.location = Vector((model.location.x,0,1.13)) + angle
        scene.render.filepath = str(OUT / f"story_{key}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
