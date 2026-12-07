if shared.AutoDiveTCS then
	pcall(function() shared.AutoDiveTCS.stop() end)
end

-- Services.
local plrs, rs = cloneref(game:GetService("Players")), cloneref(game:GetService("RunService"))
local ws, rep = cloneref(game:GetService("Workspace")), cloneref(game:GetService("ReplicatedStorage"))
local hs, lp = cloneref(game:GetService("HttpService")), plrs.LocalPlayer
local lgt, tws = cloneref(game:GetService("Lighting")), cloneref(game:GetService("TweenService"))
local tw = tws
local uis = cloneref(game:GetService("UserInputService"))
local up, flat = Vector3.yAxis, Vector3.new(1, 0, 1)
local hui = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
local WindUI -- preenchido dentro do pcall da UI; as funções extras precisam dele como upvalue.

local function rnd() return string.lower(string.sub((string.gsub(hs:GenerateGUID(false), "-", "")), 1, math.random(6, 12))) end
local function oops(e) warn("AutoDiveTCS: " .. (string.gsub(tostring(e), "^.-:%d+: ", ""))) end

-- Tela de carregamento (só visual: blur + barra de progresso, nada de key system/telemetria).
local loading = {}
do
	local function new(class, props, par)
		local inst = Instance.new(class)
		for k, v in props or {} do inst[k] = v end
		inst.Parent = par
		return inst
	end

	local function parentTo(gui)
		local targets = {}
		pcall(function() targets[#targets + 1] = cloneref(game:GetService("CoreGui")) end)
		pcall(function() if gethui then targets[#targets + 1] = gethui() end end)
		pcall(function() targets[#targets + 1] = lp:FindFirstChildOfClass("PlayerGui") end)
		for _, t in targets do
			if t and pcall(function() gui.Parent = t end) and gui.Parent == t then return true end
		end
		return false
	end

	local gui, blur, card, ring, bar, label, conn, closed

	function loading.show()
		if gui or closed then return end
		pcall(function()
			gui = new("ScreenGui", {
				Name = "AutoDiveTCSLoading", IgnoreGuiInset = true, ResetOnSpawn = false,
				DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			})
			blur = new("BlurEffect", { Name = "AutoDiveTCSBlur", Size = 0 }, lgt)
			local bg = new("Frame", {
				Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 8, 12),
				BackgroundTransparency = 1, BorderSizePixel = 0,
			}, gui)
			card = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(260, 150), BackgroundColor3 = Color3.fromRGB(26, 24, 36), BorderSizePixel = 0,
			}, bg)
			new("UICorner", { CornerRadius = UDim.new(0, 16) }, card)
			new("UIStroke", { Color = Color3.fromRGB(120, 140, 255), Thickness = 1.2, Transparency = 0.4 }, card)

			ring = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 44),
				Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1,
			}, card)
			local ringStroke = new("UIStroke", { Color = Color3.fromRGB(150, 170, 255), Thickness = 3, Transparency = 0.1 }, ring)
			new("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.8), NumberSequenceKeypoint.new(1, 1),
				}),
			}, ringStroke)

			new("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(46, 46),
				BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 18, Text = "A",
				TextColor3 = Color3.fromRGB(200, 210, 255),
			}, card)
			new("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.new(1, -24, 0, 20),
				BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 15, Text = "Auto Dive — TCS",
				TextColor3 = Color3.fromRGB(240, 240, 250),
			}, card)
			label = new("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 111), Size = UDim2.new(1, -24, 0, 16),
				BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = "Carregando…",
				TextColor3 = Color3.fromRGB(180, 180, 200),
			}, card)

			local track = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.new(1, -40, 0, 5),
				BackgroundColor3 = Color3.fromRGB(45, 42, 60), BorderSizePixel = 0, ClipsDescendants = true,
			}, card)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
			bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(150, 170, 255), BorderSizePixel = 0 }, track)
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)

			parentTo(gui)

			conn = rs.RenderStepped:Connect(function(dt) ring.Rotation = (ring.Rotation + dt * 260) % 360 end)

			task.spawn(function()
				for i = 1, 6 do
					if closed then return end
					bg.BackgroundTransparency = 1 - (i / 6) * 0.45
					blur.Size = (i / 6) * 14
					task.wait(0.02)
				end
			end)
		end)
	end

	function loading.progress(text, frac)
		if not gui then return end
		pcall(function()
			if label then label.Text = text end
			if bar then
				tws:Create(bar, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1) }):Play()
			end
		end)
	end

	function loading.hide()
		if not gui or closed then return end
		closed = true
		task.spawn(function()
			pcall(function()
				if card then tws:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play() end
				if blur then tws:Create(blur, TweenInfo.new(0.35), { Size = 0 }):Play() end
			end)
			task.wait(0.4)
			if conn then conn:Disconnect() end
			pcall(function() gui:Destroy() end)
			pcall(function() if blur then blur:Destroy() end end)
		end)
	end
end

loading.show()
loading.progress("Detectando a bola…", 0.1)

local md = {
	g = { dive = false, catch = false, cr = 8 },
	r = { on = false, inf = false, vis = false, a = 0.8, c = Color3.new(), sz = 10, kickSpeed = 45, kickLock = 0.6, visMode = "chr" },
	r2 = { on = false, sz = 10, vis = false, a = 0.8, c = Color3.new() },
	b = { on = false, vis = false, a = 0.8, c = Color3.new(), sz = 10 }, -- alcance da bola (VEA)
	l = { on = false }, -- auto leg
	v = { on = false, c = Color3.new(1, 1, 1) }, -- ball predict
	f = { on = false, legit = false, joy = true }, -- auto follow (client-side, só o seu personagem)
	aura = { asset = 0, force = 50, tint = false }, -- aura de asset (visual, client-side)
}
local cons, arm, lmb, bls = {}, {}, {}, {}
local chr, hrp, hum
local near, isb
local morph = {} -- preenchido mais abaixo; declarado cedo pra o bind() do personagem conseguir reaplicar no respawn.
local aura = {} -- idem, para a aura de asset.

-- Detecção da bola: parte 2.5x2.5x2.5, não ancorada, com filho "Owner" (fonte: vea_merged).
do
	local tsz = Vector3.new(2.5, 2.5, 2.5)
	local traps = {} -- atributos-isca (GUID) que marcam TPS falsos (VEA)
	local gid = "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$"

	local function fake(o)
		for k in traps do
			if o:GetAttribute(k) ~= nil then return true end
		end
		return false
	end

	isb = function(o) return o.Parent ~= nil and o.Size == tsz and not o.Anchored and o:FindFirstChild("Owner") ~= nil and not fake(o) end

	local function addb(o)
		if o.Name ~= "TPS" or not o:IsA("BasePart") then return end
		for k, v in o:GetAttributes() do
			if type(v) == "string" and string.match(k, gid) and string.match(v, gid) then traps[k] = true end
		end
		bls[o] = true
	end

	local function watch(o)
		addb(o)
		if not (o:IsA("Folder") or o:IsA("Model")) or o:FindFirstChildOfClass("Humanoid") then return end
		for _, c in o:GetChildren() do watch(c) end
		cons[#cons + 1] = o.ChildAdded:Connect(watch)
	end

	for _, o in ws:GetChildren() do watch(o) end
	cons[#cons + 1] = ws.ChildAdded:Connect(watch)

	local nat, nb

	near = function()
		local now = os.clock()
		if nb and now - nat < 0.1 and nb.Parent and not nb.Anchored then return nb end
		nb, nat = nil, now
		if not hrp then return end
		local pos, best = hrp.Position, math.huge
		for b in bls do
			if not b.Parent then
				bls[b] = nil
			elseif isb(b) then
				local d = (b.Position - pos).Magnitude
				if d < best then nb, best = b, d end
			end
		end
		return nb
	end
end

loading.progress("Carregando helpers do jogo…", 0.25)

-- Helpers de interface real do jogo (bag/ToolManagement/botões), não Remote nem tecla.
-- Personagem pode ser R6 ou R15 — "Right Arm" só existe no R6, R15 usa "RightHand".
local function rightHand(c)
	return c and (c:FindFirstChild("Right Arm") or c:FindFirstChild("RightHand"))
end

local bag, tm, held, owner, start, press, keeper, jumping
do
	local tmm, tml

	bag = function() return lp:FindFirstChildOfClass("Backpack") end

	tm = function()
		local bp = bag()
		local m = bp and bp:FindFirstChild("ToolManagement")
		if m ~= tmm then tmm, tml = m, m and require(m) end
		return tml
	end

	held = function()
		local ra = rightHand(chr)
		return ra ~= nil and ra:FindFirstChild("handsOn") ~= nil
	end

	owner = function(b)
		local o = b:FindFirstChild("Owner")
		return o and o.Value
	end

	start = function()
		local st = lp.PlayerGui:FindFirstChild("Start")
		return st, st and st:FindFirstChild("ImageLabel")
	end

	press = function(name)
		local _, il = start()
		local btn = il and il:FindFirstChild(name)
		if btn then firesignal(btn.MouseButton1Down) end
	end

	keeper = function()
		local bp = bag()
		return (bp and bp:FindFirstChild("GK") or chr and chr:FindFirstChild("GK")) ~= nil
	end

	jumping = function()
		local bp = bag()
		local mm = bp and bp:FindFirstChild("Module_Management")
		local j = mm and mm:FindFirstChild("Jumping")
		return j ~= nil and j.Value
	end
end

-- Reach igual ao vea_merged: hook de __index/__namecall pra "colar" a bola em você
-- enquanto está usando (GetUsing), + firetouchinterest real nos membros.
local rch = {}
do
	local run, co, sp, sv = coroutine.running, rep:FindFirstChild("ChangeOwner"), {}, {}
	local real, wr = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	local oi, onc, orb, cb
	local tg, lb, pown

	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.4
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Enabled = false
	hl.Parent = ws.CurrentCamera
	local last, kick, snd, clm = 0, 0, 0, 0
	local lost, lt, lr = 0, 0, 0

	local function hk(on)
		if on == (oi ~= nil) then return end
		if not on then
			hookmetamethod(game, "__index", oi)
			hookmetamethod(game, "__namecall", onc)
			oi, onc = nil, nil
			return
		end
		local idx, nc
		idx = hookmetamethod(game, "__index", newcclosure(function(self, key)
			if key ~= "Position" or not sp[self] or real[run()] or checkcaller() then return idx(self, key) end
			local b = tg
			if b then return b.Position end
			return idx(self, key)
		end))
		nc = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			local m = getnamecallmethod()
			if m ~= "FireServer" and m ~= "GetPartBoundsInBox" or checkcaller() then return nc(self, ...) end
			if m == "FireServer" then
				if (...) ~= "BallSound" then return nc(self, ...) end
				local now = os.clock()
				if now - snd < 0.35 then return end
				snd = now
				return nc(self, ...)
			end
			local res, b = nc(self, ...), tg
			if not b or #res > 0 then return res end
			local _, _, prm = ...
			if typeof(prm) == "OverlapParams" and table.find(prm.FilterDescendantsInstances, b) then return { b } end
			return res
		end))
		oi, onc = idx, nc
	end

	local function rc(f)
		local function w(...)
			local th = run()
			real[th] = true
			local res = table.pack(pcall(f, ...))
			real[th] = nil
			if not res[1] then error(res[2], 0) end
			return table.unpack(res, 2, res.n)
		end
		wr[w] = true
		return w
	end

	local function wrap(root)
		for _, s in root:GetDescendants() do
			if not s:IsA("LocalScript") then continue end
			local env = getsenv(s)
			local f = type(env) == "table" and rawget(env, "AddPowers")
			if type(f) == "function" and not wr[f] then
				sv[env] = f
				rawset(env, "AddPowers", rc(f))
			end
		end
	end

	local function crv(on)
		for env, f in sv do
			if wr[rawget(env, "AddPowers")] then rawset(env, "AddPowers", f) end
		end
		table.clear(sv)
		cb = nil
		if not on then return end
		cb = bag()
		if cb then wrap(cb) end
		if chr then wrap(chr) end
	end

	local function gap(b)
		local p, best = b.Position, math.huge
		for _, l in lmb do
			local d = (p - l.Position).Magnitude
			if d < best then best = d end
		end
		return best
	end

	local function pick(now, b)
		b = lb or b
		if not b or held() then return end
		if md.r.inf then return b end
		local g, far = gap(b), true
		if md.r.on then far = (b.Position - hrp.Position).Magnitude > md.r.sz end
		if md.b.on then far = g > md.b.sz end
		if lb and g <= lr then far = false end
		if far then pown = nil end
		if far or g <= 2 then return end
		local own = owner(b)
		if own and own ~= lp and pown == lp then lost = now end
		pown = own
		if own and own ~= lp and (now - lost < 0.4 or b:FindFirstChild("ReactDecline")) then return end
		return b
	end

	local function draw(b)
		local m, at = md.r, hrp and hrp.Position
		if md.b.on then
			m, at = md.b, (b and b.Position) or at
		elseif md.r.visMode == "ball" and tg then
			at = tg.Position
		end
		if not (hrp and at and m.vis and m.sz) or m.a >= 1 then
			if orb and orb.Parent then orb.Parent = nil end
			return
		end
		local s = m.sz * 2
		if orb.Size.X ~= s then orb.Size = Vector3.one * s end
		if orb.Transparency ~= m.a then orb.Transparency = m.a end
		if orb.Color ~= m.c then orb.Color = m.c end
		orb.CFrame = CFrame.new(at)
		if not orb.Parent then orb.Parent = ws.CurrentCamera end
	end

	function rch.lend(b, till, r)
		if lb ~= b then lt = 0 end
		lb, lt, lr = b, math.max(lt, till), r
	end

	function rch.step(now, b)
		if orb then draw(b) end
		if lb and (now > lt or not lb.Parent or held()) then lb = nil end
		tg = (md.r.on or md.r.inf or md.b.on or lb) and pick(now, b)
		hl.Adornee = tg
		hl.Enabled = md.r.vis and tg ~= nil
		if hl.Enabled then
			hl.FillColor, hl.OutlineColor = md.r.c, md.r.c
		end
		if not tg then return hk(false) end
		if co and owner(tg) == nil and now - clm > 0.1 then
			clm = now
			co:FireServer(tg, "Tackle")
		end
		local t = tm()
		if not (t and t.GetUsing()) then return hk(false) end
		if bag() ~= cb then crv(true) end
		hk(true)
		local bv = tg:FindFirstChild(lp.Name)
		if bv and bv:IsA("BodyVelocity") and bv.Velocity.Magnitude >= md.r.kickSpeed then kick = now end
		if now - last < 0.03 or now - kick < md.r.kickLock then return end
		last = now
		for _, p in lmb do
			firetouchinterest(p, tg, 0)
			firetouchinterest(p, tg, 1)
		end
	end

	function rch.stop()
		tg, lb = nil, nil
		hl.Enabled, hl.Adornee = false, nil
		hk(false)
		crv(false)
	end

	function rch.sync()
		local on = md.r.on or md.r.inf or md.b.on
		if on and not orb then
			orb = Instance.new("Part")
			orb.Name, orb.Shape, orb.Material = rnd(), Enum.PartType.Ball, Enum.Material.ForceField
			orb.Anchored, orb.CanCollide, orb.CanTouch, orb.CanQuery, orb.CastShadow, orb.Massless = true, false, false, false, false, true
		elseif not on and orb then
			orb:Destroy()
			orb = nil
			rch.stop()
		end
	end

	function rch.bind()
		tg, cb = nil, nil
		table.clear(sp)
		if hrp then sp[hrp] = true end
		for _, p in lmb do sp[p] = true end
	end
