"""The museum's palette: the one list of materials for both Blender previews and Roblox.

name: (Roblox material, (r, g, b), {other Roblox properties})
Running this file writes it out as studio/museum/Palette.luau.
"""
from pathlib import Path

PALETTE = {
    # Stone
    "Limestone": ("Limestone", (226, 214, 192), {}),
    "Travertine": ("Limestone", (206, 190, 164), {}),
    "Plaster": ("SmoothPlastic", (238, 232, 220), {}),
    "Statue": ("Marble", (244, 241, 234), {}),
    "MarbleWhite": ("Marble", (236, 232, 224), {"Reflectance": 0.04}),
    "MarbleCream": ("Marble", (224, 204, 172), {"Reflectance": 0.04}),
    "MarbleAmber": ("Marble", (190, 116, 62), {"Reflectance": 0.05}),
    "MarbleRose": ("Marble", (158, 84, 74), {"Reflectance": 0.05}),
    "MarbleGreen": ("Marble", (38, 78, 64), {"Reflectance": 0.06}),
    "MarbleBlack": ("Marble", (34, 32, 36), {"Reflectance": 0.07}),
    "MarbleBlue": ("Marble", (52, 72, 104), {"Reflectance": 0.05}),
    "Granite": ("Granite", (112, 106, 104), {}),
    "Sandstone": ("Sandstone", (206, 168, 112), {}),
    "SandstoneDark": ("Sandstone", (158, 118, 74), {}),
    "Sand": ("Sand", (214, 184, 132), {}),
    "SeaBed": ("Sand", (104, 118, 130), {}),
    "Earth": ("Ground", (112, 84, 60), {}),
    "EarthDark": ("Ground", (70, 54, 42), {}),
    "Slate": ("Slate", (74, 78, 86), {}),
    "Rock": ("Rock", (104, 98, 92), {}),
    "RockDark": ("Basalt", (48, 46, 50), {}),
    "Moon": ("Slate", (158, 158, 162), {}),
    "Terracotta": ("Sandstone", (176, 98, 66), {}),
    "TerracottaGrey": ("Sandstone", (150, 128, 108), {}),
    "Concrete": ("Concrete", (196, 194, 190), {}),
    "Grass": ("Grass", (86, 122, 62), {}),
    "Moss": ("LeafyGrass", (84, 110, 58), {}),
    "Bone": ("Sandstone", (224, 206, 170), {}),
    "BoneDark": ("Sandstone", (170, 140, 104), {}),
    "Ice": ("Ice", (190, 222, 238), {"Transparency": 0.15}),
    # Metal
    "Brass": ("Metal", (206, 164, 86), {"Reflectance": 0.12}),
    "BrassDark": ("Metal", (138, 102, 52), {"Reflectance": 0.08}),
    "Gold": ("Metal", (240, 190, 78), {"Reflectance": 0.2}),
    "Bronze": ("Metal", (108, 78, 50), {"Reflectance": 0.08}),
    "Verdigris": ("Metal", (92, 142, 126), {}),
    "Copper": ("Metal", (190, 106, 70), {"Reflectance": 0.12}),
    "Iron": ("Metal", (52, 54, 60), {}),
    "Steel": ("Metal", (150, 156, 164), {"Reflectance": 0.12}),
    "PaintWhite": ("SmoothPlastic", (236, 236, 232), {}),
    "PaintRed": ("SmoothPlastic", (158, 38, 34), {"Reflectance": 0.03}),
    "PaintGreen": ("SmoothPlastic", (28, 72, 52), {"Reflectance": 0.05}),
    "PaintBlue": ("SmoothPlastic", (36, 62, 112), {"Reflectance": 0.03}),
    "PaintBlack": ("SmoothPlastic", (26, 26, 30), {"Reflectance": 0.04}),
    "PaintNavy": ("SmoothPlastic", (30, 40, 72), {}),
    "PaintYellow": ("SmoothPlastic", (222, 172, 58), {}),
    "PaintTeal": ("SmoothPlastic", (44, 118, 116), {}),
    "PaintOrange": ("SmoothPlastic", (206, 108, 44), {}),
    "Foil": ("Foil", (222, 176, 84), {"Reflectance": 0.1}),
    # Wood and cloth
    "WoodDark": ("Wood", (74, 46, 30), {}),
    "WoodRed": ("Wood", (112, 58, 36), {}),
    "WoodOak": ("Wood", (164, 118, 74), {}),
    "WoodPale": ("Wood", (206, 170, 120), {}),
    "Planks": ("WoodPlanks", (122, 84, 54), {}),
    "VelvetRed": ("Fabric", (112, 22, 30), {}),
    "VelvetGreen": ("Fabric", (30, 66, 48), {}),
    "VelvetNavy": ("Fabric", (32, 40, 72), {}),
    "Canvas": ("Fabric", (226, 214, 186), {}),
    "ClothRed": ("Fabric", (168, 44, 40), {}),
    "Leather": ("Leather", (96, 62, 40), {}),
    "Skin": ("SmoothPlastic", (206, 160, 124), {}),
    "Black": ("SmoothPlastic", (18, 18, 22), {}),
    "Rope": ("Fabric", (176, 142, 96), {}),
    # Nature
    "Leaf": ("Grass", (64, 112, 58), {}),
    "LeafDark": ("Grass", (38, 78, 48), {}),
    "LeafLight": ("Grass", (112, 150, 72), {}),
    "Blossom": ("LeafyGrass", (240, 188, 200), {}),
    "Bark": ("Wood", (84, 62, 46), {}),
    "Squid": ("SmoothPlastic", (150, 58, 56), {"Reflectance": 0.06}),
    "SquidPale": ("SmoothPlastic", (222, 168, 150), {}),
    "Water": ("Glass", (70, 128, 140), {"Transparency": 0.35, "Reflectance": 0.1}),
    "WaterDeep": ("Glass", (26, 62, 88), {"Transparency": 0.1, "Reflectance": 0.1}),
    "Foam": ("SmoothPlastic", (222, 236, 238), {}),
    "Amethyst": ("Glass", (140, 84, 190), {"Transparency": 0.08, "Reflectance": 0.1}),
    "AmethystPale": ("Glass", (196, 160, 228), {"Transparency": 0.15, "Reflectance": 0.1}),
    "Glass": ("Glass", (206, 224, 228), {"Transparency": 0.72, "Reflectance": 0.06, "CastShadow": False}),
    "GlassSky": ("Glass", (190, 214, 232), {"Transparency": 0.55, "CastShadow": False}),
    "GlassAmber": ("Glass", (236, 176, 92), {"Transparency": 0.35, "CastShadow": False}),
    "GlassBlue": ("Glass", (84, 140, 190), {"Transparency": 0.3, "Reflectance": 0.08}),
    "GlassRed": ("Glass", (190, 60, 60), {"Transparency": 0.25, "Reflectance": 0.08}),
    # Light. Used sparingly: lamp globes, lava, a star
    "Glow": ("Neon", (255, 222, 170), {"CastShadow": False}),
    "GlowSoft": ("SmoothPlastic", (255, 240, 214), {"CastShadow": False}),
    "Lava": ("CrackedLava", (255, 120, 40), {}),
    "LavaGlow": ("Neon", (236, 92, 30), {"CastShadow": False}),
    # Themed by the room they are placed in (Build.luau overrides the colour)
    "Wall": ("SmoothPlastic", (222, 206, 180), {}),
    "Trim": ("Limestone", (232, 222, 204), {}),
    "Accent": ("SmoothPlastic", (40, 56, 92), {}),
    "Ceiling": ("SmoothPlastic", (236, 228, 212), {}),
    "Beam": ("Wood", (74, 46, 30), {}),
}


