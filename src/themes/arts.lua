-- ARTS-era console (1970s-1990s): computer data blocks on a monochrome
-- green phosphor scope with a rotating sweep and a stroke font.
return {
	name = "arts",
	background = { 0, 0, 0 },
	fg = { 0.40, 1.00, 0.45 },   -- the phosphor: everything is drawn in it
	font = "vector",
	sweep = { period = 2.5, decay = 5.0, glow = 0.05 },
}
