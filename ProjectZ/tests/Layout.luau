-- Inspect only visible button hit regions in virtual UI units. A device still needs a Studio check.
return function(app)
	local boxes = {}
	local function visit(parent, px, py, w, h, scale)
		for _, node in parent:GetChildren() do
			if not node:IsA("GuiObject") or not node.Visible then
				continue
			end
			local p, s, a = node.Position, node.Size, node.AnchorPoint
			local zoom = node:FindFirstChildOfClass("UIScale")
			local childScale = scale * (if zoom then zoom.Scale else 1)
			local width = (s.X.Scale * w / scale + s.X.Offset) * childScale
			local height = (s.Y.Scale * h / scale + s.Y.Offset) * childScale
			local x = px + p.X.Scale * w + p.X.Offset * scale - width * a.X
			local y = py + p.Y.Scale * h + p.Y.Offset * scale - height * a.Y
			if node:IsA("GuiButton") then
				assert(
					x >= -1 and y >= -1 and x + width <= app.w + 1 and y + height <= app.h + 1,
					string.format("outside canvas: %s %.1f %.1f %.1f %.1f", node.Name, x, y, width, height)
				)
				for _, r in boxes do
					assert(
						x + width <= r.x + 1 or r.x + r.w <= x + 1 or y + height <= r.y + 1 or r.y + r.h <= y + 1,
						"overlap: " .. node.Name .. " / " .. r.name
					)
				end
				table.insert(boxes, { x = x, y = y, w = width, h = height, name = node.Name })
			end
			visit(node, x, y, width, height, childScale)
		end
	end
	visit(app.content, 0, 0, app.w, app.h, 1)
	return #boxes
end
