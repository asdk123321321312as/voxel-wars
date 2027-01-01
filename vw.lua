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
local function normalize(s) return lower(s):gsub("[%s_%-]", "") end

-- ── конфиг ─────────────────────────────────────────────────────────
local Config = {
	ESP = false,
	ESPBox = true,
	ESPName = true,
	ESPHealth = true,
	ESPWeapon = true,
	ESPDist = 600,
	IgnoreAllies = true,
	InfAmmo = false,
	SkinOn = false,
	SkinWeapon = "Current",
	Skin = "Default",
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

-- ── ESP ────────────────────────────────────────────────────────────
local ESP = { data = {} }

local function destroyESP(plr)
	local d = ESP.data[plr]
	if not d then return end
	if d.hl then d.hl:Destroy() end
	if d.bb then d.bb:Destroy() end
	ESP.data[plr] = nil
end

local function destroyAllESP()
	for plr in pairs(ESP.data) do destroyESP(plr) end
end

local function buildESP(plr)
	local ch = plr.Character
	if not ch then return end
	local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	local hl = new("Highlight", {
		FillColor = Color3.fromRGB(255, 62, 62),
		FillTransparency = 0.62,
		OutlineColor = Color3.fromRGB(255, 120, 120),
		OutlineTransparency = 0.15,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee = ch,
		Parent = ch,
	})

	local bb = new("BillboardGui", {
		Name = "VW_ESP",
		Size = UDim2.fromOffset(152, 46),
		StudsOffset = Vector3.new(0, 3.4, 0),
		AlwaysOnTop = true,
		MaxDistance = 1500,
		Adornee = hrp,
		Parent = ch,
	})

	local name = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(255, 235, 235),
		TextStrokeTransparency = 0.3,
		Text = plr.DisplayName,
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
		TextColor3 = Color3.fromRGB(200, 200, 210),
		TextStrokeTransparency = 0.4,
		Text = "",
		Parent = bb,
	})

	ESP.data[plr] = { hl = hl, bb = bb, name = name, sub = sub, barFill = barFill, barBg = barBg }
end

local function updateESP()
	for plr, d in pairs(ESP.data) do
		local ch = plr.Character
		local hrp = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head"))
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")

		if not ch or not hrp or not hum then
			destroyESP(plr)
			continue
		end

		if Config.IgnoreAllies and isAlly(plr) then
			d.hl.Enabled = false
			d.bb.Enabled = false
			continue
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

		local ratio = clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		d.barFill.Size = UDim2.new(ratio, 0, 1, 0)
		d.barFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(90, 220, 120), ratio)
		d.hl.FillColor = Color3.fromRGB(255, 62, 62)

		local tool = ch:FindFirstChildOfClass("Tool")
		local parts = {}
		if Config.ESPWeapon and tool then table.insert(parts, tool.Name) end
		if hum.Health <= 0 then table.insert(parts, "DOWN") end
		table.insert(parts, dist .. "m")
		d.sub.Text = table.concat(parts, " · ")
	end
end

local function espTick()
	if not Config.ESP then
		if next(ESP.data) then destroyAllESP() end
		return
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and plr.Character then
			local ch = plr.Character
			if ch:FindFirstChildOfClass("Humanoid") and not ESP.data[plr] then
				buildESP(plr)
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
		-- при сильном зуме (оптика/ADS) плавно сводим множитель к 1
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
local REVIVE_PAT = "reviv|resurrect|defib|getup|redeploy|knock|down|medic|selfres|self_rev"
local reviveRemotes = {}

local function scanReviveRemotes()
	reviveRemotes = {}
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("RemoteEvent") and lower(d.Name):match(REVIVE_PAT) then
			table.insert(reviveRemotes, d)
		end
	end
end

local function findReviveButton()
	local pg = LP:FindFirstChild("PlayerGui")
	if not pg then return nil end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 10 then
			local t = lower(d.Name)
			if d:IsA("TextButton") then t = t .. " " .. lower(d.Text) end
			if t:match(REVIVE_PAT) then return d end
		end
	end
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

local reviveBusy = false

