local HealLane = HealLane
function HealLane.BuildGeneralOptionsPage(page)
    local H = HealLane.ConfigHelpers
    local L, R = 8, 235
    local frameBox = H.Section(page, "Frame", -4, 116)
    H.AddCheck(frameBox, "Lock frame", L, -26, "locked", HealLane.Refresh)
    H.AddCheck(frameBox, "Show player", L, -54, "showPlayer", HealLane.Refresh)
    H.AddCheck(frameBox, "Hide when solo (locked only)", L, -82, "hideSolo", HealLane.Refresh)
    H.AddCheck(frameBox, "Show pets", R, -54, "showPets", HealLane.Refresh)
    H.AddCheck(frameBox, "Show temporary target frame", R, -82, "showTempTarget", HealLane.Refresh)
    local displayBox = H.Section(page, "Display", -128, 126)
    H.AddCheck(displayBox, "Debuff outline", L, -26, "debuffBorder", HealLane.ApplyVisuals)
    H.AddCheck(displayBox, "Unit tooltip on hover", R, -26, "showTooltip", HealLane.ApplyVisuals)
    H.AddColor(displayBox, "Hover outline", R + 8, -58, "hoverColor", HealLane.ApplyVisuals)
    local behaviorBox = H.Section(page, "Behavior", -262, 150)
    H.AddCheck(behaviorBox, "Enable Smart Cast (Dispel/Ress)", L, -26, "smartCast", HealLane.ApplyVisuals)
    H.AddCheck(behaviorBox, "Hide Blizzard party frames", L, -54, "hideBlizzardPartyFrames", HealLane.SetBlizzardPartyFramesHidden)
    H.AddCheck(behaviorBox, "Hide Blizzard raid frames", L, -82, "hideBlizzardRaidFrames", HealLane.SetBlizzardRaidFramesHidden)
    H.Label(behaviorBox, "Simulation", 14, -120)
    H.AddDropdown(behaviorBox, 95, -112, 120, {
        { 0, "Off" }, { 5, "Party (5)" }, { 10, "Raid (10)" }, { 25, "Raid (25)" }, { 40, "Raid (40)" },
    }, function() return HealLane.simCount or 0 end, function(value) HealLane.SetSimulation(value) end)
    H.AddButton(page, "Reset position", 0, 0, 140, function() HealLane.ResetPosition() end, "BOTTOMLEFT", nil, 15, 15)
    H.AddButton(page, "Reset all settings", 0, 0, 160, function() HealLane.ResetAll() HealLane.SyncConfig() end, "BOTTOMRIGHT", nil, -15, 15)
end
