# March rates across country and losses on a retreat under fire, 1866

Asked 17 December 2026: research march rates of formed troops across country and the losses
troops took while retreating under fire. It came from two things seen in the test battles: the
Prussian 1st Brigade crosses country at about 2.8 km/h and reaches the brow south of Chlum about
an hour after the record implies, and the Austrian reserve goes back at 16:30 at little cost.
Proposal 1 was built on 17 December 2026 (results in
`tests/history/koniggratz_1866_march_rate.md`).

Confidence: A = stated outright in the source. B = my reading of it, or a time from the source
with a distance measured on the game map. C = a time from the source with a distance I could only
estimate.

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
  campaigningerma00abthgoog), by page.
- ÖK: *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org 10047692bsb), by page.
- Bog.: Boguslawski, *Tactical Deductions from the War of 1870-71* (archive.org
  tacticaldeducti00bogugoog), by page.
- Reisswitz, *Anleitung zur Darstellung militairischer Manöver mit dem Apparat des Kriegs-Spieles*
  (1824; archive.org reisswitz-1824), by section. The table of §34 (rates in attack, pursuit and
  retreat) is not legible in the scan.
- Earlier note in this folder: `works-fatigue-breaking-off-1866.md`, section 3 (ten cases of
  breaking off).

## 1. March rates

### What the Prussian army reckoned (A for the paces, B for the conversion)

| Movement | Paces in two minutes | About | Source |
|---|---|---|---|
| Infantry and mixed columns on the march | 200 | 4.4 km/h | Reisswitz, introduction and §3 |
| Infantry and foot artillery deploying and fighting | 250 | 5.5 km/h | §3, §38 |
| Skirmishers advancing | 400 | 8.8 km/h | §3 |
| Infantry crossing an obstacle or on broken ground | 200 | 4.4 km/h | §37, §40 |

The pace is taken at 0.73 to 0.75 m (2 Rhenish feet 4 inches; from memory, not checked against a
source). The rates are for a two-minute move, so they are what troops do in a short stretch, not
an average over hours. Reisswitz leaves long marches to the umpire, "by the ground and the
weather".

### Timed movements on 3 July 1866

| # | Who | From, to, time | Distance | Rate | Conditions | Source | Conf. |
|---|---|---|---|---|---|---|---|
| 1 | 1st Guard Division, in fighting order | Height by Maslowed and Horenowes about 14:00, Chlum taken 14:45 | 2.5 to 2.9 km (game map) | 3.4 to 3.9 km/h, including taking a gun line on the way | Under shell fire, wet soil, uphill at the end | PS 220-224 | B |
| 2 | 21st Brigade, 11th Division | Started "about a quarter before 4" south of Nedelist, "arrived" before Sweti "about a quarter past 4" | 1.8 to 2.2 km (game map) | 3.6 to 4.4 km/h | Under shell fire, in two lines | PS 267-268 | B |
| 3 | 2nd Guard Division, main body | Head climbing the ridge east of Maslowed 15:00, formed west of Lipa 16:15 | About 2.5 km (game map) | 2.0 km/h | Includes forming up for the attack | PS about 260 and 276 (pages not rechecked) | C |
| 4 | Guard reserve artillery | Opened fire near the Maslowed-Nedelist avenue 14:30, on the Chlum height 15:30 | About 2 km | 2 km/h | "Twice delayed" | PS 222, 260 | B |
| 5 | Guard advanced guard | Left Daubrowitz 08:30, promised at Jericek 11:30, "stepped out so uncommonly well" that it passed it by 11:00 | Not measured (off the game map); my estimate 8 to 10 km | 3.2 to 4 km/h | Across country, up and down hill, soft heavy soil after rain | PS 206 | C |
| 6 | V Corps | Started 08:00, near Choteborek about 11:00 | Not measured | | Same ground | PS 209 | not usable |
| 7 | Prussian I Corps | Order received 09:20, advanced guard started 09:30, not at Gross-Bürglitz by 11:00; the corps between Wrchownitz and Benatek at 15:00 | Wrchownitz to the brow south of Chlum is 5.7 km on the game map | | One road, defiles, the corps arrived late | PS 209-210, 231 | not usable: the hour its advanced guard reached Chlum is not given |

### What follows (B)

- Formed infantry in battalion or company columns crossed open country at **3.4 to 4.4 km/h**
  over 2 to 3 km, under shell fire, on wet ground (cases 1 and 2; case 5 agrees as far as it can be
  measured). That is close to the army's own planning figure of 200 paces in two minutes.
- What cost time was not the pace but **forming up, defiles and halts** (cases 3, 4 and 7).
- I found no case of a brigade in columns that moved across open ground as slowly as 3 km/h
  without a stated delay.

### What the game does

- `counter.gd` `march_speed`: infantry 4.0 km/h, times a formation factor from the drawn counter
  (wider than deep 0.75, four times wider than deep 0.5), times slope (a 5% slope 0.8, 10% 0.6),
  times weariness (0.85 from fatigue 40, 0.65 from 75). The comment calls these "rough guesses".
  There is no road effect.
- Every brigade counter is wider than deep, so every brigade moves at 3.0 km/h at most. Measured:
  the Prussian 5th Brigade (649 m by 316 m) takes 63 minutes for 3 km on the flat, **2.9 km/h**.
- In the test battle (seed 3) the Prussian 1st Brigade crosses 5.7 km to the brow at about
  2.8 km/h and arrives about 17:00.

