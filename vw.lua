--[[ ══════════════════════════════════════════════════════════════════
	VENICE HUB  ·  VOXEL WARS
	RightShift — меню   |   H — self revive
	Всё клиентское, без ключей и библиотек.
════════════════════════════════════════════════════════════════════ ]]

if not game:IsLoaded() then game.Loaded:Wait() end

local Players     = game:GetService("Players")
local RS          = game:GetService("ReplicatedStorage")
local UIS         = game:GetService("UserInputService")
local RunService  = game:GetService("RunService")
local Tween       = game:GetService("TweenService")
local VIM         = game:GetService("VirtualInputManager")
local CoreGui     = game:GetService("CoreGui")
local GuiService  = game:GetService("GuiService")

local LP     = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ── утилиты ────────────────────────────────────────────────────────
local function new(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end

local function clamp(v, a, b) return math.min(math.max(v, a), b) end
local function round(n) return math.floor(n + 0.5) end
local function lower(s) return string.lower(tostring(s)) end

-- ── конфиг ─────────────────────────────────────────────────────────
local Config = {
	ESP = false,
	ESPBots = true,
	ESPBox = true,
	ESPName = true,
	ESPHealth = true,
	ESPWeapon = true,
	ESPDist = 600,
	IgnoreAllies = true,
	InfAmmo = false,
	FOVOn = false,
	FOVProtect = true,
}

-- ── глобальный GUI-контейнер ───────────────────────────────────────
local function guiParent()
	local ok, hui = pcall(function() return gethui and gethui() end)
	if ok and hui then return hui end
	local ok2, cg = pcall(function() return CoreGui end)
	if ok2 and cg then return cg end
	return LP:WaitForChild("PlayerGui")
end

local root = new("ScreenGui", {
	Name = "VeniceVW",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
root.Parent = guiParent()

-- ── нотификации ────────────────────────────────────────────────────
local notifHolder = new("Frame", {
	Size = UDim2.new(0, 260, 0, 200),
	Position = UDim2.new(0.5, -130, 0, 14),
	BackgroundTransparency = 1,
	Parent = root,
})

local function notify(text, color)
	local box = new("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = Color3.fromRGB(18, 19, 24),
		BackgroundTransparency = 0.15,
		Parent = notifHolder,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = box })
	new("UIStroke", { Color = color or Color3.fromRGB(140, 110, 255), Transparency = 0.4, Parent = box })
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 8, 0, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(235, 236, 240),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = box,
	})
	task.delay(1.8, function()
		Tween:Create(box, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		Tween:Create(lbl, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		task.wait(0.3)
		box:Destroy()
	end)
	for i, c in ipairs(notifHolder:GetChildren()) do
		if c:IsA("Frame") then
			Tween:Create(c, TweenInfo.new(0.15), { Position = UDim2.fromOffset(0, (i - 1) * 30) }):Play()
		end
	end
end

-- ── команды ────────────────────────────────────────────────────────
local function teamKey(plr)
	if plr.Team then return "t:" .. plr.Team.Name end
	local a = plr:GetAttribute("Team") or plr:GetAttribute("TeamName") or plr:GetAttribute("TeamId")
	if a ~= nil then return "a:" .. tostring(a) end
	local ch = plr.Character
	if ch then
		local b = ch:GetAttribute("Team") or ch:GetAttribute("TeamName")
		if b ~= nil then return "c:" .. tostring(b) end
	end
	return nil
end

local function isAlly(plr)
	if plr == LP then return true end
	local mine, theirs = teamKey(LP), teamKey(plr)
	if mine and theirs then return mine == theirs end
	if plr.TeamColor and LP.TeamColor and plr.TeamColor ~= Enum.TeamColor.White then
		return plr.TeamColor == LP.TeamColor
	end
	return false
end

local ALLY_PAT   = "ally|friendly|teammate|allies|ours|blue_team|team1"
local ENEMY_PAT  = "enemy|enemies|hostile|opponent|red_team|team2"

local function isAllyModel(model)
	local mine = teamKey(LP)
	if mine then
		for _, name in ipairs({ "Team", "TeamName", "TeamId" }) do
			local a = model:GetAttribute(name)
			if a ~= nil then
				local v = tostring(a)
				if mine == ("a:" .. v) or mine == ("c:" .. v) or mine:find(v, 1, true) then
					return true
				end
			end
		end
	end
	local p = model.Parent
	local guard = 0
	while p and p ~= workspace and guard < 5 do
		local n = lower(p.Name)
		if n:match(ALLY_PAT) then return true end
		if n:match(ENEMY_PAT) then return false end
		p = p.Parent
		guard += 1
	end
	local n = lower(model.Name)
	if n:match(ALLY_PAT) then return true end
	if n:match(ENEMY_PAT) then return false end
	return false
end

-- ── ESP ────────────────────────────────────────────────────────────
local ESP = { data = {} }
local ENEMY_FILL = Color3.fromRGB(52, 132, 255)
local ENEMY_OUT  = Color3.fromRGB(128, 186, 255)
local ENEMY_TEXT = Color3.fromRGB(224, 238, 255)

local function destroyESP(char)
	local d = ESP.data[char]
	if not d then return end
	if d.hl then d.hl:Destroy() end
	if d.bb then d.bb:Destroy() end
	ESP.data[char] = nil
end

local function destroyAllESP()
	for char in pairs(ESP.data) do destroyESP(char) end
end

local function buildESP(char, displayName, isBot)
	if ESP.data[char] then return end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	local hl = new("Highlight", {
		FillColor = ENEMY_FILL,
		FillTransparency = isBot and 0.5 or 0.62,
		OutlineColor = ENEMY_OUT,
		OutlineTransparency = 0.15,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee = char,
		Parent = char,
	})

	local bb = new("BillboardGui", {
		Name = "VW_ESP",
		Size = UDim2.fromOffset(152, 46),
		StudsOffset = Vector3.new(0, 3.4, 0),
		AlwaysOnTop = true,
		MaxDistance = 1500,
		Adornee = hrp,
		Parent = char,
	})

	local name = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = isBot and Color3.fromRGB(190, 214, 255) or ENEMY_TEXT,
		TextStrokeTransparency = 0.3,
		Text = (isBot and "[NPC] " or "") .. displayName,
		Parent = bb,
	})

	local barBg = new("Frame", {
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 0, 16),
		BackgroundColor3 = Color3.fromRGB(20, 20, 24),
		BackgroundTransparency = 0.25,
		Parent = bb,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = barBg })
	local barFill = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(90, 220, 120),
		Parent = barBg,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = barFill })

	local sub = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 13),
		Position = UDim2.new(0, 0, 0, 23),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(190, 214, 245),
		TextStrokeTransparency = 0.4,
		Text = "",
		Parent = bb,
	})

	ESP.data[char] = { hl = hl, bb = bb, name = name, sub = sub, barFill = barFill, barBg = barBg, isBot = isBot }
