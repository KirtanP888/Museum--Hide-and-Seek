# Contracts

The registry of everything one script sets or fires and another reads. Update it **in the same commit** as the change
(see `.agents/skills/shared-contract-sync/SKILL.md`). Last generated from the code on 2026-12-13; "Arguments" below were read from the
handlers. Where a row says *not recorded*, nobody has written it down yet: check the code and fill it in when you touch it.

## 1. Remotes (`src/shared/<Name>.model.json`, made by Rojo in `ReplicatedStorage`)

| Remote | Class | Direction and arguments | Server side | Client side |
|---|---|---|---|---|
| `CatchNotice` | RemoteEvent | server to every player (isGuard: boolean? — true for the catching guard, false for the caught thief, nil for everyone else; guardName: string or "a guard"; thiefName: string), display names only | `server/RoundManager.luau` | `client/CatchNotice.client.luau` |
| `Accuse` | RemoteEvent | client fires no args (guard, `InGame`, 1 s between tries); server replies on miss/error `FireClient(player, text: string)` | `server/AccuseService.luau` | `client/AccuseClient.client.luau`, `client/HelpClient.client.luau` |
| `BlendMotion` | UnreliableRemoteEvent | client to server: `pixels: number` (camera motion; server ignores non-numbers, caps at `MAX_MOTION`) | `shared/ThiefController.luau` | same file |
| `BuyCosmetic` | RemoteFunction | client invokes `(id: string)`; returns `(ok: boolean, message: string)` | `server/MonetizationService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `BuyBundle` | RemoteFunction | client invokes `(id: string)` (a bundle id); returns `(ok: boolean, message: string)`; Gem price only | `server/MonetizationService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `OpenChest` | RemoteFunction | client invokes `(id: string)` (a chest id); returns `(ok: boolean, message: string, result: {ItemId, Duplicate: boolean, Gems: number}?)` | `server/MonetizationService.luau`, `server/ChestService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `ChestResult` | RemoteEvent | server to client after a Robux chest: `(chestId: string, result: {ItemId, Duplicate, Gems})` | `server/MonetizationService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `SetGuarantee` | RemoteEvent | client to server: `"Guard"`, `"Thief"` or `"Off"`; ignored without the pass or outside the lobby | `server/LobbyService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `PlayEmote` | RemoteEvent | client fires no args; plays the equipped emote, lobby only | `server/LobbyCosmetics.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `ClaimQuest` | RemoteFunction | client invokes `(id: string)` (a quest id); returns `(ok: boolean, message: string)`; the server checks it is finished, unclaimed and the player is in the lobby; the id may also be a weekly quest id (T175: `W_Rounds`, `W_Wins`, `W_Steal`, `W_Catch`, `W_Blend`, `W_Days`, `W_Marathon`), which is saved before it pays Gems, a chest (fires `ChestResult`) or a cosmetic | `server/ChallengeService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `DailyClaim` | RemoteFunction | client invokes `()` (the argument is ignored); returns `(ok: boolean, message: string)`; the server checks the player is in the lobby with loaded data and has not claimed today (UTC), saves the claim first (a failed save pays nothing), then pays; a chest day also fires `ChestResult` | `server/DailyRewardService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `EquipCosmetic` | RemoteFunction | client invokes `(id: string)`; returns `(ok: boolean, message: string)` | `server/MonetizationService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `FlashlightAim` | RemoteEvent | client to server: `pitch: number` | `server/FlashlightService.luau` | `client/FlashlightAim.client.luau` |
| `GhostMischief` | RemoteEvent | client to server: `position: Vector3`; server to all: `(position: Vector3, tint: Color3)` | `server/GhostService.luau` | `client/GhostMarkerClient.client.luau`, `client/SpectateClient.client.luau` |
| `GhostPing` | RemoteEvent | client to server: `position: Vector3`; server to thieves: `(position: Vector3)` | `server/GhostService.luau` | `client/GhostMarkerClient.client.luau`, `client/SpectateClient.client.luau` |
| `GuardPower` | RemoteEvent | client fires no args (guard, `InGame`, flashlight held); server to one Fast Alarm guard: `(marked: {Model}, seconds: number)` | `server/GuardPowers.luau` | `client/GuardPowerClient.client.luau` |
| `IntroSkipVote` | RemoteEvent | client fires no args | `server/BreachService.luau` | `client/IntroCutscene.client.luau` |
| `AfkNotice` | RemoteEvent | server fires `FireClient(player, text: string)` (idle warning, outside a round) | `server/AfkService.luau` | `client/AfkNotice.client.luau` |
| `ReferralNotice` | RemoteEvent | server fires `FireClient(player, text: string)` once when an invite pays (to the inviter and to the invited player) | `server/ReferralService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `TutorialDone` | RemoteEvent | client fires no args once its tutorial is skipped or finished; the server only marks that player's own save | `server/PlayerDataService.luau` | `client/Tutorial.client.luau` |
| `SetSetting` | RemoteEvent | client to server: `(name: string, on: boolean)`, `name` from `Keys.SETTINGS`; anything else is ignored; it only changes the sender's own save | `server/PlayerDataService.luau` | `client/HelpClient.client.luau` |
| `NoisePing` | RemoteEvent | server to client: `(position: Vector3, isThief: boolean, tag: string?)` (`tag` names a motion sensor) | `shared/ThiefController.luau` (fires) | `client/NoisePing.client.luau`, `client/Minimap.client.luau`, `gui/GuardTablet/CameraController.client.luau` |
| `Watch` | RemoteEvent | client to server: `userId: number` of a player in the round to watch, or `nil` to stop (a lobby player with no team, during `InGame`; adds a replication focus and sets `Watching`) | `server/RoundManager.luau` | `client/SpectateClient.client.luau` |
| `OpenShop` | RemoteEvent | server to client, no args | `server/MonetizationService.luau` | `gui/LobbyShop/LobbyShop.client.luau` |
| `ThiefAction` | RemoteEvent | client to server: action string `"Taunt"`, `"NextPose"`, `"SprintStart"`, `"SprintStop"`, `"Camouflage"`, `"TurnLeft"`, `"TurnRight"` (`"Camouflage"` starts a blend in `InGame` only) | `shared/ThiefController.luau` | same file |
| `ThiefPing` | RemoteEvent | server to client: `(positions: {Vector3}?, duration: number)`; thieves get `nil`, guards get the list | `server/PingService.luau` | `client/Minimap.client.luau` |
| `TriggerAlarm` | RemoteEvent | client fires no args; guard holding the tablet, `InGame` only; the server decides cooldown (`AlarmReadyAt`) | `server/AlarmService.luau` | `gui/GuardTablet/CameraController.client.luau` |

