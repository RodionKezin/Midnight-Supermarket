-- Restore selection across server-driven redraws without stealing focus from avatar controls.
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local Navigation = {}
local function buttons(root)
	local result = {}
	local function visit(node)
		for _, child in node:GetChildren() do
			if child:IsA("GuiObject") and child.Visible then
				if child:IsA("GuiButton") and child.Selectable and child.Active then
					table.insert(result, child)
				end
				visit(child)
			end
		end
	end
	visit(root)
	return result
end
function Navigation.install(app)
	local prior, index, browsing
	local function key()
		if app.invite then
			return "Invitation"
		end
		if app.confirmLeave then
			return "Confirm"
		end
		if app.intro then
			return "Intro"
		end
		return app.page or app.state
	end
	function app.beforeDraw()
		local selected = Gui.SelectedObject
		if selected and app.content and selected:IsDescendantOf(app.content) then
			index = table.find(buttons(app.content), selected)
			Gui.SelectedObject = nil
		end
	end
	function app.focus(force)
		local page = key()
		if page ~= prior then
			prior, index, browsing = page, nil, false
		end
		if force ~= nil then
			browsing = force
		end
		if not app.content or not app.padActive or Gui.MenuIsOpen then
			return
		end
		local walking = page == "Story" or page == "Online" or page == "GarageWalk"
		if page == "Race" or page == "Watch" or (walking and not browsing) then
			Gui.SelectedObject = nil
			return
		end
		local available = buttons(app.invite or (app.confirmLeave and app.exitPanel) or app.content)
		Gui.SelectedObject = available[index] or available[1]
	end
	local function update()
		local pad = UIS.PreferredInput == Enum.PreferredInput.Gamepad
		local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
		if pad == app.padActive and touch == app.touchScreen then
			return
		end
		app.padActive, app.touchScreen = pad, touch
		if not pad then
			Gui.SelectedObject = nil
			browsing = false
		end
		if app.draw then
			app.draw()
		end
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
	function app.quitMenu(open)
		if not app.race or app.race.play then
			return
		end
		app.modal, app.confirmLeave = open, open
		app.clearInput()
		app.draw()
	end
	function app.navigate(keyName)
		if app.invite then
			if keyName == "ButtonB" or keyName == "Backspace" then
				app.answerInvitation(false)
			end
			return true
		end
		if app.race and not app.race.play then
			if keyName == "ButtonB" or keyName == "Backspace" then
				app.quitMenu(not app.confirmLeave)
			elseif app.confirmLeave then
				return true
			elseif keyName == "DPadLeft" then
				app.nextCamera(-1)
			elseif keyName == "DPadRight" then
				app.nextCamera(1)
			else
				return false
			end
			return true
		elseif app.page then
			if keyName == "ButtonB" then
				app.back()
				return true
			end
		elseif app.state == "Story" or app.state == "Online" or app.state == "GarageWalk" then
			if keyName == "ButtonY" then
				if app.state == "GarageWalk" then
					if app.enterBay and app.workshop then
						app.enterBay()
					end
				else
					app.open("HubMenu")
				end
			elseif keyName == "DPadDown" and not browsing then
				app.focus(true)
			elseif keyName == "ButtonB" and browsing then
				app.focus(false)
			else
				return false
			end
			return true
		end
		return false
	end
end
return Navigation
