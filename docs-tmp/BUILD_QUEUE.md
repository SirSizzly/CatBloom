# CatBloom Build Queue

The working list for unattended build sessions. A session starts with no memory of any earlier chat, so everything it needs is here. Read this file and `claude/DEVELOPMENT STATUS`, take the top unblocked item, build it, test it, log it.

Last updated: December 2, 2026, 5:35 PM Mountain, by the session working while James is at work. At 5:19 PM, from his desk, he reported the music stopping at random and the decorations being tiny, and asked for decorations to go anywhere on the lot rather than on a grid "so the full garden could get designed". Both are built, proved and saved; place at version 111. Earlier: at 12:19 he asked for a pricing study and then set the monetization shape: Dewdrops on Grow a Garden's pack curve with everything scaled by four, Dewdrops buying a little gameplay through an Exchange tab, the cats picking in session for free with Bountiful Harvest as the pass, and cat slots sold one at a time. Then at 12:51 the exp retune, and the cottage exterior and decorating validated and tidied. Place at version 108. Since 9:00 AM: the six items he asked for (juice, rarity shaped sprouts, streaks and finds, server boosts, the wardrobe, the come-back-tomorrow layer), then at 9:58 two rule changes he made (land sold a square at a time; the seed return on harvest withdrawn) and five more items (juice second pass, the journal, the seed shop, the guest book, and the square 2 report, which was not a bug). Place at version 102, not published.

## Where things stand

**Version 82 is live, version 111 is saved.** James had 82 published at 8:16 AM on December 2 so he can test on a real server. Everything built since is saved in the place at version 102 and **not published**; that stays his call. Saves were untouched: the DataStore is still `WildbloomPlayerData_v1` and `PlayerDataManager.deepMerge` fills new fields into an existing save without overwriting anything. New fields since 82: `journal.pages`, `companionWear`, `titles`, `hybridHints`, `garden.plotsBought`, `home.guestBook`, `guestSignings`, `catTeam.extraSlots`, all created on first touch; a placed decoration gains `x`, `z` and `rotation` in studs the first time its owner's layout is read, with the old `gridX`/`gridZ` kept beside them; `garden.landRows` is kept and read as four squares a row.

**Two things in version 82 are wrong and are fixed in 102.** The seed shop has been listing all 32 flowers, Mythics included, since the morning price rescale gave every flower a seed price (the shelf was "anything with a price"); it is Common and Uncommon now. And the land sign's prompt could never be pulled from inside a garden, because a plot prompt was always nearer and won; it is always-show now. Both are reasons to publish soon.

**The hourly build task is switched off.** James turned it off at 6:10 AM after two runs collided on the same branch and the same Studio. It is disabled rather than deleted, so it can be switched back on without rewriting its prompt. Until it is on again, nothing fires on a schedule and the concurrency problem below is dormant rather than solved.

**Eighteen things James asked for today are built and tested.** Rarity paying properly in seed and sell prices. Cats picking the garden while you are away. The fairy sowing again behind them. The choice of what goes back, per square. The cats no longer selling anything on your behalf. A harvest returning its own seed. Cat furniture the cats actually use. Naming your pets, with a screen that stops an offensive one. A trophy per achievement. A bed at home the companion sleeps in. Butterfly catching as a real minigame. Then the six from 9:00 AM: the Petal count popping and the flower lifting off on a harvest, a beacon over a ready plot; sprouts and buds you can tell apart by rarity; streaks and finds in the dirt; server boosts; nine things the companion can wear; and a goal pill, hybrid hunches, titles over your head and museum rewards the cat wears.

**His direction on December 2, in his words where it matters:** no ghost silhouettes of the flower to come, because that "removes the takeaway of harvest"; rarer flowers taking longer is right, and growth time already does that (Common minutes, Mythic three days), so the harvest itself stays instant. At 9:58 he reversed the morning's seed return: a harvest giving its seed back "makes perma AFK possible", so it is gone, by hand and offline, and the cats' seed bonus spare is the only free seed. And land is bought a square at a time, slowly; the Expanded Garden pass is "more space to continue the sequence", not eight free squares.

**The day change cues are in the place and proved, except by ear.** What is left is James listening to the bell and deciding whether a flat bell across the village is warm or intrusive. That is in **Needs your call** and the **Blocked** list, not the queue.

Decisions still waiting on you are in **Needs your call**: the trade fee percentage, the bell, the boost prices, whether a Legendary cat should carry a picking bonus, whether to widen the merchant's seed pool, and whether the home interior lighting should come down so the trophies keep their colour.

There is still **200 Petals waiting to be claimed** in your quest panel from the 2:08 AM run.

## What we are building toward

CatBloom has to be a game people come back to tomorrow. It has a lot of systems and not enough pull. The queue below is ordered by how much each item adds to that pull, not by how easy it is.

The loop we want, in four layers:

- **Why open it today.** Something waiting when you log in. Growth that happened while you were away, a streak that would break, stock that changed overnight.
- **Why stay for ten minutes.** Planting, watering, harvesting and petting should feel good every single time. Numbers that pop, sounds that land, small surprises.
- **Why come back tomorrow.** A visible next goal that is always close enough to reach. One more museum display, one more row of land, one more trophy.
- **Why care at all.** A story under it. The museum has a past, the fairy came from somewhere, the Curator is not telling you everything.

James's standing direction on feel: cozy, unhurried and warm. If a change makes the game louder or more demanding it is wrong, even if it would raise a number. Somewhere to sit, something to watch, something small to find. The showing off should come from what you have collected, not from what you have spent.

**And a rule he set directly on December 2: the automation runs the task, it does not trade.** The cats pick and the fairy sows, but nothing is ever sold while the player is away. What a night produces is flowers in the bag and squares sown again, and deciding what they are worth is still the player's job.

## How an unattended run works

1. Get the code: `mcp__claude-code-remote__add_repo` for `SirSizzly` / `CatBloom`, clone it, work on branch `dec1-bible-alignment`. If that tool is not in the session, the repo is usually already cloned in the working directory: `git fetch origin dec1-bible-alignment` and check it out. A clone left from an older run can be sitting on `main` with the branch missing, so fetch before looking for it.
2. Read this file and `claude/DEVELOPMENT STATUS`.
3. Find the Studio instance with `list_roblox_studios`. The place is `CatBloom (placeId 111785839291620)`.
4. **If a playtest is running, somebody else is in the place.** It may be James and it may be another run. Either way, do nothing to the place. Log one line saying the run was skipped, and stop.
5. **Check whether another run is already going**, before building anything. `git log origin/dec1-bible-alignment -3 --format="%h %ad %s" --date=iso` and look at the dates. A commit from the last ten minutes means a second session is live: take an item it cannot be working on, do not touch the place, and say so in the log. This happened for the first time on December 2.
6. Take the top item in **Queue** that is not blocked. One item per run is normal. Finish it rather than starting three.
7. Build it: change code, commit, push, sync into Studio with `require(game.ServerStorage.GitSync:Clone())({ paths }, true, commitHash)`, run any builder the change needs, then playtest and check it works. A push can be refused because the branch moved under you: fetch, rebase, push again, never force. A plain rebase kept both sides' work on December 2.
8. Save the place in Studio. Never publish.
9. Move the item to **Done**, add a line to **Log**, and add anything new you found to **Queue**. Re-read this file immediately before writing it, because `project_write` replaces the whole document and a stale copy silently erases somebody else's entry. If the write is refused as stale, the refusal hands you the current text: merge your entry into that and write again rather than starting over.

Use the real clock when writing the log. **Call the current time tool rather than guessing.** The entries before December 2 were written from guesses and ran ahead of the truth, and the economy pass was first logged as 7:25 AM when it happened at about 6:05.

## Rules for unattended runs

Allowed without asking:
- Editing scripts, build scripts and databases. Committing and pushing to `dec1-bible-alignment`.
- Running the builders in `ServerStorage`: `MuseumConservatoryBuilder`, `HomeInteriorBuilder`, `StreetLifeBuilder`, `WorldAtmosphereBuilder`. **A builder's Source is the build script wrapped in `return function() ... end`.** After changing a build script in the repo, fetch it from `raw.githubusercontent.com/SirSizzly/CatBloom/<commit>/build-scripts/<name>.lua` with `HttpService` and set the builder's Source to the wrapped text before running it; GitSync does not map `build-scripts/`.
- Starting and stopping playtests when nobody else is in one.
- Saving the place in Studio.
- Generating meshes in batches of six and filing them with `ServerStorage.FileGeneratedMeshes`. A prompt must start `<AssetName>:`.
- Writing new systems, new UI and new content.

Never without James saying so:
- **Publishing.** Players only get what he publishes, and that stays his call. There is no publish tool in the Studio connector; when he asks, it is done from his screen through File, Publish to Roblox, and the Output pane prints "Place published" when it lands.
- Changing the audience, access or content rating of the experience.
- Merging to `main`.
- Deleting anything in `ServerStorage`, or any generated mesh. Editing `ServerStorage.GitSync` in place is fine and was necessary on December 2.
- Sending placeholder game pass or product IDs (anything under 100000) to Roblox. `MonetizationManager.isRealId` already guards this. Never weaken that guard.
- Touching another player's save.
- **Changing the DataStore name or the save layout in a way that drops a field.** The game is live now and saves have to survive every update. New fields get defaults through `deepMerge`; a renamed or removed field needs a migration that reads the old one first.
- **Changing prices, drop rates, growth times or existing rewards.** Propose the change under **Needs your call** with the numbers behind it. New rewards attached to new features are fine if they are modest and written into the log. The December 2 price rescale and the seed return were both done because James asked for them in so many words, after being shown the numbers; neither is a precedent for doing it unasked.

