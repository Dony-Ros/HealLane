local HealLane = HealLane
function HealLane.BuildHotsTab(page)
    local H = HealLane.ConfigHelpers
    local MAXROWS = 16
    local rows = {}
    local List
    local function Settings() return H.GetSettings() end
    H.AddButton(page, "Pick spell...", 25, -8, 140, function()
        H.OpenPicker(false, "Add HoT", function(entry)
            local hots = Settings().hots
            local count = 0
            for _ in pairs(hots) do count = count + 1 end
            if count >= MAXROWS and not hots[entry.name] then
                DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: HoT list is full (%s)"):format(MAXROWS))
                return
            end
            hots[entry.name] = true
            List()
            HealLane.ApplyVisuals()
        end)
    end)
    local spellInput = CreateFrame("EditBox", H.Name(), page, "InputBoxTemplate")
    HealLane.ConfigUI:StyleEditBox(spellInput)
    spellInput:SetAutoFocus(false)
    spellInput:SetWidth(125)
    spellInput:SetHeight(20)
    spellInput:SetMaxLetters(80)
    spellInput:SetPoint("TOPLEFT", 178, -10)
    spellInput:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local function AddSpell(value)
        local query = H.Trim(value)
        if query == "" then return end
        local spellName = HealLane.GetSpellInfo(tonumber(query) or query)
        if not spellName or spellName == "" then
            DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: Spell not found. Enter a valid spell name or ID."))
            return
        end
        local hots = Settings().hots
        local count = 0
        for _ in pairs(hots) do count = count + 1 end
        if count >= MAXROWS and not hots[spellName] then
            DEFAULT_CHAT_FRAME:AddMessage(HealLane.L("HealLane: HoT list is full (%s)"):format(MAXROWS))
            return
        end
        hots[spellName] = true
        spellInput:SetText("")
        spellInput:ClearFocus()
        List()
        HealLane.ApplyVisuals()
    end
    spellInput:SetScript("OnEnterPressed", function(self) AddSpell(self:GetText()) end)
    H.AddButton(page, "Add name/ID", 315, -8, 105, function() AddSpell(spellInput:GetText()) end)
    for i = 1, MAXROWS do
        local row = CreateFrame("Frame", nil, page)
        row:SetWidth(370)
        row:SetHeight(20)
        row:SetPoint("TOPLEFT", 25, -42 - (i - 1) * 22)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetWidth(18)
        row.icon:SetHeight(18)
        row.icon:SetPoint("LEFT", 0, 0)
        row.text = HealLane.CreateFontString(row, nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        HealLane.ConfigUI:StyleText(row.text)
        row.remove = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        HealLane.ConfigUI:StyleButton(row.remove)
        row.remove:SetWidth(22)
        row.remove:SetHeight(20)
        row.remove:SetPoint("RIGHT", -5, 0)
        row.remove:SetText("X")
        row.remove:SetScript("OnClick", function()
            Settings().hots[row.spell] = nil
            List()
            HealLane.ApplyVisuals()
        end)
        rows[i] = row
    end
    List = function()
        local names = {}
        for name in pairs(Settings().hots) do names[#names + 1] = name end
        table.sort(names)
        for i, row in ipairs(rows) do
            local name = names[i]
            if name then
                row.spell = name
                row.text:SetText(name)
                row.icon:SetTexture(HealLane.GetSpellTexture(name))
                row:Show()
            else
                row:Hide()
            end
        end
    end
    HealLane.AddConfigWidget(List)
end
