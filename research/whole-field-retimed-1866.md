# The rest of the field sited and timed by the record

18 December 2026. Chris asked to "finish with all the troops placement and timings" after the
southern wing (`research/southern-wing-retimed-1866.md`). This note covers the First Army, the
Austrian centre, the Swiepwald, the reserves and Rothkirch's brigade, and says what was checked
and kept for the Second Army and the Austrian right. No rule is changed and no number was set
against the battle's losses.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured
from 32 battles (seeds 1 to 32).

## Source

- PS: Prussian General Staff, *The Campaign of 1866 in Germany* (English translation, 1872),
  by page (archive.org, campaigningerma00abthgoog).

## What was wrong

- The First Army's orders had no pages and sent it over the Bistritz at 08:00 to 08:15. The
  record has it cross between 09:00 and 09:45.
- X Corps stood at Langenhof from the start, its guns behind the village. The record has three
  of its brigades forward on the Bistritz until about ten and its guns west of Langenhof all day.
  In the game the corps lost about 50 men a battle.
- Orders aimed at the Swiepwald and the wood on the high road still pointed at where the
  placeholder woods had been, 0.5 to 0.9 km from the surveyed woods. The 7th Division's order
  ended west of the Swiepwald, outside it.
- The order of battle had a brigade that was not there.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | "With the exception of General Rothkirch's brigade, all troops of the Austrian-Saxon Army of the North were assembled on the battle-field." The left wing's reserve was "three weak brigades". | PS 186 | A |
| 2 | X Corps at the start: Knebel's brigade at the sugar factory, Unter Dohalitz and the wood of Sadowa; the remains of Grivicic's brigade ("three combined battalions" under Fabry) with the corps' reserve guns and lancers at Dohalicka; Wimpffen at Mokrowous; Mondel at Chlum until III Corps arrived. | PS 183 | A |
| 3 | III Corps by Archduke Ernst's order of 07:15: Prohaska at Sadowa as rearguard; Kirchsberg behind Lipa left of the road; Benedek's brigade from there to Chlum; Appiano next to it. | PS 183-184 | A |
| 4 | VI Corps "on the heights between Rosberitz and Sweti", Waldstätten right and Jonak left of the first line. The army's reserve artillery north of the high road on the heights between Wsestar and Sweti. The 3rd Reserve Cavalry Division north-east of Sweti by 08:30. | PS 184-186 | A |
| 5 | About nine the 4th Division had formed near Mzan and the 3rd at Zawadilka (forming from 08:00, done by 09:00). Prince Friedrich Karl then ordered the 8th Division and II Corps to take the crossings "but not to advance too far beyond the stream"; the reserve divisions to Sowetitz, the reserve artillery to the Roskos Berg. | PS 199-200, 202 | A (the hour is read from a damaged figure and the 3rd Division's times: B) |
| 6 | The 8th Division's main body crossed by the Skalka wood unopposed and wheeled right into the wood of Sadowa, "about 1,000 paces each way"; it could not leave the far edge for the gun line "on the brow of the heights sloping from Lipa towards Stresetitz". Eight battalions were there at ten. Prohaska fell back behind Kirchsberg. | PS 200-201 | A |
| 7 | The 4th Division marched on Sadowa at 09:45 and stood on the left bank 200 paces behind the wood, its left on the high road. | PS 202 | A |
| 8 | Gablenz withdrew his advanced brigades "to the main position of the army, westward of Langenhof and Stresetitz ... by degrees, according as the Prussian troops advanced". | PS 202 | A |
| 9 | About 09:30 the 3rd Division advanced on Mokrowous and Dohalicka; Wimpffen's main body "was probably at this time already retreating"; attempts to go on towards Langenhof were stopped by the guns. | PS 203-204 | A |
| 10 | By eleven the First Army held the line wood of Maslowed, wood of Sadowa, Mokrowous. The reserve divisions halted between Ober Cernutek and the Roskos Berg; the reserve artillery was between Dub and Sadowa. | PS 205 | A |
| 11 | Towards midday the 5th Division crossed at Unter Dohalitz and the 6th at Sadowa, massed behind the wood. About 200 Austrian guns came into action from Lipa to Tresowitz; 42 Prussian guns at midday, 60 later; over 130 stayed behind the Bistritz. | PS 236-238 | A |
| 12 | About three the Austrian fire slackened and the First Army went forward: part of the 8th Division from the wood's eastern corner on Langenhof, the 6th from Ober Dohalitz towards Stresetitz, the 3rd and 5th towards Stresetitz and Problus; the heads were near Langenhof and Stresetitz about four. X Corps had begun its retreat, its guns staying. | PS 251-252, 271, 274-276 | A |
| 13 | In the Swiepwald: Gordon's four battalions about 08:30; Brandenstein from south-east of Maslowed; Fleischhacker to Brandenstein's left; Poeckh's charge at 10:30; Württemberg against the north-east, Saffran after Poeckh. | PS 189-196 | A |

The record's "wood of Sadowa" is the wood on the high road that other accounts call the
Holawald, and the game too. The game's "Sadowa wood" is the record's Skalka wood.

## What is changed

**Order of battle** (`tools/make_scenario.py`): Rothkirch's brigade (5,978 men) is left out of
the battle (row 1). The workbook row is kept.

**Start places.** X Corps as row 2, its guns and Mondel's brigade in the main position
(rows 6, 8). III Corps' guns in front of Lipa (rows 6, 11). VI Corps and the army's reserve
artillery as row 4. The 3rd and 4th Divisions back from the stream near where they formed
(row 5); Zawadilka and Dohalicka are not in the survey's village list, so those two spots are
read off the map (B).

**Script** (`tests/history/koniggratz_1866.json`): 12 orders replaced by 23.

- First Army: the 8th Division crosses at 09:00 and is in the wood from 09:30; the 4th marches
  at 09:45; the 3rd at 09:30; guns to the places in rows 6, 10 and 11; the reserve divisions
  move up at 09:00 and cross at 11:40 (rows 5 to 11). The afternoon advance is aimed as row 12.
- Austrian centre: Prohaska goes back at 09:15 (was 08:45); X Corps' forward brigades go back
  between 09:30 and 09:45; X Corps retreats at 15:00 (was 15:45), its guns at 15:45 (row 12).
- Swiepwald and the wood on the high road: every order is aimed at the surveyed wood (row 13);
  times as before.

**A check** (`tests/combat_checks.gd`): the staff-estimate check put a brigade 1.4 km from
Chlum and relied on III Corps' guns standing beside the village to be seen. They now stand in
front of Lipa, so the brigade is put 500 m off. The rule is untouched.

## Checked and kept

The Second Army, the Austrian right (II and IV Corps after noon), the reserve's attacks on
Chlum and the cavalry fight already carried pages from earlier rounds. Each order's place was
compared with the village or work it names on the surveyed map: all lie on or within a few
hundred metres of it. Arrival times against the record, 32 battles:

| Place | History | Game (median) |
|---|---|---|
| Swiepwald entered | 08:30 | 08:16 |
| Wood on the high road | about 09:30 to 10:00 | 09:47 |
| Horenowes | before 13:00 | 12:37 |
| Maslowed | by 14:00 | 13:47 |
| Nedelist | 14:30 to 15:00 | 14:48 |
| Chlum | 14:45 | 14:40 |
| Problus | 15:00 | 15:30 |
| Lipa | 15:15 to 16:15 | 15:50 |
| Langenhof | about 16:00 | 16:06 |
| Rosberitz retaken | 16:30 | first entered 15:22 |

One order was tightened: the 2nd Guard Division's on Lipa passed either side of the village.

## Result, 32 battles

Full tables in `tests/history/koniggratz_1866_whole_field_retimed.md`. Same seeds throughout.

| | History | Main | Southern wing only | Whole field | Against the record |
|---|---|---|---|---|---|
| Prussia, all losses | 9,172 | 8,462 | 9,711 | 11,753 | 28% over |
| of which unwounded prisoners | few | 0 | 150 | 1,252 | |
| First Army | 5,260 | 3,381 | 3,291 | 5,103 | 3% under |
| 7th Division | 2,120 | 1,700 | 1,700 | 3,312 | 56% over (median 2,514) |
| Second Army | 2,265 | 4,284 | 4,293 | 4,259 | 1.9 times |
| Elbe Army | 1,647 | 797 | 2,127 | 2,390 | 45% over |
| Austria, all losses | 42,812 | 41,607 | 40,016 | 34,649 | 19% under |
| Austrian unwounded prisoners | 12,879 | 7,819 | 8,036 | 5,739 | 55% under |
| Austrian guns lost | 187 | 122 | 124 | 106 | 43% under |
| X Corps | | 6 | 53 | 800 | |
| Saxony | 1,501 | 485 | 5,815 | 6,142 | 4.1 times |
| Austro-Saxon losses per Prussian loss | 4.8 | 5.0 | 4.8 | 3.5 | |

- Places and hours now follow the record over the whole field, and the First Army's total is
  right for the first time.
- The loss totals are further from the record than on main, in three places:
  - **The 7th Division.** In the true wood against the four brigades the record sends, it is
    destroyed in about a third of battles (11 of 32, up to 4,900 unwounded prisoners); in the others it
    loses near its record.
  - **Austria** is 8,000 under. Rothkirch's brigade is gone, III and IV Corps lose 6,000 less
    than on main, and prisoners and guns taken are down.
  - **Saxony**, as in the southern wing note.
- Main's nearness to the record rested on fights in the wrong places and an extra brigade. The
  rules have to be tried again on this ground, with evidence; nothing was tuned here.

## Seen, not changed

- **Grivicic's brigade** has 5,148 men in the workbook; the record has it "reduced to three
  combined battalions" (row 2).
- The 4th Division's battalions in Unter and Ober Dohalitz and the sugar factory, the two
  battalions of the 8th Division sent to Fransecky, and the Cavalry Corps' move to Sadowa
  before 15:30 are left out.
- Where each X Corps brigade stood in the main position, and VI Corps' second line.
- The lists in `research/southern-wing-retimed-1866.md` still stand (Saxon morning outposts,
  the Saxon line of retreat).
- `docs/images/deployment-overview.png` shows the old start places.

## Not found

- Zawadilka, Dohalicka, Kopanina and the Roskos Berg in the survey data used; their places
  here are read from the record's descriptions.
- A clock time for the order to cross the Bistritz that is legible in the copy used.
