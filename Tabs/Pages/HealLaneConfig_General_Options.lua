local HealLane = HealLane

local LANGUAGE_RELOAD_POPUP = "HEALLANE_RELOAD_FOR_LANGUAGE"
StaticPopupDialogs[LANGUAGE_RELOAD_POPUP] = {
    text = "",
    button1 = "",
    button2 = "",
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

function HealLane.BuildGeneralOptionsPage(page)
    local H = HealLane.ConfigHelpers
    local L, R = 8, 235
    local languageBox = H.Section(page, "Language", -4, 60)
    H.Label(languageBox, "Language", 14, -30)
    H.AddDropdown(languageBox, 86, -22, 155, {
        { "enUS", HealLane.Languages.enUS },
        { "ptBR", HealLane.Languages.ptBR },
        { "esES", HealLane.Languages.esES },
        { "koKR", HealLane.Languages.koKR },
        { "zhCN", HealLane.Languages.zhCN },
        { "ruRU", HealLane.Languages.ruRU },
    }, HealLane.GetLanguage, function(language)
        if HealLane.GetLanguage() == language then return end
        if HealLane.SetLanguage(language) then
            local popup = StaticPopupDialogs[LANGUAGE_RELOAD_POPUP]
            popup.text = HealLane.L("The selected language will take effect after reloading the UI. Reload now?")
            popup.button1 = HealLane.L("Reload now")
            popup.button2 = HealLane.L("Later")
            StaticPopup_Show(LANGUAGE_RELOAD_POPUP)
        end
    end)
    local frameBox = H.Section(page, "Frame", -72, 116)
    H.AddCheck(frameBox, "Lock frame", L, -26, "locked", HealLane.Refresh)
    H.AddCheck(frameBox, "Show player", L, -54, "showPlayer", HealLane.Refresh)
    H.AddCheck(frameBox, "Hide when solo (locked only)", L, -82, "hideSolo", HealLane.Refresh)
    H.AddCheck(frameBox, "Show pets", R, -54, "showPets", HealLane.Refresh)
    H.AddCheck(frameBox, "Show temporary target frame", R, -82, "showTempTarget", HealLane.Refresh)
    local displayBox = H.Section(page, "Display", -196, 126)
    H.AddCheck(displayBox, "Debuff outline", L, -26, "debuffBorder", HealLane.ApplyVisuals)
    H.AddCheck(displayBox, "Unit tooltip on hover", R, -26, "showTooltip", HealLane.ApplyVisuals)
    H.AddColor(displayBox, "Hover outline", R + 8, -58, "hoverColor", HealLane.ApplyVisuals)
    local behaviorBox = H.Section(page, "Behavior", -330, 150)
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
