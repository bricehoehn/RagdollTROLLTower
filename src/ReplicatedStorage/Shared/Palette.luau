-- The map's pastel palette (sampled from Brice's reference screenshots, 2026-10-12), shared by the server's map
-- builder and the client's color cycling (StarterPlayerScripts/MapClient). A painted part stores a palette index and
-- a tone: tone > 0 mixes toward white (landings), tone < 0 toward black (walls). Every STEP_SECONDS the whole map
-- moves one color along the palette, blending over BLEND_SECONDS, so a section is always a palette color.
local Palette = {}

Palette.COLORS = {
	Color3.fromRGB(125, 205, 236), -- baby blue (the lobby)
	Color3.fromRGB(110, 220, 195), -- mint
	Color3.fromRGB(240, 140, 135), -- coral
	Color3.fromRGB(172, 160, 240), -- lavender
	Color3.fromRGB(242, 214, 112), -- butter yellow
	Color3.fromRGB(100, 222, 235), -- aqua
	Color3.fromRGB(240, 145, 212), -- pink
	Color3.fromRGB(160, 218, 105), -- lime
	Color3.fromRGB(246, 170, 95), -- peach
	Color3.fromRGB(118, 150, 236), -- periwinkle
	Color3.fromRGB(200, 140, 228), -- lilac
}

Palette.LOBBY = 1
Palette.STEP_SECONDS = 90
Palette.BLEND_SECONDS = 4

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- section n's palette index: every section a different color, the lobby's blue never repeats right above it
function Palette.section(n: number): number
	return (n - 1) % (#Palette.COLORS - 1) + 2
end

-- the color of palette entry `index` shifted `step` places along the palette, with a tone
function Palette.color(index: number, tone: number?, step: number?): Color3
	local count = #Palette.COLORS
	local c = Palette.COLORS[(index - 1 + (step or 0)) % count + 1]
	local t = tone or 0
	if t > 0 then
		return c:Lerp(WHITE, t)
	elseif t < 0 then
		return c:Lerp(BLACK, -t)
	end
	return c
end

return Palette
