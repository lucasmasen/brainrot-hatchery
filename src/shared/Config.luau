--!strict
-- Every tunable number in the game. Change these to rebalance; no other file hardcodes them.

local Config = {
	STARTING_CASH = 50,

	-- Bases
	PLOT_COUNT = 8, -- also set Max Players to 8 in Game Settings
	PADS_PER_PLOT = 10,
	BONUS_PADS = 2, -- extra pads at the front of each base, unlocked by the VIP (1) and Bigger Base (2) passes
	FLOOR_PADS = 6, -- pads on the second floor (Base expansion)
	FLOOR_PRICE = 2_000_000, -- cash to build the second floor (kept through rebirths)
	FLOOR_HEIGHT = 18, -- the glass deck sits above the walls and clears the tallest brainrot (~16.7 studs)
	LOCK_DURATION = 30, -- seconds the laser door stays on
	LOCK_COOLDOWN = 30, -- seconds after the laser turns off before you can lock again

	-- Conveyor
	SPAWN_INTERVAL = 2.5, -- seconds between new brainrots on the belt
	BELT_TRAVEL_TIME = 22, -- seconds an egg takes to ride the whole belt

	-- Stealing
	STEAL_HOLD_SECONDS = 1.5,
	CARRY_WALKSPEED = 12, -- carrying slows you down so chases stay fair

	-- Movement (DESIGN.md pillar 4)
	WALK_SPEED = 22, -- Roblox default is 16; we're faster-paced
	DASH_SPEED = 85, -- studs/second during a dash
	DASH_DURATION = 0.18,
	DASH_COOLDOWN = 3,
	DOUBLE_JUMP_POWER = 52,
	SPEED_MAX_LEVEL = 12, -- each speed upgrade adds +1 walk speed
	SPEED_BASE_PRICE = 150,
	SPEED_PRICE_GROWTH = 2.2, -- level N costs BASE * GROWTH^(N-1)

	-- Rebirth: reset your base for a permanent income boost (long-term progression)
	REBIRTH_BASE_PRICE = 250_000, -- cash needed for the first rebirth
	REBIRTH_PRICE_GROWTH = 4, -- each later rebirth needs this many times more
	REBIRTH_INCOME_MULTIPLIER = 1.5, -- income is multiplied by this once per rebirth
	REBIRTH_CONFIRM_SECONDS = 6, -- use the station twice within this time to rebirth (no accidents)

	-- Brainrot Index: finding every brainrot of a rarity pays this many seconds of that whole set's income
	INDEX_SET_BONUS_SECONDS = 60,
	INDEX_SET_MIN_BONUS = 500,

	-- Brainrot Brawl (holograms fight; nobody can lose a brainrot or cash)
	BRAWL_TEAM_SIZE = 3,
	BRAWL_WAIT_SECONDS = 8, -- how long the first player waits for a challenger before a bot team steps in
	BRAWL_COOLDOWN = 30, -- seconds between brawls for each player
	BRAWL_TICK = 0.45, -- seconds between attacks
	BRAWL_MAX_SECONDS = 25, -- a fight that runs this long is decided on remaining health
	-- Fighter stats come from "strength" = log10(income + 1). Tuned by simulation: a player beats a bot
	-- team ~75% of the time, a team one rarity weaker still wins ~17% (upsets), two rarities weaker can't.
	BRAWL_HP_BASE = 90,
	BRAWL_HP_PER_STRENGTH = 18,
	BRAWL_DAMAGE_BASE = 12,
	BRAWL_DAMAGE_PER_STRENGTH = 3,
	BRAWL_DAMAGE_SPREAD = 0.5, -- each hit does 50%..150% of normal damage
	BRAWL_CRIT_CHANCE = 0.2,
	BRAWL_CRIT_MULTIPLIER = 2.5,
	BRAWL_WIN_SECONDS_BOT = 30, -- winning vs a bot pays this many seconds of your income
	BRAWL_WIN_SECONDS_PVP = 60, -- winning vs a player pays more
	BRAWL_MIN_REWARD = 250,
	BRAWL_CONSOLATION = 0.2, -- the loser gets this share of the winner's reward
	BRAWL_TROPHIES_BOT = 1,
	BRAWL_TROPHIES_PVP = 3,
	BRAWL_BOT_HANDICAP = 0.93, -- bot health and damage multiplier, so solo players usually (not always) win

	-- Mega Egg (server-wide): every hatch fills it; when full, everyone who helped gets a prize
	MEGA_EGG_BASE_GOAL = 25,
	MEGA_EGG_GOAL_PER_PLAYER = 10, -- 35 hatches with 1 player, 105 with 8
	MEGA_EGG_CASH_SECONDS = 90, -- each helper gets this many seconds of their income (top helper: triple)
	MEGA_EGG_MIN_CASH = 1000,
	MEGA_EGG_RESPAWN = 20, -- seconds before a new Mega Egg appears

	-- Music: Roblox's licensed APM library (free to use in Roblox games). Swap ids here to change tracks.
	MUSIC = {
		arena = { 1841083941, 1839151320, 1842768069 }, -- "Fun Times", "Positive Plan", "Weekender" (in a loop)
		hype = 1836270224, -- "Hot One", during mini-events
		volume = 0.22,
	},

	-- Base themes: bought once with cash, then switch freely. Kept through rebirths. Colors repaint the base's
	-- walls/trim/floor/sign; `material` (optional) is used for the walls.
	THEMES = {
		{
			id = "candy",
			name = "Candy",
			price = 100_000,
			wall = Color3.fromRGB(255, 150, 210),
			trim = Color3.fromRGB(255, 255, 255),
			floor = Color3.fromRGB(255, 225, 240),
		},
		{
			id = "ice",
			name = "Ice",
			price = 500_000,
			wall = Color3.fromRGB(170, 230, 255),
			trim = Color3.fromRGB(230, 250, 255),
			floor = Color3.fromRGB(210, 240, 255),
			material = "Ice",
		},
		{
			id = "lava",
			name = "Lava",
			price = 2_000_000,
			wall = Color3.fromRGB(120, 30, 20),
			trim = Color3.fromRGB(255, 110, 20),
			floor = Color3.fromRGB(60, 25, 20),
		},
		{
			id = "galaxy",
			name = "Galaxy",
			price = 10_000_000,
			wall = Color3.fromRGB(50, 25, 110),
			trim = Color3.fromRGB(90, 240, 255),
			floor = Color3.fromRGB(30, 20, 60),
		},
		{
			id = "gold",
			name = "Gold",
			price = 50_000_000,
			wall = Color3.fromRGB(255, 200, 60),
			trim = Color3.fromRGB(255, 245, 200),
			floor = Color3.fromRGB(255, 230, 150),
			material = "Foil",
		},
	} :: {
		{
			id: string,
			name: string,
			price: number,
			wall: Color3,
			trim: Color3,
			floor: Color3,
			material: string?,
		}
	},

	-- Codes: players type these in ⚙ settings (not case-sensitive), once each. Rewards can be cash (seconds
	-- of income, at least minCash), an egg, and/or Lucky Boost minutes. `expires` = last day (UTC), optional.
	CODES = {
		HATCH = { egg = "golden" },
		BRAINROT = { cashSeconds = 120, minCash = 1000 },
		SPOOKY = { egg = "pumpkin", expires = "2026-11-03" },
	} :: {
		[string]: { cashSeconds: number?, minCash: number?, egg: string?, luckyMinutes: number?, expires: string? },
	},

	-- Seasons: month/day windows (UTC, every year). The server sets workspace "Season" while one is on.
	SEASONS = {
		halloween = { fromMonth = 10, fromDay = 15, toMonth = 11, toDay = 3 },
	} :: { [string]: { fromMonth: number, fromDay: number, toMonth: number, toDay: number } },

	-- Offline progress: away earnings are a share of income, capped, and only after a real break
	OFFLINE_RATE = 0.5,
	OFFLINE_MAX_SECONDS = 8 * 3600,
	OFFLINE_MIN_SECONDS = 60,

	-- Gadgets (non-violent, DESIGN.md pillar 4)
	BONK_RANGE = 9, -- studs
	BONK_COOLDOWN = 1.2,
	BONK_KNOCKBACK = 55, -- sideways push
	BONK_LIFT = 32, -- upward pop
	BUBBLE_PRICE = 2000,
	BUBBLE_COOLDOWN = 4,
	BUBBLE_SPEED = 32, -- studs/second; slow enough to dodge
	BUBBLE_RANGE = 45,
	BUBBLE_TRAP_SECONDS = 2,
	BANANA_PRICE = 8000,
	BANANA_COOLDOWN = 6,
	BANANA_MAX = 2, -- peels you can have out at once
	BANANA_LIFETIME = 60,
	BANANA_PLACE_RANGE = 18, -- how far from your door you can drop one
	CARRY_TIMEOUT = 60, -- a steal fails if you don't get home in time
	CATCH_DISTANCE = 6, -- the owner gets it back by touching the thief
	STREAK_WINDOW = 60, -- steals within this many seconds of each other build a streak
	REVENGE_SECONDS = 30, -- how long you have to steal back from whoever robbed you (pays x2)
	AUTO_LOCK_SECONDS = 10, -- a base locks itself this long right after it's stolen from

	-- Bot rivals (fill empty bases so there's always something to steal)
	BOT_BASES = 3, -- how many bot bases to keep when there's room
	BOT_START_BRAINROTS = 4,
	BOT_MAX_BRAINROTS = 6,
	BOT_EGG_CHANCE = 0.45, -- share of bot stock that arrives as eggs instead of brainrots
	BOT_INCUBATE_SLOWDOWN = 6, -- eggs in bot bases hatch this many times slower, so there are eggs to steal
	BOT_RESTOCK_SECONDS = 40, -- a bot base gets a new brainrot this often until it's full again
	BOT_LOCK_CHANCE = 0.06, -- chance per 5-second tick that a bot locks its base
	BOT_VALUE_SECONDS = 90, -- bot brainrots cost up to (best player's income x this)
	BOT_MIN_VALUE_CAP = 700, -- ...but never less than this, so new players have targets

	HATCH_REVEAL_SECONDS = 1,
	-- Shiny mutations, rolled at hatch. They multiply income and stay with the brainrot (even when stolen).
	MUTATIONS = {
		{ id = "rainbow", label = "🌈 RAINBOW", chance = 1 / 400, multiplier = 5 },
		{ id = "golden", label = "✨ GOLDEN", chance = 1 / 40, multiplier = 2 },
	} :: { { id: string, label: string, chance: number, multiplier: number } },

	-- Mini-events (rotate every 2-3 minutes)
	EVENT_FIRST_DELAY = 40, -- the first event comes quickly so new players see one
	EVENT_GAP_MIN = 120,
	EVENT_GAP_MAX = 180,
	EVENT_WARNING = 10, -- countdown before an event starts
	EVENT_DURATION = 30,
	FRENZY_SPEED_BONUS = 8,
	DROP_EGGS = 3, -- eggs in an Egg Drop crate
	DROP_TIMEOUT = 30, -- the crate vanishes if nobody grabs it -- the egg wobbles and cracks this long before the brainrot pops out

	-- Robux shop (see MONETIZATION.md). Robux only ever buys GUARANTEED things. productId 0 means "not
	-- set up yet": the shop shows "Coming soon". Lucas creates the products on the Creator Dashboard after
	-- publishing and pastes the ids here. robux is the price to set there (shown in the shop).
	-- Game passes: permanent, guaranteed perks. passId stays 0 ("Coming soon") until Lucas creates them on the
	-- Creator Dashboard (see MONETIZATION.md).
	-- Badges: badgeId stays 0 until Lucas creates them on the Creator Dashboard after publishing.
	BADGES = {
		first_steal = { badgeId = 0, name = "Sneaky!", description = "Steal something from another base." },
		first_exotic = { badgeId = 0, name = "Exotic!", description = "Hatch an Exotic brainrot." },
		first_brawl_win = { badgeId = 0, name = "Brawl Champ", description = "Win a Brainrot Brawl." },
		first_merge = { badgeId = 0, name = "Mad Scientist", description = "Use the Merge Machine." },
		index_set = { badgeId = 0, name = "Collector", description = "Complete a rarity in the Brainrot Index." },
		mega_egg = { badgeId = 0, name = "Mega Helper", description = "Help crack a Mega Egg." },
		rebirth_5 = { badgeId = 0, name = "Reborn x5", description = "Rebirth 5 times." },
	} :: { [string]: { badgeId: number, name: string, description: string } },

	GAME_PASSES = {
		double_cash = { passId = 0, robux = 299, name = "×2 Cash", detail = "Double all your income, forever." },
		vip = {
			passId = 0,
			robux = 149,
			name = "VIP",
			detail = "💎 VIP tag, +10% income and 1 bonus pad in your base.",
		},
		big_base = { passId = 0, robux = 199, name = "Bigger Base", detail = "Unlocks both bonus pads in your base." },
	} :: { [string]: { passId: number, robux: number, name: string, detail: string } },
	VIP_INCOME_BONUS = 1.1,
	GROUP_ID = 0, -- Lucas's Roblox group id (0 = not made yet): members get GROUP_INCOME_BONUS
	GROUP_INCOME_BONUS = 1.1,
	FRIEND_BONUS = 0.1, -- +10% cash per friend in the same server...
	FRIEND_BONUS_MAX = 3, -- ...up to 3 friends (+30%)
	DOUBLE_CASH_MULTIPLIER = 2,

	PRODUCTS = {
		special_prismatico = { productId = 0, robux = 99 },
		special_nebulino = { productId = 0, robux = 149 },
		special_cristallo = { productId = 0, robux = 199 },
		special_fenice = { productId = 0, robux = 249 },
		special_polpetto = { productId = 0, robux = 349 },
		special_arcobaleno = { productId = 0, robux = 499 },
		lucky_boost = { productId = 0, robux = 49 },
	} :: { [string]: { productId: number, robux: number } },
	LUCKY_BOOST_MINUTES = 15, -- eggs hatching in your base roll twice and keep the better result

	SELL_REFUND = 0.5, -- selling gives back half the price
	MAX_PROMPT_DISTANCE = 14, -- server-side reach check for every prompt
	AUTOSAVE_INTERVAL = 90,
	SESSION_LOCK_STALE = 300, -- a lock older than this (its server crashed) can be taken at once; autosave refreshes it
	SESSION_LOAD_TRIES = 6, -- how many times to wait for another server's lock before taking over
	SESSION_LOAD_WAIT = 2, -- seconds between those tries
	DATASTORE_NAME = "BrainrotHatchery_v1", -- separate saves from Brainrot Heist
}

return Config
