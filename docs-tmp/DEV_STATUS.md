# CatBloom Development Status

Last updated: December 2, 2026, 5:35 PM Mountain. Replaces the 1:05 PM version. The build-by-build detail, the rules for unattended runs and the ordered queue live in `claude/BUILD QUEUE`; this doc is the picture of where the game stands.

## Where things stand

The game is published to Roblox as a private place named CatBloom (place ID 111785839291620, universe ID 10780313440). **Version 82 is what players see**, published at 8:16 AM on December 2. **The place is saved at version 111**, which also holds the 5:19 PM fixes James asked for from his desk (music that no longer stops, decorations placed anywhere on the lot at a proper size), and the day change cues, the companion's bed, the butterfly minigame, the six items James asked for at 9:00 AM (juice, rarity shaped sprouts, streaks and finds, server boosts, the companion's wardrobe, and the goal pill, hybrid hunches, titles and wing rewards), the 9:58 batch (land sold a square at a time, the seed return withdrawn, juice second pass, the journal, the seed shop, the guest book), and the 12:19 monetization shape (Dewdrops on Grow a Garden's curve with everything scaled by four, an Exchange tab, free cat helpers with Bountiful Harvest as the pass, cat slots one at a time). None of that is published yet. **Two fixes in it matter for the live version**: the seed shop in 82 lists all 32 flowers including Mythics, and the land sign in 82 cannot be pulled from inside a garden. Saving in Studio does not publish; publishing is James's call from File, Publish to Roblox.

Code lives on GitHub in `SirSizzly/CatBloom` (capital C; `raw.githubusercontent.com` does not follow the redirect from the old lowercase name), branch `dec1-bible-alignment`, last commit `3e62fa2` (another session's `fbf547a`, the icon and thumbnail render rig, is in the history too). `main` has not been updated. Every script in Studio matches the branch.

The hourly unattended build task is switched off (disabled, not deleted) after two sessions collided on the same branch and Studio at 5:43 AM on December 2.

Saves are safe across all of it: the DataStore is still `WildbloomPlayerData_v1`, and the fields added since version 82 (`journal.pages`, `companionWear`, `titles`, `hybridHints`, `garden.plotsBought`, `home.guestBook`, `guestSignings`, `catTeam.extraSlots`, and `x`/`z`/`rotation` on each placed decoration) are created on first touch, and `garden.landRows` is kept and read as four squares a row.

## Complete and tested in game

Everything here has been run in a Studio playtest against a real save unless marked otherwise.

**Core loop**
- 32 flowers plant, grow in real time including offline, show their mesh and harvest. Celestine and Voidbloom refuse with a reason until their conditions are met.
- Growth time scales by rarity: Common 2 to 5 minutes, Uncommon 10 to 20, Rare 1 to 3 hours, Epic 6 to 12, Legendary 1 to 2 days, Mythic 3 days. The harvest itself is instant.
- Sprouts and buds say their rarity by shape: two, three or four leaves, sepals from Rare, a lit tip from Legendary, a faint glow in the rarity colour. No silhouette of the flower to come, by James's rule.
- Hybridization by adjacency (Petalune next to Dewdrop gives Starwisp). The first time a discovery completes both parents of a hybrid you have not grown, a notice names the pair.
- A harvest does not return its seed, by hand or offline (withdrawn at 9:58 on December 2; it made unattended gardens run for ever). Seeds come from the shop, the cart, finds in the dirt and the cats' seed bonus.
- Land is bought a square at a time in slot order, at a quarter of the old row price ramped across the row; 32 squares without the pass, 40 with it (the pass sells room, not squares).
- The seed shop sells Common and Uncommon seeds, one or five at a time. Rare is the cart's; above that is hybrid only.
- Harvesting pops the Petal count, lifts a ghost of the flower off the plot, bursts petals and chimes. Watering sparkles with a soft pour. Planting turns a little earth. A ready plot carries a breathing beacon visible across the garden. A level up sends a ring of gold up around the player.
- Harvest streaks: harvests within six seconds chain, 3 percent more per link, capped at ten, in a pill under the Petal count.
- Finds in the dirt: 6 percent of harvests (plus half your cat luck) turn up Petals, a seed, a lost cat toy worth 2 Dewdrops, or a journal page. Twelve pages, read in the Journal tab of the Book: the previous gardener's story, which is also the museum's and the fairy's.
- Rarity pays: Petals per hour rises Common 332 to Mythic 1,778 with no inversions inside a tier. Seed prices exist for all 32 flowers.
- Watering needs water: a can of six pours, refilled at the garden well.
- Land: 40 plots per lot, 8 to start, rows bought with Petals.
- Saving with session locking. Data persists across sessions.

**Cats**
- 22 species, attracted by flowers, befriended by petting. Seven bonus types, capped per total.
- Teams of five chosen in More then My cats. Only team cats give bonuses.
- Companion cat trots at your heel everywhere, and sleeps in the bed by the fire while you are home. It comes back out on join, including for a player already in the server when the script started (fixed December 2).
- The companion's wardrobe: nine pieces for Dewdrops (collars, bandana, garland, bow, beanie, hat, crowns) and six earned at museum wing milestones (apron, lens, paw bandana, cat ears, hairpin, butterfly wings), worn on the model so everyone sees them. Put on at the bed: tap it and a dress-up card opens with Head, Neck and Back rows and a Change cat button. Wing rewards already earned count as owned on join.
- Petting floats real hearts, gold when the cat decides to stay, and on a cat that already lives here too. An ordinary visitor arrives on a silent puff; the passing cat keeps its meow.
- Cats pick the garden while you are away. Rarer cats pick faster and luckier. Nothing is ever sold on the player's behalf; picked flowers go in the bag.
- The fairy replants behind the cats out of seeds in the bag, square by square, with a standing order per square.
- Pet naming: a pencil on every My cats row, local `NameScreen` then Roblox's filter failing closed. Server path proved; UI not yet looked at on screen.
- Cat comforts: six pieces of cat furniture in the shop that garden cats actually use.

**Butterflies**
- 22 species, spawn by flower combo and weather. A butterfly lands on a grown flower (or the grass) and waits.
- Catching is a minigame: ready the net, a ring closes on the butterfly, tap in the gold band. Band from `catchDifficulty` widened by cat luck; 1 to 3 clean swings by rarity with flits between; a miss gives one more go, a second miss and it leaves. Server runs the clock and judges every tap. Sparkles in the wing colour, a rising chime, the catch shown in a jar.
- Ambient decorative butterflies too.

**Museum**
- Rotunda, four halls, four arched galleries, 103 cases. Fills itself on discovery. Every case has a plaque and a click-to-read card.
- Wing milestones pay Petals and Dewdrops as before, and now also a title and, for six of them, a piece the companion wears.

**Titles and goals**
- Titles: the `title` fields on achievements and wing milestones are handed out, shown in gold over the player's head, picked under More, Titles (earned ones bright, locked ones listed with where they come from). Backfilled on join from what a player already earned.
- Goal pill in the bottom left: the nearest thing worth doing (a hybrid you can try, the next wing milestone, the trophy closest to unlocking, the next level) with a progress line. Tap to cycle, x to tuck away.

**Monetization (built, no product IDs yet)**
- Dewdrops: packs of 100, 250, 1,000 and 5,000 for 49, 99, 325 and 895 Robux, Grow a Garden's curve. Every Dewdrop reward and price in the game is on that scale (multiplied by four on December 2).
- Dewdrops buy cosmetics (wardrobe 60 to 240, four decorations) and, through the Exchange tab, a seed pouch (40), a Rare seed (150) and Petals in three sizes (50 for 1,000 up to 750 for 20,000). Never land, cats or Mythics.
- Passes: Expanded Garden (room past 32 squares), Bountiful Harvest (25 percent more per harvest, cat helpers twice as fast; replaces Auto Harvest), Museum Expansion, Double Luck, VIP Bundle. Cat slots six to ten are sold one at a time at 99 to 499 Robux instead of a pass.
- The cats on the team pick ready flowers while you play, for free, at their overnight rates, after a three minute grace. The fairy sows again behind them.

**Server boosts (built, no product IDs yet)**
- Five boosts one player buys for everyone in the server, 15 minutes each, extending rather than stacking: Golden Hour (x2 Petals), Sunshower (x2 growth), Cat Parade (x3 cat visits), Butterfly Bloom (x3 butterflies), Rainbow Rain (x2 hybrid odds). Banner names the buyer, countdown badges in the top row, a Boosts tab in the shop. Products 0108 to 0112 behind `isRealId`; admin `Boost <key>` lights one for testing. All five effects proved live.

**Homes**
- Cottage door on each lot leads into the home. Museum door inside the living room.
- Four levels paid in Petals (free, 15,000, 60,000, 200,000) giving 8, 20, 28 and 40 trophy spots, and growing the cottage on the lot: a second storey, a turret, a conservatory and weathervane. Seen at level 4.
- A trophy per achievement: all 57 carry a token drawing one of 25 unique scenes.
- The companion's bed beside the sofa, which is also the wardrobe.
- A guest book on a lectern by the garden door. Guests sign once a day for 25 Petals; the owner reads the names, hears about a signing, and sees it on the welcome back card.
- Anyone can walk into anyone's home. Museums are invite only.

**Retention layer (all December 2)**
- Welcome back card after ten minutes or more away.
- Seven day gift calendar. Missing a day collects nothing and wipes nothing.
- Daily wildflower patch inside the gate, one species dealt from the day number.
- A daily passing cat in every garden, and the same cat out on the street as one shared body.
- Juniper the travelling merchant, two six hour rounds a day. Purchase proved up to the charge only.
- Day change cues: a bell when Juniper pulls up, a meow when the day's cat walks in, a rustle when the patch is gathered. In the place and proved on a server; not yet heard by a person.

**World and feel**
- One main street with spawn plaza, shop, park, 8 homestead lots, museum at the east end. Arch, carts, bunting, fountain, lamp baskets, balloons, windmills, chimney smoke, countryside.
- Ambient petals by day, fireflies at night, off indoors. Lo-fi music per area with crossfades, kept going by a watchdog (a stopped or unloaded track is restarted or skipped, every zone track loops). 38 places to sit.
- Garden exp follows rarity (10 to 320 a harvest), and befriending a cat, catching a butterfly and any first discovery count. Level up showcase and level rewards. `MeshPreview` everywhere species or shop items are listed.
- 51 decorations placed anywhere on the lot, at any angle, from More, Decorate (or the Decorate button in the shop): tap the lawn, Turn, Place. No grid; `ReplicatedStorage/DecorLayout` keeps a piece on the land, off the flower squares and fixtures, and clear of other pieces, and the ghost shows the real piece at its drawn size (a 1 x 1 piece is 3 studs wide now, not 1.6) with the server's own refusal reason as the hint. Old grid placements keep their spots. 14 step tutorial, NPC talk, lot guide, admin panel.
- 170 generated meshes in `ReplicatedStorage.Assets`.

## Built but not verified

- **Anything with a sound.** Music, the three day change cues, the butterfly chime, swing and whiff, the harvest chime, the pour, the find note and the boost note have never been listened to. The bell judgment (warm or intrusive across the whole village) is James's.
- **The hybrid hunch firing live.** Wired and read; James has every flower, so no recipe is open on his save.
- **The goal pill, titles card, Boosts tab, Journal tab and guest book card on a phone viewport.** Built to the rules, not measured at forced scale.
- **The cat helpers picking regularly.** Seen once; the notice and the puff landed between tool calls.
- **The Exchange and CatSlots shop tabs on screen.** Proved through the remotes only; eight tabs may crowd a phone.
- **The guest book being signed.** Owner path and every refusal proved; the signing, its 25 Petals, the owner's live notice and the welcome card line need a second account.
- **The journal read in order.** Page 1 seen; the other eleven only as text.
- **The wardrobe fit on species other than the Celestial**, and a dressed cat lying on the bed.
- **The boost banner naming another player**, a title and a dressed companion seen by somebody else. Needs a second account.
- **Butterflies resting on flowers.** The test garden had nothing in bloom, so only the grass fallback has been seen.
- **The ring in motion.** Measured frame by frame and photographed in a posed state; never watched closing in.
- **The net in the hand**, never looked at closely.
- **Pet naming UI.** Never seen on screen.
- **Offline picking and replanting through a real join** with a backdated `lastOnline`.
- **Replant picker clicking a real species row.** Needs a save with a fairy.
- **Merchant purchase completing** against a live save.
- **Roblox's text filter.** Pass-through in Studio; spot check on a real server.
- **Frame rate.** Never measured on a quiet PC.
- **Trading, gifting, museum visits, home visits with a second account.** Never run.

## Waiting on James

- Whether to publish version 111. It also fixes two things wrong in 82: the shop selling every rarity, and the land sign that could not be pulled.
- Trade fee percentage (suggested 15).
- Boost prices (suggested R$79, R$79, R$59, R$59, R$99) and the real product IDs.
- Whether a flat village-wide bell for Juniper is warm or intrusive.
- Whether the butterfly numbers feel right on a thumb (period 1.6 s, Mythic band 0.09 s, tolerance 0.25 s).
- Whether the streak (3 percent a link, cap ten), the finds (6 percent) and the guest book's 25 Petals feel right; all new rewards kept modest.
- Whether the home interior should be dimmer so the trophy colours come through.
- Whether a Legendary cat should carry `allStats`. Whether the cart should stock Epic seeds. Whether "Maine Coon" stays allowed. Whether the emoji icons (dock, wardrobe tiles, goal pill, boost badges) should become meshes.
- 200 Petals unclaimed in the quest panel.
- His companion was left as Celestial after a test, now in cat ears, an apron and butterfly wings; the paw in My cats puts VoidWalker back and the bed changes the outfit.

## Still to build

In queue order. Full design notes are in `claude/BUILD QUEUE`.

1. More reasons to sit.
2. The fairy's smaller jobs.
3. Measure active play against fixed costs. Change no price.
4. Petal packs and fee trading.
5. Region and age gates via policy service (now including the Exchange's seed pouch).
6. Wardrobe, second pass.
7. More Dewdrop sinks (decoration shelf, museum themes, fairy outfits, seasonal sets).
8. A welcome bundle (79 Robux, one time).
9. Showcase room in the home.
10. Goal pill, second pass.
11. Mailbox, then the Curator's letters (matching the journal), the fairy's origin, Juniper's lines.
12. Social: a reply in the guest book, most visited, watering a friend's garden.

## Cleanup before launch

- Strip or restrict the Admin panel. Check that `Trophies` style unlocks do not leave rewards payable.
- Reduced Motion is read by `AmbientLife` but nothing publishes the `ReducedMotion` attribute.
- `ReplicatedStorage.Remotes.GetInventory` has no handler and hangs forever. The old `AttemptCatch` remote is a stub that can go.
- Nothing counts a flower picked by a cat, a cat using a comfort, a clean swing on a Mythic, a find in the dirt or a dressed cat; the last two increment stats (`dirtFinds`, `companionWearOwned`) that no achievement reads yet. The offline pass bypasses quests, achievements and analytics.
- No quest or achievement for the cart, the street cat, the picking, the sowing, a ten harvest streak or a signed guest book (the stats fire, nothing reads them).
- Voidbloom's "no decoration nearby" rule is never enforced; the cat comforts make this matter.
- Welcome back card says nothing about Juniper, the day's cat, the comforts, the companion asleep at home, a running boost or a title earned.
- The harvest pop on the client fires before the server agrees, so a refused harvest still pops.
- 40 trophy spots for 57 achievements. Notifications run off the right edge (a boost adds one for the whole server at once). `MeshPreview` not measured on a phone with 32 viewports up. Companion cat walks through walls. Dead `RemoteSetup.lua`. The More menu has ten rows.
- Decorations cannot be moved or turned from the toolbar yet (the server remotes exist), only picked up and replaced. No furniture inside the home. Fairies have no wardrobe.
- A "catch your first butterfly" tutorial step that teaches the swing would make a good step 13.

## Not code, not started

- Real game pass and dev product IDs in the Creator Dashboard: six passes, four Dewdrop packs, five boosts, five cat slots, the seed packs, cosmetic bundle and museum theme. Everything is refused by `isRealId` until then. Suggested lineup and prices are in `claude/BUILD QUEUE`.
- Thumbnail and icon. Roblox Group, Discord server. Beta test with real players. TikTok and Shorts content for launch.
- Merge to `main`.

## State of James's test save

- Petals about 438,600, Dewdrops 4,935 (not scaled with the game; worth a quarter of what it was). Level 2. Garden is 32 squares (was 40 under the old row maths; the back eight were empty). Companion is Celestial (was VoidWalker before the 8:35 AM test), wearing Cat Ear Headband, Botanist Apron and Butterfly Wings; also owns Flower Crown, Red Collar and Pink Bow (80 Dewdrops spent on December 2) and all six wing reward pieces.
- Title worn: Cat Whisperer. Nine titles earned by backfill.
- Home level 4. Six trophies on the shelf; one of the seven placed before the 7:35 AM run was lost when the shelf was cleared.
- Achievements rebuilt to the nine actually earned at 7:35 AM, plus First Harvest and No Room Left earned for real since.
- Three cat comforts placed in the front yard (migrated from grid 2,2 / 4,2 / 2,4 to studs, same spots, now drawn about 1.9x bigger) and a Birdbath at lot (17, 45) turned 45 degrees from the 5:25 PM placement test.
- Bag holds about 10 Petalune seeds, 7 extra Sunbright seeds, Petalune flowers from the test harvests, 1 Starwisp seed, three butterflies (Monarch, Event Horizon, Luna Moth) from the 8:52 AM tests, and journal page 1.
- The guest book is empty.
- A Sakura Bobtail museum case and a "Museum Regular" quest tick from the 2:08 AM run that the collection book disagrees with.

## Importing code into Studio

Studio can fetch from GitHub: Assistant Settings, MCP Permissions, Connect to the internet, add `raw.githubusercontent.com` to the HTTP domain allow list, then Save.

`ServerStorage.GitSync` takes a list of repo paths, `true` to apply, and a commit hash. Pass a hash, not the branch name. The URL must spell the repo `SirSizzly/CatBloom`. It does not map `build-scripts/`: a changed build script is fetched by hand and written into its builder's Source wrapped in `return function() ... end`.

Builders are `ServerStorage.MuseumConservatoryBuilder`, `HomeInteriorBuilder`, `StreetLifeBuilder` and `WorldAtmosphereBuilder`. Require a clone, because Studio caches ModuleScripts within a session.

## Rules learned the hard way

The full list, with the December 2 additions, is under "Rules for unattended runs" in `claude/BUILD QUEUE`. The ones that bite most often:

- Never run a cleanup that deletes ServerStorage or meshes.
- Unattended scripts must not loop without a wait.
- Mesh generation fails above about 8 jobs at once. Batches of 6.
- Studio caches ModuleScripts; GitSync changes Source and `require` does not notice. Test price maths in a playtest, and stop, sync and restart to pick up a module changed mid-test.
- Interior and ground colours draw about twice as light as their numbers. Lighting takes 30 seconds to settle.
- A ProximityPrompt only fires when the character faces it, and only one prompt shows at a time unless it is set to always show. The cottage door is a prompt, not a touch.
- Read a state before an admin command overwrites it.
- Luau `gsub` has no back references.
- Test a filter with a list that must pass as well as a list that must fail.
- The server runs every clock a player can be judged by; the client only says when it tapped.
- A despawn timer runs out between tool calls: do a whole test flow in one call.
- A plot's saved `growthStage` never changes; read the `Stage` attribute on the plot.
- A prompt in a furnished space is never alone: make it always-show, and hold a test pull past its `HoldDuration`.
- A shelf built from "has a price" sells everything once everything has a price. Filter by an explicit list.
- `data.garden.plots` is keyed by strings (`["1"]`), not numbers.
- A thin Ball part renders as a dot; a flat shape is a thin cylinder seen end on.
- A script that only listens to `PlayerAdded` misses everyone already in.
