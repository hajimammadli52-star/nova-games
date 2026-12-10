"""Render close-ups from the original animated battle models with Blender 4.3."""
from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import KINDS, OUT, SOURCE, configure


def main():
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE / "harbor-units.blend"))
    scene = bpy.context.scene
    configure(scene, 1, 1)
    scene.render.resolution_x = scene.render.resolution_y = 384
    scene.frame_set(1)
    camera_data = bpy.data.cameras.new("Army showcase")
    camera = bpy.data.objects.new("Army showcase", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 3.35
    offset = Vector((2.75, -8, 2.75))
    camera.rotation_euler = offset.to_track_quat("Z", "Y").to_euler()
    models = {kind: scene.objects[kind] for kind in KINDS}
    for kind, root in models.items():
        for other in models.values():
            for part in other.children_recursive:
                part.hide_render = other != root
        camera.location = Vector((root.location.x, 0, 1.25)) + offset
        scene.render.filepath = str(OUT / f"showcase_{kind}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