end

-- Reach método 2: versão simples/crua, só firetouchinterest nos membros quando a bola
-- está dentro do alcance — sem hook, sem highlight, sem lógica de dono/chute. Roda
-- independente do reach principal (md.r), ligado pelo md.r2 na aba Reach.
local rch2 = {}
do
	local last = 0

	local hl2 = Instance.new("Highlight")
	hl2.FillTransparency = 0.4
	hl2.OutlineTransparency = 0
	hl2.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl2.Enabled = false
	hl2.Parent = ws.CurrentCamera

	local orb2

	local function draw2(inRange)
		local m = md.r2
		if not (hrp and m.vis) or m.a >= 1 then
			if orb2 and orb2.Parent then orb2.Parent = nil end
			return
		end
		if not orb2 then
			orb2 = Instance.new("Part")
			orb2.Name, orb2.Shape, orb2.Material = rnd(), Enum.PartType.Ball, Enum.Material.ForceField
			orb2.Anchored, orb2.CanCollide, orb2.CanTouch, orb2.CanQuery, orb2.CastShadow, orb2.Massless = true, false, false, false, false, true
		end
		local s = m.sz * 2
		if orb2.Size.X ~= s then orb2.Size = Vector3.one * s end
		if orb2.Transparency ~= m.a then orb2.Transparency = m.a end
		if orb2.Color ~= m.c then orb2.Color = m.c end
		orb2.CFrame = CFrame.new(hrp.Position)
		if not orb2.Parent then orb2.Parent = ws.CurrentCamera end
	end

	function rch2.step(now, b)
		local inRange = md.r2.on and b and hrp and (b.Position - hrp.Position).Magnitude <= md.r2.sz
		draw2(inRange)
		hl2.Adornee = inRange and b or nil
		hl2.Enabled = md.r2.vis and inRange
		if hl2.Enabled then hl2.FillColor, hl2.OutlineColor = md.r2.c, md.r2.c end
		if not inRange then return end
		if now - last < 0.03 then return end
		last = now
		for _, p in lmb do
			firetouchinterest(p, b, 0)
			firetouchinterest(p, b, 1)
		end
	end

	function rch2.stop()
		hl2.Enabled, hl2.Adornee = false, nil
		if orb2 then orb2.Parent = nil end
	end
end

loading.progress("Preparando o reach…", 0.45)

-- Geometria do gol (linha/boca do gol) pra saber se a bola ameaça o próprio gol.
local gl = {}
do
	local at, done, list, map = -9, false
	local op, rp = OverlapParams.new(), RaycastParams.new()
	op.FilterType, op.MaxParts = Enum.RaycastFilterType.Exclude, 300
	rp.FilterType, rp.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

	local function aabb(p)
		local cf, s = p.CFrame, p.Size
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local e = Vector3.new(
			math.abs(r.X * s.X) + math.abs(u.X * s.Y) + math.abs(l.X * s.Z),
			math.abs(r.Y * s.X) + math.abs(u.Y * s.Y) + math.abs(l.Y * s.Z),
			math.abs(r.Z * s.X) + math.abs(u.Z * s.Y) + math.abs(l.Z * s.Z)
		) / 2
		return p.Position - e, p.Position + e
	end

	local function net(m, stad, anc, ap)
		local lo, hi
		for _, p in ws:GetPartBoundsInBox(CFrame.new(ap), Vector3.one * 50, op) do
			if p == anc or not p.CanCollide or p.Name == "TPS" or (p.Position - ap).Magnitude > 25 then continue end
			if not (p:IsDescendantOf(m) or stad and p:IsDescendantOf(stad)) then continue end
			local l, h = aabb(p)
			local e = h - l
			if e.X > 60 or e.Y > 60 or e.Z > 60 then continue end
			lo, hi = lo and lo:Min(l) or l, hi and hi:Max(h) or h
		end
		return lo, hi
	end

	local function mouth(lo, hi, mid, skip)
		local c = (lo + hi) / 2
		local n, line, hw
		if math.abs(mid.X - c.X) > math.abs(mid.Z - c.Z) then
			local s = c.X > mid.X and 1 or -1
			n, line, hw = Vector3.new(s, 0, 0), Vector3.new(s > 0 and lo.X or hi.X, lo.Y, c.Z), (hi.Z - lo.Z) / 2
		else
			local s = c.Z > mid.Z and 1 or -1
			n, line, hw = Vector3.new(0, 0, s), Vector3.new(c.X, lo.Y, s > 0 and lo.Z or hi.Z), (hi.X - lo.X) / 2
		end
		rp.FilterDescendantsInstances = skip
		local hit = ws:Raycast(line - n * 4 + Vector3.new(0, 12, 0), Vector3.new(0, -30, 0), rp)
		return { c = line, n = n, r = n:Cross(up), hw = hw, top = hi.Y, floor = hit and hit.Position.Y or lo.Y }
	end

	local function cmap()
		local v = rep:FindFirstChild("WorkspaceStadiumMap")
		return v and ws:FindFirstChild("WorkspaceStadiumMap" .. v.Value) or ws:FindFirstChild("WorkspaceStadiumMap")
	end

	local function piv(o) return o:IsA("Model") and o:GetPivot().Position or o.Position end

	local function build()
		local m = cmap()
		map, list, done = m, nil, false
		if not m then return end
		local a, b = m:FindFirstChild("Goal1"), m:FindFirstChild("Goal2")
		if not (a and b) then a, b = m:FindFirstChild("Team1"), m:FindFirstChild("Team2") end
		if not (a and b) then return end
		local skip = { ws.CurrentCamera, ws:FindFirstChild("WorkspaceCharacters") }
		op.FilterDescendantsInstances = skip
		local stad = ws:FindFirstChild("WorkspaceStadiumFolder")
		local pa, pb = piv(a), piv(b)
		local alo, ahi = net(m, stad, a, pa)
		local blo, bhi = net(m, stad, b, pb)
		if not (alo and blo) then return end
		local mid = (pa + pb) / 2
		list, done = { mouth(alo, ahi, mid, skip), mouth(blo, bhi, mid, skip) }, true
	end

	function gl.own(pos)
		local now = os.clock()
		if now - at > 2 then
			at = now
			if not done or cmap() ~= map then build() end
		end
		if not list then return end
		local bd, best = 75
		for _, g in list do
			local d = (pos - g.c).Magnitude
			if d < bd then best, bd = g, d end
		end
		return best
	end
end

loading.progress("Mapeando o gol…", 0.6)

