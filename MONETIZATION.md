# Monetization: turning on the Robux shop

The shop is fully built, but every product is set to `productId = 0`, so it shows **"Coming soon"** and nobody can buy anything yet. Roblox only lets you create products for a **published** game, so this part is yours to do.

## What's for sale (and why it's set up this way)

| Product key (in `Config.PRODUCTS`) | What you get | Suggested price |
|---|---|---|
| `special_prismatico` | Prismatico Special Egg → **guaranteed** Prismatico Dragonello (Exotic, $40K/s) | R$ 99 |
| `special_nebulino` | Nebulino Special Egg → **guaranteed** Nebulino Stellare ($55K/s) | R$ 149 |
| `special_cristallo` | Cristallo Special Egg → **guaranteed** Cristallo Unicornio ($70K/s) | R$ 199 |
| `special_fenice` | Fenice Special Egg → **guaranteed** Fenice Fiammante ($90K/s) | R$ 249 |
| `special_polpetto` | Polpetto Special Egg → **guaranteed** Polpetto Galattico ($110K/s) | R$ 349 |
| `special_arcobaleno` | Arcobaleno Special Egg → **guaranteed** Arcobaleno Draghetto ($150K/s) | R$ 499 |
| `lucky_boost` | 15 minutes where eggs hatching in your base roll twice and keep the rarer result | R$ 49 |

**Rules this follows (on purpose):**
- **Robux only buys guaranteed things.** Random eggs are cash-only. This keeps the game clear of "paid random items" (loot boxes), which Roblox regulates closely and which are especially sensitive in kids' games.
- **🛡️ Protected:** anything bought with Robux can never be stolen. Kids should never lose what they paid for.
- **No pressure:** the shop only opens when a player taps 🛒. There are no popups, no "limited time" timers and no fake discounts.
- Free players can still get every exotic: Special Edition Eggs show up rarely on the conveyor for in-game cash, and Galaxy Eggs have a 0.5% Exotic chance.

## Setting up the products (about 10 minutes)

1. **Publish the game:** in Studio, **File → Publish to Roblox**.
2. Go to the **Creator Dashboard** (create.roblox.com) → your experience → **Monetization → Developer Products**.
3. For each row in the table above, click **Create a Developer Product**:
   - **Name:** for example "Prismatico Special Egg"
   - **Description:** for example "Guaranteed Exotic Prismatico Dragonello. Protected: can't be stolen."
   - **Price:** the suggested price (or your own)
   - An image is optional (a screenshot of the egg works).
4. Copy each product's **ID**.
5. Paste each ID into `src/shared/Config.luau` → `PRODUCTS` (replace the `0`), and update `robux` if you changed the price so the shop shows it correctly.
6. Save. Rojo syncs it. **Publish again.**
7. **Test it in Studio:** Roblox shows a test purchase prompt that doesn't charge real Robux. Buy one and check that the egg lands in your base with a 🛡️ and that the shop button works.

## Game passes (permanent perks, about 5 more minutes)

| Pass key (in `Config.GAME_PASSES`) | What you get | Suggested price |
|---|---|---|
| `double_cash` | ×2 all income, forever | R$ 299 |
| `vip` | 💎 VIP tag, +10% income, 1 bonus pad in your base | R$ 149 |
| `big_base` | Both bonus pads in your base (2 extra pads) | R$ 199 |

1. Creator Dashboard → your experience → **Monetization → Passes** → **Create a Pass** for each row above (name, description, price, an icon).
2. Copy each pass's **ID** into `src/shared/Config.luau` → `GAME_PASSES` (replace the `0`), and update `robux` to the price you chose. Save, publish.
3. Owners get their perks every time they join (checked with `UserOwnsGamePassAsync`), and right away after buying.
4. Studio test without Robux: from a Server test, set the player attribute `TestPass` to `double_cash`, `vip` or `big_base`.

These are guaranteed, permanent perks (never random), shown in the 🛒 shop above the eggs. The bonus pads sit at the front of every base, dark with a small 🔒 until unlocked. There are no popups or timers pushing anyone to buy.

## Badges (free to players, set up after publishing)

Badges show on players' profiles and give them goals. Roblox may charge a small Robux fee to create badges beyond a free daily allowance.

| Key (in `Config.BADGES`) | Name | Earned by |
|---|---|---|
| `first_steal` | Sneaky! | stealing something |
| `first_exotic` | Exotic! | hatching an Exotic |
| `first_brawl_win` | Brawl Champ | winning a Brainrot Brawl |
| `first_merge` | Mad Scientist | using the Merge Machine |
| `index_set` | Collector | completing a rarity in the 📖 Index |
| `mega_egg` | Mega Helper | helping crack a Mega Egg |
| `rebirth_5` | Reborn x5 | rebirthing 5 times |

Creator Dashboard → your experience → **Engagement → Badges** → create each one (name, description, an image), then paste its id into `Config.BADGES`. Until then the game skips awarding.

## Group bonus (free, helps the game grow)

Members of your Roblox group earn **+10% cash**. Make a group on roblox.com (Communities → Create), copy its id from the URL, and paste it into `Config.GROUP_ID`. Once it's set, the ⚙ panel shows "👥 Join our Roblox group for +10% cash!" (or a ✅ for members). Until then nothing about groups shows up.

## Codes (free marketing)

Post codes on YouTube, TikTok or your group; players type them in ⚙ settings → 🎟️ for a free reward, once each. They live in `Config.CODES`:
```lua
CODES = {
	HATCH = { egg = "golden" },                               -- a free egg
	BRAINROT = { cashSeconds = 120, minCash = 1000 },        -- 2 minutes of their income (at least $1K)
	SPOOKY = { egg = "pumpkin", expires = "2026-11-03" },    -- expires at the end of that day (UTC)
	-- e.g. LUCKY = { luckyMinutes = 10 } for a free Lucky Boost
},
```
Add a new line for each new code (uppercase name), save, and publish. Codes are free rewards, never sold.

## How purchases are handled (for whoever maintains this)
- `src/server/Shop.luau` → `ProcessReceipt`.
- Every `PurchaseId` is saved with the player, so a repeat receipt never grants twice.
- It only tells Roblox "granted" after the player's save succeeds. If saving fails, Roblox retries later.
- If the base is full, the egg waits in a delivery queue (saved) and arrives as soon as a pad frees up, including next time they join.
- Studio-only test hook: set the player attribute `TestGrant` to a product key (e.g. `special_prismatico`) from a server test to grant it without Robux.

## Ideas for later (not built)
- A "Starter Pack" (cash plus a speed level) for new players, as a one-time guaranteed bundle.
- Private servers.
