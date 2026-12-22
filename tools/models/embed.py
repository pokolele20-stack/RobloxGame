"""Переносит загруженные модели в сборку: assets/models/<id>.json (assetId) -> assets/rbxm/<id>.rbxm.
Внутри модели части названы <Узел>__<Слот>, точки вращения лежат в атрибутах узлов.
Запуск: RBX_KEY_FILE=... python3 tools/models/embed.py [id ...]   (без списка берёт изменённые)
"""
import time, ast, base64, json, pathlib, subprocess, sys, tempfile, os
root = pathlib.Path(__file__).resolve().parents[2]
src, dst = root/'assets/models', root/'assets/rbxm'
dst.mkdir(exist_ok=True)
state_file = dst/'embedded.json.txt'
state = json.loads(state_file.read_text()) if state_file.exists() else {}
want = sys.argv[1:]
jobs = []
for p in sorted(src.glob('*.json')):
    d = json.loads(p.read_text())
    key = [d.get('assetId'), d['nodes'], d['slots'], d.get('seat')]
    if not d.get('assetId'): continue
    if (want and p.stem in want) or (not want and state.get(p.stem) != key): jobs.append((p.stem, d, key))
HEAD = '''local IS, SER, ENC = game:GetService("InsertService"), game:GetService("SerializationService"), game:GetService("EncodingService")
local H = game:GetService("HttpService")
local jobs = H:JSONDecode([==[%s]==])
local out = {}
-- Зверь со скелетом: остаётся RootPart, кости и сетки Skin / Glow...; лишнее от импорта убирается.
local function skin(j)
	local model = IS:LoadAsset(j.assetId):FindFirstChildWhichIsA("Model")
	model.Name = j.id
	for _, d in model:GetDescendants() do if d:IsA("Folder") or d:IsA("CFrameValue") or d:IsA("AnimationController") then d:Destroy() end end
	local root, parts, notes = model:FindFirstChild("RootPart", true), 0, {}
	model.PrimaryPart = root
	model.WorldPivot = CFrame.identity
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = p == root, false, false, false, true
			if p == root then p.Transparency = 1 p.Size = Vector3.one continue end
			local slot = string.sub(p.Name, #j.id + 2)
			p.Name = slot == "" and "Skin" or slot
			p.TextureID = ""
			p.Material = slot == "" and Enum.Material.SmoothPlastic or Enum.Material.Neon
			if j.slots[slot] then p.Color = Color3.fromHex(j.slots[slot]) else p.Color = Color3.new(1, 1, 1) end
			if not p.HasSkinnedMesh then table.insert(notes, p.Name .. " без весов") end
			parts += 1
		end
	end
	for name in j.nodes do if not model:FindFirstChild(name, true) then table.insert(notes, "нет кости " .. name) end end
	local ear = root:FindFirstChild("LegFL1", true) or root:FindFirstChild("WingL1", true)
	if ear and ear.WorldPosition.X > 0 then table.insert(notes, "L СПРАВА") end
	model:SetAttribute("Skin", true)
	return model, parts, table.concat(notes, ",")
end
for _, j in jobs do
	if j.skin then
		local model, parts, notes = skin(j)
		model:SetAttribute("Size", Vector3.new(j.size[1], j.size[2], j.size[3]))
		model:SetAttribute("Core", Vector3.new(j.core[1], j.core[2], j.core[3]))
		model:SetAttribute("Gait", j.gait)
		table.insert(out, j.id .. "|" .. parts .. "|" .. tostring(model:GetExtentsSize()) .. "|" .. notes .. "|" .. buffer.tostring(ENC:Base64Encode(SER:SerializeInstancesAsync({ model }))))
		continue
	end
	local asset = IS:LoadAsset(j.assetId)
	local model = Instance.new("Model")
	model.Name = j.id
	local missing, parts = {}, 0
	-- Лицо должно смотреть в -Z: у существ, загруженных задом наперёд, голова стоит в +Z.
	local turn = CFrame.identity
	for _, part in asset:GetDescendants() do
		if part:IsA("BasePart") and string.match(part.Name, "^Head__Main") and part.Position.Z > 0 then turn = CFrame.Angles(0, math.pi, 0) end
	end
	for _, part in asset:GetDescendants() do
		if part:IsA("BasePart") then
			local node, slot = string.match(part.Name, "^(%%w-)__(%%w+)")
			if not node then node, slot = "Body", "Main" table.insert(missing, part.Name) end
			part.Name = node .. "__" .. slot
			part.CFrame = turn * part.CFrame
			part.Anchored = true
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.Material = slot == "Glow" and Enum.Material.Neon or Enum.Material.SmoothPlastic
			if slot == "Eye" then part.Reflectance = 0.1 end
			local hex = j.slots[slot]
			if hex then part.Color = Color3.fromHex(hex) end
			part.Parent = model
			parts += 1
		end
	end
	for name, node in j.nodes do
		model:SetAttribute("P_" .. name, Vector3.new(node.pivot[1], node.pivot[2], node.pivot[3]))
		if node.parent then model:SetAttribute("U_" .. name, node.parent) end
	end
	model:SetAttribute("Size", Vector3.new(j.size[1], j.size[2], j.size[3]))
	for _, k in {"seat", "basket"} do if j[k] then model:SetAttribute(k, Vector3.new(j[k][1], j[k][2], j[k][3])) end end
	local mn, mx = Vector3.one * 1e9, Vector3.one * -1e9
	for _, p in model:GetChildren() do mn = mn:Min(p.Position - p.Size / 2) mx = mx:Max(p.Position + p.Size / 2) end
	local side = model:FindFirstChild("EarL__Main") or model:FindFirstChild("WingL__Main")
	if side then table.insert(missing, (side.Position.X < 0 and "L слева" or "L СПРАВА") .. (turn == CFrame.identity and "" or " повёрнут")) end
	table.insert(out, j.id .. "|" .. parts .. "|" .. tostring(mx - mn) .. "|" .. table.concat(missing, ",") .. "|" .. buffer.tostring(ENC:Base64Encode(SER:SerializeInstancesAsync({ model }))))
end
return table.unpack(out)
'''
def run(batch):
    body = json.dumps([{**{k: d[k] for k in ('assetId','size','nodes','slots')}, 'id': i, **{k: d[k] for k in ('seat','basket','skin','core','gait') if d.get(k)}} for i, d, _ in batch])
    with tempfile.NamedTemporaryFile('w', suffix='.luau', delete=False) as f: f.write(HEAD % body)
    o = subprocess.run(['bash', str(root/'tools/roblox/run_luau.sh'), f.name], capture_output=True, text=True, cwd=root)
    os.unlink(f.name)
    line = o.stdout.split('\n')[0]
    if not line.startswith('COMPLETE'): time.sleep(20); print('СБОЙ', [b[0] for b in batch], o.stdout[:600], o.stderr[:300]); return
    res = ast.literal_eval(line[len('COMPLETE '):line.rindex(' None')])['results']
    for row, (i, d, key) in zip(res, batch):
        name, parts, size, missing, b64 = row.split('|', 4)
        (dst/f'{i}.rbxm').write_bytes(base64.b64decode(b64))
        state[i] = key
        print(f'{i}: частей {parts}, размер {size}, в описании {d["size"]}' + (f', без имени: {missing}' if missing else ''))
for k in range(0, len(jobs), 6):
    if k: time.sleep(8)
    run(jobs[k:k+6])
state_file.write_text(json.dumps(state))
