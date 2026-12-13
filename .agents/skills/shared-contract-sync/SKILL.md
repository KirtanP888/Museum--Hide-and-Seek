---
name: shared-contract-sync
description: Keep cross-file interfaces in sync. Use before committing any change to a Remote (src/shared/*.model.json), a Player/Workspace/Character attribute, an InputContext action, or a PlayerDataService saved key.
---

# Shared contract sync

Agents work in different files and must not guess each other's interfaces. A **contract** is anything one script sets or fires and
another reads. The registry is `docs/CONTRACTS.md`. If the registry is wrong, the next agent builds on a wrong guess.

## What counts as a contract change

- Add, rename, remove or change the class of a Remote: any `src/shared/*.model.json` with a `RemoteEvent`, `UnreliableRemoteEvent` or `RemoteFunction`. Changing what the arguments or the return value mean counts, even though no file changes.
- Add, rename or change the meaning, type or unit of an attribute set with `SetAttribute` (Player, Character, Workspace, a part).
- Add, rename or change an action in an `*Input.model.json` (`InputContext` / `InputAction`).
- Change a key in the `PlayerDataService` `Data` type, `newData`, `sanitize`, or the DataStore name (`PlayerData_v1`). A key removed or retyped needs a migration in `sanitize`; say so in the registry.

## Steps, before you commit

1. Grep for every reader and writer of the name (`Grep` the string). Change them all in the same commit, or say in the card's Notes who still has to.
2. Update `docs/CONTRACTS.md`: the row for that name (owner file, writer, readers, arguments or type, notes). Add a row for anything new.
3. Update `src/shared/Keys.luau` **if the change touches an input action's on-screen name**: it holds `Keys.TOUCH`, the touch-button text for each action, and reads bindings from the `*Input` contexts through `Keys.Get`. A new `InputAction` needs its `Keys.TOUCH` entry or the touch button shows the raw action name. `Keys.luau` is not a registry of Remotes or attributes; those live only in `docs/CONTRACTS.md`.
4. Put `Contract Changes:` in your `docs/HANDOFF.md` entry (see `multi-agent-handoff`) naming each row you changed.
5. Say `Studio Sync Needed: yes` if a `.model.json` changed: Remotes are made by Rojo, so a stale place has the old ones.

## Rules

- The server owns state. A client may fire a Remote but the server must check the arguments; record the check in the registry notes.
- Prefer attributes over new Remotes for state clients only read (see `docs/HANDOFF.md` section 6).
- Never reuse a name for a different meaning. Rename and update every reader.
- The pre-push hook cannot check the registry. A reviewer should see the diff touch `docs/CONTRACTS.md` whenever it touches one of the files above.
