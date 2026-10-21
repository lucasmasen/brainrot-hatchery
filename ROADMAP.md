# Roadmap: Brainrot Hatchery

The overnight loop takes the **first unchecked item** each round and follows `DESIGN.md` for game feel and guardrails.
Lucas can reorder, add or delete items at any time. Mark items `[x]` when done (with the commit hash), or `[!]` with a reason if blocked.
If an item is too big for one round, build a solid slice and add the rest as a new item right below it.

## Egg tiers (starting numbers; tune while playtesting)

| Egg | Price | Incubates | Odds (brainrot rarity) | Belt weight |
|---|---|---|---|---|
| Starter Egg (free, first join only) | free | 5s | Uncommon 80% · Rare 20% | — |
| Dirt Egg | $75 | 5s | Common 85% · Uncommon 14% · Rare 1% | 50 |
| Spotted Egg | $600 | 15s | Common 45% · Uncommon 45% · Rare 9% · Epic 1% | 28 |
| Golden Egg | $5K | 30s | Uncommon 50% · Rare 40% · Epic 9% · Legendary 1% | 13 |
| Crystal Egg | $25K | 60s | Rare 55% · Epic 38% · Legendary 6.5% · Mythic 0.5% | 6 |
| Lava Egg | $120K | 90s | Epic 60% · Legendary 36% · Mythic 4% | 2.5 |
| Galaxy Egg | $600K | 150s | Legendary 74.5% · Mythic 25% · Exotic 0.5% | 0.5 |
| Special Edition Eggs | huge cash, or Robux | 180s | **Guaranteed** one specific Exotic | ~1 in 400 |

Within a rarity the brainrot is picked at random. Better eggs pay back slower *on average* but hold the jackpots. Nothing is guaranteed except Special Editions.

---

## Phase 1: the core loop, fast

- [x] **1. Eggs on the conveyor, incubating and hatching.** (c17d979)
  - Add a shared `Eggs.luau` catalog (table above).
  - Add an `EggModel` built from parts: an oval made from a stretched Ball part, with spots or stripes in tier colors, neon and glow for Crystal and up, and a label with name, price and compact odds ("C 85% · U 14% · R 1%").
  - The belt spawns eggs instead of brainrots. Buying one puts it on a free pad with a countdown ("Hatching 0:05").
  - At zero, it hatches into a brainrot rolled from the egg's odds: the egg is replaced by the brainrot, with a message ("Your Golden Egg hatched a RARE Gelatone Vulcanone!").
  - Eggs earn nothing; brainrots earn as before. Selling an egg returns half its price.
  - Save eggs with their time left. Add a `kind` field to save entries, defaulting to brainrot.
  - **Done when** a solo playtest buys a Dirt Egg, it hatches, and the brainrot earns.
- [x] **2. Fast start.** (33e3045)
  - On a first join, give a free Starter Egg already on a pad, hatching in 5s.
  - Show a big bouncing arrow and three short tips: buy an egg → collect cash → steal from a bot base. The tips disappear once done (saved).
  - Make the arena smaller: bases close to the belt and to each other, so a steal sprint takes about 5–8 seconds at base speed. Check with real distances in a playtest.
  - **Done when** a fresh player is earning within 30 seconds.
- [x] **3. Steal eggs too, plus the steal feed.** (bac3167)
  - Eggs on pads can be stolen like brainrots. The timer pauses while an egg is carried and resumes on the thief's pad.
  - Bot bases hold a mix of eggs and brainrots.
  - Add a Fortnite-style feed at the top right ("lucasmasen stole 🥚 Golden Egg from Bot Gigi"), using rarity colors and fading out after 5s.
  - **Done when** stealing an egg from a bot base works and appears in the feed.

## Phase 2: stimulation and feel

- [x] **4. Vibrant arena makeover.** (ef92c50)
  - Lighting: `ColorCorrection` (saturation about +0.25), `Bloom`, `Atmosphere` and a bright sky (set from code, not assets).
  - Candy-colored ground in a pattern, a neon belt with scrolling arrows (client-side texture offset), neon trims on bases, floating decorations (spinning stars, giant eggs) around the edges, and rarity-colored lights.
  - Take before/after screenshots and keep it smooth on phones.
- [x] **5. Juice pack** (686df2b) (`Fx.luau` on the client, driven by a server→client `Fx` event).**
  - Floating `+$` numbers over pads while earning.
  - A coin burst plus a pop of the HUD cash number when collecting.
  - A camera FOV punch on buy, hatch and steal.
  - Rarity-colored particle bursts.
  - Big slide-in banners for rare moments.
  - A **Reduce Effects** toggle in a small settings menu (saved) that turns off shake and flashes.
- [x] **6. Hatch reveal (fast!).** (6657eb7)
  - Under 1.5s total: the egg shakes harder and harder, cracks, gives a soft flash, then the brainrot pops out with a rarity beam shooting up and a banner.
  - Confetti for Epic and up.
  - Legendary and up get a server-wide feed entry plus a banner ("lucasmasen hatched a MYTHIC …!").
