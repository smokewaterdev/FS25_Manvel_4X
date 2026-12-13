-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Trim Field to Edited Spline
-- Description: After you pull a field's edge spline in, clears the field soil left between the old outline and the new edge, repaints its texture, and rewrites the field's polygonPoints to match the spline.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
When to use it
  You moved a field's edge spline (fieldEdgeSplines/<field>Edge) inward,
  for example to take a corner of brush out of the field. That moves the
  edge, but two other things still hold the old shape:

  - the field soil already painted in the density map, and
  - the field's polygonPoints in map.i3d (fields/<field>/polygonPoints),
    which is the outline the game uses for the field. A new career also
    paints each field's start state over this polygon, so if it isn't
    updated the soil comes back under the brush in every new career.

How it works
  Select the edited edge spline (one field). The script finds the field
  node with the same name (field6Edge -> fields/field6) and works on the
  area that is inside the old polygon but outside the new spline:

  1. Field soil there is cleared (terrainDetail set to 0).
  2. Its terrain texture is repainted with the chosen layer (GRASS by
     default), or left alone.
  3. The field's polygonPoints are rebuilt from the spline's control
     points, with points on straight runs dropped (tolerance below), so
     the outline stays small. Fields with more than one edge loop (holes)
     are skipped for this step: a polygon can't hold a hole.

  Brush, trees and other foliage are not touched. Crops aren't either:
  new careers plant the start crop over the polygon, which no longer
  covers the trimmed area.

  Afterwards run "Manvel Fix Field Edge by Spline" on the field as usual to
  finish the new edge (soil right up to it, texture band, meadow strip).

  Moving a spline outward is not handled: this only trims.

Script edits to density maps and textures have no undo. Save or commit
first; to throw a run away, close GE without saving.
--]]

local labelWidth = 240.0
local SOIL_PX = 0.25    -- terrainDetail pixel, m
local tolerance = 0.10  -- polygon simplification, m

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

local layerNames = {"(leave texture alone)"}
local layerChoice = 1
if terrain ~= 0 then
    for i = 0, getTerrainNumOfLayers(terrain) - 1 do
        local name = getTerrainLayerName(terrain, i)
        table.insert(layerNames, name)
        if name == "GRASS" then
            layerChoice = #layerNames
        end
    end
end

local POLY_CHOICES = {"Rewrite polygonPoints from the spline", "Leave polygonPoints alone"}
local polyChoice = 1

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

local function fieldNameOf(sp)
    return string.match(getName(sp), "^(.-)Edge")
end

-- Control points of a closed linear spline, world coords.
local function cvRing(sp)
    local ring = {}
    for i = 0, getSplineNumOfCV(sp) - 1 do
        local x, _, z = getSplineCV(sp, i)
        table.insert(ring, {x = x, z = z})
    end
    return ring
end

-- Even-odd crossings per terrainDetail row (row k covers z from -half + k*SOIL_PX).
local function rowCrossings(rings, zc)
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
    return xs
end

-- Intervals inside A but not inside B, both given as sorted crossing lists.
local function subtract(xa, xb)
    local out = {}
    for i = 1, #xa - 1, 2 do
        local lo, hi = xa[i], xa[i + 1]
        local cur = lo
        for j = 1, #xb - 1, 2 do
            local blo, bhi = xb[j], xb[j + 1]
            if bhi > cur and blo < hi then
                if blo > cur then
                    table.insert(out, {cur, math.min(blo, hi)})
                end
                cur = math.max(cur, bhi)
            end
            if cur >= hi then
                break
            end
        end
        if cur < hi then
            table.insert(out, {cur, hi})
        end
    end
    return out
end

local function insideRings(rings, x, z)
    local xs = rowCrossings(rings, z)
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