end

local function updateESP()
	for char, d in pairs(ESP.data) do
		local hrp = char.Parent and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
		local hum = char.Parent and char:FindFirstChildOfClass("Humanoid")

		if not hrp or not hum then
			destroyESP(char)
			continue
		end

		if Config.IgnoreAllies then
			local ally = d.isBot and isAllyModel(char) or (Players:GetPlayerFromCharacter(char) and isAlly(Players:GetPlayerFromCharacter(char)))
			if ally then
				d.hl.Enabled = false
				d.bb.Enabled = false
				continue
			end
		end

		local dist = round((hrp.Position - Camera.CFrame.Position).Magnitude)
		if dist > Config.ESPDist then
			d.hl.Enabled = false
			d.bb.Enabled = false
			continue
		end

		d.hl.Enabled = Config.ESPBox
		d.bb.Enabled = true
		d.name.Visible = Config.ESPName
		d.barBg.Visible = Config.ESPHealth
		d.hl.FillColor = ENEMY_FILL

		local ratio = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		d.barFill.Size = UDim2.new(ratio, 0, 1, 0)
		d.barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(90, 220, 120), ratio)

		local parts = {}
		if Config.ESPWeapon then
			local tool = char:FindFirstChildOfClass("Tool")
			if tool then table.insert(parts, tool.Name) end
		end
		if hum.Health <= 0 then table.insert(parts, "DOWN") end
		table.insert(parts, dist .. "m")
		d.sub.Text = table.concat(parts, " · ")
	end
end

local botCache, botAt = {}, 0

local function scanBots()
	local now = os.clock()
	if now - botAt < 0.5 and #botCache > 0 then return botCache end
	botAt = now
	botCache = {}
	local function walk(c, depth)
		if depth < 0 then return end
		for _, d in ipairs(c:GetChildren()) do
			if d:IsA("Model") then
				local hum = d:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and not Players:GetPlayerFromCharacter(d) then
					if #botCache < 80 then table.insert(botCache, d) end
				end
			end
			if d:IsA("Model") or d:IsA("Folder") then walk(d, depth - 1) end
		end
	end
	walk(workspace, 3)
	return botCache
