# Where the Austrian army's gun reserve stood, 3 July 1866

18 December 2026. After PR 39 the test has the Prussian Second Army at 7,576 lost against 2,265
in the record, and the First Army 17% under its record. This note is round 3 of the loop Chris
asked for (keep researching, building and testing until the totals are within about 15% of
history). It corrects the script and the order of battle from the record. No rule is changed and
no number is set against the battle.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 39.

## Sources

- ÖK: *Österreichs Kämpfe im Jahre 1866*, vol. III (Austrian General Staff), by page.
- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.
- Hoh. Art.: Hohenlohe, *Letters on Artillery* (archive.org lettersonartill00walfgoog), by page.

## What the game did

The army's gun reserve was one counter of 128 guns. The script sent all of it at 10:30 to the
plateau west of Nedelist, facing north, and said so: "the game has the reserve as one counter of
128 guns, so twice the real number goes there". Measured, per battle:

| Fire of the Army Artillery Reserve on | Men |
|---|---|
| 21st Brigade (11th Division) | 1,011 |
| 22nd Brigade (11th Division) | 847 |
| 1st Guard Brigade | 302 |
| First Army | 0 |

That is 2,160 of the Second Army's 7,576, from one counter. The First Army, which the record has
under 160 guns from 11:00, was 17% under its record.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | The reserve had 16 batteries, 128 guns, in four divisions: 1st the horse batteries 2, 3, 4/VI and 6/XII; 2nd batteries 7-10/VI; 3rd 7-10/XI (8-pounders); 4th 7-10/XII. | ÖK, order of battle in the appendix (page number not legible), 271 (footnote) | A |
| 2 | By 07:30 all four stood behind VI Corps' camp. About 09:00 army headquarters divided them: the 3rd and 4th under Colonel von Tiller went to the height of Chlum and unlimbered south-west of the village; the 1st and 2nd under Lieutenant-Colonel von Hofbauer stayed. | ÖK 270-271 | A |
| 3 | Towards 10:30 several of X Corps' batteries had fired away their ammunition. Gablenz asked for more, and batteries 7-10/XI came into "the great gun line at Langenhof"; at 11:00 there were 20 batteries, 160 guns, at Lipa and Langenhof, firing without a break on the three Prussian divisions across the Bistritz. | ÖK 280-281 | A |
| 4 | At half past two the 3rd Division, out of ammunition, was relieved by the 4th, which came into the gun line west of Langenhof. | ÖK 354-355 | A |
| 5 | After 10:00 two divisions, 64 guns, came up to the plateau west of Nedelist; they stood between Chlum and Nedelist. | PS 212, 220; ÖK 320-321 | A |
| 6 | The 1st Division had to cease fire while Archduke Joseph's brigade crossed its line of fire, fired some rounds of case at the Guard, and went back behind the hollow way from Rosberitz to Nedelist; then it unlimbered east of Rosberitz at case range "but could not attain its object". | ÖK 342-343, 348-349 | A |
| 7 | The 2nd Division, in action west of Nedelist, was driven on Sweti "with heavy losses" when the II/50th took the village; later it stood north of Sweti until Hanenfeldt's brigade forced it back. | ÖK 352-353, 356-357 | A |
| 8 | Parts of the 1st and 2nd Divisions and VI Corps' reserve batteries stood between Wsestar and Sweti and covered I Corps' retreat; they then went back on Briza and Plotist, having lost about half their guns. | ÖK 362-369 | A |
| 9 | "The effect produced by the Austrian artillery ... they used their artillery in very much larger masses"; "as a general rule, during the campaign of 1866 the artillery of both sides shot badly"; no Prussian infantry attack was stopped by gun fire alone. | Hoh. Art. 75-78 | A |
| 10 | At about 4,000 paces "the fire did but little harm on either side"; shells "falling at a high angle, buried themselves deeply in the ground". | PS about 246; Hoh. Art. 61 | A |

## What is changed

1. `tools/make_scenario.py` splits the reserve into its four divisions of 32 guns (rows 1, 2).
   All four keep the workbook's one gun rating; the record has 8-pounders in the 3rd and horse
   batteries in the 1st, and that is not yet in the data.
2. The script follows rows 2 to 8: the 3rd and 4th Divisions to the height south-west of Chlum
   at 09:00, the 3rd into the line west of Langenhof at 10:30, relieved by the 4th at 14:30; the
   1st and 2nd between Chlum and Nedelist from 10:30, back between Wsestar and Sweti from 15:00,
   off the field at 16:30. Guessed, and marked so in the script: which of the two divisions
   stood nearer Chlum, where the relieved 3rd Division went, the hour of 15:00 (from Chlum's
   fall at 14:45), and the spots on the game map.

## Result, 32 battles

| | History | Before (PR 39) | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 13,985 | 13,847 |
| First Army | 5,260 | 4,357 | 5,050 |
| 7th Division | 2,120 | 2,282 | 2,281 |
| Second Army | 2,265 | 7,576 | 6,854 |
| Elbe Army | 1,647 | 2,052 | 1,944 |
| Austria, all losses | 42,812 | 46,720 | 48,759 |
| Austria, unwounded prisoners | 12,879 | 11,291 | 12,012 |
| Austria, guns lost | 187 | 174 | 167 |
| Saxony | 1,501 | 5,134 | 4,925 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.8 | 3.9 |

The First Army is now 4% under its record (was 17% under). The Second Army is still three
times its record, Saxony over three times.

## What the gun fire now looks like (8 logged battles, mean)

| Prussians hit by fire | Men | Of which guns |
|---|---|---|
| First Army's 3rd, 4th Divisions (II Corps) | 1,813 | all |
| 1st Guard Division | 1,691 | about 1,000 |
| 11th Division | 1,384 | about 950 |
| 12th Division | 646 | about 430 |

The First Army's divisions on the Bistritz lost about 3,100 in the record (5,260 less the 7th
Division's 2,120), almost all to guns over six hours. The game gives them about 2,770 from all causes. So the
effect of guns by the hour is near the record there, and the Second Army's excess is not a
matter of gun effect in general (row 9 notwithstanding). What it is has not been found yet:
the 1st Guard Division loses 1,050 of its 1,691 between 14:00 and 16:00 about Chlum, and in two
battles of eight the 21st Brigade breaks and lays down its arms.

## Not found

- Rounds fired by the Austrian artillery, and the Second Army's losses by division.
- A number for the lessened effect of shells on the soft ground (row 10). Nothing is built on it.
