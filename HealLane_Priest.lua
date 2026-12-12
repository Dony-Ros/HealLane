local HealLane = HealLane
function HealLane.IsPriest()
    if not UnitClass then return false end
    local _, class = UnitClass("player")
    return class == "PRIEST"
end
if not HealLane.IsPriest() then return end
local WEAKENED_SOUL_SPELL_ID = 6788
local OVERLAY_KEY = "heallane-weakened-soul"
local AURA_FILTERS = { "HARMFUL", "HELPFUL" }
local function IsTrackedUnit(button, unit)
    if not button.unit or not button:IsShown() then return false end
    local matches = UnitIsUnit(button.unit, unit)
    return not HealLane.IsSecretValue(matches) and matches
end
local function FindWeakenedSoul(unit)
    if not HealLane.CanScanAuras() then return false end
    if AuraUtil and AuraUtil.FindAuraBySpellID then
        for _, filter in ipairs(AURA_FILTERS) do
            local ok, aura = pcall(AuraUtil.FindAuraBySpellID, WEAKENED_SOUL_SPELL_ID, unit, filter)
            if ok and not HealLane.IsSecretValue(aura) and aura then return true end
        end
    end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellID then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellID, unit, WEAKENED_SOUL_SPELL_ID)
        if ok and aura then return true end
    end
    for _, filter in ipairs(AURA_FILTERS) do
        for index = 1, 40 do
            local name, _, _, _, _, _, _, _, _, _, spellID = HealLane.GetAura(unit, index, filter)
            if not name then break end
            if not HealLane.IsSecretValue(spellID) and spellID == WEAKENED_SOUL_SPELL_ID then
                return true
            end
        end
    end
    return false
end
local function SetOverlayColor(overlay)
    local settings = HealLane.S or HealLane.DEFAULTS
    local color = settings.priestWeakenedSoulColor or HealLane.DEFAULTS.priestWeakenedSoulColor
    if overlay.healLaneColorR == color[1] and overlay.healLaneColorG == color[2]
        and overlay.healLaneColorB == color[3] then
        return
    end
    overlay.healLaneColorR = color[1]
    overlay.healLaneColorG = color[2]
    overlay.healLaneColorB = color[3]
    HealLane.SetTextureColor(overlay.healLaneAccent, color[1], color[2], color[3], 1)
end
local function CreateOverlay(button, owner, frameLevelOffset)
    owner = owner or button
    local overlay = CreateFrame("Frame", nil, owner)
    overlay:SetSize(26, 16)
    overlay:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    overlay:SetFrameStrata(button:GetFrameStrata())
    overlay:SetFrameLevel(math.max(button:GetFrameLevel() + (frameLevelOffset or 30),
        owner:GetFrameLevel() + 1))
    overlay:EnableMouse(false)
    overlay.healLaneBackground = overlay:CreateTexture(nil, "BACKGROUND")
    overlay.healLaneBackground:SetAllPoints()
    overlay.healLaneBackground:SetTexture(HealLane.FLAT)
    HealLane.SetTextureColor(overlay.healLaneBackground, 0.1, 0.05, 0.14, 0.95)
    overlay.healLaneAccent = overlay:CreateTexture(nil, "ARTWORK")
    overlay.healLaneAccent:SetTexture(HealLane.FLAT)
    overlay.healLaneAccent:SetPoint("TOPLEFT")
    overlay.healLaneAccent:SetPoint("BOTTOMLEFT")
    overlay.healLaneAccent:SetWidth(3)
    overlay.healLaneLabel = HealLane.CreateFontString(overlay, nil, "OVERLAY", "GameFontNormalSmall")
    overlay.healLaneLabel:SetPoint("CENTER", overlay, "CENTER", 1, 0)
    overlay.healLaneLabel:SetFont(HealLane.FONT, 8, "OUTLINE")
    overlay.healLaneLabel:SetText("WS")
    overlay.healLaneLabel:SetTextColor(1, 1, 1, 1)
    return overlay
