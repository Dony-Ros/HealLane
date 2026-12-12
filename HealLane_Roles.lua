-- Role detection, role icons, and the Shift+wheel role menu.
local HealLane = HealLane
local focusMenuEntries = {}
local function SecureFocusMenuEntry(key, unit, text, afterFocus, checked)
    if not UIDropDownCustomMenuEntryMixin or not UIDropDownMenu_RegisterCustomFrame then
        return nil
    end
    local entry = focusMenuEntries[key]
    if not entry then
        entry = CreateFrame("Frame", nil, UIParent, "UIDropDownCustomMenuEntryTemplate")
        entry:SetHeight(18)
        entry.highlight = entry:CreateTexture(nil, "BACKGROUND")
        entry.highlight:SetAllPoints(entry)
        entry.highlight:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        entry.highlight:SetBlendMode("ADD")
        entry.highlight:SetAlpha(0.35)
        entry.highlight:Hide()
        entry.check = entry:CreateTexture(nil, "OVERLAY")
        entry.check:SetSize(14, 14)
        entry.check:SetPoint("LEFT", entry, "LEFT", 2, 0)
        entry.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        entry.check:Hide()
        entry.label = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallLeft")
        entry.label:SetPoint("LEFT", entry, "LEFT", 20, 0)
        entry.action = CreateFrame("Button", nil, entry, "SecureActionButtonTemplate")
        entry.action:SetAllPoints(entry)
        entry.action:SetAttribute("type1", "focus")
        entry.action:SetAttribute("useOnKeyDown", false)
        entry.action:RegisterForClicks("LeftButtonUp")
        entry.OnSetOwningButton = function(self)
            self:SetFrameLevel(self.owningButton:GetFrameLevel() + 1)
            self.action:SetFrameLevel(self:GetFrameLevel() + 1)
        end
        entry.action:HookScript("PostClick", function()
            local expectedGUID = entry.expectedGUID
            local focusedGUID = UnitGUID("focus")
            if not HealLane.IsSecretValue(focusedGUID) and focusedGUID == expectedGUID then
                if entry.afterFocus then
                    entry.afterFocus(expectedGUID)
                end
            else
                DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Could not set focus to the selected unit."))
            end
            CloseDropDownMenus()
        end)
        entry.action:HookScript("OnEnter", function()
            entry.highlight:Show()
        end)
        entry.action:HookScript("OnLeave", function()
            entry.highlight:Hide()
        end)
        focusMenuEntries[key] = entry
    end
    entry.expectedGUID = UnitGUID(unit)
    if HealLane.IsSecretValue(entry.expectedGUID) or type(entry.expectedGUID) ~= "string" then
        return nil
    end
    entry.afterFocus = afterFocus
    entry.label:SetText(text)
    entry:SetWidth(entry.label:GetStringWidth() + 28)
    if checked then
        entry.check:Show()
    else
        entry.check:Hide()
    end
    entry.action:SetAttribute("unit", unit)
    return entry
end
local function NormalizeRole(role)
    if type(role) ~= "string" or HealLane.IsSecretValue(role) then return nil end
    role = string.upper(role)
    if role == "TANK" or role == "MAINTANK" then return "TANK" end
    if role == "HEALER" then return "HEALER" end
    if role == "DAMAGER" or role == "DPS" then return "DAMAGER" end
end
local function AssignedRole(unit)
    if not unit then return nil end
    if UnitGroupRolesAssigned then
        local ok, role, isHeal, isDPS = pcall(UnitGroupRolesAssigned, unit)
        if ok then
            local normalized = NormalizeRole(role)
            if normalized then return normalized end
            if role == true and not HealLane.IsSecretValue(role) then return "TANK" end
            if isHeal == true and not HealLane.IsSecretValue(isHeal) then return "HEALER" end
            if isDPS == true and not HealLane.IsSecretValue(isDPS) then return "DAMAGER" end
        end
    end
    local raidIndex = tonumber(unit:match("^raid(%d+)$"))
    if raidIndex and GetRaidRosterInfo then
        local ok, _, _, _, _, _, _, _, _, _, raidRole, _, combatRole = pcall(GetRaidRosterInfo, raidIndex)
        if ok then
            local normalized = NormalizeRole(raidRole) or NormalizeRole(combatRole)
            if normalized then return normalized end
        end
    end
    if GetPartyAssignment then
        local ok, isMainTank = pcall(GetPartyAssignment, "MAINTANK", unit)
        if ok and isMainTank == true then return "TANK" end
    end
    if UnitIsUnit(unit, "player") then
        if GetLFGRoles then
            local ok, _, tank, healer, dps = pcall(GetLFGRoles)
            if ok then
                if tank == true then return "TANK" end
                if healer == true then return "HEALER" end
                if dps == true then return "DAMAGER" end
            end
        end
        if GetSpecialization and GetSpecializationRole then
            local ok, spec = pcall(GetSpecialization)
            if ok and spec then
                local okRole, specRole = pcall(GetSpecializationRole, spec)
                if okRole then return NormalizeRole(specRole) end
            end
        end
    end
