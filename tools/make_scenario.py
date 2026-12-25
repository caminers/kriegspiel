#!/usr/bin/env python3
"""Builds the unit list in data/koniggratz.json from the unit stats workbook.

Usage:  python3 tools/make_scenario.py path/to/unit-stats-1866-1870-vX.xlsx

One counter per row of the "Koniggratz OOB" sheet. Positions are NOT historical
survey: each corps or division gets an approximate anchor for about 08:00 on
3 July 1866 (ANCHORS below, km east / km north on the game map, compass bearing)
and its units are laid out around it in a standard pattern. Every position below was
first sited on the hand-built placeholder map and then moved to the surveyed ground
with the villages round it (tools/migrate_to_real_map.py), so it keeps its place
relative to those villages and nothing more. The Austrian centre
and right are then placed brigade by brigade from the sources (PLACED below). Footprints follow the
workbook's "Formations" and "Spacing" sheets (guesses there too).
"""
import json, math, os, re, sys
import openpyxl

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PATH = os.path.join(ROOT, "data", "koniggratz.json")

# (army, corps, division) prefix -> (east km, north km, facing bearing). First match wins.
ANCHORS = [
    # The 3rd Division formed "near Zawadilka" between 08:00 and 09:00 and the 4th "near Mzan"
    # (staff history pp. 199, 201-202). Zawadilka is not on today's map; 1.5 km short of the
    # stream opposite Mokrowous is a guess.
    (("First Army", "II Corps", "3rd Division"), (11.3, 9.8, 95)),
    (("First Army", "II Corps", "4th Division"), (12.0, 11.8, 110)),
    (("First Army", "II Corps"), (10.83, 9.75, 85)),
    (("First Army", "III Corps", "5th Division"), (9.57, 15.47, 125)),
    (("First Army", "III Corps", "6th Division"), (10.06, 12.26, 100)),
    (("First Army", "IV Corps", "7th Division"), (16.4, 14.15, 170)),
    (("First Army", "IV Corps", "8th Division"), (12.43, 12.47, 115)),
    (("First Army", "Army troops"), (11.24, 12.99, 110)),
    (("First Army", "Cavalry Corps"), (8.49, 10.94, 95)),
    # The Elbe Army came through Nechanitz on one road: advance guard (PLACED), 15th Division,
    # 14th Division, the reserve guns and horse, 16th Division last (staff history pp. 187-189,
    # 245-246, 254). How far back each stood at 08:00 is not in the record; the gaps are guesses.
    (("Elbe Army", "", "15th Division"), (7.9, 5.6, 85)),
    (("Elbe Army", "", "14th Division"), (6.7, 5.6, 85)),
    (("Elbe Army", "", "16th Division"), (4.3, 5.5, 85)),
    (("Elbe Army", "Army troops"), (5.5, 5.6, 85)),
    (("Second Army", "Guard Corps", "1st Guard Division"), (19.42, 18.86, 185)),
    (("Second Army", "Guard Corps", "2nd Guard Division"), (20.07, 20.6, 185)),
    (("Second Army", "Guard Corps"), (21.21, 21.34, 185)),
    (("Second Army", "VI Corps", "11th Division"), (21.87, 18.15, 190)),
    (("Second Army", "VI Corps", "12th Division"), (23.23, 17.1, 195)),
    (("Second Army", "VI Corps"), (23.42, 19.39, 195)),
    (("Second Army", "I Corps", "1st Division"), (15.41, 20.63, 160)),
    (("Second Army", "I Corps", "2nd Division"), (17.02, 21.44, 165)),
    (("Second Army", "I Corps"), (15.76, 21.97, 165)),
    (("Second Army", "V Corps", "9th Division"), (24.93, 20.57, 195)),
    (("Second Army", "V Corps", "10th Division"), (26.3, 19.7, 200)),
    (("Second Army", "V Corps"), (26.08, 21.36, 200)),
    (("Second Army", "Army troops"), (18.41, 21.87, 175)),
    (("North Army", "III Corps"), (16.49, 10.32, 305)),
    (("North Army", "X Corps"), (15.48, 9.04, 290)),
    (("North Army", "IV Corps"), (17.66, 12.26, 325)),
    (("North Army", "II Corps"), (19.25, 12.56, 350)),
    (("North Army", "Saxon Corps", "1st Division"), (15.01, 6.64, 265)),
    (("North Army", "Saxon Corps", "2nd Division"), (14.6, 5.89, 270)),
    (("North Army", "Saxon Corps"), (15.69, 5.82, 270)),
    (("North Army", "VIII Corps"), (16.11, 4.27, 260)),
    (("North Army", "I Corps"), (17.96, 7.02, 305)),
    (("North Army", "VI Corps"), (18.71, 8.22, 305)),
    (("North Army", "1st Light Cavalry Division"), (15.29, 3.81, 255)),
    (("North Army", "2nd Light Cavalry Division"), (21.43, 10.9, 10)),
    (("North Army", "1st Reserve Cavalry Division"), (19.72, 8.71, 300)),
    (("North Army", "2nd Reserve Cavalry Division"), (16.75, 5.94, 305)),
    (("North Army", "3rd Reserve Cavalry Division"), (19.99, 7.84, 295)),
    # "to the north of the high-road, on the heights between Wsestar and Sweti" (staff history
    # pp. 185-186).
    (("North Army", "Army Artillery Reserve"), (18.9, 7.6, 290)),
]