-- Douglas-Peucker on a closed ring: keeps corners, drops points on straight runs.
local function simplify(ring, tol)
    local n = #ring
    if n <= 4 then
        return ring
    end
    -- split at the point farthest from the first one so both halves are open runs
    local far, fd = 1, -1
    for i = 2, n do
        local dx, dz = ring[i].x - ring[1].x, ring[i].z - ring[1].z
        local d = dx * dx + dz * dz
        if d > fd then
            far, fd = i, d
        end
    end
    local keep = {}
    local function dp(i0, i1)
        local a, b = ring[i0], ring[((i1 - 1) % n) + 1]
        local vx, vz = b.x - a.x, b.z - a.z
        local len = math.sqrt(vx * vx + vz * vz)
        local best, bi = -1, nil
        for i = i0 + 1, i1 - 1 do
            local p = ring[((i - 1) % n) + 1]
            local d
            if len < 1e-9 then
                d = math.sqrt((p.x - a.x) ^ 2 + (p.z - a.z) ^ 2)
            else
                d = math.abs((p.x - a.x) * vz - (p.z - a.z) * vx) / len
            end
            if d > best then
                best, bi = d, i
            end
        end
        if bi ~= nil and best > tol then
            keep[((bi - 1) % n) + 1] = true
            dp(i0, bi)
            dp(bi, i1)
        end
    end
    keep[1] = true
    keep[far] = true
    dp(1, far)
    dp(far, n + 1)
    local out = {}
    for i = 1, n do
        if keep[i] then
            table.insert(out, ring[i])
        end
    end
    return out
end

