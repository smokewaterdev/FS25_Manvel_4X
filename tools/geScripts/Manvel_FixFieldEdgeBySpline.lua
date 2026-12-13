-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Fix Field Edge by Spline
-- Description: One pass per field: the field's own soil right up to its edge spline inside, leaked soil cleared outside, then a grass texture band and a meadow strip outside, stopping at neighbouring fields.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Select the fieldEdgeSplines group (every field) or any of its splines (the
  whole field each belongs to is fixed, hole loops included). "Dry run"
  counts everything and writes nothing. The closed splines come from
  tools/fieldEdges/build_edge_splines.py and sit exactly on each field
  polygon from map.i3d, the same outline the game uses for the field.

  In order, per field:
  1. Field soil outside the edge (optional, on by default): terrainDetail is
     set to 0 from the spline out to the band's outer edge, so soil that
     leaks past the edge is cut back.
  2. Field soil inside: the field polygon is filled row by row at the soil
     map's own resolution (0.25 m), straight from the spline's control
     points, so it ends exactly on the edge. Holes (field21's island) stay
     empty. Ground type comes from map/config/fields.xml (the field's start
     state, e.g. HARVEST_READY), looked up by the farmland the field sits
     on: fields.xml fieldIds are farmland ids, not the GE node numbers
     (GE field21 sits on farmland 14, so it is fieldId 14). A field not
     listed there gets the most common ground type already inside it. Or pick one. "Fill empty pixels
     only" (default) never changes existing soil; "Set the whole field"
     overwrites the ground type everywhere inside (angle, spray and the
     rest are left as they are). No crop is planted.
  3. Texture band: terrain texture (GRASS by default) outward to "Texture
     band width", in 1 m texture pixels. Every pixel that reaches outside
     the edge is painted, including the ones straddling it: their inside
     part sits under the field soil from step 2, so no strip of old mud
     shows along the edge. Outer edge wanders and scatters.
  4. Meadow strip: foliage (meadow by default) outward to "Meadow strip
     width", in 0.5 m cells, from the spline out.
  5. Inside clear (optional): removes ground cover foliage (meadow,
     deco, weeds, stones) from a strip just inside the edge. Crops are never
     touched; that includes the "grass" foliage, which is the GRASS crop on
     grass fields (fieldIds 8 and 9), not decoration.

  - Outside: worked out per spline. For a hole loop the field's outside is
    the inside of the loop.
  - Neighbours: both bands stop where they reach any other field edge in
    the fieldEdgeSplines group, so a gap between two fields fills from one
    crop edge to the other and never crosses into the next field.
  - Replace only: texture pixels and meadow cells are painted only where
    the ground is an allowed kind (5th layer attribute: 1 mud/dirt-gravel,
    2 grass and forest floor, 3 sand, 6 gravel, 7 asphalt/concrete/rock).
    The default leaves gravel and hard surfaces alone, so roads and
    approaches keep their texture and get no meadow.

  Each savegame keeps its own field soil and foliage: this changes new
  careers only. A new career also sets every field in fields.xml to its
  start state over the field polygon.

Script edits to density maps and textures have no undo. Save or commit
first; to throw a run away, close GE without saving (or git checkout --
map/data/).
--]]

local labelWidth = 240.0

local textureWidth = 3.0
local meadowWidth = 2.0
local outerWander = 0.5
local edgeScatter = 1.0
local insideClear = 0.5
local paintState = 3
local STEP = 0.5        -- spacing of stations along the spline, m
local CELL = 0.5        -- meadow cell width across the band, m
local GRID = 16         -- spatial hash cell for the neighbour test, m
local SOIL_PX = 0.25    -- terrainDetail pixel, m (16384 px over 4096 m)
local SAMPLE_EVERY = 20 -- stations between ground-type samples for the fallback

