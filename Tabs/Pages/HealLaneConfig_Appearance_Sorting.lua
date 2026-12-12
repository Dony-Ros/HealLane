local HealLane = HealLane
local FLAT = "Interface\\Buttons\\WHITE8x8"
local CHIP_W, CHIP_H, GAP, PAD = 58, 48, 4, 3
local TRACK_W, TRACK_H = 436, 58
local KEYS = { "TANK", "PLAYER", "HEALER", "DPS", "PETS", "TARGET", "BREAK" }
local CHIPS = {
    TANK = { label = "Tank", color = { 0.35, 0.55, 1 }, texture = HealLane.Role_Icons.TANK, tip = "Tanks" },
    PLAYER = { label = "You", color = { 1, 0.82, 0.2 }, portrait = true, tip = "Your own frame" },
    HEALER = { label = "Healer", color = { 0.3, 0.9, 0.4 }, texture = HealLane.Role_Icons.HEALER, tip = "Healers" },
    DPS = { label = "DPS", color = { 0.95, 0.35, 0.35 }, texture = HealLane.Role_Icons.DPS, tip = "Damage dealers and everyone else" },
    PETS = { label = "Pets", color = { 0.75, 0.55, 0.3 }, texture = "Interface\\Icons\\Ability_Hunter_MendPet", coords = { 0.08, 0.92, 0.08, 0.92 }, tip = "Pet frames" },
    TARGET = { label = "Target", color = { 0.7, 0.7, 0.7 }, texture = "Interface\\Icons\\Ability_Marksmanship", coords = { 0.08, 0.92, 0.08, 0.92 }, tip = "Temporary target frame" },
    BREAK = { label = "Break", color = { 1, 0.82, 0 }, tip = "Section break", desc = "In Spread mode, starts a new row section. Other layout modes ignore it." },
}
local SIMULATION_OPTIONS = {
    { 5, "5 players" },
    { 10, "10 players" },
    { 15, "15 players" },
    { 25, "25 players" },
    { 40, "40 players" },
}
local SIMULATIONS = {
    [5] = { TANK = 1, PLAYER = 1, HEALER = 0, DPS = 3, PETS = 0, TARGET = 0 },
    [10] = { TANK = 2, PLAYER = 1, HEALER = 1, DPS = 6, PETS = 0, TARGET = 0 },
    [15] = { TANK = 2, PLAYER = 1, HEALER = 2, DPS = 10, PETS = 0, TARGET = 0 },
    [25] = { TANK = 2, PLAYER = 1, HEALER = 4, DPS = 18, PETS = 0, TARGET = 0 },
    [40] = { TANK = 2, PLAYER = 1, HEALER = 7, DPS = 30, PETS = 0, TARGET = 0 },
}
function HealLane.BuildAppSorting(page)
    local H = HealLane.ConfigHelpers
    local chips, order = {}, {}
    local dragging, dragIndex
    local RefreshPreview
    local simulationSize = 5
    local function Apply()
        HealLane.MarkOrderDirty()
        HealLane.Refresh()
        RefreshPreview()
    end
    local roleBox = H.Section(page, "Role order", -4, 158)
    H.AddCheck(roleBox, "Enable role sorting", 8, -26, "sortByRole", Apply)
    H.Tooltip(roleBox.titleButton, "Drag roles to reorder. Layout mode controls how roles use the Columns setting. The Break chip starts a new section in Spread mode.")
    local track = H.Backdrop("Frame", nil, roleBox)
    track:SetWidth(TRACK_W) track:SetHeight(TRACK_H) track:SetPoint("TOPLEFT", 12, -92)
    track:SetBackdrop({ bgFile = FLAT })
    track:SetBackdropColor(0, 0, 0, 0.35)
    HealLane.ConfigUI:StylePanel(track, HealLane.ConfigUI:GetColors().panel)
    local slotTex = track:CreateTexture(nil, "BACKGROUND")
    slotTex:SetWidth(CHIP_W) slotTex:SetHeight(CHIP_H)
    slotTex:SetTexture(FLAT) slotTex:SetVertexColor(1, 1, 1, 0.12)
    slotTex:Hide()
    local function SlotX(i) return PAD + (i - 1) * (CHIP_W + GAP) end
    local function Layout()
        local j = 0
        for _, key in ipairs(order) do
            local chip = chips[key]
            if chip ~= dragging then
                j = j + 1
                local pos = (dragging and j >= dragIndex) and j + 1 or j
                chip:ClearAllPoints()
                chip:SetPoint("TOPLEFT", track, "TOPLEFT", SlotX(pos), -5)
            end
        end
        if dragging then
            slotTex:ClearAllPoints()
            slotTex:SetPoint("TOPLEFT", track, "TOPLEFT", SlotX(dragIndex), -5)
            slotTex:Show()
        else
            slotTex:Hide()
        end
    end
    local function Follow(self)
        local cx = GetCursorPosition() / track:GetEffectiveScale() - track:GetLeft()
        local x = math.max(0, math.min(cx - CHIP_W / 2, TRACK_W - CHIP_W))
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", track, "TOPLEFT", x, -5)
        local index = math.floor((cx - PAD) / (CHIP_W + GAP)) + 1
        index = math.max(1, math.min(index, #order))
        if index ~= dragIndex then
            dragIndex = index
            Layout()
        end
    end
    local function EndDrag(commit)
        local chip = dragging
        if not chip then return end
        chip:SetScript("OnUpdate", nil)
        chip:SetAlpha(1)
        chip:SetFrameLevel(track:GetFrameLevel() + 1)
        dragging = nil
        if commit then
            local from
            for i, key in ipairs(order) do
                if chips[key] == chip then from = i end
            end
            local key = table.remove(order, from)
            table.insert(order, math.min(dragIndex, #order + 1), key)
            HealLane.SetSortOrder(order)
            Apply()
        end
        Layout()
    end
    for _, key in ipairs(KEYS) do
        local def = CHIPS[key]
        local chip = H.Backdrop("Button", nil, track)
        chip:SetWidth(CHIP_W) chip:SetHeight(CHIP_H)
        chip:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        chip:SetBackdropColor(0, 0, 0, 0.7)
        chip:SetBackdropBorderColor(def.color[1], def.color[2], def.color[3], 1)
        HealLane.ConfigUI:StyleButton(chip)
        chip:SetHighlightTexture(FLAT) chip:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.12)
        chip.icon = chip:CreateTexture(nil, "ARTWORK")
        chip.icon:SetWidth(24) chip.icon:SetHeight(24) chip.icon:SetPoint("TOP", 0, -6)
        chip.icon:SetDrawLayer("OVERLAY")
        chip.icon:SetVertexColor(1, 1, 1, 1)
        chip.icon:SetAlpha(1)
        chip.label = HealLane.CreateFontString(chip, nil, "OVERLAY", "GameFontHighlightSmall")
        chip.label:SetPoint("BOTTOM", 0, 6) chip.label:SetText(HealLane.L(def.label))
        HealLane.ConfigUI:StyleText(chip.label)
        if key == "BREAK" then
            chip.icon:SetTexture(FLAT)
            chip.icon:SetVertexColor(def.color[1], def.color[2], def.color[3])
            chip.icon:SetWidth(4)
        elseif def.portrait then
            chip.icon:SetTexCoord(0, 1, 0, 1)
        else
            chip.icon:SetTexture(def.texture)
            if def.coords then
                chip.icon:SetTexCoord(def.coords[1], def.coords[2], def.coords[3], def.coords[4])
            else
                chip.icon:SetTexCoord(0, 1, 0, 1)
            end
        end
        chip:RegisterForDrag("LeftButton")
        chip:SetScript("OnDragStart", function(self)
            for i, k in ipairs(order) do
                if k == key then dragIndex = i end
            end
            dragging = self
            self:SetFrameLevel(track:GetFrameLevel() + 10)
            self:SetAlpha(0.9)
            self:SetScript("OnUpdate", Follow)
            Layout()
        end)
        chip:SetScript("OnDragStop", function() EndDrag(true) end)
        chip:SetScript("OnEnter", function(self)
            if dragging then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(HealLane.L(def.tip))
            GameTooltip:AddLine(HealLane.L(def.desc or "Drag to reorder."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
        chips[key] = chip
    end
    track:SetScript("OnHide", function() EndDrag(false) end)
    local function LoadChips()
        EndDrag(false)
        order = HealLane.GetSortOrder()
        SetPortraitTexture(chips.PLAYER.icon, "player")
        Layout()
    end
    local optionsBox = H.Section(page, "Options", -170, 172)
    H.Field(optionsBox, "Within each role", 20, -30, 140, HealLane.SORT_WITHIN_OPTIONS,
        function() return HealLane.GetSortWithin() end,
        function(v) HealLane.S.sortWithin = v Apply() end)
    local fillDirection = H.Field(optionsBox, "Fill direction", 250, -30, 140, HealLane.SORT_FILL_OPTIONS,
        function() return HealLane.GetSortFill() end,
        function(v) HealLane.S.sortFill = v Apply() end)
    H.Tooltip(fillDirection, "Used by the Continuous layout.")
    local roleLayout = H.Field(optionsBox, "Role layout", 20, -74, 180, HealLane.SORT_LAYOUT_OPTIONS,
        function() return HealLane.GetRoleLayoutMode() end,
        function(v) HealLane.S.roleLayoutMode = v Apply() end)
    H.Tooltip(roleLayout,
        "Spread: fills sections left-to-right, then wraps to another row.\n\nBy role: gives each role a column; extra roles share the last column.\n\nContinuous: follows Fill direction and ignores Break.")
    H.AddCheck(optionsBox, "Reverse order within roles", 8, -120, "sortReverse", Apply)
    local previewBox = H.Section(page, "Preview", -350, 190)
    H.Tooltip(previewBox.titleButton, "The simulation uses Columns, the selected role layout, and Frame Layout Direction from Appearance > General.")
    H.Field(previewBox, "Simulation", 14, -30, 140, SIMULATION_OPTIONS,
        function() return simulationSize end,
        function(value)
            value = tonumber(value)
            simulationSize = SIMULATIONS[value] and value or 5
            RefreshPreview()
        end)
    local offNote = H.Note(previewBox, "Role sorting is off.", 14, -78)
    local cells, legend = {}, {}
    local legendY = 0
    for _, key in ipairs(KEYS) do
        if key ~= "BREAK" then
            local def = CHIPS[key]
            local swatch = previewBox:CreateTexture(nil, "ARTWORK")
            swatch:SetWidth(10) swatch:SetHeight(10)
            swatch:SetPoint("TOPLEFT", 300, -30 - legendY * 16)
            swatch:SetTexture(FLAT)
            swatch:SetVertexColor(def.color[1], def.color[2], def.color[3])
            local fs = HealLane.CreateFontString(previewBox, nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("LEFT", swatch, "RIGHT", 6, 0)
            fs:SetText(HealLane.L(def.label))
            legendY = legendY + 1
            legend[key] = fs
        end
    end
    RefreshPreview = function()
        local S = HealLane.S
        for key, label in pairs(legend) do
            label:SetText(HealLane.L(CHIPS[key].label) .. " x" .. SIMULATIONS[simulationSize][key])
        end
        for _, cell in ipairs(cells) do cell:Hide() end
        if not S.sortByRole then
            offNote:Show()
            return
        end
        offNote:Hide()
        local cols = math.max(tonumber(S.cols) or 1, 1)
        local sorted, positions, rowCount, columnsUsed = HealLane.SortPreview(SIMULATIONS[simulationSize], cols)
        local pitch = math.max(math.min(12, math.floor(110 / rowCount)), 1)
        for i, cat in ipairs(sorted) do
            local cell = cells[i]
            if not cell then
                cell = previewBox:CreateTexture(nil, "ARTWORK")
                cell:SetTexture(FLAT)
                cells[i] = cell
            end
            local p, c = positions[i], CHIPS[cat].color
            local previewColumn = p.col
            local frameLayoutDirection = S.frameAnchor
            if frameLayoutDirection == "TOPRIGHT" then
                previewColumn = columnsUsed - p.col - 1
            end
            cell:SetVertexColor(c[1], c[2], c[3])
            cell:SetWidth(20) cell:SetHeight(math.max(pitch - 2, 1))
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", 14 + previewColumn * 22, -78 - p.row * pitch)
            cell:Show()
        end
    end
    H.AddButton(page, "Reset sorting", 0, 0, 140, function()
        HealLane.ResetSorting()
        Apply()
        HealLane.SyncConfig()
    end, "BOTTOMLEFT", nil, 15, 15)
    local function Reload()
        LoadChips()
        RefreshPreview()
    end
    page:SetScript("OnShow", Reload)
    HealLane.AddConfigWidget(Reload)
    Reload()
end