end
local function RetireNativeOverlay(button)
    local container = button.priestAuraContainer
    if container then
        pcall(container.SetEnabled, container, false)
        container:Hide()
    end
    button.priestAuraContainer = nil
    button.priestAuraUnit = nil
    button.priestAuraOverlay = nil
    button.priestAuraDisabled = nil
end
local function CreateNativeOverlay(button)
    if not HealLane.nativeAuraSupported then
        return false
    end
    if not (AuraUtil and AuraUtil.IsValidFilterString) then
        HealLane.WarnNativeAura("priest-overlay-filter",
            "this client cannot validate the Weakened Soul aura filters.")
        return false
    end
    for _, filter in ipairs(AURA_FILTERS) do
        local valid, accepted = pcall(AuraUtil.IsValidFilterString, filter)
        if not valid or not accepted then
            HealLane.WarnNativeAura("priest-overlay-filter-" .. filter,
                "this client rejected the Weakened Soul " .. filter .. " aura filter.")
            return false
        end
    end
    local ok, container = pcall(CreateFrame, "AuraContainer", nil, button, "CustomAuraContainerTemplate")
    if not ok or not container then
        HealLane.WarnNativeAura("priest-overlay-create",
            "could not create the combat-safe Weakened Soul overlay.")
        return false
    end
    container:SetAllPoints(button)
    container:SetFrameLevel(button:GetFrameLevel() + 30)
    if CustomAuraContainerAuraProcessingPolicy
        and container.SetAuraProcessingPolicy
        and CustomAuraContainerAuraProcessingPolicy.None ~= nil then
        pcall(container.SetAuraProcessingPolicy, container, CustomAuraContainerAuraProcessingPolicy.None)
    end
    local bound, bindError = pcall(container.SetUnit, container, button.unit)
    if not bound then
        HealLane.WarnNativeAura("priest-overlay-unit",
            "could not bind the combat-safe Weakened Soul overlay: " .. tostring(bindError))
        container:Hide()
        return false
    end
    local options = {
        candidateFilters = { includeSpellIDs = { [WEAKENED_SOUL_SPELL_ID] = true } },
        initializeFrame = function(auraButton)
            auraButton:SetSize(button:GetWidth(), button:GetHeight())
            auraButton:ClearAllPoints()
            auraButton:SetAllPoints(button)
            if auraButton.SetMouseClickEnabled then auraButton:SetMouseClickEnabled(false) end
            if auraButton.SetMouseMotionEnabled then auraButton:SetMouseMotionEnabled(false) end
            local icon = auraButton:CreateTexture(nil, "BACKGROUND")
            icon:SetAllPoints(auraButton)
            icon:SetAlpha(0)
            auraButton:SetIcon(icon)
            local overlay = CreateOverlay(button, auraButton, 40)
            SetOverlayColor(overlay)
            auraButton.healLaneOverlay = overlay
            button.priestAuraOverlay = overlay
        end,
    }
    for _, filter in ipairs(AURA_FILTERS) do
        local added, slot = pcall(container.AddAuraSlot, container, OVERLAY_KEY .. "-" .. filter, filter, options)
        if not added or not slot then
            HealLane.WarnNativeAura("priest-overlay-slot-" .. filter,
                "could not register the combat-safe Weakened Soul " .. filter .. " overlay: " .. tostring(slot))
            pcall(container.SetEnabled, container, false)
            container:Hide()
            return false
        end
    end
    local enabled, enableError = pcall(container.SetEnabled, container, true)
    if not enabled then
        HealLane.WarnNativeAura("priest-overlay-enable",
            "could not enable the combat-safe Weakened Soul overlay: " .. tostring(enableError))
        container:Hide()
        return false
    end
    container:Show()
    button.priestAuraContainer = container
    button.priestAuraUnit = button.unit
    button.priestAuraDisabled = false
    return true
