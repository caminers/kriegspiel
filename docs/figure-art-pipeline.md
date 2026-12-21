# Putting artwork on the figures

The soldiers, horsemen, guns and colours on the field are placeholders: plain figures of a
dozen boxes each, built in `scripts/figure_models.gd`. Each one is replaced by artwork the
moment a file with the right name is put in `assets/figures/`. Nothing else has to change.

## What to make

One model per figure and pose. A unit shows one pose at a time and all its figures change
pose together, so marching is two models shown in turn and firing is a third. There are no
skeletons: with thousands of figures on the field a pose per model is what stays fast.

| Figure | Poses | Placeholder size (metres) |
|---|---|---|
| `soldier` | `stand`, `march_a`, `march_b`, `fire` | 0.67 wide, 2.5 tall to the bayonet |
| `horseman` | `stand`, `walk_a`, `walk_b` | 0.7 wide, 2.9 tall, 2.6 long |
| `gun` (in action, with its detachment) | `stand` | about 3.8 wide, 5 long |
| `limbered` (six horses, limber, gun) | `stand` | about 1.7 wide, 12 long |
| `flag` | `stand` | 4.5 tall |

## The file

- **Name:** `<army>_<figure>_<pose>` with army `prussia`, `austria` or `saxony`, for example
  `prussia_soldier_march_a.glb`. A file without the army (`soldier_fire.glb`) serves every army
  that has none of its own. A file `<army>_<figure>_stand` alone dresses that army in every
  pose until the others arrive.
- **Format:** glTF binary (`.glb`) is the one tested. `.gltf`, `.obj` and Godot scenes are
  looked for too.
- **Scale and place:** metres; the feet (or wheels, hooves) on the ground at the origin; the
  figure looks down the -Z axis; Y is up. Blender's glTF export with "+Y up" gives this when
  the figure faces -Y in Blender.
- **One mesh, one material, one colour texture.** The first mesh in the file is taken, and
  the albedo (base colour) texture of its first material is painted on it. Other maps
  (normal, roughness) are not used yet.
- **Budget:** a foot figure is drawn up to 420 times a unit and a few thousand times on
  screen. Up to about 1,500 triangles for a soldier and 3,000 for a horseman is safe; a
  512 px texture is plenty.

## Templates

`art-templates/` holds every placeholder as a `.glb` at the right size, place and facing
(28 files). Open one beside the artwork to match scale and pose. They are rebuilt with

`godot --headless --path . --script res://tools/export_figure_templates.gd`

## What the game does with it

- Figures stand four times life size (`FIGURE_SIZE` in `scripts/troops.gd`), so that they can
  be seen from where a battle is watched. Artwork is scaled the same.
- One foot figure stands for 15 men, one horseman for 8, one gun model for a gun.
- Artwork carries its own colours. The placeholder's trick of taking the army's colour on the
  coat does not apply to a textured model, so each army needs its own files.
- After adding files, open the project in the Godot editor once (or run it with `--import`)
  so that it reads them.

## Not there yet

- Faces, separate weapons and headgear as their own models (one file is one whole figure).
- Per-figure variety: every figure of a unit is the same model in the same pose.
- Fallen, kneeling, loading, charging and routing poses. Adding a pose is one line in
  `POSES` and a rule in `troops.gd` for when to show it.
- Tested with one untextured template only. A textured model from a real art tool has not
  been through it.
