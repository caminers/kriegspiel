# Shell on a wood: the wood of Sadowa, 3 July 1866

Written 23 December 2026. Follows the correction at the end of `what-guns-fired-at-1866.md`.
With guns firing at the nearest enemy in sight, the 8th Division came to its recorded loss
but II Corps did not: 267 men in 32 battles against 34 officers and 1,322 men in the record
(Prussian Staff History, Appendix XXIII).

Sources: the Prussian General Staff's *Campaign of 1866 in Germany* (archive.org
campaigningerma00abthgoog), by page.

## What the record says

- The 4th Division's main body stood "on the left bank of the Bistritz, 200 paces behind the
  Sadowa wood" from about ten (p. 202). The Fusilier Battalion of the 49th had gone to Ober
  Dohalitz and "took part in the capture of the village and the occupation of the wood".
- "In and behind the village the 2nd and Fusilier Battalions of the 49th Regiment were
  stationed"; the 1st Battalion stood in the open further right and went back to Mokrowous
  (p. 241).
- "At 12 o'clock already the severe losses from the enemy's artillery fire made it necessary
  to send forward part of General Herwarth's division also. First, the three battalions of
  the 61st and then the 1st Battalion of the 21st Regiment entered the wood" (p. 241).
- "The ten companies of the 61st Regiment, for instance, lost 10 officers and 370 men; the
  49th Regiment 5 officers and 327 men; the 71st Regiment, 9 officers and 291 men" (p. 242).
- "The 4th Division had lost so many men in the wood that General von Schmidt thought it
  necessary to extricate it." He drew five battalions towards the high road: the 2nd and
  Fusilier Battalions of the 21st to the corner of the wood, the 1st and Fusilier Battalions
  of the 9th behind them, I./21 in reserve. "As soon as the leading battalions came into the
  open country they suffered severely from the fire of the Austrian batteries", and he
  ordered them back behind the 9th (p. 243). The general advance followed soon after.
- What the fire was: "the shells which fell incessantly in the wood and the splinters they
  tore off from the trees" (p. 201); the battery in front of Lipa "poured an incessant shower
  of shrapnels and shells, not only on the Sadowa wood, but also on the reserves which stood
  behind it" (p. 236).

## What the game did

- The 4th Division's two brigades stood behind the wood all day, out of sight of the guns.
- A gun unit fires at one body. With the 4th Division's battalions put into the wood (trial,
  4 battles), they lost 8 men each: every gun fired at the 16th Brigade, the nearest body,
  which lost a fifth of its men.

## Changed

1. **Script** (`tests/history/koniggratz_1866.json`): II. and F./49 to Ober Dohalitz at
   11:00 (the hour is a guess); the 61st into the wood at 12:00 and I./21 after it; at 14:30
   II. and F./21 out to the corner of the wood on the high road with I. and F./9 behind them,
   and back at 14:50 (no hours are given for these; they are set shortly before the general
   advance). Ober Dohalitz is not among the map's places; it is put at km 14.5, 10.95, on the
   south skirt of the wood, from today's Horní Dohalice.
2. **Rule** (`combat.gd`, `shell_falls_on`): shell and shrapnel fired from beyond case-shot
   range (400 m) at a body standing in a wood or a village fall on everybody of that side in
   the same wood or village, in proportion to numbers. The guns' fire is not made greater:
   what one body took is shared. Rifle fire, and guns inside case-shot range, hit the body
   aimed at as before. Three checks.

The rule rests on the regimental losses above: three regiments in different parts of the wood,
one of them there only from noon, each lost about 300 to 380 men. It is general: the
Swiepwald, the Lipa wood, Chlum and Rosberitz are shelled the same way, by both sides.

## Thirty-two battles

| | Record | Nearest in sight | With the script and the rule |
|---|---|---|---|
| Prussia | 9,172 | 9,126 | 8,788 |
| First Army | 5,260 | 3,012 | 2,971 |
| II Corps | 1,356 | 267 | 474 |
| 8th Division | about 760 | 712 | 564 |
| 7th Division | 2,120 | 1,394 | 1,300 |
| Second Army | 2,265 | 3,873 | 3,702 |
| Elbe Army | 1,647 | 2,241 | 2,114 |
| Austria | 42,812 | 37,903 | 36,215 |
| Saxony | 1,501 | 2,635 | 2,582 |
| Losses per Prussian loss | 4.8 | 4.5 | 4.5 |

The loss is now spread over the troops in the wood as the record has it, but the sum did not
grow: the 8th Division and II Corps together lose about 1,040 against about 2,100. The total
weight of shell on a wood does not depend on how many men stand in it, and the record's
wood was crowded (14 battalions and more). That is the open point: how the effect of shell
grows with the number of men on the ground it beats. Austria's total fell by 1,700; part of
that is its own villages and woods now sharing the Prussian shell.

Results: `tests/history/koniggratz_1866_wood_of_sadowa.md`.
