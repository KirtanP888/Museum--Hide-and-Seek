# Shop overhaul: design (T117)

**Status: proposal.** Nothing here is built. Every number and rule below is a default for Kirtan to accept or change; the
four questions at the end need an answer before T118 starts.

## What exists today

- `shared/CosmeticCatalogue.luau`: 3 categories (Outfit, Flashlight, Flair), 3 free defaults, 11 items priced in Gems
  (the saved `Coins`), 3 of them VIP only. Two passes (VIP, 2x Gems) and three Gem packs, all with id `0` ("Soon").
- Gems a round (`RoundManager.COINS`): 10 for playing, 25 for winning, 20 for a thief still free, 15 per piece smuggled out,
  25 per catch, 10 per survived taunt (three a round). A typical round pays about 30 to 80. A round cycle is about 6.5 minutes.
- Thief outfits are **not** worn in rounds (every thief is the same grey figure, `ThiefOutfit`), so they are lobby wear.

## Categories

Keep Outfits, Flashlights and Ghost Flair. Add three that cannot change how a round is won:

| New category | Where it shows |
|---|---|
| Lobby hats | lobby only, removed when the round starts |
| Lobby trails | lobby only |
| Emotes | lobby, and the results page for the winners |

Later, if wanted: gadget skins (the item in the hand only, never the smoke or decoy itself, since their look is part of play).

## Rarities

| Rarity | Colour | Gem price | Duplicate pays | Existing items |
|---|---|---|---|---|
| Common | grey `#A8ADB7` | 200 to 250 | 50 | Ember Glow, Violet Haunt, Spectral Green, Midnight Streetwear |
| Uncommon | green `#5FBF6A` | 300 to 400 | 90 | Brass Vintage, UV Violet, Emerald Night-Vision, Phantom Tuxedo |
| Rare | blue `#4C9BE8` | 600 | 150 | Gold Dust |
| Epic | purple `#A66BE0` | 900 to 1000 | 250 | Royal Gold, Solar Gold |
| Legendary | gold `#E8B44C` | 2000 or Robux only | 500 | none yet |

**T186 additions (2026-12-15):** 13 pieces. Rare: Stargazer's Hat 650, Blood Moon torch 700, Muscle Flex 650. Epic: Heist Halo 1100 (gold glow), Prism Ribbon trail 1150 (rainbow), Cryo Beam torch 1050, Victory Spin 1050. Legendary: Crown of Cinders 2400 (flames), Ghostfire trail 2300 (sparks), Gold Rush trail 2400 (falling gold), Supernova torch 2500. Limited until 1 January 2027 UTC (direct offers, Gems): Midnight Countdown Crown 3000 (Legendary, confetti), Confetti Burst trail 1200 (Epic). Epic and Legendary hats and trails carry an `Effect` (lights and particles) that everyone in the lobby sees. The first nine and the two emotes drop from chests at the existing odds.

Existing prices do not change. The rarity is always written as a word, not shown by colour alone.

**Catalogue needed before chests open:** at least 4 items per rarity (about 20 new ones, Legendary included).

## Currencies, bundles, offers

- Most items: Gems only. Robux only ("exclusive"): the Royal chest, bundle-only items, and most Legendaries.
- A bundle is `{id, name, itemIds, robuxProductId, gemPrice?, startsAt?, endsAt?}`. You cannot buy it if you own everything
  in it. If you own part of it, you get the rest and each owned item pays its duplicate value in Gems.
- A limited offer is a bundle or item with `startsAt` and `endsAt` (UTC seconds). The **server** decides whether it is open
  (`os.time()`); the client only draws a countdown from `workspace:GetServerTimeNow()`. Offers last 3 to 7 days.

## Chests

| Chest | Price | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|---|
| Bronze | 300 Gems | 70% | 22% | 7% | 1% | 0% |
| Silver | 700 Gems | 35% | 35% | 22% | 7% | 1% |
| Gold | 1500 Gems | 0% | 35% | 40% | 20% | 5% |
| Royal | 99 Robux | 0% | 0% | 50% | 35% | 15% |

- Inside a rarity every item has the same chance. The odds screen lists every item with its percentage.
- **No pity rule in the first version**, so the odds shown are exactly the odds rolled.
- Duplicate: the Gem value in the rarity table. No shards.
- Exclusive items never come from a Gem chest.

**Roblox policy.** Gems can be bought with Robux, so **every** chest here is a paid random item, not only the Royal one.
Before showing or selling a chest, call `PolicyService:GetPolicyInfoForPlayerAsync` and, when
`ArePaidRandomItemsRestricted` is true (or the call fails), hide the chests and refuse them on the server; direct purchases
stay. Show every outcome's percentage before buying, and declare paid random items in the maturity questionnaire.
(<https://create.roblox.com/docs/production/monetization/paid-random-items>)

## Role Guarantee pass

A permanent pass. The holder sets **Guard**, **Thief** or **Off** in the lobby. Proposed rule:

1. A holder's choice is honoured whenever there is room for it.
2. More holders want to guard than there are guard places: those who have waited longest get them; the rest are picked as
   normal and have first call next round.
3. A holder who chose Thief does not guard while anyone else can. If nobody else can (everyone chose Thief), the longest
   waiting guard as today.
4. **No one pays for another player's pass three rounds running:** if honouring a choice would give a player without the
   pass the role they did not ask for a third time in a row, the choice is skipped for that round.

| Situation (1 guard place) | Result |
|---|---|
| One holder wants Guard, three others | holder guards |
| Two holders want Guard | the one who waited longer guards; the other is first next round |
| Two players, holder wants Thief, other has no preference | other guards twice, then the holder once, and so on |
| Everyone holds it and wants Thief | the longest waiting guards |

The screen says "Guaranteed when there is room", not "always".

## Not pay-to-win

Robux items **may** change colours, lobby wear, emotes, Gem earning speed (2x Gems), and which role you play. They **may
not** change speed, stamina, stealth, blend score, vision, beam size or range, prompt times, gadget strength or uses,
loot value, or anything a guard or thief sees in a round.

## Economy check

At about 50 Gems a round (100 with 2x Gems):

| Goal | Rounds | Time |
|---|---|---|
| A Common (200) | 4 | 25 minutes |
| Bronze chest (300) | 6 | 40 minutes |
| A Rare (600) | 12 | 1.3 hours |
| Gold chest (1500) | 30 | 3.3 hours |
| A Legendary (2000) | 40 | 4.3 hours |

Proposed Robux prices: Gem packs 500 for 49, 1500 for 129, 4000 for 299; VIP 199; 2x Gems 249; Role Guarantee 349; Royal
chest 99; a bundle 199.

## Questions for Kirtan

1. Is the Role Guarantee rule right, rule 4 included?
2. Are the chest odds and Gem prices right?
3. Are the Robux prices right?
4. Are lobby hats, trails and emotes the categories to add?