local function selfRevive(quiet)
	if reviveBusy then return end
	reviveBusy = true
	task.spawn(function()
		local ch, hum = LP.Character, nil
		if ch then hum = ch:FindFirstChildOfClass("Humanoid") end

		if #reviveRemotes == 0 then scanReviveRemotes() end

		local sent = 0
		for _, r in ipairs(reviveRemotes) do
			pcall(function() r:FireServer() end)
			pcall(function() r:FireServer(LP) end)
			if ch then
				pcall(function() r:FireServer(ch) end)
				if hum then pcall(function() r:FireServer(hum) end) end
			end
			sent += 1
		end

		local btn = findReviveButton()
		if btn then clickButton(btn) end

		if not quiet then
			if sent > 0 or btn then
				notify("Revive → отправлено (" .. sent .. " remote)")
			else
				notify("Revive remote не найден", Color3.fromRGB(255, 120, 120))
			end
		end
		task.wait(0.35)
		reviveBusy = false
	end)
end

-- ── скинченджер ────────────────────────────────────────────────────
local WEAPONS = {
	"Current", "GX-36", "K-433", "BT-762", "MX-65", "SK-556", "RN-545", "VR-30", "KA-4",
	"PD-46", "TK-17", "CQ-10", "HM-45", "SP-44", "PX-9", "KP-50",
	"MR-14", "GV-12", "KR-54", "QS-9", "FS-16",
	"VX-50", "RX-10", "SC-11", "LR-7",
	"TX-14", "PA-12", "RK-18",
	"GR-240", "HB-100", "BX-110", "HX-83", "KT-8", "NX-68", "MG-60",
	"SV-20", "HC-7", "ZK-10", "DR-27", "SO-2", "SP-17",
}

local SKINS = {
	{ name = "Default",   color = nil },
	{ name = "Carbon",    color = Color3.fromRGB(28, 28, 32),   material = Enum.Material.SmoothPlastic },
	{ name = "Chrome",    color = Color3.fromRGB(205, 208, 214), material = Enum.Material.Metal },
	{ name = "Gold",      color = Color3.fromRGB(220, 172, 60),  material = Enum.Material.Metal },
	{ name = "Neon",      color = Color3.fromRGB(150, 80, 255),  material = Enum.Material.Neon },
	{ name = "Desert",    color = Color3.fromRGB(190, 165, 115) },
	{ name = "Arctic",    color = Color3.fromRGB(232, 238, 244) },
	{ name = "Blood",     color = Color3.fromRGB(140, 26, 26) },
	{ name = "Void",      color = Color3.fromRGB(10, 10, 13),   material = Enum.Material.SmoothPlastic },
	{ name = "Toxic",     color = Color3.fromRGB(120, 220, 80) },
}

local Skin = { applied = nil, modelCache = {}, lastGun = nil }

local function isWeaponName(n)
	local nn = normalize(n)
	for _, w in ipairs(WEAPONS) do
		local wn = normalize(w)
		if wn ~= "" and (nn == wn or nn:find(wn, 1, true)) then return true end
	end
	return false
end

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

local function findGunModel(vm)
	if not vm then return nil end
	local best, bestScore = nil, -1
	for _, d in ipairs(vm:GetDescendants()) do
		if d:IsA("Model") then
			local n = lower(d.Name)
			if not (n:find("arm") or n:find("hand") or n:find("finger") or n:find("leg")) then
				local score = 0
				if isWeaponName(d.Name) then score += 10 end
				if d:FindFirstChild("Muzzle", true) then score += 5 end
				if d:FindFirstChild("Handle") then score += 2 end
				local parts = 0
				for _, p in ipairs(d:GetDescendants()) do
					if p:IsA("BasePart") then parts += 1 end
				end
				if parts > 0 then score += 1 end
				if score > bestScore then best, bestScore = d, score end
			end
		end
	end
	if best and bestScore >= 1 then return best end
	return nil
end

local function findWeaponModel(name)
	if Skin.modelCache[name] then
		local m = Skin.modelCache[name]
		if m and m.Parent then return m end
	end
	local target = normalize(name)
	for _, d in ipairs(RS:GetDescendants()) do
		if d:IsA("Model") and normalize(d.Name) == target and d:FindFirstChildWhichIsA("BasePart") then
			Skin.modelCache[name] = d
			return d
		end
	end
	return nil
end

