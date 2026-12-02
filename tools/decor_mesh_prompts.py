"""Prompts and sizes for the decoration meshes.

Each mesh is generated with the prompt  "Decor_<id>: <description>. <STYLE>"
and filed into ReplicatedStorage.Assets as Decor_<id> by running the
ServerStorage.FileGeneratedMeshes module in Studio. Sizes are in studs (x, y, z);
one yard tile is 1.8 studs.
"""

STYLE = ("Cute stylized low poly game prop, soft pastel colors, cozy storybook garden style, "
         "smooth rounded shapes, single object, no ground plane, no background")

DECOR = {
    # Fences
    "picket_fence": ("a short section of white picket fence with rounded picket tops", (3.6, 2.2, 0.5)),
    "stone_wall": ("a short low garden wall of stacked rounded fieldstones with a little moss", (3.6, 2, 0.9)),
    "bamboo_fence": ("a short section of bamboo pole fence tied with twine", (3.6, 2.4, 0.5)),
    "wrought_iron_fence": ("a short section of elegant dark wrought iron garden fence with curled scrollwork", (3.6, 2.4, 0.4)),
    "hedge_wall": ("a short section of neatly trimmed boxy green hedge with tiny white flowers", (3.6, 2.2, 1)),
    "rose_trellis_fence": ("a short wooden lattice trellis fence covered in climbing pink roses", (3.6, 2.6, 0.6)),
    # Paths
    "dirt_path": ("a flat square patch of packed brown dirt garden path with a few pebbles", (1.8, 0.2, 1.8)),
    "cobblestone_path": ("a flat square garden path tile of rounded grey cobblestones", (1.8, 0.25, 1.8)),
    "stepping_stones": ("two flat round grey stepping stones with moss at the edges", (1.8, 0.25, 1.8)),
    "brick_path": ("a flat square garden path tile of warm red bricks in a herringbone pattern", (1.8, 0.25, 1.8)),
    "crystal_path": ("a flat square garden path tile of glowing pale blue crystal slabs", (1.8, 0.3, 1.8)),
    "autumn_leaf_path": ("a flat square stone path tile scattered with orange and red autumn leaves", (1.8, 0.3, 1.8)),
    # Seating
    "wooden_bench": ("a cozy wooden garden bench with a curved back and a small pink cushion", (3.4, 2, 1.5)),
    "garden_chair": ("a small white wooden garden chair with a pastel cushion", (1.5, 2.2, 1.5)),
    "tree_swing": ("a wooden swing seat hanging by two ropes from a small curved wooden frame", (1.6, 3.6, 3.2)),
    "hammock": ("a lavender fabric hammock strung between two short wooden posts", (3.5, 2, 1.5)),
    "picnic_blanket": ("a pink and white checkered picnic blanket with a wicker basket and a teapot on it", (3.4, 0.9, 3.4)),
    "mushroom_stool": ("a chubby red mushroom stool with white spots", (1.5, 1.4, 1.5)),
    "summer_hammock": ("a bright tropical striped hammock strung between two short palm posts", (3.5, 2.4, 1.5)),
    # Lighting
    "garden_lantern": ("a small wooden garden lantern post with a warm glowing glass lantern on top", (1, 3, 1)),
    "fairy_lights": ("two thin wooden poles with a string of warm glowing fairy light bulbs hanging between them", (3.5, 3.2, 0.5)),
    "candle_cluster": ("a cluster of five cream candles of different heights on a small stone plate, with flames", (1.3, 1.3, 1.3)),
    "paper_lanterns": ("three round pastel paper lanterns hanging from a curved wooden pole", (1.5, 3.2, 1.5)),
    "firefly_jar": ("a glass jar full of glowing yellow fireflies sitting on a small tree stump", (1.2, 1.6, 1.2)),
    "aurora_lamp": ("a magical tall crystal lamp glowing with soft aurora colors of teal, pink and violet", (1.2, 3.2, 1.2)),
    "snow_globe_lamp": ("a snow globe lamp on a wooden post with a tiny snowy pine tree inside", (1.2, 3, 1.2)),
    # Water features
    "small_fountain": ("a small round two tier stone garden fountain with blue water", (3.4, 3.2, 3.4)),
    "koi_pond": ("a round stone rimmed koi pond with blue water, lily pads, a pink lotus and two orange koi fish", (5.2, 0.9, 5.2)),
    "birdbath": ("a stone birdbath on a pedestal with blue water and a tiny bluebird perched on the rim", (1.5, 2.4, 1.5)),
    "stream_bridge": ("a small arched wooden footbridge over a short strip of blue stream", (5.2, 2, 3.4)),
    "wishing_well": ("a round stone wishing well with a little shingled roof, a bucket and a rope", (3.2, 4.4, 3.2)),
    # Statues
    "garden_gnome": ("a cheerful garden gnome with a red pointed hat and a white beard", (1.3, 2, 1.3)),
    "cat_statue": ("a smooth white stone statue of a sitting cat on a small round plinth", (1.3, 2.2, 1.3)),
    "butterfly_sculpture": ("a pastel metal sculpture of a butterfly with open wings on a thin stand", (1.5, 2.6, 1)),
    "angel_statue": ("a gentle white marble statue of a small winged garden angel holding a flower, on a plinth", (1.5, 3.6, 1.5)),
    "crystal_obelisk": ("a tall glowing pale blue crystal obelisk on a stone base", (1.3, 4, 1.3)),
    "cherry_blossom_tree": ("a small cherry blossom tree with a curved trunk and a fluffy pink blossom canopy", (3.5, 5.5, 3.5)),
    "ice_sculpture": ("a sparkling clear ice sculpture of a swan on an icy block", (1.5, 3, 2.6)),
    # Planters
    "terracotta_pot": ("a terracotta flower pot overflowing with pink and yellow flowers", (1.4, 1.8, 1.4)),
    "raised_bed": ("a wooden raised garden bed filled with soil and colorful tulips", (3.4, 1.4, 1.6)),
    "hanging_basket": ("a hanging flower basket overflowing with purple petunias on a curved iron hook post", (1.4, 3.2, 1.4)),
    "vine_trellis": ("a wooden garden trellis covered in green vines with small white flowers", (1.5, 3.2, 0.7)),
    "floating_planter": ("a magical round stone planter floating above a small glowing base, full of blue flowers", (1.4, 2.8, 1.4)),
    "pumpkin_patch": ("a small wooden framed pumpkin patch with three orange pumpkins and curly vines", (3.4, 1.6, 3.4)),
    # Arches
    "wooden_arbor": ("a wooden garden arbor arch with lattice sides and green leaves on top", (3.4, 4.2, 1.2)),
    "rose_arch": ("a garden arch completely covered in pink climbing roses", (3.4, 4.2, 1.2)),
    "garden_gate": ("a white wooden garden gate with two posts and a little heart cutout", (3.4, 2.8, 0.6)),
    "moongate": ("a round stone moon gate, a circular opening in a low stone wall", (3.5, 4.2, 1)),
    # Signs
    "garden_sign": ("a small wooden garden sign on a post with a painted flower", (1.4, 2.2, 0.5)),
    "welcome_sign": ("a small wooden sign on a post with a painted heart and a tiny bird sitting on top", (1.5, 2.4, 0.5)),
    "museum_signpost": ("a wooden signpost with two arrow boards pointing different ways and a little lantern", (1.5, 3, 1)),
}

if __name__ == "__main__":
    for deco_id, (description, size) in DECOR.items():
        print(f"Decor_{deco_id}: {description}. {STYLE} | size {size}")
