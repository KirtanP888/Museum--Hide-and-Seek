# Museum Heist playtest · Studio place version 68

Cbas Chat ran a local server with two simulated players on December 12, 2026 (Eastern). After the guard disconnected, the remaining client played a solo round. All five rounds returned to the lobby. The test ended in Edit mode. No sync, rebuild or publish was made.

## Match results

| Scenario | Evidence | Outcome |
| --- | --- | --- |
| Standard, helicopter entry | The thief extracted a $300 decoration and matched a statue. A pillar blocked the flashlight until the guard walked around it. | Guard win at 3:40. The summary credited one catch and one extraction. The guard received 35 coins and the thief 25. |
| Standard, wall breach | Roles swapped. Two votes skipped the intro. Two $1,500 Blue Diamonds reached the exit. Getaway appeared while carrying the second. | Thief win at 2:34 with $3,000 of $3,000. The thief received 60 coins and the guard 10. |
| Thunderstorm | The lobby vote selected the storm. The server recorded 12 lightning pulses. The thief used wall blend and extracted $200. | Time expired at 5:00. The guards won. The storm cleared after the round. |
| Guard disconnect | The only guard left through Studio's test controls during a live heist. | The game declared a thief win and returned the remaining client to the lobby. |
| Solo practice | Quick Hands reduced the steal prompt to 0.75 seconds. The thief took a Painted Mask. For the catch check, I positioned the test character seven studs in front of the bot on clear ground. | One bot catch, no round payout. The bot and its light disappeared and the player returned to the lobby. |

## What worked

- The guard sprinted at a peak of 25.6 studs per second. Handle drift relative to the root stayed under 0.00002 studs over 89 moving samples. All 15 tool parts and five cone segments were hidden on the thief's client. The light stayed on. Switching to the tablet restored the guard's shadows and returning to the torch restored aim.
- The practice guard's handle drift stayed under 0.00002 studs over 304 moving samples at matching beam pitches. All 15 parts were hidden from the thief and visible on entering spectator mode.
- Tablet feeds, the alarm, map pinning and a sensor alert worked. A third sensor replaced the oldest. No sensors remained after the round. All three guard tool image IDs returned a successful asset fetch.
- A short beam sweep left the decoy intact. After switching to the tablet and back, a fresh continuous beam broke it in about two seconds. The smoke perk produced a cloud and consumed the tool.

## Findings and limits

- [T69 and PR #56](https://github.com/KirtanP888/Museum--Hide-and-Seek/pull/56) address a guard seeing a Grab prompt for a decoration the server refused to award. I ran the changed prompt filter in the temporary clients. The guard saw no Grab action at six studs. After becoming a thief on the same client, the prompt returned to eight studs and the player collected that exact decoration. The lobby Quick Hands prompt worked too. Repeat after the full change syncs.
- Studio reported an asset type mismatch for audio asset 203785492 (Pop Close Sound) in Edit mode and on the test clients. No direct reference surfaced in the scripts or common content properties checked. No script error or stack trace appeared in the captured game logs.
- T48 still needs a visual check of the actual hotbar images and a skin change. T50 needs four players to produce two guards for a live beam handoff. These runs used desktop Studio controls, pathfinding and camera positioning. They do not cover a physical phone or controller, live-server persistence or purchases.