local function paint(model, skinName)
	local skin
	for _, s in ipairs(SKINS) do
		if s.name == skinName then skin = s break end
	end
	if not skin then return end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			if skin.color then p.Color = skin.color end
			if skin.material then p.Material = skin.material end
		end
	end
end

local function clearSkin()
	local a = Skin.applied
	Skin.applied = nil
	if not a then return end
	if a.clone then a.clone:Destroy() end
	if a.motor then a.motor:Destroy() end
	if a.holder then a.holder:Destroy() end
	if a.gun and a.gun.Parent then
		for _, p in ipairs(a.gun:GetDescendants()) do
			if p:IsA("BasePart") then
				local v = a.orig and a.orig[p]
				p.Transparency = v or 0
			end
		end
	end
end

local function applySkin()
	local vm = findViewmodel()
	if not vm then return false end
	local gun = findGunModel(vm)
	if not gun then return false end

	clearSkin()

	local target = gun
	local swap = false

	if Config.SkinWeapon ~= "Current" then
		local src = findWeaponModel(Config.SkinWeapon)
		if src then
			local clone = src:Clone()
			local parts = {}
			for _, p in ipairs(clone:GetDescendants()) do
				if p:IsA("BasePart") then table.insert(parts, p) end
			end
			if #parts > 0 then
				local primary = clone.PrimaryPart or parts[1]
				clone.PrimaryPart = primary

				for _, p in ipairs(parts) do
					if p ~= primary then
						local wc = new("WeldConstraint", { Part0 = primary, Part1 = p, Parent = primary })
						wc.Name = "VW_Weld"
					end
				end

				local joint
				for _, d in ipairs(gun:GetDescendants()) do
					if (d:IsA("Motor6D") or d:IsA("Weld")) and d.Part1 and d.Part1:IsDescendantOf(gun) then
						joint = d
						break
					end
				end

				local holder = new("Folder", { Name = "VW_Skin", Parent = vm })
				clone.Parent = holder
				clone:PivotTo(gun:GetPivot())

				if joint and joint.Part0 then
					local m = new("Motor6D", {
						Name = "VW_SkinMotor",
						Part0 = joint.Part0,
						Part1 = primary,
						C0 = joint.C0,
						C1 = joint.C1,
						Parent = holder,
					})
					Skin.applied = { clone = clone, motor = m, holder = holder, gun = gun }
				else
					Skin.applied = { clone = clone, holder = holder, gun = gun }
				end

				local orig = {}
				for _, p in ipairs(gun:GetDescendants()) do
					if p:IsA("BasePart") then
						orig[p] = p.Transparency
						p.Transparency = 1
					end
				end
				Skin.applied.orig = orig
				target = clone
				swap = true
			end
		end
	end

	if not Skin.applied then Skin.applied = { gun = gun } end
	if Config.Skin ~= "Default" or swap then paint(target, Config.Skin) end
	Skin.lastGun = gun
	return true
end

-- ── бесконечные патроны ────────────────────────────────────────────
local Ammo = { holders = {}, max = {} }
local AMMO_PAT = "ammo|mag|clip|bullet|round|shell"

local function collectAmmo()
	Ammo.holders = {}
	local function scanAttr(obj)
		if not obj then return end
		for n, v in pairs(obj:GetAttributes()) do
			if typeof(v) == "number" and lower(n):match(AMMO_PAT) then
				table.insert(Ammo.holders, { obj = obj, kind = "attr", name = n })
			end
		end
	end
	local function scanValues(obj)
		if not obj then return end
		for _, d in ipairs(obj:GetChildren()) do
			if (d:IsA("NumberValue") or d:IsA("IntValue")) and lower(d.Name):match(AMMO_PAT) then
				table.insert(Ammo.holders, { obj = d, kind = "value", name = d.Name })
			end
		end
	end

	local vm = findViewmodel()
	if vm then
		for _, d in ipairs(vm:GetDescendants()) do
			scanAttr(d)
			scanValues(d)
		end
	end
	scanAttr(LP)
	scanValues(LP)
	local ch = LP.Character
	if ch then
		scanAttr(ch)
		scanValues(ch)
		local tool = ch:FindFirstChildOfClass("Tool")
		if tool then
			scanAttr(tool)
			scanValues(tool)
		end
	end
