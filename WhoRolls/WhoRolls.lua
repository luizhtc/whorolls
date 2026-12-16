local addonName = ...

local rolls, byKey, dismissed = {}, {}, {}
local maxRolls = 40
local window, content, scroll
local rows = {}

local L = {
    offspec = "Need (off-spec)",
    waiting = "Waiting",
    empty = "No rolls this session.",
    unknownItem = "Unknown item",
    allPassed = "Everyone passed.",
    inProgress = "Roll in progress",
    waitingForData = "Waiting for game data...",
    unknown = "Unknown",
    clearButton = "Clear finished",
    cleared = "Finished rolls cleared.",
    help = "/wr - toggle | /wr test - example | /wr clear - clear finished",
}

if GetLocale() == "ptBR" then
    L.offspec = "Need (off-spec)"
    L.waiting = "Aguardando"
    L.empty = "Nenhuma rolagem nesta sessão."
    L.unknownItem = "Item desconhecido"
    L.allPassed = "Todos passaram."
    L.inProgress = "Rolagem em andamento"
    L.waitingForData = "Aguardando dados do jogo..."
    L.unknown = "Desconhecido"
    L.clearButton = "Limpar finalizados"
    L.cleared = "Rolagens finalizadas removidas."
    L.help = "/wr - abrir ou fechar | /wr test - exemplo | /wr clear - limpar finalizados"
end

local choices = {
    [0] = { "Need", "ff70c8ff", "Interface\\Buttons\\UI-GroupLoot-Dice-Up" },
    [1] = { L.offspec, "ff70c8ff", "Interface\\Buttons\\UI-GroupLoot-Dice-Up" },
    [2] = { "Transmog", "ffb58cff", "Interface\\Buttons\\UI-GroupLoot-Transmog-Up" },
    [3] = { "Greed", "ffffd166", "Interface\\Buttons\\UI-GroupLoot-Coin-Up" },
    [4] = { L.waiting, "ff999999" },
    [5] = { "Pass", "ffaaaaaa", "Interface\\Buttons\\UI-GroupLoot-Pass-Up" },
}

local function printMessage(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff70c8ffWhoRolls:|r " .. message)
end

local function clearFinished()
    for i = #rolls, 1, -1 do
        local roll = rolls[i]
        if roll.done then
            byKey[roll.key] = nil
            dismissed[roll.key] = true
            table.remove(rolls, i)
        end
    end
end

local function trim()
    while #rolls > maxRolls do
        local index
        for i = #rolls, 1, -1 do
            if rolls[i].done then
                index = i
                break
            end
        end
        if not index then return end
        byKey[rolls[index].key] = nil
        dismissed[rolls[index].key] = true
        table.remove(rolls, index)
    end
end

local function makeRow(index)
    if rows[index] then return rows[index] end
    local row = CreateFrame("Button", nil, content)
    row:SetHeight(20)
    row:SetPoint("LEFT", content, "LEFT", 4, 0)
    row:SetPoint("RIGHT", content, "RIGHT", -4, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("LEFT", row, "LEFT", 3, 0)
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        if not self.link then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.link)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        if self.link and IsModifiedClick() then
            HandleModifiedItemClick(self.link)
        end
    end)
    rows[index] = row
    return row
end

local function refresh()
    if not content then return end
    for _, row in ipairs(rows) do row:Hide() end
    local index, y = 0, 0
    local function line(text, link, height, icon, alpha)
        index = index + 1
        local row = makeRow(index)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 4, -y)
        row:SetPoint("TOPRIGHT", content, "TOPRIGHT", -4, -y)
        row:SetHeight(height or 20)
        row:SetAlpha(alpha or 1)
        row.icon:SetTexture(icon)
        if icon then
            row.icon:SetAlpha(1)
            row.icon:Show()
        else
            row.icon:Hide()
        end
        row.text:ClearAllPoints()
        row.text:SetPoint("LEFT", icon and 22 or 4, 0)
        row.text:SetPoint("RIGHT", -4, 0)
        row.text:SetText(text)
        row.link = link
        row:Show()
        y = y + (height or 20)
    end

    if #rolls == 0 then
        line("|cff999999" .. L.empty .. "|r")
    end
    for _, roll in ipairs(rolls) do
        line(roll.link or "|cffffd166" .. L.unknownItem .. "|r", roll.link, 24)
        if roll.allPassed then
            line("|cffaaaaaa" .. L.allPassed .. "|r", nil, 17)
        elseif not roll.winner then
            line("|cff999999" .. L.inProgress .. "|r", nil, 17)
        end
        if #roll.players == 0 then
            line("|cff999999" .. L.waitingForData .. "|r", nil, 17)
        end
        for _, player in ipairs(roll.players) do
            local choice = choices[player.state] or { L.unknown, "ff999999" }
            local isWinner = player.isWinner or (roll.winner and player.name == roll.winner)
            if isWinner then
                choice = { choice[1], "ff55dd77", choice[3] }
            else
                choice = { choice[1], "99" .. choice[2]:sub(3), choice[3] }
            end
            choice[1] = choice[3] and "" or ("  " .. choice[1])
            local result = player.roll and ("  |cffffffff" .. player.roll .. "|r") or ""
            local winner = isWinner and "  *" or ""
            line("  |c" .. choice[2] .. (player.name or "?") .. "  " .. choice[1] .. "|r" .. result .. winner,
                nil, 18, choice[3], isWinner and 1 or 0.72)
        end
        y = y + 5
    end
    content:SetHeight(math.max(y, 1))
    local maxScroll = math.max(0, y - scroll:GetHeight())
    if scroll:GetVerticalScroll() > maxScroll then scroll:SetVerticalScroll(maxScroll) end
