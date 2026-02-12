-- CustomCombatTimer - MinimapButton.lua
local CCT = _G.CustomCombatTimer
if not CCT then return end

local ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"

local function DB()
	return _G.CustomCombatTimerDB
end

local function PlaceButton(btn)
	local db = DB()
	if not db or not db.minimap then return end

	local angle = tonumber(db.minimap.angle) or 220
	local rad = math.rad(angle)
	local radius = 80

	local x = math.cos(rad) * radius
	local y = math.sin(rad) * radius
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function UpdateAngleFromCursor(btn)
	local db = DB()
	if not db then return end

	local mx, my = Minimap:GetCenter()
	local cx, cy = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	cx, cy = cx / scale, cy / scale

	local angle = math.deg(math.atan(cy - my, cx - mx))
	if angle < 0 then angle = angle + 360 end

	db.minimap.angle = angle
	PlaceButton(btn)
end

function CCT:InitMinimap()
	if self.MinimapButton then return end

	local btn = CreateFrame("Button", "CustomCombatTimerMinimapButton", Minimap)
	btn:SetSize(32, 32)
	btn:SetFrameStrata("MEDIUM")
	btn:SetFrameLevel(8)

	btn.icon = btn:CreateTexture(nil, "ARTWORK")
	btn.icon:SetAllPoints()
	btn.icon:SetTexture(ICON)

	btn.border = btn:CreateTexture(nil, "OVERLAY")
	btn.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	btn.border:SetAllPoints()

	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:RegisterForDrag("LeftButton")

	btn:SetScript("OnEnter", function()
		GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
		GameTooltip:AddLine("Custom Combat Timer", 1, 1, 1)
		GameTooltip:AddLine("Left-click: Options", 0.9, 0.9, 0.9)
		GameTooltip:AddLine("Right-click: Enable/Disable", 0.9, 0.9, 0.9)
		local db = DB()
		if db then
			GameTooltip:AddLine(db.enabled and "Status: Enabled" or "Status: Disabled", 0.7, 0.7, 0.7)
		end
		GameTooltip:Show()
	end)

	btn:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	btn:SetScript("OnClick", function(_, button)
		local db = DB()
		if not db then return end

		if button == "RightButton" then
			CCT:SetEnabled(not db.enabled, true)
		else
			CCT:ToggleOptions()
		end
	end)

	btn:SetScript("OnDragStart", function(self)
		self.isDragging = true
		self:SetScript("OnUpdate", function(s) UpdateAngleFromCursor(s) end)
	end)

	btn:SetScript("OnDragStop", function(self)
		self.isDragging = false
		self:SetScript("OnUpdate", nil)
	end)

	self.MinimapButton = btn
	PlaceButton(btn)
	self:RefreshMinimap()
	self:RegisterAddonCompartment()
end

function CCT:RefreshMinimap()
	local db = DB()
	if not db or not self.MinimapButton then return end
	self.MinimapButton:SetShown(not db.minimap.hide)
	PlaceButton(self.MinimapButton)
end

function CCT:RegisterAddonCompartment()
	-- Best-effort support across builds without throwing errors.
	if not AddonCompartmentFrame then return end

	local function TryRegister(payload)
		if AddonCompartmentFrame.RegisterAddon then
			return pcall(AddonCompartmentFrame.RegisterAddon, AddonCompartmentFrame, payload)
		end
		if AddonCompartmentFrame.AddAddon then
			return pcall(AddonCompartmentFrame.AddAddon, AddonCompartmentFrame, payload)
		end
		return false
	end

	-- try common payload shapes
	local ok = TryRegister({
		text = "Custom Combat Timer",
		icon = ICON,
		notCheckable = true,
		func = function() CCT:ToggleOptions() end,
	})

	if not ok then
		TryRegister({
			text = "Custom Combat Timer",
			iconTexture = ICON,
			onClick = function() CCT:ToggleOptions() end,
		})
	end
end