Standing rules:
- No em dashes or double hyphens anywhere, in code comments, in strings or in writing.
- **Anything a player types that another player will see goes through Roblox's filter, and the filter must fail closed.** `TextService:FilterStringAsync` then `GetNonChatStringForBroadcastAsync`, in a pcall that refuses the name on any failure, and refuse anything that comes back containing a `#`. `PetNaming` is the worked example.
- **Roblox's text filter is a pass through in Studio.** A playtest on December 2 accepted every slur typed at it, which means the filter cannot be tested until the game is live and the one thing James asked for could not be proved. `ServerStorage.NameScreen` sits in front of it for exactly that reason, and it is also the second gate if the remote call is slow, soft or down. Roblox's filter still runs after it and still has to pass. **Spot check a real name on a real server at launch**, because that is the first chance anyone gets to see the real filter work.
- **Mind the shell when writing a commit message.** A message passed with `-m "..."` and containing a quote mark gets cut off mid sentence by bash. Use `git commit -F -` with a quoted heredoc (`<<'COMMITEOF'`) for anything longer than a line.
- **GitSync's URL has to spell the repo `SirSizzly/CatBloom`.** The repo was renamed and `raw.githubusercontent.com` no longer follows the redirect from the lowercase spelling, so every fetch came back 404 while `curl` from a container, which does follow it, returned 200. `HttpService` does not follow it. It is patched, but if every path in a sync suddenly 404s, read `GitSync.Source` and check the case first.
- **A harvest does not return its seed, by hand or offline alike.** It did for a morning on December 2 and James withdrew it at 9:58 because a seed neutral garden plus the fairy replanting ran for ever unattended. Both paths must stay in step either way. The cat `seedBonus` spare, the shop, the cart and the finds in the dirt are where seeds come from now, so a bag runs down over nights away unless a seed cat is on the team. Seasonal variants never seed themselves.
- **Land is sold a square at a time, in slot order.** `WorldConfig.PlotPrice(n)` is a quarter of the old row price ramped 0.85 to 1.15 across the row, so a row still totals what it did; `PlotsBought(garden)` reads `plotsBought` or the old `landRows` as four a row, whichever is more; `GetPlotCap(hasPass)` is 32 without the pass and 40 with it. The pass sells room, never squares. Admin `Squares <n>` sets the count for testing.
- **Dewdrops are on Grow a Garden's scale**: packs of 100, 250, 1,000 and 5,000 for 49, 99, 325 and 895 Robux, deliberately poor value at the bottom and nearly three times better at the top. Every Dewdrop reward and price in the game was multiplied by four together on December 2 (achievements, quests, wing milestones, event quests, codes, calendar, cat toy find, level rewards, Dewdrop decorations, wardrobe), so a free player's time to anything is unchanged. Any new Dewdrop number goes in on that scale: a collar is 60, a hat 140, a crown 240, a wing milestone 100 to 400.
- **Dewdrops buy a little gameplay, never land, cats or Mythics.** The Exchange tab (`MonetizationManager.EXCHANGE`) sells a seed pouch, a Rare seed and Petals in three sizes, at rates meant to be slower than playing and faster than waiting. James opened this on December 2 so the big packs have a reason to exist; the line he kept is that nothing on it beats a patient player.
- **The cats picking is free; what is sold is production.** `CatHelpers` runs the team at the overnight work rates while the player is in, after a three minute grace. Auto Harvest as a pass is gone; `BountifulHarvest` (same product id 0002) pays 25 percent more per harvest and doubles the helpers' speed. Extra Cat Slots as a pass is retired; `CatSlot1` to `CatSlot5` (0114 to 0118) sell one slot each at 99, 199, 299, 399, 499, and an old pass holder keeps two.
- **Garden exp follows rarity and the collection.** `ServerStorage/ExpConfig`: a harvest pays 10/20/40/80/160/320 by rarity, befriending a cat 50 to 1,600, a clean catch 25 to 800, and any first discovery 100 on top; `_G.AddGardenExp(player, amount, reason)` is the one door and can cross several levels at once. A level still needs level x 100 and the cats' picking still pays none. Changed on December 2 at James's direction because a flat 10 made a two minute Petalune the best way to level.
- **The cottage on the lot grows with the home, and it has been seen.** `HomeSystem.setExterior` adds a second storey at level 2, a turret at 3, a conservatory and weathervane at 4; James's level 4 cottage stands 27 studs against the stock 15.6. Nothing to build there.
- **Decorating: More, Decorate, Place, tap anywhere on the lawn, Turn to spin it, Place.** There is no grid any more, at James's direction. `ReplicatedStorage/DecorLayout` is the one set of rules, pure and proved with `lupa`: a footprint is `gridSize` times `Unit` (3.2 studs a cell, so a 1 x 1 piece is 3 studs wide instead of 1.6), rotation is any multiple of 15 degrees, a piece must sit inside the lot (`Bounds`, 1.2 studs in from the hedge), clear of every flower square and every fixture (cottage, tree, pond, bench, lanterns, well, barrel, sign, patch, gate, mailbox, path, steps; `Obstacles` reads their bounding boxes off the lot model, padded 1.2) and 0.3 studs clear of any other decoration (`Overlaps`, rotated rectangles). `Fits` returns `ok, reason` and the same reasons are the hint on the ghost. The server (`GardenDecorationSystem`) rounds a position to 0.1 and runs the same check; `PlaceDecoration(decoId, x, z, rotation)`, `MoveDecoration(id, x, z)` and `RotateDecoration(id, degrees)` are the remotes. The ghost is the real mesh at the drawn size on a green or rose pad with a front arrow, set by a raycast to the ground under the tap. Old grid placements migrate in place (`FromGrid`) and the renderer reads `x`/`z` with a grid fallback. James could not find the flow on his own before December 2, which is the measure.
- **Music does not stop any more.** `SoundController` watches the active zone every half second: a track that has not loaded after twelve seconds is skipped, a track that stopped is restarted, and a zone with several tracks advances a quarter second before the end. Every zone track is `Looped` so a single-track zone can never fall silent. The random stop James heard was a track ending (or never loading) with nothing scheduled to follow it.
- **The plot table is keyed by strings.** `data.garden.plots["1"]`, not `[1]`. A test that reads `[1]` sees nil and thinks the square is empty; that cost a quarter of an hour on December 2.
- **The seed shop stocks what `FlowerDatabase.ShopRarities` says**, Common and Uncommon, not whatever has a price. Every flower has a price now (the cart and the finds need one), so a shelf built from "has a price" quietly sold Mythics for a morning.
- **A prompt inside a home or garden is never alone.** The land sign lost to the nearest plot, the lectern lost to the door and the plans board. Anything a player is meant to pull in a furnished space is `AlwaysShow` from the start, with a `ClickDetector` for a thumb.
- **A prompt pull from a test has to hold for `HoldDuration`.** The land sign's is 0.6 s and a 0.2 s hold did nothing, twice, and looked like a server bug. Read the duration and hold past it.
- **The server runs every clock a player can be judged by.** The butterfly catch is the worked example: the server starts the round, holds the period and the band, judges each tap against its own time with a latency tolerance, counts swings and misses, and the client only ever says when it tapped. A tap that claims a time the round has not reached is refused as `future`, one older than the tolerance as `stale`, and both count as a miss. `ButterflyCatchConfig.Judge` is pure and was proved against 13 hand-built taps and 1,000 random honest ones before the place was touched. A tap exactly on the band's edge came out a miss by a few billionths of a second in the float maths, which is why there is `1e-6` of slack in it. The harvest streak and the server boosts follow the same rule: the server keeps the streak clock (`os.clock`, six second window) and the boost clock (`os.time`, pushed to clients with `serverNow` so a phone with a wrong clock still counts down right).
- **A server boost is one state for the whole server, kept in one script.** `ServerBoosts` owns `state[key] = { endsAt, by }`; everything else reads a multiplier through `_G.ServerBoost(effect)` with `or 1` as the fallback, so a missing global is a quiet 1 and never a zero. Growth is banked by moving `plantedAt` back every 30 seconds while Sunshower runs, which is the one place growth can be sped without touching growth times. Buying a running boost extends it; `MAX_STACK` (an hour ahead) is the ceiling.
- **Cosmetics that are strings in `inventory.cosmetics` can be given meaning later.** The wing milestones have dropped strings like `FloralCrown` into that list since the start and nothing read them. `CompanionWearConfig.Normalise(wear, cosmetics)` now treats a reward item as owned when its cosmetic string is in the list, so every player who already earned one owns the wear item the moment they join, no migration. The same trick turned the `title` fields that achievements and wing milestones have always carried into real titles: `PlayerTitles.backfill` reads `achievements.unlocked` and `museum.milestonesClaimed` on join.
- **A reward item in a shop list is shown, not sold.** The wardrobe lists the six museum reward pieces beside the bought ones with "🏛 Botanical Hall 25%" in the footer, because a locked thing you can see is a goal and a hidden one is nothing. `CanBuy` refuses them by name.
- Mobile first. 62 percent of Roblox players are on a phone, and every panel has to work at that size. A list row that holds wrapping text needs about 38 pixels, not 32.
- **The game is landscape only.** `PlayerGui.ScreenOrientation` is Roblox's default of `LandscapeSensor` and nothing overrides it, so a panel only ever has to fit 666 by 374. Portrait measurements are hypothetical and not worth fixing for.
- **Keep a card under about 340 pixels tall, and go wide instead.** An iPhone 7 in landscape is 374 tall, so anything taller forces the whole card to scale down and takes every 44 pixel touch target down with it. A 520 tall card scaled to 0.67 and left a 27 pixel button. Two columns at 600 by 340 draw at full size on a landscape phone and the button stays 44. The welcome back card is the worked example. The dress-up card hit the ceiling at exactly 340 with three rows of 72 pixel tiles, and got there by moving its Change cat button up into the title bar rather than growing.
- **UIPadding shifts every child of a button, the preview included.** Left aligned text starting at the padding edge lands under the mesh. Pad past the mesh and pull the preview back by the same amount. The existing seed picker gets away with the same arrangement only because its text is centred.
- **`ScrollingFrame.CanvasSize` reads zero when `AutomaticCanvasSize` is on.** Read `AbsoluteCanvasSize` instead. Reading the wrong one made a list that scrolls perfectly well look broken on December 2.
- Server-side validation on everything. Never trust the client.
- Unattended scripts must never loop without a wait.
- Mesh generation fails above about eight jobs at once.
- Interior colours draw about twice as light in game as their numbers suggest, and lighting takes about 30 seconds to settle after a time of day change. Ground colours do the same: a green that looks right in the number draws like a plate on the lawn. **The home interior is the worst case**: at brightness 2 and ambient 0.59 every pastel accent washes toward cream, so the trophies read warm and pale however bright their colours actually are. Written up under Needs your call.
- `_G` is not shared with the Assistant's own execute_luau context, on the client or the server. Test through remotes, not by calling `_G` directly. Where maths needs checking, put it in a ModuleScript in `ServerStorage` so a run can require it and feed it a hand-built save, and where a card needs looking at, have the server push it with `FireClient` so a run can send one. `WelcomeBackReport`, `CatHarvestConfig`, `GiftCalendarConfig`, `DailyGardenConfig`, `MerchantConfig.StockLine`, `NameScreen.Check`, `WorldCues.Check`, `ButterflyCatchConfig.Judge`, `CatPoses`, `HarvestExtras`, `ServerBoostConfig` and `CompanionWearConfig` are the pattern. A function that rolls dice should take the random source as an argument, the way `CatHarvestConfig.Harvest` and `HarvestExtras.RollFind` do, so a test can pass one that always wins and one that always loses.
- **`_G.CatBloomDock` is the LocalScripts' table, not the run's.** `_G.CatBloomDock.DressUp()` from `execute_luau` on the `Client` datamodel is nil. To open a card the way a player would, fire the prompt that opens it: `prompt:InputHoldBegin()` then `InputHoldEnd()`. The cottage door and the cat bed are both prompts, so a run can walk itself home and open the wardrobe in one call; that is how the dress-up card was photographed.
- **A pure module can be run outside Studio with `lupa` in Python** (`pip install lupa`), shimming `math.clamp`, `table.find`, and stubbing `Vector3`, `CFrame`, `Enum`, `Color3` and `Instance` as empty tables when the module only builds parts in one function. That is how `ButterflyCatchConfig`, `HarvestExtras`, `ServerBoostConfig` and `CompanionWearConfig` were proved before the sync. `luaparse` still cannot parse `continue`, so a parse failure at a `continue` line means nothing; strip the word first.
- **The admin's `SpawnButterfly` takes a species id as its second argument**, `Boost` takes a boost key, and `AdminCommand` passes a third argument through to every command. Spawn a named species through `AdminCommand:InvokeServer("SpawnButterfly", "Monarch")` from the client datamodel; light a boost for everyone with `AdminCommand:InvokeServer("Boost", "GoldenHour")`.
- **A despawn timer runs out between tool calls.** A butterfly leaves after 30 seconds and a tool call can be 30 seconds apart, so a test that spawns in one call and catches in the next finds "The butterfly has already left." Do the whole flow, spawn to catch, in one `execute_luau` call.
- **A plot's saved `growthStage` string is not its stage.** It is written at planting and read by nothing; the renderer and the engine work the stage out from `plantedAt`. A test loop waiting for `growthStage == "Harvestable"` in the save waits for ever (and on December 2 timed a tool call out at 140 seconds). Read the `Stage` attribute on `Lot_N.Plots.Plot_M` instead, or just harvest and see.
- **A frame read on the frame it appeared has no size yet.** A test loop that compares `AbsoluteSize` the instant `Visible` flips sees zeros, and on December 2 that fired a swing at 0.00 s. Gate on a sane size (`AbsoluteSize.X > 40`) before judging a layout.
- **Only one ProximityPrompt shows at a time, and a plot or a cat nearby can win it.** A prompt that must always be there needs `Exclusivity = AlwaysShow`, and anything a phone player will want to tap wants a `ClickDetector` on a `CanQuery` part as well. The butterfly's net prompt lost to a garden prompt on December 2 until both were added.
- **`screen_capture` during a playtest cannot catch a two second event**, because the call itself takes longer than that; three tries at the butterfly ring all landed between rounds. `video_capture` works but writes the file to James's PC (`AppData\Local\Roblox\tmp-capture-storage`), which a run cannot read. To see a moment, pose the UI as the code would draw it at that moment and photograph the pose; that is how the ring was checked.
- **Run a loop many times over before trusting its balance.** Thirty simulated nights of the picking and replanting proved the bag holds exactly level with no cat luck and grows to 248 with a seed cat, which no single pass would have shown. A `random` argument plus a loop is cheap and catches a drain or a runaway immediately.
- **Test a screen with a list of things that must pass as well as a list that must fail.** The name screen looked right against twenty six slurs and was quietly refusing Socks, Pumpkin, Pickle and Dickens. Seventy four good names and sixty five bad ones caught it in one run. Any filter, price band or validation rule wants both halves.
- **Luau's `string.gsub` has no pattern back references.** `("aabb"):gsub("(.)%1+", "%1")` returns "aabb" unchanged, with no error and no warning. It is the same in Lua 5.1 proper, so it looks correct and silently does nothing. Squash repeats with a character loop. This made the whole name screen a pass through on its first commit.
- **A list the code matches against should be built from readable words and transformed by the same function the input is.** The name screen's lists are written as plain words and flattened at load, because hand writing them in flattened form put "coon" in a list that only ever sees "con". The same pass refuses any entry that comes out too short to match on, after "kkk" squashed to "k" and refused every name with a k in it.
- **A pure data table can be checked with no Studio at all.** When the place is unreachable, `npm install luaparse` and walk the AST. It catches a missing field and a typo, it does not catch anything about how a thing looks or sounds. **`luaparser` in Python cannot parse this codebase**, because it chokes on Luau type annotations (`function f(id: string)`), so a failure from it means nothing. A brace and quote balance check in a few lines of Python is the substitute for a data file.
- **GitSync changes a ModuleScript's Source, and `require` does not notice.** A module already required in the Edit datamodel keeps returning its old table for the rest of the session, and `require(thing:Clone())` only gets a fresh copy of that one module: anything it requires by `WaitForChild` still reaches the cached original. On December 2 this made freshly rescaled prices read as the old ones and looked exactly like a failed sync. Check `thing.Source` to see what is really on disk, and test price dependent maths in a **playtest**, where the server boots with an empty cache. **The same holds inside a playtest**: a module changed mid-test is not picked up until the test is stopped, synced and started again, and `loadstring` and `HttpService` are both refused from `execute_luau`, so there is no hot swap. Stop, sync, start.
- **A RemoteFunction's `OnServerInvoke` cannot be read back.** Roblox allows the set and refuses the get, so a run cannot call a live handler from `execute_luau` to borrow its `_G`. Invoke the remote from the `Client` datamodel instead, which is the real path anyway.
- **A ProximityPrompt can be fired from the client, but the character has to be facing it.** `prompt:InputHoldBegin()` then `InputHoldEnd()` from the `Client` datamodel runs the whole real chain. Standing inside `MaxActivationDistance` is not enough: a character 2.9 studs away with its back turned fired nothing at all, and the same character stood 7.7 studs back with `CFrame.lookAt(standPoint, target.Position)` fired immediately. The camera trails the character, so facing the thing is what puts it on screen. Set the root CFrame with `lookAt`, `task.wait(2.5)` so the server sees the new position, then pull.
- **Rate limits bite a test that fires two remotes back to back.** `BuyCompanionWear` is one a second and `EquipCompanionWear` one every 0.4; a second call inside the window comes back "One moment." and looks like a bug. Wait between calls, and read the limits in `AntiExploitSystem.RATE_LIMITS` before writing a test.
- **Prefer a require over a `_G` lookup for anything that returns a number.** A global that is not set yet fails silently as a zero and nobody ever notices.
- **But a require of a new ServerStorage module is a new way for a script to die.** A bare `WaitForChild` blocks for ever if the scripts were synced and ServerStorage was not, and it takes the whole script with it. For anything that is only polish, give it a timeout and a no-op stub with a warning: `WorldCues` in `GardenCatRenderer` and `ButterflySpawner`, `CatPoses` in `CompanionCat`, `RarityLook` in `HomeController` and `NameScreen` in `PetNaming` are the worked examples. Never do that for anything load bearing.
- **A script that only listens to `PlayerAdded` misses everyone already in.** In Studio play the player joins before most server scripts have run, and on a slow real server start the same happens. `CompanionCat` never brought the companion back out in a playtest for exactly this reason until December 2. Connect `PlayerAdded` and then loop `Players:GetPlayers()` with the same function; `CompanionCat.watch` and `PlayerTitles.watch` are the pattern.
- `PlayerGui` **is** reachable from `execute_luau` with `datamodel_type` set to `Client` during a playtest. That is how to measure a panel: read `AbsolutePosition`, `AbsoluteSize` and `TextFits` on every descendant. `user_mouse_input` takes an `instance_path` or plain x and y, and clicking a tile by its instance path is how the two-tap buy was proved.
- **The world folder is `Workspace.CatBloomWorld`, not `Workspace.World`.** Lots are `CatBloomWorld.GardenLots.Lot_N`, the owner is on the `OwnerUserId` attribute, and plots are `Lot_N.Plots.Plot_M` with a `SlotIndex` attribute, a `Stage` attribute (`Seed`, `Sprout`, `Budding`, `Blooming`, `Harvestable`), a `Rarity` attribute while planted, and the drawn flower in a child Model named `FlowerView`. The prompts on a plot are `PlotActionPrompt`, `PlotCrossPrompt` and `ReplantOrderPrompt`, and they only exist on the lot the local player owns. Squares above the player's land count are `Locked` and all their prompts are disabled. **Placed decorations are `Lot_N.Decorations`**, one Model each carrying a `DecoId` attribute, redrawn whole on every change. **The cottage door is the part with `PortalType = "LotHome"`** under the lot, and it opens from its own ProximityPrompt, not from being touched; `PivotTo` onto it does nothing.
- **The home interior is at Z 1500 and the trophies are drawn client side** into `Workspace.HomeDisplays_Local`, one Model per filled slot named `Trophy_<slot>`. Nothing is drawn until `ViewingHomeOf` is set on the player, which `PortalSystem` does. A run can set that attribute from the `Server` datamodel and fire `HomeUpdated` to draw the hall without walking through the door. **The companion's bed is `HomeInterior.Furniture.CompanionBed`**, PrimaryPart `BedCushion`, a cylinder on its side so its thickness is `Size.X`; its prompt and click are made on the owner's device by `HomeController`, never in the shared interior.
- **The companion is `Workspace.Companions.Companion_<species>`** with `OwnerUserId`, `WearSize` and `WearTop` attributes, `Root` as PrimaryPart, the species mesh in `Body`, and one `Wear_<id>` Model per worn item. Everything worn is placed in root space from `WearSize` and `WearTop`, so a re-dress never needs the body again.
- **A card's scale can be forced to test a phone without a simulator.** Set its `UIScale.Scale` to what the formula would give for 666 by 374, wait, and measure.
- **`TextFits` lies until the thing has laid out.** Read it twice before believing it, or wait.
- **A scriptable camera does not hold during a playtest.** The player's camera script takes it back within a frame. Pass `camera_position` and `look_at_position` to `screen_capture` in Edit mode, and during a playtest hold the camera in a `task.spawn` loop that re-sets `CameraType`, `CameraSubject` and `CFrame` every frame for twenty five seconds, then shoot inside that window. (Passing the two positions to `screen_capture` during a playtest also works for a still, and is how the dressed cat was photographed.)
- **A wandering cat cannot be photographed by reading its position and then shooting.** Park it first by setting its root CFrame, then shoot in the next call. The street cat's own wander loop will tween it straight back, so park a garden cat instead or accept one frame.
- **The tutorial card fills the middle of the screen on James's save** and will eat any screenshot of the world. Switch `TutorialGui` and `NotificationGui` off on the client for the photograph.
- **Measure a panel against its own ScreenGui, not the camera.** A ScreenGui without `IgnoreGuiInset` is about 58 pixels shorter than the viewport on a phone, and `AbsolutePosition` is reported from the inset origin even for a ScreenGui that does ignore it.
- **ThemeController hijacks any top level Frame that looks like a menu**, which means a scale of 0.5 wide by 0.3 tall or 240 by 180 pixels. It then caps it at the viewport height less 190. A full screen modal with its own shade does not want that: build it at a fixed pixel size with its own `UIScale`, and add its name to `SKIP_PANEL`. `GiftCard`, `MerchantCard`, `WelcomeCard`, `CatchRing`, `CatchBand`, `CatchCard`, `WearCard` and `TitlesCard` are the worked examples. Only direct children of a ScreenGui are caught.
- A full screen overlay must be a TextLabel, not a Frame.
- **A server push on joining and a client's own first request race each other, and on a phone the push wins.** Treat an empty answer as "not loaded yet" and keep what is on screen. `applyReplantState` in `PlotPromptController` is the worked example.
- **The device simulator cannot set an orientation before a device is active**, and it may refuse a device name outright. `SetDeviceAsync` refused "iPhone 7" on December 2 and `GetDevices` does not exist. Forcing a card's `UIScale` is the reliable substitute.
- **A Roblox cylinder runs along its own X axis.** A flat disc is built as (thickness, diameter, diameter) and stood up with a quarter turn about Z. That is how Juniper's hat vanished, and how a coin on its edge came out an ellipse. Cylinders are round: an uneven Y and Z does not make an ellipse.
- **A Ball part ignores an uneven size.** It renders as a sphere of the smallest axis, so a teardrop cannot be made by stretching one and a wing made as a thin Ball is a dot. The butterfly wings on the companion were invisible for two commits for exactly this reason; a flat shape is a thin cylinder seen end on. Vary the diameter instead.
- **A SurfaceGui's Front face is the part's own negative Z.**
- **Ray the ground before putting anything on the street.** The south pavement is `Ground.SidewalkSouth`, z -12 to -8 at y 0.25, road from z -7, grass behind at z -13. A cat's root sits 1.45 studs above its feet.
- **A cat's root sits about 1.30 studs above its own feet, measured.** Anything that stands a cat on something should work the height out from the thing's own bounding box footing plus a share of its height, not from a number in studs, because the decoration renderer scales every mesh to its footprint. `GardenCatRenderer.freeComfort` and `CatPoses.SpotOn` are the worked examples. The companion reads its own `rootAbove` off its body the moment it is built, because every species is a different shape.
- **A sitting cat's head is lower and further forward than its bounding box says.** A collar placed at a third of the way down the box sat across the Celestial's eyes like a blindfold; the neck is about 54 percent of the way down and almost at the centre, the brow about 16 percent down and a fifth of the way forward, and the back surface sits about 44 percent of the depth behind centre. `CompanionWearConfig.headCF`, `neckCF` and `backCF` hold those numbers, worked out on one species and not yet checked on the others.
- **A cat lying on its side is not a cat pitched forward.** Roll about Z, not pitch about X, and work the drop out at the roll angle, because a cat is slightly wider than it is tall and rolling it actually raises it. A fixed drop put its side a tenth of a stud through the grass. The maths is `CatPoses.LieDrop`, shared by the garden cats and the companion.
- **A companion that follows through a door must appear at the heel first.** Its owner moves a thousand studs in one step, and a walk tween from the old spot, capped at three seconds, streaked it across the sky. Snap to the heel when the owner is more than 60 studs away, then walk.
- Anything that lists species or shop items uses `ReplicatedStorage.MeshPreview` so the player sees the real model. Never go back to coloured squares.
- Anything built for sitting should be named so `Seating.server.lua` finds it, or added to its two lists.
- A character's HumanoidRootPart floats above its feet by `HipHeight + RootPart.Size.Y / 2`.
- Touch targets want 44 pixels.
- **A shared body cannot carry one player's state.** Anything standing in a shared space is seen by everybody in the server, so its name tag, its prompt text and any id on it belong to all of them at once. The street cat's prompt says "Say hello" and sends no id; the server works out whose cat it is from the prompt's own `Triggered`. The bed at home carries no prompt at all in the shared interior; the owner's device makes one for itself.
- **A sound belongs to the client and a particle belongs to the server.** The player's SFX volume lives in `SoundController`, so the server names a slot in that script's own table and fires `WorldCue`. The particle is made on the server in the world so everybody standing there sees the same one. A cue may now carry `pitch`, which `SoundController.play` applies for that one play; the butterfly chime rises a step per swing that way.
- **Audio ids must be proved to load before they are committed.** `ContentProvider:PreloadAsync` each one on its own and read back `IsLoaded` and `TimeLength`. Pro Sound Effects ids are the safe default. There is no cat in that library, so the meow is a community upload and is the one most likely to be moderated away some day. The butterfly sounds are built in `rbxasset://` files, which always load.
- **Match the live bonus rules when writing a parallel path.** `CatSpawner` dedupes a team by species, treats `allStats` as adding to every total, and caps each total with `BONUS_CAPS`. The offline picking maths did none of those three at first, which gave the Mythic cats no luck at all and then, once fixed, gave them 66 percent against a live cap of 35. `_G.GetCatBonuses(player).luck` is the one place to read luck from; the butterfly band and the dirt finds do.
- **A decoration whose id matches a filed mesh needs no renderer work.** `GardenDecorRenderer` resolves `ReplicatedStorage.Assets.Decor_<id>` by convention and scales it to its footprint, and both the shop Decor tab and the merchant pool read `DecorationDatabase` directly. A new decoration is a database entry and a mesh named to match, and nothing else.
- **An admin command that changes state wants its opposite written at the same time.** `Trophies` unlocked all 57 with no way back, which left a test save pretending it had earned everything. `RebuildTrophies` sets the unlocked list to exactly what the stats support and takes the unearned trophies off the shelf, and `ClearShelves` empties the shelves without touching what is unlocked. (`Boost` has no opposite yet; a lit boost runs its fifteen minutes out on the test server and is never saved, so it did not need one today.)