## 2. Input contexts (`src/shared/*Input.model.json`, `MapInput`)

`AccuseInput`, `HelpInput`, `MapInput`, `MovementInput`, `PowerInput`, `SpectateInput`, `TabletInput`, `TauntInput`, `ThiefInput` are `InputContext`s with one
`InputAction` per action, each with a `Keyboard` and a `Gamepad` `InputBinding`. Touch has no binding; `Keys.TOUCH` in `src/shared/Keys.luau`
gives each action's on-screen button text, and `Keys.Get(contextName, actionName)` reads the binding for the device in use. A new action needs a
`Keys.TOUCH` entry.

## 3. Attributes

Set with `SetAttribute` (the server owns them unless the file column is under `client/` or `gui/`). The "Set on" column is the instance:
`workspace`, `player`, `character`, or a named object. Meanings and units are in the header comment of the file named.

| Attribute | Set on | Written in |
|---|---|---|
| `Accusations` | guard, player | `server/AccuseService.luau` |
| `AlarmEndsAt` | workspace | `server/AlarmService.luau` |
| `AlarmReadyAt` | workspace | `server/AlarmService.luau` |
| `BlendAligned` | player | `shared/ThiefController.luau` |
| `BlendCap` | player | `shared/ThiefController.luau` |
| `BlendFacing` | player | `shared/ThiefController.luau` |
| `BlendLocked` | player | `shared/ThiefController.luau` |
| `BlendMessage` | player | `server/DecoyService.luau`, `shared/ThiefController.luau` |
| `BlendMode` | player | `shared/ThiefController.luau` |
| `BlendPoseMatch` | player | `shared/ThiefController.luau` |
| `BlendScore` | player | `shared/ThiefController.luau` |
| `BreachCFrame` | workspace | `server/BreachService.luau` |
| `BreachStartsAt` | workspace | `server/BreachService.luau` |
| `BreachType` | workspace | `server/BreachService.luau` |
| `CarryValue` | player | `server/ArtifactService.luau` |
| `CarryWeight` | player | `server/ArtifactService.luau` |
| `Carrying` | player | `server/ArtifactService.luau` |
| `Number` | motion sensor part | `server/MotionSensors.luau` |
| `Owner` | decoy (thief's UserId) | `server/DecoyService.luau` |
| `PowerEndsAt` | guard, player (server time) | `server/GuardPowers.luau` |
| `PowerReadyAt` | guard, player (server time) | `server/GuardPowers.luau` |
| `Quests` | player | `server/ChallengeService.luau` (JSON of `Challenges.View`: `{starter, step, daily, weekly, weekEnds, ready}`; `weekly` rows add `rewardText`, `weekEnds` is the next Monday 00:00 UTC in Unix seconds; name in `Keys.Quest.Attribute`) |
| `DailyReward` | player | `server/DailyRewardService.luau` (JSON of `DailyRewards.View`: `{ready, step, done}`) |
| `Coins` | player | `server/PlayerDataService.luau` |
| `ChestsAllowed` | player (`false` where paid random items are restricted or the check failed) | `server/MonetizationService.luau` |
| `HasRoleGuarantee` | player | `server/MonetizationService.luau` (with `HasVIP`, `Has2xCoins`) |
| `GuaranteeChoice` | player (`"Guard"`, `"Thief"`, `"Off"`; not saved) | `server/LobbyService.luau` |
| `Emote` | character (the emote playing, cleared after 2.5 s; read by `client/EmoteClient.client.luau`) | `server/LobbyCosmetics.luau` |
| `DataReady` | player | `server/PlayerDataService.luau` |
| `TutorialSeen` | player (`true` once the tutorial is done; also set locally by `client/Tutorial.client.luau`) | `server/PlayerDataService.luau` |
| `ReplayTutorial` | localPlayer (client only; a new value replays the tutorial) | `client/HelpClient.client.luau` |
| `ReducedMotion`, `LargeText`, `SoundOff`, `MusicOff` | player (`true` or nil; names in `Keys.SETTINGS`) | `server/PlayerDataService.luau` |
| `DisabledUntil` | camera | `server/CameraSabotage.luau` |
| `EquippedFlair` | player | `server/PlayerDataService.luau` |
| `EquippedFlashlight` | player | `server/PlayerDataService.luau` |
| `EquippedOutfit` | player | `server/PlayerDataService.luau` |
| `EquippedHat`, `EquippedTrail`, `EquippedEmote` | player | `server/PlayerDataService.luau` (worn in the lobby only, `server/LobbyCosmetics.luau`) |
| `Exhibit` | bay | `server/ExhibitService.luau` |
| `Feed` | box, camera | `server/CameraSabotage.luau`, `server/SecurityCameras.server.luau` |
| `FlashPulse` | workspace | `server/TensionEvents.luau` |
| `Getaway` | workspace | `server/TensionEvents.luau` |
| `GhostMischiefReadyAt` | player | `server/GhostService.luau` |
| `GhostPingReadyAt` | player | `server/GhostService.luau` |
| `GuardCloseness` | player, thief | `server/TensionEvents.luau` |
| `GuardsHeldUntil` | workspace (server time; set for 3 s at the start of a round with a human guard, else nil; guards stand still and cannot catch until then) | `server/RoundManager.luau`, read by `shared/ThiefController.luau`, `server/FlashlightService.luau`, `server/AccuseService.luau`, `server/GuardPowers.luau`, `client/HeadStartClient.client.luau` |
| `IntroPlaying` | player | `client/IntroCutscene.client.luau` |
| `IntroSkipNeeded` | workspace | `server/BreachService.luau` |
| `IntroSkipVotes` | workspace | `server/BreachService.luau` |
| `IntroSkipped` | workspace | `server/BreachService.luau` |
| `MinPlayers` | workspace | `server/RoundManager.luau` |
| `MoneyEscaped` | workspace | `server/ArtifactService.luau`, `server/MuseumSetup.luau` |
| `MoneyNeeded` | workspace | `server/MuseumSetup.luau` |
| `ForceSpecialRound` | workspace, optional boolean, Studio only | Set on the test server before setup. `server/MuseumSetup.luau` forces a special (true) or ordinary (false) round. Unset rolls once per round. Ignored outside Studio. |
| `SpecialLoot` | artifact stand, true only on the Midnight Crown | `server/MuseumSetup.luau` sets it before tagging. `server/ArtifactService.luau` handles loss. `client/Minimap.client.luau` suppresses the ordinary diamond. |
| `SpecialLootPosition` | workspace, optional Vector3 in studs | `server/RoundManager.luau` samples the crown every quarter second during play, including while carried. Cleared on loss, extraction or round end. Both teams read it in `client/Minimap.client.luau` and `client/RoundClient.client.luau`. |
| `OwnedCosmetics` | player | `server/PlayerDataService.luau` |
| `Plastered` | character, decoy | `server/DecoyService.luau`, `shared/ThiefController.luau` |
| `Pose` | character, decoy | `server/DecoyService.luau`, `server/LobbyService.luau`, `shared/ThiefController.luau` |
| `PowerCut` | light | `server/PowerCut.luau` |
| `ReadyAt` | CoinFlip and Distraction tool (server time) | `storage/CoinFlip/CoinThrow.server.luau`, `storage/Distraction/Throw.server.luau` |
| `Revealing` | localPlayer | `client/RevealClient.client.luau` |
| `Replaying` | localPlayer | `client/CatchReplay.client.luau` |
| `Room` | camera | `server/SecurityCameras.server.luau` |
| `RoundCoins` | player | `server/RoundManager.luau` |
| `WinStreak` | player (rounds won in a row this visit, 0 after a loss; T188, read by `gui/RoundSummary`) | `server/RoundManager.luau` |
| `BestRoundCoins` | player (the most Gems one round paid this visit; T188) | `server/RoundManager.luau` |
| `NewBest` | player (true when the last round beat `BestRoundCoins`; cleared when the next round starts; T188, read by `gui/RoundSummary`) | `server/RoundManager.luau` |
| `RoundEndsAt` | workspace | `server/RoundManager.luau` |
| `RoundMap` | workspace | `server/RoundManager.luau` |
| `RoundResult` | workspace | `server/RoundManager.luau` |
| `RoundReveal` | workspace | `server/RoundManager.luau` |
| `RoundReplay` | workspace (JSON: x, y, z, thief, by; the final catch) | `server/RoundManager.luau` |
| `RoundState` | workspace | `server/RoundManager.luau` |
| `RoundSummary` | workspace | `server/RoundManager.luau` |
| `SensorsPlaced` | guard, player | `server/MotionSensors.luau` |
| `ShopOpen` | player | `gui/LobbyShop/LobbyShop.client.luau` |
| `Spectating` | player, thief | `server/RoundManager.luau` |
| `Watching` | player (`true` while a lobby player watches a round; camera only, T192) | `server/RoundManager.luau` |
| `SpeedMultiplier` | guard | `server/TensionEvents.luau` |
| `Stamina` | player, 0–100, both roles (guards drain a little slower) | `shared/ThiefController.luau` |
| `StandardFigure` | character | `server/ThiefOutfit.luau` |
| `StormActive` | workspace | `server/TensionEvents.luau` |
| `SweepPulse` | workspace | `server/TensionEvents.luau` |
| `TabletOpen` | player | `gui/GuardTablet/CameraController.client.luau` |
| `TakenOver` | statue | `shared/ThiefController.luau` |
| `TakeoverMatch` | player | `shared/ThiefController.luau` |
| `Taunting` | character | `shared/ThiefController.luau` |
| `Thickness` | path | `shared/Ui.luau` |
| `ThiefDrainMultiplier` | workspace | `server/TensionEvents.luau` |
| `TimeRemaining` | workspace | `server/RoundManager.luau` |
| `Uses` | SmokeBomb, Decoy tool | `storage/SmokeBomb/Pop.server.luau`, `storage/Decoy/Place.server.luau` |
| `Value` | stand | `server/MuseumSetup.luau` |
| `Weight` | stand | `server/MuseumSetup.luau` |

Other readers are found with `Grep`. The saved-data attributes (`Coins`, `OwnedCosmetics`, `EquippedOutfit`, `EquippedFlashlight`, `EquippedFlair`, `EquippedHat`, `EquippedTrail`, `EquippedEmote`, `DataReady`)
mirror section 4 and are read by the shop and the round code.

CollectionService tag `DroppedLoot`: a part of a piece a caught thief left on the floor, added and removed by
`server/ArtifactService.luau`, read by `client/Minimap.client.luau` for its loot diamond (the Midnight Crown is not
tagged; it keeps its own marker).

CollectionService tag `SmokeCloud`: a smoke bomb's cloud (a ball), added by `storage/SmokeBomb/Pop.server.luau`, read by
`server/SmokeService.luau` and `client/SmokeClient.client.luau`. The `Accuse` remote also tells a guard why their flashlight
went out when it breaks a decoy (`server/FlashlightService.luau`).

## 4. Saved player data (`server/PlayerDataService.luau`)

DataStore `PlayerData_v1`, key `User_<UserId>`, one entry per player, saved with `UpdateAsync`. A failed load sets `DataReady = false` and nothing is ever saved for that player.
`Coins` is called Gems on screen (T89); the saved key and player attribute names stay `Coins`.

| Key | Type | Notes |
|---|---|---|
| `Coins` | number, whole, >= 0 | `sanitize` floors it and rejects NaN |
| `OwnedCosmetics` | `{[id: string]: true}` | ids must exist in `shared/CosmeticCatalogue.luau`, else dropped |
| `Equipped` | `{Outfit, Flashlight, Flair, Hat, Trail, Emote: string}` | defaults from `CosmeticCatalogue.Defaults` (a key missing in an old save gets its default); one id per category |
| `ProcessedReceipts` | `{string}` | newest 200 Robux receipt ids (idempotency) |
| `TutorialSeen` | boolean | missing in old saves, which reads as `false` |
| `Settings` | `{[name: string]: true}` | the names in `Keys.SETTINGS` that are on; missing in old saves, which reads as all off |
| `Referrals` | number, whole, 0 to `Referrals.MAX_REWARDED` (5) | invites that paid this player (T167); `sanitize` clamps it and a save keeps the higher of memory and the stored value, so another server's count is never lowered; missing in old saves, which reads as 0 |
| `Referred` | boolean | this account's own join through an invite was paid (it pays once); missing in old saves, which reads as `false` |
| `DailyDay` | string, UTC `YYYY-MM-DD` or `""` | the day of the last daily reward claim (T168); `sanitize` drops a malformed value to `""`; a save keeps the later of memory and the stored day, so another server's claim is never undone; missing in old saves, which reads as `""` (nothing claimed) |
| `DailyStreak` | number, whole, 0 to `DailyRewards.CYCLE` (7) | the ladder step that last claim paid (`shared/DailyRewards.luau`); travels with `DailyDay`; missing in old saves, which reads as 0 |
| `Record` | `Challenges.Record` = `{Wins, StarterQuestStep (1 to 4), StarterQuestProgress, DailyQuestDay (UTC "YYYY-MM-DD"), DailyQuests ({Id, Progress} x3), ClaimedDailyQuests, WeeklyQuestWeek (UTC date of the Monday, "" before the first), WeeklyProgress ({[weekly id]: number}), ClaimedWeeklyQuests ({[weekly id]: true}), WeeklyDays (UTC dates with a finished round this week, up to 7)}` | built by `shared/Challenges.luau` (`New`, `Sanitize`); T80 dropped the old `Day`, `Progress`, `Paid` (old saves load with the new defaults); T175 added the four `Weekly*` fields (old saves read as a new week with nothing done; the weekly fields reset when the Monday changes) |

Removing or retyping a key needs a migration in `sanitize`, and a new entry here.
