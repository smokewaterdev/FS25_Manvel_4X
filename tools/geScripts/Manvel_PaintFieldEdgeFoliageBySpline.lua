-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Paint Field Edge Foliage by Spline
-- Description: Paints a foliage band (meadow by default) on the outside of the selected field-edge splines, from the crop edge out to a set width, stopping at neighbouring fields.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Uses the closed splines from tools/fieldEdges/build_edge_splines.py, which
  sit exactly on every field edge (group "fieldEdgeSplines"). Select that
  group, or any of its splines, and press Paint. "Dry run" counts what a run
  would do and writes nothing.

  - Outside: worked out per spline, so it doesn't matter which way a loop
    runs. For a hole loop (field21EdgeHole1) the outside of the field is the
    inside of the loop.
  - Band: from the crop edge out to "Band width", painted in 0.5 m cells.
    The crop-side edge is exact; the outer edge wanders in and out by up to
    "Outer edge wander" so it doesn't read as a ruler line.
  - Neighbours: the band stops where it reaches any other field edge spline
    in the fieldEdgeSplines group (selected or not), so a narrow gap between
    two fields fills from one crop edge to the other and never crosses into
    the next field. Concave fields stop at their own far edge the same way.
  - Ground filter: each cell is painted only if the terrain under it is the
    chosen kind (5th layer attribute, as in Manvel_PaintRoadTextureBySpline:
    1 mud, 2 grass and forest floor, 6 gravel, 7 asphalt/concrete). The
    default, grass only, keeps meadow off roads and yards.
  - Inside clear (optional): after painting, removes ground cover (meadow,
    grass, deco, weeds, stones) from a strip just inside the edge, for meadow
    that has crept into the field. Crop layers are never touched. 0.5 m also
    removes the few cells a band can paint across a tight corner (pole
    notches) into the field; without it a handful reach in up to ~0.5 m.
  - Field soil outside the edge (optional, untested): sets terrainDetail to
    0 in the band, so field soil that leaks past the polygon is cut back to
    the edge. Off by default; try it on one field first.

Script edits to density maps have no undo. Save or commit first; to throw a
run away, close GE without saving (or git checkout -- map/data/).
--]]

local labelWidth = 240.0

local bandWidth = 3.0
local outerWander = 0.5
local insideClear = 0.5
local paintState = 3
local STEP = 0.5   -- spacing of stations along the spline, m
local CELL = 0.5   -- width of each painted cell across the band, m
local GRID = 16    -- spatial hash cell for the neighbour test, m

local GROUND_COVER = {
    decoBush = true, decoFoliage = true, decoBushUS = true, meadow = true,
    forestPlants = true, waterPlants = true, grass = true, weed = true, stone = true,
}

local KINDS = {
    {label = "Grass and forest floor", ok = {[2] = true}},
    {label = "Grass, forest floor and mud", ok = {[1] = true, [2] = true}},
    {label = "Everything (no filter)", ok = nil},
}
local kindChoice = 1
local SOIL_CHOICES = {"Leave field soil alone", "Clear field soil in the band (untested)"}
local soilChoice = 1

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

-- Foliage type names and their state-channel counts, from map.i3d.
local foliage = {}
do
    local xml = loadXMLFile("manvelMapI3d", getSceneFilename())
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

local paintChoices = {}
local paintChoice = 1
for idx, f in ipairs(foliage) do
    table.insert(paintChoices, f.name)
    if f.name == "meadow" then
        paintChoice = idx
    end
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

local function modifierFor(terrain, f)
    local plane = getTerrainDataPlaneByName(terrain, f.name)
    if plane == nil or plane == 0 then
        print("  no data plane for " .. f.name .. ", skipped")
        return nil
    end
    return DensityMapModifier.new(plane, 0, f.stateChannels)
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

