"""Write the Studio set-up script for freshly imported Blender models (run after export.py).

Run:  python tools/blender/studio_setup.py [<model> ...]      (default: every model with a manifest)
Writes tools/blender/export/studio_setup.luau (git-ignored). Brice imports each <model>.fbx with Studio's 3D Importer
(File > Import 3D, units Studs, Merge Meshes off, Anchored on) into Workspace; then run the script with execute_luau
(Edit). For each model it: finds the import in Workspace (name = file name), works out how the importer placed and
turned it (tries the four quarter turns about Y: the importer sometimes turns imports 180), moves the whole model
rigidly so every piece sits on its manifest centre with the model's origin at (0, 0, 0) (= the Blender origin,
Blender Z = Roblox Y, Blender -Y = Roblox Z), sets colour / material from the manifest (+ STYLE / LIGHTS below),
Anchored, and parks it as
ServerStorage.Art.<Name> (publish-safe; an older one is kept as <Name>_old). Collisions: off for item art (the game
code decides), on for ground props listed in SOLID. It reports the fit error and the turn found (expect ~0.000).
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
EXPORT = os.path.join(ROOT, "export")
NAMES = {"nuke": "Nuke", "carpet": "MagicCarpet", "balloons": "Balloons", "pedestal": "Pedestal",
         "flyswatter": "FlySwatter", "grapplehook": "GrappleHook", "fryingpan": "FryingPan"}
SOLID = {"Pedestal_Base"}  # pieces players stand on / bump into
# looks beyond the manifest's colour + SmoothPlastic / Neon: piece -> (Material, Reflectance)
STYLE = {"Carpet_Body": ("Fabric", 0), "Carpet_Swirls": ("Fabric", 0), "Carpet_Trim": ("SmoothPlastic", 0.12),
         "Carpet_Gems": ("SmoothPlastic", 0.3), "Nuke_Metal": ("SmoothPlastic", 0.25), "Nuke_Body": ("SmoothPlastic", 0.04),
         "Balloons_Blue": ("SmoothPlastic", 0.12), "Balloons_Red": ("SmoothPlastic", 0.12),
         "Balloons_Yellow": ("SmoothPlastic", 0.12), "Balloons_Green": ("SmoothPlastic", 0.12),
         "Swatter_Body": ("SmoothPlastic", 0.06), "Grapple_Body": ("SmoothPlastic", 0.06),
         "Grapple_Hook": ("SmoothPlastic", 0.08), "FryingPan_Body": ("SmoothPlastic", 0.08),
         "FryingPan_Metal": ("SmoothPlastic", 0.3)}
LIGHTS = {"Pedestal_Glow": "Brightness = 1.2, Range = 10, Color = Color3.fromRGB(255, 250, 240)"}  # PointLight

LUAU = r'''
local ServerStorage = game:GetService("ServerStorage")
local art = ServerStorage:FindFirstChild("Art") or Instance.new("Folder")
art.Name = "Art"
art.Parent = ServerStorage
local out = {}
for name, spec in M do
	local model
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m.Name:lower() == spec.file then model = m break end
	end
	if not model then table.insert(out, name .. ": not in Workspace") continue end
	local missing, extra, parts = {}, {}, {}
	for piece in spec.pieces do
		local p = model:FindFirstChild(piece, true)
		if p and p:IsA("BasePart") then parts[piece] = p else table.insert(missing, piece) end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not spec.pieces[p.Name] then table.insert(extra, p:GetFullName()) end
	end
	if not next(parts) then table.insert(out, name .. ": no pieces found") continue end
	-- how the importer placed it: imported = T * manifest, T = translate(t) * turn about Y; pick the best turn
	local best
	for q = 0, 3 do
		local R = CFrame.Angles(0, q * math.pi / 2, 0)
		local t, n = Vector3.zero, 0
		for piece, p in parts do t += p.Position - R * spec.pieces[piece].c; n += 1 end
		t /= n
		local err = 0
		for piece, p in parts do err = math.max(err, (p.Position - (t + R * spec.pieces[piece].c)).Magnitude) end
		if not best or err < best.err then best = { err = err, T = CFrame.new(t) * R, q = q } end
	end
	local inv = best.T:Inverse()
	local worst, worstSize, worstAngle, count = 0, 0, 0, 0
	for piece, p in parts do
		local v = spec.pieces[piece]
		count += 1
		p.CFrame = inv * p.CFrame
		worst = math.max(worst, (p.Position - v.c).Magnitude)
		local ds = p.Size - v.s
		worstSize = math.max(worstSize, math.abs(ds.X), math.abs(ds.Y), math.abs(ds.Z))
		local _, ang = p.CFrame:ToAxisAngle()
		worstAngle = math.max(worstAngle, math.deg(math.abs(ang)))
		p.Color, p.Material, p.Reflectance = v.col, v.mat, v.refl
		p.Anchored, p.CastShadow = true, true
		local oldLight = p:FindFirstChild("ArtLight")
		if oldLight then oldLight:Destroy() end
		if v.light then
			local l = Instance.new("PointLight")
			l.Name = "ArtLight"
			for k, val in v.light do (l :: any)[k] = val end
			l.Parent = p
		end
		p.CanCollide, p.CanTouch, p.CanQuery = v.solid, v.solid, v.solid
		if not v.solid then pcall(function() (p :: any).CollisionFidelity = Enum.CollisionFidelity.Box end) end
	end
	model.WorldPivot = CFrame.new()
	local old = art:FindFirstChild(name)
	if old then
		local prev = art:FindFirstChild(name .. "_old")
		if prev then prev:Destroy() end
		old.Name = name .. "_old"
	end
	model.Name = name
	model.Parent = art
	table.insert(out, string.format("%s: %d pieces, import turn %d deg, fit error %.4f, worst position error %.4f, worst size error %.4f, worst piece turn %.2f deg, missing [%s], extra [%s]",
		name, count, best.q * 90, best.err,
		worst, worstSize, worstAngle, table.concat(missing, ","), table.concat(extra, ",")))
end
return table.concat(out, "\n")
'''


def main(models):
    lines = ["-- Generated by tools/blender/studio_setup.py from tools/blender/export/*_manifest.json", "local M = {"]
    for f in models:
        with open(os.path.join(EXPORT, f"{f}_manifest.json"), encoding="utf-8") as fh:
            d = json.load(fh)
        lines.append(f"\t{NAMES.get(f, f.title())} = {{ file = '{f}', pieces = {{")
        for p, v in d.items():
            c, s, col = v["centre"], v["size"], v["color"] or [163, 162, 165]
            mat, refl = STYLE.get(p, (v["material"], 0))
            light = f"{{ {LIGHTS[p]} }}" if p in LIGHTS else "nil"
            lines.append(f"\t\t{p} = {{ c = Vector3.new({c[0]}, {c[1]}, {c[2]}), s = Vector3.new({s[0]}, {s[1]}, {s[2]}), "
                         f"col = Color3.fromRGB({col[0]}, {col[1]}, {col[2]}), mat = Enum.Material.{mat}, refl = {refl}, "
                         f"solid = {'true' if p in SOLID else 'false'}, light = {light} }},")
        lines.append("\t} },")
    lines.append("}")
    path = os.path.join(EXPORT, "studio_setup.luau")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + LUAU)
    print(path)


main(sys.argv[1:] or sorted(f[:-14] for f in os.listdir(EXPORT) if f.endswith("_manifest.json")))
