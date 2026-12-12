-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Flatten Road by Spline
-- Description: Levels the terrain across a road's width along the selected spline(s), following a smoothed height profile, with a blended shoulder back to the original ground.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Select one or more road CENTERLINE splines (primaryRoadNN, secondaryRoadNN, ...)
  and press Flatten. Select every road you want done and run once: where roads
  meet, the first spline to reach a terrain vertex claims it, so one run gives
  clean junctions and a second run over a junction overwrites the first.

  1. Every 0.5 m along each spline it takes a cross-section of the road and
     works out one height for it:
       - "Terrain, smoothed": the average terrain height across the road
         width, then a moving average along the road over "Smoothing length"
         metres. Bumps and dips shorter than that disappear; the road still
         follows the land.
       - "Spline height": the spline's own height at that point.
     Plus "Height offset" (raise the road a few cm above the ground with a
     positive value).
  2. Every terrain vertex within half the road width of the spline is set to
     that height: the road is level side to side.
  3. Vertices in the shoulder (from the road edge out to road edge + shoulder
     width) are blended from the road height back to their original height,
     with an S-curve, so there's no step at the edge.

Terrain here is 1 m per vertex (unitsPerPixel="1"), vertices on whole metres.

There is no undo for script terrain edits. Save or commit first; to throw a
run away, close GE without saving (or git checkout map/data/dem.png).
After saving in GE, commit the three map.i3d.terrain.*.cache files too.
--]]

local labelWidth = 220.0

local roadWidth = 8.0
local shoulderWidth = 3.0
local smoothLength = 40.0
local heightOffset = 0.0
local heightSourceChoices = {"Terrain, smoothed", "Spline height"}
local heightSource = 1
local STEP = 0.5
-- Sideways offset from the spline to the road centre, metres. Negative = left
-- of the spline's direction of travel. Manvel's traffic lanes are right-hand
-- lanes 2.25 m off the centreline, so -2.25 puts either lane back on the centre.
local splineOffset = 0.0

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

-- Points every <= STEP metres along a spline, with horizontal unit vectors
-- along (fx, fz) and across (sx, sz) it.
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
            table.insert(out, {x = x, y = y, z = z, fx = fx, fz = fz, sx = -fz, sz = fx})
        end
    end
    return out
end

local function flattenRoads()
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

    local half = roadWidth / 2
    local all = {}

    for _, sp in ipairs(splines) do
        local st = stations(sp)
        for _, p in ipairs(st) do
            if heightSource == 2 then
                p.h = p.y
            else
                local sum, cnt = 0, 0
                local d = -half
                while d <= half + 1e-6 do
                    sum = sum + getTerrainHeightAtWorldPos(terrain, p.x + d * p.sx, 0, p.z + d * p.sz)
                    cnt = cnt + 1
                    d = d + STEP
                end
                p.h = sum / cnt
            end
        end
        if heightSource == 1 and smoothLength > 0 and #st > 0 then
            local pre = {0}
            for i, p in ipairs(st) do
                pre[i + 1] = pre[i] + p.h
            end
            local w = math.floor(smoothLength / 2 / STEP)
            for i, p in ipairs(st) do
                local a = math.max(1, i - w)
                local b = math.min(#st, i + w)
                p.road = (pre[b + 1] - pre[a]) / (b - a + 1)
            end
        else
            for _, p in ipairs(st) do
                p.road = p.h
            end
        end
        for _, p in ipairs(st) do
            p.road = p.road + heightOffset
            table.insert(all, p)
        end
        print(string.format("  %s: %.0f m", getName(sp), getSplineLength(sp)))
    end

    local done = {}
    local changed, maxUp, maxDown = 0, 0, 0
    local function claim(vx, vz)
        local k = (vx + 8192) * 20000 + (vz + 8192)
        if done[k] then
            return false
        end
        done[k] = true
        return true
    end
    local function write(vx, vz, target)
        local old = getTerrainHeightAtWorldPos(terrain, vx, 0, vz)
        setTerrainHeightAtWorldPos(terrain, vx, 0, vz, target)
        local diff = target - old
        if diff > maxUp then maxUp = diff end
        if diff < maxDown then maxDown = diff end
        changed = changed + 1
    end

    -- Road surface first, for every spline, so a shoulder never claims a
    -- vertex that another spline needs as road.
    for _, p in ipairs(all) do
        local d = -half
        while d <= half + 1e-6 do
            local vx = math.floor(p.x + d * p.sx + 0.5)
            local vz = math.floor(p.z + d * p.sz + 0.5)
            if claim(vx, vz) then
                write(vx, vz, p.road)
            end
            d = d + STEP
        end
    end

    -- Shoulders: blend from road height (at the edge) to the original ground.
    if shoulderWidth > 0 then
        for _, p in ipairs(all) do
            for side = -1, 1, 2 do
                local d = half + STEP
                while d <= half + shoulderWidth + 1e-6 do
                    local vx = math.floor(p.x + side * d * p.sx + 0.5)
                    local vz = math.floor(p.z + side * d * p.sz + 0.5)
                    if claim(vx, vz) then
                        local t = (d - half) / shoulderWidth
                        t = t * t * (3 - 2 * t)
                        local orig = getTerrainHeightAtWorldPos(terrain, vx, 0, vz)
                        write(vx, vz, p.road + (orig - p.road) * t)
                    end
                    d = d + STEP
                end
            end
        end
    end

    print(string.format("Flatten done: %d spline(s), %d vertices set, largest raise %.2f m, largest cut %.2f m",
        #splines, changed, maxUp, -maxDown))
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Flatten Road by Spline")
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

floatRow("Road width (m)", roadWidth, 1, 40, function(v) roadWidth = v end)
floatRow("Offset from spline (m, negative = left)", splineOffset, -20, 20, function(v) splineOffset = v end)
floatRow("Shoulder blend width (m)", shoulderWidth, 0, 20, function(v) shoulderWidth = v end)
floatRow("Smoothing length (m)", smoothLength, 0, 200, function(v) smoothLength = v end)
floatRow("Height offset (m)", heightOffset, -2, 2, function(v) heightOffset = v end)

local sourceSizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, sourceSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(sourceSizer, "Road height from", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local sourceChoice = UIChoice.new(sourceSizer, heightSourceChoices, 0, -1, 160, -1)
sourceChoice:setOnChangeCallback(function(v) heightSource = v end)

UIButton.new(rowSizer, "Flatten selected road splines", flattenRoads)
myFrame:showWindow()
