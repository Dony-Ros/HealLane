-- Raid target marker textures and unit-button updates.
local HealLane = HealLane
HealLane.Raid_Textures = {
    [1] = [[Interface\Addons\HealLane\Textures\raid\1\Star.tga]],
    [2] = [[Interface\Addons\HealLane\Textures\raid\1\Circle.tga]],
    [3] = [[Interface\Addons\HealLane\Textures\raid\1\Diamond.tga]],
    [4] = [[Interface\Addons\HealLane\Textures\raid\1\Triangle.tga]],
    [5] = [[Interface\Addons\HealLane\Textures\raid\1\Moon.tga]],
    [6] = [[Interface\Addons\HealLane\Textures\raid\1\Square.tga]],
    [7] = [[Interface\Addons\HealLane\Textures\raid\1\Cross.tga]],
    [8] = [[Interface\Addons\HealLane\Textures\raid\1\Skull.tga]],
}
function HealLane.UpdateUnitRaidIcon(btn)
    local icon = btn.raidTargetIcon
    local S = HealLane.S
    if btn.sim or not btn.unit or not S or not S.showRaidIcon or not GetRaidTargetIndex then
        icon:Hide()
        return
    end
    local ok, iconIndex = pcall(GetRaidTargetIndex, btn.unit)
    if not ok then
        icon:Hide()
        return
    end
    if HealLane.IsSecretValue(iconIndex) then
        if not SetRaidTargetIconTexture then
            icon:Hide()
            return
        end
        icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        SetRaidTargetIconTexture(icon, iconIndex)
        icon:Show()
        return
    end
    local texture = type(iconIndex) == "number" and HealLane.Raid_Textures[iconIndex]
    if not texture then
        icon:Hide()
        return
    end
    icon:SetTexCoord(0, 1, 0, 1)
    icon:SetTexture(texture)
    icon:Show()
end
function HealLane.QueueUpdateUnitRaidIcons()
    for i = 1, #HealLane.buttons do
        local btn = HealLane.buttons[i]
        if btn and btn:IsShown() and btn.unit then
            HealLane.UpdateUnitRaidIcon(btn)
        end
    end
end

local readyCheckStatuses
local readyCheckExpiresAt
local READY_CHECK_DURATION = 60
local readyCheckTextures = {
    waiting = "Interface\\RaidFrame\\ReadyCheck-Waiting",
    ready = "Interface\\RaidFrame\\ReadyCheck-Ready",
    notready = "Interface\\RaidFrame\\ReadyCheck-NotReady",
}

local function ReadyCheckGUID(unit)
    if not unit or not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or HealLane.IsSecretValue(guid) or type(guid) ~= "string" then return nil end
    return guid
end

function HealLane.UpdateUnitReadyCheckIcon(btn)
    local icon = btn.readyCheckIcon
    local guid = not btn.sim and ReadyCheckGUID(btn.unit)
    local status = guid and readyCheckStatuses and readyCheckStatuses[guid]
    if not status or not HealLane.S then
        icon:Hide()
        return
    end
    icon:SetTexture(readyCheckTextures[status])
    icon:Show()
end

function HealLane.UpdateUnitResurrectionIcon(btn)
    local icon = btn.resurrectionIcon
    if btn.sim or not btn.unit or not UnitHasIncomingResurrection or not UnitIsDeadOrGhost then
        icon:Hide()
        return
    end
    local dead = UnitIsDeadOrGhost(btn.unit)
    if HealLane.IsSecretValue(dead) or dead ~= true then
        icon:Hide()
        return
    end
    local hasIncomingResurrection = UnitHasIncomingResurrection(btn.unit)
    if HealLane.IsSecretValue(hasIncomingResurrection) or hasIncomingResurrection ~= true then
        icon:Hide()
        return
    end
    icon:Show()
end

function HealLane.QueueUpdateResurrectionIcons()
    for i = 1, #HealLane.buttons do
        local btn = HealLane.buttons[i]
        if btn and btn.resurrectionIcon then
            HealLane.UpdateUnitResurrectionIcon(btn)
        end
    end
end

function HealLane.INCOMING_RESURRECT_CHANGED()
    HealLane.QueueUpdateResurrectionIcons()
end

function HealLane.QueueUpdateReadyCheckIcons()
    for i = 1, #HealLane.buttons do
        local btn = HealLane.buttons[i]
        if btn and btn:IsShown() and btn.unit then
            HealLane.UpdateUnitReadyCheckIcon(btn)
        end
    end
end

function HealLane.READY_CHECK()
    readyCheckStatuses = {}
    readyCheckExpiresAt = GetTime() + READY_CHECK_DURATION * 2
    for i = 1, #HealLane.buttons do
        local btn = HealLane.buttons[i]
        if btn and btn.unit and not btn.sim then
            local isPlayer = UnitIsUnit(btn.unit, "player")
            local inGroup = (UnitInParty and UnitInParty(btn.unit))
                or (UnitInRaid and UnitInRaid(btn.unit))
            if isPlayer or inGroup then
                local guid = ReadyCheckGUID(btn.unit)
                if guid then readyCheckStatuses[guid] = "waiting" end
            end
        end
    end
    HealLane.QueueUpdateReadyCheckIcons()
end

function HealLane.READY_CHECK_CONFIRM(unit, ready)
    if not readyCheckStatuses then return end
    local guid = ReadyCheckGUID(unit)
    if not guid then return end
    readyCheckStatuses[guid] = ready == true and "ready" or "notready"
    HealLane.QueueUpdateReadyCheckIcons()
end

function HealLane.READY_CHECK_FINISHED()
    if readyCheckStatuses then
        readyCheckExpiresAt = GetTime() + READY_CHECK_DURATION
    end
end

function HealLane.ClearReadyCheck()
    readyCheckStatuses = nil
    readyCheckExpiresAt = nil
    HealLane.QueueUpdateReadyCheckIcons()
end

function HealLane.UpdateReadyCheckExpiry()
    if readyCheckExpiresAt and GetTime() >= readyCheckExpiresAt then
        HealLane.ClearReadyCheck()
    end
end
