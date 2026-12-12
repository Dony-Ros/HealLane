local HealLane = HealLane
local S
local frame, picker
local widgets, pages, tabs = {}, {}, {}
local seq = 0
local FLAT = "Interface\\Buttons\\WHITE8x8"
local function CreateBackdropFrame(frameType, name, parent, template)
    return HealLane.ConfigUI:CreateBackdropFrame(frameType, name, parent, template)
end
function HealLane.AddConfigWidget(fn) table.insert(widgets, fn) end
local function Name() seq = seq + 1 return "HealLaneCfg" .. seq end
local function CreateScrollablePage(parent, contentHeight)
    local scrollName = Name()
    local scroll = CreateFrame("ScrollFrame", scrollName, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", -22, 0)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(math.max(parent:GetWidth() - 22, 440))
    content:SetHeight(contentHeight or 700)
    scroll:SetScrollChild(content)
    local bar = _G[scrollName .. "ScrollBar"]
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        if bar then
            local _, maximum = bar:GetMinMaxValues()
            bar:SetValue(math.max(0, math.min(bar:GetValue() - delta * 45, maximum)))
        end
    end)
    return scroll, content
end
local function Sync()
    for _, fn in ipairs(widgets) do fn() end
end
function HealLane.SyncConfig()
    if frame and frame:IsShown() then Sync() end
