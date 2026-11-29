-- A small stand-in for the WoW: Forever client, enough to load SoulSource and
-- drive it with events. Run the tests with:  lua5.1 tests/run.lua

local M = {}

M.now, M.clock = 1000, 5000
function GetTime() return M.now end
function time() return M.clock end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
tinsert = table.insert
UISpecialFrames, SlashCmdList, StaticPopupDialogs = {}, {}, {}
GetBuildInfo = function() return "1.60.1", "70205", "Oct 1 2026", 16001 end
Enum = {
    BagIndex = { Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 5,
        CharacterBankTab_1 = 6, CharacterBankTab_2 = 7 },
    PlayerInteractionType = { Banker = 8 },
}

-- Secret values: anything comparing or joining them throws, like the real client.
M.SECRET = setmetatable({}, {
    __eq = function() error("compared a secret") end,
    __concat = function() error("joined a secret") end,
})
function issecretvalue(v) return rawequal(v, M.SECRET) end

M.chat, M.said, M.whispers = {}, {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) M.chat[#M.chat + 1] = m end }
C_ChatInfo = {
    SendChatMessage = function(m, kind, _, target)
        if kind == "WHISPER" then M.whispers[#M.whispers + 1] = { m = m, to = target }
        else M.said[#M.said + 1] = m end
    end,
    InChatMessagingLockdown = function() return false end,
}

M.spells = {
    [1120] = "Drain Soul", [172] = "Corruption", [686] = "Shadow Bolt", [688] = "Summon Imp",
    [697] = "Summon Voidwalker", [6201] = "Create Healthstone (Minor)", [11730] = "Create Healthstone (Major)",
    [693] = "Create Soulstone (Minor)", [698] = "Ritual of Summoning", [17877] = "Shadowburn",
    [20707] = "Soulstone Resurrection", [5512] = "Healthstone",
}
C_Spell = { GetSpellName = function(id) return M.spells[id] end }
C_Item = { GetItemNameByID = function() return nil end }

M.SHARD = 990001 -- found by name, as if Forever used a new item ID
M.items = { [M.SHARD] = "Soul Shard", [5512] = "Healthstone", [5232] = "Soulstone", [2589] = "Linen Cloth" }
M.bags = {}
for b = 0, 7 do M.bags[b] = {} end
C_Container = {
    GetContainerNumSlots = function(b) return M.bags[b] and 16 or 0 end,
    GetContainerItemID = function(b, s) return M.bags[b] and M.bags[b][s] end,
    GetContainerItemLink = function(b, s)
        local id = M.bags[b] and M.bags[b][s]
        return id and ("|Hitem:" .. id .. "|h[" .. (M.items[id] or "Thing") .. "]|h") or nil
    end,
}

M.timers = {}
C_Timer = { After = function(_, f) M.timers[#M.timers + 1] = f end }
function M.runTimers()
    for _ = 1, 5 do
        local t = M.timers
        M.timers = {}
        if #t == 0 then return end
        for _, f in ipairs(t) do f() end
    end
end

M.inCombat, M.hiddenIdentity = false, false
function InCombatLockdown() return M.inCombat end
function IsInInstance() return false end

M.units = {}
local function U(u, k)
    if M.hiddenIdentity and M.units[u] and k ~= "dead" then return M.SECRET end
    return M.units[u] and M.units[u][k]
end
function UnitExists(u) return M.units[u] ~= nil end
function UnitGUID(u) return U(u, "guid") end
function UnitName(u) if u == "player" then return "Me" end return U(u, "name"), U(u, "realm") end
function UnitLevel(u) return U(u, "level") end
function UnitClassification() return "normal" end
function UnitCreatureType(u) return U(u, "ctype") end
function UnitIsPlayer() return false end
function UnitIsDead(u) return U(u, "dead") end
function UnitChannelInfo() return "Drain Soul" end
function GetRealZoneText() return "Elwynn Forest" end
function GetSubZoneText() return "" end
M.tradeItems = {}
function GetTradePlayerItemInfo(i) return M.tradeItems[i] end
ERR_TRADE_COMPLETE = "Trade complete."
M.targetPlate = nil
C_NamePlate = { GetNamePlateForUnit = function(u)
    if u == "target" and M.targetPlate then return { namePlateUnitToken = M.targetPlate } end
end }

M.macros = {}
function GetMacroIndexByName(n) for i, m in ipairs(M.macros) do if m.name == n then return i end end return 0 end
function GetMacroBody(i) return M.macros[i] and (M.macros[i].body .. "  ") end
function CreateMacro(n, _, body) assert(not M.inCombat, "CreateMacro in combat") M.macros[#M.macros + 1] = { name = n, body = body } return #M.macros end
function EditMacro(i, _, _, body) assert(not M.inCombat, "EditMacro in combat") M.macros[i].body = body return i end

-- Frames: every method exists; the few that matter remember what they're told.
local function stub()
    local o = { events = {} }
    return setmetatable(o, { __index = function(t, k)
        if k == "RegisterEvent" or k == "RegisterUnitEvent" then
            return function(self, e)
                if e == "PLAYERBANKSLOTS_CHANGED" then error("unknown event " .. e) end
                self.events[e] = true
            end
        end
        if k == "SetScript" then return function(_, n, f) t[n] = f end end
        if k == "IsShown" then return function() return t._shown end end
        if k == "Show" then return function() t._shown = true if t.OnShow then t.OnShow(t) end end end
        if k == "Hide" then return function() t._shown = false if t.OnHide then t.OnHide(t) end end end
        if k == "SetShown" then return function(_, v) if v then t:Show() else t:Hide() end end end
        if k == "GetChecked" then return function() return t._checked end end
        if k == "SetChecked" then return function(_, v) t._checked = v end end
        if k == "GetStringWidth" or k == "GetWidth" then return function() return 140 end end
        if k == "GetCenter" then return function() return 100, 100 end end
        if k == "GetEffectiveScale" then return function() return 1 end end
        if k == "CreateFontString" or k == "CreateTexture" then return function() return stub() end end
        return function() end
    end })
end
M.frames = {}
function CreateFrame(_, name)
    local f = stub()
    M.frames[#M.frames + 1] = f
    if name then _G[name] = f end
    return f
end
UIParent, Minimap, WorldFrame = stub(), stub(), stub()
M.hooks = {}
GameTooltip = stub()
GameTooltip.SetBagItem = function() end
function hooksecurefunc(t, n, f) if type(t) == "string" then M.hooks[t] = n else M.hooks[n] = f end end
function UseAction() end
GameTooltip_Hide = function() end
function StaticPopup_Show() end
function GetCursorPosition() return 0, 0 end

function M.fire(event, ...)
    for _, f in ipairs(M.frames) do
        if f.events[event] and f.OnEvent then f.OnEvent(f, event, ...) end
    end
end

-- Load the addon as the client would and log in. The beta never loads saved
-- variables, so every session starts with SoulSourceCharDB = nil.
function M.login(addonDir)
    M.frames, M.timers = {}, {}
    SoulSourceCharDB = nil
    local ns = {}
    for line in io.lines(addonDir .. "/SoulSource.toc") do
        if line:match("%.lua$") then assert(loadfile(addonDir .. "/" .. line))("SoulSource", ns) end
    end
    M.fire("ADDON_LOADED", "SoulSource")
    M.fire("PLAYER_LOGIN")
    M.fire("PLAYER_ENTERING_WORLD")
    M.runTimers()
    M.fire("UPDATE_MACROS")
    M.runTimers()
    return SoulSourceCharDB, ns
end

-- Kill the current target with Drain Soul and put the new shard in bag:slot.
function M.drainKill(bag, slot)
    M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "drain", 1120)
    M.units.target.dead = true
    M.now = M.now + 1
    M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "drain", 1120)
    M.bags[bag][slot] = M.SHARD
    M.fire("BAG_UPDATE_DELAYED")
    return SoulSourceCharDB.shards[bag .. ":" .. slot]
end

function M.cast(spellID)
    M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast" .. spellID .. "-" .. M.now, spellID)
end

function M.removeShard(bag, slot)
    M.bags[bag][slot] = nil
    M.fire("BAG_UPDATE_DELAYED")
end

-- Simulate a key press, which lets queued /say messages out.
function M.press() M.hooks.UseAction() end

return M