### The free band at the top right

Measured on an iPhone 7 in landscape, 666 by 374, GardenHUD at 666 by 316:

| What | x | y |
|---|---|---|
| Petals, Dewdrops, Level | 10 to 365 | 9 to 41 |
| **Server boost badges** | **365 to 446** | **8 to 38** |
| Weather pill | 566 to 656 | 9 to 41 |
| Streak pill, while a streak runs | 10 to 160 | 48 to 76 |
| **Today pill, two rows** | **446 to 656** | **46 to 92** |
| Admin button | 566 to 656 | 96 to 128 |
| Watering can | 10 to 160 | 108 to 138 |
| Goal pill | 10 to 260 | bottom, 58 to 14 above the edge |

The top row gap is now taken by the boost badges (each 40 wide, stacking right; three fit). The bottom left is taken by the goal pill. What is still free is the gap between the Today pill and the Admin button. Notifications draw over all of it when several arrive at once.

## What the last run spent

**The 5:19 to 5:35 PM session:** one Birdbath placed in James's front yard at lot (17, 45), turned 45 degrees, through the real remote; move it or sell it freely. Three old grid pieces (cat bed, bowls, tower) were migrated in place and are the same spots at the new size. An Aurora Lamp placement was started through the real UI and cancelled; nothing else bought or spent. Another session committed the icon and thumbnail render rig (`fbf547a`) at 4:55 PM; the rebase kept it.

