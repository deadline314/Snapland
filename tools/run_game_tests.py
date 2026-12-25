"""Run project startup and GDScript runtime tests in isolated user data."""
from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

if __package__:
    from .godot_entrypoints import run_validated_godot
else:
    from godot_entrypoints import run_validated_godot

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_VERSION = "4.7.2"

SUITE_TIMEOUT_SECONDS = {
    "avatar renderer tests": 240,
    "figure scale tests": 240,
    "pixel UI shell tests": 240,
    # Walks every lesson at four window sizes, so it grows with each delivered game.
    "pixel tutorial page tests": 240,
    "region travel tests": 180,
    # Starts the game about twenty times and plays the opening out twice.
    "film tests": 240,
    # Leaves every arcade game untouched for fifty seeded rounds.
    "arcade driver tests": 180,
    "retake panel tests": 180,
    # Walks about ten minutes of play through the real park.
    "first half hour tests": 240,
}

# Each half visits the entire range of districts, so adding a new district
# cannot make a single trailing batch responsible for every long rule sheet.
RULE_BATCHES = tuple(
    (size, parity) for size in ("1280x720", "1152x648", "800x600") for parity in range(2)
)
RULE_SCENE = "res://game/tests/test_pixel_ui_shell.tscn"

PASS_MARKERS = {
    **{f"pixel UI shell tests / rules {size} part {parity}": f"PASS: rules layout {size} part {parity}"
       for size, parity in RULE_BATCHES},
    "sugar rope tests": "PASS: sugar rope swing, armful, hopper pay, dunk, variants, medals, keyboard and pad rounds",
    "cookie flip tests": "PASS: mould flip turns, level landing, bite, variants, medals, keyboard and pad rounds",
    "syrup leak tests": "PASS: leaking gantry ladders, welding, flood, variants, medals, keyboard and pad rounds",
    "jelly tower tests": "PASS: jelly tower shots, one jump, chains, variants, medals, keyboard and pad rounds",
    "chocolate gear tests": "PASS: gear engraving outline, heat, cracks, variants, medals, keyboard and pad rounds",
    "cotton ball tests": "PASS: wool ball growth, bumps, bear, variants, medals, keyboard and pad rounds",
    "bean seesaw tests": "PASS: two pans pairs, iron weights, variants, medals, keyboard and pad rounds",
    "ice slide tests": "PASS: ice blocks chains, padlocks, freezing, variants, medals, keyboard and pad rounds",
    "filling press tests": "PASS: bait the press stamps, flattening, variants, medals, keyboard and pad rounds",
    "paper glide tests": "PASS: paper plane throws, foreman sight, snitch, variants, medals, keyboard and pad rounds",
    "bubble lift tests": "PASS: exact load lifts, plunge, tipping, variants, medals, keyboard and pad rounds",
    "sugar draw tests": "PASS: sugar lasso loops, saws, wound up, variants, medals, keyboard and pad rounds",
    "arcade driver tests": "PASS: arcade countdown, clock, medal lines, assist, seeded variants, input and one-row summary",
    "welcome medal and strip tests": "PASS: welcome strip",
    "welcome deal tests": "PASS: welcome deals",
    "welcome pad tests": "PASS: welcome games on a pad",
    "arcade admission tests": "PASS: six passive arcade seeds, keyboard, held pad, assist, half rounds and reset",
    "park variety tests": "PASS: daily picks, doubled medal coins, arcade marathon flow and saves",
    "fail sticker tests": "PASS: fail sticker hook, capture once per game, caps, album tab and untouched thresholds",
    "funhouse booth tests": "PASS: funhouse booth stopping order, scoring, speed-up, decoys, variants, bronze and gold rounds",
    "fake reflection tests": "PASS: fake reflection copies, tells, selector, accusations, escalation, bronze and gold rounds",
    "windup dash tests": "PASS: windup dash winding, hidden limit, release, bursts, rivals, variants, bronze and gold rounds",
    "cuckoo cue tests": "PASS: cuckoo cue ticks, hit window, bonks, streaks, tempo, off-beats, decoy, variants, bronze and gold rounds",
    "music box tests": "PASS: music box pins, plucked sockets, perfect and good, combos, misses, wild presses, pressure, lid pop, speed-up, socket rows, variants, bronze and gold rounds",
    "box kart tests": "PASS: box kart turning, drift, perfect, good and folded landings, speed, streaks, hops, seesaws, steeper ramps, variants, bronze and gold rounds",
    "dice tower tests": "PASS: dice tower tipping, drift, walls, cups, centre and streak points, bonks, springs, flapper, pairs, escalation, variants, bronze and gold rounds",
    "puppet strings tests": "PASS: puppet strings beads, perfect and good pulls, combos, misses, wild pulls, knots, tangle, tempo sections, doubles, variants, bronze and gold rounds",
    "track switch tests": "PASS: track switch points, home and wrong stations, streaks, cars, spacing, backing train, escalation, shuffled signs, variants, bronze and gold rounds",
    "vine weave tests": "PASS: vine weave demo, steering, gaps, breathing gaps, butterflies, skylights, tangles, escalation, variants, bronze and gold rounds",
    "dandelion post tests": "PASS: dandelion post demo, lift and sink, posting, centre and streak, vents, sprinklers, sneezes, escalation, variants, bronze and gold rounds",
    "page corridor tests": "PASS: page corridor demo, jumps, claps, dead-on bonus, bookmark, stumbles, trembling holds, feints, pairs, escalation, variants, bronze and gold rounds",
    "sheep count tests": "PASS: sheep count demo, counting, dead-on bonus, stars, constellations, missed sheep, ghost sheep, empty presses, dozing, escalation, variants, bronze and gold rounds",
    "quiet steps tests": "PASS: quiet steps demo, creeping, snoring, quiet spells, freezing, fake sleepers, beds and rows, pillow, escalation, variants, bronze and gold rounds",
    "lift brake tests": "PASS: lift brake demo, running, braking, weight, level stops, pick-ups, drop-offs, dead level, patience, hurry, pinched cap, escalation, variants, bronze and gold rounds",
    "cloud shutter tests": "PASS: cloud shutter demo, melting shapes, the call, perfect and early shots, streaks, wrong shots and the face, look-alikes, passes, quicker melts, variants, bronze and gold rounds",
    "star net tests": "PASS: star net demo, running, catching, baskets, combos, misses, thunderclouds and the zap, big stars caught twice, pairs from both sides, quicker falls, variants, bronze and gold rounds",
    "kite wind tests": "PASS: kite wind demo, pulling, climbing in the wind, sinking out of it, the arrow and turbulence, quicker shifts, rings and combos, stalls, variants, bronze and gold rounds",
    "rope bridge tests": "PASS: rope bridge demo, beats, alternating steps, perfect and good, wrong foot, off-beat, streaks, stretches and their paces, broken planks, flips, variants, bronze and gold rounds",
    "shuttle updraft tests": "PASS: shuttle updraft demo, running, lobs, clean hits, rallies, gusts and windsock, second shuttle, feather hats, escalation, variants, bronze and gold rounds",
    "ghost window tests": "PASS: ghost window demo, cloth, wiping, fog, hellos, quick bonus, fading and blinking ghosts, reflection fright, escalation, variants, bronze and gold rounds",
    "dream bubble tests": "PASS: dream bubble demo, walking, sway, rushing, deliveries, growing bubbles, drips, chandeliers, vents, sheep, escalation, variants, bronze and gold rounds",
    "echo key tests": "PASS: echo key demo, rings, dead-on bonus, doors, broom cupboard, reversing and wobbling rings, escalation, variants, bronze and gold rounds",
    "sheet slide tests": "PASS: sheet slide demo, leaning, pillows, streaks, cats, rolling cats, forts, spring roll, escalation, variants, bronze and gold rounds",
    "bee herd tests": "PASS: bee herd demo, walking, fleeing bees, homing and streaks, contrary bee, stings, escalation, variants, bronze and gold rounds",
    "root water tests": "PASS: root water demo, pouring, pot sizes, judging and streaks, leaky and growing pots, spill and slip, escalation, variants, bronze and gold rounds",
    "leaf boat tests": "PASS: leaf boat demo, paddling, banks and islands, boarding ants, capsizing, forks, escalation, variants, bronze and gold rounds",
    "leaf blower tests": "PASS: leaf blower controls, variants, miss, medals and replay",
    "slipper seek tests": "PASS: slipper seek controls, variants, miss, medals and replay",
    "teacup waltz tests": "PASS: teacup waltz controls, variants, miss, medals and replay",
    "lost drawers tests": "PASS: lost drawers controls, variants, miss, medals and replay",
    "pillow toss tests": "PASS: pillow toss controls, variants, miss, medals and replay",
    "wind chimes tests": "PASS: wind chimes controls, variants, miss, medals and replay",
    "cloud carpet tests": "PASS: cloud carpet controls, variants, miss, medals and replay",
    "wheel boarding tests": "PASS: wheel boarding controls, variants, miss, medals and replay",
    "soft landing tests": "PASS: soft landing controls, variants, miss, medals and replay",
    "dolly take tests": "PASS: dolly take controls, variants, miss, medals and replay",
    "foley room tests": "PASS: foley room controls, variants, miss, medals and replay",
    "hide flats tests": "PASS: hide flats controls, variants, miss, medals and replay",
    "prop relay tests": "PASS: prop relay controls, variants, miss, medals and replay",
    "clay pose tests": "PASS: clay pose controls, variants, miss, medals and replay",
    "film splice tests": "PASS: film splice controls, variants, miss, medals and replay",
    "rain console tests": "PASS: rain console controls, variants, miss, medals and replay",
    "mini chase tests": "PASS: mini chase controls, variants, miss, medals and replay",
    "zoom match tests": "PASS: zoom match controls, variants, miss, medals and replay",
    "caption catch tests": "PASS: caption catch controls, variants, miss, medals and replay",
    "focus ring tests": "PASS: focus ring controls, variants, miss, medals and replay",
    "carpet pose tests": "PASS: carpet pose controls, variants, miss, medals and replay",
    "shadow cross tests": "PASS: shadow cross controls, variants, miss, medals and replay",
    "baton band tests": "PASS: baton band controls, variants, miss, medals and replay",
    "cart call tests": "PASS: cart call controls, variants, miss, medals and replay",
    "cloth sail tests": "PASS: cloth sail controls, variants, miss, medals and replay",
    "rotating sets tests": "PASS: rotating sets controls, variants, miss, medals and replay",
    "sky bloom tests": "PASS: sky bloom controls, variants, miss, medals and replay",
    "finale queue tests": "PASS: finale queue controls, variants, miss, medals and replay",
    "cast photo tests": "PASS: cast photo controls, variants, miss, medals and replay",
    "pollen print tests": "PASS: pollen print demo, stamping, scoring by distance and streaks, forehead miss, escalation, variants, bronze and gold rounds",
    "dew bridge tests": "PASS: dew bridge demo, tilt, roll, sips, glide, pours, wormholes, bridging, splash, escalation, variants, bronze and gold rounds",
    "block bridge tests": "PASS: block bridge swing, dead-on drops, sawn ends, regrow, arches, shapes, keystones, topple, escalation, variants, bronze and gold rounds",
    "curtain shows tests": "PASS: later district finales, input, counterplay, photos, medals, reduced motion and persistent rewards",
    "district door tests": "PASS: district doors, album preview, assisted entry, return and cancellation",
    "reflection premiere tests": "PASS: reflection premiere reading wins, untouched never wins, reflection lead and mirror, dash jam, confetti wipe, curtain medal, rewards outside counts, headless reduced view",
    "tide chase tests": "PASS: tide chase lane riding wins, untouched never wins, lane currents, barrel telegraph and knock-back, current flip warning, fog and beam, catch medal, rewards outside counts, headless reduced view",
    "candy finale tests": "PASS: jelly shell late-wobble reading wins, untouched never wins, only the real one lags, copy burst and goo, acts and gravity flip, mould medal, rewards outside counts, headless reduced view",
    "circus finale tests": "PASS: mirror echo echoing wins, untouched never wins, beat judging, three right per shard, squat shadow and mirror acts, wind-up before poses, shard medal, rewards outside counts, headless reduced view",
    "night market finale tests": "PASS: lantern sneak sneaking wins, untouched never wins, light fan and cart shadows, taps from behind, caught sends back, hm before snap, sliding carts and floating lantern, tap medal, rewards outside counts, headless reduced view",
    "part rig tests": "PASS: part rig determinism, smooth in-betweens, anticipation and overshoot, follow-through, squash area, smears, flinch, idle life, reduced motion",
    "magnet move tests": "PASS: magnet move crane, tin and wood, loads, full magnet, heavy weight, helmet yank, escalation, variants, bronze and gold rounds",
    "soldier bonk tests": "PASS: soldier bonk doors, arrows, scoring, escapes, whiffs, cat snatch, pairs, feints, escalation, variants, bronze and gold rounds",
    "top sumo tests": "PASS: top sumo steering, spin loss, rams, knockouts, combos, falls, topples, shrinking rim, rivals, variants, bronze and gold rounds",
    "spring frog tests": "PASS: spring frog winding, hops, aim, skips, misses, crane, bin, retracting blocks, springboards, escalation, variants, bronze and gold rounds",
    "plate catch tests": "PASS: plate catch ring, tower, fumbles, topples, pies, escalation, variants, bronze and gold rounds",
    "human cannon tests": "PASS: human cannon squeeze, fire, net, splash, canvas, fan, escalation, variants, bronze and gold rounds",
    "tightrope tests": "PASS: tightrope walking, steering, falls, gusts, pigeons, hats, bounce, variants, bronze and gold rounds",
    "paper wing tests": "PASS: paper wing banking, gaps, rings, streak, crashes, gates away from the plane, narrowing and swaying gates, gusts, variants, bronze and gold rounds",
    "pump launch tests": "PASS: pump launch pumping, green zone hits, short and long misses, bullseye, streak, bursts, new pads, narrowing and shivering, variants, bronze and gold rounds",
    "cloud hop tests": "PASS: cloud hop pads, level hops, gaps, streak, gate, shrinking and gusty pads, falls, escalation, variants, bronze and gold rounds",
    "ribbon spin tests": "PASS: ribbon spin beats, alternating spins, circle size, tempo changes, misses, tangle, roll and bow, escalation, variants, bronze and gold rounds",
    "shadow puppet tests": "PASS: shadow puppet shapes, turning, puppets, passes, pairs, mirrored, barking dog, escalation, variants, bronze and gold rounds",
    "crowd wave tests": "PASS: crowd wave laps, catches, perfect, streak, misses, feints, standing alone, escalation, variants, bronze and gold rounds",
    "mirror beam tests": "PASS: mirror beam tilt, beam, pillars, pops, gold balloons, sides only, face tan, escalation, variants, bronze and gold rounds",
    "spot dance tests": "PASS: spot dance hops, held steps, light, combo, darts, shrink, split, dark ring, blackout eyes, escalation, variants, bronze and gold rounds",
    "hat trick tests": "PASS: hat trick pulls, line, bank, pot, warnings real and bluffed, skunk cloud, empty hat, escalation, variants, bronze and gold rounds",
    "scenery drop tests": "PASS: scenery drop calls, pulls, quick points, crashes, paper actor, boos, doubles, slips, escalation, variants, bronze and gold rounds",
    "hold still tests": "PASS: hold still exposure, real lamp, shakes, overexposure, temptations, variants, bronze and gold rounds",
    "lily hop tests": "PASS: lily hop hops, sinking pads, dunks, frogs, far bank, ponds, escalation, variants, bronze and gold rounds",
    "mushroom brolly tests": "PASS: mushroom brolly sliding, rain, gulps, blooms, turns, hail, dents, droops, escalation, variants, bronze and gold rounds",
    "firefly code tests": "PASS: firefly code showing, answering, growing codes, doubles, moth, blackout, escalation, variants, bronze and gold rounds",
    "panel round tests": "PASS: six panels open and close 6 rounds with flat nodes, objects and caches",
    "photo retake progress tests": "PASS: attempt history, selected retake awards, provenance and atomic rollback",
    "participation result tests": "PASS: every delivered participation result, practice, cancellation and driver eligibility",
    "retake panel tests": "PASS: retake panel canonical targets, reversible state, keyboard and capture guards",
    "photo retake Main tests": "PASS: Main selected retakes, actual attempts, truthful awards and safe PNG replacement",
    "retake native fixture tests": "PASS: retake native fixture adjacent helper, isolated packaging and real resources",
    "harbor collection tests": "Harbor collection: 22 checks, 0 failures",
    "rowing cargo tests": "PASS: rowing cargo",
    "tide sandbar tests": "PASS: tide sandbar",
    "lighthouse lure tests": "PASS: lighthouse lure",
    "rope tug tests": "PASS: rope tug",
    "crab marbles tests": "PASS: crab marbles",
    "cargo balance tests": "PASS: cargo balance",
    "mailbox hook tests": "PASS: mailbox hook",
    "buoy sling tests": "PASS: buoy sling",
    "hull knock tests": "PASS: hull knock",
    "anchor chain tests": "PASS: anchor chain",
    "gull pluck tests": "PASS: gull pluck",
    "tide lock tests": "PASS: tide lock",
    "harbor game progress tests": "PASS: harbor rewards, replay, legacy, captures, reload and atomic failure",
    "delivered game catalog tests": "PASS: delivered game catalog, copies, regional identity and malformed data",
    "boat prologue state tests": "PASS: boat prologue state, save boundaries, and optional story validation",
    "boat prologue stage tests": "PASS: boat prologue reversible ferry stage, timing, and bounded preview",
    "film tests": "PASS: films play once, can be skipped, and give the park back",
    "boat prologue integration tests": "PASS: boat prologue first-run, replay, interruption, and unchanged rewards",
    "avatar prop foreground tests": "PASS: prop foreground 128 complete-pose blends, independent hand/camera witnesses, rigid guards, exact-source rejection, bounded cache and 10 malformed inputs",
    "NPC departure lifecycle tests": "PASS: planted NPC departure, pause, dialogue, interruption, stride restart, reduced motion and damaged-source fallback",
    "pixel typography tests": "PASS: 54 pixel font checks, 0 failures",
    "localization framework tests": "PASS: locale packs, fallback, preferences and live UI state",
    "pixel UI shell tests": "PASS: pixel shell pause, ticket, controls, three explorations, synthetic result and Main dialogue; geometry, Tab and pointer return at 800/1280/1920",
    "pixel UI popup tests": "PASS: actual popup window bounds and44physical rows at800/1280/1920, 1.25 text",
    "pixel UI button depth tests": "PASS: Paper pixel-button depth, state, focus and contrast checks",
    "interface motion tests": "PASS: interface motion rests, button feedback and region cover release (",
    "staff terminal tests": "PASS: staff terminal coach, hints, large-text fit and title screen (",
    "menu pages tests": "PASS: menus open on their first item and books turn from anywhere (",
    "glossy print tests": "PASS: glossy stickers catch the light and the rest do not (",
    "print copy tests": "PASS: a printed sticker can be taken along as a picture (",
    "pad rumble tests": "PASS: the pad in use shakes, each moment in its own way, unless the setting is off (",
    "pad words tests": "PASS: pad players read pad buttons, keyboard players read keys (",
    "pad swap tests": "PASS: any pad plays, a lost pad lets go and stops the round, the next one carries on (",
    "menu memory tests": "PASS: menu memory reuse; six panels x10 keep baked textures, styles, fonts, glyph sizes and pages and nodes",
    "result page tests": "PASS: result page keeps its pictures large and everything apart (",
    "outskirts tests": "PASS: outskirts, ",
    "footfall tests": "PASS: footfalls match the ground",
    "resident figure tests": "PASS: residents stand by their own words",
    "homecomer tests": "PASS: a hundred and eighty people come back, one a sticker",
    "photo strip tests": "PASS: one strip of four pictures holds every minigame together",
    "round photo tests": "PASS: round photos leave the interface out and keep the funny words",
    "prop touch tests": "Prop touch checks finished with 0 failures",
    "title park tests": "Title checks finished with 0 failures",
    "showroom tests": "Showroom checks finished with 0 failures",
    "scene standards tests": "PASS: scene standards hold or improve in all 11 regions (",
    "island wind tests": "PASS: shared island wind declaration, users and reduced-motion freeze (",
    "picture quality tests": "PASS: picture quality levels, saved setting and world budgets (",
    "avatar shared source tests": "PASS: avatar renderers share decoded sources without sharing state (",
    "costume lookup tests": "PASS: costume lookups match raw source, 32 poses and safe fallback",
    "tide hats tests": "PASS: 24 directional hats, 72 fitted looks, eye, camera, horn and hair guards, missing atlas fallback",
    "figure scale tests": "PASS: every character keeps one head size and ground contact across actions (",
    "minigame atmosphere tests": "PASS: minigame atmosphere themes, shared feedback and layer order (",
    "pixel UI collection tests": "PASS: pixel UI collection, map, achievement, and tutorial checks",
    "pixel tutorial page tests": "PASS: native-matching tutorial steps for every lesson, all five semantic fields in capacity-driven page groups, three sizes/1.25, visible copy clip/line height and blocked wheel",
    "pixel UI customization tests": "PASS: pixel UI settings, text-scale persistence, immediate time selection, and fixed category controls",
    "pixel UI minigame tests": "PASS: minigame HUD, pause/results, invite, dialogue, photo frame, and 3 viewport sizes",
    "save recovery tests": "PASS: save recovery from interrupted, full-disk, damaged, old and repeated saves",
    "region progress tests": "PASS: region progress defaults, migration, transactions, and rollback",
    "harbor world tests": "PASS: harbor world terrain, tide safety, free ferry, map alignment and bounded reentry",
    "candy world tests": "PASS: candy world connected terrain, temperature, safe reset, map and bounded reentry",
    "circus world tests": "PASS: circus terrain, physical routes, reversible projection and truthful map",
    "circus story tests": "PASS: circus story approach, framing, atomic visit and replay",
    "toy world tests": "PASS: toy town walking routes, physical rail branches, reversible controls and truthful map",
    "toy story tests": "PASS: toy story framing, scene continuity, atomic visit and replay",
    "garden world tests": "PASS: garden rooms, physical terraces, louver illumination, safe footing and truthful map",
    "hotel world tests": "PASS: hotel rooms, landmarks, kept stand sites, staff machines, curios, physical routes and truthful map",
    "sky world tests": "PASS: sky park decks, ramps without jumps, caught steps, kept stand sites, wind, wheel and truthful map",
    "cinema world tests": "PASS: cinema floors, slopes without jumps, caught steps, kept stand sites, the show and truthful map",
    "theatre world tests": "PASS: theatre islet and two levels, passages, slopes without jumps, kept stand sites, the show, house lights and truthful map",
    "postcard route tests": "PASS: postcard route at permanent landmarks, navigation and shutter lifecycle",
    "story lines tests": "PASS: story lines fit their paper",
    "credits tests": "PASS: the credits run with any album",
    "curtain call tests": "PASS: curtain call eligibility, audience, autograph, rollback and immutable encore",
    "next stop tests": "PASS: next stop opening order, gates, hosts, steady choice and one-time lines",
    "first half hour tests": "PASS: first half hour, title to second district",
    "closing party tests": "PASS: closing party eligibility, staging, controls, save, album and replay",
    "postcard sources tests": "PASS: 180 normal sources, 47 landmarks, ten districts and replayable actions",
    "theatre programme tests": "PASS: theatre programme, album, counters, persistence and exit",
    "garden story tests": "PASS: garden story framing, live louver continuity, atomic visit and replay",
    "resident errand tests": "PASS: resident errands: three districts, real steps, reopen, one sticker and album replay",
    "night market story tests": "PASS: night market story approach, skip, live framing, save and album replay",
    "night market world tests": "PASS: night market terrain, rain cover, rooftop, maps and safe routing",
    "region travel tests": "PASS: region travel admission, lifecycle, scoped UI, restart, and unchanged rewards",
    "game startup": "PASS: game startup and clean shutdown",
    "core runtime tests": "PASS: core runtime checks",
    "test/review save isolation tests": "PASS: save guard child processes use a unique verified fake Godot profile; every rejected-path case preserves seeded sidecars",
    "wardrobe runtime tests": "PASS: wardrobe runtime checks",
    "avatar runtime tests": "PASS: avatar runtime checks",
    "avatar renderer tests": "PASS: independent bob nose/eye alpha, 64-cel bob/curly face RGBA and opening alpha across all skins/species, two-color original body/palette and haircut RGB, bounded caches; native quality pending",
    "avatar attachment tests": "PASS: measured walk head attachments",
    "island hair lifecycle tests": "PASS: island hair lifecycle retains live walk phase through appearance, motion and reduced-motion changes",
    "island alternate hair source tests": "PASS: alternate island hair ownership remains registered across",
    "seated avatar tests": "PASS: four measured front seated poses, head/feet anchors, card bounds, and preserved action coverage",
    "avatar motion rig runtime tests": "PASS: eight direction 3D gait model/source/sole/cancellation/bounded resource tests; native quality pending",
    "avatar role rig tests": "PASS: role metadata path, two-view coverage, scaled fixed bones/boots, ground following, actual NPC source-width legs/opaque boot attachment, non-skin trouser limb ownership, and missing-role fallback",
    "avatar motion world integration tests": "PASS: integrated avatar motion world checks",
    "welcome follow interpolation cadence tests": "PASS: welcome follow interpolation cadence",
    "minigame HUD hierarchy tests": "PASS: minigame HUD hierarchy checks (75 checks)",
    "eight-direction walk tests": "PASS: eight-direction avatar walk checks",
    "boardwalk gait tests": "PASS: 128 grounded boardwalk poses, alternate contacts, independent skin and coat, fallback",
    "authored avatar walk loop tests": "PASS: real world avatar presents authored eight-direction walk cels, natural stance holds, and allocates no unused hero rig",
    "source registration coordinate tests": "PASS: body registration, independent palette/boot coordinates and immutable rebuild",
    "authored avatar side idle tests": "PASS: dedicated stable idle timing, source diagnostics, and reduced-motion stance",
    "atomic outfit coverage tests": "PASS: atomic outfit coverage (",
    "legacy head source tests": "PASS: reviewed legacy human cuts preserve original face body and 21 default requests with bounded masks and fail-closed data",
    "garment cache tests": "PASS: garment cache bounds 344 exact blends, 512 warm hits and atomic missing or changed reload recovery",
    "garment overlay tests": "PASS: garment overlay preserves 216 original compositions; missing last cel falls back across all eight directions",
    "garment part ownership tests": "PASS: garment sleeves retain 121 owned source pixels, reject adjacent raster tiles and preserve unassigned torso pixels",
    "side outfit palette tests": "PASS: side jacket palette, 72 source-bound cases, exposed cloth witnesses and curly hair occlusion",
    "authored idle hair attachment tests": "PASS: source-atlas closed-eye attachment availability (not production idle playback)",
    "authored NPC source walking tests": "PASS: all three authored NPC routes display complete side poses and preserve independent personality actions",
    "authored NPC patrol tests": "PASS: authored NPC patrol bounds, distance phase, obstacle/ground rejection, teleport, long-frame and release",
    "character animation library tests": "PASS: character animation library checks",
    "NPC animation state tests": "PASS: NPC animation state progression, interruption, pause, fallback, and cleanup",
    "tutorial panel/catalog tests": "PASS: tutorial panel/catalog checks",
    "tutorial seen progress tests": "PASS: tutorial seen progress and failed-save start checks",
    "travel collection UI tests": "PASS: travel map, paged collection book, achievement stamps, and reduce-motion hook",
    "tutorial image/control tests": "PASS: tutorial controls/assets preflight",
    "time-of-day tests": "PASS: time-of-day runtime checks",
    "actor alpha silhouette tests": "PASS: actor alpha caster preserves pose, frame, atlas, flips and live texture identity without source mutation",
    "daylight lighting tests": "PASS: daylight lighting runtime checks",
    "NPC activity tests": "PASS: NPC activity runtime checks",
    "NPC world activity tests": "PASS: NPC world activity integration",
    "NPC motion source tests": "PASS: all three NPC roles' source hashes, measured alpha bounds, nearest normalized RGBA streams, unsupported-view behavior, and rig-prepared limb/boot regions",
    "NPC walk motion tests": "PASS: optional three-role measured gait, source fallback, pause/hold lifecycle, and measured announcer leg costume",
    "NPC direction lifecycle tests": "PASS: imp same-view long-frame support epoch, route turns, settlement and tiny-frame restart",
    "NPC missing walk idle tests": "PASS: missing authored side walk preserves idle lifecycle and measured route after dialogue",
    "NPC dialogue hold tests": "PASS: Main NPC dialogue hold lifecycle",
    "sprite clearance tests": "PASS: billboard sprites keep authored feet on the ground for eight headings and camera pitches",
    "wardrobe UI tests": "PASS: wardrobe UI runtime checks",
    "fitting room tests": "PASS: fitting room prepares all 216 poses across tab changes, previews and equips once",
    "tailor walk tests": "PASS: fitting mirror keyboard",
    "component animation tests": "PASS: component animation runtime checks",
    "world ambience tests": "PASS: world ambience profiles, stable nodes, reactive birds and reduced motion",
    "building occlusion tests": "PASS: occlusion controller runtime checks",
    "kite flight model tests": "Kite flight model: ",
    "kite flight view tests": "Kite flight view: ",
    "bubble photo model tests": "PASS: bubble photo model (",
    "bubble photo view tests": "PASS: bubble photo view (",
    "bench swap model tests": "Bench swap model: ",
    "bench swap view tests": "Bench swap view: ",
    "sign balance model tests": "Sign balance model: ",
    "sign balance view tests": "Sign balance view: ",
    "hat rescue model tests": "Hat rescue model: ",
    "hat rescue view tests": "Hat rescue view: ",
    "melody memory model tests": "Melody memory model: ",
    "melody memory view tests": "Melody memory view: ",
    "ribbon rhythm model tests": "PASS: ribbon rhythm model (",
    "ribbon rhythm view tests": "PASS: ribbon rhythm view (",
    "ribbon Session startup tests": "PASS: Ribbon Session startup (3 checks)",
    "ribbon Session lifecycle tests": "PASS: Ribbon Session lifecycle (61 checks)",
    "minigame focus lifecycle tests": "PASS: minigame focus interrupts held input and preserves the paused round (",
    "shadow theatre model tests": "Shadow theatre model: ",
    "shadow theatre view tests": "Shadow theatre view: ",
    "crowd semaphore view tests": "PASS: 3D crowd semaphore view (",
    "welcome minigame tests": "PASS: welcome minigame checks",
    "welcome twist tests": "PASS: welcome twists",
    "welcome pace tests": "PASS: welcome pace",
    "side job entry tests": "PASS: eight side jobs, corners, slip, pay and saves",
    "night market rain courier tests": "PASS: rain courier",
    "night market skewer grill tests": "PASS: skewer grill",
    "night market lantern crossing tests": "PASS: lantern crossing",
    "night market coin bank shot tests": "PASS: coin bank shot",
    "night market scent trail tests": "PASS: scent trail",
    "night market banner cart tests": "PASS: banner cart",
    "night market pancake fold tests": "PASS: pancake fold",
    "night market umbrella lights tests": "PASS: umbrella lights",
    "night market soup tray tests": "PASS: soup tray",
    "night market cart passing tests": "PASS: cart passing",
    "night market sugar lantern tests": "PASS: sugar lantern",
    "night market stall loadout tests": "PASS: stall loadout",
    "pin pick job tests": "PASS: pin pick",
    "packet run job tests": "PASS: packet run",
    "night chase job tests": "PASS: night chase",
    "wire cut job tests": "PASS: wire cut",
    "yard sneak job tests": "PASS: yard sneak",
    "punch parry job tests": "PASS: punch parry",
    "rope drop job tests": "PASS: rope drop",
    "shoe bet job tests": "PASS: shoe bet",
    "pipe round model tests": "PASS: pipe round model checks",
    "pipe plan presentation tests": "PASS: pipe plan view checks",
    "balloon harbor presentation tests": "PASS: isolated miniature harbor view",
    "crowd traffic model tests": "PASS: crowd traffic model (",
    "fountain jump view tests": "FountainJumpView tests: ",
    "fountain timing tests": "PASS: fountain timing checks",
    "balloon delivery tests": "PASS: balloon delivery checks",
    "story runtime tests": "PASS: story data, compatibility, mission evidence, and idempotency",
    "stage cue tests": "PASS: dialogue staging cues frame, emote, hold, pantomime, reduced motion and restore",
    "main story integration tests": "PASS: real Main story interactions and exploration evidence",
    "island ride tests": "PASS: island ride lifecycle",
    "photo park tests": "PASS: photo park",
    "first loop tests": "PASS: first loop, dark park to lit park by one print, reveal, skipping and earlier saves",
    "feature unlock tests": "PASS: feature unlocks, ",
    "party rules tests": "PASS: people sit down, leave and are replaced, three games give points, and the winner stamps somebody (",
    "party tests": "PASS: people play together from the title and back, and only the sticker is new in the save (",
    "island layout tests": "PASS: island layout contracts",
    "district tests": "PASS: districts build, gate, connect, blend, stream and restore",
    "island shape tests": "PASS: island shape outline, queries, walk limit, bake and layers",
    "promenade free play tests": "PASS: promenade stepping and context toys, no standing repeats, pause/focus safety, reduced-motion result and unchanged save",
    "coastal free play tests": "PASS: coastal free play direction, physics, recall, bell, water, pause/focus/reduced-motion and unchanged save",
    "field game tests": "PASS: instant map games flow, five games, toys, placement and saved records",
    "roaming thief tests": "PASS: roaming thief spawns, chase, catch, escape, keepsake, setting and saves",
    "island event tests": "PASS: island events schedule, shower, wind, fireworks, stickers, pause, settings and cleanup",
    "district field game tests": "PASS: district instant games: table, lifecycle, fourteen games, fourteen toys and stable nodes",
    "shared photo thumbnail tests": "PASS: MAIN-13 shared photo paths, replay idempotence, legacy backfill, malformed/missing fallback",
    "saved photo viewer tests": "PASS: saved album photo viewer, focus return, and immutable progress",
    "album memory tests": "PASS: same photo, on-site staging, remote backdrop, cancellation, reduced motion and unchanged save",
    "photo original preservation tests": "PASS: bounded photo originals, shared collection metadata, safe viewer loading",
    "island dialogue tests": "PASS: island dialogue panel and bounded, speaker-pitched beep",
    "island game entry tests": "PASS: 12 compact invites and first-entry/optional-rule flow",
    "audio runtime tests": "PASS: audio runtime checks",
    "outskirts tests": "PASS: outskirts",
    "showroom tests": "Showroom checks finished with 0 failures",
    "combat model tests": "COMBAT MODEL PASS",
    "combat session tests": "COMBAT SESSION PASS",
    "encounter tests": "ENCOUNTERS PASS",
    "boss photo tests": "PASS: one photo of every beaten boss, kept, replaced and decorated",
    "boss standing tests": "PASS: a lost boss fight tells how close it was",
    "combat audio tests": "PASS: combat and terminal sound pool",
    "park music tests": "PASS: district music, fight layers and ambience beds",
    "result music tests": "PASS: result phrase, ducking, pause, restart, muted and self-scored sessions",
    "booth audio controls tests": "PASS: three bench tables, reward, replay, pause, retry, confirmed leave, saved mute and reopen",
    "island voice encounters tests": "PASS: four voices, three actual encounters, arrival reply, mute and resume exploration",
    "close conversation tests": "PASS: three actors, four approaches, close framing, restore, reduced motion and distant dialogue",
    "arcade chime tests": "PASS: arcade chimes, live pitch routing, independent voices, mute, pause and teardown",
    "audio playback release tests": "PASS: audio playback release weak refs, owner-free wait and bounded timeout",
    "island audio dynamics tests": "PASS: phase-aware island audio dynamics and dialogue duck",
    "main scene integration tests": "PASS: main scene integration checks",
}