-- fieldGround.xml groundTypes, values 1..15
local GROUND_TYPES = {
    "stubbleTillage", "cultivated", "seedbed", "plowed", "rolledSeedbed", "ridge", "sown",
    "directSown", "planted", "ridgeSown", "rollerLines", "harvestReady", "harvestReadyOther",
    "grass", "grassCut",
}
local groundChoices = {"From fields.xml (else most common inside)"}
for v, name in ipairs(GROUND_TYPES) do
    table.insert(groundChoices, string.format("%d %s", v, name))
end
local groundChoice = 1
local SOIL_MODES = {"Fill empty pixels only", "Set the whole field to this ground type"}
local soilMode = 1
local CLEAR_CHOICES = {"Clear field soil outside the edge", "Leave soil outside alone"}
local clearChoice = 1

local KINDS = {
    {label = "Anything but gravel and hard surfaces", ok = {[1] = true, [2] = true, [3] = true}},
    {label = "Grass and forest floor only", ok = {[2] = true}},
    {label = "Everything (no filter)", ok = nil},
}
local kindChoice = 1

local GROUND_COVER = {
    decoBush = true, decoFoliage = true, decoBushUS = true, meadow = true,
    forestPlants = true, waterPlants = true, weed = true, stone = true,
}
-- "grass" is left out on purpose: it is the GRASS crop's foliage, and
-- fieldIds 8 and 9 start as grass. Clearing it would cut their crop back.

local function findTerrain()
    local root = getRootNode()
    for i = 0, getNumOfChildren(root) - 1 do
        local id = getChildAt(root, i)
        if getName(id) == "terrain" then
            return id
        end
    end
    return 0
end

local terrain = findTerrain()

-- Terrain texture layers.
local layerNames = {}
local layerChoice = 1
if terrain ~= 0 then
    for i = 0, getTerrainNumOfLayers(terrain) - 1 do
        local name = getTerrainLayerName(terrain, i)
        table.insert(layerNames, name)
        if name == "GRASS" then
            layerChoice = i + 1
        end
    end
end

-- Foliage type names and their state-channel counts, from map.i3d.
local foliage = {}
local mapDir = ""
do
    local scene = getSceneFilename()
    mapDir = string.match(scene, "^(.*[/\\])") or ""
    local xml = loadXMLFile("manvelMapI3d", scene)
    local i = 0
    while true do
        local base = string.format("i3D.Scene.TerrainTransformGroup.Layers.FoliageSystem.FoliageMultiLayer(%d)", i)
        local numChannels = getXMLInt(xml, base .. "#numChannels")
        if numChannels == nil then
            break
        end
        local typeChannels = getXMLInt(xml, base .. "#numTypeIndexChannels") or 0
        local j = 0
        while true do
            local name = getXMLString(xml, string.format("%s.FoliageType(%d)#name", base, j))
            if name == nil then
                break
            end
            table.insert(foliage, {name = name, stateChannels = numChannels - typeChannels})
            j = j + 1
        end
        i = i + 1
    end
    delete(xml)
end
local foliageChoices = {}
local foliageChoice = 1
for idx, f in ipairs(foliage) do
    table.insert(foliageChoices, f.name)
    if f.name == "meadow" then
        foliageChoice = idx
    end
end

-- Start ground type per fieldId, from map/config/fields.xml.
local function loadFieldGround()
    local out = {}
    local path = mapDir .. "config/fields.xml"
    if fileExists ~= nil and not fileExists(path) then
        print("  fields.xml not found at " .. path .. "; using the most common ground type inside each field")
        return out
    end
    local byName = {}
    for v, name in ipairs(GROUND_TYPES) do
        byName[string.lower(name)] = v
    end
    local xml = loadXMLFile("manvelFieldsXml", path)
    if xml == nil or xml == 0 then
        print("  couldn't read " .. path .. "; using the most common ground type inside each field")
        return out
    end
    local i = 0
    while true do
        local key = string.format("map.fields.field(%d)", i)
        local id = getXMLInt(xml, key .. "#fieldId")
        if id == nil then
            break
        end
        local t = getXMLString(xml, key .. ".ground#type")
        if t ~= nil then
            out[id] = byName[string.lower(string.gsub(t, "_", ""))]
        end
        i = i + 1
    end
    delete(xml)
    return out
