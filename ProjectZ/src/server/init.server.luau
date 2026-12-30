local Z = game:GetService("ReplicatedStorage"):WaitForChild("Z")
local app = require(script.Router).new(function(u, ...)
	Z.Push:FireClient(u.player, ...)
end)
function app.arrive(_) end
function app.depart(_) end
Z.Command.OnServerEvent:Connect(app.command)
Z.Input.OnServerEvent:Connect(app.input)
require(script.Sessions).run(app)
