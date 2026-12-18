# Bayonet fights in the open, 1866 and 1870

17 December 2026. After PR 38 the test has Prussia at 17,588 lost against 9,172 in the record.
Chris's instruction: keep researching, building and testing, taking the recommended option, until
the totals are within about 15% of history. This note is the next round. The rule it proposes is
built in the same PR.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 38.

## Sources

- Bog.: Boguslawski, *Tactical Deductions from the War of 1870-71* (archive.org
  tacticaldeducti00bogugoog), by page.
- Hoh.: Hohenlohe, *Letters on Infantry* (archive.org lettersoninfantr00hoherich), by page.
- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page or OCR line.

## What the game does

When an attacker passes its test to close and the defender passes its test to stand, the two
fight hand to hand: a die on the odds gives the result, and each side loses 3% to 15% of the
battalions in contact (`combat.gd` `MELEE`).

| Hand-to-hand fights involving Prussians, mean per battle | Fights | Prussians lost | Austrians and Saxons lost |
|---|---|---|---|
| In the open | 20.2 | 3,711 | 3,353 |
| In a wood | 13.4 | 2,883 | 2,590 |
| In a village | 5.4 | 914 | 878 |
| All | 39 | 7,508 | 6,821 |

Prussia loses 2,700 of this as the attacker (1,570 in fights it wins) and 4,800 as the defender
(a brigade "thrown out" loses 15% of the battalions in contact, about 380 men, in three minutes).

## What the record says

| # | What | Source | Conf. |
|---|---|---|---|
| 1 | 1870: "The French seldom stood an energetic charge with cheers and beat of drum if it was made in sufficient force. Bayonets were never once crossed in the open field, and but seldom in village or wood fights" | Bog. 81 | A |
| 2 | "He who determines so to attack gains half the victory, since the enemy seldom waits to receive the assault"; "bayonet fights are rare, yet there were some in the last war" | Hoh. 35 | A |
| 3 | Schweinschädel, 29 June 1866: Austrian columns "pressed on to within 60 paces ... Here, however, their columns halted and faced about"; a battalion "at a distance of 100 paces ... wavered and halted ... stood two or three more volleys and then fled" | PS, OCR lines 9160-9172 | A |
| 4 | The same fight: "in many places the skirmishers met hand-to-hand and used the bayonet freely"; "the four companies of the 58th Regiment, the only ones that were engaged in a hand-to-hand combat, lost 11 officers and 154 men, i.e. 25 per cent" | PS, OCR lines 9165, 9491 | A |
| 5 | Chlum, 3 July: the rifle battalion at the hollow way took grape to 100 paces and was routed by a charge of three companies as it turned | PS 263 | A |
| 6 | Rosberitz, 3 July: four attacks of two or three battalions beaten off by fire; then the village carried by masses from three sides | PS 261-262 | A |
| 7 | Sedan: an attack on two companies "died away ... a few even reached the line, and there met with their fate at the muzzles of the rifles" | Hoh. 46-47 | A |

### What follows (B)

- In the open one side **gave way before the bayonets met** (1, 2, 3, 5, 7). What it cost was
  the fire on the way in and the fire on the way back.
- Hand-to-hand fighting belongs to **villages and woods**, and was seldom there too (1, 6).
- 1866 has one stated case in the open, four companies at Schweinschädel (4). So "never" is
  1870's word; for 1866 it is "hardly ever".

## Proposed (built)

1. **Infantry against infantry in the open: the odds still say who gives way, but nobody loses
   men to the bayonet.** The fire on the way in (closing volley, approach fire) and on the way
   back stays as it is. In villages, woods and works nothing changes, and nothing changes for
   cavalry or guns. Both sides.

Seen, not proposed:
- 13 hand-to-hand fights a battle in woods, where the record says "but seldom". Almost all are in
  the Swiepwald, where the staff history does describe close fighting for hours. Not looked into.
- A brigade loses the same share whether it meets a brigade or one battalion.

## Not found

- A count of bayonet fights for any battle of 1866.
- What a body lost when it was thrown out of a village by assault, apart from the fire.
