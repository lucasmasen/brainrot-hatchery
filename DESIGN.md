# Brainrot Hatchery: design bible

Every feature must follow this. When in doubt, ask: *is it faster, louder and more colorful, while staying fair and kid-safe?*

## Who it's for
Kids who also play Steal an Egg, Fortnite, Valorant and Warzone. They're used to constant action, loud feedback, flashy rarity colors, abilities with cooldowns, kill feeds, loot drops and victory moments. We bring **that level of excitement** into a stealing-and-hatching tycoon. It's **not a shooter**: nothing is violent, and every "weapon" is silly.

## The five pillars

### 1. Something happens every 10 seconds
- Spend 10 seconds anywhere in the game and you should see at least one of: an egg to grab, a hatch, a steal, a cash pop, an event countdown, or someone getting bonked.
- **First 30 seconds:** you join, get a free Starter Egg, and it hatches. You're earning before you understand the game.
- **First 5 minutes:** first steal, first Rare, first gadget, first event, first speed upgrade.
- Early timers are short (seconds) and later ones get longer. Never make a new player wait more than 10 seconds for something.

### 2. Every action gets loud feedback
Use the "juice" checklist for every new action. Most of it lives on the client in `Fx.luau`:
- **Numbers:** floating, rarity-colored, bouncy numbers (`+$1.2K`, `+15/s`).
- **Camera:** a small FOV punch or shake on big moments (buy, hatch, steal, bonk). Keep it short (≤0.25s) and subtle.
- **Particles:** coin bursts, confetti and sparkles, scaled to rarity.
- **Sound:** a sound for every action, pitched higher for rarer rewards.
- **Banners:** a big, fast slide-in text for streaks and rare moments ("TRIPLE STEAL!", "MYTHIC HATCH!"). On screen for 1.5s or less, never blocking the middle of the screen for long.
- **Feed:** a Fortnite-style feed at the top right for server events: steals, rare hatches, bonks, event starts.

### 3. Vibrant everything
- **Rarity colors:** Common gray `#B9C0C9` · Uncommon green `#4BE36B` · Rare blue `#3FA9FF` · Epic purple `#B45CFF` · Legendary gold `#FFC233` · Mythic hot pink `#FF3D8B` · Exotic animated rainbow.
- **World:** saturated candy colors with neon trims. Use Lighting `ColorCorrection` (Saturation about +0.25), `Bloom`, `Atmosphere` and a bright sky.
- **Shapes and fonts:** chunky, rounded and readable. Use FredokaOne or similar bold fonts, with thick text strokes.
- **Rarity shows everywhere:** in the color of the egg, the name tag, the hatch beam, feed entries and particles.

### 4. Movement and skill
- Default movement is fast: WalkSpeed about 22, plus a **dash** (Q / a button on phone) and a **double jump**.
- Abilities show **Valorant-style cooldown rings** in the HUD.
- **Gadgets** (silly, non-violent):
  - **Bonk Bat:** knocks someone back and makes a thief drop what they're carrying.
  - **Bubble Blaster:** traps someone in a bubble for 2s.
  - **Banana Peel:** a trap you place by your door that makes intruders slip.
- **Speed upgrades** are long-term progression: buy them at the base. *Never* tie upgrades to watching videos or media.
- Bases are close together, so a steal is a 5–8 second sprint: exciting, but escapable.

### 5. Big wins, small losses
- Getting stolen from should sting a little, then turn into a chance:
  - The thief gets a **REVENGE** marker for 30s.
  - Stealing back from them pays a bonus.
  - Your base auto-locks for 10s after a successful steal against you.
- **Streaks** reward hot play: a steal streak or a hatch streak gives a banner and bonus cash.
- **Warzone-style loot drops:** an **Egg Drop** crate falls from the sky at a random spot, and everyone races to it.

## Guardrails (never break these)
- **No media feeds.** Never give rewards for watching videos, ads, scrolling or any feed. Roblox blocks games that do this for kids' accounts.
- **No pressure to spend:**
  - No popups pushing purchases.
  - No "offer ends in…" timers on Robux items.
  - No messages making kids feel left out.
  - The shop only opens when the player taps it.
- **Robux only buys guaranteed items.** Random eggs are cash-only, and their odds are always visible.
- **Non-violent:** no guns, blood or "kill" wording. Use "bonked", "bubbled", "slipped" and "stole". Knockbacks are bouncy and silly.
- **Photosensitivity:**
  - No strobing; at most 3 flashes per second, and big flashes are soft.
  - A **Reduce Effects** setting (saved) turns off screen shake, flashes and most particles.
- **Kind words only:** no insults, no taunts that put down other players. Celebrate the person who wins instead of mocking the loser.
- **Phone-first:** everything works by touch, the HUD fits a phone screen, and the game runs smoothly on a cheap phone. Limit particles, reuse effects, and avoid hundreds of moving parts.
