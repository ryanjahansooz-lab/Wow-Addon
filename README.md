# Wow-Addon
World of warcraft forever addons

## SoulSource (Warlock)

Remembers **whose soul is inside each Soul Shard**. When your Drain Soul kills
something and a Soul Shard appears, SoulSource records the victim and shows it
in the game.

### Features
- **Shard tooltips**: hover a Soul Shard in your bags or bank to see
  *Soul of Defias Pillager · Level 17 Elite Humanoid · Westfall - The Molsen Farm · Captured 12m ago*.
  Players you drain show up in their class color with race and class.
- **Shard numbers**: every soul you capture gets a number that counts up over
  your character's whole life (#1, #2, ... #842). The number shows in the
  tooltip, the window and chat, and `/shards reset` never resets it.
- **Lucky numbers**: when a shard with a special number is made you /say it:
  - #69 or #420: *Nice*
  - #69420 or #42069: *Very Nice*
  - numbers ending in a run of the same digit: *Dubs!* (#77, #100),
    *Trips!* (#1333), *Quads!*, *Quints!*, *Sexts!*, *Septs!*, *Octs!*...
- **/say when a shard is consumed**: when a spell like a summon, Shadowburn or
  Soul Fire uses up a shard you say, for example:
  *Soul Shard #42 consumed by Summon Voidwalker: the soul of Defias Pillager, taken in Westfall - The Molsen Farm.*
  Shards you delete, sell or trade aren't announced.
- **Healthstones (cookies) and Soulstones carry the soul**: making one doesn't
  say anything in public. The stone remembers its shard's soul (shown in its
  tooltip). When you trade it to a player, or use a Soulstone on a player,
  they get a whisper, for example:
  *The Healthstone I just gave you holds the soul of Defias Pillager (Soul Shard #42), taken in Westfall.*
- **Chat message** when a soul is captured (turn it off with `/shards announce`).
- **`/shards` window** lists every shard you're carrying, newest first, with its
  soul, where it was taken, how long ago, and which bag slot it's in.
- Shards keep their soul when you move them between bag slots, bags, and the bank.
- Lifetime stats and a history of recent captures for each character.

### Options window, minimap button and tutorial
- **Open the options** by typing `/soulsource` or left-clicking the minimap
  button (it's also listed in the game's Interface/AddOns settings). Each
  setting has a checkbox, and you can hover one to see what it does:
  - Announce captured souls in chat
  - Show the soul in Soul Shard tooltips
  - /say when a shard is consumed
  - Whisper a Healthstone/Soulstone's soul to whoever gets it
  - /say lucky shard numbers (Nice, Very Nice, Dubs!...): untick this to turn off just the lucky-number messages
  - Show the minimap button

  The window also has buttons for the shard list, the tutorial and resetting stats.
- **Minimap button**: left-click opens the options, right-click opens the shard
  list, and you can drag it around the edge of the minimap.
- **Tutorial**: a short walkthrough of everything SoulSource does. It never
  opens by itself; open it from the options window or with `/shards tutorial`.

### Commands
| Command | What it does |
| --- | --- |
| `/soulsource` | Open the options window |
| `/shards` | Show or hide the Soul Shard window |
| `/shards tutorial` | Show the tutorial again |
| `/shards list` | Print every shard and its soul to chat |
| `/shards history` | Recently captured souls (and when each was used) |
| `/shards stats` | Your most-captured souls |
| `/shards announce` | Turn the capture chat message on or off |
| `/shards say` | Turn the /say message for consumed shards on or off (when off, only you see it) |
| `/shards whisper` | Turn the Healthstone/Soulstone whisper on or off (when off, only you see it) |
| `/shards lucky` | Turn the Nice / Very Nice / Dubs! messages on or off |
| `/shards reset` | Clear stats and history (shard numbering keeps going) |
| `/shards debug` | Show how the latest soul was named (useful if a victim shows as unknown) |

### Install
Copy the `SoulSource` folder into your game's AddOns folder, then restart the game or `/reload`:
- **WoW: Forever beta:** `World of Warcraft/_classic_beta_/Interface/AddOns/`
- **Classic Era:** `World of Warcraft/_classic_era_/Interface/AddOns/`

Check that the path ends in `AddOns/SoulSource/SoulSource.toc`, not `AddOns/SoulSource/SoulSource/...`.

### Notes
- Works on **WoW: Forever** (Interface 16001) and **Classic Era** (Interface 11507).
- Forever runs on the modern WoW engine and blocks the combat log for addons, so
  SoulSource notices Drain Soul when you start channeling it and records your
  target at that moment. A new shard that shows up while you channel (or within
  3 seconds after) gets that soul. If Drain Soul wasn't involved but your target is
  dead, the shard gets your dead target's soul.
- In dungeons and raids Forever hides enemy names from addons while you're in
  combat, and clears your target when a mob dies. SoulSource names the victim
  from whichever of these works, in order:
  1. the mob you targeted before combat, if you're still on it;
  2. its nameplate, if that appeared while names were readable (turn enemy
     nameplates on for this);
  3. the kill message in chat ("Defias Miner dies, you gain 120 experience.")
     closest to the moment Drain Soul ended;
  4. after combat, the corpse, if it's still your target.

  If none of them works the shard still gets its number and location, and the
  victim shows as "an unknown victim". `/shards debug` shows what was tried for
  the latest soul.
- **Forever beta bug:** the beta client never loads addon saved data after a
  restart. To keep your shard count and settings, SoulSource also stores them in a
  character macro named **SoulSource**. Clicking it does nothing, but don't delete it.
  The souls of shards you're already carrying can't fit in a macro, so after a
  restart those shards show as "unknown soul" until Blizzard fixes the bug.
- Shards found in a soul bag in Forever's reagent bag slot are tracked too.
- Shards you already had before installing are marked as *unknown soul*.
- Shards don't stack, so each one is tracked by its bag slot. If you swap two
  shards directly onto each other, their souls stay in the old slots.
- Bank shards are checked only while the bank is open.
- Outside dungeons and raids, the game only lets addons use /say when you
  press a key or click, so the message goes out on your next key press or
  click (usually right away). Inside instances it goes out immediately.
- Numbering starts when you install SoulSource; shards from before that have no number.

### Tests
The `tests/` folder runs SoulSource against a mock WoW: Forever client (it is not
part of the addon; don't copy it into AddOns). From the repository root:

    lua5.1 tests/run.lua
