# Rifles in line behind field works and along a wood's edge

Written 19 December 2026, after Chris's point that more men can fire from behind a wall or an
entrenchment than from a column in the open, as they already do from a village edge.

## What the game did

The share of a body's men who fire is its formation's: 0.35 for Prussian company columns, 0.25
for Saxon battalion columns, 0.20 for Austrian division masses. Since the village rule, infantry
halted in a village fires with 0.85 of the men the village holds (Problus: 11 companies of 13
on the edge). A field work gave shelter and doubled its men hand to hand, but they still fired
as a column. A wood gives cover only.

## Field works: built

- A work is manned along its parapet: "each man occupies one lineal yard along the interior
  crest", in as many ranks as the banquette takes, and the garrison is reckoned from the length
  of the crest (D. H. Mahan, *A Treatise on Field Fortification*, Note A). So the men a work
  holds are, by definition, the men who line it and fire.
- The game's works already carry that number (Battery 3 at Chlum: two earthworks, 390 paces,
  "one company each", `research/works-fatigue-breaking-off-1866.md`).
- Rule: of infantry halted in a field work, the men the work holds all fire; the rest of the
  body stays in its formation. `combat.gd`, `fire_fraction`, `PARAPET_FIRE` 1.0. Two checks.
- At Königgrätz this touches one brigade (Appiano's 7,300 at Chlum, where the works hold 340
  and 170 men). 32 battles: Prussia 11,163 to 11,154, Austria 33,702 to 33,795. The rule is for
  Düppel in 1864 and the lines of 1870, where whole battalions stood in works.
- Garden walls and hedges are the village edge and are covered by the village rule.

## Wood edges: measured, not built here (built later, see `wood-edges-1866.md`)

- General statement only: "each army was led to place great importance in the occupation of the
  borders of woods and villages" (Boguslawski, *Tactical Deductions*, p. 85, of 1870).
- One case with numbers: the Saxon 1st Brigade on the west front of the wood east of Problus
  had two of its four battalions in first line on the abatis, part of a third feeding the
  skirmish line and one in reserve inside (Saxon staff account p. 235): something over half the
  brigade on the edge, against 0.25 for its formation. Hiller's brigade lost 10 officers and 190
  men there; the game's whole 14th Division loses 312 a battle against a record of about 590.
- Trial switch `--set=combat.trial_wood_edge=0.55` (infantry halted in a wood fires with at
  least that share), 32 battles:

| | Record | Without | With 0.55 |
|---|---|---|---|
| Prussia | 9,172 | 11,154 | 11,932 |
| Elbe Army | 1,647 | 2,526 | 3,223 |
| 14th Division | about 590 | 312 | 645 |
| 7th Division | 2,120 | 3,177 | 3,196 |
| Austria | 42,812 | 33,795 | 35,972 |
| Austrian IV Corps | | 7,745 | 8,550 |
| Saxony | 1,501 | 2,929 | 3,134 |
| Losses per Prussian loss | 4.8 | 3.3 | 3.3 |

- It puts the 14th Division on the record and gives Austria 2,200 more, but one brigade on one
  wood edge is not enough to set a figure for every wood, and the Elbe Army as a whole goes
  further over. Left as a switch. What would settle it: how the edges of the Swiepwald and the
  Holawald were manned, company by company, from the regimental histories.

Results: `tests/history/koniggratz_1866_parapets.md`.