- [x] **7. Movement kit.** (06fd5f2)
  - Default WalkSpeed about 22.
  - **Dash** (Q / phone button): a short burst with a trail and a 3s cooldown ring.
  - **Double jump** with a little puff.
  - Carrying something still slows you down, which keeps the chase fair.
  - Show cooldowns as Valorant-style rings in the HUD.
- [x] **8. Speed upgrades.** (2228e5e)
  - A Speed Pad in each base buys permanent speed levels (+1 WalkSpeed per level, up to +12). Prices scale. Saved.
  - Show the level in the HUD.
  - No treadmills tied to media, ever.
- [x] **9. Gadgets: Bonk Bat.** (e92525f) Everyone gets a Bonk Bat. A hit knocks the target back with a silly tumble, and a thief who gets bonked drops what they're carrying (it flies home), with a "bonked" or "saved" feed entry. It has a server-checked cooldown, range and facing.
- [x] **9b. More gadgets.** (dc23c6c) At a base Gadget Pad (an owner-only prompt, like the speed station; put it at local (20, 0, -5)): **Bubble Blaster** (a slow bubble projectile that traps the target 2s) and **Banana Peel** (a trap you place by your door; intruders slip and spin). Each has a cooldown ring and server checks, and feed entries "bubbled" / "slipped". Save which gadgets you own. Test on a `Bonkable` dummy like round 9.
- [x] **9c. Camera vs glass walls.** (d05b2a3) The camera can sit inside the see-through base walls and tint the whole screen. Look into making the walls stop the camera, or fading a wall when the camera is inside it.
- [x] **10. Streaks, revenge and comebacks.** (6f1c528)
  - Steal streaks (2, 3, 5 within 60s) give banners and bonus cash.
  - Getting stolen from marks the thief with **REVENGE** for 30s (an icon over their head), and stealing back from them pays ×2.
  - Your base auto-locks for 10s after you've been stolen from.
- [x] **11. Mini-events every 2–3 minutes (rotating).** (96cf748)
  - **Lucky Belt:** 30s of better eggs.
  - **Egg Drop:** a crate falls from the sky at a random spot with a beam and a countdown, and the first to reach it gets 3 eggs (Warzone-style supply drop).
  - **Double Cash:** 30s.
  - **Speed Frenzy:** everyone is faster for 30s.
  - Each event gets a server-wide countdown banner, map effects and a feed entry.

## Phase 3: exotics and money

- [x] **12. Exotic brainrots + Special Edition Eggs.** (c2e17ea)
  - Add a new top rarity, **Exotic**, with 6+ original exotic-looking brainrots: neon, particle trails, crystals, wings, halos and orbiting bits, all from parts and effects. Income should be well above Mythic.
  - Each gets a **Special Edition Egg** that guarantees it.
  - Special Edition Eggs appear on the belt about 1 in 400 spawns for a huge cash price, with a server-wide alert.