end

local function espTick()
	if not Config.ESP then
		if next(ESP.data) then destroyAllESP() end
		return
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character then
			local ch = plr.Character
			if ch:FindFirstChildOfClass("Humanoid") then
				buildESP(ch, plr.DisplayName, false)
			end
		end
	end

	if Config.ESPBots then
		for _, model in ipairs(scanBots()) do
			if not ESP.data[model] then
				buildESP(model, (model.Name:gsub("%s*%b()", ""):gsub("_", " ")), true)
			end
		end
	end

	updateESP()
end

-- ── FOV ────────────────────────────────────────────────────────────
local FOV = { base = Camera.FieldOfView, mult = 1.25, installed = false, writing = false, last = nil }

local function fovTarget(base)
	if not Config.FOVOn then return base end
	local m = FOV.mult
	if Config.FOVProtect then
		local f = clamp((base - 20) / 25, 0, 1)
		m = 1 + (m - 1) * f
	end
	return base * m
end

local function refreshFOV()
	local cam = workspace.CurrentCamera
	if not cam then return end
	FOV.base = FOV.base or cam.FieldOfView
	FOV.writing = true
	cam.FieldOfView = fovTarget(FOV.base)
	FOV.writing = false
end

local function installFOVHook()
	if FOV.installed then return true end
	local ok = pcall(function()
		local mt = getrawmetatable(game)
		local old = mt.__newindex
		setreadonly(mt, false)
		mt.__newindex = function(self, key, value)
			if key == "FieldOfView" and typeof(value) == "number" then
				if self == workspace.CurrentCamera and Config.FOVOn and not FOV.writing then
					FOV.base = value
					FOV.writing = true
					old(self, key, fovTarget(value))
					FOV.writing = false
					return
				end
				if not FOV.writing then FOV.base = value end
			end
			return old(self, key, value)
		end
		setreadonly(mt, true)
	end)
	FOV.installed = ok
	return ok
end

local function setFOV(on)
	Config.FOVOn = on
	if on then
		installFOVHook()
		refreshFOV()
		notify("FOV: " .. round(FOV.mult * 100) .. "%")
	else
		local cam = workspace.CurrentCamera
		if cam and FOV.base then
			FOV.writing = true
			cam.FieldOfView = FOV.base
			FOV.writing = false
		end
	end
end

-- ── self revive (H) ────────────────────────────────────────────────
local STRICT_PAT = "reviv|resurrect|defib|getup|redeploy|knock|down|medic|selfrev|self_rev|respawn"
local LOOSE_PAT  = "rev|heal|hp|health|spawn|state|char|player|med|get|body"

local reviveCache = { list = {}, at = 0 }
local reviveBusy = false

