"""Orthographic model review. One instance of every joint per view, shared mesh data."""
from math import radians
import bpy
from mathutils import Matrix, Vector


def setup(scene, samples):
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = False
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("Navy studio")
    scene.world.use_nodes = True
    nodes = scene.world.node_tree.nodes
    links = scene.world.node_tree.links
    ambient = nodes.get("Background")
    ambient.inputs[0].default_value = (.72, .81, 1, 1)
    ambient.inputs[1].default_value = .64
    back = nodes.new("ShaderNodeBackground")
    back.name = "Backdrop"
    back.inputs[0].default_value = (.016, .031, .063, 1)
    mix = nodes.new("ShaderNodeMixShader")
    rays = nodes.new("ShaderNodeLightPath")
    links.new(rays.outputs['Is Camera Ray'], mix.inputs[0])
    links.new(ambient.outputs[0], mix.inputs[1])
    links.new(back.outputs[0], mix.inputs[2])
    links.new(mix.outputs[0], nodes.get("World Output").inputs["Surface"])
    cam = bpy.data.cameras.new("Ortho")
    cam.type = "ORTHO"
    scene.camera = bpy.data.objects.new("Lens", cam)
    scene.collection.objects.link(scene.camera)
    scene.camera.location = (0, 85, 0)
    scene.camera.rotation_euler = Vector((0,-1,0)).to_track_quat("-Z", "Y").to_euler()
    for i, (direction, power, color) in enumerate((
        ((.8, .67, 1.3), 3.1, (1, .87, .7)),
        ((-.77, -.81, .81), 4.5, (.45, .77, 1)),
        ((.47, -.73, .28), 1.9, (1, .42, .19)),
        ((-.38, .84, .31), 1.12, (.61, .84, 1)),
    )):
        light = bpy.data.lights.new("Strip", type="SUN")
        light.angle = .6 if i==0 else .38
        light.energy, light.color = power, color
        o = bpy.data.objects.new("Strip", light)
        o.rotation_euler = (-Vector(direction)).to_track_quat("-Z","Y").to_euler()
        scene.collection.objects.link(o)
    for o in scene.objects:
        if o.type == "MESH":
            o.hide_render = True


def render(scene, dest, collection, mode, unit):
    forms = sorted(collection)
    if mode in ("sheet", "silhouette"):
        rows = len(forms)
        cells = [(k, yaw, elev) for k in forms for yaw, elev in ((0, 3), (-90, 2), (180, 3), (34, 16))]
    elif mode == "comparison":
        cells = [(k, 29, 16) for k in forms if k]
        rows = 1
    elif mode == "hero":
        cells = [(max(forms), 31, 9)]
        rows = 1
    else:
        cells = [(max(forms), yaw, elev) for yaw,elev in ((31,14), (0,2), (-90,1),(149,12))]
        rows = 2
    cols = len(cells)//rows
    prototypes = []
    for n, (form, yaw, elevation) in enumerate(cells):
        group = collection[form]
        rotation = Matrix.Rotation(-radians(elevation), 4, "X") @ Matrix.Rotation(radians(yaw), 4, "Z")
        corners = [rotation @ node.matrix_world @ Vector(p) for node in group for p in node.bound_box]
        lo = Vector(min(c[i] for c in corners) for i in range(3))
        hi = Vector(max(c[i] for c in corners) for i in range(3))
        span = max(hi.x-lo.x,hi.z-lo.z)
        scale = 10.88/span
        position = Vector((((cols-1)/2-(n%cols))*12, 0, ((rows-1)/2-(n//cols))*12))
        transform = (Matrix.Translation(position) @ Matrix.Scale(scale, 4)
                     @ Matrix.Translation(-(lo+hi)*.5) @ rotation)
        for node in group:
            clone = node.copy()
            clone.hide_render = False
            scene.collection.objects.link(clone)
            clone.matrix_world = transform @ node.matrix_world
            prototypes.append(clone)
    background = scene.world.node_tree.nodes.get("Backdrop").inputs[0]
    old = tuple(background.default_value)
    if mode == "silhouette":
        mat = bpy.data.materials.new("Black")
        mat.use_nodes = True
        links = mat.node_tree.links
        nodes = mat.node_tree.nodes
        shade = nodes.new("ShaderNodeEmission")
        shade.inputs[0].default_value = (.001,.001,.001,1)
        links.new(shade.outputs[0], nodes.get("Material Output").inputs[0])
        scene.view_layers[0].material_override = mat
        background.default_value = (1.45,1.45,1.45,1)
    scene.camera.data.ortho_scale = max(rows,cols)*12
    scene.render.resolution_x = unit * cols
    scene.render.resolution_y = unit * rows
    scene.render.filepath = str(dest / f"{mode}.png")
    bpy.ops.render.render(write_still=True)
    scene.view_layers[0].material_override = None
    background.default_value = old
    for o in prototypes:
        bpy.data.objects.remove(o, do_unlink=True)
