---
title: Working the ground
parent: Playing Manvel
nav_order: 5
---

# Working the ground
{: .no_toc }

1. TOC
{:toc}

## Land prices

Land on Manvel is much cheaper than on most FS25 maps, and that's deliberate.

The base game charges $60,000 a hectare everywhere, about $24,000 an acre, with no difference between good and bad ground. Real Grand Forks County cropland sold for a fraction of that in 2026, and the price depended heavily on the soil. So every parcel on Manvel is priced from the soil underneath it:

| Soil zone | Price per acre |
|---|---:|
| Prime ground | $9,000 |
| Normal ground (the baseline) | $6,500 |
| Moderately limited | $4,500 |
| Wet, saline or flood-prone | $3,000 |

A parcel's price is the blend of whatever zones it covers. The anchors are real: a March 2026 county auction sold a top-quality tract at $9,500 an acre and a poor one at $3,000. Details in [Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/).

Crop yields, crop prices and inputs are at real levels too, so land is cheap next to base-game maps but crops earn far less. See [Prices and yields]({{ site.baseurl }}/play/prices/) for what's real and what isn't.

## The soil under you

With Precision Farming and the PF Configurator installed, Manvel's soil map comes from USDA soil survey data for this ground. Precision Farming without the configurator can't read it and uses a generic soil map instead ([Install]({{ site.baseurl }}/play/install/#recommended-mods)). Here's every field on the in-game map, colored by its soil zone and labeled with its in-game number.

![The in-game map with each field colored by its Precision Farming soil zone]({{ site.baseurl }}/assets/images/yield-zones.jpg)

*Fields colored by soil zone. North is up; the river is the state line.*

Precision Farming names its four soil types by texture. On Manvel they stand for how the ground performs, so the name PF shows you won't match the zone's name here:

| Zone | PF calls it | Best yield, perfectly managed | What it is |
|---|---|---:|---|
| Prime | Loam | 125% (147% of the county) | Well-drained silt loam and levee ground |
| Normal | Sandy loam | 100% (118%) | The baseline: ordinary good cropland |
| Moderately limited | Silty clay | 90% (106%) | Mixed drainage, salinity, flood-prone ground |
| Wet or flood-prone | Loamy sand | 80% (94%) | Wet depressions, old channels, the river bottom |

85% on the yield map, typical management, is the Grand Forks County average yield. So when PF says part of a field is loamy sand, read it as "the wet spot." The reasoning behind the table is in [Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/).

{: .note }
Saves started before version 0.9.2.0 have the bottom two the other way round: silty clay is the wet spot and loamy sand the moderately limited ground. Precision Farming copies the soil map into a save when the career starts, so only a new career picks up the change. Land prices are the same either way.

What that means for farming it:

- **West of the river, most fields are one zone, fence to fence.** Nearly all of that ground is moderately limited. It's even, cheaper to buy, and yields a step below baseline. Variable-rate has little to work with there.
- **East of the river is where the zones break up.** Prime ground is cut by wet swales and old channels, with fields like 13, 22, 23 and 36 a quarter wet or more. That's where soil sampling and variable-rate lime, seed and fertilizer pay off, and where a patchy yield map is the Red River Valley, not a bug.
- **The starting farm is mostly normal ground.** Field 32 is all normal, 21 mostly normal, and 34 normal with a wet strip along about a sixth of it.

## Merging fields

The grass strips between neighboring fields belong to the farmland on one side or the other. Once you own both parcels, turn on **Allow create field**, plow the strip under, and the two fields become one. Gravel roads and ditches stay public, so you farm around those like everybody else.

## Lime, fertilizer and bags

{: .note }
Precision Farming starts prime and moderately limited ground below its target pH. Soil-sample and lime those zones before your first crop, or they yield as little as half. At co-op prices that's roughly $60–110 an acre once, then a top-up every few harvests as the pH drifts down.

- **Loose solid lime and fertilizer:** the co-op elevator's west spout and the lime station at the barge terminal load them straight into your spreader at 20% off.
- **Bulk seed:** the same co-op spout, at list price, straight into a seed tender or drill. Cheaper than the warehouse's pallets.
- **Pallets:** the co-op's seed & input warehouse sells big-bag pallets of seed, fertilizer, lime, silage additive, mineral feed and road salt.
- **Single bags:** seed, fertilizer, lime and road salt bags are in the shop under Objects, bought 1–8 at a time and hauled home yourself.
- **Liquid:** liquid fertilizer, herbicide and anhydrous ammonia at the co-op.

## Room for your mod list

The map has room for 127 kinds of material you can tip on the ground, twice the FS25 default. Packs like Straw Harvest that add pellets and dried crops fit without pushing anything else out.