end

local function isSpline(id)
    return id ~= 0 and getHasClassId(id, ClassIds.SHAPE) and getGeometry(id) ~= 0
        and getHasClassId(getGeometry(id), ClassIds.SPLINE)
end

local function collectSplines(id, list)
    if isSpline(id) then
        table.insert(list, id)
    end
    for i = 0, getNumOfChildren(id) - 1 do
        collectSplines(getChildAt(id, i), list)
    end
end

local function findByName(id, name)
    if getName(id) == name then
        return id
    end
    for i = 0, getNumOfChildren(id) - 1 do
        local hit = findByName(getChildAt(id, i), name)
        if hit ~= 0 then
            return hit
        end
    end
    return 0
end

local function selectedSplines()
    local list = {}
    for i = 0, getNumSelected() - 1 do
        collectSplines(getSelection(i), list)
    end
    return list
end

-- Stations along a closed spline, without the duplicate end point.
local function sample(sp)
    local pts = {}
    local len = getSplineLength(sp)
    if len <= 0 then
        return pts
    end
    local n = math.max(3, math.ceil(len / STEP))
    for k = 0, n - 1 do
        local t = k / n
        local x, _, z = getSplinePosition(sp, t)
        local dx, _, dz = getSplineDirection(sp, t)
        local fl = math.sqrt(dx * dx + dz * dz)
        if fl > 0 then
            table.insert(pts, {x = x, z = z, fx = dx / fl, fz = dz / fl, s = k * len / n})
        end
    end
    return pts
end

local function pointInLoop(pts, x, z)
    local inside = false
    local n = #pts
    local j = n
    for i = 1, n do
        local a, b = pts[i], pts[j]
        if (a.z > z) ~= (b.z > z) and x < (b.x - a.x) * (z - a.z) / (b.z - a.z) + a.x then
            inside = not inside
        end
        j = i
    end
    return inside
end

-- +1 if the field's outside is to the right of travel, -1 if to the left.
local function outsideSign(sp, pts)
    local votes = 0
    local n = #pts
    for k = 1, 8 do
        local p = pts[math.max(1, math.floor(k * n / 9))]
        -- right of travel = (-fz, fx); X east, Z south
        if pointInLoop(pts, p.x - p.fz * 1.0, p.z + p.fx * 1.0) then
            votes = votes - 1
        else
            votes = votes + 1
        end
    end
    local sign = votes >= 0 and 1 or -1
    if string.find(getName(sp), "Hole", 1, true) then
        sign = -sign
    end
    return sign
end

local function makeWobble()
    local p1, p2, p3 = math.random() * 6.283, math.random() * 6.283, math.random() * 6.283
    return function(s)
        return (math.sin(s * 6.283 / 7 + p1) * 0.5 + math.sin(s * 6.283 / 13 + p2) * 0.3
            + math.sin(s * 6.283 / 29 + p3) * 0.2)
    end
end

-- Segment index over every field edge, for the neighbour test.
local function buildGrid(loops)
    local grid = {}
    for li, L in ipairs(loops) do
        local pts = L.pts
        local n = #pts
        for i = 1, n do
            local a, b = pts[i], pts[i % n + 1]
            local seg = {ax = a.x, az = a.z, bx = b.x, bz = b.z, loop = li, idx = i}
            local x0, x1 = math.floor(math.min(a.x, b.x) / GRID), math.floor(math.max(a.x, b.x) / GRID)
            local z0, z1 = math.floor(math.min(a.z, b.z) / GRID), math.floor(math.max(a.z, b.z) / GRID)
            for gx = x0, x1 do
                for gz = z0, z1 do
                    local key = gx * 100000 + gz
                    local cell = grid[key]
                    if cell == nil then
                        cell = {}
                        grid[key] = cell
                    end
                    table.insert(cell, seg)
                end
            end
        end
    end
    return grid
