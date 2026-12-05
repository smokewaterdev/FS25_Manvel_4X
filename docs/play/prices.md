---
title: Prices and yields
parent: Playing Manvel
nav_order: 6
---

# Prices and yields
{: .no_toc }

1. TOC
{:toc}

Manvel prices land and crops from real North Dakota numbers and sets crop yields from Grand Forks County's own. It doesn't try to be a real farm's balance sheet, though. Here's what's real, what's scaled, and what's still base game.

## The short version

| | On Manvel |
|---|---|
| **Land** | Real. Priced from each parcel's soil, anchored to 2026 Grand Forks County auction results. |
| **Grain and oilseed yields** | Real *ratios*. Each crop yields 1.17 times its Grand Forks County average, so they rank the way the county's do. |
| **Grain and oilseed prices** | Real *ratios*. Each crop is priced against the others the way northern Red River Valley elevators price them, then scaled up so overall income matches the base game. |
| **Seasonal price swings** | Realistic: lowest at harvest, a few percent higher by spring and early summer. |
| **Sugar beets, potatoes, specialty crops** | Base game. |
| **Equipment, seed, fertilizer, fuel, wages** | Base game. |

## Land

Every parcel is priced from the USDA soil survey ground under it, from $3,000 an acre for wet river-bottom clay to $9,000 for prime levee ground, with ordinary ground at $6,500. The anchors are real: a March 2026 Grand Forks County auction sold a top tract at $9,500 an acre and a poor one at $3,000. That's a fraction of the base game's flat $24,000 an acre.

The table is in [Working the ground]({{ site.baseurl }}/play/working-the-ground/#land-prices), and how it was built is in [Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/).

## Crops

### Yields

The base game's yields were off in both directions: its wheat yielded almost twice what Grand Forks County wheat does, its corn about three quarters. So wheat out-earned corn, which isn't how it goes here.

Manvel's grain and oilseed yields are now the county's averages over recent years, all multiplied by the same 1.17. That keeps the map's total harvest about the same as before while putting each crop in its real place. Before fertilizer and the game's other yield bonuses, per acre:

| Crop | Grand Forks average | Manvel base yield | Change from base game |
|---|---:|---:|---:|
| Spring wheat | 55.8 bu | 65 bu | −37% |
| Barley | 75 bu | 88 bu | −28% |
| Oats | 107 bu | 125 bu | +58% |
| Canola | 1,845 lb | 2,160 lb | −31% |
| Corn | 146 bu | 171 bu | +46% |
| Soybeans | 34.6 bu | 40.5 bu | −14% |
| Sunflowers | 2,020 lb | 2,360 lb | +46% |

Chopping a crop for silage or mowing it for straw gives the same amount as before; those were adjusted to match.

### Prices

Real grain sells for a fraction of what FS25 pays, and real prices would cut crop income to about a third while tractors and seed still cost base-game money. So Manvel keeps the base game's overall income and fixes the parts that were wrong:

- **Prices relative to each other are real.** Per bushel, oats sell for less than half of wheat, corn for about two thirds, soybeans for about 1.7 times. Those ratios come from NDSU Extension's 2026 prices for the northern Red River Valley.
- **Everything is scaled by the same factor:** about 3× the real price on Hard, and 5.4× on Normal, which multiplies sell prices by 1.8.
- **Seasonal swings are realistic.** The base game moved some prices by half or more through the year (soybeans peaked in July at 2.5 times their February price). On Manvel each crop is lowest in its harvest months and 6–7% above average by spring or early summer. Storing grain still pays, just not double.

What you'll see on Normal, as a year-round average, before the game's own day-to-day fluctuations:

| Crop | Real price used | Manvel, Normal | Base game, Normal | Lowest months |
|---|---:|---:|---:|---|
| Spring wheat | $5.81/bu | $904 per 1,000 L (~$31.50/bu) | $607 | Aug–Sep |
| Barley | $4.97/bu | $844 (~$27/bu) | $564 | Jul–Aug |
| Oats | $2.53/bu | $473 (~$13.75/bu) | $958 | Aug–Sep |
| Canola | $19.70/cwt | $1,417 (~$107/cwt) | $1,086 | Aug–Sep |
| Corn | $3.75/bu | $641 (~$20.35/bu) | $690 | Oct–Nov |
| Soybeans | $9.77/bu | $1,364 (~$53/bu) | $1,405 | Sep–Oct |
| Sunflowers (oil) | $21.20/cwt | $888 (~$115/cwt) | $1,211 | Oct–Nov |

### Which crop pays

With real price ratios and real yield ratios, crops gross per acre in the same order they do in the county. On Normal, at base yield and average prices:

| Crop | Per acre | Base game |
|---|---:|---:|
| Corn | $3,480 | $2,568 |
| Sunflowers | $2,720 | $2,549 |
| Barley | $2,371 | $2,191 |
| Canola | $2,310 | $2,550 |
| Soybeans | $2,148 | $2,559 |
| Spring wheat | $2,059 | $2,187 |
| Oats | $1,720 | $2,211 |

Corn is the money crop, as it is on paper here. The starting farm's wheat and soybeans earn a little less than in the base game, and a corn head is the obvious first upgrade.

{: .note }
This is gross income. Real corn also costs far more to grow (nitrogen, drying), and FS25 charges the same fertilizer whatever you plant. On a real Grand Forks County farm the gap between corn and soybeans after costs is much smaller than it is here.

Sugar beets and potatoes keep base-game prices and yields. Around Manvel both are grown under contract (sugar beets through the American Crystal co-op), and their very high real growing costs aren't in the game, so "real" numbers would mean little.

## Equipment and inputs

Machinery, seed, fertilizer, fuel and wages are base game. As of late 2026, base-game machinery prices sit close to real dealer prices for small and mid-size equipment and roughly 25–40% under real list for the biggest four-wheel drives and combines. Older models like the starting Massey combine are priced as if new.

## Existing saves and economy mods

All of this applies to your save as soon as you load the new version: prices immediately, including grain already in your bins, and yields from your next harvest.

Economy mods that rebalance prices (Farm Economy, Volatile Economy and the like) replace these prices with their own.

The method and sources are in [Yields and crop prices]({{ site.baseurl }}/journal/crop-prices/).