# Units placed one by one, over the pattern above: (corps, start of the unit's name) -> (east km,
# north km, bearing). The Austrian centre and right as they stood at about 08:00 on 3 July, from
# Wagner, The Campaign of Königgrätz (Benedek's order of 2 July and the positions actually taken:
# III Corps on the heights of Lipa and Chlum, IV Corps on the line Cistowes-Maslowed-Horenowes,
# II Corps on its right, I Corps at Rosnitz, VI Corps at Wsestar, the reserve cavalry at Sweti
# and Briza, the reserve artillery at Wsestar and Sweti, the Saxons between Problus and Prim) and
# battlefieldanomalies.com (Appiano in Chlum; Brandenstein south-east of Maslowed; Württemberg
# between Maslowed and Horenowes; Thom in Horenowes; Henriquez on the lower Trotina; Poeckh and
# Archduke Joseph not up until 09:30). Which III Corps brigade stood where around Lipa, and the
# exact spots within each village, are still guesses.
PLACED = {
    ("III Corps", "Brigade Appiano"): (17.29, 10.23, 295),
    ("III Corps", "Brigade Benedek"): (16.11, 10.54, 300),
    ("III Corps", "Brigade Kirchsberg"): (16.05, 9.78, 295),
    # Prohaska "was stationed at Sadowa" and fell back on the heights of Lipa about 09:00
    # (staff history p. 200); the test script takes him there.
    ("III Corps", "Brigade Prohaska"): (14.04, 12.34, 290),
    ("III Corps", "Corps cavalry"): (17.43, 9.47, 295),
    ("IV Corps", "Brigade Brandenstein"): (17.99, 12.19, 310),
    ("IV Corps", "Brigade Fleischhacker"): (16.98, 11.64, 300),
    ("IV Corps", "Brigade Poeckh"): (18.23, 10.87, 315),
    ("IV Corps", "Brigade Archduke Joseph"): (18.51, 10.28, 310),
    ("IV Corps", "Corps artillery"): (17.99, 11.77, 320),
    ("IV Corps", "Corps cavalry"): (18.07, 11.15, 315),
    ("II Corps", "Brigade Württemberg"): (18.21, 13.18, 335),
    ("II Corps", "Brigade Thom"): (18.64, 13.73, 350),
    ("II Corps", "Brigade Saffran"): (18.54, 12.55, 330),
    ("II Corps", "Brigade Henriquez"): (21.36, 12.05, 345),
    ("II Corps", "Corps artillery"): (19.17, 13.15, 340),
    ("II Corps", "Corps cavalry"): (19.58, 12.13, 345),
    # The Saxons as the Prussian staff history has them at 11:00 (p. 244): the 3rd Brigade in
    # Problus (three battalions) and Nieder Prim (two, with the 4th Rifles); the 2nd Brigade in
    # reserve between Problus and Stresetitz; the 2nd Division sheltered with its right behind
    # Problus, the Leib Brigade on the right and the 1st Brigade on the left. The spots behind
    # the villages are read off the game map.
    ("Saxon Corps", "3rd Brigade"): (14.67, 6.22, 270),
    ("Saxon Corps", "2nd Brigade"): (15.29, 7.01, 275),
    ("Saxon Corps", "Leib Brigade"): (15.3, 6.53, 270),
    ("Saxon Corps", "1st Brigade"): (15.24, 5.83, 270),
    # VIII Corps, come up from Nedelist as the Saxons' reserve, stood "in the wood south-eastward
    # of Problus, between Problus and Charbusitz; General Schulz's Brigade on the right, Colonel
    # Roth's on the left wing; General Wöber's Brigade eastward of the wood in the second line",
    # lancers and reserve guns on Wöber's right rear (staff history p. 245). The workbook still
    # lists the brigades under the commanders who fell at Skalitz: its "Kreyssern" (IR 8, 74) is
    # Schulz's, its "Fragnern" (IR 15, 77) is Wöber's, its "Roth" (IR 21, 32) is Roth's.
    # Rothkirch's brigade was not on the field (ABSENT below).
    ("VIII Corps", "Brigade Kreyssern"): (16.35, 6.2, 260),
    ("VIII Corps", "Brigade Roth"): (16.4, 5.6, 260),
    ("VIII Corps", "Brigade Fragnern"): (17.2, 6.0, 260),
    # VI Corps "on the heights between Rosberitz and Sweti, in close order, Colonel
    # Waldstätten's brigade on the right, Colonel Jonak's on the left, of the first line"
    # (staff history p. 185). Which of the other two stood behind which is not said.
    ("VI Corps", "Brigade Waldstätten"): (18.55, 8.95, 305),
    ("VI Corps", "Brigade Jonak"): (18.2, 8.3, 305),
    ("VI Corps", "Brigade Hertwek"): (19.1, 8.6, 305),
    ("VI Corps", "Brigade Rosenzweig"): (18.75, 7.95, 305),
    # X Corps began the day forward on the Bistritz (staff history p. 183): Knebel at the sugar
    # factory, Unter Dohalitz and the wood on the high road; the remains of Grivicic's brigade
    # with the lancers at Dohalicka; Wimpffen at Mokrowous; Mondel at Chlum until III Corps came,
    # then in the main position west of Langenhof and Stresetitz (p. 202), where the corps' guns
    # stood from the start (pp. 200, 237). Dohalicka is not in the survey's village list; its
    # place between Mokrowous and Unter Dohalitz is read off the map.
    ("X Corps", "Brigade Knebel"): (13.9, 11.35, 290),
    ("X Corps", "Brigade Grivicic"): (13.2, 10.6, 280),
    ("X Corps", "Brigade Wimpffen"): (13.0, 9.95, 270),
    # Mondel "on the height before Langenhof", his battery between the battalions of his first
    # line (Österreichs Kämpfe III p. 263, note): that line on the brow, not 200 m behind it.
    ("X Corps", "Brigade Mondel"): (15.22, 8.8, 285),
    ("X Corps", "Corps cavalry"): (13.6, 10.4, 280),
    # On the brow west of Langenhof, where the ground falls to the Bistritz: 350 m further back
    # (15.45) the battery sees nothing of the valley (research/the-gun-line-at-langenhof-1866.md).
    ("X Corps", "Corps artillery reserve"): (15.12, 9.25, 285),
    # III Corps' batteries were in action "on the brow of the heights sloping from Lipa towards
    # Stresetitz" from the start, with "the powerful battery in front of Lipa" (pp. 200, 236-237).
    ("III Corps", "Corps artillery"): (15.8, 10.35, 290),
    ("VIII Corps", "Corps cavalry"): (17.7, 6.5, 260),
    ("VIII Corps", "Corps artillery reserve"): (17.6, 6.2, 260),
}

