local Z = game:GetService("ReplicatedStorage"):WaitForChild("Z")
local Rules = require(Z:WaitForChild("Config"):WaitForChild("Rules"))
local cmd, push = Z:WaitForChild("Command"), Z:WaitForChild("Push")
local app = { events = {}, player = game:GetService("Players").LocalPlayer }
local seq = 0
function app.send(name, ...)
	seq += 1
	cmd:FireServer(seq, name, ...)
end
require(script:WaitForChild("Input")).install(app)
require(script:WaitForChild("RaceView")).install(app)
require(script:WaitForChild("Feedback")).install(app)
require(script:WaitForChild("Audio")).install(app)
require(script:WaitForChild("Effects")).install(app)
require(script:WaitForChild("Stage")).install(app)
require(script:WaitForChild("Companions")).install(app)
require(script:WaitForChild("Pages")).install(app)
push.OnClientEvent:Connect(function(name, ...)
	local handler = app.events[name]
	if handler then
		handler(...)
	end
end)
game:GetService("RunService"):BindToRenderStep("Legends", Enum.RenderPriority.Camera.Value + 1, function(dt)
	app.turnModel(dt)
	if app.race then
		app.raceStep(dt)
	elseif app.stage3 then
		app.stageStep(dt)
	end
	app.bayStep(dt)
	app.footStep(dt)
	app.companions(dt)
	app.effects(dt)
	app.feedback()
end)
while not app.p do
	app.send("Hello", Rules.Protocol)
	task.wait(1.5)
end
