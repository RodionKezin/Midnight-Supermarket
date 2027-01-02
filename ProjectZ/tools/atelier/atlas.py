"""Original tileable surface studies. Channels are written linearly except for sRGB paint."""
from math import ceil, sqrt
from pathlib import Path
from struct import pack
from zlib import compress, crc32

import bpy
import numpy as np

# Roughness, metalness, relief. Keep silhouettes readable when specular is off.
FINISH = {
    "alloy": (.32, .74, .057), "gold": (.28, .69, .048), "ceramic": (.37, .22, .032),
    "enamel": (.32, .37, .033), "scale": (.53, .06, .32), "skin": (.54, .025, .028),
    "fur": (.74, 0., .175), "feather": (.55, .045, .23), "shell": (.36, .27, .14),
    "membrane": (.6, .01, .056), "rubber": (.78, .0, .14), "matte": (.61, .07, .06),
    "ivory": (.39, .14, .038), "eye": (.25, .0, .012), "glass": (.21, .31, .019),
    "ice": (.23, .23, .11), "light": (.36, .02, .0), "stone": (.77, .03, .23),
}


def write_png(path: Path, src):
    """Raw rows avoid Blender's display transform on data maps."""
    data = np.clip(np.rint(src[::-1] * 255), 0, 255).astype("u1")
    h, w = data.shape[:2]
    kind = 2 if data.ndim == 3 else 0
    def chunk(label, content):
        return pack(">I", len(content)) + label + content + pack(">I", crc32(label + content))
    header = pack(">IIBBBBB", w, h, 8, kind, 0, 0, 0)
    stream = b"".join(b"\x00" + row.tobytes() for row in data)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                     + chunk(b"IDAT", compress(stream, 7)) + chunk(b"IEND", b""))


def pigment(surface):
    return surface["pigment"], surface["color"], surface["finish"]


def study(tint, finish, n):
    rough, metal, relief = FINISH[finish]
    y, x = np.mgrid[0:n, 0:n] / max(n - 1, 1)
    tau = np.pi * 2
    weave = np.sin(tau * (29 * x + .31 * np.cos(9 * tau * y)))
    grain = np.sin(tau * (53 * y + .1 * np.sin(tau * 2 * x)))
    stripe = np.sin(tau * (5 * x + y + .23 * np.sin(tau * 4 * x)))
    # Tile horizontally across the azimuth seam. Preserve shadow in the root of a feather.
    tone = .91 + .09 * np.cos(tau * (x - .13)) + .045 * np.sin(tau * (y - .22))
    bump = .085 * grain + .12 * weave
    if finish == "scale":
        row = y * 9
        u = ((x * 13 + np.floor(row) * .5) % 1) - .5
        layer = (row % 1) - .82 + 1.35 * u * u
        line = np.exp(-85 * layer ** 2)
        glint = np.exp(-90 * (layer + .14) ** 2)
        tone = tone - .19 * line + .092 * glint + .035 * stripe
        bump = .09 * bump + glint * .54 - line
    elif finish in {"fur", "feather"}:
        z = x * (20 if finish == "fur" else 12)
        cut = z + (1.8 if finish == "fur" else 3.2) * (y - .5) ** 2
        locks = np.cos(tau * (cut + .14 * np.sin(tau * (3 * x + y))))
        hair = np.sin(tau * cut * 2)
        bump = .57 * locks + .24 * hair + .2 * bump
        tone = tone - .05 + .16 * y + .081 * locks + .035 * hair
    elif finish in {"ice", "stone", "shell"}:
        facet = np.floor(stripe * 2 + .5) / 2
        bump = facet + bump * .4
        tone = tone + .092 * facet + .054 * np.sin(tau * (2 * x - 3 * y))
    elif finish == "rubber":
        tread = np.cos(tau * (12 * x + 3 * np.abs(y - .5)))
        bump = tread - .15 * weave
        tone = .83 + tread * .1
    elif finish in {"alloy", "gold", "enamel", "ceramic"}:
        bevel = np.exp(-((y - .93) * 31) ** 2)
        tone = tone + .074 * bevel + (.019 if finish == "alloy" else .008) * grain
        bump = .69 * bevel + .31 * grain
    elif finish in {"eye", "light"}:
        tone = .98 + .02 * np.cos(tau * x)
    else:
        tone += stripe * .021
    color = np.array(tuple(bytes.fromhex(tint))) / 255
    rgb = tone[:, :, None] * color
    rough_map = np.clip(rough + bump * .032, .17, .86)
    metal_map = np.full_like(tone, metal)
    dv, du = np.gradient(bump)
    normal = np.stack((-du * relief, -dv * relief, np.ones_like(du)), axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    glow = rgb * (.84 if finish == "light" else 0)
    return rgb, normal * .5 + .5, rough_map, metal_map, glow


class Atlas:
    """Each pigment shares a padded tile across joints and forms. Caps use separate UV discs."""
    def __init__(self, forms, size):
        keys = sorted({pigment(s) for form in forms for j in form["joints"] for s in surfaces(j)})
        self.grid = ceil(sqrt(len(keys)))
        self.size = size
        self.units = size // self.grid
        self.padding = max(3, self.units // 25)
        self.tiles = {key: (i % self.grid, i // self.grid) for i, key in enumerate(keys)}

    def uv(self, surface, u, v):
        x, y = self.tiles[pigment(surface)]
        p = self.padding + .5
        span = self.units - 2 * p
        return ((x * self.units + p + u * span) / self.size,
                (y * self.units + p + v * span) / self.size)

    def bake(self, folder, prefix):
        channels = ("Color", "Normal", "Roughness", "Metalness", "Emission")
        target = [np.zeros((self.size, self.size, *shape), dtype=np.float32)
                  for shape in ((3,), (3,), (), (), (3,))]
        target[1][:] = (.5, .5, 1)
        target[2][:] = .5
        n, p = self.units, self.padding
        for (_, color, finish), (x, y) in self.tiles.items():
            for dest, src in zip(target, study(color, finish, n - 2 * p)):
                pad = [(p, p), (p, p)] + ([(0, 0)] if src.ndim == 3 else [])
                dest[y*n:(y+1)*n, x*n:(x+1)*n] = np.pad(src, pad, "edge")
        paths = {}
        for channel, data in zip(channels, target):
            path = folder / f"{prefix}_{channel}.png"
            write_png(path, data)
            paths[channel] = path
        return paths


def surfaces(joint):
    # Lune encodes an empty array without numeric keys as an empty JSON object.
    return joint["surfaces"] or []


def material(name, paths):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes.get("Principled BSDF")
    for i, (suffix, target) in enumerate([
        ("Color", "Base Color"), ("Normal", "Normal"), ("Roughness", "Roughness"),
        ("Metalness", "Metallic"), ("Emission", "Emission Color")
    ]):
        tex = nodes.new("ShaderNodeTexImage")
        tex.location = (-850, 510 - i * 320)
        tex.image = bpy.data.images.load(str(paths[suffix]), check_existing=True)
        if suffix in {"Roughness", "Metalness", "Normal"}:
            tex.image.colorspace_settings.name = "Non-Color"
        result = tex.outputs["Color"]
        if suffix == "Normal":
            normal = nodes.new("ShaderNodeNormalMap")
            normal.location = (-475, -50)
            links.new(result, normal.inputs["Color"])
            result = normal.outputs["Normal"]
        links.new(result, shader.inputs[target])
    shader.inputs["Emission Strength"].default_value = .84
    return mat
