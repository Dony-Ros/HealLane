local HealLane = HealLane
function HealLane.BuildPriestTab(page)
    local H = HealLane.ConfigHelpers
    local overlay = H.Section(page, "Weakened Soul", -4, 112)
    H.AddCheck(overlay, "Show overlay for Weakened Soul (6788)", 8, -30,
        "priestTrackWeakenedSoul", HealLane.RefreshPriestOverlays)
    H.AddColor(overlay, "Overlay color", 14, -66,
        "priestWeakenedSoulColor", HealLane.RefreshPriestOverlays)
    local absorbs = H.Section(page, "Absorb prediction", -128, 112)
    H.AddCheck(absorbs, "Show absorb segment", 8, -34,
        "priestShowAbsorbs", HealLane.RefreshPriestAbsorbBars)
    H.AddColor(absorbs, "Absorb color", 14, -66,
        "priestAbsorbColor", HealLane.RefreshPriestAbsorbBars)
end
