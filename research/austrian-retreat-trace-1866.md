# Where Austria's prisoners and guns go missing: a trace of the retreat

19 December 2026. With rifle fire corrected (PRs 53 to 56) Austria loses 28,504 a battle
against 42,812 in the record, and the gap is not the fire fight: it is prisoners (5,668
against 12,879 unwounded) and guns (102 against 187). Chris asked for this to be traced
once the fire-through rule was built. Nothing is changed here; this is what 8 logged and
traced battles (seeds 1 to 8, PR 56's code) show.

Confidence: A = stated in the source. B = my reading or arithmetic.

## What the record says about where the prisoners were taken

| Place and time | Prisoners | Taken by | Source | |
|---|---|---|---|---|
| Rosberitz, retaken about 16:15: "the Prussian troops entered the village on all sides, whereupon the greater part of its defenders laid down their arms" | about 3,000 | Guard, head of I Corps, 51st Regiment | Prussian Staff History p. 285 | A |
| High road by Wsestar: a shaken line fired on in flank at 250 paces, then charged | 700 | II./51st Regiment | Staff History p. 286 | A |
| Rosberitz to Briza, 16:00 to 18:00 | nearly 5,000 and 52 guns, 36 by assault | 11th Division (Zastrow) | Staff History p. 291 | A |

That is 8,700 of the 12,879, all taken between four and six in the afternoon on three
kilometres of ground, from the Austrian I and VI Corps as their attack on Chlum failed and
they went back with the Prussian VI Corps on their flank.

## What the game does in the same two hours

| | Record | Game, mean of 8 battles |
|---|---|---|
| Austrian prisoners, whole day | 12,879 | 5,549 |
| First reports of prisoners after 16:00 | 8,700 or more | about 1,300 |
| Prisoners at Rosberitz and Wsestar (first reports) | 3,700 | 480 |
| Guns taken after 16:00 | 52 by the 11th Division alone | 30 by everyone |
| Austrian I Corps, all losses | the heaviest of any corps | 1,019 |
| Austrian VI Corps, all losses | heavy | 2,464 |

Three things produce that, in order of size.

1. **I Corps' attack on Chlum and Rosberitz barely happens.** Its three attacking brigades
   (Poschacher, Ringelsheim, Leiningen) are ordered in at 16:00 and 16:06. In 8 battles
   they delivered 13 assaults out of 24 possible; 8 times a brigadier reported the order
   dead, and 8 times the brigade broke off under cover before it was hurt. In the battle
   traced step by step Poschacher's brigade walked to Rosberitz and back with all 6,039
   men. A corps that is never committed cannot be cut off.
2. **The Prussian left does not close.** The 11th Division's two brigades reach the ground
   between Sweti and Rosberitz at 16:00 and are still there at 18:00, 300 to 800 m from
   where they stood two hours earlier. Bonin's I Corps is on Chlum at 16:30 and at
   Rosberitz about 17:00, three quarters of an hour behind the record. The script's last
   orders to them are the attacks of 15:45 and 16:15; nothing sends them on to Wsestar,
   Sweti, Rosnitz and Briza, where the record has them by six.
3. **After 17:00 nobody is in touch.** At 16:30 some 9,000 Austrians are within 500 m of
   formed Prussians; at 17:00 the retreating army is on average 2 km from the nearest, at
   17:30 3 km, and the script ends the pursuit at 16:45. The game takes prisoners only from
   routed bodies with formed enemy infantry within 300 m, or from troops cut off on two
   sides, so from then on none can be taken.

## What follows

The shortfall is in the script and in how reserve attacks are pressed, not in the fire
rules. Two pieces of work, in this order:

- Re-site and re-time the Second Army's left for 15:45 to 18:00 by Staff History pp. 280 to
  291 (the same work already done for the southern wing and the centre), so that the 11th
  Division and Bonin's corps go where the record has them.
- Find why I Corps' brigades give up their attack. The record has them pressing to the
  edge of Chlum in masses and being shot down from front and both flanks; the game lets
  them break off whole. Earlier work on this (research/how-the-attacks-on-chlum-were-met-1866.md) made
  the attacks cost the Guard less but never made them cost I Corps what they did.

Not traced here: the guns lost before 16:00 (65 in the game), and the Saxons, who are a
separate question.

## Done on this branch: the script for 15:15 to 17:00

No rule is changed. Two corrections to tests/history/koniggratz_1866.json:

- **Austrian I Corps.** The corps now deploys from 15:15, while VI Corps attacks
  (Österreichs Kämpfe III p. 359), and its three brigades attack at 15:45 and 15:51 where
  the script had 16:00 and 16:06. The Austrian account gives no clock time; the Prussian one
  has the Prussians coming down to retake Rosberitz about 16:15, after the attack had failed
  (Staff p. 269). On the surveyed ground the brigades have 1.7 km to cover, so an order at
  16:00 brought them to Chlum as the order to retreat arrived.
- **Prussian 11th Division, I Corps and Guard.** Five orders by Staff pp. 285 to 291:
  Hoffmann's brigade on Wsestar at 16:15 and Rosnitz at 17:00, Hanenfeldt's on Briza at
  17:00, the 1st Guard Division east of Wsestar and Clausewitz's division towards the
  Charbusitz wood at 17:00. Rosnitz and Briza are sited from the survey.

32 battles, full tables in tests/history/koniggratz_1866_austrian_retreat.md:

| | History | PR 56 | With the script corrected |
|---|---|---|---|
| Austria, all losses | 42,812 | 28,504 | 32,793 |
| of which unwounded prisoners | 12,879 | 5,668 | 8,634 |
| Austria, guns lost | 187 | 102 | 130 |
| Austrian I Corps | | 1,019 | 4,751 |
| Austrian VI Corps | | 2,464 | 3,516 |
| Prussia, all losses | 9,172 | 12,108 | 12,479 |
| Prussia, guns lost | 0 | 0 | 2 |
| Saxony | 1,501 | 4,021 | 4,012 |
| Austro-Saxon losses per Prussian loss | 4.8 | 2.8 | 3.1 |

Austria recovers 4,300 of the 14,300 it was short, 3,000 of them prisoners. Still open:
Austria is 10,000 under, with prisoners 4,200 and guns 57 short; I Corps loses under 5,000
where the Austrian account has 10,000; the game still takes prisoners only from routed or
cut-off troops within 300 m, and after 17:30 the armies are out of touch.

## Follow-up: the Prussian advance guard on the brow of Chlum

After the merge (main dbbedbf) Austrian I Corps still lost about 5,000 a battle where the
Austrian account has 10,000. Traced in 8 battles:

- The Prussian I Corps' advanced guard (the 1st Brigade stands in for it) reached the brow
  south of Chlum about 16:30. The record has its "ten fresh companies" and the Guard
  sweeping "the whole face of the hill towards Rosberitz with so effective a fire that the
  Austrian columns ... were obliged to desist from all further attempts to advance; they
  commenced a standing fire in which they suffered severely" (Staff p. 265). In the script
  it waited at the corps' halting place from about 14:10 until an order at 15:00. It is now
  sent on at 14:10 and is on the brow about 15:40.
- An Austrian brigade whose attack breaks up under closing fire loses about 170 men, which
  is about 5 hits in 100 rounds for the rifles that fire and agrees with the musketry
  figures in research/fire-morale-fatigue-1700-1945.md. The record's heavy loss came from
  twenty minutes of standing fire and from the retreat, not from the last hundred metres.
- I Corps' columns reach the hill between 16:06 and 16:24 and the script orders the retreat
  at 16:30, when they break off under cover without loss. So the standing fire fight lasts
  minutes where the record implies twenty or more, and the retreat costs nothing where the
  record has it cost thousands by Rosberitz and Wsestar.

32 battles with the advance guard sent on (tests/history/koniggratz_1866_advance_guard.md):

| | History | main dbbedbf | Advance guard on time |
|---|---|---|---|
| Prussia, all losses | 9,172 | 11,558 | 11,352 |
| Guard Corps | | 2,585 | 2,379 |
| Second Army | 2,265 | 4,272 | 4,074 |
| Austria, all losses | 42,812 | 32,956 | 33,981 |
| of which unwounded prisoners | 12,879 | 9,190 | 9,012 |
| Austrian I Corps | | 4,697 | 4,958 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.3 | 3.4 |

Open, not touched: how long I Corps stood and fired before it went (no clock time in
either account), and what a retreat across the front of a formed enemy costs. The second
is a rule question with evidence already collected in
research/march-rates-and-retreat-losses-1866.md.
