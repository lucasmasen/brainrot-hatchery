# Roadmap: Brainrot Hatchery

The overnight loop takes the **first unchecked item** each round. Lucas can reorder, add or delete items at any time.
Mark items `[x]` when done (with the commit hash), or `[!]` with a reason if blocked.

## Starting egg tiers (tune these while playtesting)

| Egg | Price | Incubates | Odds (brainrot rarity) | Belt weight |
|---|---|---|---|---|
| Dirt Egg | $75 | 10s | Common 85% · Uncommon 14% · Rare 1% | 50 |
| Spotted Egg | $600 | 30s | Common 45% · Uncommon 45% · Rare 9% · Epic 1% | 28 |
| Golden Egg | $5K | 60s | Uncommon 50% · Rare 40% · Epic 9% · Legendary 1% | 13 |
| Crystal Egg | $25K | 2 min | Rare 55% · Epic 38% · Legendary 6.5% · Mythic 0.5% | 6 |
| Lava Egg | $120K | 3 min | Epic 60% · Legendary 36% · Mythic 4% | 2.5 |
| Galaxy Egg | $600K | 5 min | Legendary 75% · Mythic 25% | 0.5 |

Within a rarity, the brainrot is picked at random. Better eggs should pay back slower *on average* but have the big jackpots. No egg is guaranteed to pay for itself.

## Build order

- [ ] **Eggs on the conveyor, incubating and hatching (the core).**
  - Add a shared `Eggs.luau` catalog with the tiers above.
  - Add an `EggModel` built from parts: an oval egg with spots or stripes in tier colors, glowing for Crystal and up, with a label showing name, price and compact odds (e.g. "C 85% · U 14% · R 1%").
  - The conveyor spawns eggs instead of brainrots. Buying one puts it on a free pad with a countdown label ("Hatching 0:25").
  - When the timer ends, it hatches into a brainrot rolled from the egg's odds, the egg is replaced by the brainrot, and the player gets a message ("Your Golden Egg hatched a RARE Gelatone Vulcanone!"). Eggs earn nothing; brainrots earn as before.
  - Save eggs with their time left. The save format gets a `kind` field, and old entries default to brainrot.
  - Sell on an egg gives back half its price.
  - **Done when** a solo playtest buys a Dirt Egg, watches it hatch, and the brainrot starts earning.
- [ ] **Steal eggs too.** Eggs on pads can be stolen like brainrots. The timer pauses while an egg is carried and keeps going on the thief's pad. Bot bases hold a mix of eggs and brainrots. Test it by stealing an egg from a bot base.
- [ ] **Exotic brainrots + Special Edition Eggs.**
  - Add a new top rarity, **Exotic** (above Mythic), with at least 6 new original exotic-looking brainrots. Make them look special: neon accents, particle trails, unusual shapes (crystals, wings, halos, orbiting bits), all built from parts and effects with no assets. Income should be well above Mythic.
  - Each exotic gets a **Special Edition Egg** (a fancy egg model in its colors) that **guarantees** that exotic on hatch, with a 5-minute incubation.
  - Special Edition Eggs appear on the conveyor very rarely (about 1 in 400 spawns) for a huge cash price, with a server-wide alert when one appears.
  - Normal Galaxy Eggs get a tiny Exotic chance (0.5%).
  - Done when a solo playtest gets a Special Edition Egg onto a pad and it hatches into the right exotic.
- [ ] **Robux shop (monetization).**
  - A Shop button in the HUD opens a shop selling each Special Edition Egg for Robux (suggested prices in `Config`, e.g. 99–499 R$), plus maybe a "Lucky Boost" (2× better belt odds for you for 15 minutes; it's guaranteed, not random).
  - Use `MarketplaceService` developer products and a `ProcessReceipt` handler: idempotent (PurchaseIds saved), grants into your base (or a "delivery queue" if the base is full), and only reports granted after it's safe.
  - Robux items are marked **🛡️ Protected** (not stealable), saved with the item.
  - Product IDs are `0` placeholders in `Config`. While a product is `0`, the shop shows "Coming soon" for it.
  - Write `MONETIZATION.md` explaining how Lucas creates the products on the Creator Dashboard after publishing and pastes the IDs into `Config`.
  - Test it by calling the grant path directly in Studio.
- [ ] **Hatch reveal.** A client-side show when an egg hatches near you: the egg wobbles faster and faster, cracks, flashes white, and the brainrot pops out with a rarity-colored banner. Add confetti for Epic and up. Legendary and Mythic hatches get a server-wide alert ("lucasmasen hatched a MYTHIC …!").
- [ ] **Odds panel.** When you stand near an egg on the conveyor (or one in your base), a neat panel shows the full odds table with rarity colors, plus every brainrot that can come out of it. This is the "know what you're buying" screen.
- [ ] **Shiny mutations.** At hatch, a 1 in 40 chance of **Golden** (×2 income, gold material and sparkles) and a 1 in 400 chance of **Rainbow** (×5, color-cycling on the client). Show it on the name tag. Save the mutation. Stolen brainrots keep their mutation.
- [ ] **Sound effects.** Buy, egg crack, hatch pop (higher pitch for rarer hatches), collect cash, steal start/success, lock on. Use only built-in `rbxasset://sounds/...` sounds, check each one loads, and keep volumes gentle.
- [ ] **Brainrot Index.** A HUD button that opens a collection book: every brainrot as a card, "???" until you've hatched it, and which eggs it can come from. Save it. Completing a rarity gives a one-time cash bonus.
- [ ] **More eggs and brainrots.** At least 2 new egg tiers or themed eggs (for example a Candy Egg with odd odds) and 10+ new original brainrots, plus two new body shapes or toppers in BrainrotModel.
- [ ] **Rebirth.** A rebirth pad: costs a growing amount (start $1M), resets cash, eggs and brainrots, and gives a permanent ×1.5 income per rebirth. Show it in the HUD and leaderstats. Save it.
- [ ] **Lucky Hour event.** Every 10 minutes, a 60-second event where the belt spawns better eggs (weights shift up a tier), with a server-wide countdown banner.
- [ ] **Juice.** Eggs wobble on pads (client-side), brainrots bob, scrolling arrows on the belt, and a glow on the collect pad when the vault is over $1K.
- [ ] **Leaderboard board.** An in-world board near spawn with the top players by income per second, updated every 5 seconds.
- [ ] **Phone and tablet polish.** Make the HUD readable on phone-size screens, add a big tap button to collect cash near the pad, and make prompts easy to tap.
- [ ] **Offline earnings and incubation.** When you come back, eggs have kept incubating (hatch the finished ones on join), and you get 50% of your income for the time away (max 8h) in a welcome-back popup.
- [ ] **Bug hunt.** Re-read every file for edge cases: a player leaving mid-steal, an egg hatching while carried, a full base when an egg hatches, prompt spam, bots and eggs. Fix what you find and add notes to CLAUDE.md.
