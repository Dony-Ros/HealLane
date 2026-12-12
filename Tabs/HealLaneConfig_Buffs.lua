local HealLane = HealLane
local S
local H = HealLane.ConfigHelpers
function HealLane.BuildBuffsTab(page)
    S = HealLane.S
    local MAXROWS = 16
    local MAX_ADVANCED_RULES = 16
    local rows = {}
    local List
    local advancedWindow
    local refreshAdvancedRules
    local function TargetOf(name)
        local t = name and S.trackBuffs[name]
        if not t or t == true then return { any = true } end
        if type(t) == "string" then return { [t] = true } end
        return t
    end
    local function TargetSummary(row)
        local selected = TargetOf(row.spell)
        local count = 0
        for _, option in ipairs(HealLane.BUFF_TARGETS) do
            if selected[option[1]] then count = count + 1 end
        end
        if count == 0 then return HealLane.L("Select targets...") end
        if selected.any then return HealLane.L("Anyone") end
        if count == 1 then return HealLane.L("1 target selected") end
        return HealLane.L("%s targets selected"):format(count)
    end
    local function UpdateTargetDropdown(row)
        if row.targetDropdown then row.targetDropdown:Refresh() end
    end
    local advancedConditions = {
        { "always", "Always" },
        { "present", "Buff present" },
        { "absent", "Buff absent" },
    }
    local function AdvancedRules()
        local settings = HealLane.S or S
        if type(settings.advancedBuffRules) ~= "table" then settings.advancedBuffRules = {} end
        return settings.advancedBuffRules
    end
    local function SaveAdvancedRules()
        HealLane.SetSetting("advancedBuffRules", AdvancedRules())
        HealLane.ApplyVisuals()
        if refreshAdvancedRules then refreshAdvancedRules() end
    end
    local function BuildAdvancedWindow()
        if advancedWindow then return end
        advancedWindow = H.Backdrop("Frame", "HealLaneAdvancedBuffRules", page)
        advancedWindow:SetSize(640, 580)
        advancedWindow:SetPoint("CENTER", UIParent, "CENTER")
        advancedWindow:SetFrameStrata("FULLSCREEN_DIALOG")
        advancedWindow:SetMovable(true)
        advancedWindow:EnableMouse(true)
        advancedWindow:SetClampedToScreen(true)
        advancedWindow:RegisterForDrag("LeftButton")
        advancedWindow:SetScript("OnDragStart", advancedWindow.StartMoving)
        advancedWindow:SetScript("OnDragStop", advancedWindow.StopMovingOrSizing)
        advancedWindow:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        HealLane.ConfigUI:StylePanel(advancedWindow, HealLane.ConfigUI:GetColors().bg)
        advancedWindow:Hide()
        tinsert(UISpecialFrames, "HealLaneAdvancedBuffRules")

        local title = HealLane.CreateFontString(advancedWindow, nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOP", 0, -16)
        title:SetText(HealLane.L("Advanced Smart Buff Rules"))
        HealLane.ConfigUI:StyleText(title)
        local close = CreateFrame("Button", nil, advancedWindow, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -6, -6)
        local note = HealLane.CreateFontString(advancedWindow, nil, "OVERLAY", "GameFontHighlightSmall")
        note:SetPoint("TOPLEFT", 20, -42)
        note:SetWidth(565)
        note:SetJustifyH("LEFT")
        note:SetText(HealLane.L("Rules are checked from top to bottom. The first rule matching its target and condition is used; if its buff is already active, lower rules are not tried. Buffs from any caster count as present."))
        HealLane.ConfigUI:StyleText(note)

        H.AddButton(advancedWindow, "Add Rule...", 20, -66, 130, function()
            local rules = AdvancedRules()
            if #rules >= MAX_ADVANCED_RULES then
                DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Advanced buff rules are full (%s)"):format(MAX_ADVANCED_RULES))
                return
            end
            H.OpenPicker(false, "Add Advanced Buff Rule", function(entry)
                if entry.kind ~= "spell" then
                    DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Choose a spell for an advanced buff rule."))
                    return
                end
                rules[#rules + 1] = {
                    spell = entry.name,
                    targets = { any = true },
                    condition = "always",
                }
                SaveAdvancedRules()
            end)
        end)

        local scrollName = H.Name()
        local scroll = CreateFrame("ScrollFrame", scrollName, advancedWindow, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 14, -96)
        scroll:SetPoint("BOTTOMRIGHT", -34, 16)
        local content = CreateFrame("Frame", nil, scroll)
        content:SetWidth(590)
        content:SetHeight(MAX_ADVANCED_RULES * 38 + 8)
        scroll:SetScrollChild(content)
        scroll:EnableMouseWheel(true)
        local scrollBar = _G[scrollName .. "ScrollBar"]
        scroll:SetScript("OnMouseWheel", function(_, delta)
            if scrollBar then
                local _, maximum = scrollBar:GetMinMaxValues()
                scrollBar:SetValue(math.max(0, math.min(scrollBar:GetValue() - delta * 45, maximum)))
            end
        end)

        local function IsRuleTargetSelected(rule, target)
            if not rule or type(rule.targets) ~= "table" then return false end
            if target == "any" then return rule.targets.any or false end
            local class = target:match("^class:(.+)$")
            if class then
                return rule.targets.classes and rule.targets.classes[class] or false
            end
            return rule.targets[target] or false
        end
        local function ToggleRuleTarget(row, target)
            local rule = row.rule
            if not rule then return end
            rule.targets = type(rule.targets) == "table" and rule.targets or {}
            if target == "any" then
                rule.targets = rule.targets.any and {} or { any = true }
            else
                rule.targets.any = nil
                local class = target:match("^class:(.+)$")
                local selected = class
                    and rule.targets.classes and rule.targets.classes[class]
                    or not class and rule.targets[target]
                if class then
                    rule.targets.classes = rule.targets.classes or {}
                    if selected then
                        rule.targets.classes[class] = nil
                    else
                        rule.targets.classes[class] = true
                    end
                else
                    if selected then
                        rule.targets[target] = nil
                    else
                        rule.targets[target] = true
                    end
                end
            end
            SaveAdvancedRules()
        end
        local function TargetSummary(rule)
            if not rule then return HealLane.L("Select targets...") end
            local count = 0
            for _, option in ipairs(HealLane.BUFF_ADVANCED_TARGETS) do
                if IsRuleTargetSelected(rule, option[1]) then count = count + 1 end
            end
            if count == 0 then return HealLane.L("Select targets...") end
            if rule.targets.any then return HealLane.L("Anyone") end
            if count == 1 then return HealLane.L("1 target selected") end
            return HealLane.L("%s targets selected"):format(count)
        end
        local function MakeSmallButton(parent, text, x, width, onClick)
            local button = HealLane.ConfigUI:CreateButton(parent, text, width, 20, onClick)
            HealLane.ConfigUI:StyleButton(button)
            button:SetPoint("TOPLEFT", x, -7)
            return button
        end
        local ruleRows = {}
        refreshAdvancedRules = function()
            local rules = AdvancedRules()
            for i, row in ipairs(ruleRows) do
                local rule = rules[i]
                if rule then
                    row.rule = rule
                    row.ruleIndex = i
                    row.text:SetText(rule.spell or "")
                    row.icon:SetTexture(HealLane.GetSpellTexture(rule.spell))
                    row.targets:Refresh()
                    local condition = rule.condition or "always"
                    if condition ~= "present" and condition ~= "absent" then condition = "always" end
                    row.condition:SetValue(condition)
                    if condition == "always" then
                        row.conditionSpell:Hide()
                    else
                        row.conditionSpell:SetText(rule.conditionSpell or HealLane.L("Choose buff..."))
                        row.conditionSpell:Show()
                    end
                    row.up:SetShown(i > 1)
                    row.down:SetShown(i < #rules)
                    row.remove:Show()
                    row:Show()
                else
                    row.rule = nil
                    row:Hide()
                end
            end
        end
        for i = 1, MAX_ADVANCED_RULES do
            local row = CreateFrame("Frame", nil, content)
            row:SetSize(570, 34)
            row:SetPoint("TOPLEFT", 8, -4 - (i - 1) * 38)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(18, 18)
            row.icon:SetPoint("LEFT", 0, 0)
            row.text = HealLane.CreateFontString(row, nil, "OVERLAY", "GameFontHighlight")
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.text:SetWidth(100)
            row.text:SetJustifyH("LEFT")
            HealLane.ConfigUI:StyleText(row.text)
            row.targets = HealLane.ConfigUI:CreateMultiDropdown(row, nil, 112,
                HealLane.BUFF_ADVANCED_TARGETS,
                function() return TargetSummary(row.rule) end,
                function(target) return IsRuleTargetSelected(row.rule, target) end,
                function(target) ToggleRuleTarget(row, target) end)
            row.targets:SetPoint("TOPLEFT", 126, -2)
            row.condition = HealLane.ConfigUI:CreateDropdown(row, nil, 104, advancedConditions,
                "always", function(value)
                    if row.rule then
                        row.rule.condition = value
                        SaveAdvancedRules()
                    end
                end)
            row.condition:SetPoint("TOPLEFT", 244, -2)
            row.conditionSpell = HealLane.ConfigUI:CreateButton(row, "Choose buff...", 118, 20, function()
                if not row.rule then return end
                H.OpenPicker(false, "Choose Required Buff", function(entry)
                    if entry.kind ~= "spell" then
                        DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Choose a spell for the buff condition."))
                        return
                    end
                    row.rule.conditionSpell = entry.name
                    SaveAdvancedRules()
                end)
            end)
            HealLane.ConfigUI:StyleButton(row.conditionSpell)
            row.conditionSpell:SetPoint("TOPLEFT", 354, -7)
            row.up = MakeSmallButton(row, "^", 478, 22, function()
                local rules = AdvancedRules()
                local index = row.ruleIndex
                if index and index > 1 then
                    rules[index], rules[index - 1] = rules[index - 1], rules[index]
                    SaveAdvancedRules()
                end
            end)
            row.down = MakeSmallButton(row, "v", 504, 22, function()
                local rules = AdvancedRules()
                local index = row.ruleIndex
                if index and index < #rules then
                    rules[index], rules[index + 1] = rules[index + 1], rules[index]
                    SaveAdvancedRules()
                end
            end)
            row.remove = MakeSmallButton(row, "X", 530, 22, function()
                local rules = AdvancedRules()
                if row.ruleIndex then
                    table.remove(rules, row.ruleIndex)
                    SaveAdvancedRules()
                end
            end)
            ruleRows[i] = row
        end
        advancedWindow:SetScript("OnShow", function()
            if refreshAdvancedRules then refreshAdvancedRules() end
        end)
        page:HookScript("OnHide", function()
            advancedWindow:Hide()
        end)
    end

    local options = H.Section(page, "Options", -4, 176)
    H.AddButton(options, "Add Buff...", 12, -28, 140, function()
        H.OpenPicker(false, "Add Tracked Buff", function(e)
            local count = 0
            for _ in pairs(S.trackBuffs) do count = count + 1 end
            if count >= MAXROWS and not S.trackBuffs[e.name] then
                DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Buff tracking list is full (%s)"):format(MAXROWS))
                return
            end
            S.trackBuffs[e.name] = TargetOf(e.name)
            List()
        end)
    end)
    H.Field(options, "Recast buffs expiring within:", 250, -26, 120, HealLane.BUFF_EXPIRE_OPTIONS,
        function() return S.buffExpireWarn or 0 end,
        function(v) S.buffExpireWarn = v end)
    H.AddCheck(options, "Monitor missing buffs", 8, -80, "monitorMissingBuffs", HealLane.ApplyVisuals)
    H.AddCheck(options, "Highlight missing buffs", 235, -80, "buffBorder", HealLane.ApplyVisuals)
    H.AddCheck(options, "Check missing buffs on units in combat", 8, -108, "checkBuffsInCombat", HealLane.ApplyVisuals)
    H.AddColor(options, "Missing Buff Color", 243, -112, "buffsMissingColor", HealLane.ApplyVisuals)
    local advancedCheck = H.AddCheck(options, "Use advanced smart buff rules", 8, -142, "advancedBuffsEnabled", HealLane.ApplyVisuals)
    H.Tooltip(advancedCheck, "Use ordered rules below instead of the simple tracked-buff list. The simple settings are preserved.")
    H.AddButton(options, "Configure advanced rules...", 238, -140, 190, function()
        BuildAdvancedWindow()
        refreshAdvancedRules()
        advancedWindow:Show()
    end)
    H.Tooltip(options.titleButton, "Advanced mode uses the ordered rules instead of this simple tracked-buff list. The simple settings are preserved.")
    local listBox = H.Section(page, "Simple tracked buffs", -188, 384)
    H.Tooltip(listBox.titleButton, "Choose which unit types each buff is tracked on. Pets are always ignored. This list is preserved while advanced mode is active.")
    for i = 1, MAXROWS do
        local row = CreateFrame("Frame", nil, listBox)
        row:SetWidth(436)
        row:SetHeight(24)
        row:SetPoint("TOPLEFT", 12, -28 - (i - 1) * 22)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetWidth(18) row.icon:SetHeight(18) row.icon:SetPoint("LEFT", 0, 0)
        row.text = HealLane.CreateFontString(row, nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.text:SetWidth(150)
        row.text:SetJustifyH("LEFT")
        HealLane.ConfigUI:StyleText(row.text)
        local function IsTargetSelected(target)
            local selected = TargetOf(row.spell)
            return selected and selected[target] or false
        end
        local function ToggleTarget(target)
            if not row.spell then return end
            local selected = TargetOf(row.spell)
            if target == "any" then
                if selected.any then
                    selected = {}
                else
                    selected = { any = true }
                end
            else
                selected.any = nil
                if selected[target] then
                    selected[target] = nil
                else
                    selected[target] = true
                end
            end
            S.trackBuffs[row.spell] = selected
            UpdateTargetDropdown(row)
            HealLane.ApplyVisuals()
        end
        row.targetDropdown = HealLane.ConfigUI:CreateMultiDropdown(row, nil, 150, HealLane.BUFF_TARGETS,
            function() return TargetSummary(row) end, IsTargetSelected, ToggleTarget)
        row.targetDropdown:SetPoint("TOPLEFT", 210, 2)
        row.remove = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        HealLane.ConfigUI:StyleButton(row.remove)
        row.remove:SetWidth(22) row.remove:SetHeight(20) row.remove:SetPoint("RIGHT", -5, 0) row.remove:SetText("X")
        row.remove:SetScript("OnClick", function()
            S.trackBuffs[row.spell] = nil
            List()
        end)
        rows[i] = row
    end
    List = function()
        local names = {}
        for n in pairs(S.trackBuffs) do names[#names + 1] = n end
        table.sort(names)
        for i, row in ipairs(rows) do
            local n = names[i]
            if n then
                row.spell = n
                row.text:SetText(n)
                row.icon:SetTexture(HealLane.GetSpellTexture(n))
                UpdateTargetDropdown(row)
                row:Show()
            else
                row.spell = nil
                row:Hide()
            end
        end
    end
    HealLane.AddConfigWidget(List)
    HealLane.AddConfigWidget(function()
        if advancedWindow and advancedWindow:IsShown() and refreshAdvancedRules then
            refreshAdvancedRules()
        end
    end)
end
