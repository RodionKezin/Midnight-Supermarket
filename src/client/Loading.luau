-- Register once before yielding. A late descendant or an attribute arriving
-- after the model must not strand the client on an empty screen.
local Loading = {}
function Loading.child(parent, name, boot)
	local item = parent:WaitForChild(name, 12)
	if item then
		return item
	end
	boot.Text = "Ожидание модуля «" .. name .. "». В Studio проверьте Output."
	return parent:WaitForChild(name)
end
function Loading.map(map, boot)
	local count = #map:GetDescendants()
	local target = map:GetAttribute("Stations")
	if target and count >= target then
		return true
	end
	local pending = true
	local link = map.DescendantAdded:Connect(function()
		pending = true
	end)
	local elapsed = 0
	while map.Parent do
		target = target or map:GetAttribute("Stations")
		if pending then
			count = #map:GetDescendants()
			pending = false
		end
		if target and count >= target then
			break
		end
		local message = if target
			then ("Открываем магазин…   %d%%"):format(
				math.min(99, math.floor(100 * count / target))
			)
			else "Ожидание помещения…"
		if elapsed >= 15 then
			message = message
				.. "\nСоединение медленное. Загрузка продолжается."
		end
		boot.Text = message
		elapsed += task.wait(if elapsed > 15 then 0.75 else 0.25)
	end
	link:Disconnect()
	return map.Parent ~= nil
end
return Loading