end
local function UpdateFallbackOverlay(button, force)
    local overlay = button.priestAuraOverlay
    if not overlay or overlay:GetParent() ~= button then
        overlay = CreateOverlay(button, button, 30)
        button.priestAuraOverlay = overlay
    end
    SetOverlayColor(overlay)
    local identity = UnitGUID and UnitGUID(button.unit) or button.unit
    if not force and button.priestAuraScanUnit == identity then return end
    button.priestAuraScanUnit = identity
    if FindWeakenedSoul(button.unit) then
        overlay:Show()
    else
        overlay:Hide()
    end
end
function HealLane.UpdatePriestOverlay(button, force)
    local settings = HealLane.S
    if not settings or not HealLane.IsPriest() or not settings.priestTrackWeakenedSoul
        or not button.unit or button.sim or not button:IsShown() then
        if button.priestAuraOverlay then button.priestAuraOverlay:Hide() end
        button.priestAuraScanUnit = nil
        if button.priestAuraContainer and not button.priestAuraDisabled then
            local disabled = pcall(button.priestAuraContainer.SetEnabled, button.priestAuraContainer, false)
            if disabled then button.priestAuraDisabled = true end
            button.priestAuraContainer:Hide()
        end
        return
    end
    if button.priestAuraContainer and button.priestAuraUnit ~= button.unit then
        if InCombatLockdown() then return end
        RetireNativeOverlay(button)
    end
    if button.priestAuraContainer then
        if button.priestAuraDisabled then
            local enabled = pcall(button.priestAuraContainer.SetEnabled, button.priestAuraContainer, true)
            if enabled then
                button.priestAuraDisabled = false
                button.priestAuraContainer:Show()
            end
        end
        if button.priestAuraOverlay then SetOverlayColor(button.priestAuraOverlay) end
        return
    end
    if HealLane.nativeAuraSupported then
        if InCombatLockdown() then return end
        if not button.priestNativeAuraUnavailable then
            if CreateNativeOverlay(button) then return end
            button.priestNativeAuraUnavailable = true
        end
    end
    UpdateFallbackOverlay(button, force)
end
local function CreatePriestUnitFrame(button)
    if not HealLane.IsPriest() or button.priestAbsorbBar then return end
    local clip = button.healPredClip
    local bar = CreateFrame("StatusBar", nil, clip)
    bar:SetFrameLevel(button.healPred:GetFrameLevel() + 1)
    bar:SetStatusBarTexture(HealLane.FLAT)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar:SetAlpha(0.9)
    bar:Hide()
    button.priestAbsorbBar = bar
    if not HealLane.nativeAuraSupported then
        local overlay = CreateOverlay(button)
        SetOverlayColor(overlay)
        overlay:Hide()
        button.priestAuraOverlay = overlay
    end
end
HealLane.Visuals.RegisterUnitFrameCreated(CreatePriestUnitFrame)
local function GetAbsorbAmount(unit)
    local amount
    local apiError
    if UnitGetTotalAbsorbs then
        local ok, value = pcall(UnitGetTotalAbsorbs, unit)
        if ok then
            amount = value
        else
            apiError = value
        end
    end
    local needsFallback = not HealLane.IsSecretValue(amount)
        and (amount == nil or type(amount) ~= "number" or amount <= 0)
    local calculator = HealLane.healPredCalc
    if needsFallback and not calculator and CreateUnitHealPredictionCalculator then
        calculator = CreateUnitHealPredictionCalculator()
        HealLane.healPredCalc = calculator
    end
    if needsFallback and calculator and type(calculator.GetAbsorbs) == "function" then
        if UnitGetDetailedHealPrediction then
            local ok, err = pcall(UnitGetDetailedHealPrediction, unit, "player", calculator)
            if not ok then apiError = apiError or err end
        end
        local ok, value = pcall(calculator.GetAbsorbs, calculator)
        if ok then
            if value ~= nil then amount = value end
        else
            apiError = apiError or value
        end
    end
    if apiError and not HealLane.priestAbsorbApiWarning then
        HealLane.priestAbsorbApiWarning = true
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: could not read Priest absorb prediction: %s"):format(tostring(apiError)))
        end
    elseif not UnitGetTotalAbsorbs and not (calculator and type(calculator.GetAbsorbs) == "function")
        and not HealLane.priestAbsorbApiWarning then
        HealLane.priestAbsorbApiWarning = true
        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: absorb prediction is unavailable on this client."))
        end
    end
    return amount
