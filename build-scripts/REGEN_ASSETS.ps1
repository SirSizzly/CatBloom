# CatBloom asset regeneration: ONE pass, no cleanup, no loop.
# Regenerates only the ServerStorage meshes (old phases 11 to 19).
# Safe to rerun: an asset that already exists is skipped.
# Stops by itself after 3 failures in a row, so it cannot burn tokens
# when the Roblox account or the generation service is refusing requests.

$ErrorActionPreference = "Continue"
$f = "--dangerously-skip-permissions"
$place = Join-Path $PSScriptRoot "CatBloom.rbxlx"
$script:fails = 0
$script:made = 0
$script:skipped = 0
$script:n = 0
$failWords = "Unable to trigger|moderated|Forbidden|hit your|usage credits|couldn.t|could not|failed"

# Backup the place file before touching anything
if (Test-Path $place) {
    $bdir = Join-Path $PSScriptRoot "backups"
    New-Item -ItemType Directory -Force -Path $bdir | Out-Null
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    Copy-Item $place (Join-Path $bdir "CatBloom_$stamp.rbxlx")
    Write-Host "Backup saved: backups\CatBloom_$stamp.rbxlx"
}

function Save-Place {
    claude -p "Connect to Roblox Studio via MCP. Save the place. Do not delete or change anything." $f | Out-Null
    Write-Host "  (place saved)"
}

function Gen($name, $desc) {
    $p = "Connect to Roblox Studio via MCP. First check whether ServerStorage already has a child named $name. If it does, change nothing and reply with exactly: SKIPPED. Otherwise use generate_mesh: $desc Name it $name and place it in ServerStorage. Never delete anything. If generation fails, reply with exactly: FAILED and the error text. If it succeeds, reply with exactly: CREATED."
    $r = (claude -p $p $f | Out-String)
    if ($r -match "SKIPPED") { $script:skipped++; $script:fails = 0; Write-Host "    skipped (already exists)" }
    elseif ($r -match "CREATED" -and $r -notmatch "FAILED") { $script:made++; $script:fails = 0; Write-Host "    created" }
    else {
        $script:fails++
        Write-Host "    FAILED: $($r.Trim().Split("`n")[0])"
        if ($script:fails -ge 3) {
            Write-Host "`n3 failures in a row. Stopping so no tokens are wasted."
            Write-Host "Created: $script:made  Skipped: $script:skipped"
            if ($script:made -gt 0) { Save-Place }
            exit 1
        }
    }
    $script:n++
    if ($script:made -gt 0 -and ($script:n % 10) -eq 0) { Save-Place }
}

Write-Host "=== CatBloom asset regeneration (single pass) ==="
Write-Host "Started: $(Get-Date)"
# PHASE 11: SPECIAL ITEMS (15 min)
# ============================================================
Write-Host "`n=== PHASE 11: COLLECTIBLE ITEMS ==="

$items = @(
    @("Item_SeedPacket", "colorful seed packet, paper envelope with printed flower illustration and decorative border, 0.5x0.1x0.7 studs"),
    @("Item_CollectionBook", "leather-bound collection book, brown leather with embossed gold flower on cover, brass clasp, aged pages visible, 1.2x0.4x1.5 studs"),
    @("Item_GardenTools", "set of cute garden tools in a tin bucket, small trowel fork and pruners with wooden handles, 1.5x1.5x2 studs"),
    @("Item_PetalCoin", "golden petal coin, circular with embossed five-petal flower design, slight shine, 0.6x0.6x0.1 studs"),
    @("Item_DewdropGem", "teardrop-shaped crystal gem, translucent sky blue with internal light refraction, 0.4x0.4x0.6 studs"),
    @("Item_ButterflyNet", "butterfly catching net, long smooth wooden handle, circular frame with delicate white mesh net, 1x1x4.5 studs"),
    @("Item_TreasureChest", "small ornate treasure chest, dark wood with gold corner brackets and clasp, slightly ajar with warm glow from inside, 2x1.5x1.5 studs"),
    @("Item_MusicBox", "cute wind-up music box, pastel pink wood with golden flower on lid, tiny dancing butterfly figure inside, 1.2x1x1.2 studs"),
    @("Item_CatTreat", "small fish-shaped cat treat, golden-brown baked with tiny sparkle, 0.5x0.2x0.3 studs"),
    @("Item_GardenMap", "rolled parchment garden map tied with red ribbon, wax seal, slightly unfurled showing illustrated garden layout, 0.4x0.4x1.2 studs")
)

