---
title: Which field is field 21?
parent: Dev journal
nav_order: 14
---

# Which field is field 21?
{: .no_toc }

1. TOC
{:toc}

## Two numbers for every field

Every field on Manvel has two numbers. One is in its node name in `map.i3d`, where maps4fs called them `field1` to `field50` in the order it drew them. The other is the farmland the field sits on. The second is the one that counts: it's the number on the in-game map, and it's the `fieldId` that `map/config/fields.xml` uses to set a field's starting crop. The two lists don't line up. The node `field21` is field 14 in game; `field46` is field 32.

It caught us twice in one evening, because the GE scene shows the node names and nothing else.

## Fixing the field edges

The work that set it off was cosmetic. maps4fs leaves field soil ragged at the edges: some of it a metre past the field outline, some of it short. A GE script that cut the soil back to the outline from outside made the edges worse, not better, because cutting off the part that stuck out exposed the notches where the soil fell short, and they showed as stair steps of grass texture inside the field.

So the field-edge scripts became one, `Manvel_FixFieldEdgeBySpline.lua`. For each field it clears soil that leaks past the edge, fills the field's own soil inside, row by row at the soil map's 0.25 m resolution and straight from the outline's corner points so it ends exactly on the edge, then paints a grass texture band and a meadow strip outside, stopping at the next field. The soil type comes from `fields.xml`: harvest-ready ground under the wheat, sown ground under the beans.

The first version took the field number from the spline's name, which is the node name. A soil-map check afterwards (decoding `densityMap_ground.gdm` and comparing every field against `fields.xml` by farmland) found 26 of 40 fields wearing another field's soil in GE. One field, 5, had no soil at all, and hadn't in the last committed version either. The script now reads the farmland under the field, the way the game does, and a second pass put every field right. A new career never showed any of this, because the game sets every field in `fields.xml` to its start state over the field outline anyway. GE showed the wrong ground, and that's how a starting-crop change landed on the wrong two fields before anyone noticed.

## The price of the wrong ground

The second catch was older and bigger. With field 34 joining the starting farm, its price looked wrong: priced like mostly prime ground, while Precision Farming's soil map has it as normal ground with a wet strip.

The pricing script ([Soil map and land prices]({{ site.baseurl }}/journal/soil-and-land/)) rasterized the soil survey over the whole 8 km area the map was cut from, into a 4,096-pixel image, and compared it pixel for pixel with the farmland map, which is 4,096 pixels over the 4 km playable area. Every parcel was priced on the soil from about twice as far from the map centre, plus a 150 m shift from a slightly different centre. Near the middle of the map that's a small error, which is why the original starting farm came out plausible. Out toward the edges parcels were priced on ground the survey doesn't even cover, so they fell back to "normal". That also produced a note on the website that the survey only covered about 64% of the map. In fact it covers every parcel.

The soil map Precision Farming uses was right all along. A quick check: of the survey's river and water units, about 10% land on farmland at the soil map's alignment, and 71% at the pricing script's. Yields were never affected.

The pricing script now reads the PF soil map itself, so a parcel's price and its yields come from the same ground and can't drift apart again. Rerunning it moved 27 of 57 parcels by more than 10%, about as many up as down. Field 34 went from about $570,000 to $443,000.

## What changed

- The starting farm is now fields 21, 32 and 34, with corn on 32 and 34, beans on 21 and a corn head in the yard. [Starting farm]({{ site.baseurl }}/play/starting-farm/) has the details.
- Every field's soil matches its start state up to the edge, with grass and meadow outside.
- Land prices follow the soil under each parcel.
- [GIANTS gotchas]({{ site.baseurl }}/modding/gotchas/#coordinates) now says field numbers are farmland numbers.

All of it reaches new careers only. A save keeps its own soil, crops and land prices.

The lesson is close to the soil-map one: a number that looks right in one place can be wrong in the other. The fix both times was to stop trusting the label and check the data underneath.
