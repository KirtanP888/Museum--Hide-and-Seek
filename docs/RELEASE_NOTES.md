# Release notes: the shop update

The release targets Night at the Museum (universe 10784536876, place 92148171243348).

## For players
- The gift shop is redesigned, with rarities, bundles and featured pieces.
- New cosmetics: outfits, flashlights, ghost flair, lobby hats, trails and emotes.
- Cosmetic chests for Gems, with the chance of every item shown before you pay. A duplicate pays Gems back.
- A Role Guarantee pass picks your side, without overruling another player three rounds running.
- Saved items, Gems and purchases from before are kept.

## Verified catalogue

| Offer | Type | Roblox ID | Base price in Robux |
|---|---|---|---|
| VIP | Pass | 2120366088 | 199 |
| 2x Gems | Pass | 2123632299 | 249 |
| Role Guarantee | Pass | 2120647877 | 349 |
| Pile of Gems | Developer product | 3746002213 | 49 |
| Bag of Gems | Developer product | 3746002322 | 129 |
| Chest of Gems | Developer product | 3746002415 | 299 |
| Night Shift | Developer product | 3746002466 | 199 |
| Curator's Crown | Developer product | 3746002490 | 149 |
| Royal Chest | Developer product | 3746002518 | 99 |
| Starlight Trail | Developer product | 3746423164 | 249 |
| Imperial Jade | Developer product | 3746423299 | 349 |

All nine were created off sale, and the prices and IDs were read back from Roblox. Check T141 for activation and publication status.

The server checks paid chest eligibility before recording a new receipt. It acknowledges an already fulfilled receipt without rolling again. Run `lune run tests/receipts` for the simulated purchase and retry checks. Real payment testing still requires the owner's test plan and a separate spending decision.

## Achievement badges

Created at zero cost in universe 10784536876. Local test players skip live awards.

- FirstWin · 1869648991145871
- FirstHeist · 2206975323588446
- FirstCatch · 2083468617792624
- TenWins · 1906624266672853
