---
title: Property lines
parent: Dev journal
nav_order: 4
---

# Property lines
{: .no_toc }

1. TOC
{:toc}

## Why we redrew them

maps4fs generated Manvel's first farmland layer automatically, and it showed. Parcels spilled across public roads, didn't reach the map edges, and some fields straddled two farmlands. An earlier gap-filling pass closed the worst holes, but the boundaries were still the generator's, not anyone's idea of where a property line goes.

In 0.8.2.0 the whole layer was redrawn by hand. The parcels are drawn in JOSM, the OpenStreetMap editor, over real imagery, and saved as `manvel_parcels.osm` in the repo. That file is the source of truth. A script turns it into the game's farmland layer and reports problems instead of quietly fixing them, so every boundary decision stays a decision made in the drawing.

## Rules the parcels follow

- **No farmland crosses a public road.** Two parcels span a road on purpose; it's treated as a private drive.
- **Every field sits wholly inside one farmland.** You never buy half a field.
- **Parcels run to the map edge** wherever no road or the river is in the way.
- **Farmyards are their own lots,** drawn on top of the field parcel around them.
- **Public sites stay public.** The dealer, Farmers Market and barge terminal are unowned land. The co-op is a farmland hidden from the purchase screen. The biogas parcel can be bought.

## Getting OSM to line up with the game

maps4fs placed the real-world data with one projection, and the finished game map ended up rotated slightly against OpenStreetMap. Fitting OSM farmland to the game's own field shapes across 40 fields gave the correction: 1.32° of rotation, a 0.16% scale and a small shift, with a median error of 4.3 m. The script applies that transform going in, and its exact inverse when it exports the game's fields and roads back to OSM so new parcels can be drawn against what's actually in the game.

## Keeping old saves sane

Farmland ids follow the OSM way ids, so reshaping a parcel keeps its id. Three old farmlands (66, 67 and 70) are gone and their numbers are retired for good: a save that owned one would otherwise suddenly own whatever new land got that number.

{: .warning }
The redraw moved boundaries. Owned farmlands keep their id but not necessarily their shape. Start a new save, or re-check what you own after loading an old one.

## The step everyone misses

The game reads the farmland layer's `.grle` file, not the PNG the script writes. GIANTS Editor only rebuilds the `.grle` from the PNG when the `.grle` is missing. If one is already there, GE loads it and saves it back unchanged, and your new boundaries never reach the game. So the workflow is: run the script, delete the `.grle`, open the map in GE, save.
