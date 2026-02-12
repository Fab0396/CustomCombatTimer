-- CustomCombatTimer - Options.lua (flat window + checkbox alignment fixes)
local CCT = _G.CustomCombatTimer
if not CCT then return end

local function DB() return _G.CustomCombatTimerDB end

local BUILTIN_FONT_LABELS = {
	FRIZQT__ = "Friz Quadrata (default)",
	ARIALN   = "Arial",
	MORPHEUS = "Morpheus",
	SKURRI   = "Skurri",
}

local POINTS = {
	"TOPLEFT","TOP","TOPRIGHT",
	"LEFT","CENTER","RIGHT",
	"BOTTOMLEFT","BOTTOM","BOTTOMRIGHT",
}

-- ------------------------------------------------------------
-- Theme (BuffSwipeToggle-ish)
-- ------------------------------------------------------------
local THEME = {
	accent     = { 1.0, 0.82, 0.0, 1.0 },   -- gold
	text       = { 0.92, 0.92, 0.92, 1.0 }, -- light
	windowBg   = { 0.04, 0.04, 0.04, 0.96 },
	headerBg   = { 0.06, 0.06, 0.06, 0.98 },
	panelBg    = { 0.08, 0.08, 0.08, 0.95 },
	panelBg2   = { 0.06, 0.06, 0.06, 0.92 },
	border     = { 0.0,  0.0,  0.0,  1.0 },

	btnBg      = { 0.14, 0.14, 0.14, 0.95 },
	btnHover   = { 1.0,  1.0,  1.0,  0.06 },
	btnDown    = { 0.0,  0.0,  0.0,  0.18 },
	btnSel     = { 1.0,  0.82, 0.0,  0.10 },

	editBg     = { 0.10, 0.10, 0.10, 0.95 },
	editBorder = { 0.0,  0.0,  0.0,  1.0 },
	editFocus  = { 1.0,  0.82, 0.0,  0.35 },
}

local function SetFSColor(fs, c)
	if fs and c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
end

local function ApplyGoldToCheckbox(cb)
	if cb and cb.Text then
		cb.Text:SetTextColor(THEME.accent[1], THEME.accent[2], THEME.accent[3], 1)
	end
end

local function NormalizeCheckbox(cb, labelOnRight)
	-- Make checkbox + label align cleanly (no odd offsets)
	cb:SetSize(24, 24)
	cb:SetHitRectInsets(-6, -6, -6, -6)

	if cb.Text then
		cb.Text:ClearAllPoints()
		if labelOnRight == false then
			-- label on LEFT of checkbox
			cb.Text:SetPoint("RIGHT", cb, "LEFT", -6, 0)
		else
			-- label on RIGHT of checkbox
			cb.Text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
		end
	end
end

-- ------------------------------------------------------------
-- Helpers
-- ------------------------------------------------------------
local function GetLSM()
	local ok, LibStub = pcall(function() return LibStub end)
	if not ok or not LibStub then return nil end
	return LibStub("LibSharedMedia-3.0", true)
end

local function ClampNumber(v, minV, maxV)
	v = tonumber(v) or 0
	if v < minV then return minV end
	if v > maxV then return maxV end
	return v
end

local function MakePanel(parent, bg)
	local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
	f:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	local c = bg or THEME.panelBg
	f:SetBackdropColor(c[1], c[2], c[3], c[4])
	f:SetBackdropBorderColor(THEME.border[1], THEME.border[2], THEME.border[3], THEME.border[4])
	return f
end

local function MakeSection(parent, title)
	local f = MakePanel(parent, THEME.panelBg)
	f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	f.title:SetPoint("TOPLEFT", 12, -10)
	f.title:SetText(title)
	SetFSColor(f.title, THEME.accent)

	f.tint = f:CreateTexture(nil, "BACKGROUND")
	f.tint:SetAllPoints()
	f.tint:SetColorTexture(THEME.panelBg2[1], THEME.panelBg2[2], THEME.panelBg2[3], THEME.panelBg2[4])

	return f
end

local function MakePageTitle(parent, text)
	local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	fs:SetPoint("TOPLEFT", 16, -14)
	fs:SetText(text)
	SetFSColor(fs, THEME.accent)
	return fs
end