local function run(dryRun)
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local detail = getTerrainDataPlaneByName(terrain, "terrainDetail")
    if detail == nil or detail == 0 then
        print("ERROR: no terrainDetail data plane.")
        return
    end
    local half = getTerrainSize(terrain) / 2

    local sel = {}
    for i = 0, getNumSelected() - 1 do
        collectSplines(getSelection(i), sel)
    end
    if #sel == 0 then
        print("Select the field's edited edge spline first.")
        return
    end
    local name = fieldNameOf(sel[1])
    if name == nil then
        print("ERROR: '" .. getName(sel[1]) .. "' isn't named <field>Edge...")
        return
    end
    for _, sp in ipairs(sel) do
        if fieldNameOf(sp) ~= name then
            print("ERROR: select splines of one field only (" .. name .. " and " .. tostring(fieldNameOf(sp)) .. ").")
            return
        end
    end

    -- Every edge loop of this field, selected or not.
    local loops = {}
    local group = findByName(getRootNode(), "fieldEdgeSplines")
    local all = {}
    if group ~= 0 then
        collectSplines(group, all)
    else
        all = sel
    end
    for _, sp in ipairs(all) do
        if fieldNameOf(sp) == name then
            table.insert(loops, sp)
        end
    end
    local newRings = {}
    for _, sp in ipairs(loops) do
        table.insert(newRings, cvRing(sp))
    end

    -- Old outline: the field's polygonPoints.
    local fields = findByName(getRootNode(), "fields")
    local fieldNode = fields ~= 0 and findByName(fields, name) or 0
    if fieldNode == 0 then
        print("ERROR: no field node '" .. name .. "' under 'fields'.")
        return
    end
    local pp = findByName(fieldNode, "polygonPoints")
    if pp == 0 or getNumOfChildren(pp) < 3 then
        print("ERROR: " .. name .. " has no polygonPoints.")
        return
    end
    local oldRing = {}
    for i = 0, getNumOfChildren(pp) - 1 do
        local x, _, z = getWorldTranslation(getChildAt(pp, i))
        table.insert(oldRing, {x = x, z = z})
    end
    local oldRings = {oldRing}

    local zmin, zmax = math.huge, -math.huge
    for _, p in ipairs(oldRing) do
        zmin = math.min(zmin, p.z)
        zmax = math.max(zmax, p.z)
    end

    -- 1. Field soil in the trimmed area.
    local soilClearMod = DensityMapModifier.new(detail, 0, 13)
    local trimmed = 0.0
    local rowsTouched = {}
    local k0 = math.floor((zmin + half) / SOIL_PX)
    local k1 = math.floor((zmax + half) / SOIL_PX)
    local xMinT, xMaxT, zMinT, zMaxT = math.huge, -math.huge, math.huge, -math.huge
    for k = k0, k1 do
        local z0 = -half + k * SOIL_PX
        local zc = z0 + SOIL_PX * 0.5
        local cut = subtract(rowCrossings(oldRings, zc), rowCrossings(newRings, zc))
        for _, iv in ipairs(cut) do
            local xa, xb = iv[1], iv[2]
            if xb - xa > 0.01 then
                trimmed = trimmed + (xb - xa) * SOIL_PX
                xMinT, xMaxT = math.min(xMinT, xa), math.max(xMaxT, xb)
                zMinT, zMaxT = math.min(zMinT, z0), math.max(zMaxT, z0 + SOIL_PX)
                if not dryRun then
                    soilClearMod:setParallelogramWorldCoords(xa, z0, xb, z0, xa, z0 + SOIL_PX,
                        DensityCoordType.POINT_POINT_POINT)
                    soilClearMod:executeSet(0)
                end
            end
        end
    end

    -- 2. Texture over the trimmed area, 1 m texture pixels whose centre is in it.
    local texPx = 0
    if layerChoice > 1 and trimmed > 0 then
        local layer = layerChoice - 2
        for pz = math.floor(zMinT), math.ceil(zMaxT) do
            for px = math.floor(xMinT), math.ceil(xMaxT) do
                local cx, cz = px + 0.5, pz + 0.5
                if insideRings(oldRings, cx, cz) and not insideRings(newRings, cx, cz) then
                    if not dryRun then
                        local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
                        setTerrainLayerAtWorldPos(terrain, layer, cx, y, cz, 128.0)
                    end
                    texPx = texPx + 1
                end
            end
        end
    end

    -- 3. polygonPoints from the spline.
    local polyMsg = "left alone"
    if polyChoice == 1 then
        if #loops ~= 1 then
            polyMsg = string.format("skipped: %s has %d edge loops (a polygon can't hold a hole)", name, #loops)
        else
            local ring = simplify(newRings[1], tolerance)
            polyMsg = string.format("%d points -> %d (from %d spline CVs, %.2f m tolerance)",
                #oldRing, #ring, #newRings[1], tolerance)
            if not dryRun then
                for i = getNumOfChildren(pp) - 1, 0, -1 do
                    delete(getChildAt(pp, i))
                end
                for i, p in ipairs(ring) do
                    local node = createTransformGroup("point" .. i)
                    link(pp, node)
                    local lx, _, lz = worldToLocal(pp, p.x, 0, p.z)
                    setTranslation(node, lx, 0, lz)
                end
            end
        end
    end

    print(string.format("%s %s: field soil cleared on %.1f m2 (old outline minus new edge), texture '%s' on %d px, polygonPoints %s.",
        dryRun and "Dry run" or "Trimmed", name, trimmed, layerNames[layerChoice] or "?", texPx, polyMsg))
    if trimmed > 0 then
        print(string.format("  Trimmed area spans world x %.1f..%.1f, z %.1f..%.1f (in-game x %.0f..%.0f, z %.0f..%.0f).",
            xMinT, xMaxT, zMinT, zMaxT, xMinT + half, xMaxT + half, zMinT + half, zMaxT + half))
    end
    if not dryRun then
        print("  Next: run 'Manvel Fix Field Edge by Spline' on " .. name .. " to finish the new edge, then save.")
    end
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Trim Field to Edited Spline")
local borderSizer = UIRowLayoutSizer.new()
UIPanel.new(frameSizer, borderSizer)
local rowSizer = UIRowLayoutSizer.new()
UIPanel.new(borderSizer, rowSizer, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)

local function choiceRow(label, choices, default, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local c = UIChoice.new(sizer, choices, default - 1, -1, 280, -1)
    c:setOnChangeCallback(callback)
end

local function floatRow(label, value, minV, maxV, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local slider = UIFloatSlider.new(sizer, value, minV, maxV)
    slider:setOnChangeCallback(callback)
end

choiceRow("Texture on the trimmed area", layerNames, layerChoice, function(v) layerChoice = v end)
choiceRow("Field outline (polygonPoints)", POLY_CHOICES, polyChoice, function(v) polyChoice = v end)
floatRow("Outline simplify tolerance (m)", tolerance, 0, 1, function(v) tolerance = v end)

UIButton.new(rowSizer, "Dry run (count only, writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Trim the selected field", function() run(false) end)
myFrame:showWindow()
