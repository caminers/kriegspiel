# What the Austrian guns in the centre fired at

Written 24 December 2026. Every Austrian battery on the heights from Lipa to Stresetitz has the
Bistritz valley as its target in the record. In the game the 3rd Division, standing in that
valley from ten to half past three, lost 86 men against 393. This note asks why.

Sources: PS = Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
campaigningerma00abthgoog); ÖK = *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org
10047692bsb); Saxon = the Saxon General Staff's account (archive.org derantheildeskn01genegoog).

## What the record says

- **Where they stood.** All 40 guns of X Corps' reserve were brought together after half past nine
  "on the height sloping gently to the Bistritz north-west of Langenhof", and the four brigade
  batteries soon joined their fire (ÖK pp. 278-279). Mondel's battery stood on "the height
  before Langenhof", between the battalions of his first line (ÖK p. 263, note). Wimpffen stood
  on Mondel's left in two lines, his battery on his right; Knebel's two batteries (one of them
  Grivicic's) beside the corps' reserve, his infantry behind by Langenhof (ÖK p. 279).
- **What they fired at.** They were too far from the main Prussian artillery to hurt it and found
  "in the enemy infantry that had come so near the true target": 136 guns by half past ten, 160
  at eleven (ÖK p. 280).
- **With what effect.** The 3rd Division was shelled "with little effect" as it came on (PS
  p. 203). The Fusiliers of the 54th, going on from Mokrowous towards Langenhof, lost 60 men in
  a very short time, and every attempt to go further was stopped by the guns (PS p. 204). In
  five hours under that fire the division, which had some shelter, suffered little compared
  with the others (PS p. 242).
- **Batteries change front.** The Saxon battery Heydenreich, firing at the First Army's batteries,
  changed front and drove the infantry from the east point of the Popowitz wood with shrapnel at
  500 paces (Saxon p. 226).
- **Troops that go back front again.** A Guard company that had retreated from Rosberitz "halted
  and fronted" (PS p. 263).

## What the game did

One battle, the target of every Austrian and Saxon gun, every three minutes:

- 55% of the guns' time went on targets to their flank or rear, which count half.
- A fifth of that was fired at an enemy more than 1 km off while another stood in front.

Three causes:

1. **Troops that fell back stayed with their backs to the enemy** for the rest of the day, and
   their batteries with them.
2. **Guns took the nearest enemy, however far to the side.** X Corps' reserve and the 3rd Battery
   Division fired at Ober Dohalitz and the wood, 54 to 76 degrees off their front, and not at the
   3rd Division straight before them.
3. **X Corps' brigade batteries stood behind the brow.** Mondel, Knebel and Wimpffen saw nothing in
   the valley (`the-gun-line-at-langenhof-1866.md` found it for Mondel and Knebel, and left it).

## Changed

Rules, for every army:

- Troops that fall back in good order front to the enemy again where they halt. Routed troops do
  not (`scripts/counter.gd`).
- Beyond 1 km, guns take the nearest enemy in front of them, and one off to a flank only when
  there is nobody in front. Inside 1 km the nearest enemy is the target wherever he is, since a
  unit already turns to meet him there (`_target_for` in `scripts/combat.gd`).
- A battery with nobody in front of it changes front to the nearest enemy it can reach
  (`_face_enemy`).

Positions, X Corps only: Mondel's front on the brow, Wimpffen on his left, Knebel by Langenhof,
Grivicic's battery beside the corps' reserve.

Guesses: the 1 km (the reach at which the game's units already turned); the exact spots, read off
the ground from the wording above. The game cannot part a brigade from its battery, so Knebel's
own eight guns stay behind with him and Grivicic's infantry comes forward with its guns.

## Thirty-two battles

| | Record | Main | The rules | Rules and positions |
|---|---|---|---|---|
| Prussia | 9,172 | 9,113 | 9,721 | 9,759 |
| First Army | 5,260 | 4,081 | 4,280 | 4,375 |
| II Corps | 1,256 | 472 | 517 | 555 |
| 3rd Division | 393 | 86 | 151 | 178 |
| 4th Division | 861 | 386 | 348 | 356 |
| 5th Division | 250 | 313 | 232 | 247 |
| 6th Division | 282 | 407 | 335 | 370 |
| 7th Division | 2,120 | 1,850 | 2,253 | 2,199 |
| 8th Division | 751 | 771 | 672 | 766 |
| Second Army | 2,265 | 2,874 | 3,186 | 3,212 |
| Elbe Army | 1,647 | 2,159 | 2,255 | 2,172 |
| Austria | 42,812 | 39,479 | 41,458 | 40,327 |
| Austrian III Corps | 6,439 | 8,664 | 9,148 | 9,109 |
| Saxony | 1,501 | 2,854 | 3,206 | 3,205 |
| Losses per Prussian loss | 4.8 | 4.7 | 4.7 | 4.6 |

Seed for seed against main, with twice the standard error, both changes together: 3rd Division
+92 (7), II Corps +82 (60), Prussia +645 (597), Saxony +351 (316), 7th Division +350 (354),
Second Army +338 (425), Austria +848 (2,570). So the 3rd Division and II Corps moved towards the
record and **Saxony moved away from it**; the last three are within chance. The positions
alone: 3rd Division +27 (7), 8th Division +94 (17), 7th Division -54 (16), Elbe Army -82 (15),
all four closer to the record.

In the one battle traced, the guns' time on targets to flank or rear fell from 55% to 35%.

## Open

- **II Corps is still 700 short**, nearly all of it now in the 4th Division (356 against 861) and
  the 3rd (178 against 393). The guns now fire at the right men; whether a shell does enough at
  1,500 to 2,200 m has no source of its own (the rifled gun's rating is a guess, see
  `artillery-1866.md`), and guns already cause more of the Prussian loss than the 16% Balck gives.
- Saxony's loss, now twice the record.
- The game has Grivicic's brigade at 5,148 men; the Austrian history calls it dissolved, with one
  combined battalion standing by Mondel (ÖK p. 263, note).

Results: `tests/history/koniggratz_1866_austrian_guns.md`.
