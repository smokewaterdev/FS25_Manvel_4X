---
title: Soil map and land prices
parent: Dev journal
nav_order: 1
---

# Soil map and land prices
{: .no_toc }

1. TOC
{:toc}

## The problem with four soil types

Precision Farming gives a map four soil types: loam, sandy loam, loamy sand and silty clay, each with its own yield behavior. The obvious move is to look up the real soil textures and paint them in. Around Manvel that gives a bad result. Most of the Red River Valley is fine-textured clay and silty clay, so a literal conversion paints most of the map as PF's worst class, on some of the most productive farmland in the country.

So we treated the four classes as **management zones**, not texture labels:

| PF class | PF yield potential | What it means on Manvel |
|---|---:|---|
| Loam | 1.25 | Prime: well or moderately drained silt loam and levee ground |
| Sandy loam | 1.0 | Normal productive ground |
| Silty clay | 0.9 | Moderately limited: mixed poor drainage, salinity inclusions, flood-prone units |
| Loamy sand | 0.8 | Strongly limited: wet, hydric, channeled, frequently flooded, or water |

The labels are a game abstraction. Prime Manvel ground isn't literally loam. The table maps how a field *performs* onto the PF class whose yield potential fits.

Until 0.9.2.0 the bottom two were the other way round: wet ground was silty clay and moderately limited ground loamy sand. That followed texture (the wet spots really are the heaviest clay) but not yield, and PF gives silty clay the higher potential, so the wet spots out-yielded the merely limited ground. Once [yields and prices went real]({{ site.baseurl }}/journal/crop-prices/), that mattered, and the two swapped. Land prices follow the zone, not the PF label, so they didn't change. Saves started before 0.9.2.0 keep the old assignment, because PF copies the soil map into the save when a career starts.

## Where the data comes from

The soil map is built from USDA NRCS SSURGO map units for the two survey areas the map straddles: ND035 (Grand Forks County) and MN119 (Polk County). The script pulls the polygons from the NRCS soils service and the attributes from Soil Data Access, assigns each map unit a class, and rasterizes the result to the 2048 × 2048 soil map PF reads. The source data is archived in the repo, and the script rebuilds the in-game raster byte for byte.

On this landscape the things that matter are drainage, salinity and microtopography, not slope. A few inches of rise or dip changes a field more here than a visible hill does elsewhere. That's why the classification leans on drainage class and flooding frequency.

![Manvel soil zones]({{ site.baseurl }}/assets/images/soil-classes.png)

*Dark green prime, light green normal, tan moderately limited, blue wet or flood-prone.*

The first pass came out at 42% moderately limited, 25% normal, 21% prime and 12% wet. Hand-painted refinements (salinity patches, individual depressions) are deliberately left until there's in-game yield evidence for where they belong.

We borrowed the idea, though not the data, from the Ray County, Missouri map: a soil map should create yield zones *inside* fields, not scatter four soil types at random. Ray County is driven by slope, trees and ditches because that's Missouri. Manvel is driven by water.

{: .important }
The map's soil map is 2,048 × 2,048, and Precision Farming on its own only takes 1,024. Without the PF Configurator, PF ignores this map and uses a stock one of its own. See [The soil map nobody saw]({{ site.baseurl }}/journal/soil-map-configurator/).

## Land prices from the same data

The stock farmland config Manvel started with was a straight copy of the base game's: $60,000 a hectare everywhere, every parcel at the same multiplier. That's about $24,000 an acre. Real comparisons:

- A March 2026 Grand Forks County auction (reported by DTN Progressive Farmer) sold three tracts at $9,500, $7,850 and $3,000 an acre. The cheap one had a productivity index of 58.8; the expensive ones were around 89–90.
- NDSU Extension's statewide cropland survey put North Dakota at about $3,500 an acre in 2024.

Vanilla was three to eight times too high, and blind to soil. The pricing script reads the same soil map Precision Farming uses, measures what share of each farmland parcel falls in each zone, and prices the blend:

| Zone | $/acre | Multiplier |
|---|---:|---:|
| Prime | 9,000 | 1.385 |
| Normal (baseline) | 6,500 | 1.000 |
| Moderately limited | 4,500 | 0.692 |
| Wet / strongly limited | 3,000 | 0.462 |

The $3,000 tier is pinned to the real PI 58.8 sale. The base price is set so a multiplier of 1.0 is exactly $6,500 an acre (16,062 $/ha), close to that auction's blended average.

{: .note }
Until 0.9.4.0 the script priced every parcel from soil in the wrong place. It laid the soil data for the whole 8 km area the map was cut from over the 4 km farmland map, so each parcel got the soil from about twice as far from the map centre. Parcels near the middle came out close by luck; outer ones were priced on ground the survey didn't even cover, which also made it look like half the map lacked soil data. Now it reads Precision Farming's own soil map, so a parcel's price and its yields come from the same ground. Every parcel is covered by the survey. Nearly half the parcels moved by more than 10%, about as many up as down.

Land, yields, crop prices and inputs are all at real levels now ([Yields and crop prices]({{ site.baseurl }}/journal/crop-prices/)), so a parcel pays for itself over about the same span of years it would here. That was a conscious choice: the map is supposed to feel like a place where expanding the farm is a real decision about *which* ground, not just how much money you have.
