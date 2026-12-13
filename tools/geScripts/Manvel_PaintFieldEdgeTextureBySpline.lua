-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Paint Field Edge Texture by Spline
-- Description: Paints a terrain texture (grass by default) on the outside of the selected field-edge splines, from the crop edge out to a set width, stopping at neighbouring fields and leaving roads alone.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  The texture counterpart of Manvel_PaintFieldEdgeFoliageBySpline: same
  splines, same outside test, same neighbour stop. Uses the closed splines
  from tools/fieldEdges/build_edge_splines.py, which sit exactly on every
  field edge (group "fieldEdgeSplines"). Select that group, or any of its
  splines, and press Paint. "Dry run" counts what a run would do and writes
  nothing. "Probe" prints what the script reads outward from the first
  selected spline.

  - Outside: worked out per spline, so it doesn't matter which way a loop
    runs. For a hole loop (field21EdgeHole1) the outside of the field is the
    inside of the loop.
  - Band: from the crop edge out to "Band width". "Start offset" moves the
    inner edge: negative tucks the texture under the crop edge so no strip of
    old ground shows along it, positive leaves a gap.
  - Outer edge: wanders in and out by up to "Outer edge wander" along the
    field, and the last "Edge scatter" metres are painted with a falling
    probability, so the grass breaks up into what's beyond instead of ending
    on a ruler line. Both 0 = hard edge.
  - Neighbours: the band stops where it reaches any other field edge spline
    in the fieldEdgeSplines group (selected or not), so a narrow gap between
    two fields fills from one crop edge to the other and never crosses into
    the next field. Concave fields stop at their own far edge the same way.
  - Replace only: each pixel is painted only if its current ground is an
    allowed kind (5th layer attribute, as in Manvel_PaintRoadTextureBySpline:
    1 mud/dirt-gravel, 2 grass and forest floor, 3 sand, 6 gravel and
    moss-stones, 7 asphalt/concrete/rock). The default leaves gravel and hard
    surfaces alone, so roads, yards and approaches crossing the band keep
    their texture.
  - Field soil outside the edge (optional): field ground (terrainDetail:
    cultivated, plowed, sown...) draws on top of the terrain texture, so
    where it leaks past the spline no texture can cover it. "Clear field
    soil" sets terrainDetail to 0 from the spline out to the band's outer
    edge (whole band, ignoring the ground filter and scatter, still stopping
    at neighbouring fields). It never reaches inside the spline. Each
    savegame keeps its own copy of field soil, so this fixes new careers
    only.

  Terrain textures are 1 m per weight-map pixel here (4096 x 4096 over the
  4096 m map). Each pixel is painted at most once per run.

Script texture painting has no undo. Save or commit first; to throw a run
away, close GE without saving (or git checkout -- map/data/).
--]]

local labelWidth = 240.0

local bandWidth = 3.0
local startOffset = 0.0
local outerWander = 0.5
local edgeScatter = 1.0
local STEP = 0.5   -- spacing of stations along the spline, and of samples across the band, m
local GRID = 16    -- spatial hash cell for the neighbour test, m

local KINDS = {
    {label = "Anything but gravel and hard surfaces", ok = {[1] = true, [2] = true, [3] = true}},
    {label = "Mud and dirt-gravel only", ok = {[1] = true}},
    {label = "Grass and forest floor only", ok = {[2] = true}},
    {label = "Everything (no filter)", ok = nil},
}
local kindChoice = 1
local SOIL_CHOICES = {"Leave field soil alone", "Clear field soil in the band"}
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

local terrain = findTerrain()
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

-- Ground kind (5th layer attribute) and colour at the centre of a 1 m pixel.
local function groundAt(px, pz)
    local cx, cz = px + 0.5, pz + 0.5
    local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
    local r, g, b, _, u = getTerrainAttributesAtWorldPos(terrain, cx, y, cz, true, true, true, true, false)
    return u, r, g, b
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

