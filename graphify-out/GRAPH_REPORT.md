# Graph Report - Museum--Hide-and-Seek  (2026-12-11)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 1071 nodes · 2890 edges · 60 communities (45 shown, 15 thin omitted)
- Extraction: 70% EXTRACTED · 30% INFERRED · 0% AMBIGUOUS · INFERRED: 870 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `0a9e3145`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Community 0
- Community 1
- Community 2
- Community 3
- Community 4
- Community 5
- Community 6
- Community 7
- Community 8
- Community 9
- Community 10
- Community 11
- Community 12
- Community 13
- Community 14
- Community 15
- Community 16
- Community 17
- Community 18
- Community 19
- Community 20
- Community 21
- Community 22
- Community 23
- Community 24
- Community 25
- Community 26
- Community 27
- Community 28
- Community 29
- Community 30
- Community 31
- Community 32
- Community 33
- Community 34
- Community 35
- Community 36
- Community 37
- Community 38
- Community 39
- Community 40
- Community 41
- Community 42
- Community 43
- Community 44
- Community 45
- Community 46

## God Nodes (most connected - your core abstractions)
1. `Builder` - 111 edges
2. `Kit` - 110 edges
3. `polar()` - 63 edges
4. `piece()` - 45 edges
5. `finish()` - 30 edges
6. `figure()` - 23 edges
7. `longship()` - 23 edges
8. `lunar()` - 21 edges
9. `biplane()` - 21 edges
10. `room()` - 20 edges

## Surprising Connections (you probably didn't know these)
- `Build.Museum()` --calls--> `MuseumPlan.GetCenter()`  [INFERRED]
  studio/museum/Build.luau → src/shared/MuseumPlan.luau
- `anchored()` --calls--> `Ui.create()`  [INFERRED]
  src/gui/ThiefHud/HudController.client.luau → src/shared/Ui.luau
- `label()` --calls--> `Ui.create()`  [INFERRED]
  src/gui/BlendScore/BlendScore.client.luau → src/shared/Ui.luau
- `text()` --calls--> `Ui.create()`  [INFERRED]
  src/client/SpectateClient.client.luau → src/shared/Ui.luau
- `build()` --indirect_call--> `athlete()`  [INFERRED]
  blender/exhibits.py → blender/rooms.py

## Import Cycles
- None detected.

## Communities (60 total, 15 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.06
Nodes (82): amphora(), anubis(), astronaut(), automaton(), barrels(), biplane(), bishop(), bonsai() (+74 more)

### Community 1 - "Community 1"
Cohesion: 0.06
Nodes (47): inGame(), insideMuseum(), onPing(), assemble(), Assets.LoadExhibit(), Assets.LoadKit(), collide(), getManifest() (+39 more)

### Community 2 - "Community 2"
Cohesion: 0.05
Nodes (40): helicopterScene(), addSign(), BreachService.Play(), BreachService.Prepare(), buildDoor(), buildHole(), buildRopes(), canSee() (+32 more)

### Community 3 - "Community 3"
Cohesion: 0.11
Nodes (48): paint(), alpine(), land(), camera(), canyon(), land(), eruption(), land() (+40 more)

### Community 4 - "Community 4"
Cohesion: 0.08
Nodes (24): arc_profile(), atrium_balcony(), atrium_drum(), atrium_entablature(), atrium_floor(), atrium_landing(), atrium_rail(), atrium_rail_gap() (+16 more)

### Community 5 - "Community 5"
Cohesion: 0.17
Nodes (17): coffer(), column_iron(), column_timber(), build(), engine(), clockwork(), lunar(), pharaoh() (+9 more)

### Community 6 - "Community 6"
Cohesion: 0.08
Nodes (28): getCards(), getKey(), getPoseKey(), key(), toggle(), markThieves(), onTrigger(), clear() (+20 more)

### Community 7 - "Community 7"
Cohesion: 0.10
Nodes (20): north_ceiling(), ring_slab(), ring_walk(), stage(), airfoil(), barrel(), coral(), diving_suit() (+12 more)