end

local function pinAmmo()
	for _, h in ipairs(Ammo.holders) do
		local cur
		if h.kind == "attr" then
			cur = h.obj:GetAttribute(h.name)
		else
			cur = h.obj.Value
		end
		if typeof(cur) == "number" then
			local key = h.name
			local mx = Ammo.max[key]
			if not mx or cur > mx then
				Ammo.max[key] = cur
			elseif cur < mx then
				if h.kind == "attr" then
					h.obj:SetAttribute(h.name, mx)
				else
					h.obj.Value = mx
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
	Size = UDim2.fromOffset(238, 388),
	Position = UDim2.new(0.5, -119, 0.5, -194),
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

local content = new("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -50),
	Position = UDim2.fromOffset(8, 44),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = Color3.fromRGB(60, 62, 76),
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = main,
})
new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })

local order = 0
local function section(title)
	order += 1
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Font = FONTB,
		TextSize = 10,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
		LayoutOrder = order,
		Parent = content,
	})
end

local function row(text)
	order += 1
	local r = new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = content,
	})
	new("TextLabel", {
		Size = UDim2.new(1, -46, 1, 0),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 12,
		TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = r,
	})
	return r
end

local function toggle(text, default, cb)
	local r = row(text)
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
	return function(v)
		state = v
		render()
		cb(v)
	end
end

local function slider(text, min, max, default, cb, fmt)
	order += 1
	local wrap = new("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = content,
	})
	local function labelFor(v)
		if fmt then return fmt(v) end
		return text .. ": " .. v
	end
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = labelFor(default),
		Parent = wrap,
	})
	local track = new("Frame", {
		Size = UDim2.new(1, -4, 0, 4),
		Position = UDim2.new(0, 2, 0, 22),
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

	local value = default
	local dragging = false

	local function set(fromX)
		local rel = clamp((fromX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		value = round(min + (max - min) * rel)
		fill.Size = UDim2.fromScale(rel, 1)
		lbl.Text = labelFor(value)
		cb(value)
	end

	local hit = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.new(0, 0, 0, 16),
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

local function dropdown(text, options, default, cb)
	order += 1
	local wrap = new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		Parent = content,
	})
	local head = new("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		Parent = wrap,
	})
	new("TextLabel", {
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 12,
		TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
		Parent = head,
	})
	local valueLbl = new("TextLabel", {
		Size = UDim2.new(0.5, -8, 1, 0),
		Position = UDim2.new(0.5, 8, 0, 0),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 11,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = default,
		Parent = head,
	})
	local list = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(17, 18, 23),
		BorderSizePixel = 0,
		Visible = false,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = wrap,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = list })
	new("UIListLayout", { Padding = UDim.new(0, 1), Parent = list })

	local open = false
	local function setOpen(v)
		open = v
		list.Visible = v
		list.Size = UDim2.new(1, 0, 0, v and math.min(#options * 22, 132) or 0)
	end

	for _, opt in ipairs(options) do
		local item = new("TextButton", {
			Size = UDim2.new(1, -6, 0, 21),
			BackgroundColor3 = Color3.fromRGB(17, 18, 23),
			BorderSizePixel = 0,
			Font = FONT,
			TextSize = 11,
			TextColor3 = MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "  " .. opt,
			Parent = list,
		})
		new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = item })
		item.MouseEnter:Connect(function() item.BackgroundColor3 = Color3.fromRGB(30, 32, 40) end)
		item.MouseLeave:Connect(function() item.BackgroundColor3 = Color3.fromRGB(17, 18, 23) end)
		item.MouseButton1Click:Connect(function()
			valueLbl.Text = opt
			setOpen(false)
			cb(opt)
		end)
	end

	local headBtn = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		Parent = head,
	})
	headBtn.MouseButton1Click:Connect(function() setOpen(not open) end)
end

-- наполнение меню
section("ВИЗУАЛЫ")
toggle("ESP противников", false, function(v)
	Config.ESP = v
	if not v then destroyAllESP() end
end)
toggle("Бокс / хайлайт", true, function(v) Config.ESPBox = v end)
toggle("Имя", true, function(v) Config.ESPName = v end)
toggle("Хелсбар", true, function(v) Config.ESPHealth = v end)
toggle("Оружие + дистанция", true, function(v) Config.ESPWeapon = v end)
toggle("Игнорить союзников", true, function(v)
	Config.IgnoreAllies = v
	destroyAllESP()
end)
slider("Дистанция ESP", 50, 1500, 600, function(v) Config.ESPDist = v end)