end

-- Distance along the ray (ox, oz) + t * (dx, dz), 0 < t <= maxT, to the
-- nearest field edge, ignoring the few segments right beside the start.
local function rayHit(grid, loopIdx, stIdx, nSt, ox, oz, dx, dz, maxT)
    local best = maxT
    local ex, ez = ox + dx * maxT, oz + dz * maxT
    local x0, x1 = math.floor(math.min(ox, ex) / GRID), math.floor(math.max(ox, ex) / GRID)
    local z0, z1 = math.floor(math.min(oz, ez) / GRID), math.floor(math.max(oz, ez) / GRID)
    for gx = x0, x1 do
        for gz = z0, z1 do
            local cell = grid[gx * 100000 + gz]
            if cell ~= nil then
                for _, s in ipairs(cell) do
                    local near = false
                    if s.loop == loopIdx then
                        local di = math.abs(s.idx - stIdx)
                        near = math.min(di, nSt - di) <= 3
                    end
                    if not near then
                        local sx, sz = s.bx - s.ax, s.bz - s.az
                        local den = dx * sz - dz * sx
                        if math.abs(den) > 1e-9 then
                            local qx, qz = s.ax - ox, s.az - oz
                            local t = (qx * sz - qz * sx) / den
                            local u = (qx * dz - qz * dx) / den
                            if t > 0.25 and t < best and u >= 0 and u <= 1 then
                                best = t
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- Rectangle from d1 to d2 out along the outward vector (ox, oz), 2h long.
local function paintCell(mod, p, ox, oz, h, d1, d2, value)
    local aX = p.x + d1 * ox - h * p.fx
    local aZ = p.z + d1 * oz - h * p.fz
    local bX = p.x + d2 * ox - h * p.fx
    local bZ = p.z + d2 * oz - h * p.fz
    local cX = aX + 2 * h * p.fx
    local cZ = aZ + 2 * h * p.fz
    mod:setParallelogramWorldCoords(aX, aZ, bX, bZ, cX, cZ, DensityCoordType.POINT_POINT_POINT)
    mod:executeSet(value)
end

local function gatherLoops(targets)
    -- Every field edge counts as a neighbour, selected or not.
    local all = {}
    local group = findByName(getRootNode(), "fieldEdgeSplines")
    if group ~= 0 then
        collectSplines(group, all)
    else
        print("No fieldEdgeSplines group found; only the selected splines count as neighbours.")
        all = targets
    end
    local loops, loopOf = {}, {}
    for _, sp in ipairs(all) do
        table.insert(loops, {sp = sp, pts = sample(sp)})
        loopOf[sp] = #loops
    end
    for _, sp in ipairs(targets) do
        if loopOf[sp] == nil then
            table.insert(loops, {sp = sp, pts = sample(sp)})
            loopOf[sp] = #loops
        end
    end
    return loops, loopOf
end


-- Exact outline of a spline from its control points (world coords).
local function cvRing(sp)
    local ring = {}
    for i = 0, getSplineNumOfCV(sp) - 1 do
        local x, _, z = getSplineCV(sp, i)
        table.insert(ring, {x = x, z = z})
    end
    return ring
end

-- Even-odd spans per terrainDetail row over all loops of one field, so
-- holes drop out by themselves. Row k covers z from -half + k*SOIL_PX.
local function buildSpans(rings, half)
    local zmin, zmax = math.huge, -math.huge
    for _, ring in ipairs(rings) do
        for _, p in ipairs(ring) do
            zmin = math.min(zmin, p.z)
            zmax = math.max(zmax, p.z)
        end
    end
    local spans = {}
    if zmin > zmax then
        return spans, 0, -1
    end
    local k0 = math.floor((zmin + half) / SOIL_PX)
    local k1 = math.floor((zmax + half) / SOIL_PX)
    for k = k0, k1 do
        local zc = -half + (k + 0.5) * SOIL_PX
        local xs = {}
        for _, ring in ipairs(rings) do
            local n = #ring
            for i = 1, n do
                local a, b = ring[i], ring[i % n + 1]
                if (a.z > zc) ~= (b.z > zc) then
                    table.insert(xs, a.x + (zc - a.z) * (b.x - a.x) / (b.z - a.z))
                end
            end
        end
        table.sort(xs)
        spans[k] = xs
    end
    return spans, k0, k1
