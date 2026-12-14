# Königgrätz with the III Corps events corrected from the staff history

Same rules and same 32 seeds as `koniggratz_1866_guns_flank_surrender.md`. Only the test script
and one starting position changed. No rule or number was touched.

## What changed in the script

| Before | Now | Source |
|---|---|---|
| 15:00, Benedek's and Kirchsberg's brigades attack Chlum ("III Corps tries to retake Chlum from the Lipa side"), no page given | Removed | Staff p. 258: III Corps "had now no more intact troops with which it could reconquer the positions it had just lost" |
| Prohaska's brigade starts north-east of Lipa (a guess) | Starts at Sadowa; 08:45 falls back to the Lipa heights behind Kirchsberg; 15:15 retreats | Staff pp. 200, 258 |
| Kirchsberg's brigade stands at Lipa all day | 13:15 attacks Ober Dohalitz and the corner of the Sadowa wood; 14:00 is moved south (where to is a guess); 15:15 retreats | Staff pp. 243, 258 |
| Benedek's brigade stands at Lipa | 14:30 holds the Lipa wood and fires on the west side of Chlum, no attack; 15:15 falls back on Langenhof | Staff pp. 256-258 |
| VI Corps' attack on Rosberitz, no page given | Unchanged, page added | Staff pp. 261-263 |

Not checked: I Corps' attack at 15:45 (three brigades on Chlum and Rosberitz) still has no page.

## Results

| | History | Rules only (PR 24 first run) | With the script corrected |
|---|---|---|---|
| Prussia, all losses | 9,172 | 18,522 | 17,783 |
| of which prisoners | 278 missing | 2,084 | 2,033 |
| Second Army | 2,265 | 10,436 | 9,719 |
| Guard Corps | 1st Guard Division 1,060 | 3,858 | 3,378 |
| VI Corps | | 6,428 | 6,232 |
| First Army | 5,260 | 4,822 | 4,801 |
| Elbe Army | 1,647 | 3,264 | 3,263 |
| Austria, all losses | 42,812 | 44,482 | 43,478 |
| of which unwounded prisoners | 12,879 | 9,640 | 8,692 |
| Austrian guns lost | 187 | 197 | 225 |
| Saxony, all losses | 1,501 | 7,199 | 7,192 |
| Austro-Saxon loss per Prussian loss | 4.8 | 2.8 | 2.9 |
| Chlum taken and held (median) | 14:45 | 16:29 | 16:21 |
| Lipa | 16:00 | 15:55 | 15:42 |
| Rosberitz | 16:30 | 17:13 | 17:14 |

The Guard loses 500 fewer and is no longer thrown off the heights by III Corps, but Chlum is still
an hour and a half late and the Second Army still loses four times what it did.

## What the log shows now (seed 3)

- The Guard reaches the gun line at 14:40, as in history, and then stands in front of IV Corps'
  reserve artillery until 15:21. Its brigadiers judge the guns "too strong to storm" at 0.5 to 0.7
  to 1, because Appiano's battalions come up "on his own initiative" to support the guns and count
  in the defence; one attack is "neither side gave way" against the guns, another breaks up under
  their fire. In history the gun line went in a quarter of an hour, and Appiano's battalions were
  behind the crest and came on only afterwards, to be repulsed (Staff pp. 221, 223-226).
- Chlum village is entered at 15:39. From 15:51 brigades of the Austrian reserve (Hertwek,
  Leiningen) attack on their own initiative or by the script and drive each Guard brigade back
  once, so the village is not held until 16:21.
- IV Corps' reserve artillery is one counter; the record has separate batteries that were taken
  or drove off one by one.

## Not touched

- How quickly unengaged troops go to the support of guns on their own initiative, and whether
  they weigh in the defence of a battery before they arrive.
- The reserve artillery as one counter.
- I Corps' scripted attack.