def fail(message: str) -> int:
    print(f"FAIL: {message}", file=sys.stderr)
    return 1


class SuiteReport:
    """Full per-suite logs (SNAPLAND_TEST_LOG_DIR) and a CI step summary (GITHUB_STEP_SUMMARY)."""

    def __init__(self) -> None:
        log_dir = os.environ.get("SNAPLAND_TEST_LOG_DIR")
        self.log_dir = Path(log_dir) if log_dir else None
        if self.log_dir:
            self.log_dir.mkdir(parents=True, exist_ok=True)
        self.rows: list[tuple[str, str, float, str]] = []

    def record(self, index: int, label: str, output: str, seconds: float, message: str | None) -> None:
        if self.log_dir:
            slug = re.sub(r"[^a-z0-9]+", "-", label.lower()).strip("-")
            (self.log_dir / f"{index:03d}-{slug}.log").write_text(output, encoding="utf-8", errors="replace")
        self.rows.append((label, "FAIL" if message else "PASS", seconds, (message or "")[-3000:]))

    def write_summary(self, title: str) -> None:
        path = os.environ.get("GITHUB_STEP_SUMMARY")
        if not path or not self.rows:
            return
        failed = [row for row in self.rows if row[1] == "FAIL"]
        lines = [f"### {title}: {len(self.rows) - len(failed)} passed, {len(failed)} failed", "",
                 "| Suite | Result | Seconds |", "|---|---|---|"]
        lines += [f"| {label} | {status} | {seconds:.1f} |" for label, status, seconds, _ in self.rows]
        for label, _, _, tail in failed:
            lines += ["", f"<details><summary>{label}</summary>", "", "~~~~", tail, "~~~~", "</details>"]
        with open(path, "a", encoding="utf-8") as summary:
            summary.write("\n".join(lines) + "\n")


