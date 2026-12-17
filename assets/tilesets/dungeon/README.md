# Dungeon stone tileset

Open `scenes/rooms/types/start_room/start_room_layout.tscn` in Godot.
Select Floor and fill any area with the first slab from `prison_floor.tres`.
All four slabs have identical borders and can be mixed in any order.
Each 16 px tile occupies 64 world units. Keep both layers at scale 4.

On Walls, `prison_walls.tres` source 0 contains outer corners, horizontal
wall pairs and a vertical section. Mirror pairs vertically for the south
wall and horizontally for the east wall. Source 1 contains four corridor
turns. Paint both cells of a column together. Source 2 contains doorways.
RoomExit uses the room's wall tileset for DoorTiles and aligns the artwork
with the tile grid. To refresh the prison thresholds after changing the first
floor slab, run `godot --headless --script tools/build_prison_tiles.gd` and
reimport the generated PNGs in Godot.
If the footprint changes, edit `Boundaries/LocationOutline` in StartRoom too.

## Original atlas

Generated with the built-in imagegen tool using the approved room concept as a style reference.
Source: `dungeon_source.png`; normalized atlas: `dungeon.png` (128x128, 4x4 cells of 32px).
`dungeon.tres` is the reusable Godot TileSet. Floor cells occupy 64 world units;
wall cells occupy 32 world units. Atlas rows: floor, wall cap with face, cap, face.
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