**The 12:51 to 1:05 PM session:** one Petalune harvested to read the exp (+13, the 10 with his cat bonus). A placement was started and cancelled; nothing placed. Decor tab opened, nothing bought.

**The 12:19 to 12:45 PM session:** 90 Dewdrops spent through the Exchange (a seed pouch of five random seeds and a Petal pouch, so +1,000 Petals and +5 seeds), one Petalune planted and picked by the cat helpers, and Sunshower run on the test server. His Dewdrop balance (4,935) was not scaled with the rest of the game; it is worth a quarter of what it was in wardrobe terms. Offer stands to multiply existing balances on first load if he wants.

**The 9:58 to 10:25 AM session:**

- **His garden is 32 squares, not 40.** `landRows` was 8 from an admin fill, which the old maths read as 40 squares; the new cap without the pass is 32. The eight back squares were empty.
- **Three squares were bought and reset** with admin `Squares` (145 and 425 Petals spent, then `Squares 32` put the count back; the Petals are gone). **Four Petalune planted and harvested** proving the seed no longer comes back: four seeds gone, four flowers and about 50 Petals in. One of those harvests did return a seed, which was a seed cat's spare, not the old rule.
- **Seven Sunbright seeds bought** (28 Petals) proving the bulk buy.
- The guest book is empty; signing needs a second account.

**The 9:00 to 9:45 AM session spent a little of James's save, all of it on purpose and all of it small.**

- **12 Petalune harvests** to prove the juice, streaks and finds, then one more under Golden Hour: about **400 Petals in**, level 2 reached (the "First Harvest" trophy and a "No Room Left" achievement for planting every square came with it: **+1,000 Petals and +15 Dewdrops**), spare Petalune seeds and flowers in the bag, and **journal page 1** found in the dirt. `journal.pages` is a new field with nothing reading it yet.
- **Companion left as Celestial**, now wearing the Cat Ear Headband, the Botanist Apron and the Butterfly Wings. The paw button in My cats swaps it back to VoidWalker; the wardrobe is per player, not per cat, so whatever it wears carries over.
- **80 Dewdrops spent** on three wardrobe pieces through the real remotes and the real card: Flower Crown (45), Red Collar (15) and Pink Bow (20). Not refunded; they are the feature.
- **Nine titles backfilled** from what he had already earned, with Cat Whisperer put on by default (last in database order). Change it under More, Titles.
- **Six museum reward pieces** (apron, lens, paw bandana, cat ears, hairpin, wings) are owned, because his museum is complete and the cosmetic strings were already in his inventory.
- Three boosts (Golden Hour, Sunshower, Cat Parade) ran on the test server and were not saved.
- A Celestine seed planted on square 2 did not take, twice, and square 2 is empty; the seed is still in the bag. Not chased, and worth a look (see Cleanup).

**The 8:30 to 8:52 AM session** swapped the companion from VoidWalker to Celestial through the real My cats button to prove the bed's picker, caught a Monarch, an Event Horizon and a Luna Moth (three butterflies in the bag, nothing new in the book) and touched nothing else.

**The 7:35 AM session spent more of James's save than any run so far, and most of it was put back.** Testing the trophies needed a full hall, which meant unlocking every achievement, and the command that does that had no opposite. Written up here in full:

- **Every achievement was unlocked** with the `Trophies` admin command, then **put back**. `RebuildTrophies` was written for exactly this and rebuilt the unlocked list from his own stats: 9 earned, 48 locked again. The nine are `first_plant`, `first_donation`, `museum_10`, `museum_50`, `museum_complete_botanical`, `museum_complete_butterfly`, `museum_complete_catlounge`, `playtime_1h` and `secret_cat_party`, which is the correct derived set.
- **The trophy shelf was filled with 40 and then cleared back to 6.** He had 7 placed before, so **one placement is lost** and he will want to put it back. Which 7 they were was never read before the test, which was the mistake: read a state before overwriting it.
- **2,770 Petals spent**, on a Cat Bed (220), Feeding Bowls (150) and a Cat Tower (2,400). Not refunded, because the three are placed in his garden and are the feature itself. Out of 426,470 it is 0.65 percent.
- **Three cat comforts are placed in the front yard** at grid 2,2 / 4,2 / 2,4. Move or sell them freely.
- **Home level was already 4** before the run, so `HomeUp` changed nothing.

The lesson for the next run: **read a state before an admin command overwrites it**, and prefer a test on a throwaway save. `RebuildTrophies` exists now, so the unlock half of this is recoverable; the placement half is not.

Still outstanding from earlier runs, none of it recoverable:

- **The "Warm Welcome" daily quest is completed and unclaimed.** 200 Petals are sitting there for you.
- From the 6:50 AM run: Petals went 330 to 390 on a Petalune harvest; Petalune discovered and in the museum; one Petalune flower and 10 exp.
- From the 2:08 AM run: 100 Petals, one museum case holding a Sakura Bobtail, and the "Museum Regular" daily moved from 0 to 1 of 2. Your collection book shows the species undiscovered, so the two disagree until you befriend a Sakura Bobtail for real.
- From the 2:00 AM run: 30 Petals, one Starwisp seed and today's gathered patch.
- From the 1:00 AM run: 100 Petals and day 1 of the gift calendar.

## Needs your call

Things measured but deliberately not changed, waiting on James.

### Trade fee percentage

You said 10 to 20 percent on Petal trades. I would use 15. Say the word and it goes in.

### The boost prices, and whether the five are the right five

Built behind `isRealId` so nothing can be bought until you create the products. Suggested, all one number each in `ServerStorage/ServerBoostConfig.lua`:

| Boost | Effect | Suggested |
|---|---|---|
| Golden Hour | double Petals from every harvest | R$79 |
| Sunshower | every garden grows twice as fast | R$79 |
| Cat Parade | cats come three times as often | R$59 |
| Butterfly Bloom | butterflies land three times as often | R$59 |
| Rainbow Rain | double the odds on every cross | R$99 |

Fifteen minutes each, a second buy extends rather than stacks, an hour ahead at most. The buyer's display name is on the banner. Products are 0108 to 0112 in `MonetizationManager.DEV_PRODUCTS` and need the real IDs.

### The Exchange rates

New on December 2, one table in `MonetizationManager.EXCHANGE`. Chosen so a 49 Robux pack is roughly two hours of a starter garden and the 895 pack is a long way short of a Mythic.

| Item | Dewdrops | Gives | Per Dewdrop |
|---|---|---|---|
| Seed pouch | 40 | five random Common or Uncommon seeds | |
| A Rare seed | 150 | one random Rare seed (the cart charges 1,290 to 4,740 Petals) | |
| Petal pouch | 50 | 1,000 Petals | 20 |
| Petal sack | 200 | 4,500 Petals | 22.5 |
| Petal chest | 750 | 20,000 Petals | 26.7 |

At the top pack's rate (5.6 Dewdrops a Robux) a Petal chest is about 134 Robux for 20,000 Petals, which buys most of the fourth row of squares or a Rare seed and change. Worth a second look once active income has been measured (queue item 3).

### Cat slot prices

One at a time, 99, 199, 299, 399, 499 Robux for slots six to ten (1,495 for all five), up by a hundred each. Raised twice at 12:45 PM at James's direction: a slot is a permanent bonus on every system, and 1,000 Robux is only about $3.80 to the developer. The old pass was 149 for two.

### The guest book's reward

A visitor who signs gets **25 Petals**, once per home per day, which is the first thing the game has ever paid for a visit. Modest on purpose, so a tour of eight homes is a couple of hundred Petals and not a job. One number, `SIGN_REWARD` in `GuestBook.server.lua`. The owner gets the name and the welcome card line, which is the point.

### What the wardrobe costs

New content, so no existing price moved. Dewdrops, which players earn free (5 every fifth level, 25 to 100 at wing milestones, 20 for a full gift calendar row) and can buy.

| Piece | Dewdrops |
|---|---|
| Red Collar | 15 |
| Pink Bow, Sky Bandana | 20 |
| Leaf Garland | 25 |
| Cozy Beanie | 30 |
| Sun Hat | 35 |
| Pearl Collar, Flower Crown | 45 |
| Tiny Crown | 60 |

The six museum pieces are not for sale at any price. If you would rather the wardrobe took Robux as well, a Dewdrops pack already does that job.

### What the streak and the finds pay

New rewards attached to a new feature, kept modest and written here as the rule asks. `ServerStorage/HarvestExtras.lua`, one number each.

- **Streak:** harvests within six seconds of each other chain, each link pays 3 percent more, capped at ten links (30 percent). Breaks the moment you stop.
- **Finds:** 6 percent of harvests, plus half your cat luck, turn up something extra: 25 to 75 Petals (40 percent of finds), a Common or Uncommon seed (30), a lost cat toy worth 2 Dewdrops (15), or a journal page (15). The pages go in `journal.pages` and nothing reads them yet; they are the hook for the story layer.

### Whether the home should be dimmer, so the trophies keep their colour

The 25 new trophies carry the right colours in the data and read as cream in game. Checked part by part: a Collection trophy really does hold the lavender accent (176, 158, 232) in 35 places, and a leaf really is green (126, 176, 112). The home's own lighting is what flattens them, at brightness 2.0 with ambient 0.59 and no exposure compensation, which washes every pastel toward white.

That lighting predates the trophies and the six original shapes have always been subject to it. The fix is a number or two, and whether the hall should be warm and washed or cooler so the collection shows is a look question rather than a bug. Bringing ambient down to about 0.40 and brightness to about 1.4 would let the accents through without making it gloomy. **Your call, and nothing has been changed.**

