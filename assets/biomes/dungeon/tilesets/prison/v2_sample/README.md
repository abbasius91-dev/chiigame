# Dungeon v2 art sample

This sample follows the original approved dungeon concept, generated with the
built-in imagegen tool. `stone_patch.png` is kept at its original resolution;
it is not reduced to the old 128px atlas. `stone_sample.tres` slices it into 64
atlas cells. The saved layout is `scenes/rooms/layouts/dungeon_stone_v2_sample.tscn`.
Floor and Walls are ordinary editable TileMapLayer nodes, not runtime drawing.

This is an adjacency-preserving sample, not an interchangeable terrain set:
each cell retains its original neighbor, so continuous grout lines are preserved.
Do not randomly mix these cells or repeat the whole patch as a seamless texture.
StartRoom uses dedicated prison_floor and prison_walls tilesets in its saved
`scenes/rooms/types/start_room/start_room_layout.tscn` layout, with a west corridor
and a second chamber in the same location. `Boundaries/LocationOutline` in
StartRoom is a saved segment-mode CollisionPolygon2D around both rooms and corridor.
The shared `dungeon_stone.tscn` remains the original single-room layout.
Its floor extends the interior with mirrored blocks, keeping edge pixels continuous.
The floor excludes the source column containing the west wall's shadow.
North/south walls use the two upper atlas rows; east/west walls use the left column.
The initial single-room layout can be rebuilt using
`tools/build_start_room_stone_layout.gd`; this does not rebuild the current location.
Edit the current location's saved Floor/Walls and collision outline in Godot.
Runtime never regenerates the layout.

## Inner corners

TileSet source 1 is `inner_corners.png`, with four columns (upper left, upper
right, lower left, lower right) and two rows per corner. Paint each column as a
two-cell vertical pair on Walls. It uses the same 156px cell size as source 0.
StartRoom has its own corner graphics in ../prison_corners.png.
`inner_corners_source.png` preserves the imagegen preview approved by the user;
`tools/build_dungeon_inner_corners.gd` extracts and scales the corner regions
with nearest-neighbor sampling and installs the atlas without replacing source 0.
Gameplay collision remains in the location's authored outline.

## Doorways

TileSet source 2 now uses `doorways_integrated.png` (8x8 cells). Its wall modules
have a stone floor threshold instead of a black pit, and use original source-0
wall cells at their connecting ends. North/south scenes contain 4x2 cells;
east/west scenes contain 1x4 cells, matching the location's side-wall thickness.
Reusable scenes are in `scenes/enviroment/room_exit/doorways/`:
`north.tscn`, `east.tscn`, `south.tscn`, `west.tscn`. Their origin is the wall boundary
at the opening's center, so they sit directly at the exit position without an offset.
North and east frames are installed under StartRoom's existing exit nodes.
The old procedural plank placeholders are disabled there; exit interaction remains.
`doorways_integrated_source.png` is the built-in imagegen source; the atlas was
normalized with nearest-neighbor sampling using `tools/build_dungeon_doorways.gd`.
The older isolated frame textures are kept as prior versions and are not used.

Prompt specification: match the original concept's large irregular muted slate
flagstones, quiet thin grout, sparse cracks, chunky dark wall caps and lighter
staggered inward wall faces. Generate one continuous top-left corner patch,
north and west walls only, no hero, props, lighting or labels. Use crisp pixel
clusters and preserve coherent masonry throughout for slicing into an 8x8 atlas.
