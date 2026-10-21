# Night log: Brainrot Hatchery

Newest entries at the bottom. The "Good morning" summary below was written when the loop finished.

# 🆕 Round 3 (Oct 21, with Lucas): 6 more features done

- **🎃 Halloween event:** every year Oct 15–Nov 3. A Pumpkin Egg, 4 cute-spooky brainrots (only from that egg), jack-o'-lanterns, bats, and a Halloween page in the 📖 Index. It's live now, by date.
- **🎟️ Codes:** a redeem box in ⚙. Starter codes are HATCH, BRAINROT and SPOOKY; how to add more is in MONETIZATION.md.
- **🤝 Friends boost:** +10% per friend in the server (max +30%), plus an 📨 Invite friends button.
- **🐾 Buddy:** your best brainrot follows you around (toggle in ⚙).
- **🌍 All-time leaderboards:** top 10 trophies and rebirths across all servers (they work once published).
- **🎨 Base themes:** Candy, Ice, Lava, Galaxy and Gold, bought with cash in the 🛒 shop.

---

# 🆕 Round 2 (Oct 20 afternoon, with Lucas): all 11 new items done

- **⚔️ Brainrot Brawl** (your idea, without wagering): your best 3 fight as holograms vs a player or a bot team. Wins pay cash + 🏆 trophies; losses still pay 20%; nobody loses brainrots.
- **🎁 Daily rewards:** a 7-day streak ending in a Galaxy Egg.
- **🎟️ Game passes:** ×2 Cash, VIP, Bigger Base (2 bonus pads). They say "Coming soon" until you create them.
- **🔀 Merge Machine:** 3 of the same → 1 random brainrot of the next rarity.
- **🌈 Mega Egg:** the whole server fills it by hatching; everyone who helped gets a prize.
- **💾 Save safety:** session locking, so a fast server hop can't roll back progress.
- **📊 Analytics:** a new-player funnel + feature events for the Creator Dashboard.
- **🏅 Badges:** 7 milestone badges (ids pending).
- **🎵 Music:** Roblox APM tracks, a hype track during events, and a mute toggle in ⚙.
- **🏗️ Second floor:** a $2M glass deck with 6 more pads and a ladder, kept through rebirths.
- **👥 Group bonus:** +10% cash for group members (id pending).

