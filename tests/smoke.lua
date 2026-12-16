-- Run from the project root with a Lua 5.1+ interpreter.
local objects, eventFrame = {}, nil
local methods = {}
local mt = { __index = function(_, key)
    return methods[key] or function() end
end }

function methods:SetScript(name, fn) self.scripts[name] = fn end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:SetText(text) self.text = text end
function methods:SetTexture(texture) self.texture = texture end
function methods:SetHeight(height) self.height = height end
function methods:GetHeight() return rawget(self, "height") or 300 end
function methods:SetVerticalScroll(value) self.scroll = value end
function methods:GetVerticalScroll() return rawget(self, "scroll") or 0 end
function methods:CreateTexture()
    local texture = setmetatable({ parent = self, scripts = {}, events = {}, visible = false }, mt)
    objects[#objects + 1] = texture
    return texture
end
function methods:Show() self.visible = true end
function methods:Hide() self.visible = false end
function methods:IsShown() return self.visible end
function methods:CreateFontString()
    local font = setmetatable({ parent = self, scripts = {}, events = {}, visible = false }, mt)
    objects[#objects + 1] = font
    return font
end
function methods:GetPoint() return "CENTER", UIParent, "CENTER", 0, 0 end

function CreateFrame(kind, name, parent)
    local frame = setmetatable({ name = name, parent = parent, scripts = {}, events = {}, visible = false }, mt)
    objects[#objects + 1] = frame
    if name == "WhoRollsWindow" then WhoRollsWindow = frame end
    if not name and not parent and kind == "Frame" then eventFrame = frame end
    return frame
end

UIParent = {}
GameTooltip = setmetatable({}, mt)
DEFAULT_CHAT_FRAME = { AddMessage = function() end }
SlashCmdList = {}
function IsModifiedClick() return false end
local locale = arg and arg[1] or "enUS"
function GetLocale() return locale end
local waiting = locale == "ptBR" and "Aguardando" or "Waiting"
local allPassed = locale == "ptBR" and "Todos passaram" or "Everyone passed"

local drops = {}
C_LootHistory = {
    GetSortedInfoForDrop = function(encounter, key) return drops[encounter .. ":" .. key] end,
    GetSortedDropsForEncounter = function(encounter)
        local result = {}
        for key, value in pairs(drops) do
            if key:match("^" .. encounter .. ":") then result[#result + 1] = value end
        end
        return result
    end,
}

local function fire(event, ...)
    assert(eventFrame.events[event], "event not registered: " .. event)
    eventFrame.scripts.OnEvent(eventFrame, event, ...)
end

local function visibleText(needle)
    for _, object in ipairs(objects) do
        local text, parent = rawget(object, "text"), rawget(object, "parent")
        if text and parent and parent.visible
            and text:find(needle, 1, true) then return true end
    end
    return false
end

local function visibleTexture(needle)
    for _, object in ipairs(objects) do
        local texture, parent = rawget(object, "texture"), rawget(object, "parent")
        if texture and texture:find(needle, 1, true) and object.visible and parent and parent.visible then
            return true
        end
    end
    return false
end

assert(loadfile("WhoRolls/WhoRolls.lua"))("WhoRolls")
fire("ADDON_LOADED", "WhoRolls")
SlashCmdList.WHOROLLS("test")
assert(WhoRollsWindow:IsShown() and visibleText("Arthas") and visibleText("94"))
assert(visibleTexture("UI-GroupLoot-Dice-Up") and visibleTexture("UI-GroupLoot-Coin-Up")
    and visibleTexture("UI-GroupLoot-Pass-Up"))
SlashCmdList.WHOROLLS("clear")
assert(not visibleText("Arthas"))
SlashCmdList.WHOROLLS("test")
assert(visibleText("Arthas"), "demo can be repeated after clearing")
SlashCmdList.WHOROLLS("clear")

drops["1:1"] = {
    lootListKey = 1, itemHyperlink = "[Item A]", rollInfos = {
        { playerName = "Alice", state = 3, roll = 88 },
        { playerName = "Bob", state = 4 },
    },
}
fire("LOOT_HISTORY_UPDATE_DROP", 1, 1)
assert(visibleText("Alice") and visibleTexture("UI-GroupLoot-Coin-Up") and visibleText(waiting))
SlashCmdList.WHOROLLS("clear")
assert(visibleText("Alice"), "active rolls must not be cleared")
drops["1:1"].winner = { playerName = "Alice" }
drops["1:1"].rollInfos[1].isWinner = true
fire("LOOT_HISTORY_UPDATE_DROP", 1, 1)
assert(visibleText("|cff55dd77Alice") and visibleText("88"))
drops["1:2"] = {
    lootListKey = 2, itemHyperlink = "[Item A]", allPassed = true,
    rollInfos = { { playerName = "Bob", state = 5 } },
}
fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 1)
assert(visibleText(allPassed) and visibleText("Alice"))
SlashCmdList.WHOROLLS("clear")
fire("LOOT_HISTORY_UPDATE_ENCOUNTER", 1)
assert(not visibleText("Alice") and not visibleText(allPassed), "cleared rolls must stay cleared")
fire("LOOT_HISTORY_CLEAR_HISTORY")
fire("LOOT_HISTORY_UPDATE_DROP", 1, 1)
assert(visibleText("Alice"), "history IDs can be reused after reset")
print("WhoRolls smoke test (" .. locale .. "): OK")
