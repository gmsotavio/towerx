-- Towerx LÖVE configuration
function love.conf(t)
	t.identity = "towerx"
	t.version = "11.4"
	t.console = false

	t.window.title = "Towerx"
	t.window.icon = "images/icon.png"
	t.window.width = 1280
	t.window.height = 720
	t.window.resizable = true
	t.window.highdpi = true
	t.window.minwidth = 640
	t.window.minheight = 500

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
