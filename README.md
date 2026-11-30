# Wildbloom: Complete Setup and Integration Guide

Wildbloom is a cozy idle collector game for Roblox. Players grow flowers, attract cats and butterflies, curate a personal museum, trade with friends, and progress through daily quests, achievements, and a rebirth system. Everything grows while you are away.

This document covers every step from importing files into Roblox Studio to publishing and beyond.

---

## 1. Project Structure

Every file in the game and where it belongs in the Roblox Studio Explorer:

```
game
├── ServerScriptService/
│   ├── GameInit.server.lua              (Script)   Main initializer, boots all systems
│   ├── PlayerDataManager.server.lua     (Script)   Central data save/load, currency, inventory
│   ├── FlowerGrowthEngine.server.lua    (Script)   Planting, watering, growth, harvest, hybridization
│   ├── CatSpawner.server.lua            (Script)   Cat attraction, friendship, passive bonuses
│   ├── ButterflySpawner.server.lua      (Script)   Butterfly spawning, catch validation
│   ├── MuseumSystem.server.lua          (Script)   Donations, wing progress, visitor tours
│   ├── TradingSystem.server.lua         (Script)   Player-to-player item trading
│   ├── WeatherSystem.server.lua         (Script)   Weather cycle, day/night, seasons
│   ├── DailyQuestSystem.server.lua      (Script)   Daily quests, weekly challenge, streaks
│   ├── AchievementSystem.server.lua     (Script)   50+ achievements, badge service
│   ├── GardenDecorationSystem.server.lua(Script)   Grid placement, collision, decoration CRUD
│   ├── RebirthSystem.server.lua         (Script)   Prestige reset, permanent multipliers
│   ├── TutorialSystem.server.lua        (Script)   12-step guided onboarding
│   └── MonetizationManager.server.lua   (Script)   Game passes, dev products, ProcessReceipt
│
├── ServerStorage/
│   ├── RarityConfig.lua                 (ModuleScript)  Tier colors, weights, glow settings
│   ├── FlowerDatabase.lua              (ModuleScript)  32 flowers, hybrid recipes
│   ├── CatDatabase.lua                 (ModuleScript)  22 cats, friendship levels
│   ├── ButterflyDatabase.lua           (ModuleScript)  22 butterflies, catch difficulty
│   ├── DecorationDatabase.lua          (ModuleScript)  45+ decorations, 9 categories
│   ├── QuestDatabase.lua               (ModuleScript)  Daily/weekly quest pools, streak milestones
│   ├── AchievementDatabase.lua         (ModuleScript)  All achievements, tiers, rewards
│   └── MuseumConfig.lua                (ModuleScript)  Wing layouts, curator dialogue, milestones
│
├── ReplicatedStorage/
│   ├── SharedTypes.lua                 (ModuleScript)  Type defs, constants, event names
│   ├── RemoteSetup.lua                 (ModuleScript)  Creates all RemoteEvents/Functions
│   ├── CollectionBook.lua              (ModuleScript)  Collection tracking, set definitions
│   └── Remotes/                        (Folder)        Auto-created by RemoteSetup at runtime
│
├── StarterPlayer/
│   ├── StarterPlayerScripts/
│   │   ├── GardenUI.client.lua          (LocalScript)  HUD, inventory, collection book
│   │   ├── MuseumUI.client.lua          (LocalScript)  Museum wings, donation, visiting
│   │   ├── TradingUI.client.lua         (LocalScript)  Trade request/offer/confirm
│   │   ├── ShopUI.client.lua            (LocalScript)  Seed shop, cosmetics, game passes
│   │   ├── ButterflyCatchUI.client.lua  (LocalScript)  Catch minigame prompt and feedback
│   │   ├── DailyQuestUI.client.lua      (LocalScript)  Quest panel, streak, weekly
│   │   ├── AchievementUI.client.lua     (LocalScript)  Achievement viewer, unlock popups
│   │   ├── DecorationUI.client.lua      (LocalScript)  Placement mode, grid overlay
│   │   └── TutorialUI.client.lua        (LocalScript)  Spotlight overlay, curator dialogue
│   │
│   └── StarterCharacterScripts/
│       ├── GardenInteraction.client.lua (LocalScript)  Proximity prompts: plant, water, harvest
│       └── MuseumInteraction.client.lua (LocalScript)  Museum walk, display taps, curator chat
│
└── Workspace/
    ├── GardenArea/                      (built manually, see World Building Guide)
    ├── MuseumBuilding/                  (built manually)
    ├── ShopArea/                        (built manually)
    └── SpawnArea/                       (built manually)
```

