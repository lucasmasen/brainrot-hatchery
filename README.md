# Brainrot Hatchery

A Roblox game for kids. Mystery eggs ride down a conveyor belt. Buy one, let it incubate in your base, and see which brainrot hatches out. Better eggs give better odds, but nothing is guaranteed. Brainrots earn cash every second, and you can sneak into other bases to steal their eggs and brainrots.

Started as a copy of Brainrot Heist (`../brainrot-heist`), which is saved separately.

See `ROADMAP.md` for what's being built and `NIGHT_LOG.md` for what's done.

## How to play

- **Buy eggs:** mystery eggs ride the conveyor. Each shows its price and odds (C = Common … M = Mythic). Walk up and hold **E** to buy one.
- **Hatch:** the egg goes onto a pad in your base and counts down (5 seconds for a Dirt Egg, longer for better eggs). Then it hatches into a random brainrot. Better eggs have better odds, but nothing is guaranteed.
- **Earn:** brainrots earn cash every second, which builds up on the green **💰 pad**. Step on it to collect.
- **Steal:** hold **E** on an egg or brainrot in someone else's base (including the 🤖 bot bases) and carry it home.
- **Defend:** touch a thief to get your item back, or step on the red **🔒 button** for a 30-second laser door.
- **Sell:** hold **E** on your own egg or brainrot to sell it for half price.

## First-time setup (about 5 minutes)

The tools are already installed: Rokit, Rojo, Selene, StyLua and luau-lsp. The Rojo plugin is also already in Roblox Studio.

1. Open **Roblox Studio** → **New** → **Baseplate**.
2. In a terminal, start Rojo:
   ```bash
   cd "/Users/lucasmasen/AI Infrastructure Claude/brainrot-hatchery" && rojo serve
   ```
3. In Studio, go to the **Plugins** tab → **Rojo** → **Connect**. The scripts appear in Studio.
4. Press **Play** (F5). The game builds the whole map by itself, so you don't need to place anything by hand.

Leave `rojo serve` running while you work. Any change saved in `src/` shows up in Studio right away.

### To make saving work
Saving is off in an unpublished place. You'll see a warning in Output, and the game still runs fine.

1. **File → Publish to Roblox**.
2. **Home → Game Settings → Security** → turn on **Enable Studio Access to API Services**.
3. **Game Settings → Places** (or the Creator Dashboard) → set **Max Players to 8**. There are 8 bases.

## Let Claude Code control Studio (MCP)

Roblox Studio has a built-in MCP server. With it connected, Claude Code can start and stop playtests, read the Output window, take screenshots and run code in Studio. That means it can test its own changes.

1. In Studio, open **Assistant** → **…** → **Manage MCP Servers** → turn on **Enable Studio as MCP server**.
2. Go to **Assistant Settings** → **MCP Servers** → **Quick connect** → turn on **Claude Code**.
3. Restart Claude Code. In Studio, a green dot under the MCP setting means it's connected.

Only connect tools you trust. MCP clients can edit whatever place you have open.

## Where things are

| File | What it does |
|---|---|
| `src/shared/Config.luau` | All the numbers: starting cash, lock time, steal speed, conveyor speed |
| `src/shared/Catalog.luau` | Every brainrot: name, rarity, price, income, shape, colors. **Add new brainrots here.** |
| `src/server/Map.luau` | Builds the ground, conveyor and 8 bases from code |
| `src/server/BrainrotModel.luau` | Builds each character out of parts: body, googly eyes, sneakers, hat |
| `src/server/Plots.luau` | Bases: owners, pads, income, collecting, lock and selling |
| `src/server/Conveyor.luau` | Spawns brainrots on the belt and handles buying |
| `src/server/Steal.luau` | Carrying, catching thieves, and stealing successfully |
| `src/server/Data.luau` | Cash and saving (DataStore) |
| `src/client/Hud.luau` | Cash display, the "run home!" banner, pop-up messages |
| `src/client/Prompts.luau` | Shows "Sell" on your brainrots and "Steal!" on everyone else's |

## Checks

```bash
stylua src && selene src
```

For type checking, see `CLAUDE.md`.

## Before you publish publicly

- Fill out the **Experience Questionnaire** on the Creator Dashboard. Roblox requires it to set the age rating.
- All brainrot names and designs are original, so nothing is copied from other games or memes.
- There are no Robux purchases yet. If you add some later, keep them fair for kids. Never sell random loot boxes.
