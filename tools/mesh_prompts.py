# Prompts for every generated mesh. Edit a line here to restyle one asset,
# then regenerate just that one. The asset name before the colon is what the
# game looks up in ReplicatedStorage.Assets.
STYLE = "Cozy cute storybook game asset, soft pastel colors, smooth rounded puffy shapes, single flower on a short green stem with two small leaves, no pot, no ground, no text."

FLOWERS = {
 "Petalune": ("Common", "classic five petal rosette bloom, slightly cupped, soft pink petals with a cream center"),
 "Sunbright": ("Common", "daisy with many thin petals radiating outward, warm golden yellow petals and a darker amber center disc"),
 "Dewdrop": ("Common", "single bell shaped flower hanging downward from a curved stem, light blue with pale translucent tips"),
 "Cloverbloom": ("Common", "dense round pompom bloom on a short stem, mint green with tiny white spots"),
 "Puffrose": ("Common", "dense rounded bloom like a soft cloud, pale lavender with dusty pink edges"),
 "Honeyveil": ("Common", "layered trumpet shaped flower with a wide mouth, warm amber fading to white at the tips"),
 "Mossbell": ("Common", "cluster of three small drooping bells, deep forest green with rust colored stamens"),
 "Coralbud": ("Common", "tight spiral bud just starting to unfurl, salmon pink with coral orange undertones"),
 "Starwisp": ("Uncommon", "six pointed star shaped flower with thin delicate petals, white with a faint blue silver shimmer on the edges"),
 "Frostbell": ("Uncommon", "elongated bell flower with jagged icy edges, ice blue fading to crystal white"),
 "Embervine": ("Uncommon", "several small flowers growing along a short twisting vine, deep orange to red gradient with warm glowing veins"),
 "TwilightRose": ("Uncommon", "classic rose with tightly spiraled inner petals, deep purple fading to dusty pink at the edges with a dark center"),
 "VelvetOrchid": ("Uncommon", "exotic orchid with one large petal and two wing petals, rich magenta with gold speckles"),
 "Windchime": ("Uncommon", "many tiny bell flowers hanging from thin branching silver stems, soft seafoam green"),
 "HoneydewLily": ("Uncommon", "wide open lily with curled back petals and prominent stamens, pale yellow green with dewdrop markings"),
 "Blushpetal": ("Uncommon", "large open faced bloom with ruffled edges, white center blending to deep rose at the tips"),
 "Moonpetal": ("Rare", "lotus with layered floating petals, silvery white with a pale blue glow and pearly sheen"),
 "Crystalbloom": ("Rare", "flower with geometric angular petals that look carved from clear crystal, with rainbow prismatic highlights"),
 "Duskbloom": ("Rare", "large cup shaped bloom, deep indigo petals sprinkled with tiny gold flecks like a night sky"),
 "Cinderflare": ("Rare", "spiky dahlia with sharply pointed petals, black petals with glowing ember orange veins and lava bright tips"),
 "Mistwalker": ("Rare", "wispy soft bloom whose edges fade away like mist, pale grey white with lilac undertones"),
 "CoralreefDahlia": ("Rare", "dense dahlia with many tiny petals in a spiral, ocean blue and coral pink in concentric rings"),
 "AuroraBlossom": ("Epic", "large open bloom with translucent rippling petals in a gradient of green, blue, purple and pink like the northern lights"),
 "Dreamweaver": ("Epic", "complex multi layered bloom with spiraling inner petals, soft lavender with fine threads of gold"),
 "Thunderpetal": ("Epic", "dramatic spiky bloom with jagged lightning shaped petal edges, electric violet with crackling white veins"),
 "Silkveil": ("Epic", "long drooping cascading petals that flow like silk curtains, cream white with a mother of pearl shimmer"),
 "AbyssalLotus": ("Epic", "lotus with deep ocean black petals and glowing blue green veins and edges, floating over a small dark mist pool"),
 "SolsticeCrown": ("Legendary", "grand crown shaped bloom, one half blazing gold and amber petals and the other half icy silver and blue petals"),
 "EtherealWisteria": ("Legendary", "large hanging cluster of cascading blossoms drooping from an arched stem, lavender to deep purple, semi transparent with tiny inner lights"),
 "Phoenixfire": ("Legendary", "tall upward reaching bloom with flame shaped petals, deep crimson core rising to bright gold tips"),
 "Voidbloom": ("Mythic", "geometric rose whose petals fold inward endlessly, impossible black dotted with tiny white stars"),
 "Celestine": ("Mythic", "ethereal multi layered bloom made of crystallized light, pure prismatic white with thin golden constellation lines joining the petal tips"),
}
SIZES = {"Common": (2.5, 3.5, 2.5), "Uncommon": (2.8, 3.8, 2.8), "Rare": (3.2, 4.4, 3.2), "Epic": (3.5, 5, 3.5), "Legendary": (3.8, 5.6, 3.8), "Mythic": (4, 6, 4)}

if __name__ == "__main__":
    import json
    out = []
    for fid, (rarity, desc) in FLOWERS.items():
        x, y, z = SIZES[rarity]
        out.append({"name": "Flower_" + fid, "prompt": f"Flower_{fid}: stylized fantasy flower, {desc}. {STYLE}", "size": {"x": x, "y": y, "z": z}})
    print(json.dumps(out, indent=1))
