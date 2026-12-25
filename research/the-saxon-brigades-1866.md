# The Saxon brigades south of Problus

Written 24 December 2026. In the game the Saxon corps lost more than twice what it lost in 1866.
This note asks where, and corrects the orders in the history script by the record. No rule is
changed.

Sources: Saxon = the Saxon General Staff's account (archive.org derantheildeskn01genegoog); Staff =
the Prussian Staff's history in English (archive.org campaigningerma00abthgoog). Hours and figures
marked * were read on the page image, not from the scanned text.

## What the record says

| Loss by fight | Men | Saxon page |
|---|---|---|
| Leib Brigade, all of its fighting near Nieder Prim | 296 | 219 |
| 2nd Brigade near Neu Prim, half an hour: 5th, 6th and 8th Battalions | 387 | 219 |
| 2nd Rifles at Ober Prim | about 80 | 214 |
| Garrison of Nieder Prim | about 130 | 224 |
| Garrison of Problus | just over 200 | 232 |
| 1st Brigade in the wood south-east of Problus | about 150 | 237 |

These come to about 1,250 of the corps' 1,501; cavalry, artillery and the rest make up the difference.

- **One attack at noon.** The Leib Brigade left Problus at 12:18 (p. 203) and stormed the pheasantry
  at a quarter to one* (p. 204). The two Prussian battalions there fell back on Jehlitz and Hradek
  (Staff pp. 246-247). Threatened from the Stezirek wood, the brigade broke off and drew together
  (pp. 207-209*).
- **A half-hour under fire at two.** The Austrians on the left broke. Stückradt came out of the sheep
  farm at Neu Prim with six companies and fired into them and into the 2nd Brigade (pp. 212-213).
  Both brigades were called back towards two o'clock (p. 218).
- **The Leib Brigade was not in the wood.** The corps began its retreat about a quarter to three*,
  with the Leib Brigade at the tail of the left column. Only the 1st Brigade fought in the wood and
  was the rearguard (pp. 235-237, 240*-241).
- **The Prussians did not pursue through the wood.** Hiller's battalions carried the abatis at the
  first onset and were "soon halted"; two companies and a battalion in support followed, and
  Herwarth then ordered the brigade to advance no further (Staff p. 270*).

The two histories differ on the wood. The Prussian one claims 2 officers and above 200 men taken
there (Staff p. 270*); the Saxon one counts about 150 lost in all. The Prussian figure may include
Austrians, who held part of the wood.

## What the game did

- **The Leib Brigade attacked about five times in a quarter of an hour.** Its order was for a point
  beyond the pheasantry. The Prussian battalions gave way 300 m and came straight back, and each new
  assault met the needle gun afresh. It lost about 1,075 men in 40 minutes (mean of four battles).
- **It was then sent into the wood** and lost another 340 there.
- **The 1st Brigade was told to hold the wood** and was driven through it, assault after assault, by
  the whole of Hiller's brigade, which had a point deep in the wood as its target.

## Changed

Orders only, in `tests/history/koniggratz_1866.json`:

1. The Leib Brigade attacks from 12:18, on the pheasantry itself, and draws back at 13:00.
2. The two Prussian battalions beaten there go back towards Jehlitz and Hradek at 12:51.
3. Stückradt's 29th Brigade comes forward at Neu Prim at 13:54. The script had left this out. The
   first trial of changes 1 and 2 showed it: with nothing to bring the 29th forward, the 2nd Brigade
   lost about 30 men where it had lost 387.
4. The Leib Brigade marches off with the corps at 14:45.
5. The 1st Brigade goes back through the wood at 15:21, and Hiller's brigade halts at the edge it has
   carried at 15:27. Both hours follow the attack's arrival in the game, some twenty minutes later
   than in the record.

## Result

32 battles, the same seeds.

| | Record | Before | After |
|---|---|---|---|
| Saxony, all losses | 1,501 | 3,297 | **2,115** |
| of which 2nd Division (Leib and 1st Brigades) | 482 | 2,173 | 1,015 |
| of which 1st Division (2nd and 3rd Brigades) | about 750 | 823 | 881 |
| Saxon prisoners | few | 477 | 142 |
| Prussia, all losses | 9,172 | 9,229 | 8,680 |
| Elbe Army | 1,647 | 2,114 | **1,535** |
| of which 14th Division | 740 | 467 | 170 |
| of which 15th Division | 655 | 833 | 742 |
| of which 16th Division | 149 | 814 | 624 |
| First Army | 5,260 | 4,320 | 4,348 |
| Second Army | 2,265 | 2,796 | 2,797 |
| Austria, all losses | 42,812 | 41,082 | 40,916 |
| Austro-Saxon losses for each Prussian | 4.8 | 4.9 | 5.1 |
| Problus taken (median) | 15:00 | 15:06 | 15:07 |

The falls in the Saxon loss (1,182, give or take 481) and the Prussian (549, give or take 161) are
more than chance; the Austrian change is not. The 1st Division's record is my sum of
its battalions' losses in the fights above.

With changes 1, 2, 4 and 5 alone the Saxon total was 1,588, nearer the record. That was two errors
cancelling, the 2nd Division still too high and the 2nd Brigade out of its fight, so it was not kept.

Full results: `tests/history/koniggratz_1866_saxon_brigades.md`.

## Open

- **Problus costs the Prussians far too little.** Schwarzkoppen's brigade lost 21 officers and 367 men
  storming it (Saxon p. 232). In the game it loses about 35 (four battles). That is most of what the
  14th Division is short.
- The Leib Brigade still loses about 600 for 296. Every assault pays the needle gun's full closing
  fire, however soon it follows the last one on the same enemy. Austria's repeated assaults pay it
  too, so a change there needs its own evidence.
- The 1st Brigade loses about 350 in the wood for 150.
- The 16th Division loses four times its record.