## 2. Losses on a retreat under fire

### Cases

| # | Who and where | What happened | Source | Conf. |
|---|---|---|---|---|
| 1 | Austrian army, 3 July | Killed 5,328, wounded 7,143, wounded and taken 8,984, unwounded and taken 12,677, missing 7,367. More than half the wounded were left to the enemy | ÖK 383-384 | A |
| 2 | Austrian I Corps, attack on Chlum and Rosberitz | 279 officers, 10,000 men and 23 guns of 20,000 "in the fight", which lasted "some 20 minutes, and on the retreat by Rosberitz and Wsestar". The two are not given apart | ÖK 361 | A |
| 3 | Rosberitz retaken | Entered "on all sides"; about 3,000 prisoners | PS 285 | A |
| 4 | Guns on the south slope of Chlum | 42 guns "followed the retreat of the enemy with their fire". No effect stated | PS 286 | A |
| 5 | Wsestar | Flank fire at 250 paces, then a bayonet charge; 700 prisoners | PS 286-287 | A |
| 6 | 11th Division, 15:45 to about 18:00 | Nearly 5,000 prisoners and 52 guns from troops whose way back it crossed | PS 291 | A |
| 7 | Austrian rifle battalion at the hollow way south of Chlum | Took grape to 100 paces, then routed by a charge of three companies as it turned | PS 263 | A |
| 8 | Fleischhacker's brigade, 14:30 | Marched across the Guard's rear without cover: charged in flank, all eight guns and many prisoners lost | PS 227-228 | A |
| 9 | Austrian II Corps, noon to 14:30 | Went back behind 40 guns, a flank guard and a ridge; reached the Elbe bridges | PS 216-217 | A |
| 10 | Saxon corps from Problus | Rearguard, batteries moved back in turn, second line on the Rosnitz heights; "in good order", 1,501 lost all day | PS 252-265 | A |
| 11 | 1870, general | Troops that fail before breech-loaders "in case of failure and retreat, they are dead men"; the French "when retreating under the murderous fire of our breechloading guns and rifles, suffered losses which we escaped"; "the retreat of the defenders is so harassed by the rapid fire ... defeat generally much more complete" | Bog. 88, 108-109, 157 | A |

### What follows (B)

- The heavy losses on a retreat were of two kinds. Men were **shot as they went back inside
  rifle range** (cases 2, 7, 11). And men were **taken where the way back was cut or crossed**
  (cases 3, 5, 6, 8). Prisoners in thousands all come from the second kind.
- A retreat that had **cover** (guns, a rearguard, a second line, ground) cost little (cases 9
  and 10, and the ten cases in the earlier note).
- I found no figure that gives the loss of one body on its retreat alone. The one large case
  (I Corps) mixes a 20 minute attack with the retreat.

### What the game does (staged, 20 fights each, in the open)

An Austrian brigade of 4,286 goes back 2 km from in front of a Prussian brigade.

| Start | Prussians | Lost | Of which prisoners | Routed or retreating at the end |
|---|---|---|---|---|
| 200 m | Stand and fire | 251 (6%) | 0 | 0 of 20 |
| 100 m | Stand and fire | 457 (11%) | 0 | 0 of 20 |
| 200 m | Follow | 902 (21%) | 310 | 17 of 20 |
| 200 m | Stand, with 24 guns beside them | 324 (8%) | 0 | 0 of 20 |
| 200 m | Follow, with the guns | 663 (15%) | 0 | 14 of 20 |

- A body that passes its test to break off is not hit by the break itself, but it is fired on
  like anyone else while it is inside range. Rifles fire only inside 250 m, so the cost comes in
  the first minutes. The brigade takes about six minutes to turn about before it moves.
- 24 guns alone add about 70 men over 45 minutes to a retreating brigade at 600 to 2,000 m.
- These were measured on the branch of PR 32. Nothing in PR 32 changes a retreat.

So the game already charges a retreat in the open between 6% and 21%, and more with prisoners
when the pursuer follows. That is the same order as the cases, as far as they can be compared.
The reserve's cheap retreat in the test battles has another cause: its attack rarely gets inside
rifle range of standing Prussians before 16:30 (see `how-the-attacks-on-chlum-were-met-1866.md`).

## Proposed (1 built, for infantry only)

1. **Infantry in columns marches at the full rate.** Drop the 0.75 for a counter that is merely
   wider than deep (a brigade in two lines of battalion columns). Keep the 0.5 for a deployed line
   and keep slope and weariness. Both sides. Rests on the Reisswitz figure and cases 1, 2 and 5;
   the present 0.75 has no source.
2. **Retreat losses: no change.** The staged figures are of the order of the record and I found
   nothing that fixes them better.

Seen, not proposed, because there is one case or none:
- Guns following a retreat with their fire (case 4): the game's effect is small, the record gives
  no number.
- Time lost by forming up and by defiles (march cases 3, 4, 7): the game has neither.
- Roads: no effect in the game; no timed road march found for 3 July.

## Not found

- A regulation pace and length of step for 1866, from a source.
- Map distances for the morning marches of the Second Army (off the game map).
- The hour Prussian I Corps' advanced guard reached Chlum.
- The loss of any one body on its retreat alone; the share of I Corps' 10,000 lost going back.
- The range to which infantry fire followed retreating troops.
- Reisswitz's rates for attack, pursuit and retreat (§34, not legible).
