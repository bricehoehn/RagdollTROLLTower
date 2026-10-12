-- Builds the Tool for each item (Shared/Items) out of the same part models the lobby displays use (Map/ItemModels),
-- shrunk to hand size. Each tool remembers where its handle sits on the right hand ("HandFrame" attribute, in the
-- hand's space); Items sets tool.Grip from it per character. Carpets have no handle: Items puts the carpet under you.
local Make = require(script.Parent.Map.Make)
local ItemModels = require(script.Parent.Map.ItemModels)
local Prizes = require(script.Parent.Map.Prizes)

local ItemTools = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local DOWN = CFrame.Angles(math.pi, 0, 0) -- model "up" along the fingers
local GLOVE = CFrame.new(0, -0.25, 0) * DOWN * CFrame.Angles(0, math.rad(90), 0) -- palm sideways, ready to slap

-- turn a display Model (PrimaryPart = invisible Core) into a Tool whose Handle is that Core
local function toTool(name: string, model: Model, scale: number, handFrame: CFrame): Tool
	model:ScaleTo(scale)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	local handle = model.PrimaryPart :: BasePart
	handle.Name = "Handle"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = false
			if d ~= handle then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	for _, child in model:GetChildren() do
		child.Parent = tool
	end
	model:Destroy()
	tool:SetAttribute("HandFrame", handFrame)
	return tool
end

local function hammer(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Hammer"
	local core = Make.part({
		Name = "Core",
		Size = Vector3.new(0.6, 0.6, 0.6),
		CFrame = CFrame.identity,
		Transparency = 1,
		Studs = false,
		CanCollide = false,
		Parent = model,
	})
	model.PrimaryPart = core
	local function bit(size: Vector3, cf: CFrame, c: Color3, props)
		props = props or {}
		props.Name, props.Size, props.CFrame, props.Color = "Part", size, cf, c
		props.Material = props.Material or Enum.Material.SmoothPlastic
		props.Studs, props.CanCollide, props.Parent = false, false, model
		return Make.part(props)
	end
	bit(Vector3.new(4.4, 0.45, 0.45), CFrame.new(0, 1.4, 0) * UPRIGHT, Color3.fromRGB(120, 85, 55), { Shape = Enum.PartType.Cylinder })
	bit(Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, -0.8, 0), Color3.fromRGB(90, 60, 40), { Shape = Enum.PartType.Ball })
	bit(Vector3.new(3.2, 1.9, 1.9), CFrame.new(0, 3.7, 0), color)
	bit(Vector3.new(0.35, 2.05, 2.05), CFrame.new(-1.1, 3.7, 0), Color3.fromRGB(235, 235, 245))
	bit(Vector3.new(0.35, 2.05, 2.05), CFrame.new(1.1, 3.7, 0), Color3.fromRGB(235, 235, 245))
	local glow = bit(Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 3.7, 0), color, { Transparency = 1 })
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(160, 190, 255)
	sparkles.Parent = glow
	return model
end

-- name -> Tool (nil for an unknown item)
function ItemTools.make(name: string): Tool?
	if name == "Slap" then
		return toTool(name, ItemModels.glove(CFrame.identity, Color3.fromRGB(250, 250, 255), false), 0.62, GLOVE)
	elseif name == "Fire Slap" then
		return toTool(name, ItemModels.glove(CFrame.identity, Color3.fromRGB(255, 120, 40), true), 0.62, GLOVE)
	elseif name == "Ban Hammer" then
		-- held near the end of the handle, head up
		return toTool(name, hammer(Color3.fromRGB(60, 90, 210)), 0.8, CFrame.new(0, 0, -0.1) * CFrame.Angles(math.rad(-90), 0, 0))
	elseif name == "Speed Coil" then
		return toTool(name, ItemModels.coil(CFrame.identity, { Color3.fromRGB(235, 50, 60) }), 0.45, CFrame.new(0, -0.9, 0))
	elseif name == "Jump Coil" then
		return toTool(name, ItemModels.coil(CFrame.identity, { Color3.fromRGB(60, 140, 255) }), 0.45, CFrame.new(0, -0.9, 0))
	elseif name == "Rainbow Coil" then
		return toTool(name, ItemModels.coil(CFrame.identity, Prizes.RAINBOW), 0.45, CFrame.new(0, -0.9, 0))
	elseif name == "Grapple Hook" then
		return toTool(name, ItemModels.hook(CFrame.identity), 0.55, CFrame.new(0, -0.6, -0.3) * CFrame.Angles(math.rad(-90), 0, 0))
	elseif name == "Balloons" then
		return toTool(name, ItemModels.balloons(CFrame.identity), 0.8, CFrame.new(0, 2.4, 0))
	elseif name == "Rainbow Carpet" or name == "Golden Carpet" then
		local tool = Instance.new("Tool")
		tool.Name = name
		tool.CanBeDropped = false
		tool.RequiresHandle = false
		return tool
	end
	return nil
end

-- the carpet you stand on while flying: a Model under the HumanoidRootPart (Items welds it)
function ItemTools.carpet(name: string): Model
	local colors = if name == "Golden Carpet" then Prizes.GOLD else Prizes.RAINBOW
	local model = Prizes.carpet(nil :: any, CFrame.identity, colors, "")
	model:RemoveTag("Spin")
	model.Name = "FlyingCarpet"
	local label = model.PrimaryPart:FindFirstChildOfClass("BillboardGui")
	if label then
		label:Destroy()
	end
	model:ScaleTo(0.8)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if d ~= model.PrimaryPart then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = model.PrimaryPart
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	if name == "Golden Carpet" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 220, 90)
		sparkles.Parent = model.PrimaryPart
	end
	return model
end

return ItemTools