end

local function createWindow()
    if window then return end
    window = CreateFrame("Frame", "WhoRollsWindow", UIParent, "BackdropTemplate")
    window:SetSize(300, 320)
    window:SetPoint("CENTER")
    window:SetFrameStrata("MEDIUM")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        WhoRollsDB.position = { point, relativePoint, x, y }
    end)
    window:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })

    local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText("WhoRolls")

    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    local clear = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    clear:SetSize(120, 20)
    clear:SetPoint("BOTTOMLEFT", 12, 10)
    clear:SetText(L.clearButton)
    clear:SetScript("OnClick", function()
        clearFinished()
        refresh()
    end)

    scroll = CreateFrame("ScrollFrame", "WhoRollsScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -36)
    scroll:SetPoint("BOTTOMRIGHT", -28, 38)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(250, 1)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, self:GetVerticalScroll() - delta * 40)))
    end)

    local position = WhoRollsDB.position
    if type(position) == "table" and position[1] and position[2] and position[3] and position[4] then
        window:ClearAllPoints()
        window:SetPoint(position[1], UIParent, position[2], position[3], position[4])
    end
    window:Hide()
    refresh()
end

local function updateDrop(encounterID, lootListKey, info)
    if not info or not info.itemHyperlink then return end
    local key = tostring(encounterID) .. ":" .. tostring(lootListKey)
    if dismissed[key] then return end
    local roll = byKey[key]
    local isNew = not roll
    if isNew then
        roll = { key = key }
        byKey[key] = roll
        table.insert(rolls, 1, roll)
    end
    roll.link = info.itemHyperlink
    roll.allPassed = info.allPassed
    roll.winner = info.winner and info.winner.playerName or nil
    roll.done = info.allPassed or info.winner ~= nil
    local winners, others = {}, {}
    for _, player in ipairs(info.rollInfos or {}) do
        local entry = {
            name = player.playerName,
            state = player.state,
            roll = player.roll,
            isWinner = player.isWinner,
        }
        if entry.isWinner or (roll.winner and entry.name == roll.winner) then
            winners[#winners + 1] = entry
        else
            others[#others + 1] = entry
        end
    end
    for _, player in ipairs(others) do
        winners[#winners + 1] = player
    end
    roll.players = winners
    trim()
    createWindow()
    refresh()
    if isNew then window:Show() end
end

local function updateEncounter(encounterID)
    if not C_LootHistory or not C_LootHistory.GetSortedDropsForEncounter then return end
    local drops = C_LootHistory.GetSortedDropsForEncounter(encounterID)
    for _, info in ipairs(drops or {}) do
        updateDrop(encounterID, info.lootListKey, info)
    end
end

local function demo()
    dismissed["demo:1"] = nil
    updateDrop("demo", 1, {
        itemHyperlink = "|cffa335ee|Hitem:18832::::::::60:::::|h[Brutality Blade]|h|r",
        winner = { playerName = "Arthas" },
        rollInfos = {
            { playerName = "Arthas", state = 0, roll = 94, isWinner = true },
            { playerName = "Jaina", state = 0, roll = 72 },
            { playerName = "Thrall", state = 3, roll = 41 },
            { playerName = "Valeera", state = 5 },
            { playerName = "Anduin", state = 4 },
        },
    })
    window:Show()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("LOOT_HISTORY_UPDATE_DROP")
events:RegisterEvent("LOOT_HISTORY_UPDATE_ENCOUNTER")
events:RegisterEvent("LOOT_HISTORY_CLEAR_HISTORY")
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= addonName then return end
        WhoRollsDB = type(WhoRollsDB) == "table" and WhoRollsDB or {}
        createWindow()
    elseif event == "LOOT_HISTORY_CLEAR_HISTORY" then
        -- IDs can be reused when Blizzard clears its history.
        rolls, byKey, dismissed = {}, {}, {}
        refresh()
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
        updateEncounter(...)
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then
        local encounterID, lootListKey = ...
        if C_LootHistory and C_LootHistory.GetSortedInfoForDrop then
            updateDrop(encounterID, lootListKey, C_LootHistory.GetSortedInfoForDrop(encounterID, lootListKey))
        end
    end
end)

SLASH_WHOROLLS1 = "/whorolls"
SLASH_WHOROLLS2 = "/wr"
SlashCmdList.WHOROLLS = function(message)
    local command = (message or ""):lower():match("^%s*(%S*)")
    createWindow()
    if command == "" then
        if window:IsShown() then window:Hide() else window:Show() end
    elseif command == "test" then
        demo()
    elseif command == "clear" then
        clearFinished()
        refresh()
        printMessage(L.cleared)
    else
        printMessage(L.help)
    end
end