end

local function isInside(spans, half, x, z)
    local xs = spans[math.floor((z + half) / SOIL_PX)]
    if xs == nil then
        return false
    end
    local c = 0
    for _, v in ipairs(xs) do
        if v < x then
            c = c + 1
        else
            break
        end
    end
    return c % 2 == 1
end

-- Most common ground type in a strip 1..4 m inside one loop.
local function majorityGround(mod, filter, pts, sign)
    local counts = {}
    for i = 1, #pts, SAMPLE_EVERY do
        local p = pts[i]
        local ox, oz = -p.fz * sign, p.fx * sign
        for v = 1, #GROUND_TYPES do
            filter:setValueCompareParams(DensityValueCompareType.EQUAL, v)
            local aX, aZ = p.x - 1 * ox - STEP * p.fx, p.z - 1 * oz - STEP * p.fz
            local bX, bZ = p.x - 4 * ox - STEP * p.fx, p.z - 4 * oz - STEP * p.fz
            mod:setParallelogramWorldCoords(aX, aZ, bX, bZ, aX + 2 * STEP * p.fx, aZ + 2 * STEP * p.fz,
                DensityCoordType.POINT_POINT_POINT)
            local _, num = mod:executeGet(filter)
            counts[v] = (counts[v] or 0) + (num or 0)
        end
    end
    local best, bestN = nil, 0
    for v, c in pairs(counts) do
        if c > bestN then
            best, bestN = v, c
        end
    end
    return best
end

local function foliageMod(f)
    local plane = getTerrainDataPlaneByName(terrain, f.name)
    if plane == nil or plane == 0 then
        print("  no data plane for " .. f.name .. ", skipped")
        return nil
    end
    return DensityMapModifier.new(plane, 0, f.stateChannels)
end

-- Farmland under most of the field (fields.xml fieldId = farmland id),
-- read from the "farmlands" info layer the way FarmlandManager does.
local function farmlandOf(spans, k0, k1, half)
    if getInfoLayerFromTerrain == nil then
        return nil
    end
    local layer = getInfoLayerFromTerrain(terrain, "farmlands")
    if layer == nil or layer == 0 then
        return nil
    end
    local w, h = getBitVectorMapSize(layer)
    local votes = {}
    for k = k0, k1, 8 do
        local xs = spans[k]
        if xs ~= nil then
            local z = -half + (k + 0.5) * SOIL_PX
            for j = 1, #xs - 1, 2 do
                local x = (xs[j] + xs[j + 1]) / 2
                local id = getBitVectorMapPoint(layer, math.floor(w * (x + half) / (2 * half)),
                    math.floor(h * (z + half) / (2 * half)), 0, 8)
                if id ~= nil and id > 0 then
                    votes[id] = (votes[id] or 0) + 1
                end
            end
        end
    end
    local best, bestN = nil, 0
    for id, c in pairs(votes) do
        if c > bestN then
            best, bestN = id, c
        end
    end
    return best
end

local function fieldNameOf(sp)
    return string.match(getName(sp), "^(.-)Edge")
end

