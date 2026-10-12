-- Builds the whole map into Workspace.Map from code (the place file holds no map), plus the lighting.
-- Studio preview without Play: require a Clone() of this folder's MapBuilder and call Build().
local Lighting = game:GetService("Lighting")

local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Tower = require(script.Parent.Tower)
local Lobby = require(script.Parent.Lobby)
local Sections = require(script.Parent.Sections)
local SkyRoom = require(script.Parent.SkyRoom)
local LavaRun = require(script.Parent.LavaRun)

local C = MapConfig.Colors

local MapBuilder = {}

local function lavaSea(root: Instance)
	Make.part({
		Name = "LavaSea",
		Size = Vector3.new(2048, 4, 2048),
		CFrame = CFrame.new(0, MapConfig.LAVA_Y - 2, 0),
		Parent = root,
		Color = C.Lava,
		Material = Enum.Material.Neon,
		Studs = false,
		CanCollide = false, -- you sink in; Server/Progress sends you back before you hit bottom
		Tags = { "Lava" },
	})
	-- a see-through cracked crust on top gives the glow a lava texture
	Make.part({
		Name = "LavaCrust",
		Size = Vector3.new(2048, 0.2, 2048),
		CFrame = CFrame.new(0, MapConfig.LAVA_Y + 0.05, 0),
		Parent = root,
		Color = C.LavaCrust,
		Material = Enum.Material.CrackedLava,
		Transparency = 0.4, -- glow with a visible cracked texture, like the reference (0.1 = dark rock, 0.55 = flat)
		Studs = false,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
end

-- runtime-settable lighting (Lighting.Technology is set in the place: docs/STUDIO_TESTING.md)
function MapBuilder.lighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.ExposureCompensation = 0.1
	-- high ambient: the inside of the shaft is mostly in shadow and should still read as clean pastel
	Lighting.Ambient = Color3.fromRGB(170, 168, 180)
	Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 185)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GlobalShadows = true
	local function ensure(className: string, name: string)
		local existing = Lighting:FindFirstChild(name)
		if existing then
			return existing
		end
		local inst = Instance.new(className)
		inst.Name = name
		inst.Parent = Lighting
		return inst
	end
	local cc = ensure("ColorCorrectionEffect", "MapColor")
	cc.Saturation = 0.15
	cc.Contrast = 0.04
	cc.Brightness = 0
	local bloom = ensure("BloomEffect", "MapBloom") -- low: the lava sea is neon and fills the screen
	bloom.Intensity = 0.12
	bloom.Size = 18
	bloom.Threshold = 3
	local air = ensure("Atmosphere", "MapAtmosphere")
	air.Density = 0.07 -- more haze (or a bluer one) turns the orange lava pink from a distance
	air.Offset = 0.1
	air.Color = Color3.fromRGB(235, 238, 250)
	air.Decay = Color3.fromRGB(170, 180, 215)
	air.Glare = 0.25
	air.Haze = 0.25
	-- big white clouds in a bright sky, like the reference
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.6
	clouds.Density = 0.75
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
end

function MapBuilder.Build(opts: { Lighting: boolean? }?): Folder
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "Map"
	-- what the client needs (StarterPlayerScripts/MapClient)
	root:SetAttribute("Floors", MapConfig.FLOORS)
	root:SetAttribute("PaintCycle", C.CycleSeconds)
	root:SetAttribute("PaintRate", C.UpdateSeconds)
	lavaSea(root)
	Tower.build(root)
	Lobby.build(root)
	Sections.build(root) -- after Lobby: the warm-up stairs go in the lobby
	SkyRoom.build(root.Top)
	LavaRun.build(root)
	root.Parent = workspace
	if opts and opts.Lighting then
		MapBuilder.lighting()
	end
	return root
end

return MapBuilder
