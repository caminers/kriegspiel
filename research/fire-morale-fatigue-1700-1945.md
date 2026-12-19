# Rifle fire falling off with nerves, fatigue and training, 1700 to 1945

19 December 2026. Chris asked for "a graduated drop off by percent for rate and accuracy in
regards to morale and fatigue", from general historical data of 1700 to 1945, and added that
better trained and experienced troops must lose less. This note collects the figures, sets
out the scale built from them and gives the effect on the Königgrätz test.

Confidence: A = a figure stated in the source. B = my reading or arithmetic from it.
G = a guess: the direction is in the sources, the size is not.

## What the sources give

### Range against battle: the whole gap

| Evidence | Figure | Source | |
|---|---|---|---|
| Musket trials, 18th century Prussian, Bavarian and French, target 30 m by 2.1 m | 60% hits at 75 m, 40% at 150 m, 25% at 225 m, 20% at 300 m | Thierbach, in Krenn, Kalaus and Hall, "Test-Firing Early Modern Small Arms", Material History Review 42 (1995) | A |
| Prussian trial of 1810, target 100 feet wide, 200 shots a range | 46% at 100 paces, 32% at 200 and 300, 21% at 400, 13% at 500, 9.5% at 600 | Hughes, Firepower (1974), as summarised second hand | B |
| Musketry in battle, 1700 to 1815 | under 1 to over 15 casualties per 100 shots; norm 3 to 5; 5 at 100 yards or less | Hughes, Firepower, second hand | B |
| Albuera 1811 | about 2 per 100 at 200 yards; about 5.5 per 100 at 30 to 40 yards for 20 minutes | Hughes, second hand | B |
| Chotusitz 1742, Prussian infantry | 650,000 rounds for about 5,000 casualties: 1 in 130 | Duffy, Military Experience in the Age of Reason, second hand | B |
| Rate of fire | 3 rounds a minute at drill, about 1 in battle | Hughes, second hand | B |
| Small arms in more than 100 small actions, Boer War and both World Wars, against field trials | one seventh to one tenth of trial effect | Rowland, The Stress of Battle (2006), as reported by the Dupuy Institute | B |

So in battle a musket or rifle did about a tenth of what it did at a target, and that
proportion held from 1742 to 1945. The game's fire ratings are already battle figures (they
were set against losses in recorded fights, tests/fire_episodes.gd), so this gap is not
taken off a second time. What the game lacked was any gradation inside it.

### Nerves

- Balck, Tactics I (1911 translation), pp. 173-176 (A). Once a firing line "has been exposed
  to the material and moral influences of hostile fire for a considerable length of time ...
  instead of reckoning at all times with a 75% core of hits ... we must become used to
  reckoning with a 30 and 40% core of hits". That is 40 to 53% of the effect at the opening
  of the fight, when "we can, at any rate, count on aimed fire". "The efficacy of rifle fire
  will deteriorate gradually, as the danger and the intensity of the fight increase"; the
  soldier "judges the magnitude of danger by the number of hostile projectiles and by their
  effect".
- Wolozkoi's measurements in the same pages (A): a good shot errs by 8 minutes of angle, the
  average shot by 25, a poor shot by 40, excitement not counted. Frightened men fire high.
- St Privat 1870 (Balck p. 176, A): the French fire "fell off noticeably" inside 600 m, when
  the defenders were themselves under fire; most of the Guard's dead lay at 1,200 to 1,500 m.
- Ardant du Picq, Battle Studies (A): "He who calm and strong of heart awaits his enemy, has
  all the advantage of fire"; the man attacked "sets his sight no longer; he does not even
  aim his piece". The rifleman "is instinctively in haste to fire his shot ... Even the
  bravest and most reliable soldiers then fire madly. The greater number fire from the hip."
  The gunner is different: "that his pulse is racing does not derange his line of sight".
- Balck p. 137 (A): under heavy fire the firing degenerates "into a wild blazing away at
  nothing".
- S. L. A. Marshall's claim (Men Against Fire, 1947) that only 15 to 25% of riflemen fired
  is not used: Spiller (1988) and Engen (2011) found no data behind it.

Reading (B): nerves cut the share of shots that tell to about half in the worst case, by
degrees. They do not cut the number of shots. Frightened infantry fired faster.

### Fatigue

- O'Connor, Bahrke, Knapik and Vogel, "Roadmarching and Performance", Infantry, May-June
  1990 (A). 335 infantrymen marched 20 km with 46 kg in 5 hours 24 minutes and fired within
  ten minutes of finishing. Hits fell from 7.3 in 10 to 5.5 (75%); the spread of the shots
  grew by a third; grenade throw fell 10%. This is after 1945, but it is a measurement of
  bodies, the only one found, and nothing in it depends on the weapon.
- Liao Yang, 3 September 1904 (Balck p. 165 note, A): after a day's firing from a trench the
  men were "completely exhausted: their shoulders, hands and fingers stiff ... the fire was
  resumed, only to die down again. The fire of the skirmishers was not very effective".
