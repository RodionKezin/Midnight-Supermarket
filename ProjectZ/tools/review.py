"""Blender model inspection. Native Luau shapes, offline lighting, no imported asset."""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

source, dest, *params = sys.argv[sys.argv.index("--") + 1:]
job = json.loads(Path(source).read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
data = bpy.data
scene.render.engine = "CYCLES"
scene.cycles.samples = int(params[0]) if params else 6
scene.cycles.max_bounces = 3
scene.cycles.use_denoising = False
scene.render.threads_mode = "FIXED"
scene.render.threads = 4
scene.render.resolution_x, scene.render.resolution_y = job["w"], job["h"]
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.world = data.worlds.new("Day")
scene.world.use_nodes = True
sky = scene.world.node_tree.nodes.get("Background")
sky.inputs[0].default_value = (.51, .66, .95, 1)
sky.inputs[1].default_value = .86
scene.render.film_transparent = False
objects = scene.collection.objects
if "scale" in job:
    # A separate environment on camera rays keeps reflections from looking flat.
    graph = scene.world.node_tree
    mix = graph.nodes.new("ShaderNodeMixShader")
    path = graph.nodes.new("ShaderNodeLightPath")
    back = graph.nodes.new("ShaderNodeBackground")
    back.inputs[0].default_value = (.011, .02, .047, 1)
    graph.links.new(path.outputs["Is Camera Ray"], mix.inputs[0])
    graph.links.new(sky.outputs[0], mix.inputs[1])
    graph.links.new(back.outputs[0], mix.inputs[2])
    graph.links.new(mix.outputs[0], graph.nodes.get("World Output").inputs[0])

# Rotate Roblox's Y-up coordinates without reflecting the model.
axis = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
shapes, materials = {}, {}


def primitive(shape):
    if shape == "Ball":
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=24, ring_count=14)
    elif shape == "Cylinder":
        bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=24)
    else:
        vertices = [(x, y, z) for x in (-.5, .5) for y in (-.5, .5)
                    for z in (-.5, .5)]
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1),
                 (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        if shape == "Wedge":
            faces = [(0, 1, 3), (4, 7, 5), (0, 4, 5, 1), (0, 3, 7, 4), (1, 5, 7, 3)]
        mesh = data.meshes.new(shape)
        mesh.from_pydata(vertices, [], faces)
        return mesh
    base = bpy.context.object
    mesh = base.data
    if shape == "Cylinder":
        mesh.transform(Matrix.Rotation(math.pi/2, 4, "Y"))
    for face in mesh.polygons:
        face.use_smooth = len(face.vertices) <= 4
    data.objects.remove(base, do_unlink=True)
    return mesh


def material(name, color):
    key = name, tuple(color)
    if key in materials:
        return materials[key]
    mat = data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    rgb = [s**2.2 for s in color] + [1]
    shader.inputs["Base Color"].default_value = rgb
    shader.inputs["Metallic"].default_value = .36 if name == "Metal" else .06
    shader.inputs["Roughness"].default_value = .31 if name in ("Metal", "Glass") else .57
    if name == "Neon":
        shader.inputs["Emission Color"].default_value = rgb
        shader.inputs["Emission Strength"].default_value = 1.6
    materials[key] = mat
    return mat


for shape, size, frame, rgb, mat_name in job["parts"]:
    if shape not in shapes:
        shapes[shape] = primitive(shape)
        shapes[shape].materials.append(None)
    obj = data.objects.new(shape, shapes[shape])
    objects.link(obj)
    q = Matrix([frame[i:i+3] for i in (3, 6, 9)])
    obj.matrix_world = Matrix.Translation(axis @ Vector(frame[:3])) @ (axis @ q).to_4x4()
    obj.scale = size
    obj.material_slots[0].link = "OBJECT"
    obj.material_slots[0].material = material(mat_name, rgb)


def sun(power, pos, color):
    light = data.lights.new("Key", "SUN")
    light.energy, light.angle, light.color = power, .2, color
    obj = data.objects.new("Light", light)
    objects.link(obj)
    obj.rotation_euler = (-Vector(pos)).to_track_quat("-Z", "Y").to_euler()


if job.get("light") == "Crater":
    sky.inputs[0].default_value = (.81, .32, .20, 1)
    sky.inputs[1].default_value = .57
    sun(4.8, (5, 7, 4), (1, .59, .32))
    sun(1.84, (-3, -6, 5), (.63, .66, 1))
elif job.get("light") == "Prism":
    sky.inputs[0].default_value = (.17, .22, .45, 1)
    sky.inputs[1].default_value = .49
    sun(3.1, (4, 8, 5), (.29, .73, 1))
    sun(1.9, (-4, -3, 6), (.86, .62, 1))
elif job.get("light") == "Canopy":
    sky.inputs[0].default_value = (.94, .61, .51, 1)
    sun(4.2, (4, 3, 5), (1, .73, .45))
    sun(1.75, (-6, -4, 5), (.68, .83, 1))
else:
    sun(3.25, (-5, 5, 10), (1, .87, .72))
    sun(1.65, (4, -3, 4), (.68, .87, 1))
cam = data.cameras.new("Review")
camera = data.objects.new("Review", cam)
objects.link(camera)
camera.location = axis @ Vector(job["camera"])
camera.rotation_euler = (axis @ Vector(job["at"]) - camera.location).to_track_quat("-Z", "Y").to_euler()
cam.clip_end = 8000
if "scale" in job:
    cam.type, cam.ortho_scale = "ORTHO", job["scale"]
else:
    cam.lens = job.get("lens", 22)
scene.camera = camera
scene.render.filepath = dest
if len(params) > 1:
    bpy.ops.wm.save_as_mainfile(filepath=params[1])
bpy.ops.render.render(write_still=True)