def paint(objects):
    """Give each object a Blender preview of its Roblox material."""
    import bpy
    for obj in objects:
        name = obj.name.rsplit("__", 1)[1].split(".")[0]
        kind, color, extra = PALETTE[name]
        mat = bpy.data.materials.get(name)
        if not mat:
            mat = bpy.data.materials.new(name)
            mat.use_nodes = True
            bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            linear = [(c / 255) ** 2.2 for c in color]
            bsdf.inputs["Base Color"].default_value = (*linear, 1)
            bsdf.inputs["Metallic"].default_value = 0.85 if kind in ("Metal", "Foil") else 0
            bsdf.inputs["Roughness"].default_value = {"Metal": 0.35, "Foil": 0.3, "Glass": 0.1, "Marble": 0.3}.get(kind, 0.75)
            bsdf.inputs["Alpha"].default_value = 1 - extra.get("Transparency", 0)
            if kind in ("Neon", "CrackedLava"):
                bsdf.inputs["Emission Color"].default_value = (*linear, 1)
                bsdf.inputs["Emission Strength"].default_value = 1.5
        obj.data.materials.clear()
        obj.data.materials.append(mat)


def write_luau(path):
    lines = ["-- Written by blender/grand/materials.py. Edit that file, not this one.", "return {"]
    for name, (kind, (r, g, b), extra) in PALETTE.items():
        props = "".join(f", {k} = {str(v).lower()}" for k, v in extra.items())
        lines.append(f"\t{name} = {{ Material = Enum.Material.{kind}, Color = Color3.fromRGB({r}, {g}, {b}){props} }},")
    path.write_text("\n".join([*lines, "}", ""]))


if __name__ == "__main__":
    write_luau(Path(__file__).parents[2] / "studio" / "museum" / "Palette.luau")