local function gatherRemotes(pat)
	local out = {}
	local function scan(container, depth)
		if not container or depth < 0 then return end
		for _, d in ipairs(container:GetChildren()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				if lower(d.Name):match(pat) then table.insert(out, d) end
			end
			if depth > 0 then scan(d, depth - 1) end
		end
	end
	scan(RS, 6)
	scan(workspace, 3)
	scan(LP, 3)
	scan(LP:FindFirstChild("PlayerGui"), 3)
	return out
end

local function fireRemote(r, ch, hum)
	local packs = { {}, { LP }, { ch }, { hum }, { "revive" }, { "Revive" }, { LP, ch }, { true } }
	for _, a in ipairs(packs) do
		if r:IsA("RemoteEvent") then
			pcall(function() r:FireServer(table.unpack(a)) end)
		else
			task.spawn(function() pcall(function() r:InvokeServer(table.unpack(a)) end) end)
		end
	end
end

local function findReviveButton()
	local pg = LP:FindFirstChild("PlayerGui")
	if not pg then return nil end
	local loose, centered
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 24 and d.AbsoluteSize.Y > 10 then
			local t = lower(d.Name)
			if d:IsA("TextButton") then t = t .. " " .. lower(d.Text) end
			if t:match(STRICT_PAT) then return d end
			if t:match(LOOSE_PAT) and not loose then loose = d end
			if not centered and d.AbsoluteSize.X > 80 then
				local vp = Camera.ViewportSize
				local c = d.AbsolutePosition + d.AbsoluteSize / 2
				if math.abs(c.X - vp.X / 2) < vp.X * 0.35 and c.Y > vp.Y * 0.4 then centered = d end
			end
		end
	end
	return loose or centered
end

local function clickButton(btn)
	local pos = btn.AbsolutePosition + btn.AbsoluteSize / 2 + GuiService:GetGuiInset()
	pcall(function()
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
	end)
end

local function isDowned()
	local ch = LP.Character
	if not ch then return false end
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then return true end
	for _, name in ipairs({ "Downed", "Knocked", "IsDown", "IsKnocked" }) do
		local a = ch:GetAttribute(name) or LP:GetAttribute(name)
		if a == true then return true end
	end
	if findReviveButton() then return true end
	return false
end

local function selfRevive(quiet)
	if reviveBusy then return end
	reviveBusy = true
	task.spawn(function()
		local ch = LP.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")

		local btn = findReviveButton()
		if btn then clickButton(btn) end

		if ch then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("ProximityPrompt") then
					pcall(function() d:InputHoldBegin() end)
					task.wait(0.1)
					pcall(function() d:InputHoldEnd() end)
				end
			end
			local tool = ch:FindFirstChildOfClass("Tool")
			if tool then pcall(function() tool:Activate() end) end
		end

		if #reviveCache.list == 0 or os.clock() - reviveCache.at > 10 then
			reviveCache.list = gatherRemotes(STRICT_PAT)
			reviveCache.at = os.clock()
		end
		local sent = 0
		for _, r in ipairs(reviveCache.list) do
			fireRemote(r, ch, hum)
			sent += 1
		end

		if sent == 0 then
			local loose = gatherRemotes(LOOSE_PAT)
			for _, r in ipairs(loose) do
				fireRemote(r, ch, hum)
				sent += 1
			end
			reviveCache.list = loose
			reviveCache.at = os.clock()
		end

		if hum and hum.Health <= 0 then
			pcall(function() hum.Health = hum.MaxHealth end)
		end

		if not quiet then
			if sent > 0 or btn then
				notify("Revive → " .. sent .. " remote" .. (btn and " + кнопка" or ""))
			else
				notify("Revive: целей не найдено", Color3.fromRGB(255, 120, 120))
			end
		end

		task.wait(0.5)
		if not quiet and isDowned() then
			notify("Не встал — нажми H ещё раз", Color3.fromRGB(255, 170, 90))
		end
		reviveBusy = false
	end)
end

-- ── видмодель (для аммо-скана) ─────────────────────────────────────
local function findViewmodel()
	local function search(container)
		for _, d in ipairs(container:GetDescendants()) do
			if d:IsA("Model") then
				local n = lower(d.Name)
				if n:find("viewmodel") or n:find("view_model") or n:find("arms") or n:find("firstperson") then
					return d
				end
			end
		end
	end
	local vm = search(Camera)
	if vm then return vm end
	vm = search(workspace)
	if vm then return vm end
	for _, d in ipairs(Camera:GetDescendants()) do
		if d:IsA("Model") and (d:FindFirstChild("Muzzle", true) or d:FindFirstChild("Barrel", true) or d:FindFirstChild("Slide", true)) then
			return d
		end
	end
	return nil
end

-- ── бесконечные патроны ────────────────────────────────────────────
local Ammo = { holders = {}, max = {}, seen = {}, gcTried = false, warned = false }
local AMMO_PAT = "ammo|mag|clip|bullet|round|shell|patron"

local function addHolder(obj, kind, name)
	local set = Ammo.seen[obj]
	if not set then
		set = {}
		Ammo.seen[obj] = set
	end
	if set[name] then return end
	set[name] = true
	table.insert(Ammo.holders, { obj = obj, kind = kind, name = name })
end

local function scanAmmo(container, depth)
	if not container or depth < 0 then return end
	for _, d in ipairs(container:GetChildren()) do
		if d:IsA("NumberValue") or d:IsA("IntValue") then
			if lower(d.Name):match(AMMO_PAT) then addHolder(d, "value", d.Name) end
		end
		for n, v in pairs(d:GetAttributes()) do
			if typeof(v) == "number" and lower(n):match(AMMO_PAT) then addHolder(d, "attr", n) end
		end
		if depth > 0 then scanAmmo(d, depth - 1) end
	end
end

local function scanGC()
	if Ammo.gcTried or type(getgc) ~= "function" then return end
	Ammo.gcTried = true
	task.spawn(function()
		pcall(function()
			for _, obj in ipairs(getgc()) do
				if typeof(obj) == "Instance" and (obj:IsA("NumberValue") or obj:IsA("IntValue")) then
					if obj.Name ~= "" and lower(obj.Name):match(AMMO_PAT) then
						addHolder(obj, "value", obj.Name)
					end
				end
			end
		end)
	end)
end

local function collectAmmo()
	Ammo.holders = {}
	Ammo.seen = {}

	local ch = LP.Character
	if ch then
		scanAmmo(ch, 4)
		local tool = ch:FindFirstChildOfClass("Tool")
		if tool then scanAmmo(tool, 4) end
	end
	local vm = findViewmodel()
	if vm then scanAmmo(vm, 6) end
	scanAmmo(LP:FindFirstChild("PlayerGui"), 5)
	scanAmmo(LP:FindFirstChildOfClass("Backpack"), 3)
	scanAmmo(LP, 1)

	for n, v in pairs(LP:GetAttributes()) do
		if typeof(v) == "number" and lower(n):match(AMMO_PAT) then addHolder(LP, "attr", n) end
	end

	if #Ammo.holders == 0 then scanGC() end
	return #Ammo.holders
end

local function pinAmmo()
	for _, h in ipairs(Ammo.holders) do
		local cur
		if h.kind == "attr" then
			cur = h.obj:GetAttribute(h.name)
		else
			cur = h.obj.Value
		end
		if typeof(cur) == "number" and cur >= 0 then
			local key = h.name
			local mx = Ammo.max[key]
			if not mx or cur > mx then
				Ammo.max[key] = cur
			elseif cur < mx then
				if h.kind == "attr" then
					pcall(function() h.obj:SetAttribute(h.name, mx) end)
				else
					pcall(function() h.obj.Value = mx end)
				end
			end
		end
	end
end

-- ── меню ───────────────────────────────────────────────────────────
local ACCENT = Color3.fromRGB(140, 110, 255)
local TEXT   = Color3.fromRGB(235, 236, 240)
local MUTED  = Color3.fromRGB(138, 143, 158)
local FONT   = Enum.Font.GothamMedium
local FONTB  = Enum.Font.GothamBold

local main = new("Frame", {
	Size = UDim2.fromOffset(462, 344),
	Position = UDim2.new(0.5, -231, 0.5, -172),
	BackgroundColor3 = Color3.fromRGB(13, 14, 18),
	BorderSizePixel = 0,
	Visible = false,
	Parent = root,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = main })
new("UIStroke", { Color = Color3.fromRGB(48, 50, 62), Transparency = 0.25, Parent = main })

local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundColor3 = Color3.fromRGB(19, 20, 26),
	BorderSizePixel = 0,
	Parent = main,
})
new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = header })
new("Frame", {
	Size = UDim2.new(1, 0, 0, 12),
	Position = UDim2.new(0, 0, 1, -12),
	BackgroundColor3 = Color3.fromRGB(19, 20, 26),
	BorderSizePixel = 0,
	Parent = header,
})
new("Frame", {
	Size = UDim2.fromOffset(3, 16),
	Position = UDim2.fromOffset(12, 12),
	BackgroundColor3 = ACCENT,
	BorderSizePixel = 0,
	Parent = header,
})
new("TextLabel", {
	Size = UDim2.new(1, -60, 0, 16),
	Position = UDim2.fromOffset(22, 8),
	BackgroundTransparency = 1,
	Font = FONTB,
	TextSize = 13,
	TextColor3 = TEXT,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "VENICE  ·  VOXEL WARS",
	Parent = header,
})
new("TextLabel", {
	Size = UDim2.new(1, -60, 0, 12),
	Position = UDim2.fromOffset(22, 24),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 10,
	TextColor3 = MUTED,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "RS меню  ·  H revive",
	Parent = header,
})

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(22, 22),
	Position = UDim2.new(1, -30, 0, 9),
	BackgroundColor3 = Color3.fromRGB(32, 34, 42),
	BorderSizePixel = 0,
	Font = FONTB,
	TextSize = 13,
	TextColor3 = MUTED,
	Text = "×",
	AutoButtonColor = false,
	Parent = header,
})
new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = closeBtn })