def result_error(label: str, result: subprocess.CompletedProcess[str], expected_save_path: str | None = None) -> str | None:
    """A completed engine process still needs its own error-free completion line."""
    output = (result.stdout or "") + "\n" + (result.stderr or "")
    if result.returncode:
        return f"{label} exited {result.returncode}:\n{output.strip()[-6000:]}"
    engine_errors = [line for line in output.splitlines() if "ERROR:" in line]
    rollback_probe = label in {"boat prologue state tests", "closing party tests", "curtain call tests"}
    if rollback_probe:
        # Each suite deliberately blocks exactly its own profile's .tmp write.
        expected = rf"ERROR: Cannot write progress temporary file '{re.escape(expected_save_path or '')}\.tmp': Can't open file"
        matches = [line for line in engine_errors if re.fullmatch(expected, line)] if expected_save_path else []
        if len(matches) != 1:
            return f"{label} expected exactly one isolated temporary-write diagnostic; observed {len(matches)}."
        engine_errors.remove(matches[0])
    if engine_errors:
        return f"{label} logged engine errors:\n" + "\n".join(engine_errors[-40:])
    marker = PASS_MARKERS.get(label)
    if marker is None:
        if label == "clean project import":
            return None
        return f"{label} has no configured completion marker."
    stdout_lines = (result.stdout or "").splitlines()
    if rollback_probe:
        completed = stdout_lines.count(marker) == 1 and output.splitlines().count(marker) == 1
    elif label.startswith(("cotton ", "bean seesaw ", "ice slide ", "filling press ", "paper glide ", "bubble lift ", "sugar draw ")):
        if re.search(r"ObjectDB instances leaked|still in use|resources? in use at exit", output, re.I):
            return f"{label} leaked engine objects or resources.\n{output.strip()[-6000:]}"
        completed = stdout_lines.count(marker) == 1 and output.splitlines().count(marker) == 1
    else:
        completed = any(line == marker for line in stdout_lines) if label.startswith(("boat prologue ", "harbor ", "rowing cargo ", "tide sandbar ", "lighthouse lure ", "rope tug ", "crab marbles ", "cargo balance ", "mailbox hook ", "buoy sling ", "hull knock ", "anchor chain ", "gull pluck ", "tide lock ", "candy ", "delivered game ", "photo retake ", "participation result ", "retake ", "sugar ", "cookie ", "syrup ", "jelly ", "chocolate ")) or label in {"region progress tests", "region travel tests", "night market story tests", "audio playback release tests", "stall loadout model tests"} else any(line.startswith(marker) for line in stdout_lines)
    if not completed:
        observed = [line for line in stdout_lines if line.startswith("PASS")]
        return f"{label} exited without its PASS marker ({marker!r}); observed completion lines: {observed[-8:]!r}."
    return None