### Whether the Maine Coon slur stays out of the local name screen

`NameScreen` deliberately leaves out the one slur that flattens to "con" once its doubled letter goes, because the per word check would then refuse a cat called **Maine Coon**, which in a game about cats somebody will reasonably want. Roblox's own filter takes that word, which is the sort of judgment it exists to make. If you would rather refuse it locally too and lose the breed name, it is one entry in `BANNED_ALONE`.

### The day now makes a sound

Sound is the one thing in this game nobody has ever actually checked, and one judgment in it is yours. **In the place since 8:30 AM, every path proved, not yet heard by a person.**

| When | Sound | Who hears it | Puff |
|---|---|---|---|
| Juniper pulls his cart up | a handbell, 3 seconds, volume 0.3 | the whole server, flat | gold sparkles and a puff of road dust over the cart |
| The day's cat walks into your garden | a soft meow, under a second, volume 0.4 | just you, flat | pale pink sparkles at its paws |
| You gather the patch by your gate | leaves rustling, cut to 1 second, volume 0.4 | from the patch, so a visitor hears it too | petals in that species' own colour |

Two of the three are deliberately flat rather than positional. The bell is the whole point of the thing: most players are inside their garden when he arrives, and a positional bell would be heard by nobody. **Whether a flat bell across the whole village is warm or intrusive is your call.** If it reads as intrusive, the fix is one word (`positional = true`) in `ServerStorage.WorldCues`, and the volumes are one number each in `SoundController`.

The bell and the rustle are Pro Sound Effects. There is no cat anywhere in that library, so the meow is a community upload (`134699420140804`), which is the one id in the game most likely to be moderated away some day.

Since then the list has grown: the butterfly chime, swing and whiff, a chime on a harvest, a soft pour on watering, a reward note on a find and on a boost starting. All built-in `rbxasset://` files, all unheard.

### The butterfly catch's numbers

All first guesses, in `ServerStorage/ButterflyCatchConfig.lua`, and all one number each.

| What | Value | Why |
|---|---|---|
| Ring period | 1.6 s | Long enough to read on a phone, short enough to feel like a swing |
| Ring meets the butterfly at | 72 percent of the period | So a late tap still has a ring to see |
| Band | 0.06 s per point of `catchDifficulty` | Common 0.30 s, Rare 0.18, Mythic 0.09 |
| Cat luck widens the band by | luck times 1.0 | Your team's 0.38 luck takes a Mythic from 0.09 to 0.124 s |
| Swings | 1, 1, 2, 2, 3, 3 by rarity | |
| Misses allowed | 2 | The second one it leaves |
| Latency tolerance | 0.25 s | The queue said about 0.15; 0.25 covers a phone on wifi. It is also how late a lying tap can be, so lower it if the catch gets cheesed |
| Ready range | 7 studs | |
| Flit | 4 to 6 studs | |

Whether a Mythic at 0.09 s is too tight for a phone is a feel question only a thumb can answer.

### Whether the Legendary cats should carry a picking bonus

Equinox is growthSpeed, Wisteria Spirit is friendshipSpeed and Phoenix Cat is rebirthXp, so none of the three carries harvestBonus, seedBonus or allStats. On the night shift a Legendary picks fast and finds nothing extra, which makes it worse than an Epic for luck while being better for speed. Now that a seed bonus is what grows a player's stock, this matters more than it did this morning. A database content question rather than a bug, so it is yours: one of the three could carry `allStats` instead.

### Whether to widen the merchant's seed pool

The cart stops at Rare. With the new prices an Epic seed would be 8,000 to 20,000 Petals and would become the only way most players ever saw one, which is hybridization's job. One line, `MerchantConfig.SeedRarities`.

### What the cat comforts cost

Set deliberately under the Seating range, because the point of the cheap ones is that a player with one cat and a first harvest behind them can buy a bed. Nothing else in the shop is this cheap.

| Piece | Petals | Rarity | What the cats do with it |
|---|---|---|---|
| Feeding Bowls | 150 | Common | crouch at it, 8 seconds, takes two cats |
| Cat Bed | 220 | Common | curl up asleep, 26 seconds |
| Basket of Yarn | 280 | Common | crouch over it, 11 seconds |
| Scratching Post | 640 | Uncommon | stop by it, 7 seconds |
| Window Perch | 820 | Uncommon | asleep up on the shelf, 22 seconds |
| Cat Tower | 2,400 | Rare | sat up on top, 20 seconds, takes two cats |

The expensive pieces hold a cat longest on purpose, so the money buys something you can see. **Change nothing unless you want to**; these are new content rather than a retune, so no existing price moved.

### What the travelling merchant charges, after the rescale

The markup now goes on the seed's own price rather than on what the grown flower sells for, because every flower has a real seed price and marking up the sell price would charge twice for the same rarity. 4x for Uncommon and 6x for Rare, which lands within a few Petals of what the cart charged before.

| Slot | What | Price |
|---|---|---|
| 1 | An Uncommon hybrid seed | 80 to 204 |
| 2 | A Rare hybrid seed | 1,290 to 4,740 |
| 3 | A Rare or Epic decoration | the listed price, unchanged |

A Rare seed still costs about twice what the grown flower sells for, so buying one can never pay for itself. What it buys is the species, not the Petals, and now that a harvest returns its seed, buying one Rare seed means owning that species for good.

### The hours he keeps

Two rounds a day, six hours each: 04:00 to 10:00 and 16:00 to 22:00 UTC, which in Mountain time is 21:00 to 03:00 and 09:00 to 15:00. Roblox clocks are UTC, so a single window shuts somebody's whole country out for good. One table, `MerchantConfig.Rounds`.

### The cat passing through

Every day one cat species walks into every garden in the game, and is gone tomorrow, and the same cat is also out on the street. The pool is the **sixteen Common and Uncommon cats**, dealt one a day so each gets its day exactly once a fortnight. Those cats give 2 or 3 percent against caps of 35 to 100, and only the five on the team count. The pool stops short of Rare because flowers attracting cats is the thing this game has that no other garden game has. One line, `DailyGardenConfig.CatRarities`.

### The wildflower patch's rewards

Gathering pays **30 Petals and one seed of that species**, once a day, and harvesting that species anywhere pays **half again** for the rest of the day. Three numbers at the top of `DailyGardenConfig`.

### The gift calendar's rewards

A full seven day row pays **1,000 Petals, 20 Dewdrops and three seeds**. **Missing a day collects nothing but wipes nothing**: the row waits rather than resetting, which is the thing that stops a login calendar feeling like a job. Numbers in `GiftCalendarConfig`.

### Scheduled task usage

The economy balance check failed on December 1 because the account hit a usage limit. The hourly build task was a much heavier job than the weekly research ones and may have crowded them out. It is off now.

## Queue

Top of the list is next. Blocked items are skipped, not deleted.

### Layer two: why stay for ten minutes

1. **More reasons to stop and sit.** Sitting works now. Build on it: sitting near a cat draws it over to you, sitting in the garden slowly refills the watering can, sitting by the pond is where the rarest butterflies land.
2. **The fairy's other jobs.** It replants now, which was the big one. The smaller ones are still open: pointing at the next ready flower, finding the cat that wants petting, chirping when a butterfly lands nearby.

### Layer three: the economy

James's rule: cosmetics and convenience may be sold freely, and he has approved selling Petals and letting purchased Petals be traded with a cut. Nothing here should make a paying player's garden better than a patient player's garden, only faster and better dressed. And the automation never trades on the player's behalf.

3. **Measure active play the same way offline was measured.** Petals per minute at levels 1, 10 and 25, against the square prices (105 to 86,250 each), the home expansions (15,000 to 200,000) and the decoration prices. More urgent now: a harvest no longer returns its seed, so a Common square costs its seed every cycle, and a streak pays up to 30 percent more. The open question is whether the fixed costs want moving to match. **Change no price.**
4. **Petal packs and Petal trading with a fee.** Build the trade fee and the Petal side of trading, behind the `isRealId` guard, so only the product IDs are missing. The percentage is waiting on him above.
5. **Region and age gates.** The content questionnaire answers yes to paid random items and paid item trading, so seed packs, the Exchange's seed pouch, Double Luck and Petal trading must hide themselves where Roblox does not allow them. Use the policy service.
6. **Wardrobe, second pass.** Nine bought pieces and six earned ones is a start. The fit numbers were worked out on one species (Celestial, sitting) and want a look on a long cat and a round one. Seasonal pieces that retire with their event are the obvious next set, and the achievement cosmetics (`reward.cosmetic` on a few achievements) could become wear the same way the wing ones did.
7. **More Dewdrop sinks.** With packs of 1,000 and 5,000 the wardrobe (1,060 for everything) is thin. A Dewdrop decoration shelf (lanterns, arches, a koi pond, a greenhouse shell at 150 to 800), museum themes and case styles moved here from Robux, fairy outfits, and a retiring set per seasonal event.
8. **A welcome bundle.** One-time, 79 Robux: 100 Dewdrops and the Red Collar. Every game in the pricing study converts first-time buyers with one of these.

### Layer four: why come back tomorrow

9. **Showcase room in the home.** The player owns 170 meshes worth of collection and only sees it in a book.
10. **Goal pill, second pass.** It knows hybrids, wing milestones, trophies and levels. It does not know the next square (the price is `WorldConfig.PlotPrice`), the next rebirth, a quest one step from done, a journal page, or a museum reward piece the cat could wear. And it should go quiet for a while after a goal is reached, with a small flourish, rather than swapping straight to the next one.

### Layer five: why care at all

11. **The mailbox.** Put a mailbox on every lot. Letters from the Curator, from the fairy, from a neighbour who saw your garden. This is the delivery mechanism for everything in this layer, so it comes first.
12. **The Curator's story, told by him.** The journal (done) is the previous gardener's side of it. The Curator's side, eight to twelve short letters delivered as the museum fills, should agree with what the pages say: the last gardener filled the museum and one spring did not come back, and he gave it all away rather than keep it behind glass for nobody. The ginger cat on the Cat Lounge steps was theirs.
13. **Where the fairy came from.** The mushroom house, the choice of four fairies, and no explanation. The journal says somebody left milk by the mushroom and the squares got watered. Build from that.
14. **Where Juniper goes.** A line of talk on the prompt, changing with the stock. The cheapest story in the game, and he is the obvious person to carry a letter. The journal already has him refusing to say what grows between two flowers.

### Layer six: social

15. **A reason to visit, second pass.** The guest book is the first one. Next: the owner being able to leave a reply, a "most visited" line on the leaderboard, and the welcome card naming the garden worth going to see today.
16. **Watering a friend's garden.** The strongest social hook in cozy games of this kind.

### Blocked

- **Listening pass on everything with a sound.** Three music tracks per area chosen by title, the three day change cues, the butterfly chime, swing and whiff, and now the harvest chime, the pour, the find and the boost note: never heard by a person. Blocked on James. The bell judgment is written up under Needs your call.
- **Trading, gifting and visiting with two accounts.** Blocked on a second account. The boost banner naming the buyer, and another player seeing a title or a dressed companion, are blocked on the same thing.
- **Real game pass and dev product IDs.** Everything in the economy layer can be built and tested without them.
- **Frame rate measurement.** Blocked on a quiet PC. Every December 2 run saw the quality manager drop itself to Low at 14 FPS.
- **Thumbnail and icon.** Blocked on James, or on a direction for what they should show.
- **Proving Roblox's own text filter refuses a slur.** It is a pass through in Studio, so this cannot be checked until the game is on a real server. `NameScreen` covers the obvious cases in the meantime. Now that version 82 is live, James can spot check this himself.

### Products James needs to create

Everything is refused by `isRealId` until the real numbers are in `MonetizationManager`.

| Product | Kind | Suggested price |
|---|---|---|
| Expanded Garden | Pass | R$299 |
| Bountiful Harvest (id 0002, was Auto Harvest) | Pass | R$199 |
| Cat slots 6 to 10 (0114 to 0118) | Product | R$99, 199, 299, 399, 499 |
| Museum Expansion | Pass | R$249 |
| Double Luck | Pass | R$399 |
| VIP Bundle | Pass | R$699 |
| Small Seed Pack, Large Seed Pack, Cosmetic Bundle, Museum Theme | Product | R$49 to R$199 |
| Dewdrops 100, 250, 1,000, 5,000 (0105 to 0107, 0113) | Product | R$49, 99, 325, 895 |
| Golden Hour, Sunshower (0108, 0109) | Product | R$79 each |
| Cat Parade, Butterfly Bloom (0110, 0111) | Product | R$59 each |
| Rainbow Rain (0112) | Product | R$99 |
| Petal packs, three tiers | Product | to be decided |

