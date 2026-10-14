--!strict
-- Original four UI feedback sounds. IDs remain replaceable for each destination experience.
-- Configure using UiFx.configureAudio({ hover = { id = ..., volume = ..., speed = ... } }).
return {
	Ui = {
		-- (25% quieter: Brice, 2026-10-14; were 0.12 / 0.3 / 0.22 / 0.18)
		hover = { id = 15675032796, volume = 0.09, speed = 1.25 },
		click = { id = 15675059323, volume = 0.225, speed = 1.0 },
		open = { id = 15675055424, volume = 0.165, speed = 1.08 },
		close = { id = 15675037413, volume = 0.135, speed = 1.2 },
	},
}