def build_checks(executable: str) -> list[tuple[str, list[str]]]:
    """Construct the single ordered catalog without starting the engine."""
    common = [executable, "--headless", "--path", str(ROOT), "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility"]
    return [
        ("clean project import", [executable, "--headless", "--editor", "--path", str(ROOT), "--rendering-method", "gl_compatibility", "--import", "--quit"]),
        ("game startup", common + ["--", "--smoke-test"]),
        ("sugar rope tests", common + ["--script", "res://game/tests/test_sugar_bridge.gd"]),
        ("cookie flip tests", common + ["--script", "res://game/tests/test_cookie_mold.gd"]),
        ("syrup leak tests", common + ["--script", "res://game/tests/test_syrup_flood.gd"]),
        ("jelly tower tests", common + ["--script", "res://game/tests/test_jelly_trampoline.gd"]),
        ("chocolate gear tests", common + ["--script", "res://game/tests/test_chocolate_etching.gd"]),
        ("cotton ball tests", common + ["--script", "res://game/tests/test_cotton_wind.gd"]),
        ("bean seesaw tests", common + ["--script", "res://game/tests/test_bean_seesaw.gd"]),
        ("ice slide tests", common + ["--script", "res://game/tests/test_ice_slide.gd"]),
        ("filling press tests", common + ["--script", "res://game/tests/test_filling_press.gd"]),
        ("paper glide tests", common + ["--script", "res://game/tests/test_paper_glide.gd"]),
        ("bubble lift tests", common + ["--script", "res://game/tests/test_bubble_lift.gd"]),
        ("sugar draw tests", common + ["--script", "res://game/tests/test_sugar_draw.gd"]),
        ("photo retake progress tests", common + ["--script", "res://game/tests/test_photo_retake_progress.gd"]),
        ("participation result tests", common + ["--script", "res://game/tests/test_participation_results.gd"]),
        ("retake panel tests", common + ["--script", "res://game/tests/test_retake_panel.gd"]),
        ("photo retake Main tests", common + ["res://game/tests/test_photo_retake_main.tscn"]),
        ("retake native fixture tests", common + ["--script", "res://game/tests/test_retake_native_fixture.gd"]),
        ("save recovery tests", common + ["--script", "res://game/tests/test_save_recovery.gd"]),
        ("region progress tests", common + ["--script", "res://game/tests/test_region_progress.gd"]),
        ("harbor world tests", common + ["--script", "res://game/tests/test_harbor_world.gd"]),
        ("candy world tests", common + ["--script", "res://game/tests/test_candy_world.gd"]),
        ("circus world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_circus_world.gd"]),
        ("circus story tests", common + ["--fixed-fps", "60", "res://game/tests/test_circus_story.tscn"]),
        ("toy world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_toy_world.gd"]),
        ("toy story tests", common + ["--fixed-fps", "60", "res://game/tests/test_toy_story.tscn"]),
        ("garden world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_garden_world.gd"]),
        ("hotel world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_hotel_world.gd"]),
        ("sky world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_sky_world.gd"]),
        ("cinema world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_cinema_world.gd"]),
        ("theatre world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_theatre_world.gd"]),
        ("postcard route tests", common + ["--fixed-fps", "60", "res://game/review/postcard_route.tscn"]),
        ("story lines tests", common + ["--fixed-fps", "60", "res://game/review/story_lines.tscn"]),
        ("curtain call tests", common + ["--fixed-fps", "60", "res://game/review/curtain_call.tscn"]),
        ("credits tests", common + ["--script", "res://game/tests/test_credits.gd"]),
        ("next stop tests", common + ["--script", "res://game/tests/test_next_stop.gd"]),
        ("first half hour tests", common + ["--fixed-fps", "30", "res://game/review/first_half_hour.tscn"]),
        ("closing party tests", common + ["--fixed-fps", "60", "res://game/review/closing_night.tscn"]),
        ("postcard sources tests", common + ["--script", "res://game/tests/test_postcard_sources.gd"]),
        ("theatre programme tests", common + ["res://game/review/theatre_programme.tscn"]),
        ("garden story tests", common + ["--fixed-fps", "60", "res://game/tests/test_garden_story.tscn"]),
        ("resident errand tests", common + ["--fixed-fps", "60", "res://game/tests/test_resident_errands.tscn"]),
        ("night market story tests", common + ["--fixed-fps", "60", "res://game/tests/test_nightmarket_story.tscn"]),
        ("night market world tests", common + ["--fixed-fps", "60", "--script", "res://game/tests/test_nightmarket_world.gd"]),
        ("region travel tests", common + ["res://game/tests/test_region_travel.tscn"]),
        ("delivered game catalog tests", common + ["--script", "res://game/tests/test_game_catalog.gd"]),
        ("harbor game progress tests", common + ["--script", "res://game/tests/test_harbor_game_progress.gd"]),
        ("harbor collection tests", common + ["--script", "res://game/tests/test_harbor_collection.gd"]),
        ("rowing cargo tests", common + ["--script", "res://game/tests/test_rowing_cargo.gd"]),
        ("tide sandbar tests", common + ["--script", "res://game/tests/test_tide_sandbar.gd"]),
        ("lighthouse lure tests", common + ["--script", "res://game/tests/test_lighthouse_lure.gd"]),
        ("rope tug tests", common + ["--script", "res://game/tests/test_rope_tug.gd"]),
        ("crab marbles tests", common + ["--script", "res://game/tests/test_crab_marbles.gd"]),
        ("cargo balance tests", common + ["--script", "res://game/tests/test_cargo_balance.gd"]),
        ("mailbox hook tests", common + ["--script", "res://game/tests/test_mailbox_hook.gd"]),
        ("buoy sling tests", common + ["--script", "res://game/tests/test_buoy_sling.gd"]),
        ("hull knock tests", common + ["--script", "res://game/tests/test_hull_knock.gd"]),
        ("anchor chain tests", common + ["--script", "res://game/tests/test_anchor_chain.gd"]),
        ("gull pluck tests", common + ["--script", "res://game/tests/test_gull_pluck.gd"]),
        ("tide lock tests", common + ["--script", "res://game/tests/test_tide_lock.gd"]),
        ("panel round tests", common + ["res://game/tests/test_panel_rounds.tscn"]),
        ("arcade driver tests", common + ["--script", "res://game/tests/test_arcade_driver.gd"]),
        ("welcome medal and strip tests", common + ["--script", "res://game/tests/test_welcome_strip.gd"]),
        ("welcome deal tests", common + ["--script", "res://game/tests/test_welcome_deals.gd"]),
        ("welcome pad tests", common + ["--script", "res://game/tests/test_welcome_pad.gd"]),
        ("arcade admission tests", common + ["res://game/review/arcade_admission.tscn"]),
        ("park variety tests", common + ["res://game/tests/test_park_variety.tscn"]),
        ("fail sticker tests", common + ["res://game/tests/test_fail_stickers.tscn"]),
        ("funhouse booth tests", common + ["--script", "res://game/tests/test_funhouse_booth.gd"]),
        ("fake reflection tests", common + ["--script", "res://game/tests/test_fake_reflection.gd"]),
        ("windup dash tests", common + ["--script", "res://game/tests/test_windup_dash.gd"]),
        ("cuckoo cue tests", common + ["--script", "res://game/tests/test_cuckoo_cue.gd"]),
        ("spring frog tests", common + ["--script", "res://game/tests/test_spring_frog.gd"]),
        ("top sumo tests", common + ["--script", "res://game/tests/test_top_sumo.gd"]),
        ("music box tests", common + ["--script", "res://game/tests/test_music_box.gd"]),
        ("box kart tests", common + ["--script", "res://game/tests/test_box_kart.gd"]),
        ("dice tower tests", common + ["--script", "res://game/tests/test_dice_tower.gd"]),
        ("puppet strings tests", common + ["--script", "res://game/tests/test_puppet_strings.gd"]),
        ("track switch tests", common + ["--script", "res://game/tests/test_track_switch.gd"]),
        ("vine weave tests", common + ["--script", "res://game/tests/test_vine_weave.gd"]),
        ("dandelion post tests", common + ["--script", "res://game/tests/test_dandelion_post.gd"]),
        ("page corridor tests", common + ["--script", "res://game/tests/test_page_corridor.gd"]),
        ("sheep count tests", common + ["--script", "res://game/tests/test_sheep_count.gd"]),
        ("quiet steps tests", common + ["--script", "res://game/tests/test_quiet_steps.gd"]),
        ("lift brake tests", common + ["--script", "res://game/tests/test_lift_brake.gd"]),
        ("cloud shutter tests", common + ["--script", "res://game/tests/test_cloud_shutter.gd"]),
        ("star net tests", common + ["--script", "res://game/tests/test_star_net.gd"]),
        ("kite wind tests", common + ["--script", "res://game/tests/test_kite_wind.gd"]),
        ("rope bridge tests", common + ["--script", "res://game/tests/test_rope_bridge.gd"]),
        ("shuttle updraft tests", common + ["--script", "res://game/tests/test_shuttle_updraft.gd"]),
        ("ghost window tests", common + ["--script", "res://game/tests/test_ghost_window.gd"]),
        ("dream bubble tests", common + ["--script", "res://game/tests/test_dream_bubble.gd"]),
        ("echo key tests", common + ["--script", "res://game/tests/test_echo_key.gd"]),
        ("sheet slide tests", common + ["--script", "res://game/tests/test_sheet_slide.gd"]),
        ("bee herd tests", common + ["--script", "res://game/tests/test_bee_herd.gd"]),
        ("root water tests", common + ["--script", "res://game/tests/test_root_water.gd"]),
        ("leaf boat tests", common + ["--script", "res://game/tests/test_leaf_boat.gd"]),
        ("leaf blower tests", common + ["--script", "res://game/tests/test_leaf_blower.gd"]),
        ("slipper seek tests", common + ["--script", "res://game/tests/test_slipper_seek.gd"]),
        ("teacup waltz tests", common + ["--script", "res://game/tests/test_teacup_waltz.gd"]),
        ("lost drawers tests", common + ["--script", "res://game/tests/test_lost_drawers.gd"]),
        ("pillow toss tests", common + ["--script", "res://game/tests/test_pillow_toss.gd"]),
        ("wind chimes tests", common + ["--script", "res://game/tests/test_wind_chimes.gd"]),
        ("cloud carpet tests", common + ["--script", "res://game/tests/test_cloud_carpet.gd"]),
        ("wheel boarding tests", common + ["--script", "res://game/tests/test_wheel_boarding.gd"]),
        ("soft landing tests", common + ["--script", "res://game/tests/test_soft_landing.gd"]),
        ("dolly take tests", common + ["--script", "res://game/tests/test_dolly_take.gd"]),
        ("foley room tests", common + ["--script", "res://game/tests/test_foley_room.gd"]),
        ("hide flats tests", common + ["--script", "res://game/tests/test_hide_flats.gd"]),
        ("prop relay tests", common + ["--script", "res://game/tests/test_prop_relay.gd"]),
        ("clay pose tests", common + ["--script", "res://game/tests/test_clay_pose.gd"]),
        ("film splice tests", common + ["--script", "res://game/tests/test_film_splice.gd"]),
        ("rain console tests", common + ["--script", "res://game/tests/test_rain_console.gd"]),
        ("mini chase tests", common + ["--script", "res://game/tests/test_mini_chase.gd"]),
        ("zoom match tests", common + ["--script", "res://game/tests/test_zoom_match.gd"]),
        ("caption catch tests", common + ["--script", "res://game/tests/test_caption_catch.gd"]),
        ("focus ring tests", common + ["--script", "res://game/tests/test_focus_ring.gd"]),
        ("carpet pose tests", common + ["--script", "res://game/tests/test_carpet_pose.gd"]),
        ("shadow cross tests", common + ["--script", "res://game/tests/test_shadow_cross.gd"]),
        ("baton band tests", common + ["--script", "res://game/tests/test_baton_band.gd"]),
        ("cart call tests", common + ["--script", "res://game/tests/test_cart_call.gd"]),
        ("cloth sail tests", common + ["--script", "res://game/tests/test_cloth_sail.gd"]),
        ("rotating sets tests", common + ["--script", "res://game/tests/test_rotating_sets.gd"]),
        ("sky bloom tests", common + ["--script", "res://game/tests/test_sky_bloom.gd"]),
        ("finale queue tests", common + ["--script", "res://game/tests/test_finale_queue.gd"]),
        ("cast photo tests", common + ["--script", "res://game/tests/test_cast_photo.gd"]),
        ("pollen print tests", common + ["--script", "res://game/tests/test_pollen_print.gd"]),
        ("dew bridge tests", common + ["--script", "res://game/tests/test_dew_bridge.gd"]),
        ("block bridge tests", common + ["--script", "res://game/tests/test_block_bridge.gd"]),
        ("part rig tests", common + ["--script", "res://game/tests/test_part_rig.gd"]),
        ("curtain shows tests", common + ["--script", "res://game/tests/test_curtain_shows.gd"]),
        ("district door tests", common + ["--fixed-fps", "60", "res://game/review/rift_doors.tscn"]),
        ("reflection premiere tests", common + ["--script", "res://game/tests/test_reflection_premiere.gd"]),
        ("tide chase tests", common + ["--script", "res://game/tests/test_tide_chase.gd"]),
        ("candy finale tests", common + ["--script", "res://game/tests/test_jelly_shell.gd"]),
        ("circus finale tests", common + ["--script", "res://game/tests/test_mirror_echo.gd"]),
        ("night market finale tests", common + ["--script", "res://game/tests/test_lantern_sneak.gd"]),
        ("magnet move tests", common + ["--script", "res://game/tests/test_magnet_move.gd"]),
        ("soldier bonk tests", common + ["--script", "res://game/tests/test_soldier_bonk.gd"]),
        ("plate catch tests", common + ["--script", "res://game/tests/test_plate_catch.gd"]),
        ("human cannon tests", common + ["--script", "res://game/tests/test_human_cannon.gd"]),
        ("tightrope tests", common + ["--script", "res://game/tests/test_tightrope.gd"]),
        ("cloud hop tests", common + ["--script", "res://game/tests/test_cloud_hop.gd"]),
        ("pump launch tests", common + ["--script", "res://game/tests/test_pump_launch.gd"]),
        ("paper wing tests", common + ["--script", "res://game/tests/test_paper_wing.gd"]),
        ("ribbon spin tests", common + ["--script", "res://game/tests/test_ribbon_spin.gd"]),
        ("shadow puppet tests", common + ["--script", "res://game/tests/test_shadow_puppet.gd"]),
        ("crowd wave tests", common + ["--script", "res://game/tests/test_crowd_wave.gd"]),
        ("mirror beam tests", common + ["--script", "res://game/tests/test_mirror_beam.gd"]),
        ("spot dance tests", common + ["--script", "res://game/tests/test_spot_dance.gd"]),
        ("hat trick tests", common + ["--script", "res://game/tests/test_hat_trick.gd"]),
        ("scenery drop tests", common + ["--script", "res://game/tests/test_scenery_drop.gd"]),
        ("hold still tests", common + ["--script", "res://game/tests/test_hold_still.gd"]),
        ("lily hop tests", common + ["--script", "res://game/tests/test_lily_hop.gd"]),
        ("mushroom brolly tests", common + ["--script", "res://game/tests/test_mushroom_brolly.gd"]),
        ("firefly code tests", common + ["--script", "res://game/tests/test_firefly_code.gd"]),
        ("core runtime tests", common + ["res://game/tests/test_core.tscn"]),
        ("test/review save isolation tests", common + ["res://game/tests/test_test_save_guard.tscn"]),
        ("wardrobe runtime tests", common + ["--script", "res://game/tests/test_wardrobe.gd"]),
        ("avatar runtime tests", common + ["--script", "res://game/tests/test_avatar.gd"]),
        ("avatar renderer tests", common + ["--script", "res://game/tests/test_avatar_renderer.gd"]),
        ("avatar attachment tests", common + ["--script", "res://game/tests/test_avatar_attachment.gd"]),
        ("island hair lifecycle tests", common + ["--script", "res://game/tests/test_island_hair_lifecycle.gd"]),
        ("island alternate hair source tests", common + ["--script", "res://game/tests/test_island_hair_sources.gd"]),
        ("seated avatar tests", common + ["--script", "res://game/tests/test_avatar_seated.gd"]),
        ("source registration coordinate tests", common + ["--script", "res://game/tests/test_source_registration.gd"]),
        ("avatar motion rig runtime tests", common + ["--script", "res://game/tests/test_avatar_motion_rig.gd"]),
        ("avatar role rig tests", common + ["res://game/tests/test_avatar_role_rig.tscn"]),
        ("avatar motion world integration tests", common + ["--script", "res://game/tests/test_avatar_motion_world.gd"]),
        ("welcome follow interpolation cadence tests", common + ["--fixed-fps", "120", "--script", "res://game/tests/test_welcome_follow_interpolation.gd"]),
        ("minigame HUD hierarchy tests", common + ["--script", "res://game/tests/test_minigame_hud.gd"]),
        ("eight-direction walk tests", common + ["--script", "res://game/tests/test_avatar_walk.gd"]),
        ("boardwalk gait tests", common + ["--script", "res://game/tests/test_boardwalk.gd"]),
        ("authored avatar walk loop tests", common + ["--script", "res://game/tests/test_avatar_authored_walk_loop.gd"]),
        ("authored avatar side idle tests", common + ["--script", "res://game/tests/test_avatar_side_idle.gd"]),
        ("authored idle hair attachment tests", common + ["--script", "res://game/tests/test_avatar_idle_attachment.gd"]),
        ("authored NPC source walking tests", common + ["--script", "res://game/tests/test_npc_authored_source_walking.gd"]),
        ("authored NPC patrol tests", common + ["--script", "res://game/tests/test_authored_npc_patrol.gd"]),
        ("NPC departure lifecycle tests", common + ["--script", "res://game/tests/test_npc_departure_lifecycle.gd"]),
        ("character animation library tests", common + ["--script", "res://game/tests/test_character_animation_library.gd"]),
        ("atomic outfit coverage tests", common + ["--script", "res://game/tests/test_outfit_atomic_coverage.gd"]),
        ("garment overlay tests", common + ["--script", "res://game/tests/test_garment_overlay.gd"]),
        ("garment cache tests", common + ["--script", "res://game/tests/test_garment_cache.gd"]),
        ("legacy head source tests", common + ["--script", "res://game/tests/test_legacy_head_source.gd"]),
        ("garment part ownership tests", common + ["--script", "res://game/tests/test_garment_part_ownership.gd"]),
        ("side outfit palette tests", common + ["--script", "res://game/tests/test_outfit_side_palette.gd"]),
        ("avatar prop foreground tests", common + ["--script", "res://game/tests/test_avatar_prop_foreground.gd"]),
        ("NPC animation state tests", common + ["--script", "res://game/tests/test_npc_animation_states.gd"]),
        ("tutorial panel/catalog tests", common + ["--script", "res://game/tests/test_tutorial_panel.gd"]),
        ("tutorial seen progress tests", common + ["res://game/tests/test_tutorial_seen_progress.tscn"]),
        ("travel collection UI tests", common + ["res://game/tests/test_travel_book_ui.tscn"]),
        ("tutorial image/control tests", common + ["res://game/tests/native_tutorial_depth_review.tscn", "--", "--tutorial-review-controls-only"]),
        ("time-of-day tests", common + ["--script", "res://game/tests/test_time_of_day.gd"]),
        ("daylight lighting tests", common + ["--script", "res://game/tests/test_daylight_lighting.gd"]),
        ("actor alpha silhouette tests", common + ["--script", "res://game/tests/test_actor_shadow_silhouette.gd"]),
        ("NPC activity tests", common + ["--script", "res://game/tests/test_npc_activity.gd"]),
        ("NPC world activity tests", common + ["--script", "res://game/tests/test_npc_world_activity.gd"]),
        ("NPC motion source tests", common + ["res://game/tests/test_npc_motion_sources.tscn"]),
        ("NPC walk motion tests", common + ["--script", "res://game/tests/test_npc_walk_motion.gd"]),
        ("NPC direction lifecycle tests", common + ["--script", "res://game/tests/test_npc_walk_direction_lifecycle.gd"]),
        ("NPC missing walk idle tests", common + ["res://game/tests/test_missing_walk_idle_lifecycle.tscn"]),
        ("NPC dialogue hold tests", common + ["res://game/tests/test_npc_dialogue_hold.tscn"]),
        ("sprite clearance tests", common + ["--script", "res://game/tests/test_sprite_clearance.gd"]),
        ("wardrobe UI tests", common + ["res://game/tests/test_wardrobe_ui.tscn"]),
        ("fitting room tests", common + ["res://game/review/fitting_room.tscn"]),
        ("tailor walk tests", common + ["res://game/review/tailor_walk.tscn"]),
        ("component animation tests", common + ["--script", "res://game/tests/test_component_animation.gd"]),
        ("world ambience tests", common + ["--script", "res://game/tests/test_world_ambience.gd"]),
        ("building occlusion tests", common + ["--script", "res://game/tests/test_occlusion.gd"]),
        ("kite flight model tests", common + ["--script", "res://game/tests/test_kite_flight_model.gd"]),
        ("kite flight view tests", common + ["--script", "res://game/tests/test_kite_flight_view.gd"]),
        ("bubble photo model tests", common + ["--script", "res://game/tests/test_bubble_photo_model.gd"]),
        ("bubble photo view tests", common + ["--script", "res://game/tests/test_bubble_photo_view.gd"]),
        ("bench swap model tests", common + ["--script", "res://game/tests/test_bench_swap_model.gd"]),
        ("bench swap view tests", common + ["--script", "res://game/tests/test_bench_swap_view.gd"]),
        ("sign balance model tests", common + ["--script", "res://game/tests/test_sign_balance_model.gd"]),
        ("sign balance view tests", common + ["--script", "res://game/tests/test_sign_balance_view.gd"]),
        ("hat rescue model tests", common + ["--script", "res://game/tests/test_hat_rescue_model.gd"]),
        ("hat rescue view tests", common + ["--script", "res://game/tests/test_hat_rescue_view.gd"]),
        ("melody memory model tests", common + ["--script", "res://game/tests/test_melody_memory_model.gd"]),
        ("melody memory view tests", common + ["--script", "res://game/tests/test_melody_memory_view.gd"]),
        ("ribbon rhythm model tests", common + ["--script", "res://game/tests/test_ribbon_rhythm_model.gd"]),
        ("ribbon rhythm view tests", common + ["--script", "res://game/tests/test_ribbon_rhythm_view.gd"]),
        ("ribbon Session startup tests", common + ["--script", "res://game/tests/test_ribbon_session_startup.gd"]),
        ("ribbon Session lifecycle tests", common + ["--script", "res://game/tests/test_ribbon_finish_session.gd"]),
        ("shadow theatre model tests", common + ["--script", "res://game/tests/test_shadow_theatre_model.gd"]),
        ("shadow theatre view tests", common + ["--script", "res://game/tests/test_shadow_theatre_view.gd"]),
        ("crowd semaphore view tests", common + ["--script", "res://game/tests/test_crowd_semaphore_view.gd"]),
        ("welcome minigame tests", common + ["--script", "res://game/tests/test_minigames.gd"]),
        ("welcome twist tests", common + ["--script", "res://game/tests/test_welcome_twists.gd"]),
        ("welcome pace tests", common + ["--script", "res://game/tests/test_welcome_pace.gd"]),
        ("side job entry tests", common + ["res://game/tests/test_side_jobs.tscn"]),
        ("night market rain courier tests", common + ["--script", "res://game/tests/test_rain_courier.gd"]),
        ("night market skewer grill tests", common + ["--script", "res://game/tests/test_skewer_grill.gd"]),
        ("night market lantern crossing tests", common + ["--script", "res://game/tests/test_lantern_crossing.gd"]),
        ("night market coin bank shot tests", common + ["--script", "res://game/tests/test_coin_bank_shot.gd"]),
        ("night market scent trail tests", common + ["--script", "res://game/tests/test_scent_trail.gd"]),
        ("night market banner cart tests", common + ["--script", "res://game/tests/test_banner_cart.gd"]),
        ("night market pancake fold tests", common + ["--script", "res://game/tests/test_pancake_fold.gd"]),
        ("night market umbrella lights tests", common + ["--script", "res://game/tests/test_umbrella_lights.gd"]),
        ("night market soup tray tests", common + ["--script", "res://game/tests/test_soup_tray.gd"]),
        ("night market cart passing tests", common + ["--script", "res://game/tests/test_cart_passing.gd"]),
        ("night market sugar lantern tests", common + ["--script", "res://game/tests/test_sugar_lantern.gd"]),
        ("night market stall loadout tests", common + ["--script", "res://game/tests/test_stall_loadout.gd"]),
        ("pin pick job tests", common + ["--script", "res://game/tests/test_pin_pick.gd"]),
        ("packet run job tests", common + ["--script", "res://game/tests/test_packet_run.gd"]),
        ("night chase job tests", common + ["--script", "res://game/tests/test_night_chase.gd"]),
        ("wire cut job tests", common + ["--script", "res://game/tests/test_wire_cut.gd"]),
        ("yard sneak job tests", common + ["--script", "res://game/tests/test_yard_sneak.gd"]),
        ("punch parry job tests", common + ["--script", "res://game/tests/test_punch_parry.gd"]),
        ("rope drop job tests", common + ["--script", "res://game/tests/test_rope_drop.gd"]),
        ("shoe bet job tests", common + ["--script", "res://game/tests/test_shoe_bet.gd"]),
        ("minigame focus lifecycle tests", common + ["--script", "res://game/tests/test_legacy_minigame_focus.gd"]),
        ("pipe round model tests", common + ["--script", "res://game/tests/test_pipe_round_model.gd"]),
        ("pipe plan presentation tests", common + ["--script", "res://game/tests/test_pipe_plan_view.gd"]),
        ("balloon harbor presentation tests", common + ["--script", "res://game/tests/test_balloon_harbor_view.gd"]),
        ("crowd traffic model tests", common + ["--script", "res://game/tests/test_crowd_traffic_model.gd"]),
        ("fountain jump view tests", common + ["--script", "res://game/tests/test_fountain_jump_view.gd"]),
        ("fountain timing tests", common + ["--script", "res://game/tests/test_fountain.gd"]),
        ("balloon delivery tests", common + ["--script", "res://game/tests/test_balloon.gd"]),
        ("boat prologue state tests", common + ["--script", "res://game/tests/test_boat_prologue_state.gd"]),
        ("boat prologue stage tests", common + ["--script", "res://game/tests/test_boat_prologue_stage.gd"]),
        ("film tests", common + ["res://game/tests/test_cutscenes.tscn"]),
        ("boat prologue integration tests", common + ["res://game/tests/test_boat_prologue_integration.tscn"]),
        ("story runtime tests", common + ["--script", "res://game/tests/test_story.gd"]),
        ("stage cue tests", common + ["res://game/tests/test_stage_cues.tscn"]),
        ("main story integration tests", common + ["res://game/tests/test_story_integration.tscn"]),
        ("island ride tests", common + ["--script", "res://game/tests/test_island_ride.gd"]),
        ("photo park tests", common + ["res://game/tests/test_photo_park.tscn"]),
        ("first loop tests", common + ["res://game/tests/test_first_loop.tscn"]),
        ("feature unlock tests", common + ["res://game/tests/test_feature_unlocks.tscn"]),
        ("party rules tests", common + ["--script", "res://game/tests/test_party_rules.gd"]),
        ("party tests", common + ["res://game/tests/test_party.tscn"]),
        ("island shape tests", common + ["--script", "res://game/tests/test_island_shape.gd"]),
        ("island layout tests", common + ["--script", "res://game/tests/test_island_layout.gd"]),
        ("footfall tests", common + ["--script", "res://game/tests/test_footfalls.gd"]),
        ("resident figure tests", common + ["--script", "res://game/tests/test_residents.gd"]),
        ("homecomer tests", common + ["--script", "res://game/tests/test_homecomers.gd"]),
        ("photo strip tests", common + ["--script", "res://game/tests/test_photo_strip.gd"]),
        ("round photo tests", common + ["--script", "res://game/tests/test_round_photos.gd"]),
        ("outskirts tests", common + ["--script", "res://game/tests/test_outskirts.gd"]),
        ("prop touch tests", common + ["--script", "res://game/tests/test_prop_touch.gd"]),
        ("title park tests", common + ["--script", "res://game/tests/test_title.gd"]),
        ("showroom tests", common + ["--script", "res://game/tests/test_showroom.gd"]),
        ("district tests", common + ["--script", "res://game/tests/test_districts.gd"]),
        ("promenade free play tests", common + ["--script", "res://game/tests/test_promenade_play.gd"]),
        ("coastal free play tests", common + ["--script", "res://game/tests/test_coastal_play.gd"]),
        ("field game tests", common + ["--script", "res://game/tests/test_field_games.gd"]),
        ("roaming thief tests", common + ["res://game/tests/test_roaming_thief.tscn"]),
        ("island event tests", common + ["res://game/tests/test_island_events.tscn"]),
        ("district field game tests", common + ["--script", "res://game/tests/test_district_field_games.gd"]),
        ("shared photo thumbnail tests", common + ["res://game/tests/test_main_photo_thumbnails.tscn"]),
        ("saved photo viewer tests", common + ["res://game/tests/test_album_photo_viewer.tscn"]),
        ("album memory tests", common + ["--fixed-fps", "60", "res://game/review/album_visit.tscn"]),
        ("photo original preservation tests", common + ["res://game/tests/test_photo_originals.tscn"]),
        ("island dialogue tests", common + ["res://game/tests/test_island_dialogue.tscn"]),
        ("island game entry tests", common + ["res://game/tests/test_island_game_entry.tscn"]),
        ("audio runtime tests", common + ["--script", "res://game/tests/test_audio.gd"]),
        ("combat model tests", common + ["--script", "res://game/tests/test_combat_model.gd"]),
        ("combat session tests", common + ["--script", "res://game/tests/test_combat_session.gd"]),
        ("encounter tests", common + ["res://game/tests/test_encounters.tscn"]),
        ("boss photo tests", common + ["--fixed-fps", "60", "res://game/tests/test_boss_photo.tscn"]),
        ("boss standing tests", common + ["--fixed-fps", "60", "res://game/tests/test_boss_standing.tscn"]),
        ("combat audio tests", common + ["--script", "res://game/tests/test_combat_audio.gd"]),
        ("park music tests", common + ["--script", "res://game/tests/test_park_music.gd"]),
        ("result music tests", common + ["--script", "res://game/tests/test_reward_mix.gd"]),
        ("booth audio controls tests", common + ["--fixed-fps", "40", "res://game/review/booth_soundcheck.tscn"]),
        ("island voice encounters tests", common + ["--fixed-fps", "60", "res://game/review/island_voices.tscn"]),
        ("close conversation tests", common + ["--fixed-fps", "60", "res://game/review/close_conversations.tscn"]),
        ("arcade chime tests", common + ["--script", "res://game/tests/test_arcade_chimes.gd"]),
        ("audio playback release tests", common + ["--script", "res://game/tests/test_audio_playback_release.gd"]),
        ("island audio dynamics tests", common + ["--script", "res://game/tests/test_audio_dynamics.gd"]),
        ("main scene integration tests", common + ["res://game/tests/test_integration.tscn"]),
        ("pixel UI shell tests", common + [RULE_SCENE, "--", "--shell-only"]),
        *((f"pixel UI shell tests / rules {size} part {parity}",
           common + [RULE_SCENE, "--", "--rules-batch", size, str(parity)])
          for size, parity in RULE_BATCHES),
        ("pixel UI popup tests", common + ["--script", "res://game/tests/test_pixel_ui_popup_bounds.gd"]),
        ("pixel UI button depth tests", common + ["--script", "res://game/tests/test_pixel_button_depth.gd"]),
        ("interface motion tests", common + ["--script", "res://game/tests/test_ui_motion.gd"]),
        ("staff terminal tests", common + ["res://game/tests/test_terminal_ui.tscn"]),
        ("menu pages tests", common + ["res://game/tests/test_menu_pages.tscn"]),
        ("glossy print tests", common + ["res://game/tests/test_foil_sheen.tscn"]),
        ("print copy tests", common + ["res://game/tests/test_print_copy.tscn"]),
        ("pad rumble tests", common + ["res://game/tests/test_pad_rumble.tscn"]),
        ("pad words tests", common + ["res://game/tests/test_pad_words.tscn"]),
        ("pad swap tests", common + ["res://game/tests/test_pad_swap.tscn"]),
        ("menu memory tests", common + ["res://game/tests/test_menu_memory.tscn"]),
        ("result page tests", common + ["res://game/tests/test_result_page.tscn"]),
        ("scene standards tests", common + ["--script", "res://game/tests/test_scene_standards.gd"]),
        ("island wind tests", common + ["--script", "res://game/tests/test_island_wind.gd"]),
        ("picture quality tests", common + ["--script", "res://game/tests/test_render_quality.gd"]),
        ("avatar shared source tests", common + ["--script", "res://game/tests/test_avatar_shared_sources.gd"]),
        ("costume lookup tests", common + ["--script", "res://game/tests/test_costume_lookups.gd"]),
        ("tide hats tests", common + ["--script", "res://game/tests/test_tide_hats.gd"]),
        ("figure scale tests", common + ["--script", "res://game/tests/test_figure_scale.gd"]),
        ("minigame atmosphere tests", common + ["--script", "res://game/tests/test_minigame_atmosphere.gd"]),
        ("pixel UI collection tests", common + ["res://game/tests/test_pixel_ui_collections.tscn"]),
        ("pixel tutorial page tests", common + ["--script", "res://game/tests/test_tutorial_paged_viewport.gd"]),
        ("pixel UI customization tests", common + ["res://game/tests/test_pixel_ui_customization.tscn"]),
        ("pixel UI minigame tests", common + ["res://game/tests/test_pixel_ui_minigames.tscn"]),
        ("pixel typography tests", common + ["res://game/tests/test_pixel_fonts.tscn"]),
        ("localization framework tests", common + ["res://game/tests/test_localization.tscn"]),
    ]


