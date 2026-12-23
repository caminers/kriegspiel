# The Second Army's losses at Königgrätz, and the orders that caused them in the game

Written 23 December 2026. On main the Second Army lost 4,217 men in the mean of 32 battles
against 2,265 in the record, while the First Army lost 3,018 against 5,260. The two errors hid
each other in the Prussian total. This note takes the Second Army; the First is in
`shell-on-troops-in-depth-1866.md`.

Sources: PS = Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
campaigningerma00abthgoog); ÖK = *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org
10047692bsb). ÖK pages marked "about" are counted from the nearest page heading in the scan.

## The official losses by division

PS Appendix XXIII, pp. 600-606, read from the page images, officers and men together. They now
stand in the `history` block of the script, so every report compares them.

| | Record | Main, 32 battles |
|---|---|---|
| First Army | 5,260 | 3,018 |
| 3rd Division | 393 | 140 |
| 4th Division | 861 | 352 |
| 5th Division | 250 | 105 |
| 6th Division | 282 | 253 |
| 7th Division | 2,120 | 1,293 |
| 8th Division | 751 | 553 |
| Cavalry Corps | 418 | 301 |
| Second Army | 2,265 | 4,217 |
| 1st Guard Division | 1,060 | 2,104 |
| 2nd Guard Division | 209 | 75 |
| I Corps | 276 | 446 |
| 11th Division | 471 | 1,273 |
| 12th Division | 111 | 319 |
| Elbe Army | 1,647 | 2,033 |
| 14th Division | 740 | 431 |
| 15th Division | 655 | 875 |
| 16th Division | 149 | 727 |

Correction: two earlier notes gave II Corps 1,356 men lost and the 8th Division "about 760".
The page images have 34 officers and 1,222 men (1,256) and 751. The notes are corrected.

## What the record says, and what the game did

**The Guard at Horenowes.** In the game both brigades of the 1st Guard Division marched at
11:15 to rifle range of the village and stood there until 13:20, losing about 700 men. In the
record only the advance guard went forward at 11:15, into Wrchownitz and Zelkowitz; its
batteries opened from between the two about 11:30; at noon the main body was still forming line
to its left rear; five companies took Horenowes just before one, when Austrian II Corps was
already going back; then the division gathered on the height (PS pp. 213, 216-219).

**The 12th Division at Lochenitz.** The game sent the whole brigade against Brigade Henriquez
for two hours. In the record a few companies fought at the hut camp and the village, against a
rearguard, while Henriquez's brigade was already passing the Elbe (ÖK about p. 319; PS pp. 230,
267); the rest was held back, gathered east of Nedelist (ÖK about p. 353) and followed the
11th Division towards Sweti (ÖK, about 17:00).

**The 11th Division before Sweti.** In the game it stood for forty minutes in a fire fight with
Archduke Joseph's and Fleischhacker's whole brigades. In the record Joseph's brigade went back
when Hanenfeldt's came up, leaving two battalions (ÖK about p. 358; PS p. 268); most of IV Corps
had already marched on for Plotist (ÖK about pp. 375-376); and Fleischhacker was not there at
all: thrown back near Maslowed, he went through the wood between Lipa and Chlum and round to the
south (PS pp. 227-228; ÖK about pp. 350-351).

## Changed (script only, no rule)

`tests/history/koniggratz_1866.json`, by the passages above: the 1st Guard Division by
brigades from 11:15 to 12:45; the 12th Division's brigade by battalions from 14:28, one of them
at Lochenitz; Henriquez by battalions from 14:38 with a rearguard of two; Archduke Joseph by
battalions from 16:05 with a rearguard of two; Fleischhacker, Brandenstein, Poeckh and the
corps guns by their own roads.

Guesses: the hours between the ones the histories give; which two battalions were Henriquez's
rearguard ("detachments of IR 27" and the 3rd of IR 14 at the bridges); all map positions
between named places; the whole 2nd Guard Brigade still attacks Horenowes, where the record has
five companies, because later orders need it as one body.

## Thirty-two battles

| | Record | Main | With these orders |
|---|---|---|---|
| Second Army | 2,265 | 4,217 | 2,941 |
| Guard Corps | 1,338 | 2,178 | 1,256 |
| 1st Guard Division | 1,060 | 2,104 | 1,178 |
| 2nd Guard Division | 209 | 75 | 78 |
| I Corps | 276 | 446 | 337 |
| 11th Division | 471 | 1,273 | 1,150 |
| 12th Division | 111 | 319 | 199 |
| First Army | 5,260 | 3,018 | 2,980 |
| Elbe Army | 1,647 | 2,033 | 2,029 |
| Prussia | 9,172 | 9,268 | 7,950 |
| Austria | 42,812 | 36,730 | 34,348 |
| Saxony | 1,501 | 2,935 | 2,951 |
| Losses per Prussian loss | 4.8 | 4.3 | 4.7 |

The Guard is now where the record has it. The 11th Division is not: it still loses more than
twice its 471, spread over the whole afternoon and over many different Austrian units, half of
it to guns. The Prussian total falls further from the record, because the First Army's
shortfall is no longer hidden by the Second Army's excess.

Results: `tests/history/koniggratz_1866_second_army_orders.md`.