### Community 8 - "Community 8"
Cohesion: 0.09
Nodes (25): armour(), armour_halberd(), armour_sword(), bench_gallery(), bench_gilt(), cafe_table(), chair(), chandelier() (+17 more)

### Community 9 - "Community 9"
Cohesion: 0.09
Nodes (18): arch_head(), build(), arch_trim(), build(), baseboard(), column_doric(), cornice(), glass_vault() (+10 more)

### Community 10 - "Community 10"
Cohesion: 0.12
Nodes (15): lerp_list(), split(), tri_count(), athlete(), base(), body(), limb(), muse() (+7 more)

### Community 11 - "Community 11"
Cohesion: 0.12
Nodes (14): clear(), export(), main(), export(), fresh_scene(), main(), catalogue(), clear() (+6 more)

### Community 12 - "Community 12"
Cohesion: 0.14
Nodes (15): add(), build(), finish(), fuse(), classical(), mammoth(), maritime(), paleontology() (+7 more)

### Community 13 - "Community 13"
Cohesion: 0.16
Nodes (16): box_cutter(), cell_block(), close(), corner(), cornice(), edge_frames(), hallway(), marble_floor() (+8 more)

### Community 14 - "Community 14"
Cohesion: 0.16
Nodes (24): action(), addPage(), button(), clearPlan(), drawPlan(), drawThumbnail(), feedTag(), fillAroundWindow() (+16 more)

### Community 15 - "Community 15"
Cohesion: 0.14
Nodes (13): build(), colliders(), doorway(), floors(), main(), railing_runs(), railings(), roof() (+5 more)

### Community 16 - "Community 16"
Cohesion: 0.16
Nodes (9): antique_map(), main(), noise(), strokes(), varnish(), bookcase(), case_table(), fig() (+1 more)

### Community 17 - "Community 17"
Cohesion: 0.12
Nodes (16): absOutput, args, bgColor, embed, fs, generateHTML(), glbPath, htmlPath (+8 more)

### Community 18 - "Community 18"
Cohesion: 0.12
Nodes (15): args, defaultHdris, fs, hdriPresets, net, output, path, port (+7 more)

### Community 19 - "Community 19"
Cohesion: 0.12
Nodes (15): args, fs, net, objectName, output, path, port, presetName (+7 more)

### Community 20 - "Community 20"
Cohesion: 0.12
Nodes (13): absPath, args, coatWeight, filePath, net, noClean, path, port (+5 more)

### Community 21 - "Community 21"
Cohesion: 0.12
Nodes (10): astronaut(), automaton(), bone(), field_crate(), gear(), jackal(), moon_height(), papyrus_column() (+2 more)

### Community 22 - "Community 22"
Cohesion: 0.21
Nodes (11): getNearestFeed(), addBox(), CameraSabotage.Start(), countDark(), cut(), isDark(), resetAll(), restore() (+3 more)

### Community 23 - "Community 23"
Cohesion: 0.18
Nodes (7): create_materials(), _evaluated(), generate_textures(), _material(), _op_art(), _read_image(), _save_image()

### Community 24 - "Community 24"
Cohesion: 0.14
Nodes (12): args, ground, hdri, net, pedestalTexture, port, presetName, presets (+4 more)

### Community 25 - "Community 25"
Cohesion: 0.15
Nodes (11): args, ground, groundSize, hdri, net, port, resolution, rotation (+3 more)

### Community 26 - "Community 26"
Cohesion: 0.15
Nodes (10): args, net, objectName, port, resolution, run(), scale, search (+2 more)

### Community 27 - "Community 27"
Cohesion: 0.17
Nodes (3): atrium_oculus(), atrium_platform(), pilaster()

### Community 28 - "Community 28"
Cohesion: 0.15
Nodes (9): banner(), bed(), broad_leaf(), globe(), modern_hoops(), modern_knot(), modern_mobile(), modern_stack() (+1 more)