def validate_selection(only: list[str] | tuple[str, ...], shard_index: int | None, shard_count: int | None) -> None:
    if (shard_index is None) != (shard_count is None):
        raise ValueError("--shard-index and --shard-count must be supplied together")
    if shard_count is not None:
        if shard_count <= 0 or not 0 <= shard_index < shard_count:
            raise ValueError("--shard-count must be positive and --shard-index must be in [0, count)")
        if only:
            raise ValueError("--only cannot be combined with --shard-index/--shard-count")


def select_checks(checks: list[tuple[str, list[str]]], *, only: list[str] | tuple[str, ...] = (),
                  shard_index: int | None = None, shard_count: int | None = None) -> list[tuple[str, list[str]]]:
    """Validate the whole catalog before narrowing it; always import first."""
    validate_selection(only, shard_index, shard_count)
    labels = [label for label, _ in checks]
    if not labels or labels[0] != "clean project import" or len(labels) < 2:
        raise ValueError("Runtime catalog must start with clean project import and contain runtime suites.")
    if len(labels) != len(set(labels)):
        raise ValueError("Runtime catalog contains duplicate suite labels.")
    missing = set(labels[1:]) - PASS_MARKERS.keys()
    stale = PASS_MARKERS.keys() - set(labels[1:])
    if missing or stale:
        raise ValueError(f"Runtime completion marker mismatch: missing {sorted(missing)!r}, stale {sorted(stale)!r}.")
    if shard_count is not None:
        if shard_count > len(checks) - 1:
            raise ValueError(f"--shard-count {shard_count} exceeds {len(checks) - 1} runtime suites.")
        selected = [row for row in checks[1:]
                    if int.from_bytes(hashlib.sha256(row[0].encode("utf-8")).digest(), "big") % shard_count == shard_index]
        if not selected:
            raise ValueError(f"Runtime shard {shard_index}/{shard_count} is empty.")
        return checks[:1] + selected
    if only:
        selected = [row for row in checks[1:] if any(text in row[0] for text in only)]
        if not selected:
            raise ValueError(f"--only {only!r} matched no runtime suite.")
        return checks[:1] + selected
    return checks[:]


