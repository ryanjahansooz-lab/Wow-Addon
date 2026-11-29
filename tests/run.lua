-- SoulSource tests against a mock Forever client. Run from the repository root:
--   lua5.1 tests/run.lua

package.path = "tests/?.lua;" .. package.path
local M = require("mock")
local ADDON = "SoulSource"

local passed, failed = 0, 0
local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
        print("ok   " .. name)
    else
        failed = failed + 1
        print("FAIL " .. name .. "\n     " .. tostring(err))
    end
end

-- A fresh login with an empty bag and a mob to drain.
local db
local function fresh()
    for b = 0, 7 do M.bags[b] = {} end
    M.said, M.whispers, M.chat, M.macros = {}, {}, {}, {}
    M.inCombat, M.hiddenIdentity = false, false
    M.now = M.now + 1000
    db = M.login(ADDON)
    M.units.target = { guid = "Creature-0-1", name = "Kobold Vermin", level = 3, ctype = "Humanoid" }
    M.fire("PLAYER_TARGET_CHANGED")
end

local function settle()
    M.runTimers()
    M.press()
end

test("Drain Soul kill records the victim", function()
    fresh()
    local rec = M.drainKill(0, 1)
    assert(rec and rec.name == "Kobold Vermin" and rec.number == 1 and rec.zone == "Elwynn Forest")
end)