**Updated "needs you" list:**
1. Publish and enable Studio API access.
2. Create the 7 dev products, 3 game passes and 7 badges, and set your group id. Every step is in `MONETIZATION.md`.
3. **Listen to the music** (I can't hear audio) and swap tracks in `Config.MUSIC` if you want.
4. 2-player test: stealing, catching, revenge, the crown changing hands, and player-vs-player Brawl.
5. A real phone test.

(Session locking from the list below is now done.)

---

# ☀️ Good morning, Lucas!

**The whole roadmap is done: all 27 items, finished at 2:40 AM.** Every round was built, checked (format, lint, type-check, build), playtested in Studio and committed. Nothing is published or pushed anywhere; it's all local in `brainrot-hatchery/` (git log has one commit per round).

## What Brainrot Hatchery has now
- **The core (your idea):** eggs ride the conveyor instead of brainrots, in 8 tiers from Dirt ($75) to Galaxy ($600K), plus 6 Special Edition Eggs. Eggs incubate on your pads, then hatch into a random brainrot from odds you can always see. Steal eggs *and* brainrots from other bases and from bot bases.
- **32 original brainrots** across 7 rarities, including 6 flashy **Exotics**. Shiny **Golden (×2)** and **Rainbow (×5)** mutations.
- **Fast and loud:** a free starter egg that hatches in 5 seconds, a short tutorial, a Fortnite-style steal feed, hatch reveals, coin bursts, banners, camera punches and 14 sounds.
- **Movement and silly gadgets:** dash, double jump, speed upgrades, Bonk Bat, Bubble Blaster and Banana Peel.
- **Something always happening:** mini-events every 2–3 min (Lucky Belt, Egg Drop, Double Cash, Speed Frenzy), steal streaks, revenge bonus, auto-lock after you get robbed, and 3 rotating quests.
- **Long-term goals:** Rebirth (×1.5 income each), the 📖 Brainrot Index with set bonuses, a leaderboard with a live 👑 crown for the top earner, and offline earnings with a welcome-back popup.
- **Robux shop (built, switched off):** sells only *guaranteed* items (Special Edition Eggs and a Lucky Boost). Anything bought is 🛡️ Protected and can never be stolen. Random eggs are cash-only.
- **Phones:** the UI scales down, with big DASH / x2 / USE buttons.
- **Speed:** with all 8 bases full, the server holds a steady 60 fps.

## Tonight's rounds (17–25)
Quests · Rebirth · Brainrot Index · Leaderboard and crown · Candy and Storm Eggs + 12 new brainrots · Phone polish · Offline progress · Performance pass · Bug hunt. Bugs found and fixed along the way:
- Index sets didn't show as won right away.
- The phone USE button never reached the server.
- Station labels slid sideways into the glass walls.
- Events could stop forever after an error.
- A placeholder "Label" text could flash.

## What needs you (I can't do these)
1. **Publish the game** (File → Publish to Roblox) and turn on **Studio API access** (Game Settings → Security), so saving works. Until then nothing saves, which is expected in Studio.
2. **Turn on the shop:** follow `MONETIZATION.md` to create the 7 Developer Products and paste their IDs into `Config.luau`. Until then the shop says "Coming soon".
3. **Test with a friend:** real 2-player stealing, catching, revenge, bonking a real thief, and the crown changing hands. Everything I could test solo works, but these need two people.
4. **Try it on your phone** after publishing (screen size, thumb reach, speed). I tested a simulated phone layout only.
5. **Before a real launch:** add save "session locking" (see the Edge cases section in `CLAUDE.md`) so a very fast server hop can't load an old save.

## Testing switches (Studio only; they do nothing in live games)
`ForceEvent`, `ForceSpecialEgg`, `DebugHatchSeconds`, `ForceMutation`, `StressFill` (workspace attributes) and `TestGrant`, `TestAway`, `ForcePhone` (player attributes). The full list is in `CLAUDE.md`.

---

## 2026-10-19: setup
- Copied from Brainrot Heist (tag `v1-bot-bases`): conveyor, bases, income, locking, selling, stealing and bot bases already work and are playtested.
- Renamed to Brainrot Hatchery, with its own save slot (`BrainrotHatchery_v1`). The game still plays like Brainrot Heist until the first roadmap item turns the conveyor into eggs.

## 00:05 — 1. Eggs on the conveyor (c17d979)
- The belt now carries 6 egg tiers (Dirt → Galaxy) built from parts: an oval shell, spots, a stand, and glow on Crystal and up. Each shows its price and compact odds ("C 85% · U 14% · R 1%"). The starter egg is defined, but isn't handed out until item 2.
- Buying puts the egg on a pad with a live "🐣 Hatching 0:11" countdown, then it hatches into a brainrot rolled from its odds, on the same pad. Eggs sell for half price and save with their time left. Stolen eggs keep their timer, which pauses while carried.
- **Tested in Studio:** bought 2 Dirt Eggs (both hatched Bananino Bombastico, Common) and a Spotted Egg (watched it count down from 0:11, then hatch an Uncommon Frigolino Frigorifero). Income went $0 → $6 → $14/s. No script errors.
- Note: in Studio the player joins a couple of seconds after the server starts, so bots grab bases first and you might not get Plot1. That's expected.

## 00:14 — 2. Fast start (33e3045)
- **Starter Egg:** brand-new players get a free egg on a pad that hatches in 5s (80% Uncommon, 20% Rare), so they're earning within seconds of joining. It's given once, ever (saved).
- **Tutorial:** a pulsing pink tip banner plus a big spinning, bouncing 3D neon arrow walk players through 3 steps: buy an egg → collect cash → steal from a bot base. Progress is saved, and it ends with "🎉 You're a pro hatcher now!".
- **Compact arena:** bases are smaller and closer, and the belt is shorter and faster (22s ride). The nearest bot base is 56 studs door-to-door: a 3.5s run, or a **5.6s carry** home.
- Added `Signals.luau` (bought / collected / stole / hatched) so later features (quests, streaks, feed) can react without circular requires.
- **Tested in Studio:** the starter egg hatched an Uncommon Cactuso on its own; all three tutorial steps advanced (bought a Dirt Egg, collected, stole a Bananino from Bot base Plot2 and carried it home); the tip and arrow disappeared at the end. Filtered error check: clean on server and client.
- Fixed during testing: the first arrow (a BillboardGui inside a ScreenGui) never rendered, so it's now a 3D part arrow.

## 00:18 — 3. Steal eggs + steal feed (bac3167)
- Bot bases now hold a mix of eggs and brainrots (45% eggs). Eggs in bot bases incubate 6× slower, so there are always some to grab. The bot value floor went from $400 to $700, so new players see Spotted Eggs and Uncommons there too.
- Carried eggs **pause their timer** and resume on the thief's pad. Verified: it stayed at 0:01 while carried, then hatched a Sockolino after I got home.
- **Steal feed** (top right, Fortnite-style): "lucasmasen stole 🥚 Dirt Egg from Bot Gigi", with the item in its rarity or egg color. It also shows catches ("X caught Y!"). Entries slide in and fade after 5s, max 5 on screen. Egg colors are lifted toward white so dark eggs stay readable.
- **Tested in Studio:** the bot bases had 1–2 eggs each; I stole a Dirt Egg from Bot Gigi, carried it home, the feed line appeared, and it hatched on my pad. Filtered error check: clean on server and client.

## 00:23 — 4. Vibrant arena makeover (ef92c50)
- **Lighting:** saturation +0.25, bloom, and a pastel pink/blue atmosphere, all set from code (`Arena.luau`); the template's effects are replaced.
- **World:** a mint/lavender candy checkerboard instead of grass, a soft sky-blue horizon plane, neon trims on top of every base wall, and a deep-purple belt with hot-pink neon chevrons that scroll at belt speed.
- **Decorations:** 8 giant glowing spotted eggs (rarity-colored lights) and 10 neon diamonds float around the arena, spinning and bobbing on the client only.
- **Tested in Studio:** before/after screenshots from the same angle (a huge difference), plus a player-height view. 639 parts in the workspace, fine for phones. Filtered error check: clean on server and client.
- Screenshots: `screenshots/round4-before.jpg`, `round4-after.jpg`, `round4-player-view.jpg`

## 00:29 — 5. Juice pack (686df2b)
- New `Fx.luau` (client) driven by a server `Fx` event, plus local effects:
  - **Floating "+$X" cash numbers** pop over every one of your earning brainrots each second.
  - **Coin burst:** 6–18 gold neon coins and a big "+$960" when you collect.
  - **Camera FOV punch:** +3 on buy and normal hatches, +6 on steals, +8 on Epic+ hatches; 0.22s and subtle.
  - **Rarity-colored particle bursts** on buy and hatch.
  - **Slide-in banners:** "EPIC HATCH!" and up, and "YOINK! 🏃" on a successful steal.
- **Reduce Effects** (⚙ button on the left): turns off camera punches and cuts particles. Saved per player. It goes through `SetSetting`, the only client→server remote, which is validated (known key, boolean only) and rate-limited.
- **Tested in Studio:** buy → FOV 70→73 plus a burst; hatch → punch plus burst; collect → 14 coins; 8 floating numbers in 8s; the setting toggled ON/OFF via the server, and a bogus value was ignored; steal → "YOINK! 🏃" banner. Filtered error check: clean on server and client. Screenshot: `screenshots/round5-collect.jpg`.

## 00:34 — 6. Hatch reveal (6657eb7)
- When an egg finishes, everyone nearby sees a **~1.3s reveal**: the egg wobbles faster and harder (up to 17°), cracks into shards with a soft white puff, then the brainrot **pops out with a scale bounce** under a **rarity-colored beam**, plus a burst. Epic and up also get **rainbow confetti**.
- **Legendary and up:** a server-wide feed line ("lucasmasen hatched a MYTHIC Spaghettironzo Cosmico!") and a banner on everyone's screen. The owner gets a bigger camera punch.
- An item mid-reveal can't be stolen or sold (checked on the server, and the prompt is hidden). If the owner leaves mid-reveal, the hatch is skipped safely. Reduce Effects removes the puff and trims shards and confetti.
- **Tested in Studio:** bought a Dirt Egg; the reveal started, the brainrot popped **1.02s** later (Sockolino), with a 17° max wobble, 7 shards, 1 puff and 1 beam; every model ended back at exactly scale 1. Fired a test "big" pop and banner from the server: confetti spawned and the "lucasmasen hatched a MYTHIC!" banner showed. Filtered error check: clean on server and client.
- Not tested with a real Legendary hatch (they're rare); it uses the same feed and banner code that's verified elsewhere.

## 00:40 — 7. Movement kit (06fd5f2)
- **Faster everyone:** walk speed 22 (Roblox default is 16); carrying is 12.
- **Dash:** Q, or an on-screen DASH button on phones. A ~20-stud burst with a pink and gold trail and a puff, on a 3s cooldown, and disabled while carrying (chases stay fair).
- **Double jump** with a white puff. It peaks at 10.4 studs vs 7.3 for a single jump, deliberately still below the 10-stud base walls so locked laser doors still mean something.
- **Ability bar** (right edge, above the phone jump button): 💨 Q and ⬆ x2 slots with ring colors and a live cooldown countdown, dimmed when unavailable.
- **Polish:** cut the atmosphere haze (it washed out colors at player height) and made the spawn pad neon pink.
- **Tested in Studio:** walk speed 22; a dash moved 20.4 studs; Q → Q (0.3s later) → Q (3.2s later) gave exactly 2 dashes, so the cooldown blocks; single jump 7.3 vs double 10.4; the ability bar doesn't overlap the notices. Filtered error check: clean on server and client. Screenshot: `screenshots/round7-less-haze.jpg`.

## 00:44 — 8. Speed upgrades (2228e5e)
- Every base has a **⚡ Speed Station**: a gold neon pedestal with a spinning gem. The owner holds E for **+1 walk speed per level, up to +12**. Price: $150, $330, $726… (×2.2 each), saved. The label shows "⚡ Speed 1/12 · next $330", and buying fires a camera punch, a gold burst and a "SPEED UP! ⚡ 2" banner.
- The HUD shows "⚡ Speed N" under income. Carry speed grows a bit with level (+1 per 2 levels), and after a steal you're back to your *upgraded* speed (not the default).
- Owner-only prompts are a new tag (`OwnerOnlyPrompt`), hidden from everyone but the base owner. The gadget pad will reuse it.
- **Tested in Studio:** $1000 → bought Lv1 ($150, speed 23) and Lv2 ($330, speed 24); Lv3 ($726) was refused at $520. The bot station's prompt is hidden from me. A steal at Lv2 carried at 13 and was back to 24 on the server after delivery. Filtered error check: clean on server and client. Screenshot: `screenshots/round8-speed-hud.jpg`.
- Test-tool gotcha noted in LOOP.md: `character_navigation` puts back its starting WalkSpeed on the client only.

## 00:50 — 9. Gadgets: Bonk Bat (e92525f)
- Everyone gets a **🏏 Bonk Bat** (in StarterGear, so it survives respawns, and never two copies). A swing that hits makes the target **tumble backwards** (knockback plus a short ragdoll), with a "BONK!" pop-up, a camera punch and a pink burst for the swinger.
- **A thief who gets bonked drops their loot**, which flies back home. The feed says "X bonked Y and saved Golden Egg!" and the swinger gets a "SAVED IT! 🏏" banner. That's the main way defenders fight back now (touching thieves still works too).
- The server checks every swing: 1.2s cooldown, 9-stud range, target in front of you, can't swing while carrying.
- **Tested in Studio** on a `Bonkable` test dummy (no second player): one bat owned; a swing knocked the dummy **27.4 studs**, showed "BONK!" and punched the camera; two swings back to back gave exactly 1 hit (cooldown). Filtered error check: clean on server and client. Screenshot: `screenshots/round9-bonk-bat.jpg`.
- **Not tested:** bonking a real player carrying loot, because that needs 2 players. It goes through `Steal.drop`, which uses the same send-back path that's tested for catches and deaths.
- **Split off:** 9b (Bubble Blaster + Banana Peel) and 9c (the camera can sit inside glass walls and tint the screen; noticed while testing).

## 00:57 — 9b. Bubble Blaster + Banana Peel (dc23c6c)
- Every base has a **🫧 Gadget Pad** (pink pedestal, owner-only): hold E to buy the next gadget. The label shows "Next: Banana Peel · $8K", then "all owned!". Owned gadgets are **saved** and come back on every respawn (exactly one of each).
- **Bubble Blaster ($2K):** shoots a slow bubble (dodgeable) that **traps** the first character it touches for 2s: they can't move or jump, are inside a glass bubble, and can't dash. 4s cooldown. Great for stopping a thief so you can bonk them.
- **Banana Peel ($8K):** drop up to 2 peels **in or near your own base**. Anyone else who steps on one **slips** into a tumble, and the peel is used up. 6s cooldown, 60s lifetime.
- Feed lines "X bubbled Y 🫧" and "Y slipped on X's banana 🍌", plus "BUBBLED!" and "SLIPPED!" pop-ups. A "Bubble Blaster ready in 3.8s" readout appears above the hotbar while it's cooling down.
- **Tested in Studio** (dummy target): bought both ($20K → $18K → $10K), and a third press was refused. The bubble trapped the dummy (speed 0, inside a bubble) and freed it after 2s (speed 22). A banana dropped inside my base; the dummy walked onto it, the peel was used in 0.3s, and the dummy tumbled. The peel was floating 1 stud up, so it now uses a floor raycast and sits exactly on the floor (re-verified). Filtered error check: clean on server and client. Screenshot: `screenshots/round9b-banana.jpg`.

## 01:00 — 9c. Camera vs glass walls (d05b2a3)
- Standing near a base wall could put the camera *inside* the glass and tint the whole screen blue or pink. Roblox's camera passes through see-through parts, and making the walls solid to the camera would mean less see-through glass. Fix: each frame the client checks whether the camera is inside a base wall and fades that wall **for that player only**.
- **Tested in Studio:** reproduced the exact spot from round 9 (camera at z≈27, in Plot2's front wall). That wall is now faded and the view is clear and full-color. Client error check: clean. Screenshot: `screenshots/round9c-no-tint.jpg` (compare with `round9-bonk-bat.jpg`).

## 01:05 — 10. Streaks, revenge, comebacks (6f1c528)
- **Steal streaks:** 2, 3 and 5 steals within 60s give "DOUBLE STEAL!", "TRIPLE STEAL!" and "STEAL FRENZY! 🔥" banners plus bonus cash (15/30/60 seconds of your income, with a minimum). 3+ streaks go in the server feed.
- **Revenge:** when a player robs you, you get 30s to steal *anything* back from them for a bonus of 2× its sell value. A big red "😤 REVENGE x2 · 18s" marker floats over the thief's head, and only you see it.
- **Auto-lock:** a base that just got robbed locks itself for 10s (laser on), even if its lock button is on cooldown. It applies to bot bases too, so they can't be drained in seconds.
- **Polish:** brainrot and egg name tags were huge up close and covered the HUD. They're now capped at 230×104 px on screen.
- **Tested in Studio:** two quick steals from two bot bases gave a "DOUBLE STEAL! +$1.4K" banner and cash $50 → $1,445. The robbed bot base locked ("🔒 LOCKED 3s") and unlocked by itself after 10s. I pointed the revenge marker at my own player to check it renders: "😤 REVENGE x2 · 18s" on the head. Tags at 230×104 close up. Filtered error check: clean on server and client.
- **Not tested:** a real revenge payout, because it needs 2 players (one robs the other, then they steal back).

## 01:15 — 11. Mini-events (96cf748)
- Every 2–3 minutes (the first comes 40s after the server starts) a **mini-event** runs, rotating in shuffled order. Each has a 10s countdown pill in the top-left ("⚡ SPEED FRENZY in 0:06" → "· 0:26", pulsing), a server-wide banner and a feed line.
  - **🍀 Lucky Belt (30s):** the conveyor rolls each egg twice and keeps the better one.
  - **📦 Egg Drop:** a big golden crate falls from the sky with a tall golden beam into the open strip by the belt. **The first player to touch it gets 3 eggs** (each the best of 3 rolls), with cash instead if their base is full. It vanishes after 30s if nobody grabs it.
  - **💰 Double Cash (30s):** double income (the floating +$ numbers double too).
  - **⚡ Speed Frenzy (30s):** everyone gets +8 walk speed (+4 while carrying).
- State lives in workspace attributes (`shared/EventState.luau`), so the conveyor, income, speed and UI just read it with no new requires. In Studio only, setting the workspace attribute `ForceEvent` starts an event immediately (used for testing).
- **Tested in Studio:** Frenzy: speed 22 → **30** → back to 22 after. Double Cash: income 8/s, vault grew **16/s**. Egg Drop: the crate fell from y=120 to the ground, I touched it, and **3 eggs** landed in my base. Lucky Belt: average belt egg **$3.4K normally → $16.6K during the event**. Filtered error check: clean on server and client. Screenshots: `round11-speed-frenzy.jpg`, `round11-egg-drop.jpg`.

## 01:21 — 12. Exotics + Special Edition Eggs (c2e17ea)
- New top rarity **Exotic** (never rolled at random) with **6 original exotics**: Prismatico Dragonello, Nebulino Stellare, Cristallo Unicornio, Fenice Fiammante, Polpetto Galattico and Arcobaleno Draghetto. They earn **$40K–$150K/s** (Mythic is $10K–$22K).
- New toppers built from parts: **Halo** (a ring of glowing beads), **Wings**, **Crystals** and **Orbit** (little moons). Exotics also get a sparkle particle trail, a **glowing Highlight outline** and a **rainbow-cycling "Exotic" label**.
- **Special Edition Eggs:** one per exotic, which **guarantees** that exotic. The tag says "✨ GUARANTEED Prismatico Dragonello", with a bead halo and sparkles, and they hatch in 3 min. On the belt they're about **1 in 400 spawns** for $8M–$30M cash (with a server-wide alert). The Robux shop (next) sells them too, since they're guaranteed, not loot boxes.
- Galaxy Eggs now have a **0.5% Exotic** jackpot.
- Grammar: "an EPIC", "an EXOTIC".
- **Tested in Studio** (using the new Studio-only hooks `ForceSpecialEgg` and `DebugHatchSeconds`, documented in CLAUDE.md): the special egg appeared with the right tag and price; buying it took $8M; it hatched **Prismatico Dragonello** and income went to **$40K/s**; the rainbow label changes color; the outline shows; the feed said "lucasmasen hatched a EXOTIC Prismatico Dragonello!" (now "an"). Filtered error check: clean on server and client. Screenshot: `screenshots/round12-exotic.jpg`.

## 01:26 — 13. Odds panel (7f7a8f0)
- Stand within 14 studs of **any egg** (on the belt or in any base) and a panel appears on the left: "🥚 Crystal Egg · $25K", then each rarity **in its color** with its **chance** and **every brainrot that can hatch** from it, plus "Hatches in 1:00 · nothing is guaranteed except ✨". Special Edition Eggs show "✨ GUARANTEED 100% · Prismatico Dragonello · $40K/s".
- Client-only, built from the shared egg and brainrot data, so it can't drift from the real odds.
- **Tested in Studio:** near a Crystal Egg it showed all 4 rarity rows with the right names; near a Dirt Egg 3 rows; near a forced Special Edition Egg it showed the guaranteed row. I moved it from the right side to the left because it overlapped the ability bar (checked: no overlap now). Client error check: clean. Screenshots: `round13-odds-dirt.jpg`, `round13-odds-special.jpg`.

## 01:32 — 14. Robux shop 💰 (0d5ce46)
- **🛒 Shop button** (left side, under ⚙). It opens only when tapped: no popups, no timers on offers. It sells the **6 Special Edition Eggs** (each guarantees its Exotic, suggested R$ 99–499) and a **🍀 Lucky Boost** (R$ 49: for 15 min, eggs hatching in your base roll twice and keep the rarer result). The shop states "Everything here is guaranteed… Items you buy are 🛡️ Protected and can never be stolen."
- **Every product shows "Coming soon" until you set it up.** The product IDs in `Config.PRODUCTS` are 0 placeholders. **`MONETIZATION.md`** walks you through creating the developer products after publishing (about 10 min) and why it's set up this way.
- **Safe purchase handling** (`Shop.luau`): `ProcessReceipt` saves every PurchaseId (no double grants), only reports "granted" after the save succeeds, and puts eggs in a **saved delivery queue** if your base is full (they arrive when a pad frees up or next time you join).
- **🛡️ Protected:** Robux items show a shield on their tag. Other players get no steal prompt, the server refuses steals, and the protection survives hatching, saving and loading.
- **Tested in Studio** (Studio-only `TestGrant` hook, no Robux): the shop didn't open by itself on join, and all 7 products showed "Coming soon". Granting a Prismatico Special Egg put "🛡️ 🥚 Prismatico Special Egg" on a pad, marked protected. Lucky Boost set 900s. Granting 10 more filled the base to 10/10 with the rest queued; selling one brainrot delivered a queued egg within 5s. Filtered error check: clean on server and client. Screenshot: `round14-shop.jpg`. (Fixed: the "✕" close icon didn't render, so it's now "X".)
- **Not testable here:** a real Robux purchase (Studio test purchases need the published game and real product IDs), a protected item blocking a real thief (needs 2 players), and Lucky Boost's effect on rarity (random). All are small, isolated code paths.

## 01:35 — 15. Shiny mutations (0968792)
- Every hatch rolls for a mutation: **✨ GOLDEN (1 in 40, ×2 income)**, which turns the whole brainrot shiny foil gold, and **🌈 RAINBOW (1 in 400, ×5)**, whose colors keep shifting through the rainbow (client-side). Both sparkle, show the mutation on the name tag with the multiplied income, get a banner for the owner and a feed line for everyone, and are **saved and kept when stolen**. Sell value scales too.
- **Tested in Studio** (Studio-only `ForceMutation` hook): a forced Rainbow hatch gave "🌈 RAINBOW Toastino Toastarino · $5/s" (normal $1/s) with cycling colors. A forced Golden hatch gave "✨ GOLDEN Burgerino Bossino · $36/s" right next to a normal Burgerino at $18/s, with a feed line. Filtered error check: clean on server and client. Screenshot: `screenshots/round15-mutations.jpg`.
- That completes **phase 3 (exotics and money)**.

## 01:39 — 16. Sound pass 🔊 (42a0f6c)
- I probed 35 candidate built-in sound files in Studio and **26 load**. The 14 used are all verified to load on the client: buy (button), collect (bright ping), egg crack (snap), **hatch pop (Kerplunk, higher pitch for rarer hatches)**, grab (unsheath), steal success (victory), bonk/knockback (hit), bubble (water), slip (splat), dash (swordlunge), double jump, lock (metal), event countdown horn (bass) and a banner sting (spring).
- Only built-in `rbxasset://sounds` files, no uploaded assets. Volumes are gentle (0.3–0.6), and **Reduce Effects halves them**.
- **Tested in Studio:** played buy, collect, crack, pop, dash, double jump, horn, grab, steal success and sting through real actions. Every sound file loads on the client. Client error check: clean. (Bonk, bubble, slip and lock go through the same handlers already tested in rounds 9, 9b and earlier.)

## Round 17: Quests (01:47)
- **Built:** `Quests.luau` (server) + `QuestUI.luau` (client). Three quests at a time from six types: buy eggs, hatch eggs, hatch a Rare+, steal, collect cash, bonk someone. Reward scales with your income (income × 35–90s × √goal, min $100). Finishing one fires a green "QUEST DONE! +$X" banner, pays out, and instantly swaps in a different quest type. Added a `bonked` signal from Gadgets. Quest text pluralizes properly ("Steal 1 thing", "Bonk someone 2 times").
- **Tested:** hatched the starter egg + bought a Dirt Egg → "Hatch 2 eggs" went 0→1→2, banner fired, cash +$100, replaced by "Bonk someone 1 time ($600)" since income had grown. Re-rolled 40 quest sets to check every text. Filtered error check clean. Screenshot: `screenshots/round17-quests.jpg`.
- **Not testable solo:** steal and bonk quests completing against a real second player (they hook the same signals as the streak/feed systems, which work).

## Round 18: Rebirth (01:54)
- **Built:** `Rebirth.luau` (server) plus a purple pedestal with a spinning rainbow star at the back of every base (`Map.luau`). Rebirth costs $250K, then ×4 each time ($1M, $4M...). It resets cash (to $50), eggs, brainrots and speed, and gives **income ×1.5 per rebirth, stacking**. 🛡️ Protected (Robux) items are never touched. You get a fresh Starter Egg right away so you're earning again within seconds.
- **No accidents:** the first use only explains what will happen; using it again within 6s confirms. It refuses while you're carrying something or someone is stealing from you.
- **Show-off:** ⭐N tag over your head, "⭐N Name's Base" on your sign, a Rebirths column in the player list, "⭐ 1 (×1.5)" in the HUD, a confetti fountain everyone can see, a banner, a camera punch and a feed entry. Saved (`rebirths` in the save data).
- **Tested:** with $400K, a protected Prismatico egg (via `TestGrant`), a hatched brainrot and 2 speed levels: first use showed the explanation, second use rebirthed → cash $50, speed 0, Rebirths 1, protected egg kept, brainrot gone, new starter egg hatched at $12/s → HUD showed $18/s (×1.5 ✓), head tag/sign/HUD all showed ⭐1, banner "REBIRTH 1! ⭐ Income ×1.5". With $50 it says "Rebirth needs $250K cash". Filtered error check clean. Screenshots: `screenshots/round18-rebirth*.jpg`.
- **Note:** the station label sometimes looks low/clipped through the glass walls from odd camera angles (speed and gadget labels do this too). Added to round 25 (bug hunt).

## Round 19: Brainrot Index (02:03)
- **Built:** a 📖 button (under 🛒) that opens the **Brainrot Index**: one card per brainrot, grouped by rarity. Ones you've owned show in full color with name and $/s; the rest are dark silhouettes marked "???". Every card lists the eggs that can hatch it (e.g. "Dirt · Spotted"). Each rarity header shows "3/3 · ✅ set bonus won" or the bonus still up for grabs. A red dot on 📖 means something new was added.
- **Rewards:** a 📖 notice + sound for each new brainrot. Completing a rarity pays a one-time set bonus (60s of that whole set's income, min $500: Common $500 → Exotic $30.9M) with a banner, camera punch and feed entry. Saved (`index`, `indexSets`); rebirths don't reset it. Brainrots count whether hatched, stolen, delivered or loaded from an old save.
- **Code:** `server/Index.luau`, `client/IndexUI.luau`, `shared/IndexInfo.luau` (set lists, bonuses, egg drops, shared so the book shows exactly what the server pays). Moved `BrainrotModel` to `shared/` so the client can build the card models.
- **Tested:** with 1-second hatching, bought and sold ~7 Dirt Eggs: notices for every new brainrot, "UNCOMMON SET COMPLETE! 📖 +$2.3K" and "COMMON SET COMPLETE! 📖 +$500" banners, cards and silhouettes drawn correctly. **Bug found and fixed:** the set that a find completed didn't show as won until the next find (attribute published too early). Book and shop windows now draw above the other panels. Client + server error checks clean. Screenshots: `screenshots/round19-index*.jpg`.

## Round 20: Leaderboard and crown (02:09)
- **Built:** `server/Leaderboard.luau`. Two big "👑 TOP EARNERS" boards (gold neon frame) at both ends of the conveyor, raised above the belt's end caps so nothing hides them. They list the top 8 by income/s, players and 🤖 bots, with 🥇🥈🥉 medals, ⭐ rebirth counts, and the crown holder's row in gold. Refreshes every 2s.
- **Crown:** the richest real player wears a glowing gold crown (band, 5 spikes, pink gem, light) plus a "👑 #1" marker that shows through walls from up to 300 studs, so everyone knows who to chase. Taking it: "YOU GOT THE CROWN! 👑" banner, punch, sound and a feed entry; the old holder gets "X took your crown! Earn more to take it back!". A challenger must earn **strictly more** (no flicker on ties). It comes back after respawning; it's dropped when the holder's income hits $0 or they leave.
- **Tested:** board ranks me + 3 bots correctly; crown on join; crown back after respawn; selling everything (income $0) removes it; a new hatch gives it back with the banner. First version sat low and the belt end cap hid half the board from the ground; raised it. Changed "YOU'RE #1!" to "YOU GOT THE CROWN!" since bots can out-earn the crown holder. Filtered error check clean. Screenshots: `screenshots/round20-*.jpg`.
- **Not testable solo:** the crown passing between two real players (same code path as gaining it; the "took your crown" notice needs a second player).

## Round 21: More eggs and brainrots (02:15)
- **New body shapes:** Tall (a tall block, like a pencil or skyscraper) and Wide (a wide flat block, like a pillow or sofa). **New toppers:** Lollipop (candy stick with a big swirl) and Bolt (zig-zag lightning).
- **12 new original brainrots**, 2 per rarity Common→Mythic: Matitino Scribacchino (pencil), Lecca Leccalino (lollipop), Cuscinone Dormiglione (pillow), Divanetto Pigrone (sofa), Frullatore Frullante (blender), Nuvoletta Tuonante (thunder cloud), Caramellone Twistone, Fulminello Saettino, Ciambellone Volante (flying donut), Grattacielo Ballerino (dancing skyscraper), Tempestone Supremo, Zuccherino Galattico. Catalog: 20 → 32. Index sets grow with them automatically.
- **2 themed eggs:** **Candy Egg** ($8K, 25s) has "all or nothing" odds: 75% Common / 22% Epic / 3% Legendary, nothing in between. **Storm Egg** ($60K, only 45s to hatch, glows): Rare 40 / Epic 40 / Legendary 18 / Mythic 2. Themed eggs prefer their own brainrots (60% of the time when one exists in the rolled rarity); the **rarity odds shown to players are unchanged and exact**. The odds panel shows a line for each ("🍬 All or nothing! Candy brainrots more likely").
- **Tested:** built all 12 in a lineup and screenshotted them; rolled 20,000 hatches per egg: Candy 74.8/22.2/3.1%, Storm 40.1/40.1/17.7/2.1% (matches the shown odds). **Design fix:** Candy's favorites were all Epic+, so its Common hatches never felt themed; swapped the lollipop brainrot to Common and the pillow to Uncommon. A Candy Egg spawned on the belt with the right odds panel. Client + server error checks clean. Screenshots: `screenshots/round21-*.jpg`.

## Round 22: Phone and tablet polish (02:22)
- **HUD scaling:** new `client/Layout.luau`. Info panels (cash, quests, feed, odds, event pill, banners, tutorial tip, notices) get an auto UIScale that follows the screen size, from 1.0 on PC down to 0.75 on phones (never smaller, so text stays readable). Buttons (⚙ 🛒 📖 and the ability bar) stay full size for thumbs. The shop and 📖 windows already size to the screen.
- **Big touch buttons:** the ability bar is now real buttons: 💨 DASH (84px on touch, label says DASH instead of Q), ⬆ x2 (jumps, or double-jumps in the air), and on phones a big **USE** button (🏏/🫧/🍌) while holding a gadget. Removed Roblox's small default dash button. Feed shows 2 entries on phones (5 on PC) so it never reaches the buttons.
- **USE needed a server remote:** found in testing that `Tool:Activate()` from a client script only fires on the client, so the server never swung. Added a `UseGadget` remote (allowed by CLAUDE.md for gadget input): the server only runs the gadget the player is really holding, with the normal cooldown/range/carrying checks plus a 0.15s spam limit.
- **Collect button: deliberately not added.** Collecting means running back to your own pad; a remote collect button would remove the run home and the stealing tension.
- **Prompts:** Roblox's own ProximityPrompts are already tappable on phones; left as is.
- **Performance:** Fx now skips new particle bursts and coin showers past 160 live effect pieces (banners, sounds and camera punches still play). Stress test: 240 effects in 2s → peak 179 pieces, no frame-rate drop vs baseline (Studio was throttled to ~15 fps in the background, so this is relative, not a real phone number).
- **Tested** with the new Studio hook `ForcePhone`: all panels at 0.75, three 84px buttons, USE visible with the bat; clicking DASH started the cooldown; clicking USE with the player anchored knocked a Bonkable dummy 28.8 studs (so the server really swung). Client + server error checks clean. Screenshot: `screenshots/round22-phone-layout.jpg`.
- **Not testable here:** a real phone (true screen size, notch, thumb reach) and real phone FPS. Worth one test on Lucas's phone after publishing.

## Round 23: Offline progress (02:27)
- **Built:** `server/Offline.luau` + `client/WelcomeUI.luau`. Every save now records `lastSeen`. On return: eggs have kept incubating for the whole time away (finished ones hatch with the normal reveal right after joining), and brainrots earned **50% of income** (rebirth multiplier included) for up to **8 hours**, paid straight into cash. Breaks under 1 minute (quick rejoins) don't count.
- **Welcome-back popup:** "👋 WELCOME BACK! · You were away for 2h 30m · 💰 Your brainrots earned $81K! · 🥚 1 egg is ready to hatch!" with a big LET'S GO! button; bouncy pop-in, a sound, closes itself after 10s. With no brainrots it says "Hatch some brainrots so they earn while you're away!" instead. Scales on phones.
- **Tested** with a new Studio hook (`TestAway` = seconds), since DataStores don't run in unpublished Studio: $18/s for 9000s → +$81,000 exactly (18 × 9000 × 0.5); a 3-minute Special Egg became ready and hatched an Exotic right after; a 30s break changed nothing; 50,000s (~14h) paid exactly the 8h cap and showed "(8h max)". Client + server error checks clean. Screenshot: `screenshots/round23-welcome-back.jpg`.
- **Not testable here:** the real save → leave → rejoin path (needs a published place with DataStores). The glue is small: `Data` writes `lastSeen = os.time()` on save, and `init.server` calls `Offline.onJoin` right after the base is rebuilt from the save.

## Round 24: Performance pass (02:33)
- **Measure first:** new `server/Diagnostics.luau` logs server frame time (Heartbeat avg/worst) and how long the once-a-second base update takes into the workspace attribute `ServerPerf`, and only `warn`s in live games if the server averages over 40ms/frame. In Studio it also counts parts, lights, emitters and billboards. New Studio hook `StressFill` fills all 8 bases with glowing Epic+ brainrots (20% rainbow).
- **Results (worst case, all 8 bases full):** server **16.7ms avg / 20ms worst** (a steady 60fps), base update **0.22ms**, ~1,800 parts. Client render CPU **4.6ms/frame** looking over the whole map, network in **~16 KB/s**. Nothing close to a problem.
- **Fixes anyway (phone-focused):**
  - Real PointLights only for Legendary+ (Epics still glow with neon): lights in the worst case **78 → 61**. Lots of lights is what slows phone GPUs.
  - **Pooled effects:** the "+$" cash pops (every second) now reuse billboards (60 pops → 20 objects), and collect coins reuse parts (2 showers of 18 → 18 objects).
  - Particle bursts capped at 40 particles each (on top of round 22's 160-piece budget).
- **Logged for later, not changed:** belt eggs move by a server tween, which sends their position every frame (most of the ~16 KB/s). Moving that to the clients would cut traffic but changes how the buy-range check works; not worth the risk tonight.
- Client + server error checks clean. Screenshot: `screenshots/round24-stress-fill.jpg`.

## Round 25: Bug hunt (02:40)
- **Checked in code and in Studio:**
  - Dying mid-steal: a bot's Spotted Egg went back to its base.
  - Leaving mid-steal: same path in code; the victim's save keeps the item.
  - An egg's hatch timer pauses while carried (0:09 → still 0:09 after 4s) and the remaining time carries over.
  - Hatching with a full base: the hatch reuses the egg's pad.
  - Robux delivery with a full base: queued, then arrived 2.9s after a pad freed up.
  - Robux while offline: retried on rejoin, with no double grant.
  - Gadget spam: 60 `UseGadget` requests in 2s → 1 bonk.
  - Conveyor double-buy: guarded by a `sold` flag.
  - Forcing two events at once: only the first runs.
  - Bots with eggs: they hatch quietly and don't count toward player quests or the Index.
- **Fixed:**
  1. **Station labels low/clipped** (logged in round 18): billboards on the speed, gadget and rebirth pedestals were offset along the pedestal's *rotation* (they're cylinders on their side), so the labels slid sideways into the glass walls. They now hang on invisible upright anchors: all four sit straight above their stations (0.0 studs sideways), readable from a walk-up view.
  2. **Events could stop for good**: if anything inside an event ever errored, `running` stayed true and no event would run again on that server. The event body now runs in a `pcall`, and cleanup always happens (pill cleared, frenzy speed restored). Verified a full Speed Frenzy: walk 22 → 30 → 22, then the next event started.
  3. **"Label" placeholder** (logged in round 21): every TextLabel that starts hidden now starts with empty text; verified none say "Label".
- **Notes** in CLAUDE.md ("Edge cases" section), including one known gap for later: no DataStore session locking yet. That only matters once published; consider ProfileService-style locking before launch.
- Client + server error checks clean. Screenshot: `screenshots/round25-station-label-fixed.jpg`.

## Round 26: Brainrot Brawl (13:59, Lucas's idea)
- **Built:** `server/Brawl.luau`, an arena under the left leaderboard with a 🔴 and a 🔵 pad. Stand on a pad and your 3 best brainrots fight as **holograms** (copies, scaled to the same size, with team-colored glows, name tags and HP bars). Another player can take the other pad; otherwise a bot team steps in after 8s. Fast auto-battle: lunges, bursts, floating damage numbers, crits ("CRIT! -52"), "BONKED OUT!", then a banner.
- **No wagering (changed from the original idea, on purpose):** nobody can lose a brainrot or cash. Betting items that trace back to Robux counts as gambling under Roblox rules, and it would break the "big wins, small losses" pillar. Instead: a **win pays 30s of income** (60s vs a real player) + 🏆 trophies (1 vs bot, 3 vs player); a **loss still pays 20%** of that. Trophies are saved, show in the player list and next to your name on the leaderboards. New quest: "Win 1 brawl".
- **Balance tuned by simulation (20k fights):** you beat a bot team ~75% of the time; a team one rarity weaker still wins ~17% (real upsets); two rarities weaker can't win. (The first version lost 50% to bots, and in player-vs-player a one-tier-weaker team won only 0.7%.)
- **Fixes during testing:** the pads used Touched, which missed players already standing on them, so pads are now checked 4×/second. After a brawl you must step off and back on to go again (no AFK farming). Huge exotics overlapped, so holograms are scaled to one height; the teams lined up away from the viewer, so they now stand in one row across the arena, facing each other.
- **Tested:** a 3-brainrot team (starter + 2 Exotics) vs bots: fight ran, "VICTORY! 🏆+1 +$3.9M" (= $130K/s × 30s), trophy saved; a loss paid exactly 20%; standing still on the pad for 36s after a fight did not start another; stepping off and on did. Client + server clean. Screenshot: `screenshots/round26-brawl.jpg`.
- **Not testable solo:** a real player-vs-player brawl (same code path; the second pad just holds a player instead of a bot).

## Round 27: Daily rewards (14:02)
- **Built:** `server/Daily.luau` + `client/DailyUI.luau`. A 7-day streak popup: Day 1 💰 cash → 🥚 Golden Egg → 💰 → 💎 Crystal Egg → 💰 → 🌋 Lava Egg → 🌌 **Galaxy Egg** on day 7. Cash days pay 60s / 120s / 300s of your income (min $500 / $2K / $10K), so they stay worth it at any stage. If your base is full, an egg turns into its cash price. Missing a day (or finishing day 7) starts over at day 1. Days are UTC.
- **Popup:** 7 tiles (✅ on claimed days, today's tile glows and pulses) and a big CLAIM! button. It opens on its own when there's a reward and waits for the welcome-back popup to close first, then says "✅ CLAIMED!" and closes. Claiming goes through a new `ClaimDaily` remote that the server checks (once per day, rate-limited). Saved (`dailyDay`, `dailyClaimed`).
- **Tested** with a new Studio hook (`TestDaily` = "next" | "missed"): a new player saw Day 1 and clicked CLAIM! (double-clicked: paid once, +$500); "next" offered Day 2 and put a Golden Egg in the base; "missed" reset to Day 1. Client + server clean. Screenshot: `screenshots/round27-daily.jpg`.

## Round 28: Game passes (14:05)
- **Built:** `server/Passes.luau` + a "🎟️" section at the top of the 🛒 shop. Three permanent, guaranteed passes: **×2 Cash** (R$299 suggested), **VIP** (💎 VIP tag over your head, +10% income, 1 bonus pad; R$149), **Bigger Base** (both bonus pads; R$199). Pass ids stay 0, so the shop shows "Coming soon" until Lucas creates them (steps added to MONETIZATION.md). Owned passes show "✅ Owned".
- **Bonus pads:** every base got 2 extra pads at the front, dark with a small "🔒 VIP pad" / "🔒 Bigger Base pad" label until unlocked. Bots never use them; `Plots.freePad` only counts them for owners with a pass.
- Ownership is checked on join (`UserOwnsGamePassAsync`) and right after a purchase (`PromptGamePassPurchaseFinished`). Studio hook: `TestPass`.
- **Tested:** filled my base: the bonus pads stayed empty and locked; Bigger Base → ExtraPads 2 and the next egg landed on pad 11; income $746,258 → ×2 = $1,492,516 → +VIP = $1,641,767 (exact); the VIP tag showed; the shop showed all three as Owned. **Fixed:** the daily reward popup could open on top of the shop; it now waits until the shop, 📖 and welcome-back windows are closed (verified). Client + server clean. Screenshot: `screenshots/round28-passes.jpg`.

## Round 29: Merge Machine (14:09)
- **Built:** `server/Merge.luau` + `client/MergeUI.luau`. A big purple machine with 3 gold funnels and a spinning rainbow gem under the right leaderboard (mirroring the Brawl arena on the left), labeled "🔀 MERGE MACHINE · 3 of the same → 1 rarer brainrot". Use it and a panel lists every brainrot you have 3+ of ("Bananino Bombastico ×3 → a random UNCOMMON") with MERGE! buttons. Merging removes the 3 cheapest copies and places a random brainrot of the next rarity on one of their pads, with a hatch-style reveal, banner, burst and a feed line. The panel closes when you walk away.
- **Rules:** 🛡️ Protected (Robux) brainrots, carried ones and ones mid-reveal never merge; Exotics can't (top rarity). A new `Merge` remote is checked by the server (in reach of the machine, still 3 copies, rate-limited).
- **Tested:** bought Dirt Eggs (1s hatching) until I had 3 Bananinos, used the machine (the panel listed them), clicked MERGE! → "MERGED! → UNCOMMON Cuscinone Dormiglione", 0 Bananinos left, income $29 → $31 (−3×$3 + $11), and the list emptied. The daily popup now also waits for the Merge panel. Client + server clean. Screenshot: `screenshots/round29-merge.jpg`.

## Round 30: Mega Egg (14:11)
- **Built:** `server/MegaEgg.luau`. A giant rainbow-shimmering egg on a neon pedestal across the belt from the spawn, with a "🌈 MEGA EGG" bar and "🥚 21 / 35 · hatch eggs to fill it!". **Every egg anyone hatches fills it** (the egg wobbles, harder near the end). Goal = 25 + 10 per player (35 solo, 105 with 8).
- **When it cracks:** big rainbow/gold bursts for the whole server. Everyone who helped gets 90s of their income (min $1K; **top helper ×3**) and a free bonus egg in their base (60% Golden, 30% Crystal, 10% Lava; free, never sold), with a banner and a feed line naming the top helper. A new Mega Egg appears 20s later.
- **Tested** with a new Studio hook (`TestMegaEgg` = n hatches): the starter hatch counted (1/35); +20 → 21/35; +14 → cracked: cash +$4,050 (= $15/s × 90s × 3, top helper), a Golden Egg landed in my base, and the new egg appeared at 0/35 after 20s. Client + server clean. Screenshot: `screenshots/round30-mega-egg.jpg`.

## Round 31: Save safety (14:13)
- **Built:** session locking in `server/Data.luau`. Loading now uses `UpdateAsync` to stamp the save with this server's JobId; every save (`UpdateAsync`) only writes while that stamp is still ours; leaving the game and server shutdown release it. If a player hops servers before the old one finishes saving, the new server waits (up to ~10s) and then takes over; a server that lost the lock stops saving that player, so an **old copy can never overwrite newer progress**. Locks older than 5 minutes (a crashed server) are taken right away. Old saves without a lock load normally.
- **Tested** (DataStores don't run in unpublished Studio) with two copies of the save module acting as Server A and Server B over a fake in-memory DataStore: A loads + saves $1,000 → B waits 4s, then takes over → B saves $5,000 → A's later saves are refused (store still $5,000, B's lock) → B leaves and releases → the next server loads instantly. Stale-lock and fresh-lock rules checked. The only log line is the expected "stopped saving them" warning from Server A in the test.
- This closes the "session locking before launch" item from the Good morning list.

## Round 32: Analytics (14:15)
- **Built:** `server/Analytics.luau` (Roblox AnalyticsService). Once published, the Creator Dashboard → Analytics will show:
  - **Onboarding funnel** for brand-new players (each step once): 1 Joined → 2 First hatch → 3 First egg bought → 4 First collect → 5 First steal → 6 Tutorial done. This shows exactly where new kids quit.
  - **Custom events:** Rebirth (level), BrawlFinished (won 1/0), Merge (from/to rarity), DailyClaim (day), QuestDone (which quest), MegaEggHelped (hatches).
  - **Economy:** cash spent on each egg type (a "sink").
- Every call is wrapped so analytics can never break gameplay. In Studio the last 12 events also go to the workspace attribute `AnalyticsLog`.
- **Tested:** a fresh join logged "onboarding 1 Joined | onboarding 2 First hatch", claiming the daily logged "DailyClaim=1", and buying a Dirt Egg logged "spent 75 on dirt | onboarding 3 First egg bought". No AnalyticsService errors. Server clean.

## Round 33: Badges (14:16)
- **Built:** `server/Badges.luau` + `Config.BADGES`: Sneaky! (first steal), Exotic! (hatch an Exotic), Brawl Champ (win a brawl), Mad Scientist (first merge), Collector (complete an Index rarity), Mega Helper (help crack a Mega Egg), Reborn x5. Uses `BadgeService:AwardBadge`. Badge ids stay 0 (skipped) until Lucas creates them; setup steps added to MONETIZATION.md. In Studio, awards go to the workspace attribute `BadgeLog`.
- **Tested:** hatching a Special Egg → first_exotic; cracking the Mega Egg → mega_egg; stealing from a bot and running home → first_steal. Server clean.

## Round 34: Music (14:19)
- **Built:** `client/Music.luau`. An upbeat arena playlist ("Fun Times" → "Positive Plan" → "Weekender", looping) that crossfades to a hype track ("Hot One") while a mini-event runs, at a gentle volume (0.22). Tracks come from **Roblox's licensed APM Music library** (uploaded by APMOfficial, free to use in Roblox games); ids are in `Config.MUSIC` to swap anytime. A new **🎵 Music: ON / 🔇 OFF** toggle in ⚙ settings is saved (`musicOff`). The roadmap said "built-in sounds only", but Roblox's built-in sounds have no music, so I used the official APM library instead. I skipped random DistroKid uploads (unclear licensing and content).
- **Heads-up:** I can't hear audio, so I checked the tracks load (all 6 candidates loaded, 100–209s) but **Lucas should listen** and swap any he doesn't like.
- **Tested:** on join the arena music played at 0.22; during a forced Speed Frenzy the arena faded to 0 and the hype track played at 0.22; clicking ⚙ → Music made both fade out, saved MusicOff=true, and the button read "🔇 Music: OFF". **Also fixed (from round 28):** the "🔒 VIP pad / Bigger Base pad" labels were huge at the spawn (they sit right beside it); they're now a small fixed size. Client + server clean. Screenshots: `screenshots/round34-*.jpg`.

## Round 35: Base expansion: 2nd floor (14:24)
- **Built:** `server/Floors.luau` + geometry in `Map.luau`. Every base has a hidden **glass second floor** over its back half: a see-through deck with neon railings and **6 more pads**, reached by a climbable yellow ladder (a TrussPart) at the deck's front-left corner, with a gap in the railing to step through. The owner builds it at the 🏗️ sign for **$2M**; it's saved and **kept through rebirths** (a long-term goal alongside rebirth). Thieves can climb up too, so it's not a safe vault. `Plots.padUsable` decides which pads count (normal / pass bonus pads / floor pads).
- **Fixes found while testing:**
  - At 16 studs the deck was lower than the tallest possible brainrot (Zuccherino Galattico, top at ~16.7), so it now sits at 18 (that brainrot's top is 17.2).
  - The first ladder was under the deck, so climbers hit their heads; it's now in front of the deck's edge.
- **Tested:** bought the floor ($3M → $1M, deck appeared, only on my base), filled it (6 brainrots up top), walked into the ladder, climbed to the top in ~9s and stepped onto the deck (a raycast shows I'm standing on `FloorDeck`). Server clean. Screenshot: `screenshots/round35-second-floor.jpg`.

## Round 36: Group bonus (14:25)
- **Built:** `server/Group.luau`. Members of Lucas's Roblox group earn **+10% cash** (stacks with rebirths and passes). `Config.GROUP_ID` stays 0 until he makes the group (steps added to MONETIZATION.md); then the ⚙ panel shows "👥 Join our Roblox group for +10% cash!" or "👥 Group bonus: +10% cash ✅". Uses `IsInGroupAsync` (the newer API) on join. Studio hook: `TestGroup`.
- **Tested:** with an Arcobaleno earning $150,018/s, `TestGroup` → $165,019/s (exactly ×1.10). Server clean.
- **That's every item on the round-2 roadmap (26–36) done.**

## Round 37: Halloween event (10:32)
- **Built:** seasons + `server/Halloween.luau`. Every year from **Oct 15 to Nov 3 (UTC)** the server sets the workspace attribute `Season` = "halloween" (checked every minute; Studio hook `ForceSeason`):
  - **🎃 Pumpkin Egg** on the belt ($15K, 35s, glows; Rare 45 / Epic 40 / Legendary 13 / Mythic 2), ~8% of belt eggs.
  - **4 cute-spooky brainrots**, 85% of Pumpkin Egg hatches: Zuccone Ridacchione (giggling pumpkin, Rare), Fantasmino Coccolone (cuddly ghost, Epic), Pipistrello Pasticcione (clumsy bat, Legendary), Caramella Streghetta (candy witch, Mythic). They **only** come from the Pumpkin Egg (normal eggs, bots and merges never roll them), and players keep them after the event.
  - **Decorations:** a glowing jack-o'-lantern on every base sign, 4 big ones around the arena, 8 floating bats over the belt, a warm orange tint, and a welcome notice on join.
  - **📖 Index:** a separate "🎃 Halloween (limited)" page. Seasonal brainrots are **not** part of the rarity sets, so kids who join after Halloween can still complete everything.
- **Tested:** the date check turned it on today (Oct 21); 12 lanterns + 8 bats; Pumpkin Eggs were 8.0% of 5,000 belt rolls; **0** Halloween brainrots from 12,000 normal-egg hatches; 85.3% Halloween brainrots from the Pumpkin Egg; forcing "none" removed the eggs and decorations, and forcing it back restored them. **Fixed:** the sign lanterns were missing (bases live in `workspace.Plots`, not `Map`). Client + server clean. Screenshot: `screenshots/round37-halloween.jpg`.

## Round 38: Codes (10:34)
- **Built:** `server/Codes.luau` + a 🎟️ "Enter code / REDEEM" row in the ⚙ panel. Codes live in `Config.CODES` (not case-sensitive, spaces ignored): rewards can be cash (seconds of income, with a minimum), an egg (cash instead if the base is full) and/or Lucky Boost minutes, with an optional expiry date. Each player can use each code once (saved as `codes`). A new `RedeemCode` remote is checked on the server (type, ≤24 chars, known, not expired, not used) and limited to 1 try per 1.5s. Starter codes: **HATCH** (Golden Egg), **BRAINROT** (2 min of income, min $1K), **SPOOKY** (Pumpkin Egg, until Nov 3). How-to added to MONETIZATION.md.
- **Tested:** typed "hatch" + clicked REDEEM → "✅ Code HATCH: a Golden Egg!"; HATCH again → "already used"; "nope123" → "doesn't exist"; "brainrot" → +$1,800 ($15/s × 120s); "Spooky" → Pumpkin Egg. Server clean. Screenshot: `screenshots/round38-codes.jpg`.

## Round 39: Friends boost + invite (10:36)
- **Built:** `server/Friends.luau`. **+10% cash per Roblox friend in the same server, up to +30%**, recounted whenever someone joins or leaves (`IsFriendsWithAsync`, cached per pair) and stored in the `FriendsHere` attribute. It stacks with rebirths, passes and the group bonus. The HUD speed line shows "👥 +20%". A new **📨 "Invite friends (+10% cash each!)"** button in the ⚙ panel opens Roblox's own invite screen (`SocialService:PromptGameInvite`). Studio hook: `TestFriends`.
- **Tested:** solo = 0 friends; 2 friends → income ×1.20 exactly; 5 friends → ×1.30 (capped at 3). **Fixed:** the HUD showed "+30.000000000000004%" (floating point); it's rounded now ("👥 +30%"). The invite screen itself only works in a live game. Client + server clean.

## Round 40: Buddy (10:38)
- **Built:** `server/Buddy.luau` picks each player's highest-earning brainrot (mutations count) every 3s and shares it as attributes; `client/Buddy.luau` draws **every player's 🐾 buddy** locally: a mini version (2.6 studs tall) floating beside and a little behind them, bobbing, smoothly following. Cosmetic only, no network cost, not drawn beyond 140 studs. A new **🐾 Buddy: ON/OFF** toggle in ⚙ (saved, `buddyOff`) hides yours for everyone.
- **Tested:** the buddy appeared as my starter brainrot; after teleporting 30 studs it was 4 studs beside me a second later; hatching a Fenice Fiammante switched the buddy to it. Client + server clean. Screenshot: `screenshots/round40-buddy.jpg`.

## Round 41: All-time leaderboards (10:40)
- **Built:** `server/GlobalBoards.luau`. Two big gold-framed boards at the north and south ends of the arena (off-center, clear of the giant decor eggs): **"🏆 ALL-TIME TROPHIES"** and **"⭐ ALL-TIME REBIRTHS"**, top 10 across **every server** (OrderedDataStores `AllTime_Trophies` / `AllTime_Rebirths`) with 🥇🥈🥉 and player names. Scores are written every 2 minutes and when a player leaves (only when they changed and are above 0); the boards refresh every 2 minutes.
- In unpublished Studio the boards say "Publish the game to see all-time stats!". Studio hook `TestGlobalBoards` swaps in an in-memory store with sample players.
- **Tested:** before = the publish message; rebirthed once; with the test store the rebirths board showed SampleSally ⭐42 / SampleSam ⭐17 / SampleZoe ⭐5 / **me ⭐1** in 4th, and the trophies board left me off (0 trophies). Server clean. Screenshot: `screenshots/round41-alltime-board.jpg`.

## Round 42: Base themes (10:42)
- **Built:** `server/Themes.luau` + a "🎨 Base Themes · paid with cash, not Robux" section at the bottom of the 🛒 shop. Five themes repaint your base's walls, neon trims, floor and sign for everyone to see: **Candy** $100K, **Ice** $500K (ice walls), **Lava** $2M, **Galaxy** $10M, **Gold** $50M (gold foil). Buy once, then switch freely (including "🏠 Original colors"). Saved (`themes`, `theme`), kept through rebirths. A base goes back to its own colors when its owner leaves. A new `Theme` remote is checked on the server (known theme, enough cash, owned before "use", rate-limited).
- **Tested:** bought Candy (walls turned pink, ~$100K spent), switched to Original and back to Candy for free, Gold was refused (not enough cash), bought Galaxy (−$10M, deep purple + cyan trims); owned = candy, galaxy. Client + server clean. Screenshot: `screenshots/round42-galaxy-theme.jpg`.
- **That's all of round 3 (37–42) done.**
