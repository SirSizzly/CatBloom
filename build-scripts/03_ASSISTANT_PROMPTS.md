# CatBloom Mesh Generation Prompts
## Paste these one at a time into the Studio Assistant panel

Each prompt generates a real 3D textured mesh. After each one appears,
use Move (T), Scale (R), and Rotate (E) to position it. Set Anchored = true.

---

## MUSEUM BUILDING (do these first)

### Main Museum Structure
```
/generate_mesh a cute pastel classical museum building with six columns across the front, arched entrance doorway, triangular pediment roof, cream and stone colored walls, cozy cartoon style
```

### Museum Roof (if the main building doesn't include a good roof)
```
/generate_mesh a low poly triangular gable roof with slate green tiles, cartoon style, sized for a museum building
```

### Museum Entrance Steps
```
/generate_mesh wide stone staircase with five steps, cobblestone texture, cream and grey tones, low poly cartoon style
```

### Museum Entrance Door
```
/generate_mesh ornate arched wooden double door with iron hinges, warm brown wood, classical style
```

---

## COLUMNS AND ARCHITECTURAL DETAILS

### Classical Column (generate 6, place across the front)
```
/generate_mesh a classical fluted stone column with square base and decorative capital top, cream marble color, low poly cartoon style
```

### Decorative Pediment Medallion
```
/generate_mesh a circular stone medallion with a flower carving, golden cream color, classical architectural ornament
```

---

## WALKWAY AND PATH

### Cobblestone Path Section (generate 6-8, line them up)
```
/generate_mesh a rectangular cobblestone pathway section, grey and tan stones, flat, low poly style
```

### Path Border Stone (generate pairs for each path section)
```
/generate_mesh a low stone curb border for a walkway, grey cobblestone, long and thin
```

---

## LANDSCAPING: TREES

### Round Canopy Tree (generate 4-6)
```
/generate_mesh a cute cartoon tree with thick brown trunk and large round green canopy, low poly pastel style, cozy garden feel
```

### Small Flowering Tree (generate 2-3)
```
/generate_mesh a small ornamental tree with pink cherry blossoms, thin trunk, round canopy, cute pastel cartoon style
```

---

## LANDSCAPING: HEDGES AND BUSHES

### Round Topiary Hedge (generate 10-12)
```
/generate_mesh a round trimmed topiary hedge bush, dark green, spherical shape, garden decoration, low poly cartoon
```

### Flowering Bush (generate 4-6)
```
/generate_mesh a small bush with pink and white flowers, green leaves, cute garden decoration, low poly style
```

---

## FURNITURE AND FIXTURES

### Park Bench (generate 2-4)
```
/generate_mesh a cute wooden park bench with iron legs and armrests, warm brown wood and dark iron, cozy cartoon style
```

### Street Lamp Post (generate 6)
```
/generate_mesh a cute vintage street lamp with round glass globe on top, dark iron post with decorative base, cozy cartoon style, glowing warm light
```

### Iron Bollard (generate 10-12)
```
/generate_mesh a short iron bollard post with round top cap, dark metal, garden pathway marker
```

---

## PLANTERS AND FLOWERS

### Flower Planter Box (generate 4-6)
```
/generate_mesh a wooden flower planter box with colorful flowers growing out the top, warm brown wood with pink and purple flowers, cute cartoon style
```

### Large Decorative Urn (generate 2, flank the entrance)
```
/generate_mesh a classical stone garden urn with trailing ivy and flowers, cream colored stone, elegant garden decoration
```

---

## SIGNS

### Museum Entrance Sign
```
/generate_mesh a wooden sign post with hanging sign board, reads "Museum", warm wood with iron brackets, cute cartoon style
```

### Welcome Sign (at the start of the walkway)
```
/generate_mesh a freestanding stone welcome sign for a garden museum, cream stone with engraved text area, low poly cartoon style
```

---

## GARDEN AREA

### Raised Garden Bed (generate 6-8)
```
/generate_mesh a raised wooden garden bed planter with dark soil inside, wood plank sides with corner posts, cute farm garden style
```

### Garden Fence Section (generate enough to surround the garden)
```
/generate_mesh a cute low wooden picket fence section, white painted wood, cottage garden style, low poly
```

### Garden Arch Entrance
```
/generate_mesh a wooden garden arch with climbing roses, white painted wood trellis with pink flowers, cottage garden entrance
```

### Watering Can (decoration)
```
/generate_mesh a cute cartoon watering can, light green metal, garden tool decoration
```

### Garden Tool Rack
```
/generate_mesh a small wooden rack holding garden tools, shovel rake and trowel, cute cartoon decoration
```

---

## SHOP AREA

### Shop Building
```
/generate_mesh a cute small pastel shop building with awning over the front, display window, warm colors, cozy cartoon market stall style
```

### Shop Counter
```
/generate_mesh a wooden shop counter with display items on top, warm brown wood, cute market stall style
```

### Shop Awning/Canopy
```
/generate_mesh a striped fabric awning canopy, pink and white stripes, market stall shade cover
```

---

## WORLD DETAILS

### Grass Patch with Flowers (generate several)
```
/generate_mesh a patch of grass with small wildflowers, green grass with tiny pink yellow and white flowers, low poly nature decoration
```

### Stone Pathway Stepping Stones
```
/generate_mesh a set of flat stepping stones arranged in a path, grey and tan natural stone, garden walkway
```

### Butterfly Net (decoration near garden)
```
/generate_mesh a cute butterfly catching net on a wooden stick, white mesh net, cartoon style tool
```

### Bird Bath (garden decoration)
```
/generate_mesh a cute stone bird bath on a pedestal, cream colored stone with water detail, garden decoration
```

### Decorative Iron Fence Section
```
/generate_mesh an ornate iron fence section with fleur de lis tops, dark iron, classical garden boundary, low poly
```

---

## POSITIONING GUIDE

After generating meshes, place them at these approximate positions:

| Element | X | Y | Z | Notes |
|---------|---|---|---|-------|
| Museum building | 30 | 1 | 0 | Center of the museum area |
| Steps | 30 | 1 | -28 | In front of museum |
| Columns | 20-40 | 1 | -25 | Six across the front face |
| Walkway sections | 30 | 1 | -33 to -90 | Line up south from museum |
| Trees | 5-55 | 1 | -44 to -70 | Flank the walkway |
| Hedges | 21-39 | 1 | -36 to -86 | Line both sides of walkway |
| Lamp posts | 15-45 | 1 | -32 to -78 | Between trees |
| Benches | 10, 50 | 1 | -40 | One each side |
| Garden area | -90 | 1 | 30 | East of museum |
| Shop area | 150 | 1 | 30 | Far east |
| Spawn point | 30 | 2 | -95 | Start of walkway |

---

## TIPS

1. After generating each mesh, immediately press T (Move) and drag it to position
2. Set Anchored = true in Properties for every generated mesh
3. Use R (Scale) if something is too big or small
4. You can generate the same prompt multiple times for variety
5. If a generation doesn't look right, just delete it and re-prompt with more detail
6. Use /generate_texture on existing meshes to repaint them
7. Use /generate_material to create custom materials for the ground, walls, etc.