def parse_options(argv: list[str]) -> argparse.Namespace:
    """Default execution stays complete; shards partition that same catalog."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", action="append", default=[], metavar="TEXT",
                        help="run only suites whose label contains TEXT (repeatable); the clean import still runs first")
    parser.add_argument("--keep-going", action="store_true",
                        help="run every selected suite and report all failures instead of stopping at the first")
    parser.add_argument("--timeout-scale", type=float, default=1.0, metavar="FACTOR",
                        help="multiply per-suite limits on slower local machines (>= 1; CI keeps 1)")
    parser.add_argument("--shard-index", type=int, metavar="INDEX", help="0-based runtime shard index (requires --shard-count)")
    parser.add_argument("--shard-count", type=int, metavar="COUNT", help="number of runtime shards (requires --shard-index)")
    options = parser.parse_args(argv)
    if not options.timeout_scale >= 1.0:
        parser.error("--timeout-scale cannot shorten the configured limits")
    try:
        validate_selection(options.only, options.shard_index, options.shard_count)
    except ValueError as error:
        parser.error(str(error))
    return options


def main(argv: list[str] | None = None) -> int:
    options = parse_options(list(argv or []))
    configured = os.environ.get("GODOT_BIN")
    executable = configured or shutil.which("godot") or shutil.which("godot4")
    if not executable:
        return fail("Godot 4.7.2 executable is required; set GODOT_BIN or add godot to PATH.")
    try:
        version = subprocess.run([executable, "--version"], check=True, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=30)
    except (OSError, subprocess.SubprocessError) as error:
        return fail(f"cannot run Godot executable '{executable}': {error}")
    if not re.search(rf"\b{re.escape(EXPECTED_VERSION)}(?:\.stable)?\b", version.stdout + version.stderr):
        return fail(f"expected Godot {EXPECTED_VERSION}; executable reported {(version.stdout + version.stderr).strip()!r}.")

    with tempfile.TemporaryDirectory(prefix="snapland-godot-test-") as temporary:
        env = os.environ.copy()
        env["SNAPLAND_SAVE_PATH"] = str(Path(temporary) / "profile" / "progress.json")
        try:
            checks = select_checks(build_checks(executable), only=options.only,
                                   shard_index=options.shard_index, shard_count=options.shard_count)
        except ValueError as error:
            return fail(str(error))
        failures: list[str] = []
        report = SuiteReport()
        title = f"Shard {options.shard_index}/{options.shard_count}" if options.shard_count else "Runtime suites"
        for suite_index, (label, command) in enumerate(checks):
            # Photos, decoder proofs and caches live beside the JSON profile.
            # Distinct filenames in one parent still let suites affect each other.
            suite_directory = Path(temporary) / f"suite-{suite_index}"
            suite_directory.mkdir()
            env["SNAPLAND_SAVE_PATH"] = str(suite_directory / "progress.json")
            timeout = SUITE_TIMEOUT_SECONDS.get(label, 90) * options.timeout_scale
            started = time.monotonic()
            print(f"RUN: {label} ({suite_index + 1}/{len(checks)}, limit {timeout}s)", flush=True)
            try:
                result = run_validated_godot(ROOT, command, env=env, timeout=timeout)
            except subprocess.TimeoutExpired as error:
                def decoded(value: str | bytes | None) -> str:
                    return value.decode("utf-8", errors="replace") if isinstance(value, bytes) else (value or "")
                output = decoded(error.stdout) + "\n" + decoded(error.stderr)
                message = f"{label} timed out after {timeout:g} seconds:\n{output.strip()[-6000:]}"
            except (ValueError, OSError, subprocess.SubprocessError) as error:
                output = message = f"{label} could not run: {error}"
            else:
                output = (result.stdout or "") + "\n" + (result.stderr or "")
                message = result_error(label, result, env["SNAPLAND_SAVE_PATH"])
            report.record(suite_index, label, output, time.monotonic() - started, message)
            if message:
                if label == "clean project import" or not options.keep_going:
                    report.write_summary(title)
                    return fail(message)
                fail(message)
                failures.append(label)
                continue
            print(f"PASS: {label} ({time.monotonic() - started:.2f}s)", flush=True)
        report.write_summary(title)
    if failures:
        return fail(f"{len(failures)} of {len(checks)} runtime checks failed: {failures!r}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