**Total: 14 server scripts, 8 database modules, 3 shared modules, 9 client scripts, 2 character scripts = 36 files.**

---

## 2. How to Import into Roblox Studio

### File type rules

| File suffix        | Roblox object type | RunContext        |
|--------------------|--------------------|-------------------|
| `.server.lua`      | Script             | Server            |
| `.client.lua`      | LocalScript        | Client            |
| `.lua` (no suffix) | ModuleScript       | Depends on parent |

### Step by step

1. Open Roblox Studio and create a new Baseplate place (or an empty place).
2. In the Explorer panel, expand `game`.

**ServerScriptService (14 Scripts)**

3. Right-click `ServerScriptService` > Insert Object > Script.
4. Rename it to `GameInit` (Studio adds the Script type automatically).
5. Open the script editor and paste the full contents of `GameInit.server.lua`.
6. Repeat for every `.server.lua` file. Each one becomes a Script inside ServerScriptService.

**ServerStorage (8 ModuleScripts)**

7. Right-click `ServerStorage` > Insert Object > ModuleScript.
8. Rename it to `RarityConfig`.
9. Paste the contents of `RarityConfig.lua`.
10. Repeat for all 8 `.lua` files in ServerStorage. Each is a ModuleScript.

**ReplicatedStorage (3 ModuleScripts + 1 Folder)**

11. Right-click `ReplicatedStorage` > Insert Object > ModuleScript.
12. Rename to `SharedTypes`, paste contents. Repeat for `RemoteSetup` and `CollectionBook`.
13. Right-click `ReplicatedStorage` > Insert Object > Folder. Rename it `Remotes`. (RemoteSetup will populate it at runtime, but the folder should exist.)

**StarterPlayerScripts (9 LocalScripts)**

14. In Explorer, expand `StarterPlayer` > `StarterPlayerScripts`.
15. Right-click > Insert Object > LocalScript.
16. Rename to `GardenUI`, paste contents of `GardenUI.client.lua`.
17. Repeat for all 9 `.client.lua` files in StarterPlayerScripts.

**StarterCharacterScripts (2 LocalScripts)**

18. Expand `StarterPlayer` > `StarterCharacterScripts`.
19. Insert a LocalScript for `GardenInteraction`, paste contents.
20. Insert a LocalScript for `MuseumInteraction`, paste contents.

**Done.** All 36 files are now in place. Save the place file (Ctrl+S / Cmd+S).

---

## 3. First Run Setup

After importing all files:

1. **Click Play** (F5) to run the game in Studio test mode.
2. **Check the Output window** (View > Output if not visible). You should see initialization messages from GameInit:
   ```
   [Wildbloom] PlayerDataManager initialized
   [Wildbloom] RemoteSetup complete: XX remotes created
   [Wildbloom] WeatherSystem initialized
   [Wildbloom] FlowerGrowthEngine initialized
   ...
   [Wildbloom] All systems ready
   ```
3. **Verify Remotes folder**: In Explorer, expand `ReplicatedStorage > Remotes`. You should see sub-folders or events grouped by system (Garden, Cats, Butterflies, Museum, Trading, Quests, Achievements, Decorations, Shop, Rebirth, Tutorial, Weather, General).
4. **Check for errors**: Any red text in Output means a script failed to load. Common causes:
   - A file is in the wrong container (Script in StarterPlayerScripts instead of LocalScript).
   - A ModuleScript has a typo in its name that another script references via WaitForChild.
   - The Remotes folder was not created manually in ReplicatedStorage.

If everything initializes without errors, the codebase is working. You still need to build the world (Section 5) before gameplay is functional.

---