end
local function AddCheck(parent, text, x, y, key, after)
    local name = Name()
    local cb = HealLane.ConfigUI:CreateCheckbox(parent, name, text, S[key], function(value)
        HealLane.SetSetting(key, value)
        after()
    end)
    cb:SetPoint("TOPLEFT", x, y)
    HealLane.ConfigUI:StyleCheckbox(cb)
    widgets[#widgets + 1] = function() cb:SetChecked(S[key]) end
    return cb
end
local function AddSlider(parent, text, x, y, key, lo, hi, step, after)
    local name = Name()
    local s
    s = HealLane.ConfigUI:CreateSlider(parent, name, text, 180, lo, hi, step, S[key], function(v)
        v = tonumber(string.format("%.2f", math.floor(v / step + 0.5) * step))
        if s.loading then return end
        if S[key] ~= v then HealLane.SetSetting(key, v) after() end
    end)
    s:SetPoint("TOPLEFT", x, y)
    widgets[#widgets + 1] = function()
        s.loading = true
        s:SetValue(S[key])
        s.loading = false
    end
    return s
end
local function AddButton(parent, text, x, y, w, onClick, anchorPoint, relativePoint, offsetX, offsetY)
    local b = HealLane.ConfigUI:CreateButton(parent, text, w, 24, onClick)
    HealLane.ConfigUI:StyleButton(b)
    if anchorPoint then
        b:SetPoint(anchorPoint, offsetX or 0, offsetY or 0)
    else
        b:SetPoint("TOPLEFT", x, y)
    end
    return b
end
local function AddColor(parent, text, x, y, key, after)
    local sw = HealLane.ConfigUI:CreateButton(parent, "", 24, 24)
    sw:SetWidth(24) sw:SetHeight(24) sw:SetPoint("TOPLEFT", x, y)
    HealLane.ConfigUI:StyleButton(sw)
    local border = sw:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -2, 2) border:SetPoint("BOTTOMRIGHT", 2, -2) HealLane.SetTextureColor(border, 0.6, 0.6, 0.6)
    local tex = sw:CreateTexture(nil, "ARTWORK")
    tex:SetDrawLayer("OVERLAY")
    tex:SetAllPoints() HealLane.SetTextureColor(tex, 1, 1, 1)
    local label = HealLane.CreateFontString(sw, nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", sw, "RIGHT", 10, 0) label:SetText(HealLane.L(text))
    HealLane.ConfigUI:StyleText(label)
    local function paint() tex:SetVertexColor(S[key][1], S[key][2], S[key][3]) end
    sw:SetScript("OnClick", function()
        local c = S[key]
        local function Save()
            c[1], c[2], c[3] = ColorPickerFrame:GetColorRGB()
            HealLane.SetSetting(key, c)
            paint()
            after()
        end
        local function Restore(previous)
            c[1], c[2], c[3] = previous.r, previous.g, previous.b
            HealLane.SetSetting(key, c)
            paint()
            after()
        end
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({
                r = c[1],
                g = c[2],
                b = c[3],
                hasOpacity = false,
                swatchFunc = Save,
                cancelFunc = Restore,
            })
        else
            ColorPickerFrame.hasOpacity = false
            ColorPickerFrame.previousValues = { r = c[1], g = c[2], b = c[3] }
            ColorPickerFrame.func = Save
            ColorPickerFrame.cancelFunc = Restore
            ColorPickerFrame:SetColorRGB(c[1], c[2], c[3])
            ColorPickerFrame:Hide()
            ColorPickerFrame:Show()
        end
    end)
    widgets[#widgets + 1] = paint
end
local function AddDropdown(parent, x, y, width, options, get, set)
    local name = Name()
    local uiOptions = {}
    for _, option in ipairs(options) do
        uiOptions[#uiOptions + 1] = { value = option[1], label = HealLane.L(option[2]) }
    end
    local dd = HealLane.ConfigUI:CreateDropdown(parent, name, width, uiOptions, get(), function(value)
        set(value)
    end)
    dd:SetPoint("TOPLEFT", x, y)
    widgets[#widgets + 1] = function() dd:SetValue(get()) end
    return dd
end
local function Trim(s) return (s or ""):gsub("^%s+", ""):gsub("%s+$", "") end
local ROWS, ROW_H = 16, 24 -- Increased visible rows for bigger window
local function BuildPicker()
    picker = CreateBackdropFrame("Frame", "HealLanePicker", UIParent)
    picker:SetWidth(320) picker:SetHeight(480) -- Slightly bigger picker
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:EnableMouse(true) picker:EnableMouseWheel(true) picker:SetClampedToScreen(true)
    picker:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    HealLane.ConfigUI:StylePanel(picker, HealLane.ConfigUI:GetColors().bg)
    picker:Hide()
    tinsert(UISpecialFrames, "HealLanePicker")
    picker.title = HealLane.CreateFontString(picker, nil, "OVERLAY", "GameFontNormalLarge")
    picker.title:SetPoint("TOP", 0, -16)
    HealLane.ConfigUI:StyleText(picker.title)
    local close = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    local searchLabel = HealLane.CreateFontString(picker, nil, "OVERLAY", "GameFontNormal")
    searchLabel:SetPoint("TOPLEFT", 22, -44) searchLabel:SetText(HealLane.L("Search"))
    HealLane.ConfigUI:StyleText(searchLabel)
    local search = CreateFrame("EditBox", Name(), picker, "InputBoxTemplate")
    HealLane.ConfigUI:StyleEditBox(search)
    search:SetAutoFocus(false) search:SetWidth(190) search:SetHeight(20) search:SetMaxLetters(40) search:SetPoint("TOPLEFT", 78, -40)
    local allName = Name()
    local all = HealLane.ConfigUI:CreateCheckbox(picker, allName, HealLane.L("Show all spells"), false, function()
        picker.Refilter()
    end)
    all:SetPoint("TOPLEFT", 18, -62)
    HealLane.ConfigUI:StyleCheckbox(all)
    picker.allCheckbox = all
    local scrollName = Name()
    local scroll = CreateFrame("ScrollFrame", scrollName, picker, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -92) scroll:SetPoint("BOTTOMRIGHT", -34, 14)
    local filtered, rows = {}, {}
    local function UpdateList()
        local offset = FauxScrollFrame_GetOffset(scroll)
        FauxScrollFrame_Update(scroll, #filtered, ROWS, ROW_H)
        for i = 1, ROWS do
            local row, e = rows[i], filtered[offset + i]
            if e then
                row.entry = e row.icon:SetTexture(e.icon) row.text:SetText(e.name .. (HealLane.CLICK_TAGS[e.kind] or "")) row:Show()
            else row.entry = nil row:Hide() end
        end
    end
    function picker.Refilter()
        local q = Trim(search:GetText()):lower()
        wipe(filtered)
        for _, e in ipairs(picker.entries or {}) do
            if (not picker.roleMenuOnly or (e.kind == "action" and e.action == "role"))
                and (e.kind ~= "spell" or all:GetChecked() or e.helpful)
                and (q == "" or e.name:lower():find(q, 1, true)) then
                filtered[#filtered + 1] = e
            end
        end
        _G[scrollName .. "ScrollBar"]:SetValue(0) scroll.offset = 0 UpdateList()
    end
    scroll:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, UpdateList) end)
    picker:SetScript("OnMouseWheel", function(_, delta) local bar = _G[scrollName .. "ScrollBar"] bar:SetValue(bar:GetValue() - delta * ROW_H * 3) end)
    search:SetScript("OnTextChanged", function() picker.Refilter() end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    all:SetScript("OnClick", function() picker.Refilter() end)
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, picker)
        row:SetFrameLevel(scroll:GetFrameLevel() + 10)
        row:SetWidth(266) row:SetHeight(ROW_H) row:SetPoint("TOPLEFT", 16, -92 - (i - 1) * ROW_H)
        row:EnableMouse(true)
        row:RegisterForClicks("LeftButtonUp")
        row:SetHighlightTexture(FLAT) row:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.15)
        row.icon = row:CreateTexture(nil, "ARTWORK") row.icon:SetWidth(20) row.icon:SetHeight(20) row.icon:SetPoint("LEFT", 2, 0)
        row.text = HealLane.CreateFontString(row, nil, "OVERLAY", "GameFontHighlight") row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0) row.text:SetPoint("RIGHT", -4, 0) row.text:SetJustifyH("LEFT")
        HealLane.ConfigUI:StyleText(row.text)
        row:SetScript("OnEnter", function(self)
            local entry = self.entry
            if entry and entry.kind == "spell" and entry.index then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if entry.spellID and GameTooltip.SetSpellByID then
                    GameTooltip:SetSpellByID(entry.spellID)
                    GameTooltip:Show()
                elseif GameTooltip.SetSpell then
                    GameTooltip:SetSpell(entry.index, "spell")
                    GameTooltip:Show()
                end
            end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:SetScript("OnClick", function(self)
            local cb, e = picker.callback, self.entry
            picker:Hide() if cb and e then cb(e) end
        end)
        rows[i] = row
    end
    picker.search = search
end
local function OpenPicker(withMacros, title, callback, showAllSpells, roleMenuOnly)
    if not picker then BuildPicker() end
    HealLane.ScanSpells()
    local entries = {}
    for _, e in ipairs(HealLane.spells or {}) do entries[#entries + 1] = e end
    if withMacros then
        for _, macro in ipairs(HealLane.GetClickMacros()) do entries[#entries + 1] = macro end
        for _, action in ipairs(HealLane.CLICK_ACTIONS) do
            entries[#entries + 1] = { name = action.name, icon = action.icon, kind = "action", action = action.action }
        end
    end
    picker.entries = entries
    picker.callback = callback
    picker.roleMenuOnly = roleMenuOnly and true or false
    picker.title:SetText(HealLane.L(title))
    picker.search:SetText("")
    picker.allCheckbox:SetChecked(showAllSpells and true or false)
    if picker.roleMenuOnly then picker.allCheckbox:Hide() else picker.allCheckbox:Show() end
    picker:ClearAllPoints()
    picker:SetPoint("TOPLEFT", frame, "TOPRIGHT", -4, 0)
    picker:Show()
    picker.Refilter()
    picker.search:SetFocus()
end
local function Label(page, text, x, y)
    local fs = HealLane.CreateFontString(page, nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", x, y) fs:SetText(HealLane.L(text))
    HealLane.ConfigUI:StyleText(fs)
    return fs
end
local function Note(parent, text, x, y)
    local fs = HealLane.CreateFontString(parent, nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y) fs:SetText(HealLane.L(text)) fs:SetTextColor(0.7, 0.7, 0.7)
    HealLane.ConfigUI:StyleText(fs, HealLane.ConfigUI:GetColors().muted)
    return fs
end
local function Tooltip(element, text)
    HealLane.ConfigUI:SetTooltip(element, text)
end
local function Field(parent, text, x, y, width, options, get, set)
    Label(parent, text, x, y)
    return AddDropdown(parent, x - 16, y - 18, width, options, get, set)
end
local function Section(page, title, y, h, x, w)
    local c = CreateBackdropFrame("Frame", nil, page)
    c:SetWidth(w or 460) c:SetHeight(h) c:SetPoint("TOPLEFT", x or 10, y)
    c:SetBackdrop({ bgFile = FLAT, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    c:SetBackdropColor(0, 0, 0, 0.35)
    c:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    HealLane.ConfigUI:StylePanel(c, HealLane.ConfigUI:GetColors().panel)
    local titleButton = CreateFrame("Button", nil, c)
    titleButton:SetPoint("TOPLEFT", 12, -2)
    titleButton:SetSize(math.max((w or 460) - 24, 1), 20)
    local fs = HealLane.CreateFontString(titleButton, nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("LEFT")
    fs:SetText(HealLane.L(title))
    HealLane.ConfigUI:StyleText(fs)
    c.titleButton = titleButton
    return c
end
-- Expose to the other config files
HealLane.ConfigHelpers = {
    Backdrop = CreateBackdropFrame,
    Name = Name,
    AddCheck = AddCheck,
    AddSlider = AddSlider,
    AddButton = AddButton,
    AddColor = AddColor,
    AddDropdown = AddDropdown,
    OpenPicker = OpenPicker,
    Label = Label,
    Note = Note,
    Tooltip = Tooltip,
    Field = Field,
    Section = Section,
    CreateScrollablePage = CreateScrollablePage,
    GetSettings = function() return S end,
    Trim = Trim,
    WrapText = function(fontString, width) return HealLane.ConfigUI:WrapText(fontString, width) end,
}
local function Select(index)
    for i, p in ipairs(pages) do
        if i == index then
            p:Show()
        else
            p:Hide()
        end
        HealLane.ConfigUI:SetTabSelected(tabs[i], i == index)
    end
end
local function Build()
    frame = CreateBackdropFrame("Frame", "HealLaneConfigFrame", UIParent)
    frame:SetWidth(500) frame:SetHeight(660)
    frame:SetPoint("CENTER") frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true) frame:EnableMouse(true) frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving) frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 }
    })
    HealLane.ConfigUI:StylePanel(frame, HealLane.ConfigUI:GetColors().bg)
    frame:Hide()
    local title = HealLane.CreateFontString(frame, nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -16) title:SetText(HealLane.L("HealLane"))
    HealLane.ConfigUI:StyleText(title)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    tinsert(UISpecialFrames, "HealLaneConfigFrame")
    -- Main Tabs
    local builders = { HealLane.BuildGeneralTab, HealLane.BuildAppearanceTab, HealLane.BuildClicksTab, HealLane.BuildHotsTab, HealLane.BuildCureTab, HealLane.BuildDebuffsTab, HealLane.BuildBuffsTab, HealLane.BuildModsTab, HealLane.BuildProfilesTab }
    local labels = { "General", "Appearance", "Clicks", "HoTs", "Cure", "Debuffs", "Buffs", "Mods", "Profiles" }
    if HealLane.IsPriest and HealLane.IsPriest() and type(HealLane.BuildPriestTab) == "function" then
        table.insert(builders, 8, HealLane.BuildPriestTab)
        table.insert(labels, 8, "Priest")
    end
    local TABS_PER_ROW = 7
    for i, build in ipairs(builders) do
        local index = i
        local tab = HealLane.ConfigUI:CreateTabButton(frame, labels[i], 64, 24, function()
            Select(index)
        end)
        local tabRow = math.floor((i - 1) / TABS_PER_ROW)
        local tabCol = (i - 1) % TABS_PER_ROW
        tab:SetPoint("TOPLEFT", 22 + tabCol * 66, -44 - tabRow * 26)
        tabs[index] = tab
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", 10, -102)
        page:SetPoint("BOTTOMRIGHT", -10, 12)
        page:Hide()
        pages[index] = page
        build(page)
    end
    frame:SetScript("OnShow", Sync)
    frame:SetScript("OnHide", function()
        HealLane.CapturePvpChanges()
        HealLane.AutoSaveActiveProfile()
        if picker then picker:Hide() end
    end)
    Select(1)
end
function HealLane.ToggleConfig()
    S = HealLane.S
    if not S then return end
    if not frame then Build() end
    if frame:IsShown() then frame:Hide() else frame:Show() end
end
SLASH_HEALLANE1 = "/heallane"
SLASH_HEALLANE2 = "/hl"
SlashCmdList["HEALLANE"] = function() HealLane.ToggleConfig() end
-- NEW: Slash command to reset settings
SLASH_HEALLANE_RESET1 = "/hlreset"
SlashCmdList["HEALLANE_RESET"] = function()
    if HealLane.ResetAll then
        HealLane.ResetAll()
        if HealLane.SyncConfig then HealLane.SyncConfig() end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00HealLane:|r " .. HealLane.L("Settings have been reset to default."))
    end
end
local panel = CreateFrame("Frame", "HealLaneOptionsPanel", UIParent)
panel.name = "HealLane"
local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
HealLane.ConfigUI:StyleButton(open)
open:SetWidth(160) open:SetHeight(24) open:SetPoint("TOPLEFT", 20, -20) open:SetText(HealLane.L("Open settings"))
open:SetScript("OnClick", function() HealLane.ToggleConfig() end)
if Settings and Settings.RegisterCanvasLayoutCategory then
    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end