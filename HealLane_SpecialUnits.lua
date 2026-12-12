local HealLane = HealLane

local function UnitGUIDString(unit)
    if not unit or not UnitGUID then return nil end
    local guid = UnitGUID(unit)
    if HealLane.IsSecretValue(guid) or type(guid) ~= "string" then return nil end
    return guid
end

function HealLane.IsNameplateUnitToken(unit)
    return type(unit) == "string" and unit:match("^nameplate%d+$") ~= nil
end

function HealLane.FindNameplateUnit(guid)
    if type(guid) ~= "string" then return nil end
    if C_NamePlate and type(C_NamePlate.GetNamePlates) == "function" then
        local plates = C_NamePlate.GetNamePlates()
        if type(plates) == "table" then
            for _, plate in pairs(plates) do
                local unit = plate and plate.unitToken
                if HealLane.IsNameplateUnitToken(unit) and UnitGUIDString(unit) == guid then
                    return unit
                end
            end
        end
    end
    local count = type(MAX_NAMEPLATES) == "number" and MAX_NAMEPLATES or 40
    for index = 1, count do
        local unit = "nameplate" .. index
        if UnitGUIDString(unit) == guid then return unit end
    end
end

local function CreateGuard(button)
    if button.specialUnitGuard or not HealLane.parentFrame then return end
    local guard = CreateFrame("Frame", nil, HealLane.parentFrame)
    guard:SetFrameLevel(button:GetFrameLevel() + 100)
    guard:EnableMouse(true)
    guard:SetScript("OnMouseDown", function() end)
    local background = guard:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints(guard)
    HealLane.SetTextureColor(background, 0, 0, 0, 0.92)
    local label = HealLane.CreateFontString(guard, nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER")
    label:SetText(HealLane.L("Unavailable"))
    button.specialUnitGuard = guard
    guard:Hide()
end

function HealLane.UpdateSpecialUnitGuards(reposition)
    for _, button in ipairs(HealLane.buttons or {}) do
        local guard = button.specialUnitGuard
        if reposition and guard and not InCombatLockdown() then
            local point, relativeTo, relativePoint, x, y = button:GetPoint(1)
            if point then
                guard:ClearAllPoints()
                guard:SetSize(button:GetWidth(), button:GetHeight())
                guard:SetPoint(point, relativeTo, relativePoint, x, y)
            end
        end
        local expectedGUID = button.specialUnitGUID
        local currentGUID = expectedGUID and UnitGUIDString(button.unit)
        if expectedGUID and button:IsShown() and currentGUID ~= expectedGUID and guard then
            guard:Show()
        elseif guard then
            guard:Hide()
        end
    end
end

function HealLane.UpdateSpecialUnits()
    if not HealLane.S then return end
    if HealLane.GetSpecialUnitMethod() == "nameplate" and HealLane.trackedTempGUID then
        local unit = HealLane.FindNameplateUnit(HealLane.trackedTempGUID)
        if unit ~= HealLane.trackedTempToken then
            HealLane.trackedTempToken = unit
            HealLane.MarkOrderDirty()
            HealLane.Refresh()
        end
    else
        local trackedGUID = HealLane.trackedTempGUID
        HealLane.GetTrackedTemporaryUnit()
        if trackedGUID and not HealLane.trackedTempGUID then
            HealLane.MarkOrderDirty()
            HealLane.Refresh()
        end
    end
    HealLane.UpdateSpecialUnitGuards()
end

if HealLane.Visuals and HealLane.Visuals.RegisterUnitFrameCreated then
    HealLane.Visuals.RegisterUnitFrameCreated(CreateGuard)
end

local function OnNameplateChanged()
    HealLane.UpdateSpecialUnits()
end
local addedRegistered = HealLane.RegisterEvent("NAME_PLATE_UNIT_ADDED", OnNameplateChanged)
local removedRegistered = HealLane.RegisterEvent("NAME_PLATE_UNIT_REMOVED", OnNameplateChanged)
HealLane.nameplateEventsSupported = addedRegistered and removedRegistered or false

local updateFrame = CreateFrame("Frame")
local elapsedSinceUpdate = 0
updateFrame:SetScript("OnUpdate", function(_, elapsed)
    HealLane.UpdateSpecialUnitGuards()
    elapsedSinceUpdate = elapsedSinceUpdate + elapsed
    if elapsedSinceUpdate < 0.2 then return end
    elapsedSinceUpdate = 0
    HealLane.UpdateSpecialUnits()
end)