end
local function UnitRole(unit)
    local S = HealLane.S
    local guid = UnitGUID and UnitGUID(unit)
    if HealLane.IsSecretValue(guid) or type(guid) ~= "string" then guid = nil end
    local override = guid and S and S.roleOverrides and S.roleOverrides[guid]
    if override == "TANK" or override == "HEALER" then return override end
    local role = AssignedRole(unit)
    if role == "TANK" or role == "HEALER" then return role end
    return "DPS"
end
local function IsTank(unit) return UnitRole(unit) == "TANK" end
local function IsHeal(unit) return UnitRole(unit) == "HEALER" end
local function IsDPS(unit)  return UnitRole(unit) == "DPS" end
-- 1 = tank, 2 = player, 3 = healer, 4 = everyone else
local function RolePriority(unit)
    if not UnitExists(unit) then return 4 end
    if IsTank(unit) then return 1 end
    if UnitIsUnit(unit, "player") then return 2 end
    if IsHeal(unit) then return 3 end
    if IsDPS(unit) then return 4 end
    return 4
end
local function SimRole(i, count)
    local tanks = count >= 10 and 2 or 1
    local extraHealers = math.max(math.floor(count / 5) - 1, 0)
    if i <= tanks then return "TANK" end
    if i == tanks + 1 then return "PLAYER" end
    if i <= tanks + 1 + extraHealers then return "HEALER" end
    return "DPS"
end
-- Expose to other modules
HealLane.UnitRole     = UnitRole
HealLane.IsTank       = IsTank
HealLane.IsHeal       = IsHeal
HealLane.IsDPS        = IsDPS
HealLane.RolePriority = RolePriority
HealLane.SimRole      = SimRole
HealLane.AssignedRole = AssignedRole
HealLane.Role_Icons = {
    ["TANK"]   = [[Interface\Addons\HealLane\Textures\role\1\tank.tga]],
    ["HEALER"] = [[Interface\Addons\HealLane\Textures\role\1\healer.tga]],
    ["DPS"]    = [[Interface\Addons\HealLane\Textures\role\1\dps.tga]],
    ["CUSTOM"] = [[Interface\Addons\HealLane\Textures\role\1\dps.tga]],
}
local function IsGrouped()
    return HealLane.NumRaid() > 0 or HealLane.NumParty() > 0
end
function HealLane.UpdateUnitRoleIcon(btn)
    local S = HealLane.S
    if btn.sim then
        local role = HealLane.SimRole(btn.sim, HealLane.simCount or 0)
        if role == "PLAYER" then role = "HEALER" end
        btn.role = role
        if S.showRoleIcon and HealLane.Role_Icons[role] then
            btn.roleIcon:SetTexture(HealLane.Role_Icons[role])
            btn.roleIcon:Show()
        else
            btn.roleIcon:Hide()
        end
        return
    end
    if not btn.unit then
        btn.roleIcon:Hide()
        return
    end
    if not S.showRoleIcon or not IsGrouped() then
        btn.roleIcon:Hide()
        return
    end
    if btn.role then
        btn.roleIcon:Show()
        btn.roleIcon:SetTexture(HealLane.Role_Icons[btn.role])
    else
        btn.roleIcon:Hide()
    end
end
-- Configurable role-menu bindings -----------------------------
local roleMenuFrame = CreateFrame("Frame", "HealLaneRoleMenu", UIParent, "UIDropDownMenuTemplate")
local roleMenuClickSlots = {
    LeftButton = 1,
    RightButton = 2,
    MiddleButton = 3,
    Button4 = 4,
    Button5 = 5,
}
function HealLane.IsRoleMenuBinding(slot)
    local S = HealLane.S
    if not S or not S.clicks then return false end
    local ctrl = IsControlKeyDown()
    local alt = IsAltKeyDown()
    local shift = IsShiftKeyDown()
    local prefix
    if ctrl and alt and shift then
        prefix = "alt-ctrl-shift-"
    elseif alt and ctrl then
        prefix = "alt-ctrl-"
    elseif alt and shift then
        prefix = "alt-shift-"
    elseif ctrl and shift then
        prefix = "ctrl-shift-"
    elseif alt then
        prefix = "alt-"
    elseif ctrl then
        prefix = "ctrl-"
    elseif shift then
        prefix = "shift-"
    else
        prefix = ""
    end
    return S.clicks[prefix .. slot] == "a:role"