### Cleanup

- **A refused plant says why in a notice, and a test has to listen for it.** The "square 2" scare of the 9:20 session was a Celestine, which only takes root during a seasonal event; the game said so. The branches that stay silent (slot out of range, slot occupied, seed not owned) are the ones the UI never offers, which is fine, but a `warn` on each would have saved twenty minutes.
- **The hybrid hunch has never fired live.** `_G.HybridHintOnDiscovery` is wired on the new-discovery branch and read, but James has discovered every flower, so no recipe is open on his save and the goal pill never showed a hybrid line either. Easiest check: a wiped save, two Common harvests, and a hunch should land.
- **The goal pill, the titles card and the Boosts shop tab have been seen on a desktop viewport only.** All three are built to the 666 by 374 rules (pill 250 wide at the bottom left, card 360 by 320, tab reuses the pass cards) and none has had a forced-scale measurement.
- **The titles card lists 31 titles and nobody has scrolled it.** Earned first, then locked with where they come from. Worth one look for a row that wraps.
- **A title shows over the head of the player only.** Companions, the fairy and the street cat carry their own tags at different heights; the title sits 2.75 studs over the head and has not been seen next to a fairy's tag on a phone.
- **The wardrobe fit is one species deep.** The head, neck and back numbers were tuned on the Celestial sitting. A Munchkin (short) and a Maine Coon (long) are the two to check, and a cat lying on the bed at home has not been seen dressed at all.
- **The journal's twelve pages are written and shown and nobody has read them in order in game.** James has page 1. Whether the voice holds across all twelve, and whether page 12 lands, is a read-through on a save that has them all; admin has no command to grant pages, which is deliberate.
- **The guest book card is a tall empty card for an owner nobody has visited.** 360 by 300 with one line in it. Fine once there are names; a shorter card when `total == 0` would be kinder.
- **The befriend and catch exp hooks are wired and not fired live.** The harvest path was (10 x 1.3 cat bonus = 13). A new cat or a catch on James's save would show the lump; both need a visitor or a butterfly to be out.
- **Free placement has been seen with 1 x 1 pieces only.** A 2 x 1 piece turned to 45 degrees is proved by the maths, not by eye; the Turn button has been pressed once. The 15 degree steps are only reachable from the server remote today; the toolbar turns by 45.
- **The decoration size went up about 1.9x and nothing else was rescaled to match.** A cat tower is now 9.6 studs wide on a 3 x 3 footprint. If any piece now looks too big beside the cottage (15.6 studs stock), `DecorLayout.Unit` and `Fill` are the two numbers.
- **The cat helpers have been seen to pick once, not watched.** One Petalune picked by a cat and sown again by the fairy on James's save; the notice and the puff on the square were not caught because the pick landed between tool calls. The rate is the overnight rate (his team took about fifteen minutes to earn one pick), which is slow by design; whether it reads as "my cats help" or "nothing happens" is a feel question for a real session.
- **The Exchange and CatSlots tabs have been proved through the remotes and not seen on screen.** Eight tabs now; the tab row may wrap or scroll on a phone.
- **The guest book has never been signed.** The owner's read path, the outside-a-home refusal and the own-book refusal are proved; the signing, the 25 Petals, the owner's live notice and the welcome card line all need a second account.
- **The ready beacon has been seen in a still, not across a garden.** A 5.2 stud Neon column at 0.74 transparency with a slow breath; whether it reads at the far end of a full garden on a phone, or looks like a lighthouse, is a look question nobody has taken.
- **The harvest pop clones the FlowerView on the client when the prompt fires**, before the server has agreed. On a refused harvest (not grown, conditions unmet) the ghost still lifts and shrinks. Harmless and brief, and the server is still the only thing that pays, but a refused harvest could skip the pop if the client checked the `Stage` attribute first.
- **A butterfly has never been seen resting on a flower.** James's garden had nothing in bloom during the test, so every butterfly landed on the grass inside the hedge, which is the fallback path. The flower path reads the `FlowerView` bounding box top of a `Blooming` or `Harvestable` plot and is proved by reading only. Easiest check: plant and grow a square with the admin panel, spawn a Common, and look.
- **The butterfly ring has been measured and posed, not watched.** Its geometry at the hit moment was photographed by posing it, and the real round's timing was read frame by frame. Nobody has watched it close in motion.
- **The net in the hand has never been looked at closely.** It is built from parts and welded to `RightHand` (R15) or `Right Arm` (R6) with a guessed grip offset. Whether it sits in the hand the right way round is a screenshot nobody took.
- **The catch card on a phone is computed, not seen.** 300 by 190 at full scale fits 666 by 374. Worth one forced-scale measurement.
- **The old `AttemptCatch` remote now answers "Ready the net first."** Nothing in the shipped client calls it. It can go once nobody is on a client older than version 88.
- **`ButterflyCatchUI` has no tutorial step.** A "catch your first butterfly" step that teaches the swing would be a good step 13.
- **The companion's bed sinks a Celestial 0.16 studs into the cushion** and a VoidWalker 0.03 above it. It reads as weight on fabric. If a species ever comes out visibly through the base, clamp the drop in `CatPoses`.
- **The six dock icons are raw emoji.** `GardenUI.client.lua` draws the Bag, Book, Museum, Quests, Shop and More buttons as the characters themselves. They want six generated meshes rendered through `MeshPreview`. James has been offered this and has not said yes or no. The wardrobe tiles, the goal pill and the boost badges use emoji too, for the same reason and with the same caveat.
- **Pet naming has never been seen in the UI.** Easiest check: open More then My cats, tap a pencil, type a name, and look at the cat in the garden.
- **The 25 new trophies have been seen but not studied.** Worth one slow walk round a full hall.
- **Nothing counts a cat using a comfort, or a cat asleep in the bed at home.** No quest, achievement or analytics event fires. `AchievementCheck.Increment(player, "dirtFinds", 1)` and `"companionWearOwned"` now fire too, and no achievement reads either stat yet: a "found something in the dirt" and a "dressed your cat" trophy are both one database entry.
- **The replant picker has never been clicked on a real species.** Easiest check: choose a fairy at the mushroom house, then set a square to Petalune and read it back.
- **The offline picking and replanting have never run through a real join.** Easiest check: play, plant a few plots, leave, and rejoin after ten minutes. Now that the game is live James can do this from the real client.
- **Nothing counts a flower picked by a cat.** `pickedByCat` is written on every flower the offline pass puts in the bag, and no quest, achievement or analytics event reads it. Worth closing before launch.
- **The merchant's purchase has never completed against a live save.** Easiest check: buy slot 1 on a wiped save.
- **The street cat's "nothing to win" branch is proved by reading only.**
- **There is no quest or achievement for the cart, the street cat, the cats picking, the fairy sowing or a signed guest book** (`guestBooksSigned`, `guestBookSignatures` and `QuestProgress("VisitHome")` all fire and nothing reads them). A "visit the cart" daily, a "bought from Juniper" achievement, a "met the cat out on the street" one and a "woke up to a full basket" one are all small. A "clean swing on a Mythic" and a "ten in a row" streak achievement belong in the same batch; the swing count is on the catch payload and the streak count is in `HarvestExtras`.
- **Marking an achievement earned may leave its reward still payable.** Befriending one cat on a save where the `Trophies` command had marked everything earned paid 100 Petals anyway. Worth checking before launch.
- **A pet landing just outside the cooldown is easy to fire by accident.** The visitor trust cooldown is 1.5 seconds. Pet a visitor at most `trustNeeded - 1` times.
- **`ReplicatedStorage.Remotes.GetInventory` hangs forever.** `GameInit` creates it as a RemoteFunction and no script sets `OnServerInvoke`. Either give it a handler or delete the line.
- **The grass under the wildflower patch has not been seen since it was changed.**
- **The street cat and Juniper have never been seen standing on the pitch together.**
- **The welcome back card says nothing about the cat, the cart, a boost that is running, or the title you earned.** "Juniper is in town until three, today's cat is out on the street, and somebody has Golden Hour running" is exactly the kind of thing that gets somebody out of the gate.
- **The Admin button sits on the right edge of the merchant card** and on day 7 of the gift calendar. Only James sees it and the panel is being stripped before launch. **It is in the published version**, gated to his UserId.
- Furniture placement inside the home, with the same free placement as the yard.
- Fairy style items. Fairies are cosmetic only and have no wardrobe; the companion has one now, which makes the gap more visible.
- Move or turn a placed decoration from the UI. `MoveDecoration` and `RotateDecoration` exist on the server and are proved; the toolbar only places and removes today.
- Voidbloom's "no decoration nearby" rule is in the database but never enforced. **The cat comforts make this live**: a player who buys a bed for their cats may be unknowingly blocking a Voidbloom.
- Walk the invisible walls on foot, looking for gaps.
- **40 trophy spots for 57 achievements.** Either the Hall of Fame gains spots or the player chooses, which is what happens today.
- Notifications stack up and run off the right of the screen when several arrive at once. A boost starting now adds one for everybody in the server at once.
- `MeshPreview` has not been measured on a phone. A Collection Book page draws 32 viewports at once.
- Garden chairs, stools and hammocks are in the seating lists but none were in the world during testing.
- The companion cat passes through walls and furniture rather than walking around them.
- `ReplicatedStorage/RemoteSetup.lua` is a dead early draft that nothing requires.
- The More menu has ten rows now (Titles was added) and scrolls on a phone.

## Done

- Dec 1: Museum rebuilt as a rotunda, four halls and four arched galleries, cases facing their walls.
- Dec 1: Homes with achievement trophies and four Petal-paid expansions that also grow the cottage on the street.
- Dec 1: Street dressed with arch, carts, bunting, fountain, lamp baskets, balloons and windmills.
- Dec 1: Ambient petals by day, fireflies at night, both off indoors and under Reduced Motion.
- Dec 1: Cat teams of five, chosen in More then My cats. Only team cats give bonuses.
- Dec 1: Museum fills itself on discovery. Nothing is handed over, and old donations were returned once.
- Dec 1: Lo-fi music per area with crossfades.
- Dec 1: Watering needs water. A can of six pours, refilled at a well in the garden.
- Dec 1: Windmills seated on hilltops with a check that reports the slope under each one.
- Dec 1: Blossom trees shedding petals.
- Dec 1: Species card describing any flower, cat or butterfly.
- Dec 1: Ambient butterflies, purely decorative.
- Dec 1: Countryside of boulders, ponds, log piles, hay bales, berry bushes, field walls and woodland clumps.
- Dec 2: `ReplicatedStorage.MeshPreview`. Real turning 3D models everywhere species or shop items are listed. Undiscovered species show as blacked out silhouettes of their real shape.
- Dec 2: Seeds and sprouts carry the colour of the flower they will become.
- Dec 2: Level up showcase, with one undiscovered species turning beside the new level.
- Dec 2: Levels pay 50 Petals per level, a seed of the best rarity that level has earned, and 5 Dewdrops every fifth level.
- Dec 2: Sitting. 38 places to sit across the gardens, street, park, museum and homes.
- Dec 2: Petting a cat floats real hearts off it, gold and bigger when the cat decides to stay.
- Dec 2: Companion cats. Any cat you have befriended trots at your heel everywhere.
- Dec 2: **Welcome back card.** Joining after ten minutes or more away opens a card of what happened overnight, with the rarest flower turning in the middle and the streak line first.
- Dec 2: **Seven day gift calendar.** Today's box open and pulsing, tomorrow's marked, the week prize at the end. Missing a day collects nothing and wipes nothing.
- Dec 2: **A garden that changes overnight.** A patch of five wildflowers comes up just inside your gate each morning, of one species dealt from the day number so every server agrees. That species pays half again all day.
- Dec 2: **A cat passing through.** One cat species walks into every garden in the game for that day and is gone tomorrow. It does not have to be attracted by a flower, so a brand new player still has a cat to meet.
- Dec 2: **The travelling merchant.** Juniper the Pedlar parks a handcart on the pavement twice a day with three things the shop does not sell. A signpost stands on the pitch while he is away.
- Dec 2: **The day's cat, out on the street.** The same cat, one body for the whole server, padding about near the pitch. Petting it out there builds the same trust.
- Dec 2: **The shut cart says what he is bringing.** The signpost names the rarities and the decoration a day ahead.
- Dec 2: **A sound and a puff when the day changes over.** A handbell when Juniper pulls up, a soft meow and sparkles when the day's cat walks in, a rustle of leaves and petals when you gather the patch. Every recipe checks `ok`, each fired on a live server with its anchor and emitters in the world, and the client played all three. **Not yet heard by a person.**
- Dec 2: **Rarity pays.** Petals per hour of growth was nearly flat: Common averaged 234 an hour and Legendary 514, and Rare at 261 was actually worse per hour than Uncommon at 307. Now the curve rises and no per hour inversion is left anywhere.

  | Rarity | Petals an hour | Sell | Seed |
  |---|---|---|---|
  | Common | 332 | 10 to 30 | 3 to 9 |
  | Uncommon | 466 | 70 to 170 | 22 to 54 |
  | Rare | 685 | 620 to 2,250 | 215 to 790 |
  | Epic | 997 | 5,400 to 13,000 | 2,050 to 4,950 |
  | Legendary | 1,387 | 30,000 to 73,000 | 12,500 to 30,500 |
  | Mythic | 1,778 | 115,000 to 141,000 | 52,000 to 63,500 |

  No flower pays less than it did, and Petalune is still 10 so a new player's first harvest is unchanged. Seed prices existed for 8 of 32 flowers and now exist for all 32. The merchant was repointed at the seed price.

