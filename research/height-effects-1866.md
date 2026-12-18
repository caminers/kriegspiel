# What height did in fire and hand to hand, 1866 (research)

Research only. Nothing here is built. Question from Chris, 18 December 2026: the game
uses elevation for line of sight and march speed only; should height also change fire
and hand-to-hand combat?

Short answer: on slopes like those of Königgrätz the sources give **no direct height
bonus** to fire or to the bayonet. Height worked through things the game already has
(what can be seen, shelter behind a crest) and through two it has only as guesses or
not at all (the pace of men on a slope, and troops out of breath after a climb). Steep
slopes, over about 10 degrees, are a different case and do spoil fire.

## 1. What the game does today (main 2b8c4f9)

- **Sight.** `combat.gd` `line_of_sight` compares the ground between two points with the
  sight line from eye height (2 m). Hills hide troops; a reverse slope is shelter.
- **March.** `counter.gd` `march_speed`: `slope = clamp(1 - 4 * |rise| / 100 m, 0.4, 1)`
  on the rise over the next 100 m, the same up and down. Marked "rough guess". It gives
  0.80 at 2.9 degrees and 0.65 at 5 degrees.
- **Nothing else.** No term for height in fire, closing, hand to hand, or fatigue.
- **The slopes on the present (placeholder) map**, measured from `data/height.bin`:
  median 0.6 degrees, 95% of the map under 2.3 degrees, steepest 4.4 degrees.
  Nothing over 5 degrees. The real field is of the same order (Chlum stands some
  80 to 90 m above the Bistritz about 3 km away, under 2 degrees on average; that
  figure is from memory of the map and should be measured once real relief is in).

## 2. Evidence

### Fire

| # | Source | What it says | Confidence |
|---|---|---|---|
| F1 | Reisswitz, *Anleitung zur Darstellung militairischer Manöver* (1824), §44 | Ground has "almost no influence" on infantry fire. | Rule of the Prussian war game; smoothbore era; OCR garbled at this point |
| F2 | Reisswitz 1824, §46 | Artillery has "bad effect" with canister when the ground rises or falls more than 10 degrees, with shot when it rises or falls more than 20 degrees between guns and target. Under that, no penalty. | Same; clear text |
| F3 | Moltke, memorandum on the effect of improved firearms, April 1861 | "The strongest possible position would be one with an open level field in front of it"; "a soft wave of terrain, occupied by marksmen and a rifled battery, with a clear field of fire of 3,000 to 5,000 paces ahead of it, forms a formidable position." The obstacle in front "can rightly be dropped". | High (primary, Prussian doctrine before 1866) |
| F4 | Balck, *Tactics* I (1911), section on the influence of the ground, after Rohne | The effect of slope is on the depth of the beaten zone behind the point aimed at. Ground rising 2 degrees halves it, ground falling 1 degree increases it by half. So on a slope facing the enemy "columns suffer the greatest losses"; on a reverse slope and on plateaus lines do; where the ground falls more steeply than the bullets, there is "a defiladed space". Balck adds: "These data are of no practical value in war." | High for the geometry; magazine rifle figures, not 1866 |
| F5 | Balck, same section | French theory of defending a slope from behind the crest with the tails of the trajectories: "ballistic advantages must be given up in the face of the numerous tactical disadvantages". | High |
| F6 | Hohenlohe, *Letters on Artillery*, p. 58 (Königgrätz) | Austrian shell from the hill of Horenowes at 4,000 paces, "falling at a high angle, buried themselves deeply in the ground ... far from doing us any harm". | High (eyewitness). Cause is range and soft ground, not height as such |
| F7 | Hohenlohe, *Letters on Artillery*, pp. 65-66 (Königgrätz) | His battery came over the crest, galloped 300 paces forward, and the fire of over 100 guns "passed together whistling over our heads"; the enemy "went on firing without changing his elevation". | High. A matter of range and smoke |
| F8 | Hohenlohe, *Letters on Artillery*, pp. 335, 398 | Guns need only be drawn back "a couple of paces in rear of the crest" to be under cover, and run up again to fire. | High |
| F9 | Hohenlohe, *Letters on Infantry*, p. 163; Boguslawski, *Tactical Deductions*, p. 75 | Men in battle "almost always shoot too high", more so beyond 440 yards; French skirmishers kept long-range sights up as the Germans closed. | High; not tied to slope |
| F10 | Prussian Staff history (PS), p. 256 (Königgrätz) | The infantry of the Austrian III and X Corps "was hidden from view by the undulations of the ground up to the very last moment". | High |

Reading: nobody credits fire downhill or uphill with more or fewer hits at gentle
angles. What the writers prize is an open field of fire (F3), and what the ground
gives the defender is being unseen (F8, F10). The geometry in F4 is real but acts on
troops standing behind the one aimed at, and the game does not yet let fire aimed at
one body fall on another behind it.

### Climbing and hand to hand

