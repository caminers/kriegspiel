# When a lone battalion goes back

Written 25 December 2026. After `breaking-off-from-a-weaker-enemy-1866.md` the Prussian 16th Division lost
658 men in the test battle against 149 in the record. One of its battalions, I./IR 29, followed a Saxon
brigade alone and stood for an hour within range of two. This note asks when such a body should stop. One
rule is added, for every army.

Sources: Staff = the Prussian Staff's history in English (archive.org campaigningerma00abthgoog);
Saxon = the Saxon General Staff's account (archive.org derantheildeskn01genegoog). My own readings are
marked as such.

## What the record says

- **The case itself.** The two battalions thrown out of the pheasantry went back to Jehlitz and Hradek
  (Staff p. 247). When the Leib Brigade drew back in its turn there was "a pause in the fight" (Saxon
  p. 208). I found no battalion that followed it. The Prussians came on again when the 15th Division was up.
- **Gitschin, 29 June.** Stolting's battalion ran into the Saxon Leib Brigade in the town. It pressed
  forward once more to free any men cut off; when the fire showed the town "was occupied in force", Werder
  recalled it (Staff p. 142).
- **Cistowes, 3 July.** Two detachments of the 67th pursued on their own. "Fresh columns of the enemy
  compelled both of them ... to fall back to their former positions". Bothmer later withdrew the
  detachments there, "much diminished in numbers and perfectly isolated" (Staff p. 234).
- **The wood of Sadowa.** A company 800 paces out in the meadows was recalled to the edge (Staff p. 201);
  there it was the Austrian guns that made going on hopeless, not infantry.
- **Wenzelsberg (Nachod), 27 June.** A repulsed enemy was "pursued a short way by skirmishers", and the
  battalion then fought by fire from where it was (Staff p. 85).
- **On the other side: troops did follow a beaten enemy.** The Guard Fusiliers pursued Fleischhacker's
  brigade as far as Cistowes and went on until ordered to Chlum (Staff pp. 228, 256).

So following is normal. What the cases have in common is a small body on its own meeting a much stronger
one: it was recalled, or thrown back to where it started.

## What the game did

A unit that comes up of its own accord to help a hard-pressed neighbour then "keeps after" the enemy as
he moves. Nothing asked whether the neighbour was still there. F./IR 29, which it had come to help, was
ordered back at 12:51; I./IR 29 went on after 4,700 Saxons until 14:30.

In seven logged battles Prussian units spent 2,115 minutes in this state, with the neighbour already more
than 600 m from the enemy. They lost 2,527 men in it, 856 of them against at least twice their strength.

## Changed

In `scripts/reactions.gd`: a unit that came to help goes back to the ground it came from when both are true.

1. Its neighbour is out of the fight: more than 600 m from the enemy, the distance already used for "his
   own front".
2. The formed enemy infantry and cavalry within 400 m have at least twice the men of its own side there,
   itself included.

If the enemy holds it in contact it has to break off first, like any body ordered back. *Twice* and *400 m*
are judgement; they are the figures already used for a force that leaves its own rearguard.

**Tried and dropped:** nobody follows once the neighbour is out of it, whatever the odds. In seven battles
Austria then lost about 7,000 fewer, because the pursuit of beaten brigades stopped too. The Guard
Fusiliers' case is against it.

Six new checks are at the end of `tests/reactions_checks.gd`.

## Result

32 battles, the same seeds.

| | Record | Before | After | Change, with its margin of chance |
|---|---|---|---|---|
| 16th Division | 149 | 658 | **516** | -143, give or take 65 |
| Elbe Army | 1,647 | 1,813 | **1,690** | -124, give or take 98 |
| of which 14th Division | 740 | 387 | 377 | within chance |
| of which 15th Division | 655 | 768 | 797 | within chance |
| First Army | 5,260 | 4,329 | 4,310 | within chance |
| Second Army | 2,265 | 2,807 | 2,572 | within chance |
| Prussia, all losses | 9,172 | 8,949 | 8,571 | -378, give or take 355 |
| Austria, all losses | 42,812 | 42,220 | 40,369 | within chance |
| Saxony, all losses | 1,501 | 1,578 | 1,597 | within chance |
| Austro-Saxon losses for each Prussian | 4.8 | 5.1 | 5.0 | |

- I./IR 29 is back on its own ground by half past one. In the three battles where it had stood longest it
  loses 158 men, against 445 before.
- The rule is used about three times a battle, by all three armies.
- All three armies stay within 7% of the record. Prussia and Austria are a little further from it than
  before (3% and 1%); Austria's change is within chance, Prussia's only just beyond it.
- Problus still falls at 14:59 and Chlum at 14:47.

Full results: `tests/history/koniggratz_1866_lone_battalion.md`.

## Open

- **The 16th Division still loses 3.5 times its record.** What is left is spread over its battalions: F./IR
  29 loses about 130 when it is thrown out of the pheasantry (the record has 107 for two battalions
  there), and II./IR 69 about 145, half of it in the last push after Problus.
- **The 14th Division loses half its record** and the II Corps under half (543 against 1,256).
