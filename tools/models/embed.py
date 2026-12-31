"""Переносит загруженные модели в сборку: assets/models/<id>.json (assetId) -> assets/rbxm/<id>.rbxm.
Внутри модели части названы <Узел>__<Слот>, точки вращения лежат в атрибутах узлов.
Запуск: RBX_KEY_FILE=... python3 tools/models/embed.py [id ...]   (без списка берёт изменённые)
"""
import time, ast, base64, json, pathlib, struct, subprocess, sys, tempfile, os
root = pathlib.Path(__file__).resolve().parents[2]
src, dst = root/'assets/models', root/'assets/rbxm'
dst.mkdir(exist_ok=True)
state_file = dst/'embedded.json.txt'
state = json.loads(state_file.read_text()) if state_file.exists() else {}
want = sys.argv[1:]
# look в описании набора: чужая палитра, у кусков яиц она та же, что у самих яиц.
pal = {k: v['id'] for k, v in json.loads((root/'assets/palettes.json').read_text()).items()}
# Модели с крыльями, плавниками и полотнами в один лист: Roblox рисует грань с одной стороны, и сзади вместо неё видна дыра. Им рисуются обе.
THIN = set(json.loads((root/'assets/thin.json').read_text()))
thin = lambda i, d: sorted(THIN & {i, *d.get('props', {})})
jobs = []
for p in sorted(src.glob('*.json')):
    d = json.loads(p.read_text())
    key = [d.get('assetId'), d.get('nodes') or d.get('mark'), d['slots'], d.get('seat'), *([d['mark']] if d.get('mark') else []), *([pal.get(d.get('look', p.stem))] if d.get('kit') else []), *thin(p.stem, d), *([d['clear']] if d.get('clear') else [])]
    if not d.get('assetId'): continue
    f = dst/f'{p.stem}.rbxm'; stale = d.get('skin') and d.get('gait') and f.exists() and d['gait'].encode() not in f.read_bytes()     # походку сменили, а сетка та же
    if (want and p.stem in want) or (not want and (stale or state.get(p.stem) != key)): jobs.append((p.stem, d, key))
