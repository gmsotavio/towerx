-- Modern console (2000s on): a raster display with a dark blue-grey
-- background, a subdued video map, colours that carry meaning (alerts in
-- red, short term conflict alerts in yellow, radio failure flagged RCF),
-- tracks updated without a sweep and followed by history dots, and the
-- text areas in titled windows.
return {
	name = "modern",
	background = { 0.12, 0.14, 0.17 },
	fg = { 0.86, 0.89, 0.93 },
	track = { 0.96, 0.97, 1.00 },
	alert = { 1.00, 0.30, 0.25 },
	warn = { 1.00, 0.85, 0.25 },
	nordo = { 1.00, 0.55, 0.20 },
	map = { 0.45, 0.58, 0.72 },
	mapLevel = 0.75,
	ring = { 0.60, 0.65, 0.72 },
	ringLevel = 0.10,
	boundary = { 0.55, 0.60, 0.68 },
	solidBoundary = true,
	panel = { 0.16, 0.18, 0.22, 0.94 },
	panelBar = { 0.23, 0.26, 0.31, 1 },
	font = "raster",
	history = true,
	panels = true,
}