foreach ($it in $items) {
    Write-Host "  $($it[0])..."
    Gen $($it[0]) "$($it[1]), low-poly pastel cartoon."
}

# ============================================================
# PHASE 12: ALL 32 FLOWERS (90 min)
# ============================================================
Write-Host "`n=== PHASE 12: ALL 32 FLOWERS ==="

$flowers = @(
    @("Flower_Petalune", "soft pink petals cream center, five-petal rosette slightly cupped, bright green stem two leaves, 2x3 studs"),
    @("Flower_Sunbright", "warm golden yellow darker amber center, daisy-like many thin radiating petals, green stem, 2x3 studs"),
    @("Flower_Dewdrop", "light sky blue translucent tips, bell-shaped hanging downward curved green stem, 2x3 studs"),
    @("Flower_Cloverbloom", "mint green tiny white spots, dense clustered pompom clover bloom short sturdy stem, 2x2.5 studs"),
    @("Flower_Puffrose", "pale lavender dusty pink edges, dense rounded cloud-like bloom, 2.5x3 studs"),
    @("Flower_Honeyveil", "rich amber graduating to white tips, layered trumpet wide mouth, 2x3 studs"),
    @("Flower_Mossbell", "deep forest green rust stamens, three small drooping bells cluster, 2x2.5 studs"),
    @("Flower_Coralbud", "salmon pink coral orange, tight spiral bud partially unfurled, 2x3 studs"),
    @("Flower_Starwisp", "white blue-silver shimmer edges, six-pointed star thin delicate petals luminous, 2.5x3 studs"),
    @("Flower_Frostbell", "ice blue to crystal white, elongated bell jagged crystalline edges translucent, 2x3 studs"),
    @("Flower_Embervine", "deep orange to red glowing veins, multiple flame flowers on twisting vine, 3x3 studs"),
    @("Flower_TwilightRose", "deep purple to dusty pink dark center, classic rose spiraled petals, 2.5x3 studs"),
    @("Flower_VelvetOrchid", "rich magenta gold speckles, exotic orchid large petal two wings, 2.5x3.5 studs"),
    @("Flower_Windchime", "seafoam green silver stems, tiny bells hanging from branching stems, 3x3.5 studs"),
    @("Flower_HoneydewLily", "pale yellow-green dewdrop markings, wide lily recurved petals, 3x3 studs"),
    @("Flower_Blushpetal", "white center to deep rose tips, large open bloom ruffled edges, 3x3 studs"),
    @("Flower_Moonpetal", "silvery white pale blue glow pearlescent, lotus layered floating petals magical, 3x3.5 studs"),
    @("Flower_Crystalbloom", "transparent prismatic rainbow refractions, geometric angular crystal petals, 3x3.5 studs"),
    @("Flower_Duskbloom", "deep indigo tiny gold star flecks, large cup bloom night sky, 3x3.5 studs"),
    @("Flower_Cinderflare", "black ember-orange crackling veins glowing tips, spiky dahlia pointed, 3x4 studs"),
    @("Flower_Mistwalker", "pale grey-white lilac, wispy formless fading edges ghostly, 3x3 studs"),
    @("Flower_CoralreefDahlia", "blues coral pinks concentric rings, dense dahlia spiraling petals, 3.5x3.5 studs"),
    @("Flower_AuroraBlossom", "shifting green blue purple pink aurora, large open translucent petals, 4x4 studs"),
    @("Flower_Dreamweaver", "soft lavender golden threads, multi-layered golden ratio spiral, 4x4.5 studs"),
    @("Flower_Thunderpetal", "electric violet crackling white veins, spiky jagged lightning edges, 4x4.5 studs"),
    @("Flower_Silkveil", "cream white iridescent pearl, drooping cascading silk curtain petals, 4x5 studs"),
    @("Flower_AbyssalLotus", "black bioluminescent blue-green veins, lotus floating above dark mist, 4x4 studs"),
    @("Flower_SolsticeCrown", "half blazing gold half icy silver blue, grand crown alternating petals, 5x5 studs"),
    @("Flower_EtherealWisteria", "lavender to deep purple transparent starlight, massive hanging wisteria cluster, 6x7 studs"),
    @("Flower_Phoenixfire", "crimson core bright gold tips flame petals, aggressive upward reaching, 5x6 studs"),
    @("Flower_Voidbloom", "impossible black drifting white starlight, geometric rose folding infinitely, 4x5 studs"),
    @("Flower_Celestine", "pure prismatic white every color, golden constellation lines crystallized light bloom, 5x6 studs")
)

$i = 1
foreach ($fl in $flowers) {
    Write-Host "  [F$('{0:D2}' -f $i)] $($fl[0])..."
    Gen $($fl[0]) "cute fantasy flower, $($fl[1]), low-poly pastel cartoon cozy style."
    $i++
}

# ============================================================
# PHASE 13: ALL 22 CATS (60 min)
# ============================================================
Write-Host "`n=== PHASE 13: ALL 22 CATS ==="

$cats = @(
    @("Cat_MeadowTabby", "orange cream tabby stripes, big round green eyes, fluffy chest, 2x3 studs"),
    @("Cat_Marmalade", "solid warm marmalade orange, fluffy round, big amber eyes, 2x3 studs"),
    @("Cat_RaindropShorthair", "light blue-grey raindrop spots, blue eyes, 2x3 studs"),
    @("Cat_LuckyCalico", "calico white orange black patches, green eyes, 2x3 studs"),
    @("Cat_PersianFloof", "extremely fluffy lavender-white persian, flat face huge eyes, 3x3 studs"),
    @("Cat_HoneybeeCat", "golden yellow dark brown bee stripes, amber eyes, 2x3 studs"),
    @("Cat_ForestMau", "deep green-grey spotted mau, golden eyes, 2x3 studs"),
    @("Cat_PeachMunchkin", "peach-pink munchkin short legs round chubby, pink eyes, 2x2.5 studs"),
    @("Cat_MoonbeamSiamese", "cream silvery-blue points siamese, piercing blue eyes, 2x3 studs"),
    @("Cat_Snowpaw", "pure white fluffy ice-blue paw tips, crystal blue eyes, 2x3 studs"),
    @("Cat_CinderBobtail", "dark charcoal orange-ember highlights, orange eyes bobtail, 2x3 studs"),
    @("Cat_DuskRagdoll", "purple-grey ragdoll darker points, dreamy blue eyes fluffy, 3x3 studs"),
    @("Cat_RoyalBengalMix", "magenta-tinted bengal gold rosettes, golden eyes, 2.5x3 studs"),
    @("Cat_BreezeScottishFold", "seafoam green scottish fold folded ears, green eyes, 2x3 studs"),
    @("Cat_GardenSphinx", "hairless sphinx pale yellow-green, big wise eyes wrinkles, 2x3 studs"),
    @("Cat_SakuraBobtail", "white soft pink cherry blossom patches, rosy eyes bobtail, 2x3 studs"),
    @("Cat_PhantomWhisper", "ghost-white semi-transparent, pale blue glowing eyes rare, 2.5x3 studs"),
    @("Cat_DiamondShorthair", "pale grey crystalline shimmer, diamond-like eyes rare, 2.5x3 studs"),
    @("Cat_NebulaCat", "dark navy star-like white gold markings, purple eyes rare, 2.5x3 studs"),
    @("Cat_AshBengal", "charcoal-black ember-orange rosettes, fierce orange eyes rare, 2.5x3 studs"),
    @("Cat_GhostCurl", "pale translucent curly fur lilac, ethereal pale eyes rare, 2.5x3 studs"),
    @("Cat_TidePoolTabby", "blue coral pink striped tide pool, turquoise eyes rare, 2.5x3 studs")
)

$i = 1
foreach ($c in $cats) {
    Write-Host "  [C$('{0:D2}' -f $i)] $($c[0])..."
    Gen $($c[0]) "cute sitting cat, $($c[1]), low-poly pastel cartoon style."
    $i++
}

# ============================================================
# PHASE 14: EPIC/LEGENDARY/MYTHIC CATS (30 min)
# ============================================================
Write-Host "`n=== PHASE 14: RARE CATS ==="

$rareCats = @(
    @("Cat_AuroraRex", "epic sitting cat, shimmering aurora-colored fur shifting green blue purple, elegant rex breed curly fur, glowing multicolor eyes, 3x3.5 studs"),
    @("Cat_SandmanSphinx", "epic sitting cat, golden sandy sphinx, perpetually sleepy half-closed eyes, mystical Egyptian headdress marking on forehead, 3x3.5 studs"),
    @("Cat_StormChaser", "epic sitting cat, dark thundercloud grey, electric blue lightning bolt streak markings down sides, crackling intense blue eyes, 3x3.5 studs"),
    @("Cat_SilkPersian", "epic sitting cat, impossibly fluffy pure white persian, iridescent cream shimmer, serene zen face, cloud-like ethereal, 3.5x3.5 studs"),
    @("Cat_DeepCurrent", "epic sitting cat, dark abyssal navy, bioluminescent blue-green vein markings like deep sea creature, glowing teal eyes, 3x3.5 studs"),
    @("Cat_Equinox", "legendary sitting cat, perfectly split fur one side warm gold other side cool silver-blue, one golden eye one blue eye, regal crown-like marking on head, majestic, 3.5x4 studs"),
    @("Cat_WisteriaSpirit", "legendary sitting cat, translucent lavender fur you can almost see through, tiny floating wisteria petals around it, ethereal glowing purple eyes, seems to float slightly, 3.5x4 studs"),
    @("Cat_PhoenixCat", "legendary sitting cat, flame-orange to bright gold gradient fur, flame-like tail tip, tiny ember particles suggested in texture, fierce but noble expression, warm golden eyes, 3.5x4 studs"),
    @("Cat_VoidWalker", "mythic sitting cat, pure impossible black that absorbs light, tiny drifting white starlight dots in fur like moving cosmos, glowing deep purple eyes, slight reality distortion around edges, otherworldly, 4x4.5 studs"),
    @("Cat_Celestial", "mythic sitting cat, pure divine white, golden constellation line markings connecting star-like points across body, warm golden glowing eyes, radiates soft warm light, the most beautiful cat in existence, 4x4.5 studs")
)

foreach ($c in $rareCats) {
    Write-Host "  $($c[0])..."
    Gen $($c[0]) "$($c[1]), low-poly pastel cartoon style."
}

# ============================================================
# PHASE 15: ALL 22 BUTTERFLIES (60 min)
# ============================================================
Write-Host "`n=== PHASE 15: ALL 22 BUTTERFLIES ==="

$butterflies = @(
    @("Butterfly_PaintedLady", "spread wings, orange brown painted lady classic pattern, delicate, 1.5 stud wingspan"),
    @("Butterfly_Monarch", "spread wings, vibrant orange with bold black vein pattern, 1.5 stud wingspan"),
    @("Butterfly_BlueMorpho", "spread wings, brilliant iridescent electric blue upper wings, 1.5 stud wingspan"),
    @("Butterfly_GreenHairstreak", "spread wings, vivid emerald green, small delicate, 1 stud wingspan"),
    @("Butterfly_CabbageWhite", "spread wings, pure white with small charcoal dot markings, gentle, 1.5 stud wingspan"),
    @("Butterfly_Swallowtail", "spread wings, yellow black bold pattern with elegant tail extensions, 2 stud wingspan"),
    @("Butterfly_SpeckledWood", "spread wings, chocolate brown with cream speckled eyespot dots, 1.5 stud wingspan"),
    @("Butterfly_LunarMoth", "spread wings, pale ethereal green luna moth with long flowing tail streamers, ghostly, 2 stud wingspan"),
    @("Butterfly_ArcticFritillary", "spread wings, frosty white with pale blue checkerboard fritillary pattern, 1.5 stud wingspan"),
    @("Butterfly_ScarletTanagerMoth", "spread wings, deep rich scarlet red with black outer edges, fiery, 1.5 stud wingspan"),
    @("Butterfly_PurpleEmperor", "spread wings, deep royal iridescent purple, majestic, 2 stud wingspan"),
    @("Butterfly_OrchidMantisMoth", "spread wings, delicate pink and white wings shaped like orchid petals, 1.5 stud wingspan"),
    @("Butterfly_CloudlessSulphur", "spread wings, bright clean lemon yellow, sunny cheerful, 1.5 stud wingspan"),
    @("Butterfly_Glasswing", "spread wings, mostly transparent with thin dark vein borders, see-through magical, 1.5 stud wingspan"),
    @("Butterfly_RoseSkipper", "spread wings, soft dusty rose pink, tiny and dainty, 1 stud wingspan"),
    @("Butterfly_LunaMoth", "spread wings, silvery white with faint blue luminous glow, mystical night, 2 stud wingspan"),
    @("Butterfly_GlassSwallowtail", "spread wings, transparent crystal with rainbow prismatic refracting edges, 2 stud wingspan"),
    @("Butterfly_StarflightMoth", "spread wings, dark indigo velvet with scattered gold star speckles night sky, 2 stud wingspan"),
    @("Butterfly_PhoenixWing", "spread wings, blazing ember-orange to bright gold flame gradient, 2 stud wingspan"),
    @("Butterfly_PhantomSkipper", "spread wings, pale ghostly grey-white semi-transparent, misty, 1.5 stud wingspan"),
    @("Butterfly_SeaSprite", "spread wings, ocean blue and coral pink with flowing wave-like patterns, 1.5 stud wingspan"),
    @("Butterfly_PrismMonarch", "spread wings, shifting prismatic aurora rainbow monarch pattern, largest, 2.5 stud wingspan")
)

$i = 1
foreach ($b in $butterflies) {
    Write-Host "  [B$('{0:D2}' -f $i)] $($b[0])..."
    Gen $($b[0]) "cute butterfly $($b[1]), low-poly pastel delicate cartoon."
    $i++
}

# ============================================================
# PHASE 16: EPIC/LEGENDARY/MYTHIC BUTTERFLIES (30 min)
# ============================================================
Write-Host "`n=== PHASE 16: RARE BUTTERFLIES ==="

$rareButterflies = @(
    @("Butterfly_DreamersWing", "epic butterfly, soft lavender wings with intricate golden thread filigree patterns, dreamy trailing sparkle, 2.5 stud wingspan"),
    @("Butterfly_VoltWing", "epic butterfly, electric violet wings with crackling white lightning bolt vein patterns, charged energy, 2.5 stud wingspan"),
    @("Butterfly_GossamerWing", "epic butterfly, cream iridescent silk-like transparent wings with rainbow edge shimmer, most elegant, 2.5 stud wingspan"),
    @("Butterfly_AbyssalBlue", "epic butterfly, jet black wings with bioluminescent blue-green glowing edge lines, deep sea, 2.5 stud wingspan"),
    @("Butterfly_SolsticeMorpho", "legendary butterfly, one wing blazing gold the other icy blue, perfectly split, majestic, 3 stud wingspan"),
    @("Butterfly_SpiritDancer", "legendary butterfly, translucent lavender wings with internal moving starlight sparkles, ethereal, 3 stud wingspan"),
    @("Butterfly_InfernoMoth", "legendary moth, wings of living flame crimson to gold gradient, fierce and beautiful, 3 stud wingspan"),
    @("Butterfly_EventHorizon", "mythic butterfly, body is a dark silhouette, wings show a moving cosmic void with star trails, impossible, 3.5 stud wingspan"),
    @("Butterfly_InfinityWing", "mythic butterfly, wings display slowly shifting constellation patterns with golden star connection lines, divine, largest butterfly, 4 stud wingspan")
)

foreach ($b in $rareButterflies) {
    Write-Host "  $($b[0])..."
    Gen $($b[0]) "$($b[1]), low-poly pastel cartoon style."
}

# ============================================================
# PHASE 17: SEASONAL EVENT ITEMS (45 min)
# ============================================================
Write-Host "`n=== PHASE 17: SEASONAL ITEMS ==="

$seasonal = @(
    @("Seasonal_CherryLantern", "Japanese paper lantern, pink paper with cherry blossom print, warm internal glow, hanging tassel, 2x2x3 studs"),
    @("Seasonal_CherryArch", "cherry blossom branch arch, dark wood branches covered in dense pink blossoms, 8x2x8 studs"),
    @("Seasonal_CherryPetals", "scattered pile of fallen cherry blossom petals on ground, pink and white, 3x3x0.1 studs"),
    @("Seasonal_Kimono", "decorative kimono displayed on wooden stand, pink silk with flower pattern, 2x1x4 studs"),
    @("Seasonal_SunHat", "cute straw sun hat with pink ribbon and small flower, 1.5x1.5x0.5 studs"),
    @("Seasonal_Lemonade", "tall glass of lemonade with ice cubes tiny paper umbrella and straw, 0.6x0.6x1.2 studs"),
    @("Seasonal_BeachBall", "colorful beach ball with bright stripe segments, 1.2x1.2x1.2 studs"),
    @("Seasonal_Sandcastle", "cute detailed sandcastle with 3 towers tiny shell details and paper flag, 3x3x2.5 studs"),
    @("Seasonal_Pumpkin", "carved jack-o-lantern pumpkin with friendly face, warm glow from inside, 2x2x2 studs"),
    @("Seasonal_HayBale", "golden hay bale with scattered autumn red orange leaves on top, 3x2x2 studs"),
    @("Seasonal_AutumnScarecrow", "autumn themed scarecrow with harvest hat, plaid orange shirt, 2x2x5 studs"),
    @("Seasonal_LeafPile", "pile of colorful autumn leaves red orange yellow brown, fun to jump in, 3x3x1.5 studs"),
    @("Seasonal_Snowman", "classic 3-ball snowman with carrot nose, coal eyes and smile, top hat, red scarf, stick arms, 2.5x2.5x5 studs"),
    @("Seasonal_Icicles", "row of sparkling icicles hanging, translucent ice blue with frost, 4x0.5x2 studs"),
    @("Seasonal_Present", "wrapped gift box, red paper with golden ribbon and bow on top, 1.2x1.2x1.2 studs"),
    @("Seasonal_SnowGlobe", "cute snow globe with miniature pine tree and snowman inside, glass sphere on ornate wooden base, tiny snowflakes frozen mid-fall, 2.5x2.5x3.5 studs")
)

foreach ($s in $seasonal) {
    Write-Host "  $($s[0])..."
    Gen $($s[0]) "$($s[1]), low-poly pastel cartoon."
}

# ============================================================
# PHASE 18: FURNITURE + STRUCTURES (45 min)
# ============================================================
Write-Host "`n=== PHASE 18: FURNITURE AND STRUCTURES ==="

$furniture = @(
    @("Furn_PicnicTable", "garden picnic table with attached benches, warm stained wood, checkered cloth on top, 6x4x3 studs"),
    @("Furn_Hammock", "garden hammock strung between two wooden posts, cream striped fabric, relaxed sag, 8x3x4 studs"),
    @("Furn_PatioUmbrella", "garden patio umbrella, large pastel pink and white striped, on a pole with round table base, 5x5x7 studs"),
    @("Furn_PlantStand", "tiered wooden plant stand, 3 shelves ascending, holding small pots, 2.5x2x4.5 studs"),
    @("Furn_BistroTable", "small round garden bistro table, white painted iron with decorative legs, 2x2x2.5 studs"),
    @("Furn_BistroChair", "matching garden bistro chair, white painted iron with curved back, 1.5x1.5x3 studs"),
    @("Furn_CatBed", "round plush cat bed, soft pink cushion with raised rim, tiny paw prints on fabric, 2x2x1 studs"),
    @("Furn_CatTree", "cat scratching and climbing tower, 3 platforms wrapped in sisal rope, dangling fish toy, carpet platforms, 2.5x2.5x6 studs"),
    @("Furn_BirdFeeder", "garden bird feeder on tall pole, miniature house shape with seed tray, wooden with painted roof, 1.5x1.5x5 studs"),
    @("Furn_Bookshelf", "small outdoor bookshelf cabinet, wooden with glass door, colorful gardening book spines visible, 3x1.5x4 studs"),
    @("Struct_Greenhouse", "small glass greenhouse, green metal frame with glass panels, shelves of seedlings inside visible, 14x10x11 studs"),
    @("Struct_ToolShed", "cute garden tool shed, pastel blue painted wood, shingled roof, tiny window, tools leaning against outside wall, 7x6x7 studs"),
    @("Struct_Treehouse", "whimsical treehouse built in a large tree, wooden platform with railing, rope ladder, lantern hanging, 10x10x16 studs"),
    @("Struct_Dock", "small wooden fishing dock extending over water, brown weathered planks, rope tied to post, lantern at end, 5x12x2 studs"),
    @("Struct_StoneArchway", "decorative stone garden archway covered in climbing ivy and flowers, grey stone with green and pink, 7x2x9 studs")
)