# Prussian units placed by hand: (army, unit) -> (east km, north km, bearing). Schöler's advance
# guard of the Elbe Army, seven battalions drawn from several brigades with Goltz's hussars, was
# fighting for Nechanitz at 08:00 (staff history pp. 187-188). His own 31st Brigade stands for it.
PLACED_PRUSSIA = {
    ("Elbe Army", "31st Brigade"): (8.9, 5.7, 85),
    ("Elbe Army", "14th Cavalry Brigade"): (8.2, 5.6, 85),
}

# In the workbook's order of battle but not on the field: "With the exception of General
# Rothkirch's brigade, all troops of the Austrian-Saxon Army of the North were assembled on the
# battle-field", and the left wing's reserve was "three weak brigades" (staff history p. 186).
ABSENT = {("VIII Corps", "Brigade Rothkirch")}

# Gun lines broken into their batteries, where the record names them: (side, corps, unit) ->
# [(name, guns)], from left to right. The pieces start side by side where the whole stood and
# share its men. IV Corps: the staff history (p. 221) names the five batteries that stood in and
# between works IV and III on the Chlum line (the workbook's composition, "2 4-pdr, 2 8-pdr and
# 1 rocket battery", gives the same 40 guns in another make-up; the staff history is followed).
SPLIT = {
    ("austria", "IV Corps", "Corps artillery reserve"): [
        ("8-pounder Battery 10", 8), ("8-pounder Battery 9", 8), ("Horse Battery 7", 8),
        ("4-pounder Battery 4", 8), ("Horse Battery 8", 8)],
    # The army's gun reserve fought as four divisions of four batteries, and from about 09:00 in
    # two halves a long way apart (Österreichs Kämpfe III pp. 270-271: 1st Division batteries
    # 2, 3, 4/VI and 6/XII, 2nd 7-10/VI, 3rd 7-10/XI, 4th 7-10/XII; the 3rd and 4th under Colonel
    # von Tiller went to the height of Chlum and into the gun line at Langenhof, the 1st and 2nd
    # under Lieutenant-Colonel von Hofbauer stayed and later stood between Chlum and Nedelist).
    ("austria", "Army Artillery Reserve", "Army Artillery Reserve"): [
        ("4th Battery Division", 32), ("3rd Battery Division", 32),
        ("2nd Battery Division", 32), ("1st Battery Division", 32)],
}

# Field works, sited from the Prussian General Staff history (The Campaign of 1866 in Germany,
# pp. 170-171 and 221): six gun emplacements between Nedelist and Lipa, built on 2 and 3 July,
# some with breastworks for a company or two of escort. Positions are the staff history's paces
# (0.75 m) from the village churches and entrances as they lie on the game map. "bearing" is the
# way the work faces, "guns" and "men" what it holds. Stated in the source: where each work lay,
# two works of one company each at Battery 3, breastworks 320 paces long at Battery 1, two
# batteries in and beside work 3 and one in work 4 at 14:00. Not stated, and guessed: eight guns
# for the other emplacements, a company (170 men) for rifle pits and flanking works, a company
# to 160 paces of breastwork at Battery 1, and the facings (1 to 3 north, 4 to 6 north-west and
# west). Battery 6 stands on the west edge of the Lipa wood as the survey of 1852-53 draws it.
def _work(name, at, bearing, length_m, guns, men):
    return {"name": name, "at": at, "bearing": bearing, "length_m": length_m, "guns": guns, "men": men,
            "radius_km": round(length_m / 2000.0, 2), "sides": ["austria", "saxony"]}


WORKS = [
    _work("Battery 1", [20.12, 11.69], 0, 240, 8, 340),
    _work("Battery 2", [18.96, 11.86], 0, 150, 8, 0),
    _work("Battery 3", [18.14, 10.07], 0, 290, 16, 340),
    _work("Battery 4", [17.2, 10.46], 315, 200, 8, 340),
    _work("Battery 5", [16.7, 10.1], 290, 200, 8, 170),
    _work("Battery 6", [16.43, 10.68], 290, 150, 8, 0),
    _work("Chlum north entrance", [17.31, 10.48], 0, 60, 0, 170),
]

# Each army's line of retreat: a point on the road it came by or was ordered to go back on.
# Troops falling back do not go further from it (combat.gd `_away`). North Army and the Saxons:
# the Elbe at Königgrätz ("Hohenmauth and some passages over the Elbe", Prussian staff history
# p. 271). First Army: the high road by Dub. Elbe Army: the bridge of Nechanitz. Second Army:
# the roads from the north by Zizelowes.
RETREAT = {
    "North Army": [23.42, 2.73],
    "First Army": [11.81, 13.14],
    "Royal Headquarters": [11.81, 13.14],
    "Elbe Army": [9.12, 5.71],
    "Second Army": [17.98, 16.36],
}

# Headquarters counters: (name, commander, path, east km, north km, bearing, player seat or "")
ARMY_HQS = [
    ("Royal Headquarters", "Moltke (for King Wilhelm I)", ["Royal Headquarters", "", ""], 11.06, 13.7, 115, "prussia"),
    ("HQ First Army", "Prince Friedrich Karl", ["First Army", "Army headquarters", ""], 11.6, 12.57, 115, ""),
    ("HQ Elbe Army", "Herwarth von Bittenfeld", ["Elbe Army", "Army headquarters", ""], 8.4, 5.3, 85, ""),
    ("HQ Second Army", "Crown Prince Friedrich Wilhelm", ["Second Army", "Army headquarters", ""], 20.42, 21.58, 180, ""),
    ("HQ North Army", "Benedek", ["North Army", "Army headquarters", ""], 17.45, 9.95, 295, "austria"),
]

