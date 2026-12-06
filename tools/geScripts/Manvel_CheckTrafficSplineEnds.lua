-- Author: SmokewaterDev (Manvel 4X)
-- Name: Manvel Check Traffic Spline Ends
-- Description: Finds traffic-spline dead ends before the game does: every spline end must meet another spline's start, and every start must meet another spline's end.
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

--[[
How it works
  Select the traffic group (the node carrying TrafficSystem.onCreate, or any
  group above the lane splines) and press Check. Every spline under the
  selection is collected. For each one, its end (t = 1) must lie within
  "Match tolerance" of some other spline's start (t = 0), and its start
  must lie within tolerance of some other spline's end. Anything that
  doesn't is printed with its world position and the nearest candidate,
  so a gap of a few cm reads differently from a spline that was moved or
  reversed. This mirrors FS25's own "dead-end found" check, which drops
  the spline silently in game.

  Read-only: nothing in the scene is changed.
--]]

local labelWidth = 200.0
local tolerance = 0.05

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

local function dist(a, b)
    local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
    return math.sqrt(dx * dx + dy * dy + dz * dz), math.sqrt(dx * dx + dz * dz)
end

local function check()
    local splines = {}
    for i = 0, getNumSelected() - 1 do
        collect(getSelection(i), splines)
    end
    if #splines == 0 then
        print("Select the traffic group first.")
        return
    end
    local ends = {}
    for _, id in ipairs(splines) do
        local sx, sy, sz = getSplinePosition(id, 0)
        local ex, ey, ez = getSplinePosition(id, 1)
        table.insert(ends, {id = id, name = getName(id), s = {sx, sy, sz}, e = {ex, ey, ez}})
    end

    local problems = 0
    local function report(kind, a, p, want)
        local best, bestName, best2d = math.huge, "-", math.huge
        for _, b in ipairs(ends) do
            if b ~= a then
                local d, d2 = dist(p, b[want])
                if d < best then
                    best, best2d, bestName = d, d2, b.name
                end
            end
        end
        problems = problems + 1
        print(string.format("DEAD %s  %-40s at %.2f %.2f %.2f   nearest %s of %s: %.3f m (%.3f m flat)",
            kind, a.name, p[1], p[2], p[3], want == "s" and "start" or "end", bestName, best, best2d))
    end

    for _, a in ipairs(ends) do
        local outOk, inOk = false, false
        for _, b in ipairs(ends) do
            if b ~= a then
                if not outOk and dist(a.e, b.s) <= tolerance then outOk = true end
                if not inOk and dist(a.s, b.e) <= tolerance then inOk = true end
            end
        end
        if not outOk then report("END  ", a, a.e, "s") end
        if not inOk then report("START", a, a.s, "e") end
    end
    print(string.format("Traffic check: %d spline(s), %d unmatched end(s), tolerance %.2f m", #splines, problems, tolerance))
end

local frameSizer = UIRowLayoutSizer.new()
local myFrame = UIWindow.new(frameSizer, "Manvel: Check Traffic Spline Ends")
local borderSizer = UIRowLayoutSizer.new()
UIPanel.new(frameSizer, borderSizer)
local rowSizer = UIRowLayoutSizer.new()
UIPanel.new(borderSizer, rowSizer, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)
local sizer = UIColumnLayoutSizer.new()
UIPanel.new(rowSizer, sizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
UILabel.new(sizer, "Match tolerance (m)", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, labelWidth)
local slider = UIFloatSlider.new(sizer, tolerance, 0.01, 2)
slider:setOnChangeCallback(function(v) tolerance = v end)
UIButton.new(rowSizer, "Check selected traffic splines", check)
myFrame:showWindow()