end
function HealLane.UpdatePriestAbsorbBar(button)
    local settings = HealLane.S
    local bar = button.priestAbsorbBar
    if not bar then return end
    if not settings or not HealLane.IsPriest() or not settings.priestShowAbsorbs
        or not button.unit or button.sim or button.dead or button.online == false
        or not button:IsShown() then
        bar:Hide()
        return
    end
    local amount = GetAbsorbAmount(button.unit)
    if amount == nil or (not HealLane.IsSecretValue(amount)
        and (type(amount) ~= "number" or amount <= 0)) then
        bar:Hide()
        return
    end
    local color = settings.priestAbsorbColor or HealLane.DEFAULTS.priestAbsorbColor
    local fill = button.healthBar.fill
    local reverse = settings.barsAnchor == "RIGHT"
    bar:ClearAllPoints()
    if reverse then
        bar:SetPoint("TOPRIGHT", fill, "TOPLEFT")
        bar:SetPoint("BOTTOMRIGHT", fill, "BOTTOMLEFT")
    else
        bar:SetPoint("TOPLEFT", fill, "TOPRIGHT")
        bar:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT")
    end
    bar:SetWidth(math.max(button:GetWidth(), 1))
    bar:SetReverseFill(reverse)
    bar:SetStatusBarColor(color[1], color[2], color[3], 0.9)
    bar:SetMinMaxValues(0, UnitHealthMax(button.unit))
    bar:SetValue(amount)
    bar:Show()
end
function HealLane.RefreshPriestAbsorbBars()
    for _, button in ipairs(HealLane.buttons or {}) do
        if button then HealLane.UpdatePriestAbsorbBar(button) end
    end
end
function HealLane.RefreshPriestOverlays()
    for _, button in ipairs(HealLane.buttons or {}) do
        if button then HealLane.UpdatePriestOverlay(button) end
    end
end
local function UpdatePriestUnitFrame(button)
    HealLane.UpdatePriestOverlay(button)
    HealLane.UpdatePriestAbsorbBar(button)
end
HealLane.Visuals.RegisterUnitFrameUpdated(UpdatePriestUnitFrame)
local function UpdatePredictionForUnit(unit)
    if not HealLane.IsPriest() or not HealLane.S or not HealLane.S.priestShowAbsorbs
        or type(unit) ~= "string" then
        return
    end
    for _, button in ipairs(HealLane.buttons or {}) do
        if IsTrackedUnit(button, unit) then
            HealLane.UpdatePriestAbsorbBar(button)
        end
    end
end
local function UpdateWeakenedSoulForUnit(unit)
    if not HealLane.IsPriest() or type(unit) ~= "string" then return end
    for _, button in ipairs(HealLane.buttons or {}) do
        if IsTrackedUnit(button, unit) then
            HealLane.UpdatePriestOverlay(button, true)
        end
    end
end
local function RegisterPriestVisualEvent(eventName, callback)
    local registered, err = HealLane.Visuals.RegisterEvent(eventName, callback)
    if not registered then
        HealLane.WarnNativeAura("priest-event-" .. eventName,
            "could not register " .. eventName .. " for Priest visuals: " .. tostring(err))
    end
end
RegisterPriestVisualEvent("UNIT_AURA", UpdateWeakenedSoulForUnit)
RegisterPriestVisualEvent("UNIT_ABSORB_AMOUNT_CHANGED", UpdatePredictionForUnit)
RegisterPriestVisualEvent("UNIT_HEAL_PREDICTION", UpdatePredictionForUnit)
