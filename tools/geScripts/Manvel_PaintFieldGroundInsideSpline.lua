-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Paint Field Ground Inside Spline
-- Description: Fills field soil (terrainDetail ground type) in a strip just inside the selected field-edge splines, only where there is none, so the field ground reaches the edge without stair-step notches.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  The inside counterpart of the field-edge texture script's "Clear field
  soil": that one cuts field soil back to the spline from outside, this one
  fills it up to the spline from inside. Uses the closed splines from
  tools/fieldEdges/build_edge_splines.py (group "fieldEdgeSplines"). Select
  that group, or any of its splines, and press Fill. "Dry run" reports the
  ground type it would use and how many empty pixels it would fill.

  - Inside: worked out per spline, as in the other field-edge scripts. For a
    hole loop (field21EdgeHole1) the field is outside the loop.
  - Strip: from the spline in to "Strip depth", stopping at the field's own
    far edge or any other field edge, so a narrow neck of a field is never
    filled across and out the other side.
  - Only empty pixels: a pixel is filled only if it has no ground type at
    all. Existing field soil, whatever its state, is never changed, so this
    only plugs notches and gaps; it can't make the edge worse.
  - Ground type: "Match the field" counts the ground types a few metres
    inside each spline and uses the most common one (each spline on its
    own). Or pick one from the list (fieldGround.xml values 1..15).
  - Only the ground type is written. Angle, spray and water stay 0, as on
    every empty pixel; fields.xml starts every field at angle 0. No crop is
    planted in the filled pixels.

  In game, a new career sets each field listed in map/config/fields.xml to
  its start state over the field polygon, so this mostly matters for how the
  edge looks in GE and for fields not in fields.xml. Each savegame keeps its
  own field soil: existing careers are not affected.

Script density-map edits have no undo. Save or commit first; to throw a run
away, close GE without saving (or git checkout -- map/data/).
--]]

local labelWidth = 240.0

local stripDepth = 2.0
local STEP = 0.5   -- spacing of stations along the spline, m
local GRID = 16    -- spatial hash cell for the neighbour test, m
local SAMPLE_EVERY = 20  -- stations between ground-type samples for "Match the field"

local GROUND_TYPES = {
    "stubbleTillage", "cultivated", "seedbed", "plowed", "rolledSeedbed", "ridge", "sown",
    "directSown", "planted", "ridgeSown", "rollerLines", "harvestReady", "harvestReadyOther",
    "grass", "grassCut",
}
local groundChoices = {"Match the field (most common inside)"}
for v, name in ipairs(GROUND_TYPES) do
    table.insert(groundChoices, string.format("%d %s", v, name))
end
local groundChoice = 1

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

-- Most common ground type in a strip 1..4 m inside the field, sampled
-- every SAMPLE_EVERY stations. Returns nil if the strip has no field soil.
local function majorityGround(mod, filter, pts, sign)
    local counts = {}
    local n = #pts
    for i = 1, n, SAMPLE_EVERY do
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

local function run(dryRun)
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    if DensityMapFilter == nil or DensityValueCompareType == nil then
        print("ERROR: DensityMapFilter isn't available in this GIANTS Editor; nothing done.")
        return
    end
    local plane = getTerrainDataPlaneByName(terrain, "terrainDetail")
    if plane == nil or plane == 0 then
        print("ERROR: no terrainDetail data plane.")
        return
    end
    local targets = selectedSplines()
    if #targets == 0 then
        print("Select the fieldEdgeSplines group (or some of its splines) first.")
        return
    end
    local loops, loopOf = gatherLoops(targets)
    local grid = buildGrid(loops)

    -- Ground type channels only (fieldGround.xml: firstChannel 0, numChannels 4).
    local mod = DensityMapModifier.new(plane, 0, 4)
    local emptyOnly = DensityMapFilter.new(mod)
    emptyOnly:setValueCompareParams(DensityValueCompareType.EQUAL, 0)
    local countFilter = DensityMapFilter.new(mod)

    local filled, splinesDone, noSoil = 0, 0, 0
    for _, sp in ipairs(targets) do
        local pts = loops[loopOf[sp]].pts
        local n = #pts
        if n >= 3 then
            local sign = outsideSign(sp, pts)
            local value = groundChoice - 1
            if groundChoice == 1 then
                value = majorityGround(mod, countFilter, pts, sign)
            end
            if value == nil then
                print("  " .. getName(sp) .. ": no field soil found inside, skipped")
                noSoil = noSoil + 1
            else
                local before = 0
                for i, p in ipairs(pts) do
                    local ox, oz = -p.fz * sign, p.fx * sign
                    local depth = rayHit(grid, loopOf[sp], i, n, p.x, p.z, -ox, -oz, stripDepth)
                    local prev, nxt = pts[(i - 2) % n + 1], pts[i % n + 1]
                    local gap = math.max(math.sqrt((p.x - prev.x) ^ 2 + (p.z - prev.z) ^ 2),
                        math.sqrt((nxt.x - p.x) ^ 2 + (nxt.z - p.z) ^ 2))
                    local turn = prev.fx * nxt.fx + prev.fz * nxt.fz
                    local h = gap / 2 + (turn > 0.94 and 0.25 or 0.05)
                    mod:setParallelogramWorldCoords(
                        p.x - depth * ox - h * p.fx, p.z - depth * oz - h * p.fz,
                        p.x - h * p.fx, p.z - h * p.fz,
                        p.x - depth * ox + h * p.fx, p.z - depth * oz + h * p.fz,
                        DensityCoordType.POINT_POINT_POINT)
                    local _, num = mod:executeGet(emptyOnly)
                    before = before + (num or 0)
                    if not dryRun and (num or 0) > 0 then
                        mod:executeSet(value, emptyOnly)
                    end
                end
                print(string.format("  %s: %s, %s%d empty pixels", getName(sp), GROUND_TYPES[value],
                    dryRun and "would fill about " or "filled about ", before))
                filled = filled + before
                splinesDone = splinesDone + 1
            end
        end
    end
    print(string.format("%s: %d spline(s), strip %.1f m, %d empty pixels%s%s.",
        dryRun and "Dry run" or "Fill done", splinesDone, stripDepth, filled,
        " (about: overlapping cells are counted more than once)",
        noSoil > 0 and string.format("; %d spline(s) skipped with no field soil inside", noSoil) or ""))
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Paint Field Ground Inside Spline")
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
    local c = UIChoice.new(sizer, choices, default - 1, -1, 260, -1)
    c:setOnChangeCallback(callback)
end

choiceRow("Ground type", groundChoices, groundChoice, function(v) groundChoice = v end)
floatRow("Strip depth inside the edge (m)", stripDepth, 0.5, 5, function(v) stripDepth = v end)

UIButton.new(rowSizer, "Dry run (count only, writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Fill selected field edge splines", function() run(false) end)
myFrame:showWindow()
