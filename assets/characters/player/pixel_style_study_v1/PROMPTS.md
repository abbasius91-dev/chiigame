# Pixel hero style study v1

All four images are static direction prototypes generated with the built-in
image generator. They are not production sprites or animation frames yet.
The existing hero image at `C:\work\chilldev\tmp\hero_idle_final.png` was used
only as a costume/identity reference.

## A — Micro 24x32

Orthographic south-facing top-down RPG sprite. Closed steel helmet, dark armor,
teal scarf, burgundy accent and lowered sword. Six-color target palette, hard
pixel clusters, large helmet, compact torso, two separated blocky boots. No
isometry, shadow, floor, text, animation frames or fine surface detail.

## B — Classic 32x48

Classic 16-bit orthographic top-down RPG sprite, south-facing. Nine-color target
palette, one-pixel logical outline, readable visor, teal scarf, one steel
shoulder pad, belt tab, sword and full-size boots. Neutral shoulder-width stance.
Designed for four cardinal directions and short six-frame run cycles.

## C — Chunky 48x64

Chunky orthographic top-down pixel sprite, south-facing. Twelve-color target
palette and broad graphic masses: helmet, scarf, torso, shoulder pad, gloves,
legs, large boots and sword. More costume readability, but more shapes must be
kept consistent between animation frames.

## D — Overhead 32x32

Nearly overhead orthographic action-RPG sprite, south-facing. Helmet-and-
shoulders dominate the silhouette; compact body, short separated legs and large
boots. Four main character colors plus outline. Optimized for the lowest
four-direction animation workload, at the cost of readable leg mechanics.

## E — High-overhead classic hybrid

Combined prototype requested after the initial comparison. It takes the classic
16-bit rendering language and readable armor masses from B, then raises the
orthographic camera above D to roughly 75–80 degrees. The top of the helmet and
shoulders dominate; the torso is foreshortened, while the separated legs and
large boots remain visible. Target logical grid: 32x40, eight character colors,
one static south-facing frame, no isometric projection, floor spot or shadow.

## F — Reference-driven chibi turnaround

Four static cardinal views based on the supplied compact top-down RPG
references. Target logical box per direction: 20x24. Helmet/head occupies about
half of the full height, shoulders are one broad cluster, torso is compact, and
legs are reduced to 3–4 logical pixels with large single-cluster boots. Costume
is limited to the steel helmet, dark body, teal scarf/cape, one burgundy accent
and a tiny sword silhouette. This is a direction study, not an animation atlas.

## East animation test — deterministic rebuild

The built-in generator was first prompted for a two-row, four-column east-facing
idle/run atlas. Its output was retained as a source study, but not accepted as a
game-ready sequence because the helmet and torso changed between frames.

The accepted test atlas was rebuilt on a 24x28 logical grid. One identical body
sprite is reused in every frame and the short legs are animated separately:

- idle: neutral, one-pixel compression, neutral, one-pixel compression;
- run: rear contact, passing pose, forward contact, passing pose;
- contact frames are low; passing frames lift the body by one logical pixel;
- neither boot extends more than two pixels beyond the torso silhouette.

The resulting atlas is 96x56 pixels: four idle frames on the first row and four
run frames on the second row. It has a transparent background and no baked
shadow.

## Shared constraints for the next production pass

- No isometric projection.
- One fixed logical pixel grid and nearest-neighbor scaling.
- No generated interpolation between frames.
- No ground spot, baked shadow or background in the exported sprite.
- Every run frame must be drawn as the next phase of one continuous gait cycle.