# Commander ratings from the rules design doc (v0.1). Numbers are that doc's judgement, not sourced facts.
# key: (name, Skill, Initiative, Aggression, Caution, Loyalty, Energy, Staff, Leadership, traits)
RATED = {
    "Royal Headquarters": ("Moltke", 9, 8, 7, 5, 9, 7, 10, 6, ["Directive style"]),
    "First Army": ("Prince Friedrich Karl", 7, 8, 7, 5, 6, 7, 7, 7, ["Royal blood"]),
    "Second Army": ("Crown Prince Friedrich Wilhelm", 7, 7, 6, 5, 7, 7, 9, 8, ["Royal blood"]),
    "Elbe Army": ("Herwarth von Bittenfeld", 5, 3, 4, 8, 8, 3, 5, 5, ["By the book"]),
    "First Army|IV Corps (no corps HQ)|7th Division": ("Fransecky", 8, 8, 8, 4, 8, 9, 7, 9, ["Lion", "Beloved by the troops"]),
    "Second Army|Guard Corps (Prince August of Württemberg)|1st Guard Division": ("Hiller von Gärtringen", 7, 9, 8, 3, 7, 8, 6, 8, ["Marches to the guns"]),
    "Second Army|I Corps (Bonin)": ("Bonin", 4, 2, 3, 8, 8, 3, 5, 4, ["By the book"]),
    "Second Army|V Corps (Steinmetz)": ("Steinmetz", 7, 9, 10, 2, 5, 9, 6, 8, ["Lion"]),
    "Second Army|VI Corps (Mutius)": ("Mutius", 6, 6, 6, 5, 8, 6, 6, 6, []),
    "North Army": ("Benedek", 5, 4, 5, 8, 9, 5, 4, 7, ["Beloved by the troops", "Shaken"]),
    "North Army|IV Corps": ("Festetics", 5, 7, 6, 4, 5, 6, 5, 7, ["Substitutes own judgement"]),
    "North Army|II Corps": ("Thun und Hohenstein", 4, 5, 6, 4, 6, 5, 4, 5, ["Follows a neighbour"]),
    "North Army|X Corps": ("Gablenz", 8, 7, 7, 5, 8, 8, 6, 8, []),
    "North Army|VI Corps": ("Ramming", 7, 6, 7, 5, 8, 7, 6, 7, []),
    "North Army|III Corps": ("Archduke Ernst", 4, 3, 4, 7, 8, 4, 4, 4, ["Royal blood", "By the book"]),
    "North Army|I Corps": ("Gondrecourt", 5, 5, 6, 5, 7, 6, 4, 6, []),
    "North Army|Saxon Corps (Crown Prince Albert)": ("Crown Prince Albert of Saxony", 8, 7, 6, 6, 7, 7, 7, 8, ["Royal blood"]),
}
# Who takes over if a rated commander falls, where the rules design doc rates him too.
SUCCESSORS = {
    "North Army|IV Corps": ("Mollinary", 6, 8, 8, 3, 5, 8, 5, 7, ["Substitutes own judgement"]),
}
# Named but not yet rated: they use their nation's default ratings.
NAMED = {
    "First Army|II Corps (Schmidt)": "Schmidt",
    "First Army|Cavalry Corps (Prince Albert)": "Prince Albrecht",
    "Second Army|Guard Corps (Prince August of Württemberg)": "Prince August of Württemberg",
    "North Army|VIII Corps": "Weber",
    "North Army|1st Light Cavalry Division": "Edelsheim",
    "North Army|2nd Light Cavalry Division": "Thurn und Taxis",
    "North Army|1st Reserve Cavalry Division": "Schleswig-Holstein-Glücksburg",
    "North Army|2nd Reserve Cavalry Division": "Zaitsek",
    "North Army|3rd Reserve Cavalry Division": "Coudenhove",
}

# National command doctrine and structure. Values follow the rules design doc's
# "National traits" table; every number is a guess for tuning.
NATIONS = {
    "prussia": {
        "name": "Prussia",
        "doctrine": "Directive command (Auftragstaktik): say what and why, leave how to the subordinate.",
        "structure": "Army > corps > division > brigade. General Staff officer at every corps and division.",
        "comfort": [3, 4], "staff_mod": 2, "understanding_mod": 1, "delay_mult": 0.8,
        "weights": {"judgement": 2.0, "exceed": 1.5, "query": -1.0, "substitute": 0.5},
        "skip_query": 0.3, "levels_to_brigade": {"1": 3, "2": 2, "3": 1, "4": 0},
        "initiative": "high",
        "defaults": {"skill": 6, "initiative": 6, "aggression": 6, "caution": 5, "loyalty": 7, "energy": 6, "staff": 6, "leadership": 6},
    },
    "austria": {
        "name": "Austria",
        "doctrine": "Detailed orders from above; wait for orders; deviation is punished.",
        "structure": "Army > corps > brigade (no divisions). Staffs chosen by rank; many languages in one army.",
        "comfort": [1, 2], "staff_mod": -1, "understanding_mod": -1, "delay_mult": 1.3,
        "weights": {"judgement": -1.0, "exceed": -0.5, "query": 2.0, "substitute": 0.0},
        "skip_query": 1.0, "levels_to_brigade": {"1": 2, "2": 1, "3": 1, "4": 0},
        "initiative": "low",
        "defaults": {"skill": 5, "initiative": 4, "aggression": 6, "caution": 5, "loyalty": 7, "energy": 5, "staff": 5, "leadership": 6},
    },
    "saxony": {
        "name": "Saxony",
        "doctrine": "Close to Austrian practice but steadier; a small, well led national corps.",
        "structure": "Corps > division > brigade, attached to the Austrian North Army.",
        "comfort": [2, 3], "staff_mod": 0, "understanding_mod": 0, "delay_mult": 1.0,
        "weights": {"judgement": 0.5, "exceed": 0.0, "query": 0.5, "substitute": 0.0},
        "skip_query": 0.6, "levels_to_brigade": {"1": 3, "2": 2, "3": 1, "4": 0},
        "initiative": "medium",
        "defaults": {"skill": 6, "initiative": 5, "aggression": 6, "caution": 5, "loyalty": 7, "energy": 6, "staff": 6, "leadership": 6},
    },
}
# Formation numbers from the combat rules doc (fire fraction, density as a small arms
# target, density as an artillery target) for each nation's usual battle formation.
FORMATION = {
    "prussia": {"name": "line of company columns", "fire": 0.35, "d_small": 0.8, "d_art": 0.8, "breech": True,
                "open": True},   # a skirmish line fed from company columns: beaten, it falls back and re-forms
    "austria": {"name": "line of division masses", "fire": 0.2, "d_small": 1.3, "d_art": 1.3, "breech": False},
    "saxony": {"name": "battalion columns", "fire": 0.25, "d_small": 1.2, "d_art": 1.2, "breech": False},
}
# Rows of the workbook's "Game ratings" sheet (1866) used for each nation's troops.
RATING_ROWS = {
    "prussia": {"infantry": "Line and fusilier infantry", "guard": "Guard infantry", "cavalry": "Uhlans",
                "guns": "Rifled battery"},
    "austria": {"infantry": "Line infantry (German", "cavalry": "Hussars, dragoons, uhlans", "guns": "4-pdr battery"},
    "saxony": {"infantry": "Line infantry", "cavalry": "Reiter regiments", "guns": "Rifled 6-pdr battery"},
}


