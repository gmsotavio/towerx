-- PPI (plan position indicator) of the 1950s-1970s: a round tube with
-- long persistence amber phosphor, raw returns painted by a slow sweep
-- and no computer data at all. Controllers kept track of the planes with
-- plaques ("shrimp boats") on the glass, moved by hand to the last return.
return {
	name = "ppi",
	background = { 0, 0, 0 },
	screen = { 0.035, 0.025, 0.012 },  -- the unlit phosphor of the tube
	fg = { 1.00, 0.62, 0.18 },
	plaque = { 0.95, 0.93, 0.85 },     -- the plastic markers, not phosphor
	font = "vector",
	round = true,
	labels = "plaque",
	sweep = { period = 4.0, decay = 9.0, glow = 0.06, blip = { width = 5, length = 6 } },
}
