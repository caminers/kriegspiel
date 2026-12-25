# The fight at the wood of Sadowa, regiment by regiment

Written 24 December 2026. In 32 battles on main the Prussian II Corps lost 429 men against
1,256 in the record. This note takes the wood of Sadowa (the Holawald), where most of that loss
fell, from ten in the morning to half past two.

Sources: PS = Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
campaigningerma00abthgoog); ÖK = *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org
10047692bsb).

## What the record says

- **The 49th Regiment** led the 4th Division. Its Fusiliers helped to take Ober Dohalitz and the
  wood before ten (PS p. 202). Its 1st Battalion stood in the open between Dohalicka and Dohalitz
  under fire (ÖK pp. 278, 281) and went back to Mokrowous when the Prussian batteries came up
  behind it (PS p. 241). Its 2nd, 3rd and 11th companies tried to take the batteries opposite,
  with "very heavy losses" (II Corps' own account, quoted in ÖK p. 281).
- **The 61st and the 1st Battalion of the 21st** entered the wood at noon, then tried to go on
  towards Lipa and were driven back (PS pp. 241-242; ÖK p. 284).
- **The reserves.** The 6th Division was massed *behind* the wood and sent two battalions of the
  35th to its eastern skirt; the 5th sent a battalion of the 12th to Ober Dohalitz (PS pp. 236,
  242; ÖK pp. 283-284).
- **Kirchsberg's attack**, between one and two. Regiment Hess (No. 49) went against Ober Dohalitz
  and Regiment Archduke Albrecht (No. 44) against the wood. They met "murderous rapid fire", were
  taken in flank by the 5th Division and turned back "under heavy losses" (ÖK p. 284; PS p. 243).
- **The 15th Brigade**, its companies mixed up, was led back to the Roskos Berg to be collected,
  and the King left it there (PS p. 242; ÖK p. 285).
- **Losses**: the 61st 380, the 49th 332, the 71st 300 (PS p. 242).

## What the game did

Since the woods were redrawn from the survey of 1852-53, the order that put the 6th Division
"behind the wood" had put it *in* the wood: some 12,000 men who were not there shared the
shell with those who were. Kirchsberg's brigade attacked as one body at one spot and lost
about 400 men. The 49th's and 61st's attempts were missing.

## Changed (script only, no rule)

`tests/history/koniggratz_1866.json`: the troops above by regiment and battalion, each order with
its page; the 4th, 5th and 6th Divisions moved clear of the wood's outline.

Guesses: most hours between those the histories give; how far the sorties came (300 m); one
battalion of the 49th stands for the three companies that went forward; where Prohaska's brigade
stood when it followed Kirchsberg.

## Thirty-two battles

| | Record | Main | With these orders |
|---|---|---|---|
| Prussia | 9,172 | 8,639 | 9,113 |
| First Army | 5,260 | 3,657 | 4,081 |
| II Corps | 1,256 | 429 | 472 |
| 3rd Division | 393 | 90 | 86 |
| 4th Division | 861 | 339 | 386 |
| 5th Division | 250 | 107 | 313 |
| 6th Division | 282 | 292 | 407 |
| 7th Division | 2,120 | 1,845 | 1,850 |
| 8th Division | 751 | 681 | 771 |
| Second Army | 2,265 | 2,832 | 2,874 |
| Elbe Army | 1,647 | 2,150 | 2,159 |
| Austria | 42,812 | 36,137 | 39,479 |
| Austrian III Corps | 6,439 | 6,490 | 8,664 |
| Saxony | 1,501 | 2,860 | 2,854 |
| Losses per Prussian loss | 4.8 | 4.6 | 4.7 |

Seed for seed, with twice the standard error: First Army +424 (161), II Corps +43 (53),
8th Division +90 (19), Austria +3,342 (2,801), Austrian III Corps +2,174 (1,175). So the First
Army and Austria moved; **II Corps did not, beyond chance**. The Prussian total's own change,
+474 (497), is not beyond chance either.

Kirchsberg's regiments now break up under rapid fire before contact, as in the record, but
Austrian III Corps goes from its recorded loss to 35% over it.

## Tried and left out: shell brought up to batteries in action

In the game a battery that keeps firing never draws on its wagons, and III Corps' guns at Lipa
are dry by half past twelve. A rule that fed batteries in action was tried on four battles. It
is not in the game, because the record is against it: some batteries of III and X Corps had
fired everything away by midday and others replaced them (PS p. 237); X Corps' first were empty by
about half past ten (ÖK p. 280); the 3rd Division of the army gun reserve was empty after four
hours and relieved (ÖK p. 354); so were the batteries at Horenowes after three to four (ÖK p.
314). The other side of the evidence is thin: one Prussian sergeant-major who got his wagons up
(PS p. 240), and VI Corps' park lent to X Corps.

## Open

- **II Corps is still 784 short.** The orders were not the main cause. The weight of shell on it
  looks like the cause: in four traced battles the 7th and 8th Brigades lost about 245 men to guns all day, where the 61st and 49th
  alone lost 712 to all causes. The 3rd Division loses 86 against 393: every Austrian battery
  fires at the nearest enemy, the wood is nearest, and nobody fires at Mokrowous and Dohalicka.
- Austrian III Corps' loss before the wood, now too high.

Results: `tests/history/koniggratz_1866_wood_of_sadowa_by_regiments.md`.
