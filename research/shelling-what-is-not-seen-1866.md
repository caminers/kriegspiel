# Shelling a wood without seeing who is in it, Königgrätz 1866

Written 23 December 2026. With the Second Army's orders put right
(`second-army-1866-losses-and-orders.md`) the First Army still lost 2,980 men against 5,260.

Sources: PS = Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
campaigningerma00abthgoog); ÖK = *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org
10047692bsb), pages counted from the nearest page heading in the scan.

## The record

- The Austrian centre had 160 guns in action by about eleven (ÖK about p. 281), up to 200 later
  (PS p. 236). They "kept up against the wood" of Sadowa a "very severe fire" (PS p. 201), "an
  incessant shower of shrapnels and shells" (PS p. 236), for "more than five hours" (PS p. 241).
- Those who suffered stood among the trees: the 61st, 49th and 71st lost 300 to 380 men each
  (PS p. 242).

## What the game did

Every gun unit's target was logged in one battle. A battery fires only at a body it can see,
and trees hide men standing more than 250 m inside a wood. So on the Austrian side of the
centre:

- the batteries of Brigades Prohaska, Kirchsberg, Knebel, Wimpffen and Mondel fired at nothing
  for two to four and a half hours between 08:00 and 14:42, though their neighbours were
  shelling the wood;
- the 32 guns of the 3rd Battery Division at Langenhof fired from 11:40 to 14:27 at a Prussian
  battery 1,700 m off (which shell hardly hurts) with two brigades in the wood standing nearer.

## Changed (rule, both sides)

`combat.gd`, `shells_the_place`: guns also take as their target a body in a wood or village they
cannot see, if

1. they see the near edge of the place, that is the trees (12 m) or the roofs (6 m), from the
   middle or a wing of their line, and
2. somebody of their own side sees the body there, and
3. it is beyond case-shot range (400 m).

The nearest enemy is still the target. The effect of the fire is unchanged: cover, range and
ammunition count as before, and shell on a wood is shared among everybody of that side in it. The two
heights are the ones the game already used for what trees and houses hide. No number was
chosen for this rule. How the guns come to know who is in the wood (a messenger, the smoke at
the edge) is not modelled; it takes no time. That is a simplification. Four checks in
`tests/combat_checks.gd`.

## Thirty-two battles

| | Record | Main | Second Army's orders | And this rule |
|---|---|---|---|---|
| Prussia | 9,172 | 9,268 | 7,950 | 8,639 |
| First Army | 5,260 | 3,018 | 2,980 | 3,657 |
| 3rd Division | 393 | 140 | 129 | 90 |
| 4th Division | 861 | 352 | 292 | 339 |
| 5th Division | 250 | 105 | 103 | 107 |
| 6th Division | 282 | 253 | 242 | 292 |
| 7th Division | 2,120 | 1,293 | 1,318 | 1,845 |
| 8th Division | 751 | 553 | 564 | 681 |
| Second Army | 2,265 | 4,217 | 2,941 | 2,832 |
| Guard Corps | 1,338 | 2,178 | 1,256 | 1,306 |
| VI Corps | 651 | 1,592 | 1,349 | 1,179 |
| Elbe Army | 1,647 | 2,033 | 2,029 | 2,150 |
| 16th Division | 149 | 727 | 726 | 841 |
| Austria | 42,812 | 36,730 | 34,348 | 36,137 |
| Saxony | 1,501 | 2,935 | 2,951 | 2,860 |
| Losses per Prussian loss | 4.8 | 4.3 | 4.7 | 4.6 |

Seed for seed the First Army loses 677 more (give or take 53). Most of it is the 7th Division
in the Swiepwald, now 13% under the record, and the 8th in the wood of Sadowa, 9% under. The
16th Division, already far over, loses 115 more.

## Tried and left out: shell that goes over its target

PS p. 236 has the shells falling "also on the reserves which stood behind" the wood, and
ranges were judged by eye: non-commissioned officers were 120 to 320 yards out at 1,180 yards
in trials of 1869 (Owen, *Modern Artillery*, 1873, p. 405, archive.org cu31924030759140). A
rule was built on that: troops behind the target, in the line of fire, take the same shell,
falling to none 300 m behind it. In 32 battles, before the rule above, it added 124 men to the
First Army (give or take 46) and 415 to the Second (give or take 131). The 300 m is a guess, and
the rule does little for the troops it was meant for, so it is not in the game.

## Open

- II Corps loses 429 against 1,256. The record has fights at the wood that the script lacks: an
  attack by Austrian Regiments Hess and Archduke Albrecht on the wood and Ober Dohalitz, thrown
  back with heavy loss, and attacks out of the wood by the 61st and by five battalions of the
  4th Division (ÖK about pp. 283-285; PS pp. 241-243, the last partly in the script).
- The 11th Division (1,006 against 471) and the Elbe Army's 16th Division (841 against 149).

Results: `tests/history/koniggratz_1866_shelling_unseen.md`.