HEAD = '''local IS, SER, ENC = game:GetService("InsertService"), game:GetService("SerializationService"), game:GetService("EncodingService")
local H = game:GetService("HttpService")
local jobs = H:JSONDecode([==[%s]==])
local out = {}
-- Зверь со скелетом: остаётся RootPart, кости и сетки Skin / Glow...; лишнее от импорта убирается.
local function skin(j)
	local model = IS:LoadAsset(j.assetId):FindFirstChildWhichIsA("Model")
	model.Name = j.id
	for _, d in model:GetDescendants() do if d:IsA("Folder") or d:IsA("CFrameValue") or d:IsA("AnimationController") then d:Destroy() end end
	local root, parts, notes = model:FindFirstChild("RootPart", true) or model:FindFirstChildWhichIsA("MeshPart", true), 0, {} -- зверя из одной сетки импорт отдаёт без корня, кости лежат прямо в ней
	model.PrimaryPart = root
	model.WorldPivot = CFrame.identity
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = p == root, false, false, false, true
			if p.Name == "RootPart" then p.Transparency = 1 p.Size = Vector3.one continue end
			local slot = string.sub(p.Name, #j.id + 2)
			p.Name = slot == "" and "Skin" or slot
			p.TextureID = ""
			p.DoubleSided = #j.thin > 0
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
-- Набор предметов: сетки <предмет>__<узел>__<слот>, каждый предмет становится своей моделью.
local function kit(j)
	local models, bad = {}, {}
	for _, part in IS:LoadAsset(j.assetId):GetDescendants() do
		if part:IsA("BasePart") then
			local prop, node, slot = string.match(part.Name, "^(.-)__(%%w+)__(%%w+)$")
			if not prop or not j.props[prop] then table.insert(bad, part.Name) continue end
			local model = models[prop]
			if not model then model = Instance.new("Model") model.Name = prop models[prop] = model end
			part.Name = node .. "__" .. slot
			part.DoubleSided = table.find(j.thin, prop) ~= nil
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.Material = slot == "Skin" and Enum.Material.SmoothPlastic or Enum.Material.Neon
			part.TextureID = slot == "Skin" and "rbxassetid://" .. j.palette or ""
			part.Color = slot == "Skin" and Color3.new(1, 1, 1) or Color3.fromHex(j.slots[slot])
			part.Transparency = slot == "Skin" and j.clear and j.clear[prop] and j.clear[prop][node] or 0 -- стекло, желе: K.clear в файле набора
			part.Parent = model
		end
	end
	for name, prop in j.props do
		local model = models[name]
		if not model then table.insert(bad, "нет " .. name) continue end
		model:SetAttribute("Size", Vector3.new(prop.size[1], prop.size[2], prop.size[3]))
		if prop.seat then model:SetAttribute("seat", Vector3.new(prop.seat[1], prop.seat[2], prop.seat[3])) end
		for node, at in prop.nodes do
			model:SetAttribute("P_" .. node, Vector3.new(at[1], at[2], at[3]))
			if node ~= "Body" then model:SetAttribute("U_" .. node, prop.up and prop.up[node] or "Body") end
		end
		local mn, mx = Vector3.one * 1e9, Vector3.one * -1e9
		for _, p in model:GetChildren() do
			local c, e = p.CFrame, p.Size / 2
			local r = Vector3.new(math.abs(c.RightVector.X) * e.X + math.abs(c.UpVector.X) * e.Y + math.abs(c.LookVector.X) * e.Z, math.abs(c.RightVector.Y) * e.X + math.abs(c.UpVector.Y) * e.Y + math.abs(c.LookVector.Y) * e.Z, math.abs(c.RightVector.Z) * e.X + math.abs(c.UpVector.Z) * e.Y + math.abs(c.LookVector.Z) * e.Z)
			mn, mx = mn:Min(p.Position - r), mx:Max(p.Position + r)
		end
		table.insert(out, name .. "|" .. #model:GetChildren() .. "|" .. tostring(mx - mn) .. "|" .. table.concat(bad, ",") .. "|" .. buffer.tostring(ENC:Base64Encode(SER:SerializeInstancesAsync({ model }))))
		bad = {}
	end
end
for _, j in jobs do
	if j.kit then kit(j) continue end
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
# Форма столкновений у моделей не нужна, их никто не толкает, а весит она половину файла и дорожает сдвиг. Вместо неё коробка.
def unpack(d, size): # LZ4
    out, i = bytearray(), 0
    while i < len(d):
        def more(n):
            nonlocal i
            go = n == 15
            while go: n += d[i]; go = d[i] == 255; i += 1
            return n
        token = d[i]; i += 1
        n = more(token >> 4); out += d[i:i + n]; i += n
        if i >= len(d): break
        back = d[i] + d[i + 1] * 256; i += 2
        for _ in range(more(token & 15) + 4): out.append(out[-back])
    assert len(out) == size
    return bytes(out)
def box(b):
    out, p = b[:32], 32
    while p < len(b):
        name, packed, size = struct.unpack('<4sII', b[p:p + 12])
        end = p + 16 + (packed or size)
        if name == b'SSTR':
            d = unpack(b[p + 16:end], size) if packed else b[p + 16:end]
            new, q = d[:8], 8
            for _ in range(struct.unpack('<I', d[4:8])[0]):
                n = struct.unpack('<I', d[q + 16:q + 20])[0]; s = d[q + 20:q + 20 + n]
                if s.startswith(b'CSGPHS'): s = b'CSGPHS\0\0\0\0BLOCK'
                new += d[q:q + 16] + struct.pack('<I', len(s)) + s; q += 20 + n
            out += name + struct.pack('<III', 0, len(new), 0) + new
        else: out += b[p:end]
        p = end
    return out
def run(batch):
    body = json.dumps([{**{k: d[k] for k in ('assetId','size','nodes','slots','seat','basket','skin','core','gait','kit','props','clear') if d.get(k)}, 'id': i, 'thin': thin(i, d), **({'palette': str(pal[d.get('look', i)])} if d.get('kit') else {})} for i, d, _ in batch])
    with tempfile.NamedTemporaryFile('w', suffix='.luau', delete=False) as f: f.write(HEAD % body)
    o = subprocess.run(['bash', str(root/'tools/roblox/run_luau.sh'), f.name], capture_output=True, text=True, cwd=root)
    os.unlink(f.name)
    line = o.stdout.split('\n')[0]
    if not line.startswith('COMPLETE'): time.sleep(20); print('СБОЙ', [b[0] for b in batch], o.stdout[:600], o.stderr[:300]); return
    res = ast.literal_eval(line[len('COMPLETE '):line.rindex(' None')])['results']
    sizes = {**{i: d.get('size') for i, d, _ in batch}, **{n: q['size'] for _, d, _ in batch for n, q in d.get('props', {}).items()}}
    for row in res:
        name, parts, size, missing, b64 = row.split('|', 4)
        (dst/f'{name}.rbxm').write_bytes(box(base64.b64decode(b64)))
        print(f'{name}: частей {parts}, размер {size}, в описании {sizes[name]}' + (f', замечания: {missing}' if missing else ''))
    for i, _, key in batch: state[i] = key
for k in range(0, len(jobs), 6):
    if k: time.sleep(8)
    run(jobs[k:k+6])
state_file.write_text(json.dumps(state))
