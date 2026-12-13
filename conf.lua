-- Towerx LÖVE configuration
function love.conf(t)
	t.identity = "towerx"
	t.version = "11.4"
	t.console = false

	t.window.title = "Towerx"
	t.window.icon = "images/icon.png"
	t.window.width = 430
	t.window.height = 430
	t.window.resizable = false

	t.modules.joystick = false
	t.modules.physics = false
	t.modules.video = false
	t.modules.touch = false
end
