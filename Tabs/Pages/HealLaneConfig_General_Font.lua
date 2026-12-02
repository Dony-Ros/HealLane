local HealLane = HealLane
function HealLane.BuildGeneralFontPage(page)
    local H = HealLane.ConfigHelpers
    local textBox = H.Section(page, "Shared text style", -4, 236, 8, 440)
    H.Label(textBox, "Font", 20, -38)
    H.AddDropdown(textBox, 54, -30, 165, {
        { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" },
        { "Fonts\\ARIALN.TTF", "Arial Narrow" },
        { "Fonts\\MORPHEUS.TTF", "Morpheus" },
        { "Fonts\\SKURRI.TTF", "Skurri" },
    }, function()
        local S = H.GetSettings()
        return S.fontFace or HealLane.DEFAULTS.fontFace
    end, function(value)
        H.GetSettings().fontFace = value
        HealLane.ApplyVisuals()
    end)
    H.Label(textBox, "Outline", 230, -38)
    H.AddDropdown(textBox, 270, -30, 145, {
        { "", "None" },
        { "OUTLINE", "Outline" },
        { "THICKOUTLINE", "Thick outline" },
    }, function()
        local S = H.GetSettings()
        return S.fontOutline or HealLane.DEFAULTS.fontOutline
    end, function(value)
        H.GetSettings().fontOutline = value
        HealLane.ApplyVisuals()
    end)
    H.AddSlider(textBox, "Text size", 20, -80, "fontSize", 6, 16, 1, HealLane.ApplyVisuals)
    H.AddCheck(textBox, "Shadow", 230, -82, "fontShadow", HealLane.ApplyVisuals)
    H.AddColor(textBox, "Shadow color", 20, -128, "fontShadowColor", HealLane.ApplyVisuals)
    H.AddCheck(textBox, "Monochrome", 230, -128, "fontMonochrome", HealLane.ApplyVisuals)
    H.AddSlider(textBox, "Shadow X", 20, -172, "fontShadowOffsetX", -3, 3, 1, HealLane.ApplyVisuals)
    H.AddSlider(textBox, "Shadow Y", 230, -172, "fontShadowOffsetY", -3, 3, 1, HealLane.ApplyVisuals)
    local nameBox = H.Section(page, "Unit name", -246, 126, 8, 440)
    H.Field(nameBox, "Alignment", 20, -32, 145, {
        { "LEFT", "Left" }, { "CENTER", "Center" }, { "RIGHT", "Right" },
    }, function()
        return H.GetSettings().nameJustifyH or "CENTER"
    end, function(value)
        H.GetSettings().nameJustifyH = value
        HealLane.ApplyVisuals()
    end)
    H.Field(nameBox, "Name color", 230, -32, 145, {
        { "class", "Class color" }, { "custom", "Custom color" }, { "white", "White" },
    }, function()
        return H.GetSettings().nameColorMode or "class"
    end, function(value)
        H.GetSettings().nameColorMode = value
        HealLane.ApplyVisuals()
    end)
    H.AddColor(nameBox, "Custom name color", 230, -94, "nameColor", HealLane.ApplyVisuals)
    local healthBox = H.Section(page, "Health text", -378, 126, 8, 440)
    H.Field(healthBox, "Display", 20, -32, 145, {
        { "none", "None" }, { "max", "Max health" }, { "missing", "Missing health" }, { "current", "Current health" }, { "percent", "Percent" },
    }, function()
        return H.GetSettings().hpMode or "none"
    end, function(value)
        H.GetSettings().hpMode = value
        HealLane.ApplyVisuals()
    end)
    H.Field(healthBox, "Color", 230, -32, 145, {
        { "white", "White" }, { "custom", "Custom color" },
    }, function()
        return H.GetSettings().healthTextColorMode or "white"
    end, function(value)
        H.GetSettings().healthTextColorMode = value
        HealLane.ApplyVisuals()
    end)
    H.AddColor(healthBox, "Custom color", 230, -94, "healthTextColor", HealLane.ApplyVisuals)
end