### Community 29 - "Community 29"
Cohesion: 0.15
Nodes (12): runs-on, steps, jobs, check, name, on, pull_request, push (+4 more)

### Community 30 - "Community 30"
Cohesion: 0.21
Nodes (10): add2(), barrel_vault(), point(), shell(), ellipse(), build(), outline(), kit_mid() (+2 more)

### Community 31 - "Community 31"
Cohesion: 0.22
Nodes (6): geode(), shell(), volcano(), profile(), skin(), surface()

### Community 32 - "Community 32"
Cohesion: 0.24
Nodes (7): addCharacter(), anchored(), updateLift(), updatePose(), updateStamina(), watchTools(), Ui.setArc()

### Community 33 - "Community 33"
Cohesion: 0.40
Nodes (9): addExit(), addPrompt(), addStand(), ArtifactService.Drop(), ArtifactService.Start(), carry(), forEachTagged(), release() (+1 more)

### Community 35 - "Community 35"
Cohesion: 0.28
Nodes (4): setZoomRange(), update(), addCharacter(), addPlayer()

### Community 36 - "Community 36"
Cohesion: 0.36
Nodes (7): between(), makePart(), onBreach(), play(), shake(), smooth(), wallBlastScene()

### Community 37 - "Community 37"
Cohesion: 0.31
Nodes (4): createMarker(), isHome(), refresh(), wanted()

### Community 38 - "Community 38"
Cohesion: 0.44
Nodes (7): merchandise(), part(), station(), surface(), text(), torch(), voteCard()

### Community 39 - "Community 39"
Cohesion: 0.29
Nodes (4): case(), fill(), frame(), relic()

### Community 40 - "Community 40"
Cohesion: 0.52
Nodes (6): pointedPanel(), fraction(), Ui.create(), Ui.fit(), Ui.line(), Ui.path()

### Community 41 - "Community 41"
Cohesion: 0.47
Nodes (4): atrium_dome(), frame(), patch(), dome_point()

### Community 42 - "Community 42"
Cohesion: 0.53
Nodes (4): addBay(), getExhibit(), getShown(), writeSigns()

### Community 43 - "Community 43"
Cohesion: 0.50
Nodes (4): atrium_stair(), build(), at(), turn()

### Community 44 - "Community 44"
Cohesion: 0.40
Nodes (3): fern(), frond(), palm()

### Community 45 - "Community 45"
Cohesion: 0.60
Nodes (4): switch(), switchBack(), switchForward(), text()

## Knowledge Gaps
- **15 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Kit` connect `Community 9` to `Community 3`, `Community 4`, `Community 5`, `Community 7`, `Community 8`, `Community 41`, `Community 10`, `Community 43`, `Community 11`, `Community 21`, `Community 27`, `Community 30`, `Community 31`?**
  _High betweenness centrality (0.051) - this node is a cross-community bridge._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.06486486486486487 - nodes in this community are weakly interconnected._
- **Why does `polar()` connect `Community 7` to `Community 4`, `Community 5`, `Community 39`, `Community 8`, `Community 41`, `Community 9`, `Community 43`, `Community 44`, `Community 10`, `Community 46`, `Community 16`, `Community 21`, `Community 27`, `Community 28`, `Community 31`?**
  _High betweenness centrality (0.028) - this node is a cross-community bridge._
- **Should `Community 1` be split into smaller, more focused modules?**
  _Cohesion score 0.06286748077792854 - nodes in this community are weakly interconnected._
- **Why does `Builder` connect `Community 0` to `Community 23`, `Community 12`, `Community 13`, `Community 15`?**
  _High betweenness centrality (0.019) - this node is a cross-community bridge._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.051923076923076926 - nodes in this community are weakly interconnected._
- **Should `Community 3` be split into smaller, more focused modules?**
  _Cohesion score 0.10999471179270227 - nodes in this community are weakly interconnected._