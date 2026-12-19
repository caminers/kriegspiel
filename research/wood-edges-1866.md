# How the edges of a wood were manned: the Swiepwald

Written 19 December 2026. The earlier note (`rifles-behind-works-and-wood-edges-1866.md`) left a
wood-edge rule as a trial switch because it rested on one brigade on one wood edge. This note
adds the cases from the Swiepwald and elsewhere in 1866, and the rule is built.

## What the game did

The share of a body's men who fire is its formation's: 0.35 for Prussian company columns, 0.25
for Saxon battalion columns, 0.20 for Austrian division masses. A village garrison fires with
0.85 of the men the village holds, a work with all the men it holds. In a wood a body had cover
and nothing else: it fired as a column in the open.

## The record

Troops holding a wood, by companies in the firing line:

| Case | In the firing line | Source |
|---|---|---|
| Saxon 1st Brigade, west front of the wood east of Problus | 2 battalions of 4 on the abatis, part of a third feeding the skirmish line, 1 in reserve: over half | Saxon General Staff, *Der Antheil ...*, p. 235 |
| Prussian II./IR 27, south edge of the Swiepwald | "with the greatest part" on the edge | *Österreichs Kämpfe* III, p. 290 |
| Prussian II./IR 26, edge facing Maslowed | the battalion "occupied the skirts of the wood", three companies then turned against a flank attack: all four | Prussian Staff History, p. 195 |
| Prussian I./IR 26, south-east edge | 2 companies forward, 2 "kept back in reserve": half | Staff History, p. 195 |
| Three companies of Prussian II./IR 66, north edge | all three, "advanced in line" and fired volleys, then back to the edge | Staff History, pp. 195-196 |
| Austrian II./IR 26 (Michael), north point of the Swiepwald | "in an extended position"; 4 of its 6 companies made the counter-thrust that won the edge back: two thirds or more | *Österreichs Kämpfe* III, p. 290 |

Outside woods, for comparison: Problus 11 companies of 13 (the village rule); Bischofsheim, 7
companies of 10 "forming a line of skirmishers, with supports behind them" (Staff History,
Tauber chapter); Friedrichshall, 4 companies of a regiment's 8 on the wood's edge and flanks
firing, the rest in support and reserve (Staff History, Kissingen chapter).

Inside the Swiepwald there were no formed lines at all. The 27th Regiment's battalions were
"scattered over the ground in single columns of companies" (Staff History, p. 192); later "the
companies had all become mingled together". Balck gives the same of other woods: in the Giefert
Wald at Spicheren "out of 32 companies only four fought together as a battalion", and in the
little wood on the Wenzelsberg at Nachod 7½ Austrian battalions of four regiments and two rifle
battalions fought with no attempt to lead them as one body (*Tactics* I). In a wood a body
breaks up into companies and swarms that all fight.

Limits of this evidence:

- It counts companies on the edge, not rifles. A company on an edge still kept supports close
  behind its skirmish line (Bischofsheim says so), so the share of men firing is below the
  share of companies. No source found gives rifles in the line for a wood edge.
- Six cases, five of them from one day, three from one wood.
- The Austrian attacks on the wood came in division masses with a rifle battalion ahead and did
  not halt to line an edge. The rule gives them nothing while they move.

## The rule

Infantry halted in a wood fires with at least 0.55 of its men (`combat.gd`, `fire_fraction`,
`WOOD_EDGE_FIRE`). The cases run from half to all the companies; 0.55 is the lowest of them
("over half", "two of four"), taken because of the supports. It is an estimate from the low end,
not a measured figure. On the move a body fires as its formation does. Two checks.

The trial switch `trial_wood_edge` is removed.

## Thirty-two battles

| | Record | Before (main e3275d3) | With the rule |
|---|---|---|---|
| Prussia | 9,172 | 9,964 | 10,628 |
| of it fire | | 6,978 | 7,996 |
| of it prisoners | 0 (278 missing) | 1,517 (median 362) | 1,269 (median 337) |
| First Army | 5,260 | 3,911 | 4,045 |
| 7th Division | 2,120 | 2,456 (median 1,351) | 2,611 (median 1,606) |
| Elbe Army | 1,647 | 1,964 | 2,640 |
| 14th Division | about 590 | 209 | 536 |
| 15th Division | | 550 | 878 |
| 16th Division | | 1,204 | 1,226 |
| Second Army | 2,265 | 4,090 | 3,942 |
| Austria | 42,812 | 32,123 | 36,406 |
| of it fire | | 21,002 | 23,935 |
| of it unwounded prisoners | 12,879 | 9,048 | 10,262 |
| guns | 187 | 129 | 130 |
| Austrian IV Corps | | 7,575 | 8,912 |
| Austrian I Corps | | 6,116 | 6,733 |
| Saxony | 1,501 | 2,387 | 2,488 |
| Losses per Prussian loss | 4.8 | 3.6 | 3.8 |

- Austria is now 15% under the record (was 25%), its prisoners 20% under (was 30%).
- Prussia is 16% over (was 9%). The whole of the rise is the Elbe Army, now 60% over its
  record: the 14th Division (209 to 536, record about 590) and the 15th (550 to 878) against
  the Saxons and the Austrian VIII Corps in the wood east of Problus. The 16th Division, the
  advance guard, does not move (1,204 to 1,226) and is most of the excess by itself.
- Men hit (fire, hand to hand, stragglers), Austrian and Saxon per Prussian: 3.1 (was 3.0;
  Austrian alone 2.8, was 2.7; record 3.3).
- Rosberitz is first entered at 15:39 in the median battle (was 16:53) and lost again for a
  time in half the battles. The record has the Guard in it about 15:00, driven out, and the
  village retaken about 16:30.

## The staged fight in the wood (`tests/fire_episodes.gd`, case 3)

The case is described as a brigade in a wood against two brigades halted 150 m off in the open.
Since the real ground went in, the wood is larger and all three stood inside it. Staged as
described (defenders just inside the east edge, attackers 150 m outside):

| | Defenders lost in 6 h | Attackers lost, each | Held |
|---|---|---|---|
| Record (7th Division, assaults and guns included) | 15% | | |
| Before | 10.4% | 40.5% | 20 of 20 |
| With the rule | 9.6% | 50.0% | 20 of 20 |

As it stood before, with all three bodies halted inside the wood, the rule takes the defenders
from 11.5% to 26.1% and the attackers from 24.3% to 32.8%: two brigades standing six hours at
150 m among the trees with over half their men firing. Nothing like that happened in the
Swiepwald, where the Austrians came on and went back; but it shows the rule is strong where
both sides halt inside a wood, and that is worth watching wherever two bodies halt inside the same wood.

## Open

- Elbe Army 60% over: the 16th Division's 1,226 (the advance guard's morning and noon), and
  whether the 15th Division's 878 is right (no record figure found for it alone).
- A figure for rifles in the line on a wood edge, in place of the estimate.
- 7th Division destroyed outright in some battles (mean 2,611, median 1,606).

Results: `tests/history/koniggratz_1866_wood_edges.md`.