# Ammunition. Every figure is a guess for playtesting: rounds a man in the pouches and in
# the battalion carts, rounds a minute by the men actually firing (battle rate, well under
# the weapon's best), rounds a gun in the limbers and in the wagons, rounds a gun a minute.
SUPPLY = {
    "prussia": {"rounds": 80, "reserve": 40, "rpm": 3.0, "gun_rounds": 120, "gun_reserve": 60, "gun_rpm": 0.5},
    "austria": {"rounds": 60, "reserve": 40, "rpm": 1.0, "gun_rounds": 120, "gun_reserve": 60, "gun_rpm": 0.5},
    "saxony": {"rounds": 60, "reserve": 40, "rpm": 1.2, "gun_rounds": 120, "gun_reserve": 60, "gun_rpm": 0.5},
}
# The workbook's Artillery tab notes percussion fuzes only for Prussian rifled guns in 1866.
SHRAPNEL = {"prussia": False, "austria": True, "saxony": True}


def rating_rows(wb):
    """(side, unit type) -> rating, from the 1866 rows of the Game ratings sheet."""
    out = {}
    for r in wb["Game ratings"].iter_rows(values_only=True):
        if str(r[0]) == "1866":
            out[(r[1].lower(), str(r[2]))] = {"label": r[2], "fire": r[3], "effective_m": r[4], "long_m": r[5],
                                              "melee": r[6], "morale": r[7]}
    return out


def row_for(rows, side, label):
    return next(v for (s, name), v in rows.items() if s == side and name.startswith(label))


def ratings_from(wb):
    rows = rating_rows(wb)
    out = {}
    for side, wanted in RATING_ROWS.items():
        out[side] = {"formation": FORMATION[side], "supply": SUPPLY[side]}
        for slot, label in wanted.items():
            out[side][slot] = dict(row_for(rows, side, label))
        out[side]["guns"]["shrapnel"] = SHRAPNEL[side]
    return out


def austrian_regiments(wb):
    """IR number -> (nationality, melee modifier, morale modifier) from the Austrian regiments sheet."""
    out = {}
    for r in list(wb["Austrian regiments"].iter_rows(values_only=True))[1:]:
        if r[0]:
            out[int(r[0])] = (str(r[3]), int(r[5] or 0), int(r[6] or 0))
    return out


def blend(parts, label):
    """Average several (rating, weight) pairs. Ranges are those of the heaviest part."""
    total = sum(w for _, w in parts)
    main = max(parts, key=lambda p: p[1])[0]
    out = {"label": label, "effective_m": main["effective_m"], "long_m": main["long_m"]}
    for k in ("fire", "melee", "morale"):
        out[k] = round(sum(r[k] * w for r, w in parts) / total, 1)
    return out


def infantry_rating(rows, regiments, side, path, comp, names):
    """Rating of an infantry brigade and of each of its battalions, regiment by regiment."""
    comp = comp or ""
    if side == "prussia":
        guard = "Guard" in path[1] or "Guard" in comp
        r = dict(row_for(rows, side, "Guard infantry" if guard else "Line and fusilier infantry"))
        return r, [dict(r) for _ in names]
    if side == "saxony":
        line, jager = row_for(rows, side, "Line infantry"), row_for(rows, side, "Jäger")
        each = [dict(jager) if i == len(names) - 1 and "Jäger" in comp else dict(line) for i in range(len(names))]
    else:
        base = row_for(rows, side, "Line infantry (German")
        each = []
        for name in names:
            m = re.search(r"IR (\d+)", name)
            if name.startswith("FJB"):
                r = dict(row_for(rows, side, "Feldjäger"))
                r["label"] = "Feldjäger"
            elif m:
                nation, melee, morale = regiments.get(int(m.group(1)), ("nationality not listed", 0, 0))
                r = dict(base, melee=base["melee"] + melee, morale=base["morale"] + morale)
                r["label"] = "Line infantry, IR %s (%s)" % (m.group(1), nation)
            else:
                r = None
            each.append(r)
        if any(r is None for r in each):
            # A mixed brigade whose battalions the composition text does not name one by one.
            if "Grenzer" in comp:
                kinds = ([row_for(rows, side, "Fourth battalions")] * 2 + [row_for(rows, side, "Feldjäger")]
                         + [row_for(rows, side, "Grenzer")] * max(0, len(names) - 3))
                each = [dict(k) for k in kinds[:len(names)]]
            else:
                each = [dict(base) for _ in names]
    kinds = sorted({re.split(r",| and | \(", r["label"])[0] for r in each})
    return blend([(r, 1) for r in each], " and ".join(kinds)), each


CAVALRY_KINDS = [
    ("uirass", "Cuirassiers"), ("Garde du Corps", "Cuirassiers"), ("hlan", "Uhlans"),
    ("ragoon", "Dragoons"), ("ussar", "Hussars"), ("Reiter", "Reiter"),
]
CAVALRY_ROWS = {
    "prussia": {"Cuirassiers": "Cuirassiers", "Uhlans": "Uhlans", "Dragoons": "Dragoons and hussars",
                "Hussars": "Dragoons and hussars", "Reiter": "Dragoons and hussars"},
    "austria": {"Cuirassiers": "Cuirassiers", "Uhlans": "Hussars, dragoons, uhlans",
                "Dragoons": "Hussars, dragoons, uhlans", "Hussars": "Hussars, dragoons, uhlans",
                "Reiter": "Hussars, dragoons, uhlans"},
    "saxony": {k: "Reiter regiments" for k in ("Cuirassiers", "Uhlans", "Dragoons", "Hussars", "Reiter")},
}


