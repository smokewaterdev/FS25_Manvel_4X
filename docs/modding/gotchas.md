---
title: GIANTS gotchas
parent: Modding notes
nav_order: 1
---

# GIANTS gotchas
{: .no_toc }

Things FS25 and GIANTS Editor (GE 10) do that cost us hours. Most of them fail silently: no error, or an error that points somewhere else. Checked on Manvel as of 0.8.2; your mileage may vary across game patches.

1. TOC
{:toc}

---

## Map config

**`<fruitTypes filename="...">` makes the game ignore inline fruit types.** Base `mapUS` adds meadow as an inline `<fruitType>` in `map.xml` with no `filename` attribute. Copy that into a map whose `<fruitTypes>` *does* have a `filename`, and meadow is never registered. Painted meadow still renders, but can't be plowed or mowed. The only clue is a Precision Farming warning, `Invalid fruit type 'meadow'`. Put every fruit type, meadow included, in the external file, and look for `Loaded fruit type 'MEADOW'` in the log.

**The 63-material limit is two settings, and they must agree.** The number of tippable materials (height types) is set by `<densityMapHeightTypes numChannels="...">` in `map.xml` *and* by the `terrainDetailHeight` layer in `map.i3d`. The default of 6 channels gives 63 types, and a normal mod list fills that up. Straw Harvest then closes the save, and other mods' types (`OAT_DRY`, `HAY_PELLETS`...) silently go missing. Seven channels gives 127. Manvel's i3d layer: `numDensityMapChannels="14" compressionChannels="7" combinedValuesChannels="0 7 0" heightFirstChannel="7" heightNumChannels="7"`.

**`AutoDrive_init_config.xml` in the mod root** is loaded by AutoDrive into any new save that has no network yet. That's how a map ships an AutoDrive network. Tell players to answer *No* when AutoDrive offers to generate one.

## Density maps

**Changing a density map's channel count crashes GE on open** if the old `.gdm` is still there. Move the `.gdm` aside so GE rebuilds from the `.png`, then save. You can read a `.gdm`'s layout from its header: byte 11 is the channel count (`xxd -l 16 file.gdm`).

**The PNG beside a density map isn't necessarily what the game reads.** The game reads the compiled `.gdm`/`.grle`. GE only builds those from the PNG when they're missing. If one exists, GE loads it and saves it back unchanged. Two consequences:

- Edit the PNG with a script and nothing changes in-game until you delete the compiled file and resave in GE.
- The PNG can be *older* than the compiled file. Scale or reprocess the PNG and you lose every edit made since it was last written. That happened on Manvel's RCS conversion; we recovered by decoding backed-up `.gdm`s.

**You can edit a `.gdm` directly instead.** The format is documented in [grleconvert](https://github.com/Paint-a-Farm/grleconvert)'s `docs/GDM_FORMAT.md`. To write files GIANTS would write byte for byte, you need two details those notes leave out: palettes are stored in order of first appearance, and any block with more than four values is written raw at the compression range's full bit width. Manvel's `tools/fieldEdges/gdm.py` does this in numpy and round-trips the map's fruit and ground layers exactly, so only the chunks you touch change.

**Fruit values pack type and state.** In a fruits layer with `numTypeIndexChannels="7"`, the low 7 bits are the FoliageType's position in the `FoliageMultiLayer` (1-based) and the bits above are its growth state, numbered from the foliage XML's `<foliageState>` list (1 is the first). On Manvel, meadow greenMiddle is `3 | (3 << 7)` = 387.

## Terrain

**maps4fs pads the field texture past the field outline.** It paints `mudDark` under each field and runs it 1-7 m beyond the polygon. Outside the outline that's a strip you can't farm, and it reads as mud. Meadow on it looks brown too, because grass foliage takes its color from the terrain texture underneath. Repaint the strip with your grass layer, not just the foliage.

**Ship the terrain caches.** GE writes `map.i3d.terrain.lod.type.cache`, `.nmap.cache` and `.occluders.cache`. Every base map ships them. Leave them out and the engine rebuilds them on *every* load. For a 4096 terrain that's ~71 MB, and it took 10–15 minutes on an M3 Pro. The tell is `Warning: Missing terrain occluder cache` with a stall right after it. Commit the caches whenever GE resaves the terrain. Full story: [The 15-minute load]({{ site.baseurl }}/journal/load-times/).

**Static shapes have a ~65,536-vertex physics ceiling.** GE cooks a physics mesh for static shapes even with `collision="false"`. Past the 16-bit index limit the whole shape fails with `Physics Mesh Cooking failed, due to too many polygons`. If you decimate to get under it, recompute UVs analytically from the new vertex positions where you can. UVs carried through a simplifier's collapse history are fine for blend masks but visibly warp a photo texture.

**Use compressed textures.** `Texture ... raw format.` fires for *uncompressed* textures. An uncompressed DDS doesn't fix it; DXT1/BC1 with a full mip chain does. Our 23 KB PNG mask became a 16.8 MB raw DDS (still warned) and then a 2.8 MB DXT1 (silent).

## GIANTS Editor

**GE rewrites `map.i3d` wholesale on save.** Any external edit made while GE has the file open is thrown away on GE's next save. Close GE before scripting against the i3d.

**`visibility="false"` is real; the eye icon isn't.** The Visibility setting under Attributes → Transform persists to the file and hides the node in-game. The scenegraph eye toggle is editor-only and never saved.

**Notes are editor-only.** Moving the Note inside a field's `nameIndicator` does nothing in-game. The `nameIndicator` node's own position is what places the field number. maps4fs leaves `nameIndicator` and `teleportIndicator` at the field's first outline vertex, so labels sit on corners and can land outside the field, or outside the map.

**You can write geometry GE can't import.** GE imports only `.i3d` and `.fbx`, not `.obj`. But an `.i3d` can hold geometry inline as `<IndexedTriangleSet>` XML (schema in `shared/xml/schema/i3d-1.6.xsd` in the game folder), and GE converts it to its binary `.shapes` format on the next save. Handy for script-generated meshes.

## Placeables

**A preplaced placeable needs two halves.** For it to function (income, specializations, ownable), it needs an entry in `map/config/placeables.xml` (`isPreplaced="true" uniqueId="..."`) *and* a `map.i3d` node: a `TransformGroup` wrapping the reference, carrying `uniqueId`/`xmlFilename` user attributes that match exactly. A bare reference node in the scene is decoration. Watch for duplicate `uniqueId`s after copy-pasting in GE.

**Read the asset's own XML before overriding it.** The PlanET biogas plant's base XML declares `<boughtWithFarmland>true</boughtWithFarmland>`. Placed on unowned land, it goes into an "unclaimed" state that shows in the save as a phantom owner, and per-placement overrides don't switch that off. A local copy of the XML without that line fixed it. See [The biogas plant that wouldn't sell]({{ site.baseurl }}/journal/biogas/).

