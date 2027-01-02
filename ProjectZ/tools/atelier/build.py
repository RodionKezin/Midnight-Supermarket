"""blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/atelier/build.py -- draft.json dest --export --view sheet"""
import argparse
import json
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import atlas
import forge
import studio


def main(args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = .28
    job = json.loads(args.src.read_text(encoding="utf8"))
    dest = args.dest.resolve() / job["id"]
    dest.mkdir(parents=True, exist_ok=True)
    texture = atlas.Atlas(job["forms"], args.size)
    maps = texture.bake(dest, job["id"])
    material = atlas.material(job["id"], maps)
    collection = {}
    results = []
    for form in job["forms"]:
        # Keep the names of exported MeshParts independent of the order of the forms.
        objects = forge.assemble(form, texture, material)
        note = forge.report(form, objects)
        print("ART", job["id"], note["form"], note["triangles"], "tris", note["nodes"],
              "joints with geometry, largest", note["largest"], flush=True)
        if args.export:
            forge.export(dest, note, objects)
        for node in objects:
            name = f'{form["form"]}_{node.name}'
            node.name = name
            node.data.name = name
        results.append(note)
        collection[form["form"]] = objects
    report = dict(name=job["id"], texture=args.size, tiles=len(texture.tiles), forms=results)
    (dest / "report.json").write_text(json.dumps(report, indent=2), encoding="utf8")
    if args.view:
        studio.setup(scene, args.samples)
        for mode in args.view:
            scene.cycles.samples = {"silhouette": 2, "hero": args.samples*2}.get(mode, args.samples)
            unit = args.unit * 2 if mode == "hero" else args.unit
            studio.render(scene, dest, collection, mode, unit)


if __name__ == "__main__":
    options = argparse.ArgumentParser()
    options.add_argument("src", type=Path)
    options.add_argument("dest", type=Path)
    options.add_argument("--size", type=int, default=1024, choices=(512,1024,2048))
    options.add_argument("--unit", type=int, default=560)
    options.add_argument("--samples", type=int, default=8)
    options.add_argument("--view", nargs="+", choices=("preview","sheet","comparison","silhouette","hero"))
    options.add_argument("--export", action="store_true")
    main(options.parse_args(sys.argv[sys.argv.index("--") + 1:]))
