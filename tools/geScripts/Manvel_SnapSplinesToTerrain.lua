-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Snap Splines To Terrain
-- Description: Sets every control point of the selected splines to terrain height plus a lift, so splines that join at the same spot also join in height.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
Why
  After terrain edits (flattened roadbeds), traffic splines that were
  snapped one by one no longer meet their neighbours in height, and FS25
  drops a spline whose end is more than ~0.2 m from the next one's start
  ("dead-end found"). Snapping every traffic spline with the same rule puts
  ends that share an x/z position at the same height again.

How it works
  Select a group (e.g. the traffic group) or splines. Every spline below the
  selection gets each control point's height set to the terrain height under
  it plus "Lift above terrain" (0.2 m = what tools/traffic generates). Points
  just outside the map edge (map-edge U-turns) sample the terrain at the edge
  instead of falling off it. "Dry run" prints the largest change per spline
  and writes nothing.

  Bridges: splines whose name starts with "br" (the bridge connectors from
  tools/traffic, br0_*, br1_*) run over a bridge deck, not the ground. By
  default only their first and last control point are snapped (those sit on
  the banks, where they meet the lanes), and the deck part keeps its height.

  No undo. Commit first; to throw a run away, close GE without saving.
  Run Manvel Check Traffic Spline Ends afterwards.
--]]

local labelWidth = 200.0
local lift = 0.2
local BRIDGE_CHOICES = {"Snap only their two ends (keep the deck)", "Leave them alone", "Snap them fully"}
local bridgeChoice = 1
local EDGE = 2047.9   -- half of the 4096 m terrain, minus a little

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

local function collect(id, list)
    if isSpline(id) then
        table.insert(list, id)
    end
    for i = 0, getNumOfChildren(id) - 1 do
        collect(getChildAt(id, i), list)
    end
end

local function run(dryRun)
    for _, f in ipairs({"getSplineNumOfCV", "getSplineCV", "setSplineCV", "localToWorld", "worldToLocal"}) do
        if type(_G[f]) ~= "function" then
            print("ERROR: this GIANTS Editor has no " .. f .. "(); nothing changed.")
            return
        end
    end
    local terrain = findTerrain()
    if terrain == 0 then
        print("ERROR: no node named 'terrain' at the scene root.")
        return
    end
    local splines = {}
    for i = 0, getNumSelected() - 1 do
        collect(getSelection(i), splines)
    end
    if #splines == 0 then
        print("Select the traffic group (or splines) first.")
        return
    end
    local moved, worst, endGap = 0, 0, 0
    for _, id in ipairs(splines) do
        local n = getSplineNumOfCV(id)
        local maxDy = 0
        local isBridge = string.sub(getName(id), 1, 2) == "br"
        -- sanity: a spline's ends should sit on its first and last control point
        for _, pair in ipairs({{0, 0}, {1, n - 1}}) do
            local px, py, pz = getSplinePosition(id, pair[1])
            local cx, cy, cz = localToWorld(id, getSplineCV(id, pair[2]))
            endGap = math.max(endGap, math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2 + (pz - cz) ^ 2))
        end
        for i = 0, n - 1 do
            local isEnd = i == 0 or i == n - 1
            local skip = isBridge and (bridgeChoice == 2 or (bridgeChoice == 1 and not isEnd))
            if not skip then
                local lx, ly, lz = getSplineCV(id, i)
                local wx, wy, wz = localToWorld(id, lx, ly, lz)
                local sx = math.max(-EDGE, math.min(EDGE, wx))
                local sz = math.max(-EDGE, math.min(EDGE, wz))
                local ty = getTerrainHeightAtWorldPos(terrain, sx, 0, sz) + lift
                maxDy = math.max(maxDy, math.abs(ty - wy))
                if not dryRun then
                    local nx, ny, nz = worldToLocal(id, wx, ty, wz)
                    setSplineCV(id, i, nx, ny, nz)
                end
            end
        end
        if maxDy > 0.01 then
            moved = moved + 1
            print(string.format("%s %-40s %d points, largest height change %.3f m", dryRun and "would move" or "moved", getName(id), n, maxDy))
        end
        worst = math.max(worst, maxDy)
    end
    print(string.format("%s: %d spline(s) checked, %d changed by more than 1 cm (largest %.3f m), lift %.2f m; spline ends vs end control points differ by at most %.3f m",
        dryRun and "Dry run" or "Snap done", #splines, moved, worst, lift, endGap))
end

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Snap Splines To Terrain")
local borderSizer = UIRowLayoutSizer.new()
UIPanel.new(frameSizer, borderSizer)
local rowSizer = UIRowLayoutSizer.new()
UIPanel.new(borderSizer, rowSizer, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)
local sizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(sizer, "Lift above terrain (m)", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local slider = UIFloatSlider.new(sizer, lift, 0, 2)
slider:setOnChangeCallback(function(v) lift = v end)
local bSizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, bSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(bSizer, "Bridge splines (br*)", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local bChoice = UIChoice.new(bSizer, BRIDGE_CHOICES, 0, -1, 280, -1)
bChoice:setOnChangeCallback(function(v) bridgeChoice = v end)
UIButton.new(rowSizer, "Dry run (writes nothing)", function() run(true) end)
UIButton.new(rowSizer, "Snap selected splines", function() run(false) end)
myFrame:showWindow()