local function MakeText(parent, text, fontObj, x, y, color)
	local fs = parent:CreateFontString(nil, "ARTWORK", fontObj or "GameFontNormal")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetText(text)
	SetFSColor(fs, color or THEME.text)
	return fs
end

local function MakeCheckbox(parent, label, x, y, onChanged)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetPoint("TOPLEFT", x, y)
	cb.Text:SetText(label)
	ApplyGoldToCheckbox(cb)
	NormalizeCheckbox(cb, true)
	cb:SetScript("OnClick", function(self)
		onChanged(self:GetChecked() and true or false)
	end)
	return cb
end

local function MakeFlatButton(parent, text, x, y, w, h, onClick)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetPoint("TOPLEFT", x, y)
	b:SetSize(w, h)

	b:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	b:SetBackdropColor(THEME.btnBg[1], THEME.btnBg[2], THEME.btnBg[3], THEME.btnBg[4])
	b:SetBackdropBorderColor(THEME.border[1], THEME.border[2], THEME.border[3], THEME.border[4])

	local fs = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fs:SetPoint("CENTER", 0, 0)
	fs:SetText(text)
	SetFSColor(fs, THEME.accent)

	b.hl = b:CreateTexture(nil, "HIGHLIGHT")
	b.hl:SetAllPoints()
	b.hl:SetColorTexture(THEME.btnHover[1], THEME.btnHover[2], THEME.btnHover[3], THEME.btnHover[4])

	b.down = b:CreateTexture(nil, "ARTWORK")
	b.down:SetAllPoints()
	b.down:SetColorTexture(THEME.btnDown[1], THEME.btnDown[2], THEME.btnDown[3], THEME.btnDown[4])
	b.down:Hide()

	b:SetScript("OnMouseDown", function(self) self.down:Show() end)
	b:SetScript("OnMouseUp", function(self) self.down:Hide() end)
	b:SetScript("OnHide", function(self) self.down:Hide() end)

	if onClick then b:SetScript("OnClick", onClick) end
	return b
end

-- Flat editbox (no Blizzard InputBoxTemplate)
local function MakeFlatEditBox(parent, x, y, w, h)
	local eb = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
	eb:SetAutoFocus(false)
	eb:SetPoint("TOPLEFT", x, y)
	eb:SetSize(w, h or 22)
	eb:SetTextInsets(8, 8, 0, 0)

	eb:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	eb:SetBackdropColor(THEME.editBg[1], THEME.editBg[2], THEME.editBg[3], THEME.editBg[4])
	eb:SetBackdropBorderColor(THEME.editBorder[1], THEME.editBorder[2], THEME.editBorder[3], THEME.editBorder[4])

	eb:SetFontObject(ChatFontNormal)
	eb:SetTextColor(1, 1, 1, 1)

	eb:SetScript("OnEditFocusGained", function(self)
		self:SetBackdropBorderColor(THEME.editFocus[1], THEME.editFocus[2], THEME.editFocus[3], THEME.editFocus[4])
	end)
	eb:SetScript("OnEditFocusLost", function(self)
		self:SetBackdropBorderColor(THEME.editBorder[1], THEME.editBorder[2], THEME.editBorder[3], THEME.editBorder[4])
	end)

	eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	return eb
end

local function MakeNumberBox(parent, x, y, w, onCommit)
	local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	eb:SetAutoFocus(false)
	eb:SetPoint("TOPLEFT", x, y)
	eb:SetSize(w, 20)
	eb:SetJustifyH("CENTER")

	local function Commit()
		local raw = (eb:GetText() or ""):gsub(",", ".")
		local n = tonumber(raw)
		if n == nil then return end
		onCommit(n)
	end
	eb:SetScript("OnEnterPressed", function(self) self:ClearFocus(); Commit() end)
	eb:SetScript("OnEditFocusLost", Commit)
	eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	return eb
end

local function MakeDropdown(parent, label, x, y, width)
	local l = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	l:SetPoint("TOPLEFT", x, y)
	l:SetText(label)
	SetFSColor(l, THEME.accent)

	local dd = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
	dd:SetPoint("TOPLEFT", x - 14, y - 22)
	UIDropDownMenu_SetWidth(dd, width)
	UIDropDownMenu_SetText(dd, "")
	return dd
