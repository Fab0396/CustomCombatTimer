-- CustomCombatTimer - Core.lua (Retail 12.0.1)
local ADDON_NAME = ...
local CCT = CreateFrame("Frame")
_G.CustomCombatTimer = CCT

-- Account-wide DB (this is what we use)
CustomCombatTimerDB = CustomCombatTimerDB or nil
-- Optional per-character DB (migration only; not used after import)
CustomCombatTimerDB_PC = CustomCombatTimerDB_PC or nil

local DB

local DEFAULTS = {
	enabled = true,
	inCombatOnly = true,
	showDecimals = false,

	timeFormat = "MMSS", -- "MMSS" (00:04), "MSS" (0:04), "SECONDS" (4)
	style = "MINIMAL",   -- "MINIMAL" or "BOX"

	textColor   = { 1, 1, 1, 1 },
	bgColor     = { 0, 0, 0, 0.35 },
	borderColor = { 0, 0, 0, 0.85 },

	previewInOptions = false,

	fontMode = "BUILTIN", -- "BUILTIN" or "LSM"
	fontKey  = "FRIZQT__",
	fontSize = 18,
	padding  = 8,

	bg = true,
	border = true,
	borderSize = 2,

	locked = false,

	pos = { point = "CENTER", x = 0, y = 0 },

	attach = {
		enabled = false,
		selector = "", -- paste from /fstack: "Name: <frame>"
		point = "CENTER",
		relativePoint = "CENTER",
		x = 0,
		y = 0,
		history = {},
	},

	minimap = {
		hide = false,
		angle = 220,
	},
}

local BUILTIN_FONTS = {
	FRIZQT__ = "Fonts\\FRIZQT__.TTF",
	ARIALN   = "Fonts\\ARIALN.TTF",
	MORPHEUS = "Fonts\\MORPHEUS.TTF",
	SKURRI   = "Fonts\\SKURRI.TTF",
}