**Existing saves delete preplaced placeables they don't already know.** A new preplaced placeable shows up in new careers only. In an existing save the log says `No entry defined for map preplaced placeable '<uniqueId>'. Deleting preplaced placeable!` and, once the player saves, writes it into the save as `isDeleted="true"` for good. To change something old saves already have, keep its `uniqueId` and change the rest: the save matches on the ID, and the map's `xmlFilename` and position win. Manvel swapped the co-op's silo for the elevator's sell pit and the lime station for the elevator's input spouts that way, and both loaded at their new spots in an old save.

**One trigger set can feed several placeables.** GIANTS lays out a building's triggers in the building's own coordinates (the mapUS elevator's are in `grainElevatorTriggers.i3d`). Several placeables can load the same i3d at the building's transform, each deleting the nodes it doesn't use with `deletedNodes`, and none of them needs lining up by hand. One `buyingStation` can also carry several `loadTrigger`s, each with its own `fillTypes`.

**Mod files in `map.i3d` are relative to `map/`.** A `<File>` for something under `assets/` is `../assets/...`; without the `../` the reference doesn't load.

**A pallet shop offers one pallet per product.** A `palletBuyingStation` spawns whatever `<pallet filename>` the fill type defines, which is always the big-bag pallet. The small single bags are a different mechanism: `multipleItemPurchase` vehicles you register in the map's `storeItems.xml`, bought from the shop and hauled home. No base map registers them, but they're in the game data.

## Traffic

All four of these fail silently. A clean log doesn't mean working traffic.

1. **Splines must form closed loops.** A lane that just stops is a dead end (`dead-end found at <x> <z>`) and gets dropped. Roads leaving the map need U-turns joining the arriving lane to the departing one.
2. **Connectors may only meet lanes at endpoints.** A turn attached part-way along a lane is a dead end. Cut the lane at the branch point.
3. **`parkedCars` must be the last child** of the registered traffic group. Anywhere else, nothing parks and nothing is logged.
4. **`probabilityParked` is 0 or 1.** It's eligibility, not a weight, even though `probability` beside it *is* a weight. `1.5` silently stops all parking.

Also:

- The traffic group's *name* doesn't matter (`mapUS` calls it `trafficSplines`). Its `onCreate=TrafficSystem.onCreate` user attribute does, and **exactly one** node may carry it. The base template ships a stub group that also has it; two registrations means `Traffic system already present`, and one loses its curves.
- Give curves `vehicleTypes=3` (cars and large vehicles). With only `1`, every large vehicle reports `No roads assigned`.
- No `--` inside XML comments in `trafficSystem.xml`. The file stops parsing, and the error points at the comment.

## Coordinates

- Field numbers are farmland numbers. The number on the in-game map, and the `fieldId` in `fields.xml`, is the farmland the field sits on, not the number in the field's node name in `map.i3d`. On Manvel the node `field21` is field 14 and `field46` is field 32. Look the farmland up before editing a field's start state, or you set the wrong field.
- In-game position readouts run 0–4096; i3d world coordinates run −2048 to +2048. Subtract 2048 from X and Z to convert.
- North is −Z. Row 0 of the heightmap image is z = −2048.

## Mods and dependencies

**Dependencies aren't downloaded for you.** In single player, a `<dependency>` in `modDesc.xml` only stops the map loading without it. Players have to fetch it themselves, so link it.

**Mod zip names: letters, digits, underscores.** `FS25_MyMap_1.0.zip` is skipped. The name is also what saves record, so it can never change between releases. Upload the unversioned zip.

**Some mods read config only at game launch.** ThundR's PF Configurator parses `<thPFConfig>` in `map.xml` once per game process, not per save load. After editing it, quit to desktop and relaunch.

**ThundR's Row Crop System has no map.xml hook.** It only needs to be loaded. If it's missing, the map's row-crop data does nothing, and nothing errors.

**Liquid Lime 1.3+ and the [TR] PF Configurator collide.** Both swap `FillType.LIME` inside the same sprayer update. The log floods with `invalid argument "constantKey" (LIME)` and solid lime disappears until restart. No map-side setting avoids it.

## Logs

FS25's log files in `My Games/FarmingSimulator2025/logs/` are named by when the game *quit*, not when it started. The log for a session that's still running doesn't exist under its final name yet.