- [x] **13. Odds panel.** (7f7a8f0) Standing near an egg (on the belt or in a base) shows a neat panel with the full odds table in rarity colors, plus every brainrot that can come out of it.
- [x] **14. Robux shop.** (0d5ce46)
  - A Shop button opens the shop; it never pops up by itself. It sells each Special Edition Egg for Robux, plus a guaranteed **Lucky Boost** (better belt odds for you, 15 min).
  - Use `MarketplaceService` developer products with a `ProcessReceipt` that's idempotent (PurchaseIds saved). Items are delivered to your base, or to a delivery queue if it's full.
  - Bought items are **🛡️ Protected** (can't be stolen).
  - Product IDs are `0` placeholders in `Config`, and the shop shows "Coming soon" for those.
  - Write `MONETIZATION.md` with how Lucas sets up the products after publishing.
  - Test by calling the grant path directly in Studio.
- [x] **15. Shiny mutations.** (0968792) At hatch, a 1 in 40 chance of **Golden** (×2, gold material and sparkles) and a 1 in 400 chance of **Rainbow** (×5, color cycling on the client). Shown on the name tag, saved, and kept when stolen.

## Phase 4: progression and polish

- [x] **16. Sound pass.** (42a0f6c) Buy, crack, hatch pop (pitch scales with rarity), collect, steal, bonk, bubble, slip, dash, event horn, streak sting. Use only built-in `rbxasset://sounds/...` sounds, check each one loads, keep volumes gentle, and respect the Reduce Effects volume.
- [x] **17. Quests.** Three short quests at a time ("Steal 2 eggs", "Hatch a Rare", "Bonk a thief"), each taking 1–3 minutes, with cash rewards and an instant new quest when one is done. Show them in a compact HUD list.
- [x] **18. Rebirth.** A rebirth pad. The first rebirth comes fast (about $250K) and later ones grow. It resets cash, eggs, brainrots and speed, and gives ×1.5 income per rebirth, a rebirth star on your name, and a big celebration. Saved.
- [x] **19. Brainrot Index.** A collection book showing every brainrot (with a silhouette until hatched) and which eggs drop it. Completing a rarity gives a cash bonus. Saved.
- [x] **20. Leaderboard and crown.** An in-world board with the top players by income per second. The #1 player in the server wears a glowing crown (Fortnite-style "you're the target"), and the crown changes hands live.
- [x] **21. More eggs and brainrots.** Add 2+ themed eggs (Candy Egg with odd odds, Storm Egg) and 10+ new original brainrots with two new body shapes or toppers.
- [x] **22. Phone and tablet polish.** HUD scaling, big touch buttons for dash, jump, gadgets and collect, easy-to-tap prompts, and a performance check with lots of effects on.
- [x] **23. Offline progress.** On return, finished eggs hatch, and you get 50% of income for the time away (max 8h), shown in a welcome-back popup.
- [x] **24. Performance pass.** Count parts and effects with 8 full bases, pool and reuse effects, cap particles, and check that the server stays smooth (log heartbeat time).
- [x] **25. Bug hunt.** Edge cases: leaving mid-steal, an egg hatching while carried, a full base on hatch or delivery, prompt and gadget spam, events overlapping, bots plus eggs, Robux delivery when offline. Fix them and write notes in CLAUDE.md. Known: station billboards (speed/gadget/rebirth) can look low and clipped by the glass walls from some camera angles; check from a normal walk-up view on PC and phone. Also seen once: the event pill in the top-left showed the placeholder text "Label" for a moment (round 21); couldn't reproduce.

## Round 2 (added 2026-10-20 with Lucas)
- [x] **26. Brainrot Brawl.** Lucas's idea: an arena where players' brainrots fight. Your 3 best brainrots fight as **holograms** (your real ones never leave your base) against another player's team on the other pad, or a bot team if nobody joins in 8s. Fast flashy auto-battle (lunges, hits, damage numbers, HP bars), and the stronger team usually wins but upsets happen. **No wagering**: nobody can lose a brainrot or cash (betting items that trace back to Robux counts as gambling under Roblox rules, and it breaks the "big wins, small losses" pillar). The winner gets cash plus 🏆 trophies (saved, shown on the leaderboard); the loser gets a small consolation. Cooldown between fights.
- [x] **27. Daily rewards.** A free reward every day you log in, with a 7-day streak that grows (cash → egg → a big egg on day 7). A popup to claim it. Saved; missing a day resets the streak to day 1.
- [x] **28. Game passes.** Permanent ×2 cash, VIP (gold name tag + 1 extra pad), Bigger Base. Guaranteed purchases only, set up like the shop (ids stay 0 = "Coming soon" until Lucas creates them). Add them to MONETIZATION.md.
- [x] **29. Merge Machine.** Put 3 of the same brainrot in, get 1 random brainrot of the next rarity up, with a big reveal. A cash sink for spare Commons. Protected items can't be merged.
- [x] **30. Mega Egg.** A server-wide event: a giant egg in the middle fills up as everyone hatches eggs. When it cracks, everyone who helped gets a prize.
- [x] **31. Save safety.** DataStore session locking + `UpdateAsync`, so a fast server hop can never load an old save or overwrite a newer one.
- [x] **32. Analytics.** AnalyticsService funnel events (first egg, first hatch, first steal, first rebirth, first brawl) so Lucas can see where new players quit.
- [x] **33. Badges.** Badge code for milestones (first Exotic, rebirth 5, Index set complete, first brawl win). Badge ids stay 0 until Lucas creates them after publishing.
- [x] **34. Music.** Upbeat background music and a hype track during events, using built-in sounds only, with a mute toggle in ⚙ settings (saved).
- [x] **35. Base expansion.** Buy a second floor with more pads as a long-term goal alongside rebirth.
- [x] **36. Group bonus.** +10% cash for members of Lucas's Roblox group (group id stays 0 until he makes one).

## Round 3 (added 2026-10-21 with Lucas)
- [x] **37. Halloween event.** Date-driven (Oct 15–Nov 3 every year, Studio hook to force it): a cute-spooky Pumpkin Egg on the belt, 4 Halloween brainrots (still in the normal rarities, so the Index and Merge work), orange/purple decorations with glowing jack-o'-lanterns, and a "🎃 HALLOWEEN" pill. Kid-friendly: silly, not scary.
- [x] **38. Codes.** A 🎟️ box in ⚙ settings to redeem codes (cash, eggs, Lucky Boost minutes). Codes live in Config with optional expiry dates; each player can redeem each code once (saved). Server checks everything, rate-limited.
- [x] **39. Friends boost + invite.** +10% cash per friend in the same server (max +30%), shown in the HUD, plus an "Invite friends" button (SocialService).
- [x] **40. Buddy.** Your highest-income brainrot follows you around as a small floating buddy (cosmetic only, toggle in ⚙).
- [x] **41. All-time leaderboards.** OrderedDataStore boards across all servers: top 10 by trophies and top 10 by rebirths, on two new in-world boards. Needs publishing to show real data; logic tested in Studio.
- [x] **42. Base themes.** Buy color themes for your base with cash (Candy, Galaxy, Lava, Ice, Gold). Saved, kept through rebirths.