-- ------------------------------------------------------------
-- Utilities
-- ------------------------------------------------------------
local function CopyDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			CopyDefaults(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local function DeepCopyInto(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			DeepCopyInto(dst[k], v)
		else
			dst[k] = v
		end
	end
end

local function Trim(s)
	s = tostring(s or "")
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function Clamp01(x)
	x = tonumber(x) or 0
	if x < 0 then return 0 end
	if x > 1 then return 1 end
	return x
end

local function ClampHistory()
	local h = DB.attach.history
	if type(h) ~= "table" then DB.attach.history = {}; return end
	for i = #h, 11, -1 do table.remove(h, i) end
end

local function PushHistory(name)
	if not name or name == "" then return end
	local h = DB.attach.history
	for i = #h, 1, -1 do
		if h[i] == name then table.remove(h, i) end
	end
	table.insert(h, 1, name)
	ClampHistory()
end

function CCT:Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cffFFD200Custom Combat Timer:|r " .. tostring(msg))
end

function CCT:AnnounceEnabled()
	self:Print(DB.enabled and "|cff00ff00Enabled|r" or "|cffff4040Disabled|r")
end

local function GetLSM()
	local ok, LibStub = pcall(function() return LibStub end)
	if not ok or not LibStub then return nil end
	return LibStub("LibSharedMedia-3.0", true)
end

local function ResolveFontPath()
	local fallback = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	if DB.fontMode == "BUILTIN" then
		return BUILTIN_FONTS[DB.fontKey] or fallback
	end
	local LSM = GetLSM()
	if LSM and DB.fontKey and DB.fontKey ~= "" then
		local path = LSM:Fetch("font", DB.fontKey, true)
		if path and path ~= "" then return path end
	end
	DB.fontMode = "BUILTIN"
	DB.fontKey = "FRIZQT__"
	return BUILTIN_FONTS.FRIZQT__ or fallback
end

local function EnsureFontIsValid(fs)
	local path = select(1, fs:GetFont())
	if path and path ~= "" then return end
	local ok = fs:SetFont("Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
	if not ok then fs:SetFontObject(GameFontHighlightSmall) end
end

-- ------------------------------------------------------------
-- Timer Frame (visual)
-- ------------------------------------------------------------
local Timer = CreateFrame("Frame", "CustomCombatTimerFrame", UIParent)
CCT.Timer = Timer
Timer:SetClampedToScreen(true)
Timer:SetMovable(true)
Timer:EnableMouse(true)
Timer:RegisterForDrag("LeftButton")

Timer.bg = Timer:CreateTexture(nil, "BACKGROUND")
Timer.bg:SetAllPoints()
Timer.bg:SetColorTexture(0, 0, 0, 1)

Timer.text = Timer:CreateFontString(nil, "OVERLAY")
Timer.text:SetPoint("CENTER", 0, 0)
Timer.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
Timer.text:SetText("00:00")

Timer.border = {}
for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
	local t = Timer:CreateTexture(nil, "BORDER")
	t:SetColorTexture(1, 1, 1, 1)
	Timer.border[side] = t
end

local function AutoSizeToText()
	local pad = tonumber(DB.padding) or 8
	local w = (Timer.text:GetStringWidth() or 60) + pad * 2 + 6
	local h = (Timer.text:GetStringHeight() or 18) + pad + 6
	if w < 50 then w = 50 end
	if h < 22 then h = 22 end
	Timer:SetSize(w, h)
end

local function ApplyBackground()
	if not DB.bg then
		Timer.bg:Hide()
		return
	end
	local c = DB.bgColor or {0,0,0,0.35}
	local r,g,b,a = Clamp01(c[1]), Clamp01(c[2]), Clamp01(c[3]), Clamp01(c[4])
	Timer.bg:SetColorTexture(r, g, b, 1)
	Timer.bg:SetAlpha(a)
	Timer.bg:Show()
end

local function ApplyBorder()
	for _, t in pairs(Timer.border) do t:Hide() end
	if not DB.border then return end

	local thickness = tonumber(DB.borderSize) or 2
	if thickness <= 0 then return end

	local c = DB.borderColor or {0,0,0,0.85}
	local r,g,b,a = Clamp01(c[1]), Clamp01(c[2]), Clamp01(c[3]), Clamp01(c[4])
	for _, t in pairs(Timer.border) do
		t:SetColorTexture(r, g, b, a)
	end

	local top = Timer.border.TOP
	local bot = Timer.border.BOTTOM
	local lef = Timer.border.LEFT
	local rig = Timer.border.RIGHT

	top:ClearAllPoints()
	top:SetPoint("TOPLEFT", Timer, "TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", Timer, "TOPRIGHT", 0, 0)
	top:SetHeight(thickness); top:Show()

	bot:ClearAllPoints()
	bot:SetPoint("BOTTOMLEFT", Timer, "BOTTOMLEFT", 0, 0)
	bot:SetPoint("BOTTOMRIGHT", Timer, "BOTTOMRIGHT", 0, 0)
	bot:SetHeight(thickness); bot:Show()

	lef:ClearAllPoints()
	lef:SetPoint("TOPLEFT", Timer, "TOPLEFT", 0, 0)
	lef:SetPoint("BOTTOMLEFT", Timer, "BOTTOMLEFT", 0, 0)
	lef:SetWidth(thickness); lef:Show()

	rig:ClearAllPoints()
	rig:SetPoint("TOPRIGHT", Timer, "TOPRIGHT", 0, 0)
	rig:SetPoint("BOTTOMRIGHT", Timer, "BOTTOMRIGHT", 0, 0)
	rig:SetWidth(thickness); rig:Show()
end

local function ApplyAppearance()
	local size = tonumber(DB.fontSize) or 18
	local ok = Timer.text:SetFont(ResolveFontPath(), size, "OUTLINE")
	if not ok then ok = Timer.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "OUTLINE") end
	if not ok then Timer.text:SetFontObject(GameFontHighlightSmall) end
	EnsureFontIsValid(Timer.text)

	local tc = DB.textColor or {1,1,1,1}
	Timer.text:SetTextColor(Clamp01(tc[1]), Clamp01(tc[2]), Clamp01(tc[3]), Clamp01(tc[4]))

	if DB.style == "MINIMAL" then
		Timer.text:SetShadowColor(0, 0, 0, 0.9)
		Timer.text:SetShadowOffset(1, -1)
	else
		Timer.text:SetShadowColor(0, 0, 0, 0)
		Timer.text:SetShadowOffset(0, 0)
	end

	ApplyBackground()
	ApplyBorder()
	AutoSizeToText()
end

local function SavePosition()
	if DB.attach.enabled then return end
	local point, _, _, x, y = Timer:GetPoint(1)
	if point then
		DB.pos.point = point
		DB.pos.x = math.floor((x or 0) + 0.5)
		DB.pos.y = math.floor((y or 0) + 0.5)
	end
end

Timer:SetScript("OnDragStart", function(self)
	if not DB or DB.locked or DB.attach.enabled then return end
	self:StartMoving() -- allow in combat
end)

Timer:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
	if DB then SavePosition() end
end)

-- ------------------------------------------------------------
-- Driver (keeps updates running even while Timer is hidden)
-- ------------------------------------------------------------
local Driver = CreateFrame("Frame")
CCT.Driver = Driver

local combatActive = false
local combatStart = 0
local groupCache = false
local nextGroupCheck = 0

local function IsGroupInCombatCached(now)
	if now < nextGroupCheck then return groupCache end
	nextGroupCheck = now + 0.20

	groupCache = false
	if not IsInGroup() then return false end

	if IsInRaid() then
		local n = GetNumGroupMembers() or 0
		for i = 1, n do
			local unit = "raid"..i
			if UnitExists(unit) and UnitAffectingCombat(unit) then groupCache = true; return true end
		end
	else
		local n = GetNumSubgroupMembers() or 0
		for i = 1, n do
			local unit = "party"..i
			if UnitExists(unit) and UnitAffectingCombat(unit) then groupCache = true; return true end
		end
	end
	return false
end

local preview = false
function CCT:SetPreview(on)
	preview = not not on
	self:ForceUpdate()
end

local function GetEffectiveCombat(now)
	if UnitAffectingCombat("player") then return true end
	if UnitIsDeadOrGhost("player") then
		return IsGroupInCombatCached(now)
	end
	return false
end

local function FormatElapsed(t)
	local fmt = DB.timeFormat or "MMSS"
	if fmt == "MMSS" then
		local m = math.floor(t / 60)
		local s = t - (m * 60)
		if DB.showDecimals then
			return string.format("%02d:%04.1f", m, s)
		else
			return string.format("%02d:%02d", m, math.floor(s + 0.00001))
		end
	elseif fmt == "MSS" then
		local m = math.floor(t / 60)
		local s = t - (m * 60)
		if DB.showDecimals then
			return string.format("%d:%04.1f", m, s)
		else
			return string.format("%d:%02d", m, math.floor(s + 0.00001))
		end
	else
		if DB.showDecimals then return string.format("%.1f", t) end
		return tostring(math.floor(t + 0.00001))
	end
end

local function ShouldShow(effectiveCombat)
	if not DB.enabled then return false end
	if preview then return true end
	if DB.inCombatOnly then return effectiveCombat end
	return true
end

local lastInt = -1
local function UpdateText(now)
	EnsureFontIsValid(Timer.text)

	local effective = GetEffectiveCombat(now)

	if effective and not combatActive then
		combatActive = true
		combatStart = now
		lastInt = -1
	elseif (not effective) and combatActive then
		combatActive = false
		lastInt = -1
	end

	if not ShouldShow(effective) then
		Timer:Hide()
		return
	end

	Timer:Show()

	local t = combatActive and (now - combatStart) or 0

	if not DB.showDecimals then
		local ti = math.floor(t + 0.00001)
		if ti == lastInt then return end
		lastInt = ti
	end

	Timer.text:SetText(FormatElapsed(t))
	AutoSizeToText()
end

function CCT:ForceUpdate()
	if not DB then return end
	lastInt = -1
	UpdateText(GetTime())
end

local accum = 0
Driver:SetScript("OnUpdate", function(_, elapsed)
	if not DB then return end
	accum = accum + elapsed
	local step = DB.showDecimals and 0.10 or 0.20
	if accum < step then return end
	accum = 0
	UpdateText(GetTime())
end)

-- ------------------------------------------------------------
-- Attachment (/fstack selector)
-- ------------------------------------------------------------
local attachTicker
CCT.lastAttachStatus = "Detached"
CCT._attachTarget = nil
CCT._attachKey = nil
CCT._pendingAttachAfterCombat = false

local function StopAttachTicker()
	if attachTicker then attachTicker:Cancel(); attachTicker = nil end
end

local function FindFrameByNameAnywhere(name)
	local f = EnumerateFrames()
	while f do
		if f.GetName and f:GetName() == name then return f end
		f = EnumerateFrames(f)
	end
	return nil
end

local function FindFrameByDebugContains(key)
	local f = EnumerateFrames()
	while f do
		if f.GetDebugName then
			local ok, dn = pcall(f.GetDebugName, f)
			if ok and dn and dn:find(key, 1, true) then return f end
		end
		f = EnumerateFrames(f)
	end
	return nil
end

function CCT:NormalizeFStackSelector(raw)
	raw = Trim(raw)
	if raw == "" then return "" end
	raw = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	raw = raw:gsub("^Name:%s*", "")
	raw = raw:gsub("^Frame:%s*", "")
	raw = raw:gsub("^Object:%s*", "")
	raw = raw:gsub("^Parent:%s*", "")
	raw = Trim(raw):gsub("[\"']", "")
	local first = raw:match("^([^%s]+)")
	return Trim(first or raw)
end

function CCT:SetAttachSelector(raw)
	DB.attach.selector = self:NormalizeFStackSelector(raw)
	self._attachTarget = nil
	self._attachKey = nil
	self:ApplyAll()
end

function CCT:GetAttachKey()
	return Trim(DB.attach.selector)
end

function CCT:ResolveAttachTarget()
	local key = self:GetAttachKey()
	if key == "" then return nil end

	if self._attachTarget and self._attachKey == key then
		return self._attachTarget
	end

	local t = _G[key]
	if t then self._attachTarget, self._attachKey = t, key; return t end

	t = FindFrameByNameAnywhere(key)
	if t then self._attachTarget, self._attachKey = t, key; return t end

	t = FindFrameByDebugContains(key)
	if t then self._attachTarget, self._attachKey = t, key; return t end

	return nil
end

local function StartAttachRetry()
	StopAttachTicker()
	local tries = 0
	attachTicker = C_Timer.NewTicker(0.5, function()
		tries = tries + 1
		if CCT:AttachNow(true) then StopAttachTicker(); return end
		if tries >= 40 then
			CCT.lastAttachStatus = "Frame not found (timeout)."
			if CCT.Options and CCT.Options.UpdateStatus then CCT.Options:UpdateStatus() end
			StopAttachTicker()
		end
	end)
end

function CCT:AttachNow(silent)
	if not DB then return false end
	if not DB.attach.enabled then
		self.lastAttachStatus = "Detached"
		return true
	end

	if InCombatLockdown() then
		self.lastAttachStatus = "Deferred (in combat)"
		self._pendingAttachAfterCombat = true
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		if self.Options and self.Options.UpdateStatus then self.Options:UpdateStatus() end
		return false
	end

	self._pendingAttachAfterCombat = false
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")

	local key = self:GetAttachKey()
	if key == "" then
		self.lastAttachStatus = "No /fstack selector set."
		if not silent then self:Print("Attach failed: No /fstack selector set.") end
		if self.Options and self.Options.UpdateStatus then self.Options:UpdateStatus() end
		return false
	end

	local target = self:ResolveAttachTarget()
	if not target then
		self.lastAttachStatus = ("Waiting for: %s"):format(key)
		if not silent then self:Print(("Frame '%s' not found yet. Retrying..."):format(key)) end
		StartAttachRetry()
		if self.Options and self.Options.UpdateStatus then self.Options:UpdateStatus() end
		return false
	end

	Timer:ClearAllPoints()
	Timer:SetPoint(
		DB.attach.point or "CENTER",
		target,
		DB.attach.relativePoint or "CENTER",
		tonumber(DB.attach.x) or 0,
		tonumber(DB.attach.y) or 0
	)

	self.lastAttachStatus = ("Attached: %s"):format(key)
	PushHistory(key)

	if self.Options and self.Options.UpdateStatus then self.Options:UpdateStatus() end
	return true
end

-- ------------------------------------------------------------
-- Apply / Toggle
-- ------------------------------------------------------------
function CCT:ApplyAll()
	if not DB then return end

	ApplyAppearance()

	if DB.attach.enabled then
		self:AttachNow(true)
	else
		StopAttachTicker()
		self._attachTarget, self._attachKey = nil, nil
		self._pendingAttachAfterCombat = false
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")

		Timer:ClearAllPoints()
		Timer:SetPoint(DB.pos.point or "CENTER", UIParent, DB.pos.point or "CENTER", DB.pos.x or 0, DB.pos.y or 0)
		self.lastAttachStatus = "Detached"
	end

	if self.RefreshMinimap then self:RefreshMinimap() end
	if self.Options and self.Options.UpdateStatus then self.Options:UpdateStatus() end

	self:ForceUpdate()
end

function CCT:SetEnabled(on, announce)
	DB.enabled = not not on
	self:ApplyAll()
	if announce then self:AnnounceEnabled() end
end

function CCT:EnsureOptions()
	if self.Options then return end
	if self.BuildOptions then self:BuildOptions() end
end

function CCT:ToggleOptions()
	self:EnsureOptions()
	if self.Options and self.Options.Toggle then self.Options:Toggle() end
end

SLASH_CUSTOMCOMBATTIMER1 = "/cct"
SlashCmdList.CUSTOMCOMBATTIMER = function(msg)
	msg = (msg or ""):lower()
	if msg == "toggle" then
		CCT:SetEnabled(not DB.enabled, true)
	else
		CCT:ToggleOptions()
	end
end

-- Events
CCT:SetScript("OnEvent", function(self, event, ...)
	if event == "ADDON_LOADED" then
		local name = ...
		if name ~= ADDON_NAME then return end

		CustomCombatTimerDB = CustomCombatTimerDB or {}
		CopyDefaults(CustomCombatTimerDB, DEFAULTS)
		DB = CustomCombatTimerDB
		CopyDefaults(DB, DEFAULTS)

		-- One-time migration:
		-- If there are old per-character settings in CustomCombatTimerDB_PC, copy them into account-wide DB once.
		if not DB.__accountWideMigrated and type(CustomCombatTimerDB_PC) == "table" and next(CustomCombatTimerDB_PC) then
			DeepCopyInto(DB, CustomCombatTimerDB_PC)
			DB.__accountWideMigrated = true
			CCT:Print("Imported per-character settings into account-wide settings.")
		end

		ClampHistory()
		ApplyAppearance()
		self:ApplyAll()
		return
	end

	if event == "PLAYER_LOGIN" then
		if self.InitMinimap then self:InitMinimap() end
		self:EnsureOptions()
		self:ApplyAll()
		return
	end

	if event == "PLAYER_REGEN_ENABLED" then
		if DB and DB.attach.enabled and self._pendingAttachAfterCombat then
			self:AttachNow(true)
			self:ApplyAll()
		end
		return
	end

	if event == "PLAYER_ENTERING_WORLD" or event == "UI_SCALE_CHANGED" or event == "GROUP_ROSTER_UPDATE" then
		if DB and DB.attach.enabled then
			self._attachTarget, self._attachKey = nil, nil
			self:AttachNow(true)
		end
	end
end)

CCT:RegisterEvent("ADDON_LOADED")
CCT:RegisterEvent("PLAYER_LOGIN")
CCT:RegisterEvent("PLAYER_ENTERING_WORLD")
CCT:RegisterEvent("UI_SCALE_CHANGED")
CCT:RegisterEvent("GROUP_ROSTER_UPDATE")
