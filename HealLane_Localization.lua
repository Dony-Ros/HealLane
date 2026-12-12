local HealLane = _G.HealLane

local LANGUAGES = {
    enUS = "English",
    ptBR = "Português (Brasil)",
    esES = "Español",
    koKR = "한국어",
    zhCN = "简体中文",
    ruRU = "Русский",
}

local TRANSLATIONS = {}

HealLane.Languages = LANGUAGES
HealLane.Locales = TRANSLATIONS

function HealLane.GetLanguage()
    local db = _G.HealLaneDB
    local language = type(db) == "table" and db.language
    return LANGUAGES[language] and language or "enUS"
end

function HealLane.SetLanguage(language)
    if not LANGUAGES[language] then return false end
    if type(_G.HealLaneDB) ~= "table" then _G.HealLaneDB = {} end
    _G.HealLaneDB.language = language
    return true
end

function HealLane.L(englishText)
    if type(englishText) ~= "string" then return englishText end
    local translations = TRANSLATIONS[HealLane.GetLanguage()]
    return translations and translations[englishText] or englishText
end
