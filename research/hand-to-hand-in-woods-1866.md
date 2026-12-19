# Hand to hand in woods and villages: the Swiepwald

Written 19 December 2026, as the first step on the fire-fight exchange (the game hits 2.5
Austrians for each Prussian hit; the record has 3.3, `the-austrian-missing-1866.md`).

## The fight in the wood, in the game (8 battles on the branch of PR 60)

Losses between 08:00 and 14:00, a battle:

| | Game | Record |
|---|---|---|
| Prussian 7th Division | 2,840 | 2,120, artillery left out (Staff pp. 232-234) |
| of it the 13th Brigade between 10:00 and 11:00 | 1,358 | |
| Austrian IV Corps (Brandenstein, Fleischhacker, Poeckh, Archduke Joseph) | 3,460 | |
| Austrian II Corps (Württemberg, Saffran, Thom, Henriquez) | 2,230 | |

Of the 7th Division's loss only about 700 is fire (340 rifles, 330 guns). The rest is the
bayonet and what follows a brigade "thrown out". Hand-to-hand fights in woods, a battle:

| Attacker | Fights | Attacker lost | Defender lost |
|---|---|---|---|
| Austrians | 10.2 | 1,348 | 1,863 |
| Prussians | 3.9 | 402 | 908 |

So ten Austrian assaults a battle ended at the bayonet among the trees and cost the Prussians
1,860 men that way: one fight, "the defenders were thrown out in disorder", costs a brigade
about 400 men in three minutes. Over all 32 battles Prussia lost 3,137 hand to hand, 27% of its
loss; Austria 2,271, 7% of its.

## The record

- "Bayonets were never once crossed in the open field, and but seldom in village or wood
  fights" (Boguslawski, *Tactical Deductions*, p. 81, of 1870). The game already takes the
  first half of that sentence: infantry against infantry in the open pays nothing for the
  hand-to-hand result. In woods and villages it charged the whole bill every time.
- The Saxon 1st Brigade, driven from the edge of the wood east of Problus and back through it:
  about 150 lost of 4,600, its attackers 200 of 5,600, fire and all (Saxon staff account p. 237;
  Staff p. 270). The game's bill for the same result, "the defenders were driven back", was
  5% of the defending brigade for the bayonet alone, before any fire.
- The 7th Division, in "close wood fighting" from 08:30 to 14:30 against 40 battalions: 2,120
  of about 14,000, or 2.5% an hour (`fire-and-villages-1866.md`).
- Problus village: garrison just over 200 of 13 companies, attackers 388 of a brigade (Saxon
  pp. 229-232).

## Built

In a wood or a village, infantry against infantry pays **a third** of the hand-to-hand bill
(`combat.gd`, `COVER_STEEL`). Who gives way is decided as before, and so are cut-off troops
laying down their arms. Field works keep the whole bill; so do cavalry and guns. The third is
an upper bound from the one case with both sides' numbers (the wood east of Problus: 3.3% lost
all told where the bayonet alone cost 5%); it is not a measured share and is marked as an
estimate in the code. One new check.

## Result, 32 battles, against PR 60 before this

| | Record | Before | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 11,437 | 9,964 |
| of it hand to hand | | 3,137 | 1,280 |
| First Army | 5,260 | 4,773 | 3,911 |
| 7th Division (mean; median) | 2,120 | 3,177; 2,492 | 2,456; 1,351 |
| Elbe Army | 1,647 | 2,548 | 1,964 |
| Second Army | 2,265 | 4,116 | 4,090 |
| Austria, all losses | 42,812 | 34,080 | 32,123 |
| of it hand to hand | | 2,271 | 1,029 |
| Saxony, all losses | 1,501 | 2,942 | 2,387 |
| Losses per Prussian loss | 4.8 | 3.3 | 3.6 |
| Austrians hit per Prussian hit | 3.3 | 2.5 | 2.7 |

Prussia is now 9% over the record, inside the 15% aimed at, and the Elbe Army 19% over.
Austria is further under (25%): its shortfall was never the bayonet. All ten check scripts
pass; the staged village storm now costs the attackers 8.3% (record 9%).

## Still open in the wood

- The 7th Division is destroyed outright in some battles (mean 2,456 against a median of
  1,351; Prussian prisoners average 1,517 where the record has 278 missing): a brigade broken in
  the wood is cut off and lays down its arms. The record has its beaten detachments "rallied
  ... and led forward again".
- Poeckh's brigade loses 360; in the record it broke into the wood at 10:30 and was shot to
  pieces from the flank (Staff pp. 195-196).
- Austria's 10,000: fire. The trial of infantry lining a wood's edge
  (`rifles-behind-works-and-wood-edges-1866.md`) gave Austria 2,200 more; it needs evidence of
  how the edges of the Swiepwald were manned.

Full tables: `tests/history/koniggratz_1866_hand_to_hand_in_woods.md`.
