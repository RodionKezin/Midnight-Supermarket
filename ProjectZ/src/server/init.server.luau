local Z = game:GetService("ReplicatedStorage"):WaitForChild("Z")
local app = require(script.Router).new(function(u, ...)
	Z.Push:FireClient(u.player, ...)
end)
app.nonce = game:GetService("HttpService"):GenerateGUID(false)
local rules = require(Z.Config.Rules)
local memory = game:GetService("RunService"):IsStudio() and rules.StudioMemory
local board = if memory
	then nil
	else game:GetService("DataStoreService"):GetOrderedDataStore("ZPeaks_" .. rules.Season)
require(script.Rating).install(app, board)
require(script.Match).install(app)
require(script.Racing).install(app, function(u, ...)
	Z.Frame:FireClient(u.player, ...)
end)
require(script.World).install(app)
require(script.Story).install(app)
require(script.Inventory).install(app)
require(script.Progression).install(app)
require(script.Garages).install(app, workspace, function(player, id)
	return player:IsFriendsWithAsync(id)
end)
local budget, survey = 0, 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	budget += dt
	survey += dt
	if survey >= 0.115 then
		survey = 0
		app.discover(os.clock())
	end
	if budget > 0.7 then
		budget = 0
		app.checkBounds()
	end
end)
local slot = 0
function app.arrive(u)
	slot += 1
	u.slotId = slot
	app.spawn(u)
	u.player:SetAttribute("ZLoaded", true)
end
function app.depart(u)
	if u.partsConn then
		u.partsConn:Disconnect()
	end
	if u.spawnConn then
		u.spawnConn:Disconnect()
	end
	app.leaveGarage(u, true)
	app.dequeue(u, true)
	app.quit(u, true)
end
Z.Command.OnServerEvent:Connect(app.command)
Z.Input.OnServerEvent:Connect(app.input)
game:GetService("RunService").Heartbeat:Connect(app.advance)
require(script.Sessions).run(app)