## 4. Game Passes and Developer Products

Create these in the [Roblox Creator Dashboard](https://create.roblox.com) under your game's Monetization tab.

### Game Passes

| Name              | Suggested Price | Placeholder ID | What It Does                                            |
|-------------------|-----------------|----------------|---------------------------------------------------------|
| Expanded Garden   | R$299           | `0001`         | Doubles garden plot count from 12 to 24                 |
| Auto Harvest      | R$199           | `0002`         | Automatically harvests flowers when they reach full bloom|
| Extra Cat Slots   | R$149           | `0003`         | Increases max cats from 5 to 10                         |
| Museum Expansion  | R$249           | `0004`         | Adds bonus display cases in each museum wing            |
| VIP Bundle        | R$699           | `0005`         | All passes above + 2x daily quest rewards               |
| Double Luck       | R$399           | `0006`         | 2x chance for Rare+ flowers, cats, and butterflies      |

### Developer Products (Consumables)

| Name              | Suggested Price | Placeholder ID | What It Does                                            |
|-------------------|-----------------|----------------|---------------------------------------------------------|
| Small Seed Pack   | R$49            | `0101`         | 5 random Uncommon+ seeds                                |
| Large Seed Pack   | R$99            | `0102`         | 12 random Rare+ seeds                                   |
| Cosmetic Bundle   | R$149           | `0103`         | 3 random cosmetic decorations                           |
| Museum Theme      | R$199           | `0104`         | Unlocks a themed decoration set for museum walls/floors  |
| 50 Dewdrops       | R$49            | `0105`         | 50 premium currency                                     |
| 200 Dewdrops      | R$149           | `0106`         | 200 premium currency (best mid-tier value)              |
| 500 Dewdrops      | R$299           | `0107`         | 500 premium currency (best bulk value)                  |

### Replacing Placeholder IDs

After creating each pass/product in the Creator Dashboard, Roblox assigns a real numeric ID. Open `MonetizationManager.server.lua` and find the `GAMEPASS_IDS` and `DEVPRODUCT_IDS` tables near the top. Replace each placeholder with the real ID:

```lua
local GAMEPASS_IDS = {
    ExpandedGarden = 123456789,   -- was 0001
    AutoHarvest    = 123456790,   -- was 0002
    -- etc.
}
```

---

## 5. World Building Guide

The scripts handle logic, but you need to build the physical world in Roblox Studio's workspace.

### Garden Area

Create a folder in Workspace called `GardenArea`.

**Player plots:**
- Each player gets their own garden plot instance. For the template, create a Part (or Model) named `GardenPlotTemplate` inside ServerStorage.
- Size: 40x1x40 studs (a flat platform). Use a pastel green material (SmoothPlastic, Color3.fromRGB(200, 230, 180)).
- Inside the template, create child Parts named `Slot_1`, `Slot_2`, ..., `Slot_12` (or `Slot_24` for expanded). Each slot is a small 3x0.2x3 stud Part where a flower can be planted. Arrange them in a grid pattern (3 columns, 4 rows with spacing).
- The FlowerGrowthEngine clones this template per player on join and positions it.

**Plot grid naming convention:**
- Slots must be named `Slot_N` where N is an integer starting from 1.
- The script finds all children matching the pattern `Slot_%d+` inside the plot model.

### Shop Area

- Create a folder `ShopArea` in Workspace.
- Place an NPC model (any humanoid rig). Name it `ShopNPC`.
- Add a ProximityPrompt as a child of the NPC's HumanoidRootPart:
  - ActionText: "Shop"
  - ObjectText: "Seed Shop"
  - MaxActivationDistance: 10
  - HoldDuration: 0.3

### Museum Building

Create a folder `MuseumBuilding` in Workspace.

**Wing rooms:**
- Create 4 rooms (or sections of one building). Name them exactly:
  - `BotanicalHall`
  - `CatLounge`
  - `ButterflyConservatory`
  - `SeasonalGallery`

**Display slots in each wing:**
- Inside each wing folder, place Parts named `Display_1`, `Display_2`, etc.
- These are pedestals (small raised platforms, 2x1x2 studs) or glass cases (transparent Parts).
- BotanicalHall: needs at least 32 displays (one per flower species), grouped by biome using sub-folders: `Meadow`, `Forest`, `Tropical`, `Desert`, `Arctic`, `Enchanted`.
- CatLounge: needs at least 22 displays (one per cat species).
- ButterflyConservatory: needs at least 22 displays (one per butterfly species).
- SeasonalGallery: needs 8 displays for rotating seasonal items.

**Curator NPC:**
- Place a humanoid NPC model inside MuseumBuilding, name it `CuratorNPC`.
- Add a ProximityPrompt on its HumanoidRootPart (ActionText: "Talk", ObjectText: "Curator Bloom").

### Common/Spawn Area

- Set the SpawnLocation part where players first appear.
- This area should have clear paths to the Garden, Shop, and Museum.
- Consider adding signposts or arrows for new players.

### Lighting Settings (Cozy Pastel Feel)

In the Explorer, select `Lighting` and set these properties:

| Property          | Value                        |
|-------------------|------------------------------|
| Technology        | Future                       |
| Ambient           | RGB(180, 170, 160)           |
| OutdoorAmbient    | RGB(200, 195, 185)           |
| Brightness        | 1.5                          |
| ColorShift_Bottom | RGB(240, 220, 200)           |
| ColorShift_Top    | RGB(255, 245, 235)           |
| ClockTime         | 14 (2 PM, warm afternoon)    |
| GeographicLatitude| 30                           |

### Atmosphere Settings

Insert an `Atmosphere` object inside `Lighting`:

| Property | Value                  |
|----------|------------------------|
| Density  | 0.3                    |
| Offset   | 0.5                    |
| Color    | RGB(245, 235, 225)     |
| Decay    | RGB(220, 210, 200)     |
| Glare    | 0.1                    |
| Haze     | 1.5                    |

This creates a soft, warm haze that makes the world feel gentle and inviting.

### Skybox

Insert a `Sky` object inside `Lighting`. Search the Toolbox for "pastel skybox" or "sunset skybox" and apply a soft sky texture. Avoid harsh blue skies; aim for pink/peach/lavender gradients.

---

## 6. Recommended Free Assets

Search these terms in the Roblox Toolbox (View > Toolbox) and Creator Marketplace:

### Models

| Search Term                     | What You Need It For               |
|---------------------------------|------------------------------------|
| "low poly flowers"              | Flower models for garden plots     |
| "low poly flower pack"          | Variety pack with multiple species |
| "cat model roblox"              | Cat character models               |
| "cute cat pet"                  | Smaller pet-style cat models       |
| "butterfly model"               | Butterfly for catching mechanic    |
| "moth model roblox"             | Luna moth, atlas moth variants     |
| "garden fence"                  | Decoration: fences                 |
| "garden bench"                  | Decoration: seating                |
| "stone path"                    | Decoration: paths                  |
| "garden lantern"                | Decoration: lighting               |
| "fountain model"                | Decoration: water features         |
| "garden gnome"                  | Decoration: statues                |
| "flower pot planter"            | Decoration: planters               |
| "garden arch trellis"           | Decoration: arches                 |
| "museum building"               | Museum exterior/interior template  |
| "display pedestal"              | Museum display stands              |
| "glass display case"            | Butterfly conservatory cases       |
| "NPC rig R15"                   | Shop NPC and Curator NPC           |

### Audio

| Search Term                     | What You Need It For               |
|---------------------------------|------------------------------------|
| "water splash sound"            | Watering plants                    |
| "sparkle chime"                 | Harvesting, achievements, rarity   |
| "pop sound effect"              | Planting seeds                     |
| "cat meow cute"                 | Cat arrival notification           |
| "butterfly flutter wings"       | Butterfly spawn audio cue          |
| "cash register cha ching"       | Selling flowers                    |
| "lo-fi ambient music"           | Background music                   |
| "cozy piano music"              | Background music (alternative)     |
| "gentle rain ambience"          | Weather: rain                      |
| "wind blowing soft"             | Weather: wind                      |

### Plugins (for building the world faster)

| Plugin Name              | Purpose                                     |
|--------------------------|---------------------------------------------|
| Studio Build Suite       | Alignment, resize, distribute tools         |
| Terrain Editor (built in)| Sculpt grass, water, paths                  |
| Moon Animator            | Animate Curator NPC if you want idle anims  |
| Tag Editor               | Tag parts for CollectionService lookups     |
| Reclass                  | Quickly convert object types                |

---

## 7. Testing Checklist

Run through every item before publishing. Use two Studio test instances (Server + Client) for multiplayer features.

### Core Garden Loop
- [ ] Plant a seed in an empty slot
- [ ] Watch it progress through all 5 growth stages (Seed, Sprout, Budding, Blooming, Harvestable)
- [ ] Water a growing plant and confirm growth time decreases
- [ ] Harvest a full-grown flower and receive Petals currency
- [ ] Sell flowers at the shop
- [ ] Confirm sell price applies rebirth multiplier (if rebirthed)
- [ ] Plant two compatible flowers in adjacent slots and verify hybridization chance triggers

### Offline / AFK Progression
- [ ] Plant seeds, note os.time(), stop the test, wait 60 seconds, rejoin
- [ ] Confirm flowers advanced by the correct amount of real time
- [ ] Confirm cat bonuses applied during offline period (extra seeds, etc.)

### Cats
- [ ] Plant flowers that attract a specific cat (check CatDatabase)
- [ ] Confirm cat spawns after a reasonable delay
- [ ] Interact with cat to increase friendship
- [ ] Confirm cat provides passive bonus (visible in garden stats)

### Butterflies
- [ ] Plant the right flower combination to attract a butterfly
- [ ] Confirm butterfly spawns with visual indicator
- [ ] Approach butterfly and get catch prompt
- [ ] Successfully catch within the time window
- [ ] Fail to catch (let timer expire) and confirm "got away" feedback
- [ ] Verify caught butterfly appears in inventory

### Museum
- [ ] Enter the museum
- [ ] See empty display slots in each wing
- [ ] Donate a flower to Botanical Hall
- [ ] Confirm flower appears on the display and slot shows "filled"
- [ ] Confirm Curator NPC reacts with dialogue
- [ ] Check wing completion percentage updates
- [ ] Donate enough items to trigger a 25% milestone reward

### Museum Visiting (requires 2 test clients)
- [ ] Player A invites Player B to their museum
- [ ] Player B sees "Visiting [A]'s Museum" header
- [ ] Player B cannot donate (buttons hidden)
- [ ] Player A receives "visitor received" achievement progress

### Trading (requires 2 test clients)
- [ ] Player A sends trade request to Player B
- [ ] Player B receives popup and accepts
- [ ] Both players add items to their trade offers
- [ ] Both confirm
- [ ] Items swap correctly
- [ ] Quest progress fires for both players

### Daily Quests
- [ ] On first join, 3 daily quests appear
- [ ] Progress updates in real time as you complete actions
- [ ] Completed quest shows "Claim" button
- [ ] Claiming grants rewards (currency, items)
- [ ] Weekly challenge tracks separately
- [ ] Quests refresh at UTC midnight (simulate by changing system clock or using debug command)

### Achievements
- [ ] "First Seed" achievement unlocks after planting
- [ ] Popup slides in with title and reward
- [ ] Achievement UI shows unlocked with progress
- [ ] Hidden achievements show "???" before unlock
- [ ] Tiered achievements (Bronze/Silver/Gold) track progress bar

### Decorations
- [ ] Open decoration placement mode
- [ ] Place a decoration on the garden grid
- [ ] Rotate with rotate button
- [ ] Move an existing decoration
- [ ] Remove a decoration (returns to inventory)
- [ ] Confirm collision detection (cannot overlap)
- [ ] Confirm decoration limit is enforced (15 default, 30 with pass)
- [ ] Other players see your decorations when visiting

### Rebirth
- [ ] Reach garden level 50 (use debug command for testing)
- [ ] Rebirth option appears
- [ ] Confirmation dialog lists what resets vs what stays
- [ ] After rebirth: Petals reset, garden cleared, level back to 1
- [ ] After rebirth: museum, collection, cats, achievements all preserved
- [ ] Multipliers applied (growth speed +10%, luck +5%, sell price +15%)
- [ ] Rebirth tier title updates

### Tutorial (new player experience)
- [ ] On first join, tutorial overlay appears
- [ ] Curator NPC dialogue displays at each step
- [ ] Spotlight highlights the correct UI/world element
- [ ] Completing each action advances to next step
- [ ] Skip button appears after step 3
- [ ] Tutorial completion rewards granted (500 Petals, seeds, Tabby cat)
- [ ] Tutorial does not replay on subsequent joins

### Game Passes (use Studio test mode)
- [ ] Game pass prompts display correct price
- [ ] Purchasing a pass grants the benefit immediately
- [ ] Pass benefits persist across sessions

### Data Persistence
- [ ] Play for a few minutes, accumulate some progress
- [ ] Leave the game (stop test)
- [ ] Rejoin and confirm all data loaded: inventory, currency, garden state, museum, quests, achievements

### Mobile
- [ ] Test on a phone (or use the Device Emulator in Studio: View > Device)
- [ ] All buttons are tappable (minimum 44px touch targets)
- [ ] Panels do not overflow the screen
- [ ] Proximity prompts work at reasonable distance
- [ ] Butterfly catch mechanic works with taps

### Weather
- [ ] Weather changes after 10 to 15 minutes
- [ ] Weather type displayed in HUD updates
- [ ] Rain/fog/snow visual effects visible
- [ ] Weather-conditional flowers only bloom in correct weather
- [ ] Weather-conditional butterflies only spawn in correct weather

---

## 8. Debug Commands

For testing, add an admin command bar. Create a Script in ServerScriptService called `DebugCommands.server.lua`. It should listen to player chat messages and only respond if the player's UserId is in an admin list.

**Suggested commands:**

| Command                      | Effect                                           |
|------------------------------|--------------------------------------------------|
| `/setlevel 50`               | Sets garden level to 50 (to test rebirth)        |
| `/addpetals 10000`           | Adds 10,000 Petals                               |
| `/adddewdrops 100`           | Adds 100 Dewdrops                                |
| `/spawncat tabby`            | Forces a specific cat to spawn by ID             |
| `/spawnbutterfly monarch`    | Forces a specific butterfly to spawn by ID       |
| `/setweather rain`           | Changes weather immediately                      |
| `/settime night`             | Sets time of day to night                        |
| `/skipgrowth`                | Instantly matures all planted flowers             |
| `/resetdata`                 | Wipes all player data for a fresh start          |
| `/completetutorial`          | Marks tutorial as complete                       |
| `/unlockall`                 | Unlocks all achievements (for testing display)   |
| `/fillmuseum`                | Fills all museum slots (for testing completion)  |
| `/setrebirth 5`              | Sets rebirth count to 5                          |

**Important:** Remove or disable DebugCommands.server.lua before publishing to production. Or gate it behind a hardcoded admin UserId list that includes only your account.

Example admin check:
```lua
local ADMIN_IDS = {
    123456789,  -- Replace with your UserId
}

local function isAdmin(player)
    for _, id in ipairs(ADMIN_IDS) do
        if player.UserId == id then
            return true
        end
    end
    return false
end
```

---

## 9. Post-Launch Update Roadmap

### Week 1 to 2: Stability and Feedback
- Monitor error logs and fix critical bugs
- Read player feedback (Roblox game comments, Discord)
- Balance economy: adjust flower sell prices and growth times if players progress too fast or too slow
- Hotfix any exploit vectors (trade duplication, data manipulation)

### Week 2: "Moonlight Update"
- 3 new night-blooming flowers: Moonpetal (Rare), Stargazer Lily (Epic), Midnight Orchid (Legendary, blooms only during night + clear weather)
- 2 new cats: Moonbeam (Rare, attracted by night flowers, gives luck bonus), Shadow Paws (Epic, only appears at night)
- 5 new night-themed decorations: Moon Lantern, Firefly Jar, Glowing Mushrooms, Star Path Stones, Crescent Bench
- New museum seasonal gallery items for the Moonlight collection

### Week 4: "Friendship Festival" Event
- Friend visit bonuses: visiting a friend's garden gives both players a 15-minute luck boost
- Collaborative planting: friends can water each other's flowers for bonus growth
- Gifting system: send one flower or decoration per day to a friend
- Event-exclusive items: Friendship Flower (limited, retires after event), Heart Cat (limited), Best Friends Badge decoration
- Event duration: 10 days

### Month 2: "Butterfly Conservatory Expansion"
- 10 new butterfly species (bringing total to 32)
- New weather type: Thunderstorm (rare, enables exclusive butterfly spawns)
- Butterfly Conservatory wing decorations: hanging plants, glass ceiling panels, water misters
- Butterfly net cosmetics: Crystal Net (Dewdrops shop), Flower Net (achievement reward)
- New weekly challenge type focused on butterfly catching

### Month 3: "Winter Bloom" Seasonal Event
- Snow garden biome: temporary snow overlay on all gardens during event
- 5 limited winter flowers: Frost Rose, Ice Tulip, Snowdrop Lily, Glacier Orchid, Aurora Bloom (Mythic)
- 2 limited creatures: Snowflake Cat (Legendary), Frost Wing butterfly (Legendary)
- Seasonal Gallery items: Ice Sculpture, Snow Lantern, Crystal Wreath (all retire permanently when event ends)
- Winter decorations: Snowman, Ice Bench, Frozen Fountain, Pine Tree, Hot Cocoa Stand
- Cozy winter ambient music swap
- Event duration: 3 weeks

---

## 10. System Architecture Diagram

```
                        ┌─────────────────────────┐
                        │    PlayerDataManager     │
                        │  (Central Data Store)    │
                        │                          │
                        │  inventory, currency,    │
                        │  garden, museum, quests, │
                        │  achievements, rebirth,  │
                        │  decorations, tutorial   │
                        └────────────┬────────────┘
                                     │
              ┌──────────────────────┼──────────────────────┐
              │                      │                      │
              v                      v                      v
   ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
   │ FlowerGrowthEngine│  │   CatSpawner     │  │ ButterflySpawner │
   │                  │  │                  │  │                  │
   │ plant, water,    │  │ attraction,      │  │ spawn, catch     │
   │ grow, harvest,   │  │ friendship,      │  │ validation,      │
   │ hybridize        │  │ passive bonuses  │  │ inventory add    │
   └───────┬──────────┘  └───────┬──────────┘  └───────┬──────────┘
           │                     │                      │
           │   On harvest/plant/water/catch/befriend:    │
           │                     │                      │
           v                     v                      v
   ┌──────────────────────────────────────────────────────────────┐
   │                     Event Bus (_G globals)                   │
   │                                                              │
   │  _G.QuestProgress(player, actionType, amount, params)        │
   │  _G.AchievementCheck.Increment(player, stat, amount)         │
   │  _G.TutorialAction(player, actionName)                       │
   │  _G.PlayerData.AddCurrency(player, type, amount)             │
   │  _G.GetRebirthMultipliers(player)                            │
   │  _G.GetWeather() / _G.GetTimeOfDay() / _G.GetSeason()       │
   └──────────────────────────────────────────────────────────────┘
           │                     │                      │
           v                     v                      v
   ┌────────────────┐  ┌────────────────┐  ┌────────────────────┐
   │ DailyQuestSystem│  │AchievementSystem│  │  TutorialSystem   │
   │                │  │                │  │                    │
   │ track progress,│  │ check criteria,│  │ advance steps,     │
   │ refresh daily, │  │ unlock badges, │  │ grant rewards      │
   │ streak rewards │  │ tiered progress│  │                    │
   └────────────────┘  └────────────────┘  └────────────────────┘

   ┌────────────────┐  ┌────────────────┐  ┌────────────────────┐
   │  MuseumSystem  │  │ TradingSystem  │  │  WeatherSystem     │
   │                │  │                │  │                    │
   │ donate, wings, │  │ request, offer,│  │ cycle weather,     │
   │ visitors, NPC  │  │ validate, swap │  │ day/night, season  │
   └────────────────┘  └────────────────┘  └────────────────────┘

   ┌────────────────┐  ┌────────────────┐  ┌────────────────────┐
   │ DecorationSys  │  │ RebirthSystem  │  │MonetizationManager │
   │                │  │                │  │                    │
   │ grid place,    │  │ reset/preserve,│  │ game passes,       │
   │ collision,     │  │ multipliers,   │  │ dev products,      │
   │ move, rotate   │  │ tier titles    │  │ ProcessReceipt     │
   └────────────────┘  └────────────────┘  └────────────────────┘
```

### Event Chain Example: Player Harvests a Flower

```
Player clicks "Harvest" proximity prompt
        │
        v
GardenInteraction.client.lua fires HarvestFlower RemoteEvent
        │
        v
FlowerGrowthEngine.server.lua validates and processes harvest
        │
        ├──> PlayerData.AddCurrency(player, "Petals", sellPrice * rebirthMultiplier)
        │
        ├──> PlayerData.AddItem(player, "flowers", flowerData)
        │
        ├──> CollectionBook: check if first discovery of this species
        │       └──> if new: update discoveredFlowers, fire client notification
        │
        ├──> _G.QuestProgress(player, "HarvestFlowers", 1, {rarity = "Rare"})
        │       └──> DailyQuestSystem checks all active quests for matching type
        │               └──> if quest completed: fire QuestCompleted to client
        │
        ├──> _G.AchievementCheck.Increment(player, "flowersHarvested", 1)
        │       └──> AchievementSystem checks all harvest achievements
        │               └──> if threshold met: unlock, fire popup, grant reward
        │
        ├──> _G.TutorialAction(player, "harvest")
        │       └──> TutorialSystem checks if current step is "harvest flower"
        │               └──> if match: advance to next step, fire TutorialStep to client
        │
        └──> Fire GardenUpdate to client (remove flower from plot visually)
```

This chain is why every system must be initialized before players join, and why GameInit boots them in a specific order.

---

## Quick Reference: Global Functions

These `_G` functions are set by their owning systems and called by other systems. They are the integration glue.

| Function                                           | Set By              | Called By                        |
|----------------------------------------------------|---------------------|----------------------------------|
| `_G.PlayerData.GetData(player)`                    | PlayerDataManager   | All systems                      |
| `_G.PlayerData.AddCurrency(player, type, amount)`  | PlayerDataManager   | FlowerEngine, Quests, Achievements|
| `_G.PlayerData.AddItem(player, category, item)`    | PlayerDataManager   | FlowerEngine, Cats, Butterflies  |
| `_G.QuestProgress(player, actionType, amt, params)`| DailyQuestSystem    | FlowerEngine, Cats, Butterflies, Museum, Trading |
| `_G.AchievementCheck.Increment(player, stat, amt)` | AchievementSystem   | FlowerEngine, Cats, Butterflies, Museum, Trading |
| `_G.AchievementCheck.Event(player, stat)`          | AchievementSystem   | Museum (wing complete), Rebirth  |
| `_G.TutorialAction(player, actionName)`            | TutorialSystem      | FlowerEngine, Museum, Shop       |
| `_G.GetRebirthMultipliers(player)`                 | RebirthSystem       | FlowerEngine (growth, luck, sell)|
| `_G.GetWeather()`                                  | WeatherSystem       | FlowerEngine, ButterflySpawner   |
| `_G.GetTimeOfDay()`                                | WeatherSystem       | FlowerEngine, CatSpawner         |
| `_G.GetSeason()`                                   | WeatherSystem       | ButterflySpawner, Seasonal items |

---

## Final Notes

- **Publish as Private first.** Test with friends before going public.
- **Enable Studio API access** in Game Settings > Security if you need DataStore testing in Studio.
- **Back up your place file** before making major changes.
- **Join the Roblox Developer Forum** (devforum.roblox.com) for community help.
- **Monitor your Creator Dashboard** analytics daily for the first two weeks after launch.

Good luck with Wildbloom. Build the garden, fill the museum, ship the game.