def cavalry_regiments(comp):
    """Regiment types named in a composition text, one entry per regiment."""
    found = []
    text = re.sub(r"\([^)]*\)", "", (comp or "").split("artillery:")[0])
    for chunk in re.split(r"[;,]", text):
        if "batter" in chunk:
            continue
        kind = next((k for mark, k in CAVALRY_KINDS if mark in chunk), None)
        count = 2 if re.search(r"\d\w* and \d", chunk) else 1
        found.append([kind, count])
    for i, (kind, _) in enumerate(found):               # "Cuirassiers 4, 6" and "6th, 7th Cuirassiers"
        if kind is None:
            earlier = [k for k, _ in found[:i] if k]
            later = [k for k, _ in found[i:] if k]
            found[i][0] = (earlier[-1:] or later[:1] or [None])[0]
    return [(k, n) for k, n in found if k]


def cavalry_rating(rows, side, comp):
    regs = cavalry_regiments(comp)
    if not regs:
        return None, 0.0
    parts = [(row_for(rows, side, CAVALRY_ROWS[side][k]), n) for k, n in regs]
    total = sum(n for _, n in regs)
    lance = sum(n for k, n in regs if k == "Uhlans") / total
    return blend(parts, " and ".join(sorted({k for k, _ in regs}))), round(lance, 2)


SMOOTH_CANISTER = 1.25   # case shot of a smooth-bore against a rifled gun's: "not so effective" (Hohenlohe p. 56); size a guess
PRUSSIAN_BATTERIES = (10, 6)   # rifled and smooth-bore batteries in every 16 (Hohenlohe, Letters on Artillery, p. 1)


def gun_rating(rows, side, comp):
    """Fire and ranges of a unit's guns, from the battery types its composition names.

    Rifled and smooth-bore guns are kept apart: the rating's own figures are the rifled
    guns', and "smooth" is the share of the unit's guns that are smooth-bore 12-pounders,
    with their own fire and ranges. Which Prussian batteries were smooth-bore is not known
    battery by battery, so every Prussian unit gets the army's share, 6 in 16."""
    comp = comp or ""
    rifled, smooth = [], []
    if side == "austria":
        for pattern, label in ((r"(\d+) 4-pdr", "4-pdr battery"), (r"(\d+) horse", "4-pdr battery"),
                               (r"(\d+) 8-pdr", "8-pdr battery"), (r"(\d+) rocket", "Rocket battery")):
            for n in re.findall(pattern, comp):
                rifled.append((row_for(rows, side, label), int(n)))
        if not rifled:
            rifled = [(row_for(rows, side, "4-pdr battery"), 1)]
    elif side == "saxony":
        for n in re.findall(r"(\d+) rifled 6-pdr", comp):
            rifled.append((row_for(rows, side, "Rifled 6-pdr battery"), int(n)))
        for n in re.findall(r"(\d+) 12-pdr", comp):
            smooth.append((row_for(rows, side, "12-pdr shell gun battery"), int(n)))
        if not rifled and not smooth:
            smooth = [(row_for(rows, side, "12-pdr shell gun battery"), 1)]
    else:
        rifled = [(row_for(rows, side, "Rifled battery"), PRUSSIAN_BATTERIES[0])]
        smooth = [(row_for(rows, side, "Smoothbore 12-pdr battery"), PRUSSIAN_BATTERIES[1])]
    parts = rifled + smooth
    names = sorted({r["label"].split(" (")[0] for r, _ in parts})
    main_parts = rifled or smooth
    main = max(main_parts, key=lambda p: p[1])[0]
    out = blend(main_parts, ", ".join(names))
    for k in ("melee", "morale"):
        out[k] = blend(parts, "")[k]
    out["effective_m"], out["long_m"] = main["effective_m"], main["long_m"]
    out["shrapnel"] = SHRAPNEL[side] if rifled else True
    out["canister"] = 1.0 if rifled else SMOOTH_CANISTER
    if rifled and smooth:
        s = blend(smooth, "")
        out["smooth"] = round(sum(n for _, n in smooth) / sum(n for _, n in parts), 3)
        out["smooth_fire"], out["smooth_effective_m"], out["smooth_long_m"] = s["fire"], s["effective_m"], s["long_m"]
        out["smooth_canister"] = SMOOTH_CANISTER
    return out


ATTRS = ["skill", "initiative", "aggression", "caution", "loyalty", "energy", "staff", "leadership"]

# Infantry spacing, from the workbook's Spacing tab (metres).
FILE_W = 0.65            # one file in close order
SUPPORT_M = 113          # skirmishers to supports, 150 paces
LINE_GAP_M = 190         # first line to second line of a brigade, 250 paces
BN_INTERVAL_M = 20       # between battalions in a line (guess)
COLUMN_DEPTH_M = 13      # a Prussian company column
MASS_DEPTH_M = 20        # an Austrian division mass
MASS_LINE_M = 165        # Austrian battalion in line of division masses at 1,018 men


def battalion_footprint(side, men):
    """(frontage m, depth m) of one battalion of this strength in its usual battle formation."""
    if side == "austria":
        return (max(40, round(MASS_LINE_M * men / 1018.0)), MASS_DEPTH_M)
    # Prussian (and, as a guess, Saxon) line of company columns: as wide as the battalion
    # in three-rank line, skirmishers ahead and the columns in support behind them.
    return (max(40, round(men / 3.0 * FILE_W)), SUPPORT_M + COLUMN_DEPTH_M)


