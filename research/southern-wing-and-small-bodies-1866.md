# The Saxon counter-attacks at Nieder Prim, and hand-to-hand losses against small bodies

18 December 2026. Round 4 of the loop Chris asked for (keep researching, building and testing
until the totals are within about 15% of history). After PR 40 Saxony stands at 4,925 lost
against 1,501 in the record. Two changes: the script of the southern wing is corrected from the
record, and one rule is made general. No number was set against the battle.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 40.

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.
- Hoh. Art.: Hohenlohe, *Letters on Artillery* (archive.org lettersonartill00walfgoog), by page.

## 1. The southern wing

### What the game did

| Fire on the Saxons, mean per battle | Men |
|---|---|
| All fire | 2,532 |
| Rifles within 250 m | 2,119 |
| of which from the 27th Brigade (14th Division) | 1,144 |
| Between 12:00 and 15:00 | 2,278 |

The script sent the Leib Brigade to attack at 12:00 and the 2nd Brigade at 13:45, and gave
neither an order to go back before the corps' retreat at 15:00. Each was halted by its
brigadier in front of a stronger enemy and then stood in the fire of needle guns for one to
three hours. The 14th Division was ordered to the Lubno hill at 11:45, was there soon after
noon, and joined the fight of its own accord.

### What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | The Leib Brigade's attack met two battalions, which went back on Jehlitz and Hradek with a loss of 2 officers and 105 men. | PS 247 | A |
| 2 | A battalion coming out of the wood on its flank "brought it to a standstill"; the battalions went back "to avoid the danger of having their line doubled up". "It was now a quarter before 1 o'clock": they stood in Nieder Prim, in the cherry plantation east of it and in the pheasantry. | PS 247 | A |
| 3 | The 2nd Brigade came up at 13:30; the second advance began "shortly before 2 o'clock" with two Austrian brigades on its left. | PS 247 | A |
| 4 | The Austrians were broken by the 68th Regiment, their fugitives ran into the 2nd Saxon Brigade, two of whose battalions "suffered great loss, particularly in officers"; two others stood and covered it, and the brigade "made good its retreat to Nieder Prim". | PS 248 | A |
| 5 | "The intended advance of the Leib Brigade was no longer feasible; both brigades were ordered to rally behind the hill of Problus", and went back through Nieder Prim under cover of 28 guns. | PS 249-250 | A |
| 6 | The 1st Brigade, the last reserve, was sent to the abatis on the south edge of the wood between Problus and Charbusitz. | PS 250 | A |
| 7 | The 14th Division "had been so delayed in defiling through Nechanitz that it was not able to complete its formation behind the Lubno hill before half past 1"; at noon it "was only just beginning to debouch". It was ready to attack Problus by 14:30 and attacked about 15:00, as the Saxons were ordered to retire. | PS 246, 251-252 | A |
| 8 | Saxon loss on the day: 1,501. | test benchmark | A |

### What is changed

Script only (`tests/history/koniggratz_1866.json`): the Leib Brigade goes back at 12:45 (row
2); the Leib and 2nd Brigades rally behind the hill of Problus at 14:15 and the 1st Brigade
goes to the edge of the wood (rows 5, 6); the 14th Division's march to the Lubno hill is
ordered at 13:00 so that it ends at 13:30 (row 7; the game has no delay at a bridge). Guessed
and marked so: the hour 14:15, and the spots on the game map.

## 2. Hand-to-hand losses against small bodies

### What the game did

Each side in a hand-to-hand fight lost a share (3% to 15%) of its own men in contact, whatever
the size of the enemy. From the logs:

- "21st Brigade with 22nd Brigade against Corps cavalry at odds of 26.0 to 1: the defenders
  were routed. Losses 291 and 51."
- "22nd Brigade against Corps artillery reserve at odds of 33336.0 to 1: the defenders were
  routed. Losses 139 and 116."

About 450 Prussians a battle were lost in this way to bodies a tenth of their size or less.

### Evidence

| # | Statement | Source | Conf. |
|---|---|---|---|
| 9 | "With respect to all the many guns which were lost, the reports of the victorious infantry declare that they in general captured only such guns as had lost their teams by fire; the others succeeded in escaping." | Hoh. Art. 77 | A |
| 10 | The 1st Guard Division, which took the gun line about Chlum, lost 1,060 in the whole day. | PS 298 (earlier notes) | A |
| 11 | The share of a body that falls in a hand-to-hand fight is a share of the men who meet an enemy. A brigade that overruns a squadron meets a squadron. | reasoning, no source | B |

No source gives a rate. Row 11 is an argument from what the table's shares mean, not a finding.

### What is changed

`combat.gd` `_melee`: each side's hand-to-hand loss is its share of the smaller of the two
bodies in contact. Equal bodies lose as before. Two checks added.

## Result, 32 battles

| | History | Before (PR 40) | Now | Against the record |
|---|---|---|---|---|
| Prussia, all losses | 9,172 | 13,847 | 13,572 | 48% over |
| Prussia, hand to hand | | 3,866 | 3,408 | |
| Prussia, unwounded prisoners | 0 | 1,045 | 1,308 | |
| First Army | 5,260 | 5,050 | 5,153 | 2% under |
| 7th Division | 2,120 | 2,281 | 2,304 | 9% over |
| Second Army | 2,265 | 6,854 | 6,633 | 2.9 times |
| Elbe Army | 1,647 | 1,944 | 1,785 | 8% over |
| Austria, all losses | 42,812 | 48,759 | 48,762 | 14% over |
| Austria, unwounded prisoners | 12,879 | 12,012 | 11,862 | 8% under |
| Austria, guns lost | 187 | 167 | 168 | 10% under |
| Saxony | 1,501 | 4,925 | 2,797 | 86% over |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.9 | 3.9 | 19% under |

Within about 15% now: the First Army, the 7th Division, the Elbe Army, Austria's total,
prisoners and guns. Still outside: the Second Army, and through it Prussia's total and the
ratio; Saxony.

## Seen, not changed

- The Prussian advanced guard on this wing was seven battalions at noon (PS 245-246); the game
  has the whole 15th Division there from 11:30, so the Leib Brigade meets 6,000 men where the
  record has two battalions.
- A brigade halted as "too strong to storm" stands and fires until ordered away. In the record
  the Leib Brigade went back in under an hour (row 2). The script now gives the order; the rule
  is untouched.
- Prussian unwounded prisoners, 1,308 a battle against few in the record: in about a quarter of
  battles the 21st Brigade gives way before an Austrian attack after 16:00, is charged by the
  reserve cavalry and, cut off, lays down its arms.