end
function HealLane.IsRoleMenuClick(button)
    local slot = roleMenuClickSlots[button]
    return slot and HealLane.IsRoleMenuBinding(slot) or false
end
function HealLane.ShowRoleMenu(btn)
    local S = HealLane.S
    local unit = btn.unit
    if not unit or btn.sim then return end
    local guid = UnitGUID and UnitGUID(unit)
    if HealLane.IsSecretValue(guid) or type(guid) ~= "string" then guid = nil end
    local manualRole = guid and S.roleOverrides and S.roleOverrides[guid]
    UIDropDownMenu_Initialize(roleMenuFrame, function(self, level)
        local tracked = HealLane.IsTrackedTemporaryUnit and HealLane.IsTrackedTemporaryUnit(unit)
        if tracked then
            local untrackInfo = UIDropDownMenu_CreateInfo()
            untrackInfo.text = HealLane.L("Remove from Frame")
            untrackInfo.checked = true
            untrackInfo.isNotRadio = true
            untrackInfo.func = HealLane.UntrackTemporaryUnit
            UIDropDownMenu_AddButton(untrackInfo, level)
        elseif S.showTempTarget and HealLane.CanTrackTemporaryUnit
            and HealLane.CanTrackTemporaryUnit(unit) then
            local trackInfo = UIDropDownMenu_CreateInfo()
            trackInfo.notCheckable = true
            if HealLane.GetSpecialUnitMethod() == "nameplate" then
                trackInfo.text = HealLane.L("Add to Frame")
                trackInfo.func = function()
                    local ok, err = HealLane.TrackTemporaryUnit(guid)
                    if not ok then
                        DEFAULT_CHAT_FRAME:AddMessage("HealLane: " .. HealLane.L(tostring(err)))
                    else
                        DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Unit added to frame using its nameplate."))
                    end
                end
            else
                trackInfo.customFrame = SecureFocusMenuEntry("track", unit,
                    "Add to Frame", function(expectedGUID)
                    local ok, err = HealLane.TrackTemporaryUnit(expectedGUID)
                    if not ok then
                        DEFAULT_CHAT_FRAME:AddMessage("HealLane: " .. HealLane.L(tostring(err)))
                    else
                        DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Unit added to frame and set as focus."))
                    end
                end, false)
                if not trackInfo.customFrame then
                    trackInfo.text = HealLane.L("Focus action unavailable on this client")
                    trackInfo.disabled = true
                    trackInfo.notCheckable = true
                end
            end
            UIDropDownMenu_AddButton(trackInfo, level)
        end
        local tankInfo = UIDropDownMenu_CreateInfo()
        tankInfo.text = HealLane.L(manualRole == "TANK" and "Remove tank" or "Add tank")
        tankInfo.func = function()
            if guid then
                S.roleOverrides = S.roleOverrides or {}
                if manualRole == "TANK" then
                    S.roleOverrides[guid] = nil
                else
                    S.roleOverrides[guid] = "TANK"
                end
                btn.role = HealLane.UnitRole(unit)
                HealLane.UpdateUnitRoleIcon(btn)
                HealLane.MarkOrderDirty()
                HealLane.Refresh()
            end
        end
        UIDropDownMenu_AddButton(tankInfo, level)
        local healerInfo = UIDropDownMenu_CreateInfo()
        healerInfo.text = HealLane.L(manualRole == "HEALER" and "Remove heal" or "Add heal")
        healerInfo.func = function()
            if guid then
                S.roleOverrides = S.roleOverrides or {}
                if manualRole == "HEALER" then
                    S.roleOverrides[guid] = nil
                else
                    S.roleOverrides[guid] = "HEALER"
                end
                btn.role = HealLane.UnitRole(unit)
                HealLane.UpdateUnitRoleIcon(btn)
                HealLane.MarkOrderDirty()
                HealLane.Refresh()
            end
        end
        UIDropDownMenu_AddButton(healerInfo, level)
        local focusInfo = UIDropDownMenu_CreateInfo()
        focusInfo.notCheckable = true
        if InCombatLockdown() then
            focusInfo.text = HealLane.L("Set Focus is unavailable during combat")
            focusInfo.disabled = true
        else
            focusInfo.customFrame = SecureFocusMenuEntry("set", unit, "Set Focus", function()
                DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Focus set."))
            end)
            if not focusInfo.customFrame then
                focusInfo.text = HealLane.L("Focus action unavailable on this client")
                focusInfo.disabled = true
            end
        end
        UIDropDownMenu_AddButton(focusInfo, level)
    end, "MENU")
    ToggleDropDownMenu(1, nil, roleMenuFrame, "cursor")
end