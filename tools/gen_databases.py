#!/usr/bin/env python3
"""Generates FlowerDatabase.lua, CatDatabase.lua and ButterflyDatabase.lua
from one data source so IDs can never drift apart again.

Source of truth for names, colors, shapes, lore, recipes and attractions:
FLOWER_DESIGN_BIBLE.md (Part 4, Part 5, Part 6, Part 7, Appendix).

ID convention (one rule for everything):
  flower id  "TwilightRose"  -> seed "TwilightRoseSeed", mesh "Flower_TwilightRose"
  cat id     "MeadowTabby"   -> mesh "Cat_MeadowTabby"
  butterfly  "PaintedLady"   -> mesh "Butterfly_PaintedLady"

Run:  python3 tools/gen_databases.py
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "ServerStorage")

TIERS = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]


def pid(name):
    """Display name -> PascalCase id. "Dreamer's Wing" -> "DreamersWing"."""
    return "".join(w[:1].upper() + w[1:] for w in re.sub(r"[^A-Za-z ]", "", name).split())


# ----------------------------------------------------------------------
# FLOWERS
# (name, rarity, growthSeconds, sellPrice, seedPrice, rgb, rgb2, shape,
#  lore, cat, butterfly, special)
# Growth times follow the bible tier ranges. Prices are first pass numbers.
# ----------------------------------------------------------------------
FLOWERS = [
    # Common: 2 to 5 minutes, sold in the seed shop
    ("Petalune", "Common", 120, 10, 10, (255, 196, 214), (255, 244, 220),
     "Classic five-petal rosette, slightly cupped",
     "The first flower every garden grows. Its petals hum faintly at dawn.",
     "Meadow Tabby", "Painted Lady", None),
    ("Sunbright", "Common", 150, 11, 10, (255, 205, 60), (214, 140, 30),
     "Daisy-like with many thin petals radiating outward",
     "Tracks the sun across the sky. Even indoors, it knows which way is east.",
     "Marmalade", "Monarch", None),
    ("Dewdrop", "Common", 180, 12, 15, (150, 205, 245), (220, 240, 255),
     "Bell-shaped, hangs downward from a curved stem",
     "Collects morning dew in its bell. Cats love drinking from them.",
     "Raindrop Shorthair", "Blue Morpho", None),
    ("Cloverbloom", "Common", 180, 12, 15, (160, 225, 185), (245, 255, 245),
     "Dense clustered pompom on a short stem",
     "Said to bring good fortune. Finding a four-leaf variant is its own reward.",
     "Lucky Calico", "Green Hairstreak", "Raises hybrid success chance while it grows in the garden."),
    ("Puffrose", "Common", 210, 13, 15, (205, 185, 230), (230, 180, 200),
     "Dense rounded bloom, looks like a soft cloud",
     "So soft that butterflies sometimes fall asleep on it.",
     "Persian Floof", "Cabbage White", None),
    ("Honeyveil", "Common", 240, 14, 20, (240, 170, 60), (255, 250, 240),
     "Layered trumpet shape, wide mouth",
     "Produces a nectar that attracts every pollinator in the garden.",
     "Honeybee Cat", "Swallowtail", "Universal catalyst. Raises hybrid success chance while it grows in the garden."),
    ("Mossbell", "Common", 270, 15, 20, (50, 110, 65), (165, 80, 45),
     "Small drooping bells in clusters of three",
     "Grows best in the shade of other flowers. A team player.",
     "Forest Mau", "Speckled Wood", None),
    ("Coralbud", "Common", 300, 16, 25, (250, 150, 130), (255, 130, 90),
     "Tight spiral bud that slowly unfurls over its growth cycle",
     "Never fully opens. Players watch it unfurl a little more each hour.",
     "Peach Munchkin", "Painted Lady", None),

    # Uncommon: 10 to 20 minutes, hybrid only
    ("Starwisp", "Uncommon", 600, 60, None, (245, 248, 255), (180, 205, 240),
     "Six pointed star shape, thin delicate petals",
     "Only appears when planted under open sky. It watches the stars back.",
     "Moonbeam Siamese", "Lunar Moth", None),
    ("Frostbell", "Uncommon", 720, 65, None, (170, 220, 250), (240, 250, 255),
     "Elongated bell with jagged icy edges",
     "Cool to the touch even in summer. Nearby flowers grow slightly slower but hardier.",
     "Snowpaw", "Arctic Fritillary", None),
    ("Embervine", "Uncommon", 780, 70, None, (240, 120, 40), (210, 50, 40),
     "Multiple small flowers growing along a twisting vine",
     "Warm to the touch. Grows faster in summer and during sunny weather.",
     "Cinder Bobtail", "Scarlet Tanager Moth", None),
    ("Twilight Rose", "Uncommon", 840, 72, None, (110, 60, 150), (215, 160, 185),
     "Classic rose form with tightly spiraled inner petals",
     "Blooms most vibrantly at the transition between day and night.",
     "Dusk Ragdoll", "Purple Emperor", None),
    ("Velvet Orchid", "Uncommon", 1200, 90, None, (200, 40, 130), (235, 195, 80),
     "Exotic orchid shape with one large petal and two wings",
     "The most opinionated flower. Refuses to grow next to anything it does not like.",
     "Royal Bengal Mix", "Orchid Mantis Moth", None),
    ("Windchime", "Uncommon", 900, 75, None, (165, 225, 205), (200, 205, 215),
     "Multiple tiny flowers hanging from branching stems, sway with breeze",
     "Makes a faint crystalline sound when the wind picks up. Cats tilt their heads at it.",
     "Breeze Scottish Fold", "Cloudless Sulphur", None),
    ("Honeydew Lily", "Uncommon", 960, 78, None, (225, 240, 160), (190, 225, 130),
     "Wide open lily with recurved petals, prominent stamens",
     "Each petal holds a perfect sphere of sweet dew. Butterflies queue up for it.",
     "Garden Sphinx", "Glasswing", None),
    ("Blushpetal", "Uncommon", 1080, 82, None, (255, 250, 250), (215, 80, 120),
     "Large, open-faced bloom with ruffled edges",
     "Changes color intensity based on how many visitors your garden has received.",
     "Sakura Bobtail", "Rose Skipper", None),

    # Rare: 1 to 3 hours
    ("Moonpetal", "Rare", 3600, 400, None, (225, 232, 245), (170, 205, 245),
     "Lotus-like with layered petals that seem to float slightly above the stem",
     "Only produces seeds during a full moon cycle. Its light is real, not reflected.",
     "Phantom Whisper", "Luna Moth", "Glows at night and lights a small radius of the garden."),
    ("Crystalbloom", "Rare", 5400, 450, None, (225, 245, 255), (255, 200, 240),
     "Geometric angular petals that look carved from crystal",
     "Grows from mineral-rich soil. Each one refracts light differently.",
     "Diamond Shorthair", "Glass Swallowtail", "Refracts nearby light sources into rainbow particles."),
    ("Duskbloom", "Rare", 7200, 480, None, (50, 40, 120), (235, 200, 90),
     "Large cup-shaped bloom that opens at dusk and closes at dawn",
     "Contains a miniature night sky. Some players swear the flecks form constellations.",
     "Nebula Cat", "Starflight Moth", "Opens and closes with the day and night cycle."),
    ("Cinderflare", "Rare", 9000, 520, None, (35, 30, 30), (245, 120, 40),
     "Spiky dahlia-like form with sharply pointed petals",
     "Too hot for most butterflies, but the fire-adapted ones seek it out exclusively.",
     "Ash Bengal", "Phoenix Wing", "Ember particles. Casts warm orange light on the ground."),
    ("Mistwalker", "Rare", 9000, 540, None, (225, 225, 232), (205, 190, 225),
     "Wispy, almost formless bloom that seems to fade at the edges",
     "Part flower, part fog. Its seeds drift on the wind further than any other.",
     "Ghost Curl", "Phantom Skipper", "Produces a small fog effect in a radius around it."),
    ("Coralreef Dahlia", "Rare", 10800, 600, None, (70, 150, 220), (250, 140, 150),
     "Dense dahlia with hundreds of tiny petals in spiral formation",
     "Hums at a frequency only butterflies and cats can hear.",
     "Tide Pool Tabby", "Sea Sprite", "Attracts double butterflies in its radius."),

    # Epic: 6 to 12 hours
    ("Aurora Blossom", "Epic", 21600, 2500, None, (110, 230, 190), (170, 120, 235),
     "Large open bloom with translucent petals that ripple with color",
     "Said to bloom only where the sky meets the earth. Each petal holds a different season.",
     "Aurora Rex", "Prism Monarch", "Petal colors shift through the aurora palette. Lights up the garden at night."),
    ("Dreamweaver", "Epic", 28800, 3000, None, (200, 180, 235), (240, 205, 110),
     "Complex multi-layered bloom where inner petals slowly rotate",
     "Grows in spirals that mirror the golden ratio. Mathematicians would cry.",
     "Sandman Sphinx", "Dreamer's Wing", "Adjacent flowers grow 10 percent faster."),
    ("Thunderpetal", "Epic", 32400, 3200, None, (150, 70, 240), (250, 250, 255),
     "Dramatic spiky bloom with static-charged stamens",
     "Absorbs ambient energy. During storms, it literally glows brighter.",
     "Storm Chaser", "Volt Wing", "Glows brighter during rain and storms."),
    ("Silkveil", "Epic", 36000, 3500, None, (250, 245, 232), (235, 225, 250),
     "Drooping cascading petals that flow like silk curtains",
     "Its petals are so fine that wind passes through them like cloth. The most elegant flower in any garden.",
     "Silk Persian", "Gossamer Wing", "Premium museum display piece."),
    ("Abyssal Lotus", "Epic", 43200, 4000, None, (12, 16, 30), (60, 220, 200),
     "Lotus form floating slightly above a dark mist pool at its base",
     "Grows from the deepest darkness. Its light exists because it creates it, not because it reflects it.",
     "Deep Current", "Abyssal Blue", "Bioluminescent veins pulse. The most dramatic night display."),

    # Legendary: 24 to 48 hours
    ("Solstice Crown", "Legendary", 86400, 15000, None, (250, 190, 60), (165, 205, 240),
     "Grand crown-shaped bloom with alternating warm and cool petals forming a circle",
     "Exists in two seasons simultaneously. Time moves differently near it.",
     "Equinox", "Solstice Morpho", "All flowers within its radius grow 20 percent faster."),
    ("Ethereal Wisteria", "Legendary", 129600, 18000, None, (190, 160, 235), (95, 55, 150),
     "Massive hanging cluster that grows downward, largest flower model in the game",
     "They say if you sit beneath it long enough, you can hear every flower in the garden singing.",
     "Wisteria Spirit", "Spirit Dancer", "All cats in the garden gain friendship 15 percent faster."),
    ("Phoenixfire", "Legendary", 172800, 20000, None, (200, 30, 40), (255, 205, 70),
     "Aggressive upward-reaching bloom with flame-shaped petals, tallest flower in the game",
     "Dies and regrows from its own ashes. Each rebirth makes it slightly more magnificent.",
     "Phoenix Cat", "Inferno Moth", "Leaves a glowing ember when harvested that regrows 50 percent faster."),

    # Mythic: 72 hours
    ("Voidbloom", "Mythic", 259200, 75000, None, (8, 8, 12), (245, 245, 255),
     "Geometric rose-like form where petals seem to fold into themselves infinitely",
     "Nobody knows where it came from. It does not follow the rules of this garden.",
     "Void Walker", "Event Horizon", "Light bends around it. Nearby flowers glow brighter."),
    ("Celestine", "Mythic", 259200, 100000, None, (252, 252, 255), (245, 215, 120),
     "Ethereal multi-layered bloom where each layer rotates at a different speed",
     "The last flower. When all others in the collection are found, Celestine reveals itself.",
     "Celestial", "Infinity Wing", "The garden transforms slightly when Celestine blooms."),
]

# Conditions a seed must meet when it is planted (bible Part 4, Mythic chains)
PLANT_CONDITIONS = {
    "Voidbloom": "{ isolated = true, noDecoration = true }",
    "Celestine": "{ requiresEvent = true }",
}

# Hybrid recipes (bible Appendix). parents, result, conditions
RECIPES = [
    (["Petalune", "Dewdrop"], "Starwisp", None),
    (["Dewdrop", "Mossbell"], "Frostbell", None),
    (["Sunbright", "Coralbud"], "Embervine", None),
    (["Puffrose", "Sunbright"], "Twilight Rose", None),
    (["Honeyveil", "Puffrose"], "Velvet Orchid", "{ isolated = true }"),
    (["Cloverbloom", "Dewdrop"], "Windchime", None),
    (["Honeyveil", "Cloverbloom"], "Honeydew Lily", None),
    (["Petalune", "Puffrose"], "Blushpetal", None),

    (["Starwisp", "Frostbell"], "Moonpetal", '{ timeOfDay = "Night" }'),
    (["Frostbell", "Mossbell"], "Crystalbloom", "{ decoratedGarden = true }"),
    (["Twilight Rose", "Starwisp"], "Duskbloom", None),
    (["Embervine", "Sunbright", "Coralbud"], "Cinderflare", None),
    (["Windchime", "Blushpetal"], "Mistwalker", '{ weather = "Rain" }'),
    (["Coralbud", "Dewdrop", "Honeydew Lily"], "Coralreef Dahlia", None),

    (["Duskbloom", "Crystalbloom"], "Aurora Blossom", None),
    (["Moonpetal", "Velvet Orchid", "Twilight Rose"], "Dreamweaver", None),
    (["Cinderflare", "Windchime", "Frostbell"], "Thunderpetal", '{ weather = "Storm" }'),
    (["Mistwalker", "Blushpetal", "Honeyveil"], "Silkveil", None),
    (["Coralreef Dahlia", "Duskbloom", "Moonpetal"], "Abyssal Lotus", None),

    (["Aurora Blossom", "Thunderpetal", "Cinderflare"], "Solstice Crown", "{ minGardenLevel = 30 }"),
    (["Dreamweaver", "Silkveil", "Moonpetal"], "Ethereal Wisteria", "{ minUniqueFlowers = 20 }"),
    (["Cinderflare", "Thunderpetal", "Embervine"], "Phoenixfire", "{ requiresPreviousHarvest = true }"),

    (["Moonpetal", "Duskbloom", "Abyssal Lotus"], "Voidbloom", '{ moonPhase = "New", timeOfDay = "Night" }'),
    (["Solstice Crown", "Ethereal Wisteria", "Phoenixfire"], "Celestine",
     "{ minFlowersDiscovered = 31, requiresAllWingDonations = true }"),
]

# Bible Part 5 success table: base, with Cloverbloom, with Honeyveil, with Double Luck pass
HYBRID_CHANCE = {
    "Uncommon": (0.25, 0.30, 0.30, 0.50),
    "Rare": (0.10, 0.13, 0.15, 0.20),
    "Epic": (0.03, 0.04, 0.05, 0.06),
    "Legendary": (0.005, 0.007, 0.01, 0.01),
    "Mythic": (0.001, 0.0015, 0.002, 0.002),
}

# Bible Part 6 families (a flower may belong to more than one)
FAMILIES = [
    ("NightGarden", "The Night Garden", "Night Gardener",
     ["Starwisp", "Moonpetal", "Duskbloom", "Abyssal Lotus", "Voidbloom"]),
    ("EmberCollection", "The Ember Collection", "Flame Keeper",
     ["Embervine", "Cinderflare", "Thunderpetal", "Phoenixfire"]),
    ("GossamerSet", "The Gossamer Set", "Wind Whisperer",
     ["Windchime", "Mistwalker", "Silkveil", "Ethereal Wisteria"]),
    ("CrystalGarden", "The Crystal Garden", "Crystal Curator",
     ["Frostbell", "Crystalbloom", "Celestine"]),
    ("MeadowBasics", "The Meadow Basics", "Green Thumb",
     ["Petalune", "Sunbright", "Cloverbloom", "Puffrose"]),
    ("DeepWaters", "The Deep Waters", "Tidekeeper",
     ["Dewdrop", "Coralreef Dahlia", "Abyssal Lotus"]),
]

# Bible Part 7 seasonal variants: (variant name, base flower, event id, description)
VARIANTS = [
    ("Sakura Petalune", "Petalune", "CherryBlossomFestival",
     "Pink cherry blossom version of Petalune with falling petal particles."),
    ("Spring Moonpetal", "Moonpetal", "CherryBlossomFestival",
     "Pale pink Moonpetal with cherry blossom overlay."),
    ("Golden Sunbright", "Sunbright", "SummerSolstice",
     "Extra bright, radiates summer heat shimmer."),
    ("Tropical Coralreef Dahlia", "Coralreef Dahlia", "SummerSolstice",
     "Neon coral and turquoise palette."),
    ("Amber Embervine", "Embervine", "AutumnHarvest",
     "Autumn leaf colors, leaves fall from the vine."),
    ("Harvest Crown", "Solstice Crown", "AutumnHarvest",
     "Pumpkin-orange Solstice Crown variant."),
    ("Frost Celestine", "Celestine", "WinterBloom",
     "Ice-crystal version with snowflake particles."),
    ("Evergreen Mossbell", "Mossbell", "WinterBloom",
     "Deep winter green with tiny red berry decorations."),
]

# ----------------------------------------------------------------------
# CATS: one per flower (bible Part 4 "Cat attraction")
# name -> (trait, bonusType, bonusValue, description, variants, cosmetic)
# ----------------------------------------------------------------------
CATS = {
    "Meadow Tabby": ("Playful", "growthSpeed", 0.02, "Orange and cream stripes. Always chasing something through the grass.",
                     ["Sunny Stripe", "Cream Stripe", "Clover Stripe"], "Meadow Tabby Hat"),
    "Marmalade": ("Lazy", "sellBonus", 0.02, "Round, fluffy and the color of warm toast. Naps in every sunbeam.",
                  ["Classic Marmalade", "Honey Marmalade", "Toasted Marmalade"], "Marmalade Scarf"),
    "Raindrop Shorthair": ("Curious", "harvestBonus", 0.02, "Blue-grey coat dotted with raindrop spots. Drinks from every Dewdrop bell.",
                           ["Drizzle", "Puddle", "Morning Mist"], "Raindrop Collar"),
    "Lucky Calico": ("Curious", "luck", 0.01, "Three colors and a lot of good fortune. Finds four-leaf clovers on purpose.",
                     ["Classic Calico", "Dilute Calico", "Clover Patch"], "Lucky Clover Charm"),
    "Persian Floof": ("Lazy", "growthSpeed", 0.02, "Mostly fluff. Somewhere inside there is a cat.",
                      ["Lavender Floof", "Cloud Floof", "Dusty Rose Floof"], "Floof Bow"),
    "Honeybee Cat": ("Playful", "seedBonus", 0.03, "Golden with dark bee stripes. Buzzes around the Honeyveil all day.",
                     ["Classic Bee", "Bumble", "Honeycomb"], "Bee Antenna Headband"),
    "Forest Mau": ("Shy", "harvestBonus", 0.02, "A spotted green-grey shadow under the leaves. Golden eyes give it away.",
                   ["Moss Spot", "Fern Spot", "Bark Spot"], "Leaf Collar"),
    "Peach Munchkin": ("Mischievous", "sellBonus", 0.02, "Short legs, round body, big attitude.",
                       ["Classic Peach", "Apricot", "Coral Cream"], "Peach Bonnet"),

    "Moonbeam Siamese": ("Shy", "luck", 0.03, "Cream fur with silver-blue points. Stares at the night sky for hours.",
                         ["Silver Point", "Blue Point", "Starlit Point"], "Moonbeam Collar"),
    "Snowpaw": ("Bold", "growthSpeed", 0.04, "Pure white with ice-blue paw tips. Leaves frosty prints wherever it walks.",
                ["First Frost", "Powder", "Glacier Toe"], "Snowflake Mittens"),
    "Cinder Bobtail": ("Bold", "sellBonus", 0.04, "Charcoal fur with ember highlights. Warm to cuddle, even in winter.",
                       ["Smolder", "Hearth", "Spark"], "Ember Bandana"),
    "Dusk Ragdoll": ("Lazy", "harvestBonus", 0.04, "Purple-grey and endlessly floppy. Wakes up exactly at sunset.",
                     ["Early Dusk", "Late Dusk", "Plum Twilight"], "Twilight Ribbon"),
    "Royal Bengal Mix": ("Bold", "sellBonus", 0.05, "Magenta-tinted coat with gold rosettes. Expects to be announced.",
                         ["Gold Rosette", "Velvet Rosette", "Crown Rosette"], "Royal Cape"),
    "Breeze Scottish Fold": ("Curious", "seedBonus", 0.04, "Seafoam fur and folded ears. Tilts its head at every wind chime.",
                             ["Sea Breeze", "Mint Breeze", "Silver Breeze"], "Windchime Collar"),
    "Garden Sphinx": ("Curious", "luck", 0.03, "Hairless, wrinkled and wise. Supervises all planting decisions.",
                      ["Honeydew", "Pale Lime", "Butter"], "Sphinx Sunhat"),
    "Sakura Bobtail": ("Playful", "growthSpeed", 0.04, "White with soft pink blossom patches. Greets every garden visitor.",
                       ["Early Blossom", "Full Bloom", "Petal Fall"], "Sakura Hairpin"),

    "Phantom Whisper": ("Shy", "luck", 0.05, "Ghost-white and nearly silent. You notice it only when it wants you to.",
                        ["Pale Whisper", "Moonlit Whisper", "Frosted Whisper"], "Phantom Veil"),
    "Diamond Shorthair": ("Bold", "sellBonus", 0.06, "Pale grey with a crystalline shimmer and eyes like cut gems.",
                          ["Brilliant Cut", "Rose Cut", "Emerald Cut"], "Diamond Collar"),
    "Nebula Cat": ("Mischievous", "luck", 0.06, "Dark navy fur scattered with star-like markings.",
                   ["Orion", "Lyra", "Cygnus"], "Nebula Scarf"),
    "Ash Bengal": ("Bold", "harvestBonus", 0.06, "Charcoal-black with ember rosettes and fierce orange eyes.",
                   ["Ember Rosette", "Soot", "Lava Stripe"], "Ash Cloak"),
    "Ghost Curl": ("Shy", "seedBonus", 0.05, "Pale curly fur that seems to fade at the edges.",
                   ["Lilac Mist", "Grey Mist", "Pearl Mist"], "Mist Shawl"),
    "Tide Pool Tabby": ("Playful", "growthSpeed", 0.06, "Blue and coral stripes like a living tide pool.",
                        ["Low Tide", "High Tide", "Coral Reef"], "Seashell Collar"),

    "Aurora Rex": ("Curious", "luck", 0.08, "Curly fur that shimmers green, blue and purple like the northern lights.",
                   ["Green Curtain", "Violet Curtain", "Polar Night"], "Aurora Crown"),
    "Sandman Sphinx": ("Lazy", "growthSpeed", 0.10, "Always looks half asleep. Gardens grow faster while it dreams.",
                       ["Golden Sand", "Dream Dust", "Starry Sand"], "Sandman Nightcap"),
    "Storm Chaser": ("Bold", "harvestBonus", 0.10, "Thundercloud grey with electric blue eyes. Runs toward the storm.",
                     ["Thunderhead", "Lightning Streak", "Squall"], "Storm Goggles"),
    "Silk Persian": ("Lazy", "sellBonus", 0.10, "Impossibly fluffy with a calming aura. Everything is quieter around it.",
                     ["Pearl Silk", "Cream Silk", "Opal Silk"], "Silk Ribbon"),
    "Deep Current": ("Mischievous", "seedBonus", 0.08, "Dark fur with glowing blue markings that pulse like deep sea light.",
                     ["Trench", "Riptide", "Glow Kelp"], "Abyssal Lantern Collar"),

    "Equinox": ("Bold", "growthSpeed", 0.15, "One blue eye, one gold eye and fur split down the middle. Best friend of every season.",
                ["Summer Half", "Winter Half", "True Balance"], "Equinox Circlet"),
    "Wisteria Spirit": ("Shy", "friendshipSpeed", 0.15, "Translucent lavender fur. Floats slightly above the ground.",
                        ["Morning Wisteria", "Evening Wisteria", "Starlit Wisteria"], "Spirit Garland"),
    "Phoenix Cat": ("Playful", "rebirthXp", 0.15, "Flame-colored fur with drifting embers. Reborn brighter every time.",
                    ["Crimson Flame", "Golden Flame", "White Flame"], "Phoenix Feather Crown"),

    "Void Walker": ("Mischievous", "allStats", 0.25, "A black cat that phase-shifts slightly. Sometimes it is somewhere else.",
                    ["Deep Void", "Star Drift", "Event Edge"], "Void Halo"),
    "Celestial": ("Curious", "allStats", 0.30, "Pure white with glowing constellation markings. Sits beside Celestine and never leaves.",
                  ["First Light", "Constellation", "Zenith"], "Celestial Halo"),
}

BONUS_LABEL = {
    "growthSpeed": "growth speed", "luck": "luck", "sellBonus": "sell price",
    "harvestBonus": "harvest", "seedBonus": "seed drop", "friendshipSpeed": "friendship speed",
    "rebirthXp": "rebirth XP", "allStats": "all stats",
}
FRIENDSHIP = {
    "Common": (10, 25, 50, 100), "Uncommon": (15, 35, 60, 120), "Rare": (20, 50, 80, 150),
    "Epic": (30, 60, 100, 200), "Legendary": (40, 80, 130, 250), "Mythic": (50, 100, 175, 300),
}

# ----------------------------------------------------------------------
# BUTTERFLIES (bible Part 4 "Butterfly attraction")
# name -> (rgb, pattern, weather, time, description)
# ----------------------------------------------------------------------
BUTTERFLIES = {
    "Painted Lady": ((230, 150, 80), "Spotted", None, None, "Orange and brown patterning. Travels incredible distances."),
    "Monarch": ((240, 140, 30), "Striped", None, None, "Vibrant orange wings with bold black veins. A true classic."),
    "Blue Morpho": ((40, 120, 240), "Iridescent", None, None, "Brilliant electric blue that flashes with every wingbeat."),
    "Green Hairstreak": ((70, 200, 110), "Solid", None, None, "Small, vivid emerald wings. Easy to lose against the clover."),
    "Cabbage White": ((245, 245, 240), "Spotted", None, None, "Plain white with small charcoal dots. The gentlest garden visitor."),
    "Swallowtail": ((245, 215, 70), "Striped", None, None, "Yellow and black with elegant tail extensions."),
    "Speckled Wood": ((110, 75, 50), "Spotted", None, None, "Chocolate brown with cream eyespots. Loves shady corners."),

    "Lunar Moth": ((190, 235, 190), "Gradient", None, "Night", "Pale ethereal green with long flowing tail streamers."),
    "Arctic Fritillary": ((235, 245, 255), "Spotted", "Snow", None, "Frosty white with a pale blue checkerboard pattern."),
    "Scarlet Tanager Moth": ((210, 40, 40), "Solid", None, None, "Deep scarlet with black outer edges. Drawn to warmth."),
    "Purple Emperor": ((100, 50, 170), "Iridescent", None, None, "Deep royal purple that shifts in the light."),
    "Orchid Mantis Moth": ((250, 200, 225), "Gradient", None, None, "Pink and white wings shaped like orchid petals."),
    "Cloudless Sulphur": ((250, 235, 90), "Solid", "Sunny", None, "Clean lemon yellow. Only flies on bright days."),
    "Glasswing": ((225, 240, 240), "Solid", None, None, "Mostly transparent wings with thin dark borders."),
    "Rose Skipper": ((230, 170, 185), "Solid", None, None, "Soft dusty rose. Tiny and quick."),

    "Luna Moth": ((225, 235, 250), "Iridescent", None, "Night", "Silvery white with a faint blue glow. Follows the Moonpetal light."),
    "Glass Swallowtail": ((220, 245, 255), "Iridescent", None, None, "Crystal clear wings with prismatic edges."),
    "Starflight Moth": ((45, 40, 110), "Spotted", None, "Night", "Dark indigo velvet scattered with gold star speckles."),
    "Phoenix Wing": ((250, 130, 40), "Gradient", "Sunny", None, "Ember orange fading to bright gold. Unbothered by heat."),
    "Phantom Skipper": ((225, 225, 230), "Solid", "Fog", None, "Pale, ghostly and half hidden in mist."),
    "Sea Sprite": ((70, 150, 220), "Striped", "Rain", None, "Ocean blue and coral pink with flowing wave patterns."),

    "Prism Monarch": ((150, 220, 200), "Iridescent", None, None, "A monarch pattern in shifting aurora colors."),
    "Dreamer's Wing": ((200, 180, 235), "Striped", None, None, "Soft lavender wings laced with golden thread filigree."),
    "Volt Wing": ((150, 70, 240), "Striped", "Storm", None, "Electric violet with crackling white vein patterns."),
    "Gossamer Wing": ((250, 245, 235), "Iridescent", None, None, "Cream silk wings with a rainbow shimmer at the edges."),
    "Abyssal Blue": ((15, 20, 35), "Gradient", None, "Night", "Jet black wings edged in bioluminescent blue-green."),

    "Solstice Morpho": ((250, 190, 60), "Gradient", None, None, "One wing blazing gold, the other icy blue."),
    "Spirit Dancer": ((190, 160, 235), "Iridescent", None, None, "Translucent lavender wings with starlight moving inside."),
    "Inferno Moth": ((210, 40, 40), "Gradient", None, None, "Wings of living flame from crimson to gold."),

    "Event Horizon": ((10, 10, 15), "Spotted", None, "Night", "A dark silhouette with star-trail wings."),
    "Infinity Wing": ((250, 250, 255), "Iridescent", None, None, "Wings display shifting constellations. Largest butterfly in the game."),
}
CATCH = {"Common": 5.0, "Uncommon": 4.0, "Rare": 3.0, "Epic": 2.5, "Legendary": 2.0, "Mythic": 1.5}


# ----------------------------------------------------------------------
def q(s):
    assert '"' not in s and "--" not in s and "—" not in s, s
    return '"%s"' % s


def lua_list(items):
    return "{ " + ", ".join(q(i) for i in items) + " }"


def rgb(c):
    return "Color3.fromRGB(%d, %d, %d)" % c


def families_of(name):
    return [f[0] for f in FAMILIES if name in f[3]]


def flower_rarity(name):
    return next(f[1] for f in FLOWERS if f[0] == name)


def gen_flowers():
    L = []
    a = L.append
    a("-- FlowerDatabase.lua (ModuleScript in ServerStorage)")
    a("-- GENERATED by tools/gen_databases.py from FLOWER_DESIGN_BIBLE.md. Edit the generator, not this file.")
    a("-- 32 flowers across 6 rarity tiers.")
    a("-- ID rule: flower id + \"Seed\" is the seed item, \"Flower_\" + id is the mesh in ServerStorage.")
    a("")
    a("local FlowerDatabase = {}")
    a("")
    a("FlowerDatabase.Flowers = {")
    for tier in TIERS:
        group = [f for f in FLOWERS if f[1] == tier]
        a("\t-- ============ %s (%d flowers) ============" % (tier.upper(), len(group)))
        for (name, rarity, grow, sell, seed, c1, c2, shape, lore, cat, bf, special) in group:
            fid = pid(name)
            a("\t{")
            a("\t\tid = %s," % q(fid))
            a("\t\tname = %s," % q(name))
            a("\t\trarity = %s," % q(rarity))
            a("\t\tmeshName = %s," % q("Flower_" + fid))
            a("\t\tgrowthTime = %d," % grow)
            a("\t\tsellPrice = %d," % sell)
            a("\t\tseedPrice = %s," % (seed if seed is not None else "nil"))
            a("\t\tobtainedBy = %s," % q("Shop" if seed is not None else "Hybrid"))
            a("\t\tbloomConditions = nil,")
            a("\t\tplantConditions = %s," % PLANT_CONDITIONS.get(name, "nil"))
            a("\t\tcatAttraction = { %s }," % q(pid(cat)))
            a("\t\tbutterflyAttraction = { %s }," % q(pid(bf)))
            a("\t\tcolor = %s," % rgb(c1))
            a("\t\tsecondaryColor = %s," % rgb(c2))
            a("\t\tshape = %s," % q(shape))
            a("\t\tdescription = %s," % q(lore))
            a("\t\tspecial = %s," % (q(special) if special else "nil"))
            a("\t\tfamilies = %s," % (lua_list(families_of(name)) if families_of(name) else "{}"))
            a("\t},")
        a("")
    L.pop()
    a("}")
    a("")
    a("-- Hybridization recipes (bible Appendix).")
    a("-- parents: 2 or 3 flower IDs that must all be fully grown. Order does not matter.")
    a("-- conditions: extra requirements checked by FlowerGrowthEngine.")
    a("-- Success chance comes from FlowerDatabase.HybridChance by the rarity of the result.")
    a("FlowerDatabase.HybridRecipes = {")
    last = None
    for parents, result, cond in RECIPES:
        r = flower_rarity(result)
        if r != last:
            a("\t-- Result: %s" % r)
            last = r
        a("\t{ parents = %s, result = %s, resultRarity = %s, conditions = %s }," % (
            lua_list([pid(p) for p in parents]), q(pid(result)), q(r), cond or "nil"))
    a("}")
    a("")
    a("-- Success chance per attempt (bible Part 5).")
    a("-- cloverbloom and honeyveil apply when that flower is growing in the garden and is not a parent.")
    a("FlowerDatabase.HybridChance = {")
    for tier in TIERS[1:]:
        b, c, h, d = HYBRID_CHANCE[tier]
        a("\t%s = { base = %s, cloverbloom = %s, honeyveil = %s, doubleLuck = %s }," % (tier, b, c, h, d))
    a("}")
    a("")
    a("-- Thematic families (bible Part 6). A flower can belong to more than one.")
    a("FlowerDatabase.Families = {")
    for fid, fname, title, members in FAMILIES:
        a("\t{ id = %s, name = %s, completionTitle = %s, flowers = %s }," % (
            q(fid), q(fname), q(title), lua_list([pid(m) for m in members])))
    a("}")
    a("")
    a("-- Seasonal variants (bible Part 7). Visual variants of base flowers, not new species.")
    a("-- They do not count toward the 32 flower collection.")
    a("FlowerDatabase.SeasonalVariants = {")
    for vname, base, event, desc in VARIANTS:
        a("\t{ id = %s, name = %s, baseFlowerId = %s, eventId = %s, meshName = %s, description = %s }," % (
            q(pid(vname)), q(vname), q(pid(base)), q(event), q("Flower_" + pid(vname)), q(desc)))
    a("}")
    a("")
    a(FLOWER_HELPERS.strip("\n"))
    a("")
    return "\n".join(L)


FLOWER_HELPERS = r'''
-- Helper: every flower
function FlowerDatabase.GetAll()
	return FlowerDatabase.Flowers
end

-- Helper: get a flower by ID.
-- A seasonal variant ID returns a copy of its base flower carrying the variant's
-- id, name, mesh and description, with isVariant = true and baseFlowerId set.
local variantCache = {}

function FlowerDatabase.GetById(id)
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.id == id then
			return flower
		end
	end
	if variantCache[id] then
		return variantCache[id]
	end
	for _, variant in ipairs(FlowerDatabase.SeasonalVariants) do
		if variant.id == id then
			local base = FlowerDatabase.GetById(variant.baseFlowerId)
			if not base then
				return nil
			end
			local merged = table.clone(base)
			merged.id = variant.id
			merged.name = variant.name
			merged.meshName = variant.meshName
			merged.description = variant.description
			merged.isVariant = true
			merged.baseFlowerId = variant.baseFlowerId
			merged.eventId = variant.eventId
			variantCache[id] = merged
			return merged
		end
	end
	return nil
end

-- Helper: get all flowers of a specific rarity
function FlowerDatabase.GetByRarity(rarity)
	local results = {}
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.rarity == rarity then
			table.insert(results, flower)
		end
	end
	return results
end

-- Helper: get all flowers in a thematic family
function FlowerDatabase.GetByFamily(familyId)
	local results = {}
	for _, family in ipairs(FlowerDatabase.Families) do
		if family.id == familyId then
			for _, flowerId in ipairs(family.flowers) do
				table.insert(results, FlowerDatabase.GetById(flowerId))
			end
		end
	end
	return results
end

-- Helper: flowers the seed shop sells (Commons only, everything else is a hybrid)
function FlowerDatabase.GetShopFlowers()
	local results = {}
	for _, flower in ipairs(FlowerDatabase.Flowers) do
		if flower.seedPrice then
			table.insert(results, flower)
		end
	end
	return results
end

-- Helper: seed item ID for a flower, and back again
function FlowerDatabase.GetSeedId(flowerId)
	return flowerId .. "Seed"
end

function FlowerDatabase.GetFlowerIdFromSeed(seedId)
	return (string.gsub(seedId, "Seed$", ""))
end

-- Helper: all hybrid recipes
function FlowerDatabase.GetHybridRecipes()
	return FlowerDatabase.HybridRecipes
end

-- Helper: find the recipe whose parents are exactly the given flower IDs (any order).
-- Pass a list of 2 or 3 flower IDs.
function FlowerDatabase.FindHybridRecipe(flowerIds)
	for _, recipe in ipairs(FlowerDatabase.HybridRecipes) do
		if #recipe.parents == #flowerIds then
			local remaining = table.clone(recipe.parents)
			for _, flowerId in ipairs(flowerIds) do
				local index = table.find(remaining, flowerId)
				if index then
					table.remove(remaining, index)
				end
			end
			if #remaining == 0 then
				return recipe
			end
		end
	end
	return nil
end

-- Helper: recipe that produces a flower (nil for shop flowers)
function FlowerDatabase.GetRecipeFor(flowerId)
	for _, recipe in ipairs(FlowerDatabase.HybridRecipes) do
		if recipe.result == flowerId then
			return recipe
		end
	end
	return nil
end

-- Helper: seasonal variants for an event
function FlowerDatabase.GetVariantsForEvent(eventId)
	local results = {}
	for _, variant in ipairs(FlowerDatabase.SeasonalVariants) do
		if variant.eventId == eventId then
			table.insert(results, variant)
		end
	end
	return results
end

-- Helper: total flower count
function FlowerDatabase.GetTotalCount()
	return #FlowerDatabase.Flowers
end

return FlowerDatabase
'''


def cat_entries():
    """Cats in flower order, each with the flowers that attract it."""
    order, attract = [], {}
    for f in FLOWERS:
        cat = f[9]
        if cat not in attract:
            order.append((cat, f[1]))
            attract[cat] = []
        attract[cat].append(pid(f[0]))
    return order, attract


def gen_cats():
    order, attract = cat_entries()
    assert set(c for c, _ in order) == set(CATS), set(CATS) ^ set(c for c, _ in order)
    L = []
    a = L.append
    a("-- CatDatabase.lua (ModuleScript in ServerStorage)")
    a("-- GENERATED by tools/gen_databases.py from FLOWER_DESIGN_BIBLE.md. Edit the generator, not this file.")
    a("-- %d cats across 6 rarity tiers, one for each flower." % len(order))
    a("-- ID rule: \"Cat_\" + id is the mesh in ServerStorage.")
    a("")
    a("local CatDatabase = {}")
    a("")
    a("CatDatabase.Cats = {")
    for tier in TIERS:
        group = [c for c, r in order if r == tier]
        a("\t-- ============ %s (%d cats) ============" % (tier.upper(), len(group)))
        for name in group:
            trait, btype, bval, desc, variants, cosmetic = CATS[name]
            t = FRIENDSHIP[tier]
            follow = "follows you around the garden" if tier in TIERS[:4] else "follows you everywhere"
            a("\t{")
            a("\t\tid = %s," % q(pid(name)))
            a("\t\tname = %s," % q(name))
            a("\t\trarity = %s," % q(tier))
            a("\t\tmeshName = %s," % q("Cat_" + pid(name)))
            a("\t\tpersonalityTrait = %s," % q(trait))
            a("\t\tpassiveBonus = { type = %s, value = %.2f }," % (q(btype), bval))
            a("\t\tattractedByFlowers = %s," % lua_list(attract[name]))
            a("\t\tdescription = %s," % q(desc))
            a("\t\tvariants = %s," % lua_list(variants))
            a("\t\tfriendshipLevels = {")
            a("\t\t\t{ threshold = %d, reward = %s }," % (t[0], q(name + " Paw Print badge")))
            a("\t\t\t{ threshold = %d, reward = %s }," % (t[1], q("+%d%% %s bonus" % (max(1, round(bval * 50)), BONUS_LABEL[btype]))))
            a("\t\t\t{ threshold = %d, reward = %s }," % (t[2], q(cosmetic + " cosmetic")))
            a("\t\t\t{ threshold = %d, reward = %s }," % (t[3], q(name + " " + follow)))
            a("\t\t},")
            a("\t},")
        a("")
    L.pop()
    a("}")
    a("")
    a(CAT_HELPERS.strip("\n"))
    a("")
    return "\n".join(L)


CAT_HELPERS = r'''
-- Helper: every cat
function CatDatabase.GetAll()
	return CatDatabase.Cats
end

-- Helper: get a cat by ID
function CatDatabase.GetById(id)
	for _, cat in ipairs(CatDatabase.Cats) do
		if cat.id == id then
			return cat
		end
	end
	return nil
end

-- Helper: get all cats of a specific rarity
function CatDatabase.GetByRarity(rarity)
	local results = {}
	for _, cat in ipairs(CatDatabase.Cats) do
		if cat.rarity == rarity then
			table.insert(results, cat)
		end
	end
	return results
end

-- Helper: find cats attracted by a specific flower
function CatDatabase.GetAttractedBy(flowerId)
	local results = {}
	for _, cat in ipairs(CatDatabase.Cats) do
		for _, attractFlower in ipairs(cat.attractedByFlowers) do
			if attractFlower == flowerId then
				table.insert(results, cat)
				break
			end
		end
	end
	return results
end

-- Helper: total cat count
function CatDatabase.GetTotalCount()
	return #CatDatabase.Cats
end

return CatDatabase
'''


def bf_entries():
    order, attract = [], {}
    for f in FLOWERS:
        bf = f[10]
        if bf not in attract:
            order.append((bf, f[1]))
            attract[bf] = []
        attract[bf].append(pid(f[0]))
    return order, attract


def gen_butterflies():
    order, attract = bf_entries()
    assert set(b for b, _ in order) == set(BUTTERFLIES), set(BUTTERFLIES) ^ set(b for b, _ in order)
    L = []
    a = L.append
    a("-- ButterflyDatabase.lua (ModuleScript in ServerStorage)")
    a("-- GENERATED by tools/gen_databases.py from FLOWER_DESIGN_BIBLE.md. Edit the generator, not this file.")
    a("-- %d butterflies across 6 rarity tiers." % len(order))
    a("-- ID rule: \"Butterfly_\" + id is the mesh in ServerStorage.")
    a("")
    a("local ButterflyDatabase = {}")
    a("")
    a("ButterflyDatabase.Butterflies = {")
    for tier in TIERS:
        group = [b for b, r in order if r == tier]
        a("\t-- ============ %s (%d butterflies) ============" % (tier.upper(), len(group)))
        for name in group:
            color, pattern, weather, time, desc = BUTTERFLIES[name]
            a("\t{")
            a("\t\tid = %s," % q(pid(name)))
            a("\t\tname = %s," % q(name))
            a("\t\trarity = %s," % q(tier))
            a("\t\tmeshName = %s," % q("Butterfly_" + pid(name)))
            a("\t\tattractedByFlowers = %s," % lua_list(attract[name]))
            a("\t\tweatherCondition = %s," % (q(weather) if weather else "nil"))
            a("\t\tseasonCondition = nil,")
            a("\t\ttimeCondition = %s," % (q(time) if time else "nil"))
            a("\t\tdescription = %s," % q(desc))
            a("\t\twingColor = %s," % rgb(color))
            a("\t\twingPattern = %s," % q(pattern))
            a("\t\tcatchDifficulty = %.1f," % CATCH[tier])
            a("\t},")
        a("")
    L.pop()
    a("}")
    a("")
    a(BF_HELPERS.strip("\n"))
    a("")
    return "\n".join(L)


BF_HELPERS = r'''
-- Helper: every butterfly
function ButterflyDatabase.GetAll()
	return ButterflyDatabase.Butterflies
end

-- Helper: get a butterfly by ID
function ButterflyDatabase.GetById(id)
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		if butterfly.id == id then
			return butterfly
		end
	end
	return nil
end

-- Helper: get all butterflies of a specific rarity
function ButterflyDatabase.GetByRarity(rarity)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		if butterfly.rarity == rarity then
			table.insert(results, butterfly)
		end
	end
	return results
end

-- Helper: find butterflies attracted by a specific flower
function ButterflyDatabase.GetAttractedBy(flowerId)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		for _, attractFlower in ipairs(butterfly.attractedByFlowers) do
			if attractFlower == flowerId then
				table.insert(results, butterfly)
				break
			end
		end
	end
	return results
end

-- Helper: find butterflies that match current weather, season and time of day
function ButterflyDatabase.GetAvailableNow(currentWeather, currentSeason, currentTimeOfDay)
	local results = {}
	for _, butterfly in ipairs(ButterflyDatabase.Butterflies) do
		local weatherOk = (butterfly.weatherCondition == nil) or (butterfly.weatherCondition == currentWeather)
		local seasonOk = (butterfly.seasonCondition == nil) or (butterfly.seasonCondition == currentSeason)
		local timeOk = (butterfly.timeCondition == nil) or (currentTimeOfDay == nil)
			or (butterfly.timeCondition == currentTimeOfDay)
		if weatherOk and seasonOk and timeOk then
			table.insert(results, butterfly)
		end
	end
	return results
end

-- Helper: total butterfly count
function ButterflyDatabase.GetTotalCount()
	return #ButterflyDatabase.Butterflies
end

return ButterflyDatabase
'''


# ----------------------------------------------------------------------
# Museum slot blocks (pasted into MuseumConfig.lua between markers)
# ----------------------------------------------------------------------
MUSEUM_SECTIONS = [
    ("family_meadow", "Cottage Garden: The Meadow Basics", ["Petalune", "Sunbright", "Cloverbloom", "Puffrose"]),
    ("family_night", "Night Garden Alcove", ["Starwisp", "Moonpetal", "Duskbloom", "Abyssal Lotus", "Voidbloom"]),
    ("family_ember", "Volcanic Rock Display: The Ember Collection", ["Embervine", "Cinderflare", "Thunderpetal", "Phoenixfire"]),
    ("family_gossamer", "Floating Silk Display: The Gossamer Set", ["Windchime", "Mistwalker", "Silkveil", "Ethereal Wisteria"]),
    ("family_crystal", "Crystal Cave: The Crystal Garden", ["Frostbell", "Crystalbloom", "Celestine"]),
    ("family_waters", "Aquatic Display: The Deep Waters", ["Dewdrop", "Coralreef Dahlia"]),
    ("grand_gallery", "Grand Gallery", ["Honeyveil", "Mossbell", "Coralbud", "Twilight Rose", "Velvet Orchid",
                                        "Honeydew Lily", "Blushpetal", "Aurora Blossom", "Dreamweaver", "Solstice Crown"]),
]


def museum_blocks():
    placed = [m for s in MUSEUM_SECTIONS for m in s[2]]
    assert sorted(placed) == sorted(f[0] for f in FLOWERS), "every flower needs exactly one museum slot"
    t = "\t\t\t"
    fl = []
    for sid, label, members in MUSEUM_SECTIONS:
        fl.append(t + "{")
        fl.append(t + "\tsectionId = %s," % q(sid))
        fl.append(t + "\tlabel = %s," % q(label))
        fl.append(t + "\tdisplaySlots = {")
        for m in members:
            fl.append(t + "\t\t{ slotId = %s, label = %s, acceptsItemId = %s }," % (q("bh_" + pid(m)), q(m), q(pid(m))))
        fl.append(t + "\t},")
        fl.append(t + "},")
    cats = [t + "\t\t{ slotId = %s, label = %s, acceptsItemId = %s }," % (q("cl_" + pid(c)), q(c), q(pid(c)))
            for c, _ in cat_entries()[0]]
    bfs = [t + "\t\t{ slotId = %s, label = %s, acceptsItemId = %s }," % (q("bc_" + pid(b)), q(b), q(pid(b)))
           for b, _ in bf_entries()[0]]
    return "\n".join(fl), "\n".join(cats), "\n".join(bfs)


def localization_blocks():
    def block(pairs):
        lines, row = [], []
        for name in pairs:
            row.append("%s = %s" % (pid(name), q(name)))
            if len(row) == 3:
                lines.append("\t\t\t" + ", ".join(row) + ",")
                row = []
        if row:
            lines.append("\t\t\t" + ", ".join(row) + ",")
        return "\n".join(lines)
    return (block([f[0] for f in FLOWERS] + [v[0] for v in VARIANTS]),
            block([c for c, _ in cat_entries()[0]]),
            block([b for b, _ in bf_entries()[0]]))


if __name__ == "__main__":
    for fname, text in [("FlowerDatabase.lua", gen_flowers()), ("CatDatabase.lua", gen_cats()),
                        ("ButterflyDatabase.lua", gen_butterflies())]:
        with open(os.path.join(OUT, fname), "w") as fh:
            fh.write(text)
        print("wrote", fname, text.count("\n"), "lines")