foreach ($fu in $furniture) {
    Write-Host "  $($fu[0])..."
    Gen $($fu[0]) "$($fu[1]), low-poly pastel cartoon style."
}

# ============================================================
# PHASE 19: SHOP INTERIOR ITEMS (15 min)
# ============================================================
Write-Host "`n=== PHASE 19: SHOP INTERIOR ==="

$shopItems = @(
    @("Shop_Counter", "long wooden shop counter with glass display case front showing seeds and tools, brass cash register on top, 8x3x3.5 studs"),
    @("Shop_ShelfUnit", "tall wooden shelf unit organized with garden supplies, watering cans, gloves, seed jars, pruners, neatly arranged, 6x2x6 studs"),
    @("Shop_SeedRack", "rotating wire seed packet display rack, holding colorful seed packets organized by flower type, 2x2x5 studs"),
    @("Shop_PottingStation", "wooden potting bench with soil bin, small pots, tools hanging from pegboard above, 5x2x5 studs"),
    @("Shop_Chalkboard", "standing A-frame chalkboard sign with DAILY SPECIALS written in chalk, decorated with chalk flower doodles, 2x1x3 studs"),
    @("Shop_HangingPlants", "3 hanging plants in macrame holders at different heights, trailing green vines, 3x1x4 studs"),
    @("Shop_CatBowl", "cute ceramic cat food and water bowl set, fish-shaped bowls, 1x0.5x0.5 studs"),
    @("Shop_WelcomeMat", "doorstep welcome mat with flower pattern border and WELCOME text, 2x0.1x1.5 studs")
)

foreach ($si in $shopItems) {
    Write-Host "  $($si[0])..."
    Gen $($si[0]) "$($si[1]), low-poly pastel cartoon."
}

# ============================================================
# SEASONAL VARIANT FLOWERS (Flower Design Bible, Part 7)
# ============================================================
Write-Host "`n=== SEASONAL VARIANT FLOWERS ==="

$variants = @(
    @("Flower_SakuraPetalune", "cherry blossom pink five-petal rosette with a few falling sakura petals, cream center, bright green stem, 2x3 studs"),
    @("Flower_SpringMoonpetal", "pale pink pearlescent lotus with layered floating petals and small cherry blossoms on top, 3x3.5 studs"),
    @("Flower_GoldenSunbright", "extra bright glowing gold daisy with many thin radiating petals, warm summer shimmer, 2x3 studs"),
    @("Flower_TropicalCoralreefDahlia", "neon coral and turquoise concentric rings, dense dahlia spiraling petals, 3.5x3.5 studs"),
    @("Flower_AmberEmbervine", "autumn leaf amber orange and russet flowers on a twisting vine with a few falling leaves, 3x3 studs"),
    @("Flower_HarvestCrown", "pumpkin orange and deep gold grand crown bloom with alternating petals, 5x5 studs"),
    @("Flower_FrostCelestine", "ice crystal white layered bloom with snowflake details and pale blue constellation lines, 5x6 studs"),
    @("Flower_EvergreenMossbell", "deep winter green cluster of three drooping bells with tiny red berries, 2x2.5 studs")
)

foreach ($v in $variants) {
    Write-Host "  $($v[0])..."
    Gen $($v[0]) "cute fantasy flower, $($v[1]), low-poly pastel cartoon cozy style."
}

Save-Place
Write-Host "`n=== DONE: $(Get-Date) ==="
Write-Host "Created: $script:made  Skipped: $script:skipped"
