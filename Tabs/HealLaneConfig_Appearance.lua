local HealLane = HealLane
function HealLane.BuildAppearanceTab(page)
    local H = HealLane.ConfigHelpers
    local builders = {
        HealLane.BuildAppGeneral,
        HealLane.BuildAppHealing,
        HealLane.BuildAppBars,
        HealLane.BuildAppIcons,
        HealLane.BuildAppSorting,
    }
    local labels = { "General", "Healing", "Bars", "Icons", "Sorting" }
    local subPages, subTabs = {}, {}
    local function Select(index)
        for i, subPage in ipairs(subPages) do
            if i == index then subPage:Show() else subPage:Hide() end
            HealLane.ConfigUI:SetTabSelected(subTabs[i], i == index)
        end
    end
    for i, build in ipairs(builders) do
        local index = i
        local tab = HealLane.ConfigUI:CreateTabButton(page, labels[i], 74, 22, function()
            Select(index)
        end)
        tab:SetPoint("TOPLEFT", 20 + (i - 1) * 76, -5)
        subTabs[i] = tab
        local subHolder = CreateFrame("Frame", nil, page)
        subHolder:SetPoint("TOPLEFT", 0, -30)
        subHolder:SetPoint("BOTTOMRIGHT", 0, 0)
        subHolder:Hide()
        local _, subPage = H.CreateScrollablePage(subHolder, 700)
        subPages[i] = subHolder
        build(subPage)
    end
    Select(1)
end
