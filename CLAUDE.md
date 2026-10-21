# Brainrot Hatchery — notes for Claude

Roblox game in Luau, synced into Studio with Rojo (`default.project.json`). It's a kids' tycoon that mixes "steal a brainrot" with "steal an egg". Everything (map, bases, eggs, characters) is built from code at runtime, so the place file has no hand-made content.

Forked from `../brainrot-heist` (tag `v1-bot-bases`). Leave that folder alone; it's Lucas's saved first game.

**Read `DESIGN.md` before building anything.** It's the game-feel bible (fast pace, loud feedback, vibrant colors, non-violent gadgets) and the guardrails.

## Game design (Lucas's idea; keep to it)
- The conveyor carries **eggs, not brainrots**. Eggs come in tiers (cheap → expensive), each with a **drop table** of brainrot rarities.
- Buying an egg puts it on one of your pads, where it **incubates** for a while (longer for better eggs), then **hatches into a random brainrot** rolled from its drop table. Eggs earn nothing; brainrots earn cash every second.
- **There's no guaranteed return.** A pricey egg can hatch a dud, and a cheap egg can hatch a jackpot. Make tiers feel distinct: better eggs shift the odds, they don't promise anything.
- Players can steal **both eggs and hatched brainrots** from other bases (and from bot bases).
- The core is Steal a Brainrot exactly (conveyor, bases, income, stealing, locking); only "buy a brainrot" becomes "buy an egg".
- **Exotic special editions:** a top rarity, **Exotic**, of fancy-looking brainrots (particles, neon, unusual shapes) that earn far more. Each one has a **Special Edition Egg** that **guarantees** that exact brainrot.
- **Monetization (Lucas's plan; this is where the game makes money):** Robux buys **guaranteed** items only, mainly Special Edition Eggs from a shop. **Random eggs are never sold for Robux.** No paid loot boxes, so random eggs stay cash-only and their odds are always shown. That keeps the game kid-fair and clear of Roblox's paid-random-item rules.
- Robux-bought items are **🛡️ Protected**: they can't be stolen (paying kids must never lose what they bought). Special editions hatched from cash eggs *can* be stolen.
- Special Edition Eggs also appear on the conveyor very rarely for a huge cash price, so free players can get exotics too.

## Layout
- `src/shared` → `ReplicatedStorage.Shared` (Config, Catalog, Eggs, Format, IndexInfo, and BrainrotModel, which is shared so the client can draw brainrots in the 📖 Index book)
- `src/server` → `ServerScriptService.Server` (`init.server.luau` wires the modules: Map → Plots → Steal → Conveyor → Bots)
- `src/client` → `StarterPlayer.StarterPlayerScripts.Client` (Hud, Prompts)

## Rules
- Every file is `--!strict`. Keep it that way.
- The server is authoritative; clients only *display* and send input. Server→client events (`Notify`, `Fx`, the feed) are for display. Client→server remotes are allowed only for player input (gadget use, settings, shop open), and the server validates every one (cooldowns, range, ownership, cash, lock state) and rate-limits it. Prompts and pad touches are re-checked the same way.
- Tunable numbers go in `Config.luau`. New brainrots go in `Catalog.luau`.
- `Plots` must not require `Steal` (it would be circular). Steal registers itself through `Plots.setStealHandler`.
- Bases can be owned by a player (`plot.owner`) or a bot (`plot.bot`, a name). Bots never earn or catch thieves, and `Plots.claim` bumps a bot when a real player needs a base.
- Data never saves for a player whose load failed (`canSave`), so an outage can't wipe their progress.
- Keep content kid-appropriate. Use original names only: no real meme characters, no Skibidi, no copied game assets.

## Studio-only test hooks (they do nothing in live games)
Set these workspace attributes from a Studio `Server` test:
- `ForceEvent` = "lucky" | "drop" | "double" | "frenzy": starts that mini-event now.
- `ForceSpecialEgg` = true: the next belt egg is a Special Edition Egg.
- `DebugHatchSeconds` = n: new eggs hatch in n seconds.
- Tag any rig `Bonkable` to test gadgets on it.
- `ForceMutation` = "golden" | "rainbow": the next hatch gets that mutation.
- `TestMegaEgg` = n: adds n hatches to the Mega Egg (credited to everyone in the server).
- `ForceSeason` = "halloween" | "none": overrides the date for seasonal events.
- `TestGlobalBoards` = true: the all-time boards switch to an in-memory store with sample players (DataStores don't work unpublished).
- Player attribute `TestGrant` = a `Config.PRODUCTS` key: grants that Robux product without Robux.
- Player attribute `TestAway` = seconds (from a `Server` test): runs offline progress on the current base as if the player had been away that long (welcome-back popup, eggs, half income).
- Workspace attribute `StressFill` = true: fills every free pad on every base with glowing Epic+ brainrots; read the workspace attribute `ServerPerf` (frame time, base tick, part/light/emitter counts) a few seconds later.
- Player attribute `TestDaily` = "next" | "missed" (from a `Server` test): pretends the last daily claim was yesterday (streak continues) or 3 days ago (streak resets), and offers the reward again.
- Player attribute `TestPass` = "double_cash" | "vip" | "big_base" (from a `Server` test): grants that game pass for the session.
- Player attribute `TestGroup` = true (from a `Server` test): gives the +10% group bonus.
- Player attribute `TestFriends` = n (from a `Server` test): pretends n friends are in the server (+10% cash each, max 3).
- Player attribute `ForcePhone` = true (set from a `Client` test): phone layout on a PC (0.75 UI scale, big USE/DASH/x2 buttons, shorter feed).

## Commands (tools from rokit.toml; `~/.rokit/bin` is on PATH via ~/.zshenv)
```bash
stylua src                      # format
selene src                      # lint
rojo sourcemap default.project.json -o sourcemap.json
curl -sSfLo globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau   # once
luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src   # type-check
rojo build default.project.json -o BrainrotHatchery.rbxl
```
Run format, lint and type-check after every change. All three were clean at the time of writing.

## Testing in Studio
If the Roblox Studio MCP server is connected, use it to playtest: start play, read the console, and take screenshots. Otherwise ask the user to press Play with `rojo serve` running and paste the Output window. DataStores only work after the place is published and API access is enabled; until then a warning in Output is expected.

## Edge cases (checked in the round 25 bug hunt)
- **Leaving or dying mid-steal:** the carried item goes back to its pad (`Steal.watchCarry`). If the *victim* leaves, their base is saved with the item still in it (it stays in their `slots` while carried), then the steal is cancelled.
- **Eggs while carried:** incubation pauses (the base tick skips eggs with a `carrier`) and the remaining time carries over when the egg lands in the thief's base (`Plots.transfer`). Eggs mid-reveal (`hatching`) can't be picked up or sold.
- **Full base:** a hatch replaces the egg on the same pad, so it always fits. Stealing or buying with a full base is refused. Robux eggs wait in the saved delivery queue and arrive within 5s of a pad freeing up.
- **Robux while offline:** `ProcessReceipt` returns NotProcessedYet until the player is loaded; Roblox retries when they rejoin, and saved PurchaseIds stop double grants.
- **Spam:** conveyor eggs have a `sold` flag; selling/stealing re-check the pad; gadgets have server cooldowns, plus a 0.15s limit on the `UseGadget` remote; rebirth needs a second use to confirm.
- **Events:** only one runs at a time (`running`). The event body runs in a `pcall`, so an error can never leave `running` stuck; cleanup (attributes, frenzy speed) always happens.
- **Station labels:** billboards hang on invisible unrotated anchor parts (`Map.billboard`). A billboard's offset follows its part's rotation, and the stations are rotated cylinders.
- **UI placeholders:** TextLabels that start hidden get `Text = ""` so the default "Label" never flashes.
- **Session locking (round 31):** loading stamps the save with this server's JobId (`lock`) via `UpdateAsync`; every save checks the lock is still ours; leaving or shutting down releases it. A fast server hop waits up to ~10s (`SESSION_LOAD_TRIES` × `SESSION_LOAD_WAIT`) for the old server, then takes over; locks older than 5 min (crashed servers) are taken at once. A server that lost the lock stops saving that player. Test with `Data.testSetup(fakeStore, jobId, tries)` on cloned copies of the module (see round 31 in NIGHT_LOG.md).
