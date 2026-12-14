# Telemetry review checklist

Source: `src/server/Analytics.luau`. Events go to Roblox AnalyticsService and are read in the Creator Hub, not in this repo.
Events are sent only from the published game, never from Studio, so a Studio playtest will not show here.
Rounds and catches are sent only when a human guard is in the round (practice rounds are skipped).

## Events sent

| Event | Sent by | Value | Fields |
| --- | --- | --- | --- |
| `RoundEnded` | `Analytics.Round` | round length in seconds | Winner (Thieves or Guards), Ending (Quota, AllCaught, TimeUp or GuardsLeft), Map |
| `RoundSize` | `Analytics.Round` | number of players | Guards count, Breach |
| `RoundMoney` | `Analytics.Round` | percent of the quota that got out | Players count, Map |
| `ThiefCaught` | `Analytics.Catch` | seconds since the museum opened | Room, Blend (blend mode or None) |
| economy events | `Analytics.Coins` | Coins gained (Source) or spent (Sink) | balance afterwards, kind, sku |

## After each playtest (about 10 minutes)

1. Note the build and the date.
2. Open the Creator Hub, Analytics, and set the range to the playtest.
3. Round length: look at the median `RoundEnded` value. Heavy skew to TimeUp means the round is too long for thieves.
4. Win rate by Winner: a split far from even on a fixed map and player count is a balance question.
5. Ending mix: a high GuardsLeft share points at the exit or guard count (see T7 and T98).
6. Catches by Room and Blend: a room with many catches is a hot spot for guards; no catches in a room is a dead spot.
7. Money: median `RoundMoney` against the quota. Near 0 or near 100 means the quota is tuned wrong.
8. Write the findings in the playtest's notes, with the numbers, not only a verdict.

## Last 20 rounds view

This needs real playtest data from the Creator Hub, so it is not filled yet. When it is, paste one row per round here:
date, length, winner, ending, map, players, guards, money percent.
