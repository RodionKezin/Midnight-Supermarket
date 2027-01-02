local Z = game:GetService("ReplicatedStorage").Z
local Atlas = require(Z.Config.Atlas)
local Transit = require(script.Parent.Transit)
local Adventure = require(script.Parent.Adventure)
local G = require(Z.Shared.Geometry)
local Foot = {}
local C, V, A = CFrame.new, Vector3.new, CFrame.Angles
local function rootOf(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function follow(app, cam, hrp)
	if cam.CameraType ~= Enum.CameraType.Custom or app.pivot then
		cam.CameraSubject = hrp.Parent:FindFirstChildOfClass("Humanoid")
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		cam.CFrame = hrp.CFrame * C(0, 5.1, 12) * A(-0.3, 0, 0)
		app.pivot = nil
	end
end
function Foot.bearing(camera, offset)
	local right = camera.RightVector
	local side = right.X * offset.X + right.Z * offset.Z
	local ahead = right.Z * offset.X - right.X * offset.Z
	return math.deg(math.atan2(side, ahead))
end
function Foot.install(app)
	local mark = G.rig(nil, "Objective", C())
	for _, s in { -1, 1 } do
		G.box(mark, C(s * 0.75, 0.61, 0) * A(0, 0, s * 0.87), V(0.57, 2.25, 0.47), "FFC446", Enum.Material.Neon)
	end
	G.box(mark, C(0, 2.71, 0) * A(0, 0, 0.78), V(1.2, 1.2, 0.55), "FFF9C0", Enum.Material.Neon)
	local timer = 0
	local line
	function app.hubScene(enabled)
		app.hubActive = enabled
		if line and (not enabled or line.region ~= app.region or line.quality ~= app.p.settings.quality) then
			line.model:Destroy()
			line = nil
		end
		if enabled and not line then
			line = Transit.build(workspace, app.region, app.p.settings.quality)
		end
		app.walk(enabled and not app.page)
		mark.Parent = if enabled and not app.page then workspace else nil
		if not enabled then
			app.nearby = nil
		end
	end
	function app.footStep(dt)
		if not app.hubActive then
			return
		end
		Transit.step(line, dt)
		local cam = workspace.CurrentCamera
		local hrp = rootOf(app.player)
		if not hrp then
			return
		end
		timer += dt
		local target = Adventure.goal(app)
		local pos = hrp.Position
		local near, dist = Atlas.closest(pos, app.region)
		app.nearby = if dist < 15.5 then near else nil
		if app.page == "Photo" then
			local center = hrp.CFrame * C(1.55, -0.31, -0.4)
			local eye = center * A(0, app.photoyaw or 0, 0) * C(0, 2.45, -(if app.vertical then 19 else 11))
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 43
			cam.CFrame = CFrame.lookAt(eye.Position, center.Position)
			cam.Focus = center
		elseif app.page == "Dialogue" and app.sceneSite and app.p.settings.cuts then
			local f = app.sceneSite.cf
			local pivot = f * C(0, 3.7, 0)
			local eye = f * C(3.8 + math.sin(timer * 0.74) * 0.67, 4.8, -9)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 48
			cam.CFrame = CFrame.lookAt(eye.Position, pivot.Position - V(0, 1.04, 0))
			cam.Focus = pivot
		elseif app.page == "After" and app.p.settings.cuts then
			local loc = (app.sceneSite or target).cf
			local eye = loc * C(23 + math.sin(timer * 0.53) * 13, 19, -29)
			local aim = loc * C(0, 5, 7)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(eye.Position, aim.Position)
			cam.Focus = aim
		else
			follow(app, cam, hrp)
		end
		if app.page then
			return
		end
		local distance = (target.at - pos).Magnitude
		local at = target.at + V(0, 9.3 + math.sin(timer * 3) * 0.54, 0)
		local view = cam.CFrame.Position
		if (at - view).Magnitude > 0.1 then
			mark:PivotTo(CFrame.lookAt(at, view))
		end
		if app.hubUpdate then
			app.hubUpdate(app.nearby, distance, Foot.bearing(cam.CFrame, target.at - pos))
		end
	end
end
return Foot