local function run(dryRun)
    local terrain = findTerrain()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local targets = selectedSplines()
    if #targets == 0 then
        print("Select the fieldEdgeSplines group (or some of its splines) first.")
        return
    end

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
    local grid = buildGrid(loops)

    local paintMod = nil
    local clearMods = {}
    local soilMod = nil
    if not dryRun then
        paintMod = modifierFor(terrain, foliage[paintChoice])
        if paintMod == nil then
            return
        end
        if insideClear > 0 then
            for _, f in ipairs(foliage) do
                if GROUND_COVER[f.name] then
                    local m = modifierFor(terrain, f)
                    if m ~= nil then
                        table.insert(clearMods, m)
                    end
                end
            end
        end
        if soilChoice == 2 then
            local plane = getTerrainDataPlaneByName(terrain, "terrainDetail")
            if plane == nil or plane == 0 then
                print("  no terrainDetail data plane; field soil left alone")
            else
                soilMod = DensityMapModifier.new(plane, 0, 13)
            end
        end
    end

    local okKinds = KINDS[kindChoice].ok
    local maxOut = bandWidth + outerWander
    local painted, wrongGround, stopped, cleared = 0, 0, 0, 0

    for _, sp in ipairs(targets) do
        local L = loops[loopOf[sp]]
        local pts = L.pts
        local n = #pts
        if n >= 3 then
            local sign = outsideSign(sp, pts)
            local wob = makeWobble()
            for i, p in ipairs(pts) do
                local ox, oz = -p.fz * sign, p.fx * sign
                local prev, nxt = pts[(i - 2) % n + 1], pts[i % n + 1]
                local gap = math.max(math.sqrt((p.x - prev.x) ^ 2 + (p.z - prev.z) ^ 2),
                    math.sqrt((nxt.x - p.x) ^ 2 + (nxt.z - p.z) ^ 2))
                -- Cells reach a little past their station so neighbours overlap,
                -- except where the edge turns: there a longer cell would poke
                -- across the corner into the field.
                local turn = prev.fx * nxt.fx + prev.fz * nxt.fz
                local h = gap / 2 + (turn > 0.94 and 0.25 or 0.05)
                local outer = math.max(0, bandWidth + outerWander * wob(p.s))
                local hit = rayHit(grid, loopOf[sp], i, n, p.x, p.z, ox, oz, maxOut)
                if hit < outer then
                    outer = hit
                    stopped = stopped + 1
                end

                if soilMod ~= nil and outer > 0 then
                    paintCell(soilMod, p, ox, oz, h, 0, outer, 0)
                end
                local d = 0
                while d < outer - 1e-6 do
                    local d2 = math.min(d + CELL, outer)
                    local ok = true
                    if okKinds ~= nil then
                        local mid = (d + d2) / 2
                        local cx, cz = p.x + ox * mid, p.z + oz * mid
                        local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
                        local _, _, _, _, u = getTerrainAttributesAtWorldPos(terrain, cx, y, cz, true, true, true, true, false)
                        ok = u ~= nil and okKinds[math.floor(u + 0.5)] == true
                    end
                    if ok then
                        if paintMod ~= nil then
                            paintCell(paintMod, p, ox, oz, h, d, d2, paintState)
                        end
                        painted = painted + 1
                    else
                        wrongGround = wrongGround + 1
                    end
                    d = d2
                end
            end
        end
    end

    -- Inside clear runs last, over every spline, so it also removes the odd
    -- cell that a band painted across a tight corner into a field.
    if insideClear > 0 then
        for _, sp in ipairs(targets) do
            local pts = loops[loopOf[sp]].pts
            local n = #pts
            if n >= 3 then
                local sign = outsideSign(sp, pts)
                for i, p in ipairs(pts) do
                    local ox, oz = -p.fz * sign, p.fx * sign
                    local prev, nxt = pts[(i - 2) % n + 1], pts[i % n + 1]
                    local gap = math.max(math.sqrt((p.x - prev.x) ^ 2 + (p.z - prev.z) ^ 2),
                        math.sqrt((nxt.x - p.x) ^ 2 + (nxt.z - p.z) ^ 2))
                    for _, m in ipairs(clearMods) do
                        paintCell(m, p, ox, oz, gap / 2 + 0.25, -insideClear, 0, 0)
                    end
                    cleared = cleared + 1
                end
            end
        end
    end

    print(string.format("%s: %d spline(s), %s state %d, band %.1f m (+/- %.1f m wander). Cells painted %d, skipped for ground kind %d; band stopped at a neighbouring field at %d stations%s%s.",
        dryRun and "Dry run" or "Paint done", #targets, foliage[paintChoice].name, paintState, bandWidth, outerWander,
        painted, wrongGround, stopped,
        insideClear > 0 and string.format("; ground cover cleared %.1f m inside the edge", insideClear) or "",
        soilMod ~= nil and "; field soil cleared in the band" or ""))
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Paint Field Edge Foliage by Spline")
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

local kindLabels = {}
for _, k in ipairs(KINDS) do
    table.insert(kindLabels, k.label)
end

floatRow("Band width from crop edge (m)", bandWidth, 0, 20, function(v) bandWidth = v end)
floatRow("Outer edge wander (m)", outerWander, 0, 3, function(v) outerWander = v end)
choiceRow("Paint foliage", paintChoices, paintChoice, function(v) paintChoice = v end)

local stateSizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, stateSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(stateSizer, "Foliage state", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local stateSlider = UIIntSlider.new(stateSizer, paintState, 1, 15)
stateSlider:setOnChangeCallback(function(v) paintState = v end)

choiceRow("Only paint where ground is", kindLabels, kindChoice, function(v) kindChoice = v end)
floatRow("Clear ground cover inside the edge (m)", insideClear, 0, 3, function(v) insideClear = v end)
choiceRow("Field soil outside the edge", SOIL_CHOICES, soilChoice, function(v) soilChoice = v end)

UIButton.new(rowSizer, "Dry run (count only, writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Paint selected field edge splines", function() run(false) end)
myFrame:showWindow()
