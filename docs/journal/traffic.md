---
title: Traffic network
parent: Dev journal
nav_order: 5
---

# Traffic network
{: .no_toc }

1. TOC
{:toc}

The traffic group that came with the original MapToPlay export was thrown out and replaced with a network generated from the map's own road splines. It runs 133 curves (74 lanes, 44 junction connectors, 11 map-edge U-turns, 4 bridge links) across 9 junctions, plus a 5-space parking lot at the Farmers Market, with zero traffic errors in the log.

Before anything else: **every one of the four rules that cost the most time here fails silently.** They're on the [gotchas page]({{ site.baseurl }}/modding/gotchas/#traffic). A clean log doesn't mean the traffic system works.

## How the network is generated

`tools/traffic/build_traffic_network.py` starts from the centerlines of the map's primary and secondary road splines, exported from GIANTS Editor, and builds an importable traffic group:

1. **Find junctions.** True crossings from segment intersection, T-junctions from a proximity pass, nearby hits clustered into one node.
2. **Split roads** into junction-to-junction segments.
3. **Lay two lanes** 2.25 m either side of each centerline. Each lane's own point order encodes its direction of travel, so US right-hand traffic falls out of the geometry. (The offset sign is the opposite of what the math suggests. Traffic first ran on the left, and that's how we found out.)
4. **Connect turns** with Bezier curves built from the arriving and departing lane directions. Right turns cut the corner, branching 6.75 m back up the approach lane. Left turns cross the box from stop line to lane start.
5. **Cut lanes** wherever a turn branches off or merges in, because connectors may only attach at a lane's endpoint.
6. **Close the map edges** with U-turns, because a lane that just stops is a dead end and gets dropped.

The setback is derived, not picked. For a right turn of radius R at a square junction, the tangent point sits at lane offset + R from the crossing. Making R the distance between the two lanes gives 2.25 + 4.5 = 6.75 m. (With the first, narrower lanes that was 1.5 + 3 = 4.5 m; a 3 m setback was tried before that and gave a turn tighter than a lane is wide.)

**Centred and widened in 0.9.4.** The lanes were first laid 1.5 m off the centreline, sized for a 6 m road. Measured across the painted road texture along every centreline, the roads are about 9 m wide (the secondary road 8 m), so opposing cars ran 3 m apart down the middle with half the road empty. The lanes are now 2.25 m off, 4.5 m apart. The whole traffic group had also been nudged half a metre in X and Z in Giants Editor, to line it up with the narrow strip of fine gravel down the middle of each road, which is painted half a texel off. The full road surface is centred on the road splines, so the nudge pushed every lane about 0.7 m off centre. The regenerated group sits at zero.

## Geometry lessons

**Don't simplify the road points.** Two attempts at thinning the centerlines both failed. A loose tolerance flattened long roads into two or three points and lost the curves. A tight one kept the curves on the map, but the simplification only measures sideways error, not height. A straight run between two kept points could cut through a rise, so the lane dipped underground between points that each sat correctly on the surface. Every original sample is now kept.

**Bridges need their own heights.** Lanes sample their height from the heightmap plus 20 cm. Under a bridge the heightmap is the riverbed, so bridge decks interpolate between the two bank heights instead. The two bridges are linked lane to lane directly and kept out of the junction logic. Treating one as a fourth leg of a junction generated twelve connectors, most of them nonsense.

## Tuning for rural North Dakota

- At most 4 vehicles at a time. It started at 10 against the stock 15; a local who knows these roads said 10 still felt like too much, so in 0.9.4 it came down to 4.
- An 18-vehicle pool weighted toward the US-only models. The school bus and the ice-cream truck were cut as out of place.
- About 75% passenger cars, 25% heavy trucks.
- Speeds set to what traffic actually drives on loaded gravel: 72 km/h (45 mph) on primary roads, 56 km/h (35 mph) on secondary, 25 km/h through turns.
- The Farmers Market lot takes any passenger car, plus the tipper truck about one slot in thirteen. Stalls are 8 m deep so the tipper fits whichever space it lands in.
- The lot had seven parked spots and was always full. FS25 fills every parked spot every time; there's no occupancy setting, so the only lever is how many spots there are. It's five now, the same five cars every load.
- When the market became the Market and Stockyard, the old row turned out to run across the cow barn's loading bays, with one car parked on the animal dealer's trigger. The lot moved to the gravel between the cow barn and the pig barn.

## Checks worth rerunning

The game won't tell you about most mistakes, so after any regeneration we check the generated file directly:

- Every curve endpoint meets another curve's endpoint (within 5 cm).
- No chained splines reverse direction. This one the game *does* log, as `abrupt change of traffic spline direction`.
- No connector's path length is wildly longer than its chord, which catches loops and domes.
- Exactly one node in the scene carries the traffic system's `onCreate` attribute.