def brigade_layout(side, men, names, comp):
    """Brigade footprint and each battalion's place in it, from its real strength.

    Two lines 190 m apart; a Jaeger battalion, where the brigade has one, screens the front.
    Returns (frontage m, depth m, battalion footprint, [[right m, forward m] per battalion]).
    """
    n = max(1, len(names))
    bf, bd = battalion_footprint(side, men / float(n))
    screen = [i for i, nm in enumerate(names) if nm.startswith("FJB")]
    if not screen and n > 2 and re.search(r"J[aä]ger|FJB", comp or ""):
        screen = [n - 1]
    screen = screen[:1] if n > 2 else []
    line = [i for i in range(n) if i not in screen]
    front = int(math.ceil(len(line) / 2.0))
    rear = len(line) - front
    frontage = front * bf + (front - 1) * BN_INTERVAL_M
    ahead = SUPPORT_M if screen else 0
    depth = bd + (LINE_GAP_M if rear else 0) + ahead
    top = depth / 2.0                                   # forward edge, from the centre
    v_front = top - ahead - bd / 2.0
    v_rear = v_front - LINE_GAP_M
    places = [None] * n
    for k, i in enumerate(line):
        in_front = k < front
        count = front if in_front else rear
        index = k if in_front else k - front
        u = (index - (count - 1) / 2.0) * (bf + BN_INTERVAL_M)
        places[i] = [round(u), round(v_front if in_front else v_rear)]
    for i in screen:
        places[i] = [0, round(top - bd / 2.0)]
    return frontage, round(depth), [bf, bd], places


def anchor_for(path):
    for prefix, a in ANCHORS:
        if all(path[i].startswith(p) for i, p in enumerate(prefix)):
            return prefix, a
    raise SystemExit("no anchor for %r" % (path,))


def battalion_names(side, comp, n):
    """Best effort names from the composition text; generic numbers if it does not add up."""
    comp = comp or ""
    names = []
    head = comp.split(";")[0]
    if head.strip().startswith("IR"):
        marks = ["I", "II", "F"] if side == "prussia" else ["I", "II", "III"]
        for reg in re.findall(r"\d+", head):
            names += ["%s./IR %s" % (m, reg) for m in marks]
    names += ["FJB %s" % j for j in re.findall(r"FJB (\d+)", comp)]
    if len(names) != n:
        names = ["%d. Bataillon" % (i + 1) for i in range(n)]
    return names


