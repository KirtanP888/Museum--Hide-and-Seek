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

## T187: products the owner must create on the Creator Dashboard

Developer products (Monetization, Developer Products). Create them off sale first, paste each id into the matching `ProductId = 0` in `src/shared/CosmeticCatalogue.luau` (the shop shows "Soon" until then), then put them on sale. Prices are proposals.

| Name | Id goes in | Price (Robux) | Description to show the buyer |
|---|---|---|---|
| Mountain of Gems | `CoinPacks`, key `Huge` | 699 | 10,000 Gems for the lobby shop. Cosmetics only. |
| Vault of Gems | `CoinPacks`, key `Vault` | 1499 | 25,000 Gems for the lobby shop, the best value. Cosmetics only. |
| Rookie Thief | `Bundles`, id `RookiePack` | 199 | 3,000 Gems plus Stargazer's Hat, Blood Moon torch and Muscle Flex emote. One-time starter set. |
| Torch Collection | `Bundles`, id `TorchSet` | 349 | Blood Moon, Cryo Beam and Supernova flashlight skins. Looks only. |
| Legend Showcase | `Bundles`, id `LegendSet` | 799 | Crown of Cinders hat, Ghostfire and Gold Rush trails, with lobby effects. Looks only. |
| New Year | `Bundles`, id `NewYearBundle` | 599 | Midnight Countdown Crown and Confetti Burst trail. Only until 1 January 2027. |

Gems per Robux: Pile 10.2, Bag 11.6, Chest 13.4, Mountain 14.3, Vault 16.7. Nothing here changes how a round is won; every set is fixed contents, with no random item, so no odds are needed. The Royal chest keeps its odds in the shop.