local function run(dryRun)
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    if DensityMapFilter == nil or DensityValueCompareType == nil then
        print("ERROR: DensityMapFilter isn't available in this GIANTS Editor; nothing done.")
        return
    end
    local detail = getTerrainDataPlaneByName(terrain, "terrainDetail")
    if detail == nil or detail == 0 then
        print("ERROR: no terrainDetail data plane.")
        return
    end
    local half = getTerrainSize(terrain) / 2

    local targets = selectedSplines()
    if #targets == 0 then
        print("Select the fieldEdgeSplines group (or some of its splines) first.")
        return
    end
    local loops, loopOf = gatherLoops(targets)
    local grid = buildGrid(loops)

    -- Whole fields: every loop of every field that has a selected spline.
    local wanted, order = {}, {}
    for _, sp in ipairs(targets) do
        local name = fieldNameOf(sp)
        if name ~= nil and wanted[name] == nil then
            wanted[name] = {}
            table.insert(order, name)
        end
    end
    for li, L in ipairs(loops) do
        local name = fieldNameOf(L.sp)
        if name ~= nil and wanted[name] ~= nil then
            table.insert(wanted[name], li)
        end
    end

    local startGround = loadFieldGround()
    local groundMod = DensityMapModifier.new(detail, 0, 4)
    local emptyOnly = DensityMapFilter.new(groundMod)
    emptyOnly:setValueCompareParams(DensityValueCompareType.EQUAL, 0)
    local countFilter = DensityMapFilter.new(groundMod)
    local soilClearMod = DensityMapModifier.new(detail, 0, 13)

    local meadowMod, clearMods = nil, {}
    if not dryRun then
        meadowMod = foliageMod(foliage[foliageChoice])
        if insideClear > 0 then
            for _, f in ipairs(foliage) do
                if GROUND_COVER[f.name] then
                    local m = foliageMod(f)
                    if m ~= nil then
                        table.insert(clearMods, m)
                    end
                end
            end
        end
    end

    local layer = layerChoice - 1
    local okKinds = KINDS[kindChoice].ok
    local maxOut = math.max(textureWidth, meadowWidth) + outerWander

    local function groundOk(x, z)
        if okKinds == nil then
            return true
        end
        local y = getTerrainHeightAtWorldPos(terrain, x, 0, z)
        local _, _, _, _, u = getTerrainAttributesAtWorldPos(terrain, x, y, z, true, true, true, true, false)
        return u ~= nil and okKinds[math.floor(u + 0.5)] == true
    end

    local total = {fields = 0, filled = 0, texture = 0, meadow = 0}
    local done = {}  -- texture pixels, shared across fields

    for _, name in ipairs(order) do
        local lis = wanted[name]
        local rings = {}
        for _, li in ipairs(lis) do
            table.insert(rings, cvRing(loops[li].sp))
        end
        local spans, k0, k1 = buildSpans(rings, half)

        -- Per loop: outward vectors and band ends, shared by every step.
        local plans = {}
        for _, li in ipairs(lis) do
            local L = loops[li]
            local pts = L.pts
            local n = #pts
            if n >= 3 then
                local sign = outsideSign(L.sp, pts)
                local wob = makeWobble()
                local st = {}
                for i, p in ipairs(pts) do
                    local ox, oz = -p.fz * sign, p.fx * sign
                    local prev, nxt = pts[(i - 2) % n + 1], pts[i % n + 1]
                    local gap = math.max(math.sqrt((p.x - prev.x) ^ 2 + (p.z - prev.z) ^ 2),
                        math.sqrt((nxt.x - p.x) ^ 2 + (nxt.z - p.z) ^ 2))
                    local turn = prev.fx * nxt.fx + prev.fz * nxt.fz
                    local w = outerWander * wob(p.s)
                    local hit = rayHit(grid, li, i, n, p.x, p.z, ox, oz, maxOut)
                    st[i] = {
                        p = p, ox = ox, oz = oz, gap = gap,
                        h = gap / 2 + (turn > 0.94 and 0.25 or 0.05),
                        tex = math.max(0, math.min(textureWidth + w, hit)),
                        mead = math.max(0, math.min(meadowWidth + w, hit)),
                    }
                end
                table.insert(plans, {li = li, sign = sign, pts = pts, st = st})
            end
        end

        -- Ground type for this field.
        local value, source = nil, nil
        if groundChoice > 1 then
            value, source = groundChoice - 1, "picked"
        else
            local id = farmlandOf(spans, k0, k1, half)
            if id ~= nil and startGround[id] ~= nil then
                value, source = startGround[id], string.format("fields.xml fieldId %d", id)
            else
                for _, pl in ipairs(plans) do
                    if not string.find(getName(loops[pl.li].sp), "Hole", 1, true) then
                        value = majorityGround(groundMod, countFilter, pl.pts, pl.sign)
                        source = "most common inside"
                        break
                    end
                end
            end
        end

        -- 1. Field soil outside the edge.
        if clearChoice == 1 and not dryRun then
            for _, pl in ipairs(plans) do
                for _, s in ipairs(pl.st) do
                    local outer = math.max(s.tex, s.mead)
                    if outer > 0 then
                        paintCell(soilClearMod, s.p, s.ox, s.oz, s.h, 0, outer, 0)
                    end
                end
            end
        end

        -- 2. Field soil inside, row by row.
        local filled = 0
        if value == nil then
            print("  " .. name .. ": no ground type (not in fields.xml, no soil inside); soil left alone")
        else
            for k = k0, k1 do
                local xs = spans[k]
                if xs ~= nil then
                    local z0 = -half + k * SOIL_PX
                    for j = 1, #xs - 1, 2 do
                        local xa, xb = xs[j], xs[j + 1]
                        if xb > xa then
                            groundMod:setParallelogramWorldCoords(xa, z0, xb, z0, xa, z0 + SOIL_PX,
                                DensityCoordType.POINT_POINT_POINT)
                            if soilMode == 1 then
                                local _, num = groundMod:executeGet(emptyOnly)
                                num = num or 0
                                filled = filled + num
                                if not dryRun and num > 0 then
                                    groundMod:executeSet(value, emptyOnly)
                                end
                            else
                                countFilter:setValueCompareParams(DensityValueCompareType.NOTEQUAL, value)
                                local _, num = groundMod:executeGet(countFilter)
                                num = num or 0
                                filled = filled + num
                                if not dryRun and num > 0 then
                                    groundMod:executeSet(value)
                                end
                            end
                        end
                    end
                end
            end
        end

        -- 3. Texture band: every 1 m pixel that reaches outside the field.
        local texPx = 0
        for _, pl in ipairs(plans) do
            for _, s in ipairs(pl.st) do
                local p, outer = s.p, s.tex
                local scatter = math.min(edgeScatter, outer)
                local d = -0.75
                while d <= outer + 1e-6 do
                    local px = math.floor(p.x + s.ox * d)
                    local pz = math.floor(p.z + s.oz * d)
                    local key = (px + 8192) * 20000 + (pz + 8192)
                    if not done[key] then
                        local out = not isInside(spans, half, px + 0.5, pz + 0.5)
                            or not isInside(spans, half, px + 0.01, pz + 0.01)
                            or not isInside(spans, half, px + 0.99, pz + 0.01)
                            or not isInside(spans, half, px + 0.01, pz + 0.99)
                            or not isInside(spans, half, px + 0.99, pz + 0.99)
                        if out then
                            done[key] = true
                            local paint = true
                            local fromOuter = outer - math.max(d, 0)
                            if scatter > 0 and fromOuter < scatter and math.random() >= fromOuter / scatter then
                                paint = false
                            end
                            if paint and groundOk(px + 0.5, pz + 0.5) then
                                if not dryRun then
                                    local cx, cz = px + 0.5, pz + 0.5
                                    local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
                                    setTerrainLayerAtWorldPos(terrain, layer, cx, y, cz, 128.0)
                                end
                                texPx = texPx + 1
                            end
                        end
                    end
                    d = d + STEP
                end
            end
        end

        -- 4. Meadow strip.
        local meadowCells = 0
        for _, pl in ipairs(plans) do
            for _, s in ipairs(pl.st) do
                local d = 0
                while d < s.mead - 1e-6 do
                    local d2 = math.min(d + CELL, s.mead)
                    local mid = (d + d2) / 2
                    if groundOk(s.p.x + s.ox * mid, s.p.z + s.oz * mid) then
                        if meadowMod ~= nil then
                            paintCell(meadowMod, s.p, s.ox, s.oz, s.h, d, d2, paintState)
                        end
                        meadowCells = meadowCells + 1
                    end
                    d = d2
                end
            end
        end

        -- 5. Ground cover cleared just inside the edge.
        if insideClear > 0 then
            for _, pl in ipairs(plans) do
                for _, s in ipairs(pl.st) do
                    for _, m in ipairs(clearMods) do
                        paintCell(m, s.p, s.ox, s.oz, s.gap / 2 + 0.25, -insideClear, 0, 0)
                    end
                end
            end
        end

        print(string.format("  %s: %s (%s), soil %s %d px; texture %d px; meadow %d cells",
            name, value and GROUND_TYPES[value] or "-", source or "-",
            dryRun and "would set" or "set", filled, texPx, meadowCells))
        total.fields = total.fields + 1
        total.filled = total.filled + filled
        total.texture = total.texture + texPx
        total.meadow = total.meadow + meadowCells
    end

    print(string.format("%s: %d field(s). Soil %d px (%.2f ha), %s %d texture px, meadow %d cells (%s state %d), texture band %.1f m, meadow strip %.1f m (+/- %.1f m wander).",
        dryRun and "Dry run" or "Fix done", total.fields, total.filled, total.filled * SOIL_PX * SOIL_PX / 10000,
        layerNames[layerChoice] or "?", total.texture, total.meadow, foliage[foliageChoice].name, paintState,
        textureWidth, meadowWidth, outerWander))
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Fix Field Edge by Spline")
local borderSizer = UIRowLayoutSizer.new()
UIPanel.new(frameSizer, borderSizer)
local rowSizer = UIRowLayoutSizer.new()
UIPanel.new(borderSizer, rowSizer, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)