local function run(dryRun)
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local targets = selectedSplines()
    if #targets == 0 then
        print("Select the fieldEdgeSplines group (or some of its splines) first.")
        return
    end
    local loops, loopOf = gatherLoops(targets)
    local grid = buildGrid(loops)

    local layer = layerChoice - 1
    local okKinds = KINDS[kindChoice].ok
    local maxOut = bandWidth + outerWander
    local done = {}
    local painted, wrongGround, scattered, stopped, soilCells = 0, 0, 0, 0, 0

    local soilMod = nil
    if soilChoice == 2 and not dryRun then
        local plane = getTerrainDataPlaneByName(terrain, "terrainDetail")
        if plane == nil or plane == 0 then
            print("  no terrainDetail data plane; field soil left alone")
        else
            soilMod = DensityMapModifier.new(plane, 0, 13)
        end
    end

    for _, sp in ipairs(targets) do
        local pts = loops[loopOf[sp]].pts
        local n = #pts
        if n >= 3 then
            local sign = outsideSign(sp, pts)
            local wob = makeWobble()
            for i, p in ipairs(pts) do
                local ox, oz = -p.fz * sign, p.fx * sign
                local outer = math.max(0, bandWidth + outerWander * wob(p.s))
                local hit = rayHit(grid, loopOf[sp], i, n, p.x, p.z, ox, oz, maxOut)
                if hit < outer then
                    outer = hit
                    stopped = stopped + 1
                end
                if soilChoice == 2 and outer > 0 then
                    -- Cells reach a little past their station so neighbours
                    -- overlap, except where the edge turns: there a longer
                    -- cell would poke across the corner into the field.
                    local prev, nxt = pts[(i - 2) % n + 1], pts[i % n + 1]
                    local gap = math.max(math.sqrt((p.x - prev.x) ^ 2 + (p.z - prev.z) ^ 2),
                        math.sqrt((nxt.x - p.x) ^ 2 + (nxt.z - p.z) ^ 2))
                    local turn = prev.fx * nxt.fx + prev.fz * nxt.fz
                    local h = gap / 2 + (turn > 0.94 and 0.25 or 0.05)
                    if soilMod ~= nil then
                        paintCell(soilMod, p, ox, oz, h, 0, outer, 0)
                    end
                    soilCells = soilCells + 1
                end
                local scatter = math.min(edgeScatter, math.max(0, outer - startOffset))
                local d = startOffset
                while d <= outer + 1e-6 do
                    local px = math.floor(p.x + ox * d)
                    local pz = math.floor(p.z + oz * d)
                    local k = (px + 8192) * 20000 + (pz + 8192)
                    if not done[k] then
                        done[k] = true
                        local paint = true
                        local fromOuter = outer - d
                        if scatter > 0 and fromOuter < scatter and math.random() >= fromOuter / scatter then
                            paint = false
                            scattered = scattered + 1
                        end
                        if paint and okKinds ~= nil then
                            local u = groundAt(px, pz)
                            if not (u ~= nil and okKinds[math.floor(u + 0.5)] == true) then
                                paint = false
                                wrongGround = wrongGround + 1
                            end
                        end
                        if paint then
                            if not dryRun then
                                local cx, cz = px + 0.5, pz + 0.5
                                local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
                                setTerrainLayerAtWorldPos(terrain, layer, cx, y, cz, 128.0)
                            end
                            painted = painted + 1
                        end
                    end
                    d = d + STEP
                end
            end
        end
    end

    print(string.format("%s: %d spline(s), %s, band %.1f m from %.1f m (+/- %.1f m wander, %.1f m scatter). Pixels painted %d, left alone for ground kind %d, thinned by edge scatter %d; band stopped at a neighbouring field at %d stations%s.",
        dryRun and "Dry run" or "Paint done", #targets, layerNames[layerChoice] or "?", bandWidth, startOffset,
        outerWander, edgeScatter, painted, wrongGround, scattered, stopped,
        soilChoice == 2 and string.format("; field soil cleared at %d stations", soilCells) or ""))
end

local function probe()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local targets = selectedSplines()
    if #targets == 0 then
        print("Select a field edge spline first.")
        return
    end
    local sp = targets[1]
    local pts = sample(sp)
    if #pts < 3 then
        print("Spline too short: " .. getName(sp))
        return
    end
    local sign = outsideSign(sp, pts)
    print("Ground outward from the crop edge of " .. getName(sp) .. " (kind = 5th layer attribute; 1 mud, 2 grass, 3 sand, 6 gravel, 7 hard):")
    local every = math.max(1, math.floor(#pts / 10))
    for i = 1, #pts, every do
        local p = pts[i]
        local ox, oz = -p.fz * sign, p.fx * sign
        local line = string.format("  %6.1f m along:", p.s)
        for _, d in ipairs({-0.5, 0.5, 1.5, 2.5, 4.0}) do
            local u = groundAt(math.floor(p.x + ox * d), math.floor(p.z + oz * d))
            line = line .. string.format("   %+.1f m kind %s", d, tostring(u))
        end
        print(line)
    end
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Paint Field Edge Texture by Spline")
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

choiceRow("Paint texture", layerNames, layerChoice, function(v) layerChoice = v end)
floatRow("Band width from crop edge (m)", bandWidth, 0, 20, function(v) bandWidth = v end)
floatRow("Start offset (m, negative = under the crop edge)", startOffset, -2, 2, function(v) startOffset = v end)
floatRow("Outer edge wander (m)", outerWander, 0, 3, function(v) outerWander = v end)
floatRow("Edge scatter (m)", edgeScatter, 0, 5, function(v) edgeScatter = v end)
choiceRow("Replace only", kindLabels, kindChoice, function(v) kindChoice = v end)
choiceRow("Field soil outside the edge", SOIL_CHOICES, soilChoice, function(v) soilChoice = v end)

UIButton.new(rowSizer, "Probe ground outward from first selected spline", probe)
UIButton.new(rowSizer, "Dry run (count only, writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Paint selected field edge splines", function() run(false) end)
myFrame:showWindow()
