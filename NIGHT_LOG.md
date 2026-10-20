# Night log: Brainrot Hatchery

Newest entries at the bottom. The loop adds a "Good morning" summary at the top when it finishes.

## 2026-10-19: setup
- Copied from Brainrot Heist (tag `v1-bot-bases`): conveyor, bases, income, locking, selling, stealing and bot bases already work and are playtested.
- Renamed to Brainrot Hatchery, with its own save slot (`BrainrotHatchery_v1`). The game still plays like Brainrot Heist until the first roadmap item turns the conveyor into eggs.

## 00:25 — 1. Eggs on the conveyor (c17d979)
- The belt now carries 6 egg tiers (Dirt → Galaxy) built from parts: an oval shell, spots, a stand, and glow on Crystal and up. Each shows its price and compact odds ("C 85% · U 14% · R 1%"). The starter egg is defined, but isn't handed out until item 2.
- Buying puts the egg on a pad with a live "🐣 Hatching 0:11" countdown, then it hatches into a brainrot rolled from its odds, on the same pad. Eggs sell for half price and save with their time left. Stolen eggs keep their timer, which pauses while carried.
- **Tested in Studio:** bought 2 Dirt Eggs (both hatched Bananino Bombastico, Common) and a Spotted Egg (watched it count down from 0:11, then hatch an Uncommon Frigolino Frigorifero). Income went $0 → $6 → $14/s. No script errors.
- Note: in Studio the player joins a couple of seconds after the server starts, so bots grab bases first and you might not get Plot1. That's expected.