local cols = new("Frame", {
	Size = UDim2.new(1, -16, 1, -50),
	Position = UDim2.fromOffset(8, 44),
	BackgroundTransparency = 1,
	Parent = main,
})
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = cols,
})

local colOrder, curCol, rowOrder = 0, nil, 0

local function useColumn(title)
	colOrder += 1
	rowOrder = 0
	local col = new("Frame", {
		Size = UDim2.new(0, 104, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = colOrder,
		Parent = cols,
	})
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
	rowOrder += 1
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Font = FONTB,
		TextSize = 10,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
		LayoutOrder = rowOrder,
		Parent = col,
	})
	curCol = col
end

local function colRow(height)
	rowOrder += 1
	return new("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		LayoutOrder = rowOrder,
		Parent = curCol,
	})
end

local function toggle(text, default, cb)
	local r = colRow(26)
	new("TextLabel", {
		Size = UDim2.new(1, -38, 1, 0),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = text,
		Parent = r,
	})
	local track = new("Frame", {
		Size = UDim2.fromOffset(32, 17),
		Position = UDim2.new(1, -32, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(44, 46, 56),
		BorderSizePixel = 0,
		Parent = r,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	local knob = new("Frame", {
		Size = UDim2.fromOffset(13, 13),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = Color3.fromRGB(205, 207, 216),
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })

	local state = default
	local function render()
		Tween:Create(track, TweenInfo.new(0.13), { BackgroundColor3 = state and ACCENT or Color3.fromRGB(44, 46, 56) }):Play()
		Tween:Create(knob, TweenInfo.new(0.13), { Position = state and UDim2.fromOffset(17, 2) or UDim2.fromOffset(2, 2) }):Play()
	end
	render()

	local btn = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Parent = r,
	})
	btn.MouseButton1Click:Connect(function()
		state = not state
		render()
		cb(state)
	end)
end

local function slider(text, min, max, default, cb, fmt)
	local wrap = colRow(32)
	local function labelFor(v)
		if fmt then return fmt(v) end
		return text .. ": " .. v
	end
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 13),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 10,
		TextColor3 = MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = labelFor(default),
		Parent = wrap,
	})
	local track = new("Frame", {
		Size = UDim2.new(1, -4, 0, 4),
		Position = UDim2.new(0, 2, 0, 20),
		BackgroundColor3 = Color3.fromRGB(40, 42, 52),
		BorderSizePixel = 0,
		Parent = wrap,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	local fill = new("Frame", {
		Size = UDim2.fromScale((default - min) / (max - min), 1),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
		Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })

	local dragging = false
	local function set(fromX)
		local rel = clamp((fromX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local value = round(min + (max - min) * rel)
		fill.Size = UDim2.fromScale(rel, 1)
		lbl.Text = labelFor(value)
		cb(value)
	end

	local hit = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 0, 14),
		BackgroundTransparency = 1,
		Text = "",
		Parent = wrap,
	})
	hit.MouseButton1Down:Connect(function()
		dragging = true
		set(UIS:GetMouseLocation().X)
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			set(input.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
end

-- наполнение
useColumn("ВИЗУАЛЫ")
toggle("ESP игроков", false, function(v)
	Config.ESP = v
	if not v then destroyAllESP() end
end)
toggle("ESP ботов / нпс", true, function(v) Config.ESPBots = v end)
toggle("Бокс", true, function(v) Config.ESPBox = v end)
toggle("Имя", true, function(v) Config.ESPName = v end)
toggle("Хелсбар", true, function(v) Config.ESPHealth = v end)
toggle("Оружие + дист", true, function(v) Config.ESPWeapon = v end)
toggle("Игнор союзных", true, function(v)
	Config.IgnoreAllies = v
	destroyAllESP()
end)
slider("Дистанция", 50, 1500, 600, function(v) Config.ESPDist = v end, function(v) return "Дист: " .. v .. "m" end)

useColumn("КАМЕРА")
toggle("FOV отдаление", false, function(v) setFOV(v) end)
slider("Множитель", 100, 200, 125, function(v)
	FOV.mult = v / 100
	if Config.FOVOn then refreshFOV() end
end, function(v) return "FOV: " .. v .. "%" end)
toggle("Не мешать зуму", true, function(v)
	Config.FOVProtect = v
	if Config.FOVOn then refreshFOV() end
end)

useColumn("ВЫЖИВАНИЕ")
toggle("Self revive (H)", true, function(v) Config.ReviveKey = v end)
toggle("Авто-revive", false, function(v) Config.AutoRevive = v end)

useColumn("ПАТРОНЫ")
toggle("Беск. магазин", false, function(v)
	Config.InfAmmo = v
	if v then
		local n = collectAmmo()
		Ammo.warned = false
		notify(n > 0 and ("Магазин запинен (" .. n .. ")") or "Счётчики не найдены, жду оружие")
	else
		Ammo.max = {}
		notify("Магазин отпущен")
	end
end)

-- перетаскивание
do
	local dragging, startPos, startInput = false, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = main.Position
			startInput = input.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local menuOpen = false
local function setMenu(v)
	menuOpen = v
	if v then
		main.Visible = true
		main.Size = UDim2.fromOffset(462, 324)
		Tween:Create(main, TweenInfo.new(0.14), { Size = UDim2.fromOffset(462, 344) }):Play()
	else
		main.Visible = false
	end
end

closeBtn.MouseButton1Click:Connect(function() setMenu(false) end)

local mobileBtn = new("TextButton", {
	Size = UDim2.fromOffset(38, 38),
	Position = UDim2.new(0, 12, 0.5, -19),
	BackgroundColor3 = Color3.fromRGB(13, 14, 18),
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Font = FONTB,
	TextSize = 15,
	TextColor3 = ACCENT,
	Text = "V",
	AutoButtonColor = false,
	Visible = UIS.TouchEnabled,
	Parent = root,
})
new("UICorner", { CornerRadius = UDim.new(0, 9), Parent = mobileBtn })
mobileBtn.MouseButton1Click:Connect(function() setMenu(not menuOpen) end)

-- ── ввод ───────────────────────────────────────────────────────────
UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMenu(not menuOpen)
	elseif input.KeyCode == Enum.KeyCode.H then
		selfRevive(false)
	end
end)

-- ── игроки ─────────────────────────────────────────────────────────
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= LP then
		plr.CharacterAdded:Connect(function() if plr.Character then destroyESP(plr.Character) end end)
		plr.CharacterRemoving:Connect(function() if plr.Character then destroyESP(plr.Character) end end)
	end
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function() if plr.Character then destroyESP(plr.Character) end end)
	plr.CharacterRemoving:Connect(function() if plr.Character then destroyESP(plr.Character) end end)
end)