local function floatRow(label, value, minV, maxV, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local slider = UIFloatSlider.new(sizer, value, minV, maxV)
    slider:setOnChangeCallback(callback)
end

local function choiceRow(label, choices, default, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local c = UIChoice.new(sizer, choices, default - 1, -1, 280, -1)
    c:setOnChangeCallback(callback)
end

local kindLabels = {}
for _, k in ipairs(KINDS) do
    table.insert(kindLabels, k.label)
end

choiceRow("Field soil inside: ground type", groundChoices, groundChoice, function(v) groundChoice = v end)
choiceRow("Field soil inside: mode", SOIL_MODES, soilMode, function(v) soilMode = v end)
choiceRow("Field soil outside", CLEAR_CHOICES, clearChoice, function(v) clearChoice = v end)
choiceRow("Texture outside", layerNames, layerChoice, function(v) layerChoice = v end)
floatRow("Texture band width (m)", textureWidth, 0, 20, function(v) textureWidth = v end)
choiceRow("Meadow strip foliage", foliageChoices, foliageChoice, function(v) foliageChoice = v end)

local stateSizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, stateSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(stateSizer, "Meadow state", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local stateSlider = UIIntSlider.new(stateSizer, paintState, 1, 15)
stateSlider:setOnChangeCallback(function(v) paintState = v end)

floatRow("Meadow strip width (m)", meadowWidth, 0, 20, function(v) meadowWidth = v end)
floatRow("Outer edge wander (m)", outerWander, 0, 3, function(v) outerWander = v end)
floatRow("Texture edge scatter (m)", edgeScatter, 0, 5, function(v) edgeScatter = v end)
choiceRow("Only paint outside where ground is", kindLabels, kindChoice, function(v) kindChoice = v end)
floatRow("Clear ground cover inside the edge (m)", insideClear, 0, 3, function(v) insideClear = v end)

UIButton.new(rowSizer, "Dry run (count only, writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Fix selected fields", function() run(false) end)
myFrame:showWindow()