end

local function SetDropdown(dd, items, getValue, setValue)
	UIDropDownMenu_Initialize(dd, function(_, level)
		local info = UIDropDownMenu_CreateInfo()
		for _, it in ipairs(items) do
			info.text = it.text
			info.value = it.value
			info.checked = (getValue() == it.value)
			info.func = function(btn)
				setValue(btn.value)
				UIDropDownMenu_SetText(dd, it.text)
			end
			UIDropDownMenu_AddButton(info, level)
		end
	end)

	local cur = getValue()
	for _, it in ipairs(items) do
		if it.value == cur then
			UIDropDownMenu_SetText(dd, it.text)
			return
		end
	end
	if items[1] then UIDropDownMenu_SetText(dd, items[1].text) end
end

local function MakeSliderRow(parent, label, x, y, minV, maxV, step, onChanged)
	local lab = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	lab:SetPoint("TOPLEFT", x, y)
	lab:SetText(label)
	SetFSColor(lab, THEME.accent)

	local slider = CreateFrame("Slider", nil, parent, "UISliderTemplate")
	slider:SetPoint("TOPLEFT", x, y - 18)
	slider:SetSize(330, 18)
	slider:SetMinMaxValues(minV, maxV)
	slider:SetValueStep(step)
	slider:SetObeyStepOnDrag(true)

	local box = MakeNumberBox(parent, x + 340, y - 16, 70, function(val)
		val = ClampNumber(val, minV, maxV)
		if step and step > 0 then val = math.floor(val / step + 0.5) * step end
		slider:SetValue(val)
	end)

	slider:SetScript("OnValueChanged", function(_, value)
		if step and step > 0 then value = math.floor(value / step + 0.5) * step end
		box:SetText(tostring(value))
		onChanged(value)
	end)

	return slider, box, lab
end

local function OpenColorPickerRGBA(r, g, b, a, onApply)
	r, g, b, a = r or 1, g or 1, b or 1, a or 1
	if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then
		onApply(r, g, b, a)
		return
	end

	local function ReadRGBA()
		local nr, ng, nb = ColorPickerFrame:GetColorRGB()
		local na = a
		if ColorPickerFrame.GetColorAlpha then na = ColorPickerFrame:GetColorAlpha() end
		return nr, ng, nb, na
	end

	local function Apply()
		local nr, ng, nb, na = ReadRGBA()
		onApply(nr, ng, nb, na)
	end

	local function Cancel()
		local pv = ColorPickerFrame.previousValues
		if pv then onApply(pv.r or r, pv.g or g, pv.b or b, pv.a or a) else onApply(r,g,b,a) end
	end

	ColorPickerFrame:SetupColorPickerAndShow({
		r = r, g = g, b = b,
		opacity = a,
		hasOpacity = true,
		swatchFunc = Apply,
		opacityFunc = Apply,
		cancelFunc = Cancel,
	})
end

local function ToggleFStack()
	if ToggleFrameStack then ToggleFrameStack(); return end
	if not FrameStackTooltip_Toggle then UIParentLoadAddOn("Blizzard_DebugTools") end
	if FrameStackTooltip_Toggle then FrameStackTooltip_Toggle() end
end

