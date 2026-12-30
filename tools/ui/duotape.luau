-- Запись сцен окна «Вдвоём»: к обычной записи ролика добавляет повороты костей и тела людей, чтобы игра проиграла их сама (src/client/DuoFilm.luau).
-- Вставляется между tools/promo/trailer/rec.luau и сценой, запуск в tools/ui/duotape.py.
_G.Near = 260
mod("Yard").plan = function() return nil end -- у подставных игроков двора нет
do
	local old = _G.Mark
	local function n4(x) return math.floor(x * 1e4 + 0.5) / 1e4 end
	local function pq(cf)
		local axis, angle = cf:ToAxisAngle()
		local h = math.sin(angle / 2)
		local p = cf.Position
		return { r3(p.X), r3(p.Y), r3(p.Z), n4(axis.X * h), n4(axis.Y * h), n4(axis.Z * h), n4(math.cos(angle / 2)) }
	end
	local first, names, count = {}, {}, 0
	local function id(m) if not names[m] then count += 1 names[m] = m.Name .. count end return names[m] end
	_G.Mark = function(f, ids)
		if old then old(f, ids) end
		f.tb, f.hb = {}, {}
		if s then f.sd = { s.d, s.x, s.y, s.v } end
		for _, m in WS:GetDescendants() do
			if not m:IsA("Model") then continue end
			if m:GetAttribute("Skin") and m.PrimaryPart and m.PrimaryPart.LocalTransparencyModifier < 1 then
				local bones = {}
				for _, b in m:GetDescendants() do
					if b:IsA("Bone") and b:FindFirstAncestorWhichIsA("Model") == m then
						local q = pq(b.Transform)
						bones[b.Name] = if b.Transform.Position.Magnitude > 0.002 then q else { q[4], q[5], q[6], q[7] }
					end
				end
				table.insert(f.tb, { m.Name, m:GetAttribute("Look"), r3(m:GetScale() * 1), pq(m.PrimaryPart.CFrame), bones, id(m) })
			elseif m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart") and (m.HumanoidRootPart.Position - WS.CurrentCamera.CFrame.Position).Magnitude < 300 then
				local list = {}
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
						local key = p.Name
						if key == "Handle" then key = "h" .. (table.find(m:GetChildren(), p.Parent) or 0) end
						list[key] = pq(p.CFrame)
						if not first[m] then f.hs = f.hs or {} f.hs[id(m) .. "/" .. key] = { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z), p.Color:ToHex(), if p:IsA("Part") and p.Shape == Enum.PartType.Ball then "o" else "b", p.Transparency } end
					end
				end
				first[m] = true
				table.insert(f.hb, { m.Name, id(m), list })
			end
		end
	end
end
