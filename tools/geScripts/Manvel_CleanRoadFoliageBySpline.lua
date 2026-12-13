-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Clean Road Foliage by Spline
-- Description: Clears foliage from a road along the selected spline(s) with a natural, slightly wavy edge, and can refill a band of grass just outside it to cover blocky gaps.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Select one or more road CENTERLINE splines (primaryRoadNN, secondaryRoadNN,
  ...) and press Clean.

  - Clear: everything in the chosen foliage set is removed from a strip
    "Road width" wide, plus "Clear margin" on each side. The edge wanders in
    and out by up to "Edge wander" metres along the road (a smooth random
    curve, different on each side), so it doesn't read as a ruler line.
  - Refill (optional): before clearing, paints the chosen layer at the chosen
    state in a band "Refill width" wide just outside the cleared edge. Use it
    to fill the blocky holes in hand-painted meadow along roads. It overwrites
    whatever is in that band, so keep it narrow where fields come right up to
    the road.

  Every step paints a full rectangle (road width across, one 0.5 m step plus
  overlap along), so there are no gaps between steps.

  The foliage list is read from map.i3d's FoliageSystem. Foliage state 0 =
  nothing; see foliage_States.txt (written by the FarmerBoys panel) for the
  other states per layer, e.g. meadow 3 = green middle.

Script edits to density maps have no undo. Save or commit first; to throw a
run away, close GE without saving (or git checkout the density maps).
--]]

local labelWidth = 220.0

local roadWidth = 8.0
local clearMargin = 0.5
local edgeWander = 0.5
local refillWidth = 0.0
local refillState = 3
local STEP = 0.5
-- Sideways offset from the spline to the road centre, metres. Negative = left
-- of the spline's direction of travel. Manvel's traffic lanes are right-hand
-- lanes 2.25 m off the centreline, so -2.25 puts either lane back on the centre.
local splineOffset = 0.0

-- Foliage that belongs on road verges, not crops.
local GROUND_COVER = {
    decoBush = true, decoFoliage = true, decoBushUS = true, meadow = true,
    forestPlants = true, waterPlants = true, grass = true, weed = true, stone = true,
}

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

local clearChoices = {"Ground cover (meadow, grass, deco, weeds, stones)", "All foliage layers"}
local refillChoices = {"No refill"}
for _, f in ipairs(foliage) do
    table.insert(clearChoices, f.name)
    table.insert(refillChoices, f.name)
end
local clearChoice = 1
local refillChoice = 1

local function isSpline(id)
    return id ~= 0 and getHasClassId(id, ClassIds.SHAPE) and getGeometry(id) ~= 0
        and getHasClassId(getGeometry(id), ClassIds.SPLINE)
end

local function selectedSplines()
    local list = {}
    for i = 0, getNumSelected() - 1 do
        local id = getSelection(i)
        if isSpline(id) then
            table.insert(list, id)
        elseif id ~= 0 then
            print("Skipping, not a spline: " .. getName(id))
        end
    end
    return list
end

local function stations(splineId)
    local out = {}
    local len = getSplineLength(splineId)
    if len <= 0 then
        return out
    end
    local n = math.max(1, math.ceil(len / STEP))
    for k = 0, n do
        local t = k / n
        local x, y, z = getSplinePosition(splineId, t)
        local dx, dy, dz = getSplineDirection(splineId, t)
        local fl = math.sqrt(dx * dx + dz * dz)
        if fl > 0 then
            local fx, fz = dx / fl, dz / fl
            -- (sx, sz) = (-fz, fx) points to the right of travel (X east, Z south).
            x = x - fz * splineOffset
            z = z + fx * splineOffset
            table.insert(out, {x = x, z = z, fx = fx, fz = fz, sx = -fz, sz = fx, s = k * len / n})
        end
    end
    return out
end

-- Smooth random wobble in [-1, 1] along the road: three sines with random
-- phases at 7, 13 and 29 m wavelengths.
local function makeWobble()
    local p1, p2, p3 = math.random() * 6.283, math.random() * 6.283, math.random() * 6.283
    return function(s)
        return (math.sin(s * 6.283 / 7 + p1) * 0.5 + math.sin(s * 6.283 / 13 + p2) * 0.3
            + math.sin(s * 6.283 / 29 + p3) * 0.2)
    end
end

