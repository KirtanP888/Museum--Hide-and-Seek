# DEBUG

Known problems and how to check for them. Agents: read this before you connect Rojo to the shared place, and add a
section when you find a new problem. Newest first.

## 2026-12-11: Dog-Ball scripts were synced into the museum place

**What happened.** The Rojo project of another game (`~/Dog-Ball`, a dog park game) was synced into this place
(`92148171243348`). 77 scripts landed in three folders, and Studio showed the DataModel as "DogBall":

| Folder | Scripts |
|---|---|
| `ServerScriptService.Server` | 41 (`Fetch`, `DogPack`, `Derby*`, `Park*`, `Island*`, `PlayerStore`, ...) |
| `ReplicatedStorage.Shared` | 14 (`FetchConfig`, `DogLook`, `ParkBuild`, ...) |
| `StarterPlayer.StarterPlayerScripts.Client` | 22 (`Fetch`, `Derby`, `FetchHud`, `IslandBook`, ...) |

The real `Script`/`LocalScript` ones ran during museum rounds.

**Why.** The museum's Rojo plugin remembers the last host and port it used, and Dog-Ball's `rojo serve` uses the
default port `34872`. Dog-Ball's project also has no `$ignoreUnknownInstances` and no `servePlaceIds`, so it connects to
any place. The museum projects use `34875` (`default.project.json`) and `34876` (`studio.project.json`).

**How to check the place is clean** (Studio command bar, or `execute_luau` in Edit mode):

```lua
local dog = 0
for _, d in game:GetDescendants() do
	if d:IsA("LuaSourceContainer") and (d.Name:find("Fetch") or d.Name:find("Park") or d.Name:find("Derby") or d.Name:find("Dog") or d.Name:find("Island")) then dog += 1 end
end
print(dog, game.Name, game.ServerScriptService:FindFirstChild("Server"), game.ReplicatedStorage:FindFirstChild("Shared"))
```

Expect `0`, a name that is not "DogBall", and `nil nil`. Museum scripts live directly in `ServerScriptService`,
`ReplicatedStorage` and `StarterPlayerScripts`; there are no `Server`, `Shared` or `Client` folders.

**How it was fixed.** The three folders were deleted from the place (place version 55 has them gone), the Dog-Ball Rojo
server was stopped, the Rojo plugin was reinstalled (`rojo plugin install`), and the plugin was pointed at port `34876`.
Dog-Ball's own copy in `~/Dog-Ball/src` was not touched.

**Checked and not Dog-Ball's:** workspace streaming (64 / 1024 are Roblox defaults; Dog-Ball sets 128 / 900) and
`Lighting.LightingStyle = Realistic` (`studio/museum/Build.luau` sets it).

**Before you connect Rojo to this place**
1. Look at the port in the plugin: it must be `34876` (or `34875` for `default.project.json`), never `34872`.
2. Check `projectName` of the server: `curl -s localhost:34876/api/rojo | strings` should say `MuseumHeist`.
3. Read the sync preview before pressing Accept. It lists what will be overwritten. If it would overwrite scripts that
   are newer in the place than in your branch (for example `RoundManager` or `MuseumSetup` from someone else's task),
   press Abort and sync from a branch that has them.
4. Do not press Connect on a prompt that says it synced `DogBall`; press Forget.

**Still open.** Another Claude session in `~/Dog-Ball` restarts `rojo serve` on `34872` whenever it is stopped. Give
Dog-Ball its own port (for example `"servePort": 34900` in its `default.project.json`) so the plugin's remembered default
can never point at it. That project is not part of this repo, so ask the owner.

## 2026-12-11: place synced to `main` (a4d8355)

After the cleanup the place was synced from `origin/main`. Only `MuseumSetup` and `RoundManager` differed. `main` has no
T1, T2, T3 or T5 code yet (only their claims in `TASKS.md`), so those two scripts in the place went back to the
`main` versions. `BreachService`, `IntroCutscene` and `BreachLayout` (T3 work in progress) are still in the place but
nothing calls them. Place version 55 is the restore point from just before this sync.