- Dec 2: **Cats pick the garden while you are away.** A flower that finished growing while you were out gets picked by a cat on your team and goes in your bag. Rarer cats work faster and are luckier, capped at the live 35 percent. Maths in `ServerStorage/CatHarvestConfig.lua`, taking its random source as an argument.

- Dec 2: **The fairy sows again, square by square.** Out of seeds already in the bag, the same species it lifted. Each square carries a standing order: sow what was lifted, leave bare, or always a named species. The picker is reached from the Replant order prompt and from the seed picker. Rule in `CatHarvestConfig.OrderFor`.

- Dec 2: **The cats work, they do not trade.** The offline pass no longer pays a single Petal. A night's production is flowers in the bag and squares sown again, and the card says both.

- Dec 2: **A harvest returns its own seed.** Planting is seed neutral, so a stocked garden keeps running and seeds are what you buy to make the garden bigger. Thirty simulated nights held the bag level with no cat luck and grew it to 248 with a seed cat. Seasonal variants are the one exception.

- Dec 2: **Cat comforts, six pieces of cat furniture the cats actually use.** A garden cat heads for a free comfort 45 percent of the time and settles into the pose that piece asks for. Proved in game over two playtests.

- Dec 2: **Name your pets.** A pencil on every row of the My cats panel. `ServerStorage.NameScreen` in front of Roblox's filter, which is a pass through in Studio. Seventy four good names pass, sixty five attempts are refused.

- Dec 2: **A trophy per achievement.** 25 little scenes behind 57 achievements, with the six category shapes as the fallback.

- Dec 2: **Admin `RebuildTrophies` and `ClearShelves`.** The opposites of `Trophies`.

- Dec 2: **Version 82 published.** James's call, done at 8:16 AM from his screen. First publish since version 40.

- Dec 2: **The companion's bed.** A wicker bed beside the sofa arm in every living room. The cat that walks with you trots to it, hops up and lies down with a slow breath; tap the bed and the picker opens (now the wardrobe, when a cat is out). Poses in `ServerStorage/CatPoses.lua`, shared with the garden cats.

- Dec 2: **Butterfly catching is a real minigame.** A butterfly lands on a grown flower and waits. Ready the net, a ring closes over 1.6 seconds, tap inside the gold band. Band by rarity, widened by cat luck; one to three swings by rarity with a flit between; two misses and it leaves. The server runs the clock, `ButterflyCatchConfig.Judge` is pure and proved with `lupa` and then live.

- Dec 2: **Juice on the core actions.** Harvesting pops the Petal count up through the numbers with a "+N" floating off it, lifts a ghost of the flower spinning and shrinking off the plot, bursts petals in the flower's colour and rings a chime. Watering sparkles blue at the plot with a soft pour. A plot that comes ready carries a tall soft Neon beacon that breathes, visible across the garden, with sparkles at its foot. Dewdrops float too. Three cues in `WorldCues` (`flowerHarvested`, `plotWatered`, `dirtFind`), `plotPosition` in the engine so a cue lands on the right square, `GardenJuice.client.lua` for the pop and the breath.

- Dec 2: **Sprouts and buds you can tell apart by rarity.** No ghost silhouettes, by James's rule: the shape says the tier, not the species. A Common sprout is two leaves; Uncommon and Rare three; Epic and up four, with a Neon tip from Legendary. A bud gains sepals from Rare, a teardrop shape and a lit tip from Legendary, and a faint glow in the rarity colour from Rare. The `Rarity` attribute is set on the plot while planted. Growth time already scales by rarity (Common 2 to 5 minutes, Uncommon 10 to 20, Rare 1 to 3 hours, Epic 6 to 12, Legendary 1 to 2 days, Mythic 3 days), which is what James meant by rarer flowers taking longer, so the harvest itself stays instant.

- Dec 2: **Harvest streaks and finds in the dirt.** Harvests within six seconds chain; each link pays 3 percent more, capped at ten, shown in a pill under the Petal count that swells with every link and fades when the chain is left to break. Six percent of harvests (plus half your cat luck) turn up something extra: 25 to 75 Petals, a Common or Uncommon seed, a lost cat toy worth 2 Dewdrops, or a journal page into `journal.pages`. Told by a notice and a gold burst at the plot. Maths in `ServerStorage/HarvestExtras.lua`, random source as an argument, proved with `lupa` and then through twelve real harvests (streak climbed to x10 at +27 percent, two finds: 48 Petals and journal page 1).

- Dec 2: **Server boosts.** Five, bought by one player for everyone in the server, 15 minutes each, extending rather than stacking, an hour ahead at most: Golden Hour (x2 Petals), Sunshower (x2 growth, banked by moving `plantedAt` every 30 seconds), Cat Parade (x3 cat visits), Butterfly Bloom (x3 butterflies), Rainbow Rain (x2 hybrid odds). A banner slides in naming the buyer, countdown badges sit in the top row gap, a Boosts tab in the shop lists them, and a gold burst goes up where the buyer stands with a reward note for the whole server. Products 0108 to 0112 behind `isRealId`; admin `Boost <key>` lights one for testing. `ServerBoostConfig` proved with `lupa`; then live: a Petalune paid 26 instead of 13 under Golden Hour, Sunshower banked 240 seconds of growth over 228 real seconds, a second buy extended 15 to 30 minutes, a bad key was refused, badges and banner drew, the shop tab listed five with no product IDs.

- Dec 2: **The companion's wardrobe.** Nine pieces for Dewdrops (Red Collar 15, Pink Bow 20, Sky Bandana 20, Leaf Garland 25, Cozy Beanie 30, Sun Hat 35, Pearl Collar 45, Flower Crown 45, Tiny Crown 60) plus six earned at museum wing milestones (Botanist Apron, Botanical Lens, Paw Print Bandana, Cat Ear Headband, Butterfly Hairpin, Butterfly Wings on a new back slot), all built from parts in the cat's own frame so they sit on any species and shown on the companion to everyone. The cat bed opens a dress-up card when a cat is out ("Dress up or change cat"), with Head, Neck and Back rows, Change cat in the title bar, tap to wear and two taps to buy. Saved as `companionWear`; wing cosmetic strings already in the inventory count as owned, so the rewards are retroactive. Proved through the real remotes and the real card by clicking tiles: a two-tap buy took 20 Dewdrops and put the bow on, a tap swapped it for the crown, and the cat was photographed with crown and collar, then with ears, apron and wings. Also fixed on the way: the companion never restored for a player already in the server when `CompanionCat` started.

- Dec 2: **The come-back-tomorrow layer.** Four things. A **goal pill** in the bottom left showing the nearest thing worth doing (a hybrid you can already try, the next wing milestone, the trophy closest to unlocking, the next level) with a thin progress line, tap to cycle, x to tuck away; `NextGoal.server.lua`, refreshed every 30 seconds. A **hybrid hunch**: the first time a discovery completes both parents of a hybrid you have not grown, a notice names the pair and any condition ("at night", "with space around them"), once per recipe, kept in `hybridHints`. **Titles**: the `title` fields that achievements and wing milestones have always carried are finally handed out, shown in gold over your head, picked under More, Titles, with the locked ones listed beside where they come from; `PlayerTitles.server.lua` backfills from what a player already earned. And **museum wing rewards the cat wears**: the six wing cosmetics became wardrobe pieces (above). Proved live: three goals ranked right on James's save with the pill drawn and its bar at 60 percent, nine titles backfilled with Cat Whisperer over his head, `SetTitle` refusing an unearned one, all six reward pieces owned on join.

- Dec 2: **Land sold a square at a time.** At James's direction. Slot order, a quarter of the old row price ramped across the row (105, 120, 130, 145 for row one), so eight rows total 583,530 against the old 583,500. Without the pass the garden stops at 32; the Expanded Garden pass sells room for eight more (rows nine and ten at 450,000 and 600,000, continuing the curve) rather than eight free squares. Old saves read `landRows` as four squares a row. The sign says the next square's number and price, and its prompt is always-show now, which it had to be: a plot prompt was always nearer and won. Proved live: 11 squares to 12 for 145, 12 to 13 for 425, the sign and prompt moving on each time, and the cap message with no pass.

- Dec 2: **The seed return on harvest withdrawn.** At James's direction, over the morning's own decision: "makes perma AFK possible". Gone from the hand harvest and the cats' overnight pick together; the cats' seed bonus spare stays. Proved live over three Petalune cycles: seed count down one per plant and unchanged by the harvest (one spare from a seed cat on the first, with its notice).