test("a shard deleted right after a non-shard spell is not credited to it", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(172) -- Corruption
    M.now = M.now + 0.5
    M.removeShard(0, 1)
    settle()
    assert(#M.said == 0, "said: " .. tostring(M.said[1]))
    assert(not db.history[1].usedAt, "history marked it used")
end)

test("a summon is credited even when another spell is cast right after it", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(697) -- Summon Voidwalker finishes...
    M.removeShard(0, 1)
    M.now = M.now + 0.3
    M.cast(686) -- ...and a Shadow Bolt goes out straight away
    settle()
    assert(M.said[1] == "Soul Shard #1 consumed by Summon Voidwalker: the soul of Kobold Vermin, taken in Elwynn Forest.",
        tostring(M.said[1]))
    assert(db.history[1].usedFor == "Summon Voidwalker")
end)

test("the cast may arrive just after the bag update", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.removeShard(0, 1)
    M.now = M.now + 0.4
    M.cast(17877) -- Shadowburn
    settle()
    assert(M.said[1] and M.said[1]:find("consumed by Shadowburn"), tostring(M.said[1]))
end)

test("Summon Imp (no shard) is never credited", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(688)
    M.removeShard(0, 1)
    settle()
    assert(#M.said == 0, tostring(M.said[1]))
end)

test("one cast accounts for one shard only", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 10
    M.units.target = { guid = "Creature-0-2", name = "Kobold Worker", level = 4, ctype = "Humanoid" }
    M.fire("PLAYER_TARGET_CHANGED")
    M.drainKill(0, 2)
    M.now = M.now + 30
    M.cast(697)
    M.bags[0][1], M.bags[0][2] = nil, nil
    M.fire("BAG_UPDATE_DELAYED")
    settle()
    assert(#M.said == 1, #M.said .. " messages")
end)

test("a cast long before the shard vanished is not credited", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(697)
    M.now = M.now + 10
    M.removeShard(0, 1)
    settle()
    assert(#M.said == 0, tostring(M.said[1]))
end)

test("a ranked Create Healthstone keeps the soul for the stone, without /say", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(11730) -- Create Healthstone (Major)
    M.bags[0][1], M.bags[0][9] = nil, 5512
    M.fire("BAG_UPDATE_DELAYED")
    settle()
    assert(#M.said == 0)
    assert(db.stones.Healthstone and db.stones.Healthstone.number == 1)
end)

test("Ritual of Summoning is credited when its channel ends", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ritual", 698)
    M.now = M.now + 5
    M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ritual", 698)
    M.removeShard(0, 1)
    settle()
    assert(M.said[1] and M.said[1]:find("consumed by Ritual of Summoning"), tostring(M.said[1]))
end)

test("Healthstone traded to a player whispers its soul", function()
    fresh()
    M.drainKill(0, 1)
    M.now = M.now + 30
    M.cast(6201)
    M.bags[0][1], M.bags[0][9] = nil, 5512
    M.fire("BAG_UPDATE_DELAYED")
    settle()
    M.units.NPC = { name = "Bob", realm = "Faerlina" }
    M.fire("TRADE_SHOW")
    M.tradeItems[1] = "Healthstone"
    M.fire("TRADE_ACCEPT_UPDATE", 1, 1)
    M.bags[0][9] = nil
    M.fire("BAG_UPDATE_DELAYED")
    M.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
    M.runTimers()
    M.tradeItems, M.units.NPC = {}, nil
    assert(M.whispers[1] and M.whispers[1].to == "Bob-Faerlina", "no whisper")
    assert(M.whispers[1].m == "The Healthstone I just gave you holds the soul of Kobold Vermin (Soul Shard #1), taken in Elwynn Forest.",
        M.whispers[1].m)
end)

test("dungeon: name hidden in combat is filled in after combat", function()
    fresh()
    M.inCombat, M.hiddenIdentity = true, true
    M.units.target = { guid = "Creature-0-3", name = "Defias Miner", level = 17, ctype = "Humanoid" }
    M.fire("PLAYER_TARGET_CHANGED")
    local rec = M.drainKill(0, 1)
    assert(rec.name == nil)
    M.inCombat, M.hiddenIdentity = false, false
    M.fire("PLAYER_REGEN_ENABLED")
    M.runTimers()
    assert(rec.name == "Defias Miner")
end)

test("shard count and settings survive a restart via the macro", function()
    fresh()
    M.drainKill(0, 1)
    SlashCmdList.SOULSOURCESHARDS("lucky")
    M.runTimers()
    local macros = M.macros
    for b = 0, 7 do M.bags[b] = {} end
    db = M.login(ADDON)
    M.macros = macros
    M.fire("UPDATE_MACROS")
    M.runTimers()
    assert(SoulSourceCharDB.shardCount == 1 and SoulSourceCharDB.milestones == false)
end)

-- Forever dungeon: names hidden in combat, and the target is cleared the
-- moment the mob dies. Only the kill message in chat still names it.
local function dungeonKill(name, bag, slot, xpBefore)
    M.inCombat, M.hiddenIdentity = true, true
    M.units.target = { guid = "Creature-0-" .. name, name = name, level = 18, ctype = "Humanoid" }
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "drain", 1120)
    M.now = M.now + 2
    if xpBefore then
        M.fire("CHAT_MSG_COMBAT_XP_GAIN", xpBefore)
        M.now = M.now + 1.5
    end
    M.units.target = nil -- untargeted on death
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "drain", 1120)
    M.fire("CHAT_MSG_COMBAT_XP_GAIN", name .. " dies, you gain 120 experience. (+12 group bonus)")
    M.now = M.now + 0.3
    M.bags[bag][slot] = M.SHARD
    M.fire("BAG_UPDATE_DELAYED")
    return db.shards[bag .. ":" .. slot]
end

test("dungeon: victim named from the kill message when the target is cleared on death", function()
    fresh()
    local rec = dungeonKill("Defias Miner", 0, 1)
    assert(rec.name == "Defias Miner", tostring(rec.name))
    assert(rec.number == 1)
end)

test("dungeon: with several kills, the one closest to Drain Soul ending wins", function()
    fresh()
    M.now = M.now + 1
    -- an AoE kill a couple of seconds earlier, then the drained mob
    local rec = dungeonKill("Defias Overseer", 0, 1, "Defias Digger dies, you gain 100 experience.")
    assert(rec.name == "Defias Overseer", tostring(rec.name))
end)

test("dungeon: a kill message from long ago isn't used", function()
    fresh()
    M.fire("CHAT_MSG_COMBAT_XP_GAIN", "Old Mob dies, you gain 10 experience.")
    M.now = M.now + 30
    M.inCombat, M.hiddenIdentity = true, true
    M.units.target = { guid = "x", name = "Hidden", level = 1 }
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "drain", 1120)
    M.now = M.now + 1
    M.units.target = nil
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "drain", 1120)
    M.bags[0][1] = M.SHARD
    M.fire("BAG_UPDATE_DELAYED")
    assert(db.shards["0:1"].name == nil, tostring(db.shards["0:1"].name))
end)

test("dungeon: a hidden kill message leaves the victim unknown and /shards debug says why", function()
    fresh()
    M.inCombat, M.hiddenIdentity = true, true
    M.units.target = { guid = "x", name = "Hidden", level = 1 }
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "drain", 1120)
    M.now = M.now + 1
    M.units.target = nil
    M.fire("PLAYER_TARGET_CHANGED")
    M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "drain", 1120)
    M.fire("CHAT_MSG_COMBAT_XP_GAIN", M.SECRET)
    M.bags[0][1] = M.SHARD
    M.fire("BAG_UPDATE_DELAYED")
    assert(db.shards["0:1"].name == nil)
    M.chat = {}
    SlashCmdList.SOULSOURCESHARDS("debug")
    local text = table.concat(M.chat, "\n")
    assert(text:find("hidden by the game: yes") and text:find("%(1 hidden by the game%)"), text)
end)

print(string.format("\n%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
