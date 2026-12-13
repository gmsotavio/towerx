-- Towerx LÖVE configuration
function love.conf(t)
	t.identity = "towerx"
	t.version = "11.4"
	t.console = false

	t.window.title = "Towerx"
	t.window.icon = "images/icon.png"
	t.window.width = 1000
	t.window.height = 780
	t.window.resizable = false

	t.modules.joystick = false
	t.modules.physics = false
	t.modules.video = false
	t.modules.touch = false

	-- --list and --help only print to the terminal: no window needed
	for _, a in ipairs(arg or {}) do
		if a == "--list" or a == "-l" or a == "--help" or a == "-h" then
			t.window = false
			t.modules.audio = false
			t.modules.sound = false
		end
	end
end