- Dec 2: **Juice, second pass.** A seed going in turns a little earth at the square (silent; the planter's device already plays the dig). An ordinary visitor walks in on a silent puff, and the passing cat keeps its meow. Reaching a garden level sends a ring of gold up around the player for anyone in the garden to see. Petting a cat that already lives here floats hearts again; it only did while the cat was being won over. `WorldCues.Check` now accepts `sound = false` as deliberately silent.

- Dec 2: **The journal.** `ReplicatedStorage/JournalPages`: twelve pages of the previous gardener's journal, one per find in the dirt, which between them say that the museum was full once and its gardener did not come back one spring, that the Curator gave it all away rather than keep it for nobody, that something in the mushroom house waters the squares if you leave milk, that the pedlar will not say what grows between two flowers, and, on the last page, to tell the Curator it was you. A Journal tab in the Collection Book shows the found pages on parchment and the rest as a line each, with the progress bar counting pages. Once all twelve are found the dirt gives Petals in their place. Seen in game with page 1 open.

- Dec 2: **Seed shop: Commons and Uncommons, five at a time, and nothing rarer.** Found and fixed on the way: since the 6:05 rescale gave every flower a seed price, the shop had been listing all 32, Mythics included, because the shelf was anything with a price. `FlowerDatabase.ShopRarities` decides now: Common and Uncommon over the counter, Rare at the cart, the rest hybrid only. Each seed card has a second button for five, and `BuySeed` takes a count of 1 or 5. Proved live: 16 on the shelf, five for 20, a count of 7 falls back to one, a Mythic seed refused.

- Dec 2: **Decorations go anywhere.** At James's direction, the grid is gone: tap any spot on the lawn, turn the piece, place it, with a 1 x 1 piece now 3 studs wide instead of 1.6. The rules live in one pure module (`DecorLayout`) shared by the server and the ghost, so the hint on the ghost is the server's own refusal reason. Old grid placements keep their spots.

- Dec 2: **Music that does not stop.** A watchdog in `SoundController` restarts, skips or advances the zone track, and every zone track loops.

- Dec 2: **The guest book.** A lectern with an open book and a quill between the home plans and the garden door. A guest signs once a day and gets 25 Petals for the visit; the owner reads the names ("Name, 2 hours ago"), hears about a signing live, and sees "Name signed your guest book" on the welcome back card. Saved on the owner as `home.guestBook` (newest first, capped at 40) and on the visitor as `guestSignings` by day. The prompt is made per device, Read for the owner and Sign for a guest, always-show because the door and the plans board are within reach. Owner path and every refusal proved live; the signing itself waits on a second account.

## Log

One entry per run: the time, the item taken, what changed, the commit, and the place version saved.

- Dec 1, late: queue rewritten around the four layers of the loop. Place at version 45.
- Dec 1, late: mesh previews everywhere, themed seeds and sprouts, level up showcase. Commit be87e92. Place at version 46.
- Dec 1, late: sitting, cat hearts, level rewards. Commit 384ce43. Place at version 47.
- Dec 2, around midnight: companion cats. Commit cdeff05. Place at version 48.
- Dec 2, 12:30 AM: welcome back card, offline earning and reporting moved into one testable module, two offline bugs fixed, offline income measured with nothing changed. Commits 718c2a5 through 494f3dd. Place at version 52.
- Dec 2, 1:00 AM: **seven day gift calendar.** Commits 1206c4f, 5bea031, bbaa465. Place at version 54.
- Dec 2, 2:00 AM: **a garden that changes overnight.** Commits cb705ca, d66d5b4, 38ff042. Place at version 56.
- Dec 2, 2:08 AM: **a cat passing through.** Commit f96b6f2. Place at version 57.
- Dec 2, 3:42 AM: **the travelling merchant.** Commits d4dbc44 through f16b280. Place at version 61.
- Dec 2, 4:41 AM: **the day's cat out on the street** and **the shut cart saying what he is bringing.** Commits 1a56824 through 030e593. Place at version 65.
- Dec 2, 5:42 AM: **a sound and a puff when the day changes over**, built and not playtested because a second session was live. Commits `0d22468` and `5fc0459`. Place not touched.
- Dec 2, 6:05 AM, with James awake: **rarity pays** and **cats pick the garden while you are away.** Commits 4e27e8a through f14bd90. Place at version 69.
- Dec 2, 6:25 AM, with James awake: **the fairy sows again, square by square.** Commits 0e2ebe8 through c1e4792. Place at version 72. The hourly task was switched off at 6:10 AM.
- Dec 2, 6:50 AM, with James awake: **the cats work but do not trade**, and **a harvest returns its own seed.** Commits 8d85cf5 and 2b78bcc. Place at version 74.
- Dec 2, 6:55 AM, with James awake: no build. The companion's bed added to the queue at his request.
- Dec 2, 7:35 AM, with James awake: **cat comforts**, **pet naming** and **a trophy per achievement.** Six bugs fixed. One mistake, written up under What the last run spent. Commits 4975a24 through 7aedd98. Place at version 82.
- Dec 2, 8:16 AM, with James awake: **version 82 published to Roblox** at his request, from his own screen. Butterfly catching added to the queue at his request.
- Dec 2, 8:30 AM, James at work: **the day change cues synced and verified**, minus the listening. Place at version 83.
- Dec 2, 8:35 AM, James at work: **the companion's bed.** Commits 9eba3a5 and 59f6e65. Place at version 85.
- Dec 2, 8:52 AM, James at work: **butterfly catching as a real minigame.** Commits 760277f, c8f6137 and 2a76c5e. Place at version 88.
- Dec 2, 9:00 AM, James at work: he asked for six things in one message: the juice, per-rarity sprout and bud shapes (no ghost silhouettes), streaks and finds, server boosts, companion cosmetics for Dewdrops, and the come-back-tomorrow layer. Growth time already scaling by rarity settled his "takes longer to harvest" point, so the harvest stays instant.
- Dec 2, 9:20 AM, James at work: **juice on the core actions**, **rarity shaped sprouts and buds**, and **harvest streaks and finds in the dirt** (old queue items 1, 2 and 3). New files `ServerStorage/HarvestExtras.lua`, `StarterPlayerScripts/GardenJuice.client.lua`, `StarterPlayerScripts/HarvestStreakUI.client.lua`; `GardenRenderer` gained the tier shapes, glow and beacon; `FlowerGrowthEngine` gained the cues, the streak and the find; `GardenUI` counts the Petals up; `WorldCues` gained three cues; `GameInit` the `HarvestStreak` remote. Proved with `lupa` and then through twelve real Petalune harvests. Commit fa99117. Place at version 90.
- Dec 2, 9:33 AM, James at work: **server boosts** (old queue item 6). New files `ServerStorage/ServerBoostConfig.lua`, `ServerScriptService/ServerBoosts.server.lua`, `StarterPlayerScripts/ServerBoostUI.client.lua`; hooks in `FlowerGrowthEngine` (pay and hybrid odds), `CatSpawner`, `ButterflySpawner`; products 0108 to 0112, a receipt branch and a Boosts tab in `MonetizationManager` and `ShopUI`; `boostStarted` cue; admin `Boost`. Proved live as written up under Done. One test artefact learnt: the saved `growthStage` string never changes, read the plot's `Stage` attribute. Commit bfa0c6f. Place at version 91.
- Dec 2, 9:41 AM, James at work: **the companion's wardrobe** (old queue item 9). New files `ServerStorage/CompanionWearConfig.lua`, `ServerScriptService/CompanionWear.server.lua`, `StarterPlayerScripts/CompanionWearUI.client.lua`; `CompanionCat` dresses the cat on spawn and now restores it for players already in; `HomeController`'s bed prompt opens the card when a cat is out; three remotes, two rate limits, `WearCard` skipped by the theme. Fit tuned over three photographs (the first collar sat across the eyes). Commits 8c43161 and a49ecd0. Place at version 93.
- Dec 2, 9:47 AM, James at work: **the come-back-tomorrow layer** (old queue items 13, 14 and 15). New files `ServerScriptService/NextGoal.server.lua`, `ServerScriptService/PlayerTitles.server.lua`, `StarterPlayerScripts/GoalPillUI.client.lua`, `StarterPlayerScripts/TitlesUI.client.lua`; six reward pieces and a back slot in `CompanionWearConfig`; `MuseumSystem` and `AchievementSystem` grant titles and tell the wardrobe; `FlowerGrowthEngine` calls the hunch on a new discovery; Titles row in the More menu; three remotes, two rate limits. Four fit commits on the wings and ears, two of them because a thin Ball part renders as a dot. Commits 91716fe through abe7a83. Place at version 96. **Not published.**
- Dec 2, 9:58 AM, with James awake: he asked for the five items proposed (plot bug, juice second pass, journal reader, seed shop, a reason to visit) and made two rule changes: land bought a square at a time with the pass as more room, and the seed return on harvest withdrawn.
- Dec 2, 10:05 AM: **land sold a square at a time** and **the seed return withdrawn**. `WorldConfig` gained `PlotsBought`, `GetPlotCap`, `PlotPrice` and two more row prices; `GardenLotManager` buys a square, says the next price, and its sign prompt is always-show with a click; `FlowerGrowthEngine` and `CatHarvestConfig` no longer return a seed; admin `Squares <n>`. Three things found: the land prompt had never been pullable from inside a garden (exclusivity), a 0.2 s hold on a 0.6 s prompt does nothing, and "square 2" was a Celestine outside its event. Commits ce3cf6f through e38c76c. Place at version 98.
- Dec 2, 10:12 AM: **juice, second pass.** Three cues (`seedPlanted`, `catArrives`, `levelUp`), hooks in `FlowerGrowthEngine`, `GardenCatRenderer`, `LevelUpShowcase` and `CatSpawner` (`_G.OnCatPetted`), `WorldCues.Check` accepting `sound = false`. Proved live: the planting puff anchor appeared, two hearts floated off a befriended Peach Munchkin through the real remote. Commits 2103653 and 80f2a6d. Place at version 99.
- Dec 2, 10:16 AM: **the journal.** New `ReplicatedStorage/JournalPages.lua`; `CollectionBookService` sends the count; `GardenUI` gained the Journal tab, parchment cards and the page progress bar; `FlowerGrowthEngine` caps the pages at twelve and pays Petals after. Seen in game. Commit c077c95. Place at version 100.
- Dec 2, 10:20 AM: **seed shop.** `FlowerDatabase.ShopRarities` and `GetShopFlowers` filtered by it; `BuySeed` takes a count; `ShopUI` seed cards have a five button and taller cells. Proved live through the remotes and seen on screen. Commit f95d505. Place at version 101.
- Dec 2, 10:25 AM: **the guest book.** New `ServerScriptService/GuestBook.server.lua` and `StarterPlayerScripts/GuestBookUI.client.lua`; the lectern in `build-scripts/HOME_INTERIOR.lua` and the builder re-run; `HomeController` makes the per-device prompt (and the bed's is always-show now too); `WelcomeBackReport` and `WelcomeBackUI` carry the new guests line; two remotes, one rate limit. Owner path and refusals proved live, the card seen. Commits aa0ae23 and a797397. Place at version 102. **Not published.**
- Dec 2, 12:19 PM, with James awake: pricing study (Grow a Garden, Pet Simulator 99, Adopt Me, Fisch, Fish It, Steal a Brainrot, Break a Lucky Block). He chose Grow a Garden's pack curve and bigger numbers, opened Dewdrops to a little gameplay, made the cats' picking free with production as the pass, and asked for cat slots one at a time up to five.
- Dec 2, 12:33 PM: **Dewdrops rescaled.** Packs 100/250/1,000/5,000 at 49/99/325/895 (new product 0113); 97 Dewdrop numbers across nine files multiplied by four, level rewards 20 every fifth, wardrobe 60 to 240. Commit b649053. Place at version 103.
- Dec 2, 12:41 PM: **cat helpers, Bountiful Harvest, cat slots, the Exchange.** New `ServerScriptService/CatHelpers.server.lua`; `CatHarvestConfig.Harvest` takes options (minSeconds, readyBefore, speed); `CatSpawner` team limit from `catTeam.extraSlots` with `_G.GetCatTeamLimit`; `MonetizationManager` gained `BountifulHarvest`, `CatSlot1` to `5`, `EXCHANGE`, a `BuyExchange` remote and `CatSlots` and `Exchange` tabs; `FlowerGrowthEngine` pays the pass; `ShopUI` draws Dewdrop-priced cards. Proved through the remotes: seed pouch and Petal pouch bought, unknown key refused, slot 6 at 49 listed, team limit 5, one Petalune picked by the cats and sown again. Commit 0078c18. Place at version 104. **Not published.**
- Dec 2, 5:25 PM, James at his desk: **music watchdog** (`SoundController`: looped tracks, skip after twelve seconds unloaded, restart a stopped track, advance a multi-track zone before the end). Commit b48938b. **Free decoration placement** (new `ReplicatedStorage/DecorLayout.lua`; `GardenDecorationSystem` rewritten around it with migration from the grid; `GardenDecorRenderer` draws from studs at `Unit` 3.2; `DecorationUI` rebuilt around a raycast tap, a Turn button and a real-mesh ghost). Proved with `lupa`, then live through the remote (cottage, plot, off-land, bad angle and overlap all refused with their reasons; a birdbath placed at 45 degrees) and through the UI (two refused taps with the right hints, one accepted). Commits 42ba34f and 3e62fa2. Studio was reopened, new instance id `8e63e176-b78e-4727-b06e-ec4f1dc343aa`. Place at version 111. **Not published.**
- Dec 2, 12:58 PM: **exp retune** (new `ServerStorage/ExpConfig.lua`, `_G.AddGardenExp` in `FlowerGrowthEngine`, hooks in `CatSpawner` and `ButterflySpawner`). Commit 0a80fb1. **Cottage exterior validated** at level 4 on the lot (no change needed). **Decorating validated and tidied**: real mesh ghost on a pad, brighter tiles, state-following hint, Decorate button in the shop's Decor tab, a notice on buying a piece. Commits c93c6a9 and a44b922. Place at version 108. **Not published.**