| # | Source | What it says | Confidence |
|---|---|---|---|
| H1 | Boguslawski, p. 112 | A trench on a height must leave no dead angle, "because it is of the utmost importance to expose the enemy to a sharp fire at the most trying moment for him, that is, when he is climbing the heights". | High |
| H2 | PS p. 468 (Rossbrunn and Uettingen, 26 July 1866) | "Whilst they were climbing up the steep hill, and during the fight in the wood, the Prussians could make but little use of their firearms, and consequently lost far more men than their opponents." Just before: a battalion paused on a strip of meadow "to give the men time to regain their breath". | High (one action, steep wooded hill) |
| H3 | PS p. 399 (Nebelberg, about 400 feet above the valleys, "summit very steep") | The company columns pressed on "without being checked either by the steepness of the hill, the deep ground, or the considerable loss". | High |
| H4 | PS p. 252 (Problus) | The 14th Division's brigade had 1,600 paces of open, heavy ground to cross "and had moreover to ascend the steep face of the opposite hill" under shell fire; the village was taken. | High |
| H5 | PS p. 191 (Swiepwald) | "The connection between the different battalions was lost in climbing up the steep and wooded declivities." | High |
| H6 | Balck, footnote on pacing, after Rziha | Length of the pace on a slope, in cm: level 77; going up 5, 10, 15, 20 degrees: 74, 72, 70, 67; going down 5, 10, 15, 20 degrees: 70, 62, 56, 50. | Measured, but pace length only; the rate of stepping is not given |
| H7 | Reisswitz 1824, introduction and §34, §38 | "Steeply scarped heights" rightly held are an advantage like villages and woods; marches are shortened on difficult ground; a footnote to the march table reads "only upwards, not downwards". | Medium; which row the footnote belongs to is lost in the OCR |
| H8 | Boguslawski, p. 81 (used in PR 39) | "Bayonets were never once crossed in the open field." | High |

Reading: a height helped the defender hand to hand in the same way a village did only
when it was steep (H7, a scarp). On ordinary slopes the cost of attacking uphill was
that the attacker stayed longer under fire (H1), fired little himself while climbing
(H2), lost his order (H5) and arrived blown (H2). No source gives the upper side an
advantage in the hand-to-hand fight itself, and in the open that fight hardly happened
(H8).

## 3. What is in the game already, and what is not

| Effect in the sources | In the game? |
|---|---|
| Unseen behind a crest or undulation (F8, F10) | Yes, line of sight |
| Open field of fire is what counts (F3) | Yes, by line of sight and range |
| Longer under fire when climbing (H1) | Yes, but through a guessed slope factor |
| Attacker fires little while climbing (H2) | Partly: moving troops fire less everywhere; nothing extra for a steep climb |
| Out of breath after a climb (H2) | No. Fatigue counts time and fighting, not height gained |
| Order lost on steep wooded slopes (H5) | Partly: disorder in woods, none for slope |
| Fire spoiled on steep ground, over 10 or 20 degrees (F2) | No |
| Overs fall on supports on a forward slope, miss them on a reverse slope (F4) | No, and cannot be until fire can fall on a second body |
| Shell buries itself at long range on soft ground (F6) | No (belongs with ammunition and weather, not height) |

## 4. Proposals (not built)

1. **Replace the guessed slope factor on infantry marching with Rziha's pace table (H6).**
   Speed multiplier = pace length / 77: going up 0.96 at 5 degrees, 0.94 at 10, 0.91
   at 15, 0.87 at 20; going down 0.91 at 5, 0.81 at 10, 0.73 at 15, 0.65 at 20, with
   straight lines between. This is far gentler than the present guess (0.65 at 5
   degrees) and makes descent slower than ascent, which the present rule does not.
   Weak point: it assumes the rate of stepping holds. Cavalry and guns are not covered
   by the table and would keep the present factor, marked as a guess. On the present
   map this speeds movement on slopes by 10 to 30%, so it will shift the history test
   a little.
2. **Steep ground spoils artillery fire (F2).** Case shot loses effect when the ground
   between gun and target rises or falls more than 10 degrees, shell and shot more
   than 20. The 1824 rule is for smoothbores and gives "bad effect" from its own
   tables, so the size of the loss for rifled guns would be a guess. It never applies
   at Königgrätz (nothing over 5 degrees). Better left until a battle needs it
   (Spicheren, Wörth), with research on rifled guns then.
3. **No height bonus in the fire fight or hand to hand on gentle slopes.** This is a
   finding, not a change: the sources do not support one (F1, F3, F4, F5, H8).

Seen but not proposed, for want of a number in any source read: fatigue from height
climbed (H2), and loss of order on steep slopes (H5). Both are real; no source gives
how much.

## 5. Not found

- Any measured rate of march on slopes for formed bodies in the 1860s (regulation or trial).
- The loss of effect of rifled guns firing up or down steep slopes.
- How much a climb tired troops, in any measurable form.
- Reisswitz's rules after §51 (the text read stops there), so any later rule on height
  in the attack is unread.

## Sources

- B. von Reisswitz, *Anleitung zur Darstellung militairischer Manöver mit dem Apparat des Kriegs-Spieles* (Berlin 1824), archive.org `reisswitz-1824`.
- H. von Moltke, memorandum on the effect of improvements in firearms on battlefield tactics (April 1861), English text at germanhistorydocs.org (GHDI document 352).
- W. Balck, *Tactics*, vol. I (4th ed., trans. Krueger, 1911), Project Gutenberg 64927.
- Prince Kraft zu Hohenlohe-Ingelfingen, *Letters on Artillery* and *Letters on Infantry* (trans. Walford).
- A. von Boguslawski, *Tactical Deductions from the War of 1870-71* (trans. Graham).
- *The Campaign of 1866 in Germany* (Prussian Staff history, trans. Hozier and von Wright), cited as PS.