local function modifierFor(terrain, f)
    local plane = getTerrainDataPlaneByName(terrain, f.name)
    if plane == nil or plane == 0 then
        print("  no data plane for " .. f.name .. ", skipped")
        return nil
    end
    -- State channels only (numChannels - numTypeIndexChannels from map.i3d);
    -- the named data plane takes care of the type index.
    return DensityMapModifier.new(plane, 0, f.stateChannels)
end

-- Rectangle across the spline from offset d1 to d2 (d1 < d2), one step long.
local function paintBand(mod, p, d1, d2, state)
    local h = STEP / 2 + 0.25
    local aX = p.x + d1 * p.sx - h * p.fx
    local aZ = p.z + d1 * p.sz - h * p.fz
    local bX = p.x + d2 * p.sx - h * p.fx
    local bZ = p.z + d2 * p.sz - h * p.fz
    local cX = aX + 2 * h * p.fx
    local cZ = aZ + 2 * h * p.fz
    mod:setParallelogramWorldCoords(aX, aZ, bX, bZ, cX, cZ, DensityCoordType.POINT_POINT_POINT)
    mod:executeSet(state)
end

local function cleanRoads()
    local terrain = findTerrain()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local splines = selectedSplines()
    if #splines == 0 then
        print("Select one or more road splines first.")
        return
    end

    local clearMods = {}
    for idx, f in ipairs(foliage) do
        local pick = (clearChoice == 1 and GROUND_COVER[f.name]) or clearChoice == 2 or clearChoice == idx + 2
        if pick then
            local m = modifierFor(terrain, f)
            if m ~= nil then
                table.insert(clearMods, m)
            end
        end
    end
    local refillMod = nil
    if refillChoice > 1 and refillWidth > 0 then
        refillMod = modifierFor(terrain, foliage[refillChoice - 1])
    end

    local half = roadWidth / 2 + clearMargin
    local runs = {}
    for _, sp in ipairs(splines) do
        table.insert(runs, {st = stations(sp), left = makeWobble(), right = makeWobble()})
    end

    -- Refill first, for every spline, so clearing always wins where a band
    -- reaches onto another road or the inside of a curve.
    if refillMod ~= nil then
        for _, r in ipairs(runs) do
            for _, p in ipairs(r.st) do
                local eL = half + edgeWander * r.left(p.s)
                local eR = half + edgeWander * r.right(p.s)
                paintBand(refillMod, p, -eL - refillWidth, -eL, refillState)
                paintBand(refillMod, p, eR, eR + refillWidth, refillState)
            end
        end
    end

    for _, r in ipairs(runs) do
        for _, p in ipairs(r.st) do
            local eL = half + edgeWander * r.left(p.s)
            local eR = half + edgeWander * r.right(p.s)
            for _, m in ipairs(clearMods) do
                paintBand(m, p, -eL, eR, 0)
            end
        end
    end

    print(string.format("Clean done: %d spline(s), %d foliage layer(s) cleared%s", #splines, #clearMods,
        refillMod ~= nil and (", refilled " .. foliage[refillChoice - 1].name .. " state " .. refillState) or ""))
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Clean Road Foliage by Spline")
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

local function choiceRow(label, choices, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local c = UIChoice.new(sizer, choices, 0, -1, 260, -1)
    c:setOnChangeCallback(callback)
end

floatRow("Road width (m)", roadWidth, 1, 40, function(v) roadWidth = v end)
floatRow("Offset from spline (m, negative = left)", splineOffset, -20, 20, function(v) splineOffset = v end)
floatRow("Clear margin each side (m)", clearMargin, 0, 10, function(v) clearMargin = v end)
floatRow("Edge wander (m)", edgeWander, 0, 3, function(v) edgeWander = v end)
choiceRow("Clear", clearChoices, function(v) clearChoice = v end)
choiceRow("Refill outside the edge with", refillChoices, function(v) refillChoice = v end)
floatRow("Refill width (m)", refillWidth, 0, 10, function(v) refillWidth = v end)

local stateSizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, stateSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(stateSizer, "Refill foliage state", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local stateSlider = UIIntSlider.new(stateSizer, refillState, 1, 15)
stateSlider:setOnChangeCallback(function(v) refillState = v end)

UIButton.new(rowSizer, "Clean selected road splines", cleanRoads)
myFrame:showWindow()
