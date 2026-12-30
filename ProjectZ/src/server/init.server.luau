local Z = game:GetService("ReplicatedStorage"):WaitForChild("Z")
local app = require(script.Router).new(function(u, ...)
	Z.Push:FireClient(u.player, ...)
end)
require(script.Racing).install(app, function(u, ...)
	Z.Frame:FireClient(u.player, ...)
end)
require(script.World).install(app)
require(script.Story).install(app)
function app.arrive(u)
	app.spawn(u)
	u.player:SetAttribute("ZLoaded", true)
end
function app.depart(u)
	if u.spawnConn then
		u.spawnConn:Disconnect()
	end
	app.quit(u, true)
end
Z.Command.OnServerEvent:Connect(app.command)
Z.Input.OnServerEvent:Connect(app.input)
game:GetService("RunService").Heartbeat:Connect(app.advance)
require(script.Sessions).run(app)
