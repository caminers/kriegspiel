# Guns put out of action by gun fire, 1866

18 December 2026. Round 9 of the loop towards 15% of history. After PR 45 the Austrian batteries
fire at the Prussian batteries they can see, and Prussia loses 23 guns a battle against none in
the record. No number was set against the battle.

Confidence: A = stated outright in the source.

## Source

- Hoh.: Prince Kraft zu Hohenlohe-Ingelfingen, *Letters on Artillery*, by page.

## What the game did

A battery lost one gun for every ten hits on it, whatever fired them. Until PR 45 batteries
were seldom the nearest target of other batteries, so the rule hardly showed.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | "In the great battle of Königgrätz we captured nearly 200 guns; not one in the whole number, as far as I know, had been injured by fire." | Hoh. 73 | A |
| 2 | In the whole war: a Prussian battery obliged an Austrian one to retire at Nachod; "during the battle of Soor an Austrian battery left one disabled gun behind it"; at Schweinschädel two Austrian batteries left their position. "But this was all, absolutely all." | Hoh. 73 | A |
| 3 | "where indeed, during the whole of the war of 1866, have we succeeded in hitting a target which was worth the trouble of hitting?" | Hoh. 73 | A |
| 4 | At Chlum the Austrian gun line fell into disorder when limber-boxes blew up; "these explosions were principally due to the explosive bullets of the infantry", who had come within 200 or 300 paces. | Hoh. 24, 67 | A |

So in 1866 guns went out of action because rifles shot down their teams and detachments, or
because they were taken; shell fire did not dismount them.

## What is changed

`combat.gd`, step 2 of `resolve`: only the small-arms part of the hits on a battery counts
towards putting its guns out of action. Shell and shrapnel still cost a battery men (half the
hits, as before). Everything about rifles on guns from PRs 24 and 26 is as it was.

This is the artillery of 1866. Hohenlohe has Prussian guns destroying batteries at Sedan (about p. 273),
so 1870 will need its own figure; none is set here.

Two checks in `tests/combat_checks.gd` ("Gun against gun"): after an hour's duel at 775 m both
batteries have lost men and neither a gun.

## Result, 32 battles

Seeds 1 to 32, against PR 45. Full tables in `tests/history/koniggratz_1866_gun_duel.md`.

| | History | PR 45 | Now |
|---|---|---|---|
| Prussian guns lost | 0 | 23 | 3 |
| Austrian guns lost | 187 | 177 | 180 |
| Prussia | 9,172 | 11,514 | 11,538 |
| Second Army | 2,265 | 4,957 | 4,969 |
| Austria | 42,812 | 49,831 | 49,932 |
| Saxony | 1,501 | 1,967 | 1,967 |
| Austro-Saxon losses per Prussian loss | 4.8 | 4.6 | 4.6 |

The men's losses do not move. Within 15%: the ratio, the First Army (5,085), the 7th Division,
the Elbe Army (1,483), Austrian prisoners (12,465) and guns. Outside: Prussia 26% over (the
Second Army 2.2 times its record), Austria 17% over, Saxony 31% over.

## Not found

- Guns disabled by fire on the Prussian side in 1866, beyond Hohenlohe's general statement.
