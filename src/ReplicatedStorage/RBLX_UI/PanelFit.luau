--!strict
-- Pure placement math. All dimensions are screen pixels; output scale is relative to guiScale.
local PanelFit = {}

export type Input = {
	screenW: number, screenH: number, designW: number, designH: number,
	guiScale: number, want: number,
	right: number?, top: number?, sideRight: number?,
}

local function positive(value: number, fallback: number): number
	return if value == value and value > 0 and value < math.huge then value else fallback
end

function PanelFit.place(o: Input): (number, number, number)
	local W, H = positive(o.screenW, 1), positive(o.screenH, 1)
	local designW, designH = positive(o.designW, 1), positive(o.designH, 1)
	local guiScale, want = positive(o.guiScale, 1), positive(o.want, 1)
	local right = math.clamp(o.right or 0, 0, W * 0.6)
	local top = math.clamp(o.top or 0, 0, H * 0.6)
	local left = 0
	if right > 0 and (o.sideRight or 0) > 0 then
		left = (o.sideRight or 0) + 8
		if W - right - left < W * 0.4 then left = 0 end
	end
	local availW, availH = W - right - left, H - top
	local fillW = if right > 0 then 0.96 else 0.94
	local scale = math.min(want, availW * fillW / (designW * guiScale), availH * 0.94 / (designH * guiScale))
	local w, h = designW * guiScale * scale, designH * guiScale * scale
	local cx, cy = W / 2, H / 2
	if cx + w / 2 > W - right - 8 or cx - w / 2 < left then cx = left + availW / 2 end
	if cy - h / 2 < top + 8 then cy = top + availH / 2 end
	return scale, cx, cy
end

return PanelFit
