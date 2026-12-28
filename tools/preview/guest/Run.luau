-- Общий ход «мяча» для любого вида: на бегу зверя ведёт его походка из погони и двора (Animator), у гостя сцена Cuddle.
-- Стык мягкий: кости и корень переливаются за BLEND секунд. Вид пишет только «взял» и «отдал».
local Run = {}
local BLEND = 0.12
-- spans: { { с, по } }, path: { секунда, x, z, поворот }, air: { { с, по, высота, наклон } }
function Run.step(c, Animator, Puppet, spans, path, airs, dt)
	local t, rig = c.t, c.rig
	rig.anim.plain = true
	local span
	for _, s in spans do if t > s[1] and t < s[2] then span = s end end
	if not span or dt <= 0 then return 0 end
	local w = math.min((t - span[1]) / BLEND, (span[2] - t) / BLEND, 1)
	w = w * w * (3 - 2 * w)
	local x, z, yaw = Puppet.at(path, t)
	local x2, z2 = Puppet.at(path, t + 0.02)
	local speed = Vector3.new(x2 - x, 0, z2 - z).Magnitude / 0.02
	local up, tip = 0, 0
	for _, a in airs do
		local u = math.clamp((t - a[1]) / (a[2] - a[1]), 0, 1)
		up += a[3] * 4 * u * (1 - u) tip += a[4] * math.sin(math.pi * 2 * u)
	end
	local was, root = {}, rig:node("Body")
	for i, n in rig.nodes do was[i] = n.rot end
	Animator.step(rig, dt, c.base * CFrame.new(x, up, z) * CFrame.Angles(tip, yaw, 0), "run", speed)
	if w < 1 then
		local to = rig:node("Body")
		for i, n in rig.nodes do if n.parent then rig:shift(n.name, was[i]:Lerp(n.rot or was[i], w)) end end
		rig:shift("Body", CFrame.identity)
		rig:place(root:Lerp(to, w) * rig.nodes[1].offset:Inverse())
	end
	return w
end
return Run