- Balck p. 178 (A): fire from a rest is better "when the arm of the skirmisher gets tired".
- Head and others, Frontiers in Physiology 8:680 (2017) (A): mental fatigue alone did not
  change hits (76% against 78%) or speed of fire in trained infantry. So the fall is a matter
  of body and of fear, not of a tired mind.

Reading (B): fatigue cuts accuracy by a quarter after a hard march and by more beyond; it
also cuts the rate, by an amount nobody measured.

### Training and experience

- Hughes, British musket trials (second hand, B): trained soldiers hit 53%, 30% and 23% at
  100, 200 and 300 yards, ordinary soldiers 40%, 18% and 15%: 60 to 75% of the trained men.
- Wolozkoi (A): good shot 8 minutes of error, poor shot 40.
- Balck p. 175 (A): the moment at which fire deteriorates "will be postponed more or less by
  better discipline and training". Balck p. 137: "The greatest obstacle to good fire control
  ... is the nervousness that usually pervades troops which are not accustomed to active
  service."

Reading (B): trained and seasoned troops lose less to nerves and fatigue. No source says
how much less.

## The scale as built

For rifles only. Guns keep the old factor (shaken 75%), on du Picq's distinction. Moving
(50%) and disorder (50%) are unchanged. The percentages multiply.

**Nerves: share of shots that tell**

| State | Share | Basis |
|---|---|---|
| Steady, not itself under effective fire | 100% | Balck: aimed fire at the opening |
| Steady, under effective fire (lost 1% or more in the last three minutes) | 75% | G: the step between the two anchors |
| Shaken | 50% (was 75%) | A: Balck's 40 to 53% |

Rate of fire does not fall with nerves (du Picq, Balck). It probably rose; no figure, so it
is left at 100%.

**Fatigue: a straight line on the game's fatigue scale of 0 to 100**

| Fatigue | Shots that tell | Rate of fire | |
|---|---|---|---|
| 0, fresh | 100% | 100% | |
| 25 | 89% | 94% | |
| 40, "Tired" begins | 82% | 90% | |
| 55, a 20 km march under full load | 75% | 86% | A for accuracy (the 1990 measurement) |
| 75, "Exhausted" begins | 66% | 81% | |
| 100 | 55% | 75% | B: Balck's floor for accuracy; G for rate |

A lower rate means fewer cartridges spent as well as fewer hits. In the game fatigue comes
from marching (0.17 a minute), from fighting (0.15 a minute in a hot fight, 0.1 under light
fire), from hand to hand fights and charges, and goes with rest, so it already stands for
the wear of a long fight as well as of the road.

**Training and experience**

Troops of morale rating 7 (Prussian and Saxon line) take the falls above in full. Each point
of morale rating above 7 takes 15% off every fall and each point below adds 15%: Guard
(9) 70% of the fall, Austrian line (6) 115%, Wimpffen's Italians and Ruthenians (4.5) 138%.
The 15% is a guess (G). The morale rating stands in for training and experience because the
workbook has no separate rating for them; one would be better.

Worked example, a line battalion spent (fatigue 100) and shaken: 50% x 55% for accuracy,
75% for rate, 21% of its fresh fire. The Guard in the same state: 34%. Austrian line: 14%.

Not graduated, because no figures were found: the rate rising with fear; losses or time
under fire as a finer measure of nerves than the three states; fatigue on artillery.

## Effect on the Königgrätz test

32 battles, seeds 1 to 32, against the same code without the scale (PR 53, village
garrisons). Full tables: tests/history/koniggratz_1866_fire_nerves_fatigue.md.

| | History | Before | With the scale |
|---|---|---|---|
| Prussia, all losses | 9,172 | 12,775 | 12,792 |
| of which to fire | | 8,173 | 7,666 |
| of which prisoners | 0 | 1,321 | 1,762 |
| Austria, all losses | 42,812 | 35,852 | 33,797 |
| of which to fire | | 27,019 | 24,392 |
| of which prisoners | 12,879 | 5,579 | 6,120 |
| Saxony, all losses | 1,501 | 4,702 | 4,508 |
| of which to fire | | 3,319 | 3,086 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.3 | 3.1 |
| Prussian cartridges a man | about 1 (Hozier) | 6.6 | 6.4 |
| Second Army | 2,265 | 4,640 | 4,635 |
| First Army | 5,260 | 4,992 | 5,027 |
| Elbe Army | 1,647 | 3,143 | 3,130 |

Losses to rifle and gun fire fall 6% for Prussia, 10% for Austria and 7% for Saxony. The
totals barely move and the ratio goes the wrong way, from 3.3 to 3.1: Austria is now 21%
under the record and Prussia still 39% over. The scale takes more from Prussian fire than
from Austrian because the Prussians do most of the rifle firing and it is their lines that
stand for hours tired and under fire. The scale is built on the evidence above and was not
tuned to these totals. What the test says is that tired and shaken riflemen were not what
made the game's fire too heavy; the two larger causes measured in
research/fire-on-small-bodies-1866.md (fire through own troops, and effect not falling with
range) are untouched by it.
