local Z = game:GetService("ReplicatedStorage"):WaitForChild("Z")
local Rules = require(Z:WaitForChild("Config"):WaitForChild("Rules"))
local cmd, push = Z:WaitForChild("Command"), Z:WaitForChild("Push")
local app = { events = {}, player = game:GetService("Players").LocalPlayer }
local seq = 0
function app.send(name, ...)
	seq += 1
	cmd:FireServer(seq, name, ...)
end
function app.events.Sync(p, state, mock)
	app.p, app.state, app.mock = p, state, mock
end
push.OnClientEvent:Connect(function(name, ...)
	local handler = app.events[name]
	if handler then
		handler(...)
	end
end)
while not app.p do
	app.send("Hello", Rules.Protocol)
	task.wait(1.5)
end