-- Auto dive/catch do goleiro (fonte: vea_merged, sem o bloqueio de câmera durante a animação).
local gk = {}
do
	local k = {
		mid = 0.3, depth = 2.3, slide = 0.08, front = 8, lane = 1.5, lowy = 0.26, highup = 3.1, highvy = 3.5,
		airvy = 2.25, lift = 0.3, jv = 53.5, jg = 98.1, creach = 2.2, clead = 0.16, startup = 1 / 60,
	}
	local nrm, cls = { speed = 32, dur = 0.7, lag = 0 }, { speed = 30, dur = 0.45, lag = 0.065 }
	local pose = { 0, -3.1, 2.1, 0.3, -3.3, 2.1, 0.45, -2.9, 3, 0.6, -2.2, 2.8 }
	local drag = math.exp(-0.115 / 60)
	local mvs = {
		BodyVelocity = true, BodyAngularVelocity = true, BodyThrust = true, BodyPosition = true,
		LinearVelocity = true, AngularVelocity = true, VectorForce = true,
	}
	local pt, px, py = table.create(130, 0), table.create(130, 0), table.create(130, 0)
	local pz, qy = table.create(130, 0), table.create(130, 0)
	local sm = { n = 0, on = false }
	local fl = { hold = 0, ay = 0, cap = 0, lat = 0, fade = 0, unsure = false, guess = false }
	local st = { rx = 0, rz = 0, lx = 0, lz = 0, h2 = 0, air = false, jump = false, cls = false, spec = nrm }
	local pk = { n = 0, jump = false, tau = 0, score = 0 }
	local bs = { n = 0, jump = false, tau = 0, te = 0, i = 0 }
	local trk = setmetatable({}, { __mode = "k" })
	local busy, free, last = 0, 0, 0
	local cbusy = false
	local info = { state = "idle" }

	local function grav(b)
		for _, c in b:GetChildren() do
			if c:IsA("BodyForce") and c.Name ~= "Curve" then return ws.Gravity - c.Force.Y / b:GetMass() end
		end
		return ws.Gravity
	end

	local function lsq(s, now, span, from, least)
		local n, sumt, sumv = 0, 0, Vector3.zero
		for j = 1, s.n do
			local i = (s.i - j) % 12 + 1
			local t = s.t[i]
			if t < from or now - t > span then break end
			n += 1
			sumt += t
			sumv += s.v[i]
		end
		if n < least then return end
		local mt, mv = sumt / n, sumv / n
		local num, den = Vector3.zero, 0
		for j = 1, n do
			local i = (s.i - j) % 12 + 1
			local d = s.t[i] - mt
			num += (s.v[i] - mv) * d
			den += d * d
		end
		if den < 1e-4 then return end
		return num / den
	end

	local function track(b, now)
		local v = b.AssemblyLinearVelocity
		local s = trk[b]
		if not s then
			s = {
				t = table.create(12, 0), v = table.create(12, Vector3.zero), n = 0, i = 0,
				kick = v.Magnitude > 15 and now - 1 / 60 or -9, seg = now, lt = now, lv = v,
				spin = 0, g = grav(b), gat = now,
			}
			trk[b] = s
		end
		local dt = now - s.lt
		if dt < 0.004 then return s end
		local guess = s.acc and s.lv + s.acc * dt or s.lv
		if dt > 0.1 then
			s.kick, s.spin, s.seg, s.n = v.Magnitude > 15 and now - 1 / 60 or -9, 0, now, 0
		elseif (v - guess).Magnitude > 12 + 60 * dt then
			local pv = s.lv
			if not (pv.Y < -4 and v.Y > 0 and (v * flat).Magnitude <= (pv * flat).Magnitude + 2) then s.kick, s.spin = now, 0 end
			s.seg, s.n = now, 0
		elseif s.seg < s.kick + 0.31 and now - s.kick >= 0.31 then
			s.seg = s.kick + 0.31
		end
		s.i = s.i % 12 + 1
		s.t[s.i], s.v[s.i] = now, v
		s.n = math.min(s.n + 1, 12)
		s.lt, s.lv = now, v
		if now - s.kick < 0.45 then
			local w = b.AssemblyAngularVelocity.Y
			if math.abs(w) > math.abs(s.spin) then s.spin = w end
		end
		if now - s.gat > 1 then s.g, s.gat = grav(b), now end
		s.acc, s.lift = lsq(s, now, 0.15, s.seg, 3), lsq(s, now, 0.07, math.max(s.seg, s.kick + 0.008), 2)
		return s
	end

	local function flight(b, s, now, v)
		local sp, age = (v * flat).Magnitude, now - s.kick
		fl.hold, fl.ay, fl.cap, fl.lat, fl.fade, fl.unsure, fl.guess, fl.bv = 0, 0, v.Y, 0, 0, false, false, nil
		local bv = b:FindFirstChildOfClass("BodyVelocity")
		if bv then
			fl.born = fl.born or {}
			fl.born[bv] = fl.born[bv] or now
			fl.hold, fl.bv = math.max(0.31 - (now - fl.born[bv]), 0), bv
		elseif age < 0.31 then
			local a = s.lift
			fl.hold = (a and a.Y < -40) and 0 or 0.31 - age
			if not a then
				fl.unsure = true
			else
				fl.ay, fl.cap = a.Y, a.Y > 1 and math.max(v.Y, sp * 0.38) or v.Y
			end
		end
		if sp < 5 then return end
		local a = s.acc
		if fl.hold <= 0 and a and now - s.seg > 0.05 then
			local lat = a:Dot(v:Cross(up).Unit)
			if math.abs(lat) > 4 then fl.lat, fl.fade = lat, 40 end
		elseif math.abs(s.spin) > 20 and age < 1.5 then
			local f, m = s.spin > 0 and 2.5 or -3, b:GetMass()
			fl.lat = f * math.max(sp / 0.94 - 35 * math.max(age, 0.31), 0) / m
			fl.fade, fl.guess = math.abs(f) * 35 / m, true
		end
	end

	local function sim(b, s, now, floor, m, maxn, alt)
		local pos, vel = b.Position, b.AssemblyLinearVelocity
		flight(b, s, now, vel)
		local dt, gv = 1 / 60, Vector3.new(0, s.g, 0)
		local hold, lat, fade, bv = fl.hold, fl.lat, fl.fade, fl.bv
		local capy = alt and vel.Y or fl.cap
		local cap, hv
		if bv then
			local f, mass = bv.MaxForce, b:GetMass()
			cap, hv = Vector3.new(math.abs(f.X), math.abs(f.Y), math.abs(f.Z)) / mass, bv.Velocity
		end
		local d0, t = m and (pos - m.c):Dot(m.n), 0
		if not alt then sm.n, sm.on = 0, false end
		for i = 1, maxn do
			t += dt
			local nv
			if t <= hold then
				if hv then
					local need = (hv - vel) / dt + gv
					nv = vel + (Vector3.new(
						math.clamp(need.X, -cap.X, cap.X),
						math.clamp(need.Y, -cap.Y, cap.Y),
						math.clamp(need.Z, -cap.Z, cap.Z)
					) - gv) * dt
				else
					local vy = vel.Y
					if fl.ay > 0 and vy < capy then
						vy = math.min(vy + fl.ay * dt, capy)
					elseif fl.ay < 0 then
						vy += fl.ay * dt
					end
					nv = Vector3.new(vel.X, vy, vel.Z)
				end
			else
				local acc = -gv
				if lat ~= 0 then
					local side = vel:Cross(up)
					if side.Magnitude > 1e-3 then acc += side.Unit * lat end
					local drop = fade * dt
					lat = math.abs(lat) <= drop and 0 or lat - drop * math.sign(lat)
				end
				nv = vel + acc * dt
				if pos.Y <= floor + 0.05 then
					local h = math.sqrt(nv.X * nv.X + nv.Z * nv.Z)
					if h > 1e-3 then
						local f = math.max(h - (h > 24 and 31 or math.min(0.8 * h, 12)) * dt, 0) / h
						nv = Vector3.new(nv.X * f, nv.Y, nv.Z * f)
					end
				else
					nv = Vector3.new(nv.X * drag, nv.Y, nv.Z * drag)
				end
			end
			pos += (vel + nv) * (dt / 2)
			vel = nv
			if pos.Y < floor and vel.Y < 0 then
				local vy, f = -vel.Y * 0.61, math.max(1 + 0.009 * vel.Y, 0)
				pos = Vector3.new(pos.X, floor, pos.Z)
				vel = vy < 2 and Vector3.new(vel.X, 0, vel.Z) or Vector3.new(vel.X * f, vy, vel.Z * f)
			end
			if alt then
				qy[i] = pos.Y
				if i >= alt then return end
				continue
			end
			sm.n = i
			pt[i], px[i], py[i], pz[i] = t, pos.X, pos.Y, pos.Z
			if m then
				local d1 = (pos - m.c):Dot(m.n)
				if d0 < 0 and d1 >= 0 then
					local wide, high = bv and 0.6 or 0.8, bv and 0.3 or 0.5
					sm.on = math.abs((pos - m.c):Dot(m.r)) <= m.hw + wide and pos.Y <= m.top + high
					return
				end
				d0 = d1
			end
		end
	end

	local function line(b, m)
		local v = b.AssemblyLinearVelocity
		local vin = v:Dot(m.n)
		if vin >= 0.5 * (v * flat).Magnitude then return true end
		local off = b.Position - m.c
		return math.abs(off:Dot(m.r) - v:Dot(m.r) * off:Dot(m.n) / vin) <= m.hw + 0.8
	end

	local function yj(t) return math.max(k.jv * t - k.jg * t * t, 0) end

	local function fit(h, lo, hi) return math.min(h - lo, hi - h, st.h2 - lo, hi - st.h2) end

	local function body(r, tau)
		for i = 4, #pose, 3 do
			if tau <= pose[i] then
				local a = math.max(tau - pose[i - 3], 0) / (pose[i] - pose[i - 3])
				return r + pose[i - 2] + (pose[i + 1] - pose[i - 2]) * a, r + pose[i - 1] + (pose[i + 2] - pose[i - 1]) * a
			end
		end
		return r + pose[#pose - 1], r + pose[#pose]
	end

	local function low(tau, front)
		local r = k.lowy
		if st.cls and not front then
			local f = math.max(tau - 0.05, 0)
			r = math.max(2.5 - k.jg * f * f, -2)
		elseif st.air then
			r = (front and 0 or -3) + 1.5 * tau
		end
		return body(r, tau)
	end

	local function high(tau, base, tj)
		if st.cls and base > 0 then
			return body(math.max(base + 0.4 + (k.jv - 2 * k.jg * tj + 7.2) * tau - 93.75 * tau * tau, -2), tau)
		end
		if st.cls then
			local f = math.max(tau - 0.07, 0)
			return body(math.max(7.5 - k.jg * f * f, -2), tau)
		end
		if base > 0 then return body(base + k.lift + k.airvy * tau, tau) end
		if st.air then return body(k.airvy * tau, tau) end
		return body(k.highup + k.highvy * tau, tau)
	end

	local function try(btn, n, jump, tau, margin, cost, axis)
		if margin < -0.25 then return end
		local score = math.min(margin, 1) - cost
		if pk.btn and score <= pk.score then return end
		pk.btn, pk.n, pk.jump, pk.tau, pk.score, pk.axis = btn, n, jump, tau, score, axis
	end

	local function jcatch(te, h)
		local most, bt = -math.huge
		for tj = 0.1, 0.5, 0.04 do
			if tj > te then break end
			local y = yj(tj)
			local f = fit(h, y - 0.2, y + 3.9)
			if f > most then most, bt = f, tj end
		end
		if bt then try("High Catch", bt, true, math.max(bt - 0.2, 0), most, 0.4, nil) end
	end

	local function jdive(te, h, n, btn, axis, deep)
		for tj = 0.06, 0.27, 0.03 do
			for e = -k.slide, k.slide + 0.001, k.slide do
				local after = n + e
				if after >= 0 and tj + after <= te and after <= st.spec.dur + 0.05 then
					local lo, hi = high(after, yj(tj), tj)
					try(btn, tj + after, true, tj, math.min(fit(h, lo, hi), deep), 0.45 + 2 * math.abs(e), axis)
				end
			end
		end
	end

	local function opts(te, along, ahead, h)
		pk.btn = nil
		local spec = st.spec
		if math.sqrt(along * along + ahead * ahead) <= k.creach then
			local n = k.startup + k.clead
			if te >= n and te <= 0.5 then
				try("Low Catch", n, false, 0, fit(h, -3.2, 1.2), 0, nil)
				try("High Catch", n, false, 0, fit(h, -0.2, 3.9), 0.02, nil)
			end
			if st.jump and not st.cls and h > 3 then jcatch(te, h) end
		end
		if math.abs(along) <= k.lane and ahead > -1 and ahead <= k.front then
			local n = math.max(ahead - k.mid, 0) / nrm.speed
			if n <= te and n <= nrm.dur then
				local lo, hi = low(n, true)
				try("GK H", n, false, 0, fit(h, lo, hi), 0.12, "look")
			end
		end
		local side = math.abs(along)
		if math.abs(ahead) > k.depth or side < 1 then return end
		local n = spec.lag + math.max(side - k.mid, 0) / spec.speed
		if n > spec.dur then return end
		local left, deep = along < 0, k.depth - math.abs(ahead)
		local axis = left and "left" or "right"
		local lb, hb = left and "GK Z" or "GK C", left and "GK Z2" or "GK C2"
		for e = -k.slide, k.slide + 0.001, k.slide / 2 do
			local tau = n + e
			if tau >= 0 and tau <= te then
				local lo, hi = low(tau)
				try(lb, tau, false, 0, math.min(fit(h, lo, hi), deep), 0.1 + 2 * math.abs(e), axis)
				lo, hi = high(tau, 0)
				try(hb, tau, false, 0, math.min(fit(h, lo, hi), deep), 0.25 + 2 * math.abs(e), axis)
			end
		end
		if st.jump and h > 4 then jdive(te, h, n, hb, axis, deep) end
	end

	local function cut(b, upto)
		local own = owner(b)
		for _, p in plrs:GetPlayers() do
			if p == lp or p == own then continue end
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			if not r then continue end
			local rp = r.Position
			for i = 2, upto - 1, 2 do
				local dx, dz = px[i] - rp.X, pz[i] - rp.Z
				if dx * dx + dz * dz <= 12.25 then
					local dy = py[i] - rp.Y
					if dy >= -2.5 and dy <= 7 then return true end
				end
			end
		end
		return false
	end

	-- Varredura de toque nos membros (usada pelo catch).
	local function touchSweep(reach)
		local b = near()
		if not (b and b.Parent and hrp) then return end
		if (b.Position - hrp.Position).Magnitude > reach then return end
		for _, p in lmb do
			if p and p.Parent then
				firetouchinterest(p, b, 0)
				firetouchinterest(p, b, 1)
			end
		end
	end

	local function go(btn, jump, tau, axis)
		busy = os.clock() + 0.9 + tau
		task.spawn(function()
			if jump and hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
			if tau > 0 then
				local t0 = os.clock()
				repeat rs.Heartbeat:Wait() until os.clock() - t0 >= tau - 1 / 120
			end
			local r = hrp
			if not (r and hum and md.g.dive) or held() then return end
			local seen = {}
			for _, o in r:GetChildren() do
				if o:IsA("BodyVelocity") then seen[o] = true end
			end
			local t = tm()
			if axis and md.g.catch and t then
				t.CatchTheBall()
				task.delay(0.25, t.CatchTheBall)
				task.delay(0.5, t.CatchTheBall)
			end
			press(btn)
			if not axis then return end
			for _ = 1, 4 do
				for _, o in r:GetChildren() do
					if o:IsA("BodyVelocity") and not seen[o] then return end
				end
				rs.Heartbeat:Wait()
			end
			busy = os.clock() + 0.15
		end)
	end

	local function frame()
		local cf = hrp.CFrame
		local rv, lv = (cf.RightVector * flat).Unit, (cf.LookVector * flat).Unit
		local cgk = rep:FindFirstChild("ClassicGK")
		local grounded = hum.FloorMaterial ~= Enum.Material.Air
		st.rx, st.rz, st.lx, st.lz = rv.X, rv.Z, lv.X, lv.Z
		st.cls = cgk ~= nil and cgk.Value
		st.spec, st.air = st.cls and cls or nrm, not grounded
		st.jump = grounded and hum.JumpPower >= 30
		return grounded or jumping()
	end

	local function threat(m, now)
		local hit, be
		for o in bls do
			local v = o.AssemblyLinearVelocity
			if not o.Parent or v.Magnitude < 1 then continue end
			track(o, now)
			local into = v:Dot(m.n)
			if into < 6 then continue end
			local d = -(o.Position - m.c):Dot(m.n)
			if d < -1 or d > 110 then continue end
			local eta = d / into
			if eta > 1.7 or (be and eta >= be) or not isb(o) or owner(o) == lp then continue end
			hit, be = o, eta
		end
		return hit
	end

	local function effort(r0, gap)
		local bsh, bw, bi = 6, 0
		local spec = st.spec
		for i = 1, sm.n do
			local te = pt[i]
			if te > spec.dur then continue end
			local fx, fz = px[i] - r0.X, pz[i] - r0.Z
			if math.abs(fx * st.lx + fz * st.lz) > k.depth + 1 then continue end
			local need = math.max(math.abs(fx * st.rx + fz * st.rz) - k.mid, 0)
			local short = math.max(need - spec.speed * (te - spec.lag + k.slide), 0)
			if short < bsh then bi, bsh, bw = i, short, te - spec.lag - need / spec.speed end
		end
		if not bi or bsh <= 0 and bw > gap then return end
		local left = (px[bi] - r0.X) * st.rx + (pz[bi] - r0.Z) * st.rz < 0
		local _, hi = low(pt[bi])
		local lowb = py[bi] - r0.Y <= hi
		go(left and (lowb and "GK Z" or "GK Z2") or (lowb and "GK C" or "GK C2"), false, 0, left and "left" or "right")
	end

	function gk.dive(now)
		local gap = math.clamp(now - last, 1 / 240, 0.05)
		last = now
		if now < busy or held() or hum.Health <= 0 then
			info.state, info.btn = "ocupado", nil
			return
		end
		if not keeper() then
			info.state, info.btn = "sem GK", nil
			return
		end
		local m = gl.own(hrp.Position)
		if not m then
			info.state, info.btn = "sem gol detectado", nil
			return
		end
		local b = threat(m, now)
		if not b then
			info.state, info.btn = "sem ameaça", nil
			return
		end
		local t = tm()
		if not t or t.GetUsing() or not frame() then
			info.state, info.btn = "ocupado (tool)", nil
			return
		end
		local s, floor = trk[b], m.floor + 1.25
		sim(b, s, now, floor, m, 110)
		if not sm.on or fl.unsure or fl.guess and not line(b, m) then
			info.state, info.btn = "bola fora do alvo", nil
			return
		end
		local alt = not fl.bv and fl.hold > 0 and fl.ay > 0
		if alt then sim(b, s, now, floor, m, 110, sm.n) end
		local r0 = hrp.Position
		local top, first = -math.huge
		bs.btn = nil
		for i = 1, sm.n do
			local te = pt[i]
			local fx, fz = px[i] - r0.X, pz[i] - r0.Z
			local h = py[i] - r0.Y
			st.h2 = alt and qy[i] - r0.Y or h
			opts(te, fx * st.rx + fz * st.rz, fx * st.lx + fz * st.lz, h)
			if pk.btn then
				first = first or te
				local score = pk.score - 0.5 * (te - first)
				if score > top then
					top = score
					bs.btn, bs.n, bs.jump, bs.tau, bs.axis, bs.te, bs.i = pk.btn, pk.n, pk.jump, pk.tau, pk.axis, te, i
				end
			end
		end
		if not bs.btn then
			info.state, info.btn = "reposicionando", nil
			return effort(r0, gap)
		end
		if bs.te - bs.n > gap or cut(b, bs.i) then
			info.state, info.btn = "cortado (companheiro no caminho)", nil
			return
		end
		info.state, info.btn, info.eta = "agindo", bs.btn, bs.te
		go(bs.btn, bs.jump, bs.tau, bs.axis)
	end

	function gk.info() return info end

	-- auto catch
	local function posed()
		local torso = chr and chr:FindFirstChild("Torso")
		if not torso then return false end
		for _, w in torso:GetChildren() do
			if w:IsA("Weld") and w.Part1 and string.find(w.Part1.Name, "Arm", 1, true) then return true end
		end
		return false
	end

	local function grab(b, t0)
		repeat rs.Heartbeat:Wait() until posed() or os.clock() - t0 > 0.12
		while os.clock() - t0 < 0.55 and posed() and not held() and b.Parent and hrp do
			if (b.Position - hrp.Position).Magnitude <= md.g.cr then
				for _, p in lmb do
					firetouchinterest(p, b, 0)
					firetouchinterest(p, b, 1)
				end
			end
			rs.Heartbeat:Wait()
		end
		cbusy = false
	end

	function gk.catch(now, b)
		if cbusy or not (b and md.g.cr) or now < free or now < busy or held() then return end
		local off, v = b.Position - hrp.Position, b.AssemblyLinearVelocity
		local d = off.Magnitude
		if d > md.g.cr or v:Dot(off) > 4 * d or owner(b) == lp and v.Magnitude > 2 or not keeper() then return end
		local t = tm()
		if not t or t.GetUsing() or lp:FindFirstChild("handsOnCooldown") then return end
		cbusy = true
		rch.lend(b, now + 0.6, md.g.cr)
		press(off.Y >= 0 and "High Catch" or "Low Catch")
		task.spawn(grab, b, now)
	end

	function gk.settle()
		local t = tm()
		local b = t and t.getHeldBall()
		if not b then return end
		local dl = os.clock() + 0.6
		task.spawn(function()
			repeat
				for _, c in b:GetChildren() do
					if mvs[c.ClassName] or c.Name == "Curve" then c:Destroy() end
				end
				if hrp and hum then
					local v = hrp.AssemblyLinearVelocity
					if (v * flat).Magnitude > hum.WalkSpeed + 10 then
						t.DestroyBodyMovers()
						hrp.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0)
					end
				end
				rs.Heartbeat:Wait()
			until os.clock() > dl or not b.Parent
		end)
	end

	function gk.free() free = os.clock() + 1.2 end

	-- sem bloqueio de câmera: gk.stop só existe pra manter a mesma interface do vea.
	function gk.stop() end

	-- Calibração exposta pra UI (a fonte avisa: se o jogo mudar física/timing, precisa recalibrar).
	gk.k = k
	gk.path = function(b, now, floor, m, n)
		sim(b, track(b, now), now, floor, m, n)
		return sm.n, sm.on, pt, px, py, pz
	end
