-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Paint Road Texture by Spline
-- Description: Paints a terrain texture along the selected spline(s) by width, optionally only where the ground is currently a chosen kind (grass, mud, gravel...), with a scattered edge.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Select one or more splines (road centerlines: primaryRoadNN, secondaryRoadNN
  under roadSystem) and press Paint.

  - Paint texture: any terrain layer, including combined layers (GRAVEL,
    GRAVELSMALL, DIRT_GRAVEL, ASPHALT, ...).
  - Width: the strip painted, centred on the spline (plus "Offset from
    spline", negative = left of the spline's direction).
  - Edge scatter: across the outermost metres of each side, pixels are
    painted with a falling probability, so gravel breaks up into the verge
    instead of ending on a straight line. 0 = hard edge.
  - Replace only: paint only pixels whose current ground belongs to a kind.
    The kind comes from the 5th value of each layer's "attributes" in
    map.i3d, which is what getTerrainAttributesAtWorldPos returns:
      1 mud / dirt-gravel   2 grass and forest floor   3 sand
      6 gravel and moss-stones   7 asphalt, concrete, rock
    So "Grass" replaces every grass-like layer but leaves gravel, mud and
    asphalt alone. Use "Probe" first to see what the script reads under the
    selected spline: it prints the kind and colour every 2 m for the first
    40 m. If the kinds it prints don't match what you see, use "Everything".

  Terrain textures here are 1 m per weight-map pixel (4096 x 4096 over the
  4096 m map). Each pixel is painted at most once per run.

There is no undo for script texture painting. Save or commit first; to throw
a run away, close GE without saving (or git checkout -- map/data/).
--]]

local labelWidth = 220.0

local paintWidth = 8.0
local splineOffset = 0.0
local edgeScatter = 1.0
local STEP = 0.5

local KINDS = {
    {label = "Everything (no filter)", u = nil},
    {label = "Grass and forest floor", u = 2},
    {label = "Mud and dirt-gravel", u = 1},
    {label = "Sand", u = 3},
    {label = "Gravel and moss-stones", u = 6},
    {label = "Asphalt, concrete, rock", u = 7},
}
local kindChoice = 1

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
        if name == "GRAVEL" then
            layerChoice = i + 1
        end
    end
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

local function stations(splineId, maxLength)
    local out = {}
    local len = getSplineLength(splineId)
    if len <= 0 then
        return out
    end
    local n = math.max(1, math.ceil(len / STEP))
    for k = 0, n do
        local t = k / n
        if maxLength ~= nil and k * len / n > maxLength then
            break
        end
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

-- Ground kind (5th layer attribute) and colour at the centre of a 1 m pixel.
local function groundAt(px, pz)
    local cx, cz = px + 0.5, pz + 0.5
    local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
    local r, g, b, w, u = getTerrainAttributesAtWorldPos(terrain, cx, y, cz, true, true, true, true, false)
    return u, r, g, b
end

local function paintRoads()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local splines = selectedSplines()
    if #splines == 0 then
        print("Select one or more splines first.")
        return
    end
    local layer = layerChoice - 1
    local wantU = KINDS[kindChoice].u
    local half = paintWidth / 2
    local scatter = math.min(edgeScatter, half)
    local done = {}
    local painted, skipped = 0, 0

    for _, sp in ipairs(splines) do
        for _, p in ipairs(stations(sp)) do
            local d = -half
            while d <= half + 1e-6 do
                local px = math.floor(p.x + d * p.sx)
                local pz = math.floor(p.z + d * p.sz)
                local k = (px + 8192) * 20000 + (pz + 8192)
                if not done[k] then
                    done[k] = true
                    local inside = half - math.abs(d)       -- metres in from the edge
                    local paint = true
                    if scatter > 0 and inside < scatter then
                        paint = math.random() < (inside / scatter)
                    end
                    if paint and wantU ~= nil then
                        local u = groundAt(px, pz)
                        paint = u ~= nil and math.floor(u + 0.5) == wantU
                    end
                    if paint then
                        local cx, cz = px + 0.5, pz + 0.5
                        local y = getTerrainHeightAtWorldPos(terrain, cx, 0, cz)
                        setTerrainLayerAtWorldPos(terrain, layer, cx, y, cz, 128.0)
                        painted = painted + 1
                    else
                        skipped = skipped + 1
                    end
                end
                d = d + STEP
            end
        end
    end
    print(string.format("Paint done: %s on %d spline(s), %d pixels painted, %d left alone (%s, edge scatter %.1f m)",
        layerNames[layerChoice] or "?", #splines, painted, skipped, KINDS[kindChoice].label, scatter))
end

local function probe()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local splines = selectedSplines()
    if #splines == 0 then
        print("Select a spline first.")
        return
    end
    print("Ground under " .. getName(splines[1]) .. " (kind = 5th layer attribute; 1 mud, 2 grass, 3 sand, 6 gravel, 7 hard):")
    local last = -99
    for _, p in ipairs(stations(splines[1], 40)) do
        if p.s - last >= 2 then
            last = p.s
            local line = string.format("  %5.1f m:", p.s)
            for _, d in ipairs({-paintWidth / 2, 0, paintWidth / 2}) do
                local u, r, g, b = groundAt(math.floor(p.x + d * p.sx), math.floor(p.z + d * p.sz))
                line = line .. string.format("   %+.1f m kind %s rgb %.2f %.2f %.2f", d, tostring(u), r or 0, g or 0, b or 0)
            end
            print(line)
        end
    end
end

-- UI ------------------------------------------------------------------------

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Paint Road Texture by Spline")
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

local function choiceRow(label, choices, default0, callback)
    local sizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    UILabel.new(sizer, label, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
    local c = UIChoice.new(sizer, choices, default0, -1, 220, -1)
    c:setOnChangeCallback(callback)
end

local kindLabels = {}
for _, k in ipairs(KINDS) do
    table.insert(kindLabels, k.label)
end

choiceRow("Paint texture", layerNames, layerChoice - 1, function(v) layerChoice = v end)
choiceRow("Replace only", kindLabels, 0, function(v) kindChoice = v end)
floatRow("Width (m)", paintWidth, 1, 40, function(v) paintWidth = v end)
floatRow("Offset from spline (m, negative = left)", splineOffset, -20, 20, function(v) splineOffset = v end)
floatRow("Edge scatter (m)", edgeScatter, 0, 5, function(v) edgeScatter = v end)

UIButton.new(rowSizer, "Probe ground under first selected spline", probe)
UIButton.new(rowSizer, "Paint selected splines", paintRoads)
myFrame:showWindow()
