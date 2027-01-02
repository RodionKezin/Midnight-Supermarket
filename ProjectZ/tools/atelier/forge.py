"""Build rigid game meshes from the authored sections, with validated winding and analytic UVs."""
from math import cos, sin, tau
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from atlas import surfaces

FOLDS = []
NAMES = ("Companion", "Monkart", "Megakart", "Gigakart", "ZEvolution")


def axis(v):
    return (v[0], -v[2], v[1])


def data_for(joint, atlas):
    points, faces, uvs, smooth = [], [], [], []
    for index, s in enumerate(surfaces(joint)):
        face_start = len(faces)
        rings = s["rings"]
        centers = np.array(s["centers"])
        heights = np.insert(np.cumsum(np.linalg.norm(np.diff(centers, axis=0), axis=1)), 0, 0.)
        heights /= heights[-1]
        n = len(rings[0])
        start = len(points)
        sections = len(rings)

        def face(corners, uv, soft):
            faces.append(corners)
            uvs.extend(atlas.uv(s, u, v) for u, v in uv)
            smooth.append(soft)

        for ring in rings:
            points.extend(map(axis, ring))
        for i in range(sections - 1):
            lo = start + n * i
            hi = lo + n
            u0, u1 = .01 + .98 * heights[i], .01 + .98 * heights[i + 1]
            for k in range(n):
                after = (k + 1) % n
                a, b = .01 + .72 * k / n, .01 + .72 * (k + 1) / n
                corners = (lo + k, lo + after, hi + after, hi + k)
                uv = ((a, u0), (b, u0), (b, u1), (a, u1))
                # Bake the same diagonal as the low-level triangle builder.
                soft = s["style"] != "cut"
                face(corners[:3], uv[:3], soft)
                face((corners[0], *corners[2:]), (uv[0], *uv[2:]), soft)
        for end, row in enumerate((0, sections - 1)):
            cap = len(points)
            points.append(axis(centers[row]))
            base = start + row * n
            y = .27 if not end else .73
            def cap_uv(k):
                phi = tau * k / n
                return .869 + .116 * cos(phi), y + (.18 if end else -.18) * sin(phi)
            for k in range(n):
                a, b = k, (k+1) % n
                if not end:
                    a, b = b, a
                face((cap, base + a, base + b), ((.869, y), cap_uv(a), cap_uv(b)), False)
        # Closed shells intentionally overlap one another at joints. A *single* swept
        # surface must not fold back through itself. Adjacent triangles share edges.
        patch = [tuple(i-start for i in f) for f in faces[face_start:]]
        tree = BVHTree.FromPolygons(points[start:], patch, all_triangles=True)
        overlaps = [(i,j) for i,j in tree.overlap(tree)
                    if i < j and set(patch[i]).isdisjoint(patch[j])]
        if overlaps:
            FOLDS.append((joint["name"], index+1, s["pigment"], s["style"], len(overlaps), overlaps[0]))
    return points, faces, uvs, smooth


def validate(obj):
    mesh = obj.data
    if mesh.validate(verbose=False, clean_customdata=False):
        raise ValueError(f"Blender repaired {obj.name}")
    topology = bmesh.new()
    try:
        topology.from_mesh(mesh)
        assert all(e.is_manifold and e.is_contiguous for e in topology.edges), obj.name
        assert topology.calc_volume(signed=True) > 0., obj.name
        assert min(f.calc_area() for f in topology.faces) > 1e-10, obj.name
        assert all(f.normal.length > .99 for f in topology.faces), obj.name
    finally:
        topology.free()
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    assert np.isfinite(uv).all() and uv.min() > 0 and uv.max() < 1, obj.name
    tri = uv.reshape((-1, 3, 2))
    a, b = tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]
    assert np.min(a[:, 0] * b[:, 1] - b[:, 0] * a[:, 1]) > 1e-12, obj.name
    assert len(mesh.polygons) <= 10000, f"Split {obj.name} into smaller sections"


def assemble(page, atlas, material):
    objects = []
    for j in page["joints"]:
        if not surfaces(j):
            continue
        points, faces, tex, smooth = data_for(j, atlas)
        mesh = bpy.data.meshes.new(j["name"])
        mesh.from_pydata(points, [], faces)
        mesh.polygons.foreach_set("use_smooth", smooth)
        layer = mesh.uv_layers.new(name="Surface")
        layer.data.foreach_set("uv", np.array(tex, dtype=np.float32).ravel())
        mesh.materials.append(material)
        obj = bpy.data.objects.new(j["name"], mesh)
        obj.location = axis(j["center"])
        obj["Socket"] = j["name"]
        obj["ParentSocket"] = j["parent"]
        obj["Motion"] = j["kind"]
        bpy.context.scene.collection.objects.link(obj)
        validate(obj)
        objects.append(obj)
    bpy.context.view_layer.update()
    if FOLDS:
        for fold in FOLDS:
            print("FOLD", *fold)
        raise ValueError(f"{len(FOLDS)} self-intersecting surfaces in {NAMES[page['form']]}")
    return objects


def report(page, objects):
    lo, hi = bounds(objects)
    counts = {obj.name: len(obj.data.polygons) for obj in objects}
    return dict(form=NAMES[page["form"]], triangles=sum(counts.values()), nodes=len(objects),
                largest=max(counts.values()), minimum=list(lo), maximum=list(hi),
                meshes=counts, sockets=[{k:v for k,v in j.items() if k != "surfaces"} for j in page["joints"]])


def bounds(objects):
    corners = np.array([tuple(o.matrix_world @ Vector(p)) for o in objects for p in o.bound_box])
    return Vector(corners.min(axis=0)), Vector(corners.max(axis=0))


def export(folder, info, objects):
    path = folder / info["form"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.fbx(filepath=str(path.with_suffix(".fbx")), check_existing=False,
        use_selection=True, axis_forward="-Z", axis_up="Y", use_space_transform=True,
        use_custom_props=True, object_types={"MESH"}, mesh_smooth_type="FACE",
        apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", path_mode="RELATIVE", bake_anim=False)
    # Test the interchange product. Shift in the importer unit convention is checked via ratios.
    names = {o.name for o in objects}
    original = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(path.with_suffix(".fbx")), use_image_search=False)
    new = set(bpy.data.objects) - original
    meshes = [o for o in new if o.type == "MESH"]
    assert len(objects) == len(meshes)
    assert names == {o.get("Socket") for o in meshes}
    assert sum(len(o.data.polygons) for o in meshes) == info["triangles"]
    assert all(o.data.uv_layers.active is not None for o in meshes)
    l, h = bounds(meshes)
    before = np.array(info["maximum"])-np.array(info["minimum"])
    after = np.array(h) - np.array(l)
    ratio = after / before
    assert np.allclose(ratio, 1, rtol=.002, atol=.0001), (info["form"], ratio)
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    info["roundtrip"] = True