section("КАМЕРА")
toggle("FOV (отдаление)", false, function(v) setFOV(v) end)
slider("FOV множитель", 100, 200, 125, function(v)
	FOV.mult = v / 100
	if Config.FOVOn then refreshFOV() end
end, function(v) return "FOV: " .. v .. "%" end)
toggle("Не мешать зуму / оптике", true, function(v)
	Config.FOVProtect = v
	if Config.FOVOn then refreshFOV() end
end)

section("ВЫЖИВАНИЕ")
toggle("Self revive (H)", true, function(v) Config.ReviveKey = v end)
toggle("Авто-revive при падении", false, function(v) Config.AutoRevive = v end)

section("ПАТРОНЫ")
toggle("Бесконечный магазин", false, function(v)
	Config.InfAmmo = v
	if v then
		collectAmmo()
		notify("Магазин запинен")
	else
		Ammo.max = {}
		notify("Магазин отпущен")
	end
end)

section("СКИНЫ")
toggle("Включить скинченджер", false, function(v)
	Config.SkinOn = v
	if v then
		if applySkin() then notify("Скин применён") else notify("Видмодель не найдена", Color3.fromRGB(255, 120, 120)) end
	else
		clearSkin()
	end
end)
dropdown("Модель оружия", WEAPONS, "Current", function(v)
	Config.SkinWeapon = v
	if Config.SkinOn then
		if not applySkin() then notify("Модель не найдена в памяти", Color3.fromRGB(255, 120, 120)) end
	end
end)
dropdown("Скин", (function()
	local t = {}
	for _, s in ipairs(SKINS) do table.insert(t, s.name) end
	return t
end)(), "Default", function(v)
	Config.Skin = v
	if Config.SkinOn then applySkin() end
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
		main.Size = UDim2.fromOffset(238, 368)
		Tween:Create(main, TweenInfo.new(0.14), { Size = UDim2.fromOffset(238, 388) }):Play()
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
		plr.CharacterAdded:Connect(function() destroyESP(plr) end)
		plr.CharacterRemoving:Connect(function() destroyESP(plr) end)
	end
end

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function() destroyESP(plr) end)
	plr.CharacterRemoving:Connect(function() destroyESP(plr) end)
end)

Players.PlayerRemoving:Connect(function(plr)
	destroyESP(plr)
end)

LP.CharacterAdded:Connect(function()
	task.wait(0.6)
	clearSkin()
	Ammo.max = {}
	collectAmmo()
	if Config.SkinOn then applySkin() end
	if Config.FOVOn then refreshFOV() end
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	Camera = workspace.CurrentCamera
	if Config.FOVOn and Camera then refreshFOV() end
end)

-- ── главный цикл ───────────────────────────────────────────────────
local espAcc, ammoAcc, skinAcc, reviveAcc = 0, 0, 0, 0

RunService.RenderStepped:Connect(function(dt)
	espAcc += dt
	ammoAcc += dt
	skinAcc += dt
	reviveAcc += dt

	if espAcc >= 0.1 then
		espAcc = 0
		pcall(espTick)
	end

	if Config.InfAmmo and ammoAcc >= 0.033 then
		ammoAcc = 0
		if #Ammo.holders == 0 then collectAmmo() end
		pcall(pinAmmo)
	end

	if Config.SkinOn and skinAcc >= 0.4 then
		skinAcc = 0
		local vm = findViewmodel()
		local gun = findGunModel(vm)
		if gun and (gun ~= Skin.lastGun or not Skin.applied or (Skin.applied.clone and not Skin.applied.clone.Parent)) then
			pcall(applySkin)
		elseif gun then
			Skin.lastGun = gun
		end
	end

	if Config.AutoRevive and reviveAcc >= 0.8 then
		reviveAcc = 0
		if isDowned() then selfRevive(true) end
	end

	-- резервный режим FOV, если хук недоступен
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