end

loading.progress("Calibrando o goleiro…", 0.78)

-- Vincula o personagem (HumanoidRootPart/Humanoid/membros) toda vez que respawna.
do
	local r6 = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
	local r15 = {
		"Head", "UpperTorso", "LowerTorso",
		"RightUpperArm", "RightLowerArm", "RightHand",
		"LeftUpperArm", "LeftLowerArm", "LeftHand",
		"RightUpperLeg", "RightLowerLeg", "RightFoot",
		"LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
	}

	local function bind(c)
		c = c or lp.Character
		if not c then return end
		chr, hrp, hum = c, nil, nil
		table.clear(lmb)
		for _, x in arm do x:Disconnect() end
		table.clear(arm)
		local h, r = c:WaitForChild("Humanoid"), c:WaitForChild("HumanoidRootPart")
		local names = h.RigType == Enum.HumanoidRigType.R15 and r15 or r6
		for _, n in names do
			local p = c:WaitForChild(n, 3)
			if p then lmb[#lmb + 1] = p end
		end
		if chr ~= c then return end
		hum, hrp = h, r
		rch.bind()
		task.spawn(function()
			task.wait(0.2) -- dá tempo do avatar padrão carregar antes de sobrescrever.
			morph.reapply()
			aura.reapply()
		end)
		local ra = rightHand(c)
		if not ra then return end
		arm[1] = ra.ChildAdded:Connect(function(o) if o.Name == "handsOn" and (md.g.dive or md.g.catch) then gk.settle() end end)
		arm[2] = ra.ChildRemoved:Connect(function(o) if o.Name == "handsOn" then gk.free() end end)
	end

	if lp.Character then task.spawn(bind, lp.Character) end
	cons[#cons + 1] = lp.CharacterAdded:Connect(bind)
end

loading.progress("Vinculando personagem…", 0.88)

-- Morph local: copia a aparência (roupa, corpo, cabeça, acessórios) de outro jogador
-- pro SEU personagem usando HumanoidDescription — só client-side, os outros te veem normal.
-- Fica salvo e se reaplica sozinho toda vez que o personagem der respawn (reset).
do
	local targetName = ""
	local activeDesc, active = nil, false

	-- ApplyDescription é travado pra rodar só no servidor — monta a aparência na unha
	-- (modelo temporário + copia cor/roupa/rosto/acessório + weld manual), igual o vea/Broken fazem.
	local function wipeAppearance(c)
		for _, inst in c:GetChildren() do
			if inst:IsA("Accessory") or inst:IsA("Clothing") or inst:IsA("ShirtGraphic")
				or inst:IsA("BodyColors") or inst:IsA("CharacterMesh") then
				inst:Destroy()
			end
		end
		local head = c:FindFirstChild("Head")
		if head then
			local decal = head:FindFirstChildOfClass("Decal")
			if decal then decal:Destroy() end
			local mesh = head:FindFirstChildOfClass("SpecialMesh")
			if mesh then mesh:Destroy() end
		end
	end

	local function copyLimbColors(model, c)
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				local cp = c:FindFirstChild(part.Name)
				if cp and cp:IsA("BasePart") then cp.Color = part.Color end
			end
		end
	end

	local function copyHead(model, c)
		local srcHead, dstHead = model:FindFirstChild("Head"), c:FindFirstChild("Head")
		if not (srcHead and dstHead) then return end
		local decal = srcHead:FindFirstChildOfClass("Decal")
		if decal then decal:Clone().Parent = dstHead end
		local mesh = srcHead:FindFirstChildOfClass("SpecialMesh")
		if mesh then mesh:Clone().Parent = dstHead end
	end

	local function copyClothingAndColors(model, c)
		for _, inst in model:GetChildren() do
			if inst:IsA("Clothing") or inst:IsA("ShirtGraphic") or inst:IsA("BodyColors") or inst:IsA("CharacterMesh") then
				inst:Clone().Parent = c
			end
		end
	end

	local function weldAccessory(acc, c)
		local handle = acc:FindFirstChild("Handle")
		if not (handle and handle:IsA("BasePart")) then return end
		local att = handle:FindFirstChildOfClass("Attachment")
		if not att then return end
		local target = c:FindFirstChild(att.Name, true)
		if not (target and target:IsA("Attachment") and target.Parent) then return end

		handle.CFrame = target.WorldCFrame
		local weld = Instance.new("Weld")
		weld.Name = "AccessoryWeld"
		weld.Part0 = handle
		weld.Part1 = target.Parent
		weld.C0 = att.CFrame
		weld.C1 = target.CFrame
		weld.Parent = handle
		acc.Parent = c
	end

	local function copyAccessories(model, c)
		for _, inst in model:GetChildren() do
			if inst:IsA("Accessory") then weldAccessory(inst:Clone(), c) end
		end
	end

	local function applyDesc(desc)
		if not (hum and chr) or not desc then return false end
		local rigType = hum.RigType or Enum.HumanoidRigType.R6
		local ok, model = pcall(function() return plrs:CreateHumanoidModelFromDescription(desc, rigType) end)
		if not ok or not model then
			warn("Morph: falha ao gerar o modelo da aparência (" .. tostring(model) .. ")")
			return false
		end

		wipeAppearance(chr)
		copyLimbColors(model, chr)
		copyHead(model, chr)
		copyClothingAndColors(model, chr)
		copyAccessories(model, chr)
		model:Destroy()
		return true
	end

	function morph.setName(v) targetName = v or "" end
	function morph.current() return targetName end

	function morph.apply(name)
		name = name and name ~= "" and name or targetName
		if not name or name == "" then return warn("Morph: digite um nome de usuário.") end
		if not hum then return warn("Morph: seu personagem ainda não carregou.") end

		local ok, userId = pcall(function() return plrs:GetUserIdFromNameAsync(name) end)
		if not ok or not userId then return warn("Morph: usuário \"" .. name .. "\" não encontrado.") end

		local ok2, desc = pcall(function() return plrs:GetHumanoidDescriptionFromUserId(userId) end)
		if not ok2 or not desc then return warn("Morph: não consegui pegar a aparência desse usuário.") end

		if applyDesc(desc) then
			activeDesc, active = desc, true
		end
	end

	function morph.reset()
		active, activeDesc = false, nil
		if not hum then return end
		local ok, desc = pcall(function() return plrs:GetHumanoidDescriptionFromUserId(lp.UserId) end)
		if ok and desc then applyDesc(desc) end
	end

	-- Chamado pelo bind() do personagem a cada respawn; não faz nada se não há morph ativo.
	function morph.reapply()
		if active and activeDesc then applyDesc(activeDesc) end
	end
end

-- Visuals: aura de asset (cosmético, client-side, só o seu personagem). Ancora na
-- HumanoidRootPart, que existe em R6 e R15, então funciona nos dois.
do
	local ASSET_IDS = {
		"97658130917593", "134645216613107", "139300897520961", "132069507632161",
		"81755778619404", "80694081850877", "119913533725648", "73754563740680",
	}
	local cache, objs, effects = {}, {}, {}

	local function track(o)
		objs[#objs + 1] = o
		return o
	end

	local function loadAsset(idx)
		local c = cache[idx]
		if c ~= nil then return c or nil end
		local ok, res = pcall(game.GetObjects, game, "rbxassetid://" .. ASSET_IDS[idx])
		if ok and type(res) == "table" and res[1] then
			cache[idx] = res[1]
			return res[1]
		end
		cache[idx] = false
		return nil
	end

	local function scaleSeq(seq, f)
		local kp = {}
		for _, pt in ipairs(seq.Keypoints) do
			kp[#kp + 1] = NumberSequenceKeypoint.new(pt.Time, pt.Value * f, pt.Envelope)
		end
		return NumberSequence.new(kp)
	end

	local function clearAura()
		for _, o in ipairs(objs) do pcall(function() o:Destroy() end) end
		objs, effects = {}, {}
	end

	-- Junta o próprio `model` (caso o asset seja uma Part solta, não um Model)
	-- com todos os seus descendentes que são BaseParts.
	local function collectParts(model)
		local parts = {}
		if model:IsA("BasePart") then parts[#parts + 1] = model end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then parts[#parts + 1] = d end
		end
		return parts
	end

	-- Referência pra calcular offset relativo: HumanoidRootPart por nome (se o
	-- asset for um rig próprio), senão GetPivot (bounding box do model).
	local function findRefCFrame(model, parts)
		local hit = model:FindFirstChild("HumanoidRootPart", true)
		if hit and hit:IsA("BasePart") then return hit.CFrame end
		if model:IsA("Model") then
			local ok, cf = pcall(model.GetPivot, model)
			if ok and cf then return cf end
		end
		if parts[1] then return parts[1].CFrame end
		return nil
	end

	-- Dump de debug: nome + offset de cada peça, pra diagnosticar asset por asset
	-- sem precisar adivinhar (printa uma vez por troca de aura).
	local function dumpParts(idx, refCF, parts)
		local ok, lines = pcall(function()
			local out = { "[aura debug] asset " .. tostring(idx) .. ":" }
			for _, p in ipairs(parts) do
				local o = refCF:ToObjectSpace(p.CFrame)
				local pos = o.Position
				out[#out + 1] = string.format(
					"  %s  pos=(%.1f, %.1f, %.1f)",
					p.Name, pos.X, pos.Y, pos.Z
				)
			end
			return table.concat(out, "\n")
		end)
		if ok then print(lines) end
	end

	-- Alguns assets vêm como um "mini rig" (peças nomeadas Head/UpperTorso/
	-- LeftUpperArm/etc, estilo R15) feito pra grudar em cima dos membros reais
	-- do personagem, não pra ficar offset da raiz - por isso tentamos casar pelo
	-- nome primeiro (com fallback R15 -> R6) antes de usar o offset genérico.
	local R15_TO_R6 = {
		UpperTorso = "Torso", LowerTorso = "Torso",
		LeftUpperArm = "Left Arm", LeftLowerArm = "Left Arm", LeftHand = "Left Arm",
		RightUpperArm = "Right Arm", RightLowerArm = "Right Arm", RightHand = "Right Arm",
		LeftUpperLeg = "Left Leg", LeftLowerLeg = "Left Leg", LeftFoot = "Left Leg",
		RightUpperLeg = "Right Leg", RightLowerLeg = "Right Leg", RightFoot = "Right Leg",
	}

	local function findBodyMatch(c, name)
		if name == "HumanoidRootPart" then return nil end
		local hit = c:FindFirstChild(name)
		if hit and hit:IsA("BasePart") then return hit end
		local alias = R15_TO_R6[name]
		if alias then
			hit = c:FindFirstChild(alias)
			if hit and hit:IsA("BasePart") then return hit end
		end
		return nil
	end

	-- Preserva a posição relativa original de cada peça do asset (asas, halo,
	-- rastro, etc.) em vez de jogar tudo num único ponto da HumanoidRootPart.
	local function attach(c)
		clearAura()
		if md.aura.asset == 0 then return end
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local template = loadAsset(md.aura.asset)
		if not template then return end

		local ok, err = pcall(function()
			local model = template:Clone()
			local parts = collectParts(model)
			if #parts == 0 then
				model:Destroy()
				return
			end
			local refCF = findRefCFrame(model, parts)
			if not refCF then
				model:Destroy()
				return
			end
			dumpParts(md.aura.asset, refCF, parts)

			local folder = track(Instance.new("Model"))
			folder.Name = "AuraVisual"
			folder.Parent = c

			local k = md.aura.force / 100
			for _, p in ipairs(parts) do
				-- Cada peça é independente: se uma falhar, as outras continuam.
				pcall(function()
					local target = findBodyMatch(c, p.Name)

					p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
					p.CastShadow = false
					p.Anchored = false

					local w = track(Instance.new("WeldConstraint"))
					if target then
						-- Peça com nome de membro (Head/UpperTorso/etc): gruda em cima do
						-- membro real correspondente, seguindo a animação dele.
						p.CFrame = target.CFrame
						w.Part0, w.Part1 = target, p
					else
						-- Peça decorativa (asa, halo, rastro): offset fixo da raiz.
						local offset = refCF:ToObjectSpace(p.CFrame)
						p.CFrame = root.CFrame * offset
						w.Part0, w.Part1 = root, p
					end
					p.Parent = folder
					track(p)
					w.Parent = p

					-- GetDescendants pega também emissores dentro de Attachments.
					for _, e in ipairs(p:GetDescendants()) do
						if e:IsA("ParticleEmitter") then
							pcall(function()
								e.Rate = e.Rate * k
								e.Size = scaleSeq(e.Size, k)
							end)
							effects[#effects + 1] = e
						elseif e:IsA("PointLight") then
							pcall(function() e.Brightness = e.Brightness * k end)
							effects[#effects + 1] = e
						end
					end
				end)
			end
			model:Destroy()
		end)
		if not ok then warn("aura attach falhou: " .. tostring(err)) end
	end

	-- Chamado pelo bind() do personagem a cada respawn.
	function aura.reapply()
		if chr then attach(chr) end
	end

	function aura.set(idx)
		md.aura.asset = idx
		if chr then attach(chr) end
	end

	function aura.off()
		md.aura.asset = 0
		clearAura()
	end

	cons[#cons + 1] = rs.RenderStepped:Connect(function()
		if not md.aura.tint then return end
		local t = os.clock() * 0.2 % 1
		local c0 = Color3.fromHSV(t, 0.6, 1)
		local c1 = Color3.fromHSV((t + 0.3) % 1, 0.6, 1)
		for i = #effects, 1, -1 do
			local e = effects[i]
			if e.Parent then
				if e:IsA("PointLight") then e.Color = c0 else e.Color = ColorSequence.new(c0, c1) end
			else
				table.remove(effects, i)
			end
		end
	end)
end

-- Feedback visual: status do goleiro + previsão de trajetória da bola.
local showStatus, showPredict = false, false

local statusText = Drawing.new("Text")
statusText.Size = 15
statusText.Center = true
statusText.Outline = true
statusText.Color = Color3.fromRGB(255, 255, 255)
statusText.Visible = false

local landingMarker = Drawing.new("Circle")
landingMarker.Thickness = 2
landingMarker.NumSides = 28
landingMarker.Filled = false
landingMarker.Visible = false

local function hideOverlay()
	statusText.Visible = false
	landingMarker.Visible = false
end

local function updateOverlay()
	if not (showStatus and hrp) then
		statusText.Visible = false
	else
		local i = gk.info()
		local screenPos, onScreen = ws.CurrentCamera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3.2, 0))
		if onScreen then
			statusText.Position = Vector2.new(screenPos.X, screenPos.Y)
			statusText.Text = "GK: " .. i.state .. (i.btn and (" -> " .. i.btn) or "")
			statusText.Color = i.btn and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(255, 255, 255)
			statusText.Visible = true
		else
			statusText.Visible = false
		end
	end

	if not (showPredict and hrp and md.g.dive) then
		landingMarker.Visible = false
		return
	end
	local m = gl.own(hrp.Position)
	local ball = near()
	if not (m and ball) then
		landingMarker.Visible = false
		return
	end
	local n, on, _, px, py, pz = gk.path(ball, os.clock(), m.floor + 1.25, m, 110)
	if n == 0 then
		landingMarker.Visible = false
		return
	end
	local point = Vector3.new(px[n], py[n], pz[n])
	local screenPos, onScreen = ws.CurrentCamera:WorldToViewportPoint(point)
	if onScreen then
		landingMarker.Position = Vector2.new(screenPos.X, screenPos.Y)
		landingMarker.Color = on and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(255, 80, 80)
		landingMarker.Radius = on and 20 or 14
		landingMarker.Visible = true
	else
		landingMarker.Visible = false
	end
end

-- ============================================================
-- Recursos extras (portados do VEA). Cada bloco fica parado
-- enquanto o toggle correspondente estiver desligado.
-- ============================================================

-- Auto Leg: troca a perna/pé da skill conforme o lado da bola.
local leg = {}
do
	local fn, slot
	local function using(t)
		if fn ~= t.SetUsing then
			fn, slot = t.SetUsing, nil
			for i, v in debug.getupvalues(fn) do
				if type(v) == "boolean" then slot = i end
			end
		end
		if slot then return debug.getupvalue(fn, slot) end
		return t.GetUsing()
	end

	function leg.step(b)
		local t = tm()
		if not (t and b and hrp) or using(t) then return end
		local d = (b.Position - hrp.Position):Dot(hrp.CFrame.RightVector)
		local f = d > 0 and "R" or "L"
		if math.abs(d) < 0.1 or t.check() == f then return end
		t.Set(f)
		local st, il = start()
		local a, c = st and st:FindFirstChild("Foot"), il and il:FindFirstChild("Foot")
		if a then a.Text = f end
		if c then c.Text = f end
	end
end
-- Ball Predict (VEA): trajetória da bola em 3D (partes neon).
local prd = {}
do
	local rp, tris, hex, pts = RaycastParams.new(), {}, {}, {}
	local bulkp, bulkc, sig, rim = {}, {}, { n = -1 }, {}
	local at, last = 0, 1
	local fold, con
	local lv, spot, shown
	rp.FilterType, rp.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	for q = 1, 6 do rim[q] = Vector3.new(math.cos(q * math.pi / 3), 0, math.sin(q * math.pi / 3)) end

	local function piece(pool, i)
		local p = pool[i]
		if p then return p end
		p = Instance.new("Part")
		p.Name, p.Material, p.Transparency = rnd(), Enum.Material.Neon, 1
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Parent = fold
		pool[i], sig.dirty = p, true
		return p
	end

	local function put(p, a, b) bulkp[#bulkp + 1], bulkc[#bulkc + 1] = p, CFrame.lookAt((a + b) / 2, b) end

	local function hide()
		if not shown then return end
		shown, spot, sig.n = false, nil, -1
		for _, p in tris do p.Transparency = 1 end
		for _, p in hex do p.Transparency = 1 end
	end

	local function trace(b, now)
		rp.FilterDescendantsInstances = { fold, b, ws:FindFirstChild("WorkspaceCharacters"), chr }
		local hit = ws:Raycast(b.Position, Vector3.new(0, -60, 0), rp)
		local floor = (hit and hit.Position.Y or b.Position.Y - 1.25) + 1.25
		local n, _, _, px, py, pz = gk.path(b, now, floor, nil, 150)
		local c = 1
		pts[1] = b.Position
		for i = 2, n, 2 do
			local p = Vector3.new(px[i], py[i], pz[i])
			local w = ws:Raycast(pts[c], p - pts[c], rp)
			c += 1
			pts[c] = w and w.Normal.Y < 0.6 and w.Position or p
			if pts[c] ~= p or py[i] <= floor + 0.05 and py[i - 1] > floor + 0.05 then break end
		end
		for i = c + 1, #pts do pts[i] = nil end
		return c
	end

	local function tri(n, p, dir, side, r, sz, col, tr, set)
		local a, b, c = p + dir * r, p + (side * 0.866 - dir * 0.5) * r, p - (side * 0.866 + dir * 0.5) * r
		local e1, e2, e3 = piece(tris, n * 3 - 2), piece(tris, n * 3 - 1), piece(tris, n * 3)
		if set then
			e1.Size, e2.Size, e3.Size = sz, sz, sz
			e1.Color, e2.Color, e3.Color = col, col, col
			e1.Transparency, e2.Transparency, e3.Transparency = tr, tr, tr
		end
		put(e1, a, b)
		put(e2, b, c)
		put(e3, c, a)
	end

	local function ground(spin, r, col, set)
		local sz = Vector3.new(0.12, 0.06, r)
		for q = 1, 6 do
			local p = piece(hex, q)
			p.Size = sz
			if set then p.Color, p.Transparency = col, 0.1 end
			put(p, spin * (rim[q] * r), spin * (rim[q % 6 + 1] * r))
		end
	end

	local function draw(first, land)
		shown = true
		local eye, col = ws.CurrentCamera.CFrame.Position, md.v.c
		local total = 0
		for i = first + 1, land do total += (pts[i] - pts[i - 1]).Magnitude end
		local gap = math.max(2.6, total / 24)
		local size = math.floor(math.min(gap / 2.6, 2.5) * 20 + 0.5) / 20
		local w = 0.13 * math.min(size, 1.8)
		local fresh = sig.dirty or sig.n < 0 or sig.size ~= size or sig.col ~= col
		table.clear(bulkp)
		table.clear(bulkc)
		local n, acc, want = 0, 0, gap - (os.clock() * 7 * size) % gap
		for i = first + 1, land do
			local seg = pts[i] - pts[i - 1]
			local len = seg.Magnitude
			while len > 0 and acc + len >= want and n < 24 do
				n += 1
				local p, dir = pts[i - 1] + seg * ((want - acc) / len), seg.Unit
				local side, k = dir:Cross(eye - p), n / 24
				local r = 0.43 * size * (1 - 0.45 * k)
				side = side.Magnitude > 1e-3 and side.Unit or up
				tri(n, p, dir, side, r, Vector3.new(w, w, r * 1.732), col, 0.05 + 0.65 * k, fresh or n > sig.n)
				want += gap
			end
			acc += len
		end
		if fresh or n < sig.n then for i = n * 3 + 1, #tris do tris[i].Transparency = 1 end end
		local g = pts[land] - Vector3.new(0, 1.2, 0)
		spot = spot and spot:Lerp(g, 0.35) or g
		ground(CFrame.new(spot) * CFrame.Angles(0, os.clock() * 0.6, 0), 1.86 + math.sin(os.clock() * 5) * 0.14, col, fresh)
		ws:BulkMoveTo(bulkp, bulkc, Enum.BulkMoveMode.FireCFrameChanged)
		sig.size, sig.col, sig.n, sig.dirty = size, col, n, false
	end

	local function frame()
		local b, now = near(), os.clock()
		local v = b and b.AssemblyLinearVelocity
		if not v or v.Magnitude < 3 or held() then return hide() end
		if now - at >= 0.1 or (v - lv).Magnitude > 8 then at, lv, last = now, v, trace(b, now) end
		local first = math.max(1, math.min(1 + math.floor((now - at) * 30), last - 1))
		pts[first] = b.Position
		draw(first, last)
	end

	function prd.sync()
		if md.v.on and not con then
			fold = Instance.new("Folder")
			fold.Name, fold.Parent = rnd(), ws.CurrentCamera
			con = rs.PreRender:Connect(function() xpcall(frame, oops) end)
		elseif not md.v.on and con then
			con:Disconnect()
			fold:Destroy()
			con, fold, shown = nil, nil, false
			table.clear(tris)
			table.clear(hex)
		end
	end
end

-- Auto Follow: anda em direção à bola quando você não está andando (client-side, só o seu personagem).
local fol = {}
do
	local tag, bound, ctl = rnd(), false
	local driving, lastDir = false, Vector3.zero
	local jg, jr, jk, k1, k2, jd
	local vx, vy, fa, mt = 0, 0, 0, 0
	local jc = {}
	local jt = { 0.38, 0.5, 0.58, 0.66, 0.74, 0.83, 0.92 }

	local function travel(s, t)
		local d = 0
		if s > 24 then
			local t1 = math.min(t, (s - 24) / 31)
			d, s, t = s * t1 - 15.5 * t1 * t1, s - 31 * t1, t - t1
		end
		local t2 = math.min(t, s / 12)
		return d + s * t2 - 6 * t2 * t2
	end

	-- Modo legit: usa o Controls real do jogo (mesma via que um toque/tecla usaria), não teleporte nem remoto.
	local function drive(d)
		if md.f.legit and ctl and ctl.Move then
			local ok = pcall(function() ctl:Move(d, false) end)
			if ok then return end
		end
		hum:Move(d, false)
	end

	local function release()
		if driving then
			pcall(function()
				if md.f.legit and ctl and ctl.Move then ctl:Move(Vector3.zero, false) end
				if hum then hum:Move(Vector3.zero, false) end
			end)
		end
		driving, lastDir = false, Vector3.zero
	end

	local function joyBuild()
		if jg and jg.Parent then return end
		local cm = ws.CurrentCamera
		local H = cm.ViewportSize.Y > 1 and cm.ViewportSize.Y or 360
		local kd = math.floor(H * 0.114)
		local th = math.max(1, math.floor(kd * 0.024 + 0.5))
		local ig = math.floor(kd * 0.07)
		jc.H, jc.kd = H, kd
		jc.dd = math.max(4, math.floor(H * 0.023 + 0.5))
		jc.d0, jc.sp, jc.ro = H * 0.0778, H * 0.0375, H * 0.036
		jc.lo, jc.hi = H * 0.125, H * 0.64
		vx, vy, fa = 0, 0, 0
		jg = Instance.new("ScreenGui")
		jg.Name, jg.ResetOnSpawn, jg.IgnoreGuiInset, jg.DisplayOrder = rnd(), false, true, 987
		jg.Parent = hui
		jr = Instance.new("Frame", jg)
		jr.AnchorPoint, jr.Position, jr.Size, jr.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.1875, 0.764), UDim2.fromOffset(0, 0), 1
		jd = {}
		for i = 1, 7 do
			local p = Instance.new("Frame", jr)
			p.AnchorPoint, p.BackgroundColor3, p.BorderSizePixel, p.ZIndex, p.Visible = Vector2.new(0.5, 0.5), Color3.new(1, 1, 1), 0, 2, false
			Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
			jd[i] = p
		end
		jk = Instance.new("Frame", jr)
		jk.AnchorPoint, jk.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(kd, kd)
		jk.BackgroundColor3, jk.BorderSizePixel, jk.ZIndex, jk.Visible = Color3.new(0, 0, 0), 0, 3, false
		Instance.new("UICorner", jk).CornerRadius = UDim.new(1, 0)
		k1 = Instance.new("UIStroke", jk)
		k1.Color, k1.Thickness = Color3.new(0, 0, 0), th
		local kg = Instance.new("Frame", jk)
		kg.AnchorPoint, kg.Position, kg.Size, kg.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -ig, 1, -ig), 1
		Instance.new("UICorner", kg).CornerRadius = UDim.new(1, 0)
		k2 = Instance.new("UIStroke", kg)
		k2.Color, k2.Thickness = Color3.new(1, 1, 1), th
	end

	local function joyHide()
		if jg then jg:Destroy() end
		jg, jr, jk, k1, k2, jd = nil, nil, nil, nil, nil, nil
	end

	local function joySet(d)
		if not (jk and jk.Parent) then return end
		local cm = ws.CurrentCamera
		local show, tx, ty = false, 0, 0
		if d and cm then
			local r, f = cm.CFrame.RightVector * flat, cm.CFrame.LookVector * flat
			if r.Magnitude > 1e-3 and f.Magnitude > 1e-3 then
				local x, y = d:Dot(r.Unit), -d:Dot(f.Unit)
				local m = math.sqrt(x * x + y * y)
				if m > 1e-3 then
					local sx, sy = cm.ViewportSize.X, cm.ViewportSize.Y
					local ox, oy = sx * 0.1875, sy * 0.764
					local ln = math.clamp(d.Magnitude * jc.H * 0.0167, jc.lo, jc.hi)
					local kx = math.clamp(ox + x / m * ln, jc.kd / 2 + 4, sx - jc.kd / 2 - 4)
					local ky = math.clamp(oy + y / m * ln, jc.kd / 2 + 4, sy - jc.kd / 2 - 4)
					tx, ty, show = kx - ox, ky - oy, true
				end
			end
		end
		if show then
			if fa < 0.02 then vx, vy = 0, 0 end
			vx, vy = vx + (tx - vx) * 0.3, vy + (ty - vy) * 0.3
		end
		fa = fa + ((show and 1 or 0) - fa) * 0.25
		local len = math.sqrt(vx * vx + vy * vy)
		if fa < 0.01 or len < 1 then
			jk.Visible = false
			for _, p in jd do p.Visible = false end
			return
		end
		jk.Visible = true
		jk.Position = UDim2.fromOffset(vx, vy)
		jk.BackgroundTransparency = 1 - 0.42 * fa
		k1.Transparency = 1 - 0.4 * fa
		k2.Transparency = 1 - 0.06 * fa
		local ux, uy = vx / len, vy / len
		local av = len - jc.ro
		local s2 = jc.sp
		if jc.sp * 7 < av then s2 = av / 7 end
		for i, p in jd do
			local dw, cd = jc.d0 + s2 * (i - 2), jc.d0 + s2 * (i - 1)
			local ex = math.clamp(1 - (cd - av) / s2, 0, 1)
			if dw < av and ex > 0 then
				local z = math.max(1, math.floor(jc.dd * ex + 0.5))
				p.Size = UDim2.fromOffset(z, z)
				p.Position = UDim2.fromOffset(vx - ux * cd, vy - uy * cd)
				p.BackgroundTransparency = 1 - (1 - jt[i]) * ex * fa
				p.Visible = true
			else
				p.Visible = false
			end
		end
	end

	local function walk()
		if not (hrp and hum and hrp.Parent) or hum.Health <= 0 or held() then
			release()
			joySet(nil)
			return
		end
		if not ctl then
			local ok, c = pcall(function() return require(lp.PlayerScripts.PlayerModule):GetControls() end)
			if ok then ctl = c end
		end
		local mv = Vector3.zero
		if ctl then
			local ok, v = pcall(function() return ctl:GetMoveVector() end)
			if ok and v then mv = v end
		end
		if mv.Magnitude > 0.05 then
			if not (md.f.legit and driving and lastDir.Magnitude > 0 and mv.Unit:Dot(lastDir) > 0.9) then
				mt = os.clock()
			end
		end
		if mv.Magnitude > 0.05 and os.clock() - mt < 0.25 then
			release()
			joySet(nil)
			return
		end
		local b = near()
		if not b then
			release()
			joySet(nil)
			return
		end
		local me, p, v = hrp.Position, b.Position, b.AssemblyLinearVelocity * flat
		local s, q = v.Magnitude, p
		if s > 1 then
			local dir, air = v / s, p.Y > me.Y
			for t = 0.05, 1.5, 0.05 do
				q = p + dir * (air and s * t or travel(s, t))
				if ((q - me) * flat).Magnitude <= hum.WalkSpeed * t then break end
			end
		end
		local d = (q - me) * flat
		if d.Magnitude > 0.5 then
			lastDir = d.Unit
			driving = true
			drive(lastDir)
			joySet(d)
		else
			release()
			joySet(nil)
		end
	end

	function fol.sync()
		if md.f.on and not bound then
			bound = true
			rs:BindToRenderStep(tag, Enum.RenderPriority.Input.Value + 1, walk)
		elseif not md.f.on and bound then
			bound = false
			release()
			rs:UnbindFromRenderStep(tag)
		end
		if md.f.on and md.f.joy ~= false then joyBuild() else joyHide() end
	end

	function fol.stop()
		if bound then
			bound = false
			release()
			rs:UnbindFromRenderStep(tag)
		end
		joyHide()
	end
end

-- Keybind: painel flutuante com toggles (VEA). Entradas são registradas na aba Keybind.
local mpanel = {}
do
	local gui, mainFrame, bodyFrame, listFrame, countBadge, collapseBtn
	local cn, rows = {}, {}
	local collapsed, disabledAll = false, false
	local maxSlots = 12

	local function fullSize()
		local h = math.clamp(42 + math.max(#rows, 1) * 34, 84, 230)
		return UDim2.fromOffset(270, h)
	end

	local function updateBadge()
		if countBadge and countBadge.Parent then
			countBadge.Text = tostring(#rows) .. "/" .. tostring(maxSlots)
		end
		if mainFrame and mainFrame.Parent and not collapsed then
			tw:Create(mainFrame, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = fullSize(),
			}):Play()
		end
	end

	local function ensurePanel()
		if disabledAll then return end
		if gui and gui.Parent and mainFrame and mainFrame.Parent then return end
		table.clear(cn)
		table.clear(rows)
		collapsed = false
		gui = Instance.new("ScreenGui")
		gui.Name = rnd()
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 990
		gui.Parent = hui
		mainFrame = Instance.new("Frame", gui)
		mainFrame.Size = fullSize()
		mainFrame.Position = UDim2.new(0.12, 0, 0.22, 0)
		mainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 26)
		mainFrame.BorderSizePixel = 0
		xcrnr(mainFrame, 12)
		local st = Instance.new("UIStroke", mainFrame)
		st.Color = Color3.fromRGB(45, 49, 58)
		st.Thickness = 1
		local header = Instance.new("Frame", mainFrame)
		header.Size = UDim2.new(1, 0, 0, 34)
		header.BackgroundTransparency = 1
		local kbIcon = Instance.new("TextLabel", header)
		kbIcon.Size = UDim2.fromOffset(22, 22)
		kbIcon.Position = UDim2.fromOffset(10, 6)
		kbIcon.BackgroundTransparency = 1
		kbIcon.Text = "⌨"
		kbIcon.TextSize = 14
		kbIcon.Font = Enum.Font.GothamBold
		kbIcon.TextColor3 = Color3.fromRGB(165, 172, 186)
		local title = Instance.new("TextLabel", header)
		title.Size = UDim2.new(0, 74, 1, 0)
		title.Position = UDim2.fromOffset(34, 0)
		title.BackgroundTransparency = 1
		title.Text = "keybinds"
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextSize = 13
		title.Font = Enum.Font.GothamMedium
		title.TextColor3 = Color3.fromRGB(228, 231, 238)
		countBadge = Instance.new("TextLabel", header)
		countBadge.Size = UDim2.fromOffset(42, 18)
		countBadge.Position = UDim2.fromOffset(106, 8)
		countBadge.BackgroundColor3 = Color3.fromRGB(30, 33, 40)
		countBadge.Text = "0/" .. tostring(maxSlots)
		countBadge.TextSize = 10
		countBadge.Font = Enum.Font.GothamMedium
		countBadge.TextColor3 = Color3.fromRGB(155, 162, 176)
		xcrnr(countBadge, 6)
		local bStroke = Instance.new("UIStroke", countBadge)
		bStroke.Color = Color3.fromRGB(52, 57, 68)
		bStroke.Thickness = 1
		collapseBtn = Instance.new("TextButton", header)
		collapseBtn.Size = UDim2.fromOffset(24, 24)
		collapseBtn.Position = UDim2.new(1, -30, 0.5, -12)
		collapseBtn.BackgroundTransparency = 1
		collapseBtn.Text = "⌄"
		collapseBtn.TextSize = 15
		collapseBtn.Font = Enum.Font.GothamBold
		collapseBtn.TextColor3 = Color3.fromRGB(170, 176, 190)
		collapseBtn.AutoButtonColor = false
		bodyFrame = Instance.new("Frame", mainFrame)
		bodyFrame.Size = UDim2.new(1, 0, 1, -34)
		bodyFrame.Position = UDim2.fromOffset(0, 34)
		bodyFrame.BackgroundTransparency = 1
		bodyFrame.ClipsDescendants = true
		listFrame = Instance.new("ScrollingFrame", bodyFrame)
		listFrame.Size = UDim2.new(1, -20, 1, -8)
		listFrame.Position = UDim2.fromOffset(10, 4)
		listFrame.BackgroundTransparency = 1
		listFrame.BorderSizePixel = 0
		listFrame.ScrollBarThickness = 2
		listFrame.ScrollBarImageColor3 = Color3.fromRGB(70, 76, 88)
		listFrame.CanvasSize = UDim2.fromOffset(0, 0)
		listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
		local layout = Instance.new("UIListLayout", listFrame)
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		cn[#cn + 1] = collapseBtn.MouseButton1Click:Connect(function()
			collapsed = not collapsed
			collapseBtn.Text = collapsed and "›" or "⌄"
			if not collapsed then bodyFrame.Visible = true end
			tw:Create(mainFrame, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = collapsed and UDim2.fromOffset(270, 34) or fullSize(),
			}):Play()
			if collapsed then
				task.delay(0.14, function()
					if collapsed and bodyFrame and bodyFrame.Parent then bodyFrame.Visible = false end
				end)
			end
		end)
		xdrag(cn, mainFrame, header)
		updateBadge()
	end

	local function paintRow(item)
		if not (item.pill and item.pill.Parent and item.knob and item.knob.Parent) then return end
		if item.entry.action then
			item.pill.BackgroundColor3 = Color3.fromRGB(56, 62, 74)
			item.knob.Position = UDim2.new(0.5, -6, 0.5, -6)
			item.knob.BackgroundColor3 = Color3.fromRGB(235, 238, 245)
			return
		end
		local ok, val = pcall(item.entry.get)
		local on = ok and not not val or false
		item.pill.BackgroundColor3 = on and Color3.fromRGB(220, 224, 232) or Color3.fromRGB(52, 56, 65)
		item.knob.BackgroundColor3 = on and Color3.fromRGB(20, 22, 26) or Color3.fromRGB(215, 219, 228)
		item.knob.Position = on and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
	end

	function mpanel.refresh()
		for _, r in ipairs(rows) do
			paintRow(r)
		end
	end

	function mpanel.add(entry)
		if disabledAll then return end
		ensurePanel()
		for _, r in ipairs(rows) do
			if r.entry.name == entry.name then
				paintRow(r)
				return
			end
		end
		if #rows >= maxSlots then return end
		local state = false
		local normalized = {
			name = entry.name,
			get = entry.get or function() return state end,
			set = entry.set or function(v) state = not not v end,
			action = entry.action,
		}
		local row = Instance.new("Frame", listFrame)
		row.Size = UDim2.new(1, 0, 0, 28)
		row.BackgroundTransparency = 1
		row.LayoutOrder = #rows + 1
		local dot = Instance.new("Frame", row)
		dot.Size = UDim2.fromOffset(12, 12)
		dot.Position = UDim2.new(0, 2, 0.5, -6)
		dot.BackgroundTransparency = 1
		local dStroke = Instance.new("UIStroke", dot)
		dStroke.Color = Color3.fromRGB(145, 152, 166)
		dStroke.Thickness = 1.3
		xcrnr(dot, 6)
		local innerDot = Instance.new("Frame", dot)
		innerDot.Size = UDim2.fromOffset(4, 4)
		innerDot.Position = UDim2.new(0.5, -2, 0.5, -2)
		innerDot.BackgroundColor3 = Color3.fromRGB(145, 152, 166)
		innerDot.BorderSizePixel = 0
		xcrnr(innerDot, 2)
		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -76, 1, 0)
		lbl.Position = UDim2.fromOffset(22, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.lower(normalized.name)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextSize = 12
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextColor3 = Color3.fromRGB(205, 210, 220)
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		local pill = Instance.new("TextButton", row)
		pill.Size = UDim2.fromOffset(34, 18)
		pill.Position = UDim2.new(1, -36, 0.5, -9)
		pill.BorderSizePixel = 0
		pill.Text = ""
		pill.AutoButtonColor = false
		xcrnr(pill, 9)
		local knob = Instance.new("Frame", pill)
		knob.Size = UDim2.fromOffset(12, 12)
		knob.BorderSizePixel = 0
		xcrnr(knob, 6)
		local item = { row = row, pill = pill, knob = knob, entry = normalized }
		rows[#rows + 1] = item
		paintRow(item)
		updateBadge()
		cn[#cn + 1] = pill.MouseButton1Click:Connect(function()
			if normalized.action then
				pcall(normalized.action)
			else
				local ok, cur = pcall(normalized.get)
				local nextVal = not (ok and not not cur or false)
				pcall(normalized.set, nextVal)
			end
			mpanel.refresh()
		end)
	end

	function mpanel.setDisabled(on)
		disabledAll = not not on
		if disabledAll then
			for _, r in ipairs(rows) do
				if r.entry and not r.entry.action then
					local ok, cur = pcall(r.entry.get)
					if ok and cur then pcall(r.entry.set, false) end
				end
			end
			for _, c in ipairs(cn) do pcall(function() c:Disconnect() end) end
			table.clear(cn)
			table.clear(rows)
			if gui then gui:Destroy(); gui = nil end
			mainFrame, bodyFrame, listFrame, countBadge, collapseBtn = nil, nil, nil, nil, nil
		else
			ensurePanel()
		end
	end

	function mpanel.destroy()
		for _, c in ipairs(cn) do pcall(function() c:Disconnect() end) end
		table.clear(cn)
		table.clear(rows)
		if gui then gui:Destroy(); gui = nil end
		mainFrame, bodyFrame, listFrame, countBadge, collapseBtn = nil, nil, nil, nil, nil
	end
end

-- Liga/desliga os módulos que têm conexões próprias (usado pelos toggles e pelo kill switch).
local function syncExtra()
	prd.sync()
	fol.sync()
end

-- Loop principal.
local AutoDiveTCS = { running = false, connection = nil }
shared.AutoDiveTCS = AutoDiveTCS

local function step(dt)
	if not (hrp and hum and hrp.Parent) then
		hideOverlay()
		return
	end
	local now, b = os.clock(), near()
	if md.g.dive then gk.dive(now) end
	if md.g.catch then gk.catch(now, b) end
	if md.l.on then leg.step(b) end
	rch.step(now, b)
	rch2.step(now, b)
	updateOverlay()
end

function AutoDiveTCS.start()
	if AutoDiveTCS.running then return end
	AutoDiveTCS.running = true
	AutoDiveTCS.connection = rs.Heartbeat:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok then warn("AutoDiveTCS: " .. tostring(err)) end
	end)
end

function AutoDiveTCS.stop()
	AutoDiveTCS.running = false
	if AutoDiveTCS.connection then
		AutoDiveTCS.connection:Disconnect()
		AutoDiveTCS.connection = nil
	end
	-- Desliga todos os toggles (md.* com campo "on") e os modos de risco.
	for _, m in md do
		if type(m) == "table" and m.on ~= nil then m.on = false end
	end
	md.g.dive, md.g.catch = false, false
	md.r.inf = false
	rch.sync()
	rch.stop()
	rch2.stop()
	syncExtra()
	mpanel.destroy()
	hideOverlay()
end

-- O loop já roda sozinho assim que o script carrega; cada toggle só liga/desliga sua própria função.
AutoDiveTCS.start()

loading.progress("Baixando interface…", 0.95)

-- UI.
-- Cole aqui o link (https://...png/jpg) ou um rbxassetid://... da foto de fundo da janela.
local BG_IMAGE = "https://files.catbox.moe/glsgec.jpg"

local window
-- Tudo que monta a UI roda dentro desse pcall: se algo falhar (ex: GitHub lento/fora do ar),
-- a tela de carregamento não fica travada pra sempre — ela sempre fecha no fim.
local uiOk, uiErr = pcall(function()

WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
-- O próprio CreateWindow baixa (HttpGet), cacheia (writefile) e resolve (getcustomasset)
-- a imagem quando ela vem pela opção Background; SetBackgroundImage em runtime não faz isso.
window = WindUI:CreateWindow({
	Title = "Auto Dive — TCS",
	Icon = "activity",
	Author = "Potent",
	Folder = "AutoDiveTCS",
	Size = UDim2.fromOffset(420, 260),
	Transparent = true,
	Theme = "Dark",
	Background = BG_IMAGE ~= "" and BG_IMAGE or nil,
	BackgroundImageTransparency = 0.45,
})

-- Tema próprio (WindUI é open source e expõe AddTheme/SetTheme com as mesmas
-- chaves do tema "Dark" nativo) — AddTheme/SetTheme são da lib (WindUI), não da janela.
WindUI:AddTheme({
	Name = "AutoDiveTCS",

	Accent = Color3.fromHex("#6E7BFF"),
	Dialog = Color3.fromHex("#15131F"),
	Outline = Color3.fromHex("#FFFFFF"),
	Text = Color3.fromHex("#F4F2FF"),
	Placeholder = Color3.fromHex("#9A95B5"),
	Background = Color3.fromHex("#0C0B12"),
	Button = Color3.fromHex("#4A4568"),
	Icon = Color3.fromHex("#B5ADE0"),
	Toggle = Color3.fromHex("#33C759"),
	Slider = Color3.fromHex("#6E7BFF"),
	Checkbox = Color3.fromHex("#6E7BFF"),

	PanelBackground = Color3.fromHex("#FFFFFF"),
	PanelBackgroundTransparency = 0.95,

	SliderIcon = Color3.fromHex("#C9C2F0"),
	Primary = Color3.fromHex("#6E7BFF"),

	LabelBackground = Color3.fromHex("#000000"),
	LabelBackgroundTransparency = 0.83,

	ElementBackground = Color3.fromHex("#1E1C2C"),
	ElementBackgroundTransparency = 0,
})
WindUI:SetTheme("AutoDiveTCS")

local tab = window:Tab({ Title = "Goalkeeper", Icon = "hand" })

tab:Toggle({
	Title = "Parar tudo (kill switch)",
	Value = false,
	Callback = function(value)
		if value then AutoDiveTCS.stop() else AutoDiveTCS.start() end
	end,
})
tab:Toggle({ Title = "Auto Dive", Value = false, Callback = function(v) md.g.dive = v end })
tab:Toggle({ Title = "Auto Catch", Value = false, Callback = function(v) md.g.catch = v end })
tab:Slider({
	Title = "Alcance do Auto Catch",
	Value = { Min = 3, Max = 45, Default = md.g.cr },
	Callback = function(v) md.g.cr = v end,
})
tab:Toggle({ Title = "Mostrar status (debug)", Value = false, Callback = function(v) showStatus = v end })
tab:Toggle({ Title = "Mostrar previsão da bola", Value = false, Callback = function(v) showPredict = v end })
if BG_IMAGE ~= "" then
	tab:Slider({
		Title = "Transparência da foto de fundo",
		Value = { Min = 0, Max = 1, Default = 0.45 },
		Step = 0.05,
		Callback = function(v) window:SetBackgroundImageTransparency(v) end,
	})
end

local tuneTab = window:Tab({ Title = "Calibração", Icon = "sliders-horizontal" })
tuneTab:Paragraph({
	Title = "Aviso",
	Desc = "Esses valores foram calibrados pro TCS atual. Se o jogo mudar física/timing do goleiro, ajuste aqui em vez de editar o código.",
})
tuneTab:Slider({ Title = "Profundidade do gol (depth)", Value = { Min = 0.5, Max = 5, Default = gk.k.depth }, Callback = function(v) gk.k.depth = v end })
tuneTab:Slider({ Title = "Faixa central (lane)", Value = { Min = 0.5, Max = 4, Default = gk.k.lane }, Callback = function(v) gk.k.lane = v end })
tuneTab:Slider({ Title = "Alcance de saída (front)", Value = { Min = 2, Max = 16, Default = gk.k.front }, Callback = function(v) gk.k.front = v end })
tuneTab:Slider({ Title = "Zona morta central (mid)", Value = { Min = 0, Max = 2, Default = gk.k.mid }, Callback = function(v) gk.k.mid = v end })
tuneTab:Slider({ Title = "Alcance de pegada parada (creach)", Value = { Min = 1, Max = 6, Default = gk.k.creach }, Callback = function(v) gk.k.creach = v end })
tuneTab:Slider({ Title = "Antecipação da pegada (clead)", Value = { Min = 0, Max = 0.4, Default = gk.k.clead }, Callback = function(v) gk.k.clead = v end })
tuneTab:Slider({ Title = "Altura de defesa baixa (lowy)", Value = { Min = 0, Max = 2, Default = gk.k.lowy }, Callback = function(v) gk.k.lowy = v end })
tuneTab:Slider({ Title = "Altura de defesa alta (highup)", Value = { Min = 0, Max = 6, Default = gk.k.highup }, Callback = function(v) gk.k.highup = v end })
tuneTab:Slider({ Title = "Velocidade de subida alta (highvy)", Value = { Min = 0, Max = 8, Default = gk.k.highvy }, Callback = function(v) gk.k.highvy = v end })
tuneTab:Slider({ Title = "Velocidade de subida no ar (airvy)", Value = { Min = 0, Max = 6, Default = gk.k.airvy }, Callback = function(v) gk.k.airvy = v end })
tuneTab:Slider({ Title = "Impulso vertical extra (lift)", Value = { Min = 0, Max = 2, Default = gk.k.lift }, Callback = function(v) gk.k.lift = v end })
tuneTab:Slider({ Title = "Velocidade do pulo (jv)", Value = { Min = 20, Max = 80, Default = gk.k.jv }, Callback = function(v) gk.k.jv = v end })
tuneTab:Slider({ Title = "Gravidade do pulo (jg)", Value = { Min = 40, Max = 160, Default = gk.k.jg }, Callback = function(v) gk.k.jg = v end })
tuneTab:Slider({ Title = "Folga de timing (slide)", Value = { Min = 0, Max = 0.2, Default = gk.k.slide }, Callback = function(v) gk.k.slide = v end })

local reachTab = window:Tab({ Title = "Reach", Icon = "magnet" })
reachTab:Toggle({
	Title = "Ativar reach",
	Value = false,
	Callback = function(v)
		md.r.on = v
		rch.sync()
	end,
})
reachTab:Slider({
	Title = "Alcance (studs)",
	Value = { Min = 2, Max = 40, Default = md.r.sz },
	Callback = function(v) md.r.sz = v end,
})
reachTab:Toggle({ Title = "Visualizador", Value = false, Callback = function(v) md.r.vis = v end })
reachTab:Slider({
	Title = "Transparência do visualizador",
	Value = { Min = 0, Max = 1, Default = md.r.a },
	Step = 0.05,
	Callback = function(v) md.r.a = v end,
})
reachTab:Colorpicker({
	Title = "Cor do visualizador",
	Default = md.r.c,
	Callback = function(c) md.r.c = c end,
})
reachTab:Toggle({
	Title = "Visualizador na bola (em vez do personagem)",
	Value = md.r.visMode == "ball",
	Callback = function(v) md.r.visMode = v and "ball" or "chr" end,
})
reachTab:Paragraph({
	Title = "Skill moves",
	Desc = "Se o reach atrapalhar sua perna/skill, aumente o lock ou a velocidade mínima do chute abaixo pra ele soltar a bola mais rápido depois de um toque forte.",
})
reachTab:Slider({
	Title = "Velocidade mínima pra considerar chute (studs/s)",
	Value = { Min = 10, Max = 100, Default = md.r.kickSpeed },
	Callback = function(v) md.r.kickSpeed = v end,
})
reachTab:Slider({
	Title = "Tempo sem puxar após o chute (s)",
	Value = { Min = 0, Max = 1.5, Default = md.r.kickLock },
	Step = 0.05,
	Callback = function(v) md.r.kickLock = v end,
})

reachTab:Toggle({
	Title = "Alcance infinito",
	Desc = "Sem limite de distância (VEA). Tem prioridade sobre o alcance normal.",
	Value = false,
	Callback = function(v)
		md.r.inf = v
		rch.sync()
		syncExtra()
	end,
})
reachTab:Toggle({
	Title = "Alcance da bola (VEA)",
	Desc = "Mede a distância até a bola em vez do personagem. Usa o tamanho abaixo.",
	Value = false,
	Callback = function(v)
		md.b.on = v
		rch.sync()
	end,
})
reachTab:Slider({
	Title = "Tamanho do alcance da bola (studs)",
	Value = { Min = 1, Max = 60, Default = md.b.sz },
	Callback = function(v) md.b.sz = v end,
})
reachTab:Toggle({ Title = "Visualizador da bola (VEA)", Value = false, Callback = function(v) md.b.vis = v end })
reachTab:Colorpicker({
	Title = "Cor do visualizador da bola",
	Default = md.b.c,
	Callback = function(c) md.b.c = c end,
})

reachTab:Paragraph({
	Title = "Método 2 (simples)",
	Desc = "Versão crua: só dispara firetouchinterest nos membros quando a bola está no alcance, sem hook e sem lógica de dono/chute. Pode ligar junto ou no lugar do reach principal.",
})
reachTab:Toggle({
	Title = "Ativar método 2",
	Value = false,
	Callback = function(v) md.r2.on = v end,
})
reachTab:Slider({
	Title = "Alcance do método 2 (studs)",
	Value = { Min = 2, Max = 40, Default = md.r2.sz },
	Callback = function(v) md.r2.sz = v end,
})
reachTab:Toggle({ Title = "Visualizador do método 2", Value = false, Callback = function(v) md.r2.vis = v end })
reachTab:Slider({
	Title = "Transparência do visualizador (método 2)",
	Value = { Min = 0, Max = 1, Default = md.r2.a },
	Step = 0.05,
	Callback = function(v) md.r2.a = v end,
})
reachTab:Colorpicker({
	Title = "Cor do visualizador (método 2)",
	Default = md.r2.c,
	Callback = function(c) md.r2.c = c end,
})

local morphTab = window:Tab({ Title = "Morph", Icon = "user" })
morphTab:Paragraph({
	Title = "Copiar aparência",
	Desc = "Client-side: só muda como VOCÊ vê seu próprio personagem. Os outros jogadores continuam te vendo normal.",
})
morphTab:Input({
	Title = "Usuário alvo",
	Placeholder = "Nome do Roblox (ex: Builderman)",
	Callback = function(text) morph.setName(text) end,
})
morphTab:Button({
	Title = "Aplicar morph",
	Callback = function() morph.apply(morph.current()) end,
})
morphTab:Button({
	Title = "Resetar (voltar pro seu avatar)",
	Callback = function() morph.reset() end,
})

local visualsTab = window:Tab({ Title = "Visuals", Icon = "sparkles" })
visualsTab:Paragraph({
	Title = "Aura de asset",
	Desc = "Cosmético, client-side: só aparece pra você (e quem mais enxerga efeitos normalmente). Funciona em R6 e R15.",
})
visualsTab:Dropdown({
	Title = "Aura",
	Values = { "Desligada", "Angel", "Starlight", "Heavenly", "Ribbon", "Sakura", "Wind", "Flow", "Star" },
	Value = "Desligada",
	Callback = function(v)
		local idx = 0
		for i, name in ipairs({ "Desligada", "Angel", "Starlight", "Heavenly", "Ribbon", "Sakura", "Wind", "Flow", "Star" }) do
			if name == v then idx = i - 1 break end
		end
		aura.set(idx)
	end,
})
visualsTab:Slider({
	Title = "Força da aura",
	Desc = "Reduz taxa, tamanho e brilho das partículas.",
	Value = { Min = 10, Max = 100, Default = md.aura.force },
	Callback = function(v)
		md.aura.force = v
		aura.reapply()
	end,
})
visualsTab:Toggle({
	Title = "Tingir com paleta de cores",
	Value = false,
	Callback = function(v) md.aura.tint = v end,
})

-- ===================== Recursos extras (VEA) =====================
-- Cada toggle que tem keybind é registrado em kbList; a aba Keybind monta os botões no fim.
local kbList = {}
local function reg(name, getFn, setFn, actionFn)
	kbList[#kbList + 1] = { name = name, get = getFn, set = setFn, action = actionFn }
end

local function applyTog(uiTog, fallbackFn, nv)
	local val = not not nv
	if uiTog and uiTog.Set then pcall(function() uiTog:Set(val) end) end
	if fallbackFn then fallbackFn(val) end
end

-- Toggle ligado a md[m][key]; mantém a UI, o painel de keybind e os módulos em sincronia.
local function mdToggle(t, title, m, key, after)
	local function setv(v)
		m[key] = v
		if after then after(v) end
		syncExtra()
		mpanel.refresh()
	end
	local tg = t:Toggle({ Title = title, Value = not not m[key], Callback = setv })
	reg(title, function() return not not m[key] end, function(v) applyTog(tg, setv, v) end)
	return tg
end

-- Goalkeeper: entradas no keybind.
reg("Auto Dive", function() return not not md.g.dive end, function(v) md.g.dive = v end)
reg("Auto Catch", function() return not not md.g.catch end, function(v) md.g.catch = v end)
reg("Reach", function() return not not md.r.on end, function(v) md.r.on = v; rch.sync() end)
reg("Alcance infinito", function() return not not md.r.inf end, function(v) md.r.inf = v; rch.sync(); syncExtra() end)
reg("Alcance da bola", function() return not not md.b.on end, function(v) md.b.on = v; rch.sync() end)

-- Auto Leg
local legTab = window:Tab({ Title = "Auto Leg", Icon = "lucide:arrow-left-right" })
mdToggle(legTab, "Auto Leg", md.l, "on")

-- Ball Predict
local prdTab = window:Tab({ Title = "Ball Predict", Icon = "lucide:route" })
mdToggle(prdTab, "Ball Predict", md.v, "on")
prdTab:Colorpicker({ Title = "Predict Color", Default = md.v.c, Callback = function(c) md.v.c = c end })

-- Auto Follow
local folTab = window:Tab({ Title = "Auto Follow", Icon = "lucide:footprints" })
mdToggle(folTab, "Follow ball", md.f, "on")
mdToggle(folTab, "Follow legit (usa o Controls real, sem mexer direto no personagem)", md.f, "legit")
mdToggle(folTab, "Mostrar joystick", md.f, "joy")

-- Keybind (painel flutuante)
local kbTab = window:Tab({ Title = "Keybind", Icon = "lucide:keyboard" })
kbTab:Button({
	Title = "Desativar Keybind",
	Icon = "lucide:x",
	Callback = function()
		mpanel.setDisabled(true)
		WindUI:Notify({ Title = "AutoDiveTCS", Content = "Keybind desativado", Duration = 2, Icon = "x" })
	end,
})
for _, entry in ipairs(kbList) do
	kbTab:Button({
		Title = entry.name,
		Icon = "lucide:plus",
		Callback = function()
			mpanel.setDisabled(false)
			mpanel.add(entry)
		end,
	})
end

local infoTab = window:Tab({ Title = "Info", Icon = "info" })
local okEx, exName, exVer = pcall(identifyexecutor)
infoTab:Paragraph({
	Title = "Executor",
	Desc = okEx and ((exName or "?") .. (exVer and (" " .. exVer) or "")) or "desconhecido",
})

window:SelectTab(1)

end)

if not uiOk then
	warn("AutoDiveTCS: falha ao montar a UI (" .. tostring(uiErr) .. ")")
end

loading.progress(uiOk and "Pronto!" or "Erro ao montar a UI", 1)
loading.hide()
