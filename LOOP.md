# Overnight build loop: rules for each round

Lucas is asleep. Work on your own: no questions, and one roadmap item per round. Everything stays on this Mac.

## Hard rules (never break these)
- Never publish to Roblox, never `git push`, and never add a git remote.
- Robux only through the planned shop: developer products for **guaranteed** items. Never sell random eggs or any random reward for Robux.
  - Product IDs live in `Config` and stay `0` (meaning "not set up yet") until Lucas creates them on the Creator Dashboard. Never create products, never change prices on Roblox's site, never publish.
  - Purchase handling must be idempotent (remember each PurchaseId in the save) and only return `PurchaseGranted` after the item is safely granted.
  - Test grants in Studio by calling the grant code directly; real Robux prompts can't be tested here.
- Don't insert Toolbox or marketplace assets, and don't use asset generation (`insert_asset`, `generate_mesh`, etc.). Everything is built from code. Built-in `rbxasset://` sounds and textures are OK.
- Kids' game: everything stays friendly, with original names only. No real meme characters, no Skibidi, nothing scary or mean.
- Only edit files inside `brainrot-hatchery/`. Never touch `../brainrot-heist/` (the saved first game). Don't touch Studio settings or anything outside the place.
- Never break old saves. New save fields need defaults in `Data.sanitize`.
- Never use `git reset --hard` on commits; only `git restore` uncommitted work.

## Budget (Lucas is on Claude Max; the 5-hour session limit is the thing to protect)
- Keep rounds lean:
  - Read files in slices.
  - Use `grep` to find things instead of re-reading whole files.
  - Take 1–2 screenshots per round, not more.
  - Keep `execute_luau` results short and specific.
  - Never dump the full Studio console (see step 6).
- One roadmap item per round. If an item is huge, ship a solid slice and split off the rest.
- If a request fails because of a usage limit, don't retry in a tight loop. Schedule the next wakeup for the maximum (3600s) and carry on when it fires; the hourly watchdog also restarts the loop.

## Each round
1. **Get your bearings:** read `CLAUDE.md`, `DESIGN.md`, `ROADMAP.md`, the last ~30 lines of `NIGHT_LOG.md`, and `git log --oneline -5`.
2. **Health check:**
   - Make sure `rojo serve` is running: `curl -s localhost:34872/api/rojo`. If it isn't, start it in the background from this folder with `~/.rokit/bin` on PATH.
   - Run `list_roblox_studios` and use **only** the Studio window whose `ReplicatedStorage.Shared.Config` contains `BrainrotHatchery_v1` (it was "Place3" at the start of the night; ids change if Studio restarts). Never edit or run code in any other open place. If it's in play mode, stop it.
   - Make sure Studio has **this** game's code: `ReplicatedStorage.Shared.Config.Source` must contain `BrainrotHatchery_v1`. If it doesn't, Rojo isn't synced: build and check the code anyway, but log "not playtested: Studio not synced" and don't claim anything was tested in Studio.
   - If Studio isn't reachable, still build and check the code, and log "not playtested: Studio unavailable".
3. **Pick** the first unchecked roadmap item. If it's too big for one round, build a solid slice, then split the rest into a new item right below it.
4. **Build it.** Follow `CLAUDE.md`:
   - `--!strict`
   - numbers go in `Config.luau`
   - the server decides everything; clients only display
   - match the existing style
5. **Check it.** All of these must be clean:
   ```bash
   stylua src && selene src && rojo sourcemap default.project.json -o sourcemap.json && luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src && rojo build default.project.json -o /tmp/bh.rbxl
   ```
6. **Playtest it in Studio over MCP:**
   - Confirm Rojo synced the new code (use `script_grep` for something you just wrote).
   - Start play and check for errors with the **filtered** snippet below, run in both the `Server` and `Client` datamodels. Don't use `get_console_output`: it's mostly Roblox CorePackages spam and wastes budget. The result must be `clean`.
     ```lua
     local out = {}
     for _, e in game:GetService("LogService"):GetLogHistory() do
       local m = e.message
       local bad = e.messageType == Enum.MessageType.MessageError or e.messageType == Enum.MessageType.MessageWarning
       if bad and not m:find("CorePackages") and not m:find("rbxassetid") and not m:find("FoundationProvider") and not m:find("must publish") and not m:find("without saving") and not m:find("legacy networking") then
         table.insert(out, m:sub(1, 300))
       end
     end
     return if #out == 0 then "clean" else table.concat(out, "\n")
     ```
   - Actually use the feature with `execute_luau`, `character_navigation` and `user_keyboard_input`.
   - **Testing tips (save time and budget):**
     - Trigger prompts from the `Client` datamodel in one call, e.g. `char:PivotTo(...)`, then `prompt:InputHoldBegin()`, wait `HoldDuration + 0.15`, then `prompt:InputHoldEnd()`. Keyboard input arrives too late for moving belt eggs.
     - Walk somewhere with `character_navigation` (it pathfinds around glass walls), not `Humanoid:MoveTo` straight lines.
     - `character_navigation` puts back the WalkSpeed it saw when it started, on the client only, so check WalkSpeed from the `Server` datamodel after using it.
     - Attributes you set from a `Client` test are local; read them back on the `Client`.
     - With many prompts close together, Roblox shows only one per key, so `InputHoldBegin` on a hidden one does nothing. In tests, set that prompt's `Exclusivity` to `AlwaysShow` locally first.
   - Take a `screen_capture` of it, and judge it against `DESIGN.md`: is it vibrant, readable and juicy? If not, polish it before committing.
   - Stop play.
7. **If it works:**
   - Commit with a short message and the Co-Authored-By line.
   - Mark the item `[x]` with the commit hash.
   - Add a `NIGHT_LOG.md` entry: time, what was built, how it was tested, and anything Lucas should look at.
8. **If it's still broken after 3 fix attempts:**
   - Run `git restore .` and delete any new files.
   - Mark the item `[!]` with the reason.
   - Log it and move on.
9. **Pace:** after the round, schedule the next wakeup in about 60–120 seconds.
10. **Stop the loop** when every roadmap item is `[x]` or `[!]`, or once it's after 8:00 AM local time. Write a short "Good morning" summary at the top of `NIGHT_LOG.md` first.