Players.PlayerRemoving:Connect(function(plr)
	if plr.Character then destroyESP(plr.Character) end
end)

LP.CharacterAdded:Connect(function()
	task.wait(0.6)
	Ammo.max = {}
	Ammo.gcTried = false
	collectAmmo()
	if Config.FOVOn then refreshFOV() end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = workspace.CurrentCamera
	if Config.FOVOn and Camera then refreshFOV() end
end)

-- ── главный цикл ───────────────────────────────────────────────────
local espAcc, ammoAcc, reviveAcc, collectAcc = 0, 0, 0, 0

RunService.RenderStepped:Connect(function(dt)
	espAcc += dt
	ammoAcc += dt
	reviveAcc += dt
	collectAcc += dt

	if espAcc >= 0.1 then
		espAcc = 0
		pcall(espTick)
	end

	if Config.InfAmmo then
		if collectAcc >= 1.5 then
			collectAcc = 0
			pcall(collectAmmo)
			if #Ammo.holders == 0 and not Ammo.warned then
				Ammo.warned = true
				notify("Патроны: счётчик не найден", Color3.fromRGB(255, 170, 90))
			end
		end
		if ammoAcc >= 0.033 then
			ammoAcc = 0
			pcall(pinAmmo)
		end
	end

	if Config.AutoRevive and reviveAcc >= 0.8 then
		reviveAcc = 0
		if isDowned() then selfRevive(true) end
	end

	if Config.FOVOn and not FOV.installed then
		local cam = workspace.CurrentCamera
		if cam then
			local cur = cam.FieldOfView
			if FOV.last and math.abs(cur - FOV.last) > 0.4 then FOV.base = cur end
			local t = fovTarget(FOV.base or cur)
			if math.abs(cur - t) > 0.05 then
				FOV.last = t
				cam.FieldOfView = t
			end
		end
	end
end)

-- ── старт ──────────────────────────────────────────────────────────
FOV.base = Camera.FieldOfView
pcall(installFOVHook)

task.spawn(function()
	task.wait(1)
	collectAmmo()
	notify("Venice VW загружен · RS меню")
end)

notify("RightShift — меню, H — revive")