def footprint(kind, typ, bns, sqs, guns):
    # True footprints from the workbook's Spacing tab (v0.4); the counter draws
    # anything shallower than 25 m at 25 m, but combat uses these values.
    if kind == "cavalry":
        return (max(1, sqs) * 82, 10)                   # 70 m squadron line + 12 m interval, 2 ranks
    return (max(1, guns) * 15, 25)                      # guns 15 m apart, limbers and teams behind


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    wb = openpyxl.load_workbook(sys.argv[1], data_only=True)
    ws = wb["Koniggratz OOB"]
    rows = list(ws.iter_rows(values_only=True))
    rated, regiments = rating_rows(wb), austrian_regiments(wb)
    head = [str(h) for h in rows[0]]
    groups = {}
    for r in rows[1:]:
        if not r[0]:
            continue
        d = dict(zip(head, r))
        side = d["Side"].lower()
        path = [d["Army"] or "", d["Corps"] or "", d["Division"] or ""]
        if side == "austria" and path[1].startswith("II Corps"):
            path[1] = "II Corps"        # workbook v0.3 labels it "(Schmidt)", who led the Prussian II Corps
        if any(path[1].startswith(c) and str(d["Unit"]).startswith(n) for c, n in ABSENT):
            continue
        typ = d["Type"]
        bns, sqs, guns = int(d["Battalions"] or 0), int(d["Squadrons"] or 0), int(d["Guns"] or 0)
        if typ == "Infantry brigade":
            kind, echelon = "infantry", "X"
        elif "avalry" in typ and typ != "Divisional troops":
            kind, echelon = "cavalry", "X" if "brigade" in typ else "III"
        else:
            kind, echelon = "artillery", ""
        f, dp = footprint(kind, typ, bns, sqs, guns)
        unit = {
            "side": side, "kind": kind, "echelon": echelon, "name": d["Unit"], "type": typ,
            "commander": d["Commander"] or "", "composition": d["Composition"] or "",
            "men": int(d.get("Estimated strength 3 July") or d["Nominal strength"] or 0), "battalion_count": bns, "squadrons": sqs, "guns": guns,
            "path": path, "frontage_m": f, "depth_m": dp,
            "battalions": battalion_names(side, d["Composition"], bns) if typ == "Infantry brigade" else [],
        }
        if typ == "Infantry brigade":
            f, dp, foot, places = brigade_layout(side, unit["men"], unit["battalions"], unit["composition"])
            unit.update(frontage_m=f, depth_m=dp, battalion_footprint_m=foot, battalion_layout=places)
        if typ == "Infantry brigade":
            unit["rating"], unit["battalion_ratings"] = infantry_rating(
                rated, regiments, side, path, d["Composition"], unit["battalions"])
        elif kind == "cavalry":
            own, lance = cavalry_rating(rated, side, d["Composition"])
            if own:
                unit["rating"], unit["lance"] = own, lance
        if guns:
            unit["gun_rating"] = gun_rating(rated, side, d["Composition"])
        prefix, a = anchor_for(path)
        groups.setdefault(prefix, (a, []))[1].append(unit)

    units = []
    for prefix, ((ax, ay, bearing), members) in groups.items():
        b = math.radians(bearing)
        fwd, right = (math.sin(b), math.cos(b)), (math.cos(b), -math.sin(b))
        def put(u, across_km, back_km):
            u["at"] = [round(ax + right[0] * across_km - fwd[0] * back_km, 3),
                       round(ay + right[1] * across_km - fwd[1] * back_km, 3)]
            u["bearing"] = bearing
            units.append(u)
        inf = [u for u in members if u["kind"] == "infantry"]
        rest = [u for u in members if u["kind"] != "infantry"]
        row = 0.0
        for i in range(0, len(inf), 2):                 # infantry two brigades to a line
            pair = inf[i:i + 2]
            for j, u in enumerate(pair):
                put(u, (j - (len(pair) - 1) / 2) * 0.95, row)
            row += 0.75
        for i in range(0, len(rest), 3):                # guns and horse behind
            line = rest[i:i + 3]
            x = -sum(u["frontage_m"] / 1000 + 0.15 for u in line) / 2
            for u in line:
                w = u["frontage_m"] / 1000 + 0.15
                put(u, x + w / 2, row)
                x += w
            row += 0.4

    placed = set()
    for u in units:
        if u["side"] == "prussia":
            continue
        for (corps, name), (x, y, bearing) in PLACED.items():
            if u["path"][1].startswith(corps) and u["name"].startswith(name):
                u["at"], u["bearing"] = [x, y], bearing
                placed.add((corps, name))
    for u in units:
        for (army, name), (x, y, bearing) in PLACED_PRUSSIA.items():
            if u["side"] == "prussia" and u["path"][0] == army and u["name"] == name:
                u["at"], u["bearing"] = [x, y], bearing
                placed.add((army, name))
    if len(placed) != len(PLACED) + len(PLACED_PRUSSIA):
        raise SystemExit("PLACED entries that match no unit: %r" % sorted((set(PLACED) | set(PLACED_PRUSSIA)) - placed))

    for (side, corps, name), pieces in SPLIT.items():
        whole = [u for u in units if u["side"] == side and u["path"][1].startswith(corps) and u["name"] == name]
        if len(whole) != 1 or sum(g for _, g in pieces) != whole[0]["guns"]:
            raise SystemExit("SPLIT entry does not fit one unit and its guns: %r" % ((side, corps, name),))
        w = whole[0]
        b = math.radians(w["bearing"])
        right = (math.cos(b), -math.sin(b))
        x = -w["frontage_m"] / 2000
        at = units.index(w)
        units.remove(w)
        for n, (piece, guns) in enumerate(pieces):
            f, dp = footprint("artillery", w["type"], 0, 0, guns)
            u = dict(w, name=piece, guns=guns, men=round(w["men"] * guns / w["guns"]), frontage_m=f, depth_m=dp,
                     composition="%s, from %s" % ("1 battery" if guns <= 8 else "%d batteries" % (guns // 8), w["name"]), split_from=w["name"],
                     at=[round(w["at"][0] + right[0] * (x + f / 2000), 3), round(w["at"][1] + right[1] * (x + f / 2000), 3)])
            x += f / 1000
            units.insert(at + n, u)

    commanders = {}
    for key, (name, *nums, traits) in RATED.items():
        commanders[key] = dict(zip(ATTRS, nums), name=name, traits=traits, rated=True)
    for key, (name, *nums, traits) in SUCCESSORS.items():
        if key not in commanders:
            raise SystemExit("SUCCESSORS names %r, which has no entry in RATED" % key)
        commanders[key]["successor"] = dict(zip(ATTRS, nums), name=name, traits=traits, rated=True)
    for key, name in NAMED.items():
        commanders[key] = {"name": name, "traits": [], "rated": False}
    for u in units:                                     # division commanders ride with the divisional troops
        if u["type"] == "Divisional troops" and u["commander"]:
            commanders.setdefault("|".join(u["path"]), {"name": u["commander"], "traits": [], "rated": False})

    def hq(name, commander, path, x, y, bearing, seat, echelon, side):
        return {"side": side, "kind": "hq", "echelon": echelon, "name": name, "type": "Headquarters",
                "commander": commander, "composition": "", "men": 100, "battalion_count": 0, "squadrons": 0,
                "guns": 0, "path": path, "frontage_m": 220, "depth_m": 140, "battalions": [],
                "battalion_footprint_m": [0, 0], "at": [x, y], "bearing": bearing, "seat": seat,
                "hq_of": "|".join(p for p in path if p and p != "Army headquarters")}

    hqs = [hq(n, c, p, x, y, b, seat, "XXXX", "prussia" if p[0] != "North Army" else "austria")
           for n, c, p, x, y, b, seat in ARMY_HQS]
    corps = {}
    for u in units:
        army, cps = u["path"][0], u["path"][1]
        if cps and "no corps HQ" not in cps and cps not in ("Army troops", "Army Artillery Reserve"):
            corps.setdefault((army, cps), []).append(u)
    for (army, cps), members in corps.items():
        key = army + "|" + cps
        b = math.radians(members[0]["bearing"])
        cx = sum(u["at"][0] for u in members) / len(members) - math.sin(b) * 0.9
        cy = sum(u["at"][1] for u in members) / len(members) - math.cos(b) * 0.9
        who = commanders.get(key, {}).get("name", "")
        hqs.append(hq("HQ " + cps.split(" (")[0], who, [army, cps, ""], round(cx, 3), round(cy, 3),
                      members[0]["bearing"], "", "XXX", members[0]["side"]))
    units = hqs + units

    S = json.load(open(PATH, encoding="utf-8"))
    S["commanders"] = commanders
    S["nations"] = NATIONS
    S["ratings"] = ratings_from(wb)
    S["seed"] = 1866
    S["works"] = WORKS
    S["retreat"] = RETREAT
    # What each commander-in-chief is there to do, for the commanders the computer plays
    # (scripts/high_command.gd): attack or defend, and the key of the position.
    S["missions"] = {"prussia": {"posture": "attack", "key": "Chlum"}, "austria": {"posture": "defend", "key": "Chlum"}}
    # 3 July: the corn stood uncut and "very high" over the open ground (Hohenlohe, Letters on
    # Artillery, pp. 23-24, 67; Prussian staff history pp. 107, 245 for other fields of the war).
    S["standing_corn"] = True
    W, H = S["map"]["width_km"], S["map"]["height_km"]
    for u in units:
        assert 0.2 < u["at"][0] < W - 0.2 and 0.2 < u["at"][1] < H - 0.2, (u["name"], u["path"], u["at"])
    S["units"] = units
    json.dump(S, open(PATH, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    by = {}
    for u in units:
        by[u["side"]] = by.get(u["side"], 0) + 1
    print(len(units), "units", by)


main()