-- ------------------------------------------------------------
-- Options Frame
-- ------------------------------------------------------------
function CCT:BuildOptions()
	if self.Options then return end

	-- Flat custom window (no Blizzard border)
	local Opt = CreateFrame("Frame", "CustomCombatTimerOptionsFrame", UIParent, "BackdropTemplate")
	Opt:SetSize(980, 660)
	Opt:SetPoint("CENTER")
	Opt:SetFrameStrata("DIALOG")
	Opt:SetClampedToScreen(true)
	Opt:Hide()

	Opt:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1,
		insets = { left = 1, right = 1, top = 1, bottom = 1 },
	})
	Opt:SetBackdropColor(THEME.windowBg[1], THEME.windowBg[2], THEME.windowBg[3], THEME.windowBg[4])
	Opt:SetBackdropBorderColor(THEME.border[1], THEME.border[2], THEME.border[3], THEME.border[4])

	Opt:SetMovable(true)
	Opt:EnableMouse(true)
	Opt:RegisterForDrag("LeftButton")
	Opt:SetScript("OnDragStart", function(self) self:StartMoving() end)
	Opt:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

	-- Header bar
	local header = MakePanel(Opt, THEME.headerBg)
	header:SetPoint("TOPLEFT", 1, -1)
	header:SetPoint("TOPRIGHT", -1, -1)
	header:SetHeight(30)
	header:SetFrameLevel(Opt:GetFrameLevel() + 5)

	local title = header:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	title:SetPoint("LEFT", 12, 0)
	title:SetText("Custom Combat Timer")
	SetFSColor(title, THEME.accent)

	-- Flat close button
	local closeBtn = MakeFlatButton(header, "X", 0, 0, 26, 22, function() Opt:Hide() end)
	closeBtn:ClearAllPoints()
	closeBtn:SetPoint("RIGHT", -8, 0)
	closeBtn:SetFrameLevel(header:GetFrameLevel() + 2)

	-- Minimap checkbox (aligned)
	Opt.quickMini = CreateFrame("CheckButton", nil, header, "UICheckButtonTemplate")
	Opt.quickMini.Text:SetText("Minimap")
	ApplyGoldToCheckbox(Opt.quickMini)
	NormalizeCheckbox(Opt.quickMini, false) -- label on LEFT looks cleaner in the header
	Opt.quickMini:ClearAllPoints()
	Opt.quickMini:SetPoint("RIGHT", closeBtn, "LEFT", -18, 0)
	Opt.quickMini:SetScript("OnClick", function(self)
		local db = DB(); if not db then return end
		db.minimap.hide = not self:GetChecked()
		if CCT.RefreshMinimap then CCT:RefreshMinimap() end
	end)

	-- status bar
	local statusBar = MakePanel(Opt, {0.05, 0.05, 0.05, 0.95})
	statusBar:SetPoint("BOTTOMLEFT", 10, 10)
	statusBar:SetPoint("BOTTOMRIGHT", -10, 10)
	statusBar:SetHeight(34)

	local statusText = statusBar:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	statusText:SetPoint("LEFT", 12, 0)
	statusText:SetText("Status: ...")

	local attachText = statusBar:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	attachText:SetPoint("LEFT", statusText, "RIGHT", 18, 0)
	attachText:SetText("Attach: ...")
	SetFSColor(attachText, THEME.text)

	local hintText = statusBar:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hintText:SetPoint("RIGHT", -12, 0)
	hintText:SetText("/cct   |   /cct toggle")
	SetFSColor(hintText, THEME.text)

	function Opt:UpdateStatus()
		local db = DB()
		if not db then return end
		statusText:SetText(("Status: %s"):format(db.enabled and "|cff00ff00Enabled|r" or "|cffff4040Disabled|r"))
		local a = (db.attach.enabled and (CCT.lastAttachStatus or "Attaching...")) or "Detached"
		attachText:SetText("Attach: " .. a)
	end

	-- layout: nav + host
	local nav = MakePanel(Opt)
	nav:SetPoint("TOPLEFT", 10, -42)
	nav:SetPoint("BOTTOMLEFT", 10, 44)
	nav:SetWidth(250)

	local navTitle = nav:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	navTitle:SetPoint("TOPLEFT", 12, -10)
	navTitle:SetText("Categories")
	SetFSColor(navTitle, THEME.accent)

	local host = MakePanel(Opt)
	host:SetPoint("TOPLEFT", nav, "TOPRIGHT", 10, 0)
	host:SetPoint("BOTTOMRIGHT", Opt, "BOTTOMRIGHT", -10, 44)

	local pages, navButtons = {}, {}
	local currentKey

	local function CreatePage(key, titleText)
		local p = CreateFrame("Frame", nil, host)
		p:SetAllPoints()
		p:Hide()
		MakePageTitle(p, titleText)
		pages[key] = p
		return p
	end

	local function SetNavSelected(key)
		for k, b in pairs(navButtons) do
			b.sel:SetShown(k == key)
		end
	end

	local function ShowPage(key)
		if currentKey == key then return end
		if currentKey and pages[currentKey] then pages[currentKey]:Hide() end
		currentKey = key
		if pages[key] then pages[key]:Show() end
		SetNavSelected(key)
	end

	local function AddNavButton(key, text, yOff)
		local b = MakeFlatButton(nav, text, 12, yOff, 226, 26, function() ShowPage(key) end)
		b.sel = b:CreateTexture(nil, "BORDER")
		b.sel:SetAllPoints()
		b.sel:SetColorTexture(THEME.btnSel[1], THEME.btnSel[2], THEME.btnSel[3], THEME.btnSel[4])
		b.sel:Hide()
		navButtons[key] = b
		return b
	end

	-- ------------------------------------------------------------
	-- DISPLAY
	-- ------------------------------------------------------------
	local pDisplay = CreatePage("display", "Display")
	do
		local general = MakeSection(pDisplay, "General")
		general:SetPoint("TOPLEFT", 14, -54)
		general:SetPoint("TOPRIGHT", pDisplay, "TOPRIGHT", -14, -54)
		general:SetHeight(155)

		local cbEnabled   = MakeCheckbox(general, "Enable timer", 16, -38, function(v) CCT:SetEnabled(v, true) end)
		local cbCombat    = MakeCheckbox(general, "Only show in combat", 16, -66, function(v) DB().inCombatOnly = v; CCT:ApplyAll() end)
		local cbDecimals  = MakeCheckbox(general, "Show decimals (tenths)", 16, -94, function(v) DB().showDecimals = v; CCT:ApplyAll() end)
		local cbPreview   = MakeCheckbox(general, "Preview while options open", 16, -122, function(v) DB().previewInOptions = v; CCT:SetPreview(Opt:IsShown() and v) end)

		local format = MakeSection(pDisplay, "Format")
		format:SetPoint("TOPLEFT", general, "BOTTOMLEFT", 0, -12)
		format:SetPoint("TOPRIGHT", general, "BOTTOMRIGHT", 0, -12)
		format:SetHeight(180)

		local ddTimeFormat = MakeDropdown(format, "Time format", 16, -38, 260)
		local ddStyle      = MakeDropdown(format, "Style",       16, -94, 260)

		MakeFlatButton(format, "Text color...", 16, -140, 140, 24, function()
			local c = DB().textColor or {1,1,1,1}
			OpenColorPickerRGBA(c[1], c[2], c[3], c[4], function(r,g,b,a)
				DB().textColor = {r,g,b,a}
				CCT:ApplyAll()
			end)
		end)

		pDisplay.Refresh = function()
			local db = DB()
			cbEnabled:SetChecked(db.enabled)
			cbCombat:SetChecked(db.inCombatOnly)
			cbDecimals:SetChecked(db.showDecimals)
			cbPreview:SetChecked(db.previewInOptions)

			SetDropdown(ddTimeFormat, {
				{ text="MM:SS (00:04)", value="MMSS" },
				{ text="M:SS (0:04)",   value="MSS" },
				{ text="Seconds (4)",  value="SECONDS" },
			}, function() return db.timeFormat or "MMSS" end, function(v) db.timeFormat = v; CCT:ApplyAll() end)

			SetDropdown(ddStyle, {
				{ text="Minimal", value="MINIMAL" },
				{ text="Box", value="BOX" },
			}, function() return db.style or "MINIMAL" end, function(v) db.style = v; CCT:ApplyAll() end)
		end
	end

	-- ------------------------------------------------------------
	-- PLACEMENT
	-- ------------------------------------------------------------
	local pPlacement = CreatePage("placement", "Placement")
	do
		local box = MakeSection(pPlacement, "Screen placement (when NOT attached)")
		box:SetPoint("TOPLEFT", 14, -54)
		box:SetPoint("TOPRIGHT", pPlacement, "TOPRIGHT", -14, -54)
		box:SetHeight(290)

		local ddScreenPoint = MakeDropdown(box, "Screen anchor", 16, -38, 260)
		local cbLocked = MakeCheckbox(box, "Lock timer (disable dragging)", 16, -94, function(v) DB().locked = v end)

		local slX = MakeSliderRow(box, "Position X", 16, -150, -2000, 2000, 1, function(v)
			DB().pos.x = v
			if not DB().attach.enabled then CCT:ApplyAll() end
		end)

		local slY = MakeSliderRow(box, "Position Y", 16, -220, -2000, 2000, 1, function(v)
			DB().pos.y = v
			if not DB().attach.enabled then CCT:ApplyAll() end
		end)

		pPlacement.Refresh = function()
			local db = DB()
			cbLocked:SetChecked(db.locked)
			slX:SetValue(db.pos.x or 0)
			slY:SetValue(db.pos.y or 0)

			local items = {}
			for _, p in ipairs(POINTS) do table.insert(items, { text=p, value=p }) end
			SetDropdown(ddScreenPoint, items,
				function() return db.pos.point or "CENTER" end,
				function(v) db.pos.point = v; if not db.attach.enabled then CCT:ApplyAll() end end
			)
		end
	end

	-- ------------------------------------------------------------
	-- APPEARANCE
	-- ------------------------------------------------------------
	local pAppearance = CreatePage("appearance", "Appearance")
	do
		local fontSec = MakeSection(pAppearance, "Font")
		fontSec:SetPoint("TOPLEFT", 14, -54)
		fontSec:SetPoint("TOPRIGHT", pAppearance, "TOPRIGHT", -14, -54)
		fontSec:SetHeight(190)

		local ddFontMode = MakeDropdown(fontSec, "Font source", 16, -38, 320)
		local ddFont     = MakeDropdown(fontSec, "Font",        16, -104, 420)

		local sizeSec = MakeSection(pAppearance, "Sizing")
		sizeSec:SetPoint("TOPLEFT", fontSec, "BOTTOMLEFT", 0, -12)
		sizeSec:SetPoint("TOPRIGHT", fontSec, "BOTTOMRIGHT", 0, -12)
		sizeSec:SetHeight(190)

		local slFontSize = MakeSliderRow(sizeSec, "Font size", 16, -50, 8, 60, 1, function(v)
			DB().fontSize = v
			CCT:ApplyAll()
		end)

		local slPadding = MakeSliderRow(sizeSec, "Padding", 16, -120, 0, 30, 1, function(v)
			DB().padding = v
			CCT:ApplyAll()
		end)

		pAppearance.Refresh = function()
			local db = DB()

			SetDropdown(ddFontMode, {
				{ text="Built-in fonts", value="BUILTIN" },
				{ text="LibSharedMedia (if installed)", value="LSM" },
			}, function() return db.fontMode end, function(v)
				db.fontMode = v
				CCT:ApplyAll()
				pAppearance.Refresh()
			end)

			local items = {}
			if db.fontMode == "LSM" then
				local LSM = GetLSM()
				if LSM then
					for _, name in ipairs(LSM:List("font")) do table.insert(items, { text=name, value=name }) end
					table.sort(items, function(a,b) return a.text < b.text end)
				end
				if #items == 0 then db.fontMode = "BUILTIN" end
			end
			if db.fontMode == "BUILTIN" then
				for k, label in pairs(BUILTIN_FONT_LABELS) do table.insert(items, { text=label, value=k }) end
				table.sort(items, function(a,b) return a.text < b.text end)
			end

			SetDropdown(ddFont, items,
				function() return db.fontKey end,
				function(v) db.fontKey = v; CCT:ApplyAll() end
			)

			slFontSize:SetValue(db.fontSize or 18)
			slPadding:SetValue(db.padding or 8)
		end
	end

	-- ------------------------------------------------------------
	-- BG & BORDER
	-- ------------------------------------------------------------
	local pBB = CreatePage("bg", "Background & Border")
	do
		local bgSec = MakeSection(pBB, "Background")
		bgSec:SetPoint("TOPLEFT", 14, -54)
		bgSec:SetPoint("TOPRIGHT", pBB, "TOPRIGHT", -14, -54)
		bgSec:SetHeight(150)

		local cbBg = MakeCheckbox(bgSec, "Enable background", 16, -38, function(v) DB().bg = v; CCT:ApplyAll() end)
		MakeFlatButton(bgSec, "Background color...", 16, -78, 190, 24, function()
			local c = DB().bgColor or {0,0,0,0.35}
			OpenColorPickerRGBA(c[1], c[2], c[3], c[4], function(r,g,b,a)
				DB().bgColor = {r,g,b,a}
				CCT:ApplyAll()
			end)
		end)

		local brSec = MakeSection(pBB, "Border")
		brSec:SetPoint("TOPLEFT", bgSec, "BOTTOMLEFT", 0, -12)
		brSec:SetPoint("TOPRIGHT", bgSec, "BOTTOMRIGHT", 0, -12)
		brSec:SetHeight(210)

		local cbBorder = MakeCheckbox(brSec, "Enable border", 16, -38, function(v) DB().border = v; CCT:ApplyAll() end)
		MakeFlatButton(brSec, "Border color...", 16, -78, 190, 24, function()
			local c = DB().borderColor or {0,0,0,0.85}
			OpenColorPickerRGBA(c[1], c[2], c[3], c[4], function(r,g,b,a)
				DB().borderColor = {r,g,b,a}
				CCT:ApplyAll()
			end)
		end)

		local slBorder = MakeSliderRow(brSec, "Border thickness", 16, -140, 1, 10, 1, function(v)
			DB().borderSize = v
			CCT:ApplyAll()
		end)

		pBB.Refresh = function()
			local db = DB()
			cbBg:SetChecked(db.bg)
			cbBorder:SetChecked(db.border)
			slBorder:SetValue(db.borderSize or 2)
		end
	end

	-- ------------------------------------------------------------
	-- ATTACHMENT (checkbox + header area aligned)
	-- ------------------------------------------------------------
	local pAttach = CreatePage("attach", "Attachment")
	do
		local top = MakeSection(pAttach, "Target frame (/fstack)")
		top:SetPoint("TOPLEFT", 14, -54)
		top:SetPoint("TOPRIGHT", pAttach, "TOPRIGHT", -14, -54)
		top:SetHeight(170)

		MakeText(top, "Tip: Toggle /fstack, hover the frame, copy the \"Name:\" value into the selector box.", "GameFontDisableSmall", 16, -34, THEME.text)

		local actions = CreateFrame("Frame", nil, top)
		actions:SetPoint("TOPRIGHT", top, "TOPRIGHT", -16, -48)
		actions:SetSize(310, 62)
		actions:SetFrameLevel(top:GetFrameLevel() + 3)

		local cbAttach = CreateFrame("CheckButton", nil, actions, "UICheckButtonTemplate")
		cbAttach.Text:SetText("Enable attachment")
		ApplyGoldToCheckbox(cbAttach)
		NormalizeCheckbox(cbAttach, true)
		cbAttach:ClearAllPoints()
		cbAttach:SetPoint("TOPLEFT", actions, "TOPLEFT", 0, 4)
		cbAttach:SetScript("OnClick", function(self)
			DB().attach.enabled = self:GetChecked() and true or false
			CCT:ApplyAll()
		end)

		local btnDetach = MakeFlatButton(actions, "Detach", 0, 0, 90, 24, function()
			DB().attach.enabled = false
			CCT:ApplyAll()
		end)
		btnDetach:ClearAllPoints()
		btnDetach:SetPoint("BOTTOMRIGHT", actions, "BOTTOMRIGHT", 0, 0)

		local btnAttachNow = MakeFlatButton(actions, "Attach now", 0, 0, 110, 24, function() end)
		btnAttachNow:ClearAllPoints()
		btnAttachNow:SetPoint("BOTTOMRIGHT", btnDetach, "BOTTOMLEFT", -10, 0)

		MakeFlatButton(top, "Toggle /fstack", 16, -62, 140, 24, ToggleFStack):SetFrameLevel(top:GetFrameLevel() + 2)
		MakeText(top, "Selector", "GameFontNormal", 170, -46, THEME.accent)

		local ebSelector = MakeFlatEditBox(top, 170, -66, 300, 22)
		ebSelector:ClearAllPoints()
		ebSelector:SetPoint("TOPLEFT", top, "TOPLEFT", 170, -66)
		ebSelector:SetPoint("TOPRIGHT", actions, "TOPLEFT", -10, -20)
		ebSelector:SetFrameLevel(top:GetFrameLevel() + 3)

		ebSelector:SetScript("OnEnterPressed", function(self)
			self:ClearFocus()
			CCT:SetAttachSelector(self:GetText() or "")
		end)
		ebSelector:SetScript("OnEditFocusLost", function(self)
			CCT:SetAttachSelector(self:GetText() or "")
		end)

		btnAttachNow:SetScript("OnClick", function()
			DB().attach.enabled = true
			CCT:SetAttachSelector(ebSelector:GetText() or "")
			CCT:AttachNow(false)
			CCT:ApplyAll()
		end)

		local bottom = MakeSection(pAttach, "Attach settings")
		bottom:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, -12)
		bottom:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, -12)
		bottom:SetHeight(260)

		local ddTimerPoint  = MakeDropdown(bottom, "Timer point", 16, -38, 260)
		local ddTargetPoint = MakeDropdown(bottom, "Target point", 16, -104, 260)

		local slOffX = MakeSliderRow(bottom, "Offset X", 16, -170, -2000, 2000, 1, function(v)
			DB().attach.x = v
			if DB().attach.enabled then CCT:ApplyAll() end
		end)

		local slOffY = MakeSliderRow(bottom, "Offset Y", 16, -240, -2000, 2000, 1, function(v)
			DB().attach.y = v
			if DB().attach.enabled then CCT:ApplyAll() end
		end)

		pAttach.Refresh = function()
			local db = DB()
			ebSelector:SetText(db.attach.selector or "")
			cbAttach:SetChecked(db.attach.enabled)
			slOffX:SetValue(db.attach.x or 0)
			slOffY:SetValue(db.attach.y or 0)

			local items = {}
			for _, p in ipairs(POINTS) do table.insert(items, { text=p, value=p }) end

			SetDropdown(ddTimerPoint, items,
				function() return db.attach.point or "CENTER" end,
				function(v) db.attach.point = v; if db.attach.enabled then CCT:ApplyAll() end end
			)
			SetDropdown(ddTargetPoint, items,
				function() return db.attach.relativePoint or "CENTER" end,
				function(v) db.attach.relativePoint = v; if db.attach.enabled then CCT:ApplyAll() end end
			)
		end
	end

	-- ------------------------------------------------------------
	-- MINIMAP
	-- ------------------------------------------------------------
	local pMinimap = CreatePage("minimap", "Minimap")
	do
		local box = MakeSection(pMinimap, "Minimap icon")
		box:SetPoint("TOPLEFT", 14, -54)
		box:SetPoint("TOPRIGHT", pMinimap, "TOPRIGHT", -14, -54)
		box:SetHeight(140)

		local cbShow = MakeCheckbox(box, "Show minimap icon", 16, -38, function(v)
			DB().minimap.hide = not v
			if CCT.RefreshMinimap then CCT:RefreshMinimap() end
			Opt.quickMini:SetChecked(v)
		end)

		MakeText(box, "You can drag the minimap icon to reposition it around the minimap.", "GameFontDisableSmall", 16, -70, THEME.text)

		pMinimap.Refresh = function()
			cbShow:SetChecked(not DB().minimap.hide)
		end
	end

	-- ------------------------------------------------------------
	-- Nav buttons (alphabetical)
	-- ------------------------------------------------------------
	local navItems = {
		{ key="appearance", label="Appearance" },
		{ key="attach",     label="Attachment" },
		{ key="bg",         label="Background & Border" },
		{ key="display",    label="Display" },
		{ key="minimap",    label="Minimap" },
		{ key="placement",  label="Placement" },
	}
	table.sort(navItems, function(a, b) return a.label:lower() < b.label:lower() end)

	local y0 = -34
	for _, it in ipairs(navItems) do
		AddNavButton(it.key, it.label, y0)
		y0 = y0 - 30
	end

	-- Refresh all pages
	function Opt:RefreshAll()
		local db = DB()
		if not db then return end
		Opt.quickMini:SetChecked(not db.minimap.hide)

		for _, p in pairs(pages) do
			if p.Refresh then p.Refresh() end
		end
		self:UpdateStatus()
	end

	function Opt:Toggle()
		if self:IsShown() then
			self:Hide()
			CCT:SetPreview(false)
		else
			self:Show()
			self:RefreshAll()
			ShowPage(currentKey or "display")
			CCT:SetPreview(DB().previewInOptions and true or false)
		end
	end

	Opt:SetScript("OnShow", function()
		Opt:RefreshAll()
		CCT:SetPreview(DB().previewInOptions and true or false)
	end)

	Opt:SetScript("OnHide", function()
		CCT:SetPreview(false)
	end)

	self.Options = Opt
	ShowPage("display")
end
