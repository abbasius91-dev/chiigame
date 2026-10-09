# Dungeon stone tileset

The current StartRoom uses `v2_sample/stone_sample.tres` and its full-resolution
texture. The older `dungeon.png` / `dungeon.tres` files below are the initial version.

Generated with the built-in imagegen tool using the approved room concept as a style reference.
Source: `dungeon_source.png`; normalized atlas: `dungeon.png` (128x128, 4x4 cells of 32px).
`dungeon.tres` is the reusable Godot TileSet. Floor cells occupy 64 world units;
wall cells occupy 32 world units. Atlas rows: floor, wall cap with face, cap, face.
The layout lives in `scenes/rooms/layouts/dungeon_stone.tscn` and is installed only in StartRoom.
Floor and Walls are saved TileMapLayer nodes with serialized cells, visible and
paintable in the editor. No runtime layout generator is attached. Open the layout
scene to edit the shared layout, or edit its children in StartRoom for local overrides.

Generation prompt:
"Generate a production texture atlas based on the approved dungeon reference.
Square image divided into exactly 4 columns and 4 rows of equal square tiles,
edge-to-edge, no margins, no gaps, no text. Crisp 32x32 pixel-art tiles enlarged
uniformly. Muted slate blue gray stone palette. Row 1: four different seamless
low-contrast stone slab floor tiles. Row 2: four horizontal wall tiles with dark
cap blocks in the top half and lighter staggered masonry in the bottom half.
Row 3: four darker charcoal stone cap tiles. Row 4: four masonry wall face tiles.
Opaque, no characters, objects, lighting, gradients, or perspective."

Rebuild in the editor environment using `tools/build_dungeon_tileset.gd`.
The script normalizes the source image and saves the TileSet; import the generated
PNG with Godot, then rerun the script to use the imported texture reference.
