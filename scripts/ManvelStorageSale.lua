--[[
    ManvelStorageSale - sell grain straight out of the Manvel Cooperative
    storage without hauling it to the sell pit.

    Lives on the co-op storage placeable (assets/manvelCoop/elevatorStorage.xml,
    placeable type manvelElevatorStorage). A walk-up trigger by the co-op
    office opens a dialog listing what the player's farm has stored that
    the co-op buys, at the co-op's current price. The sale itself runs on
    the server through the co-op sell pit's own SellingStation:sellFillType,
    so the price, price drop, income statistic and money popup are exactly
    what tipping the same grain at the pit would give. sellFillType skips
    delivery contracts on purpose (addFillLevelFromTool would credit them).

    Saves from before 0.9.4.0 delete the storage placeable, so in those
    saves none of this exists - nothing to guard.
]]

ManvelStorageSale = {}
ManvelStorageSale.MOD_NAME = g_currentModName
ManvelStorageSale.SPEC_TABLE_NAME = "spec_" .. g_currentModName .. ".manvelStorageSale"

-- The co-op sell pit placeable (spot 4 on the elevator trigger set).
ManvelStorageSale.SELL_PLACEABLE_XML = "manvelCoop.xml"
-- Ignore crumbs left in storage.
ManvelStorageSale.MIN_LITERS = 1

local function text(key)
    return g_i18n:getText(key, ManvelStorageSale.MOD_NAME)
end

function ManvelStorageSale.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(PlaceableSilo, specializations)
end

function ManvelStorageSale.registerXMLPaths(schema, basePath)
    schema:setXMLSpecializationType("ManvelStorageSale")
    schema:register(XMLValueType.STRING, basePath .. ".manvelStorageSale#triggerFilename", "i3d holding the player trigger for the sale dialog")
    schema:register(XMLValueType.STRING, basePath .. ".manvelStorageSale#markerFilename", "Trigger marker i3d shown on the ground at the trigger")
    schema:register(XMLValueType.VECTOR_TRANS, basePath .. ".manvelStorageSale#position", "Trigger position relative to the placeable root", "0 0 0")
    schema:setXMLSpecializationType()
end

function ManvelStorageSale.registerFunctions(placeableType)
    SpecializationUtil.registerFunction(placeableType, "onStorageSaleTriggerLoaded", ManvelStorageSale.onStorageSaleTriggerLoaded)
    SpecializationUtil.registerFunction(placeableType, "onStorageSaleMarkerLoaded", ManvelStorageSale.onStorageSaleMarkerLoaded)
    SpecializationUtil.registerFunction(placeableType, "onStorageSaleTriggerCallback", ManvelStorageSale.onStorageSaleTriggerCallback)
    SpecializationUtil.registerFunction(placeableType, "getStorageSaleOffers", ManvelStorageSale.getStorageSaleOffers)
    SpecializationUtil.registerFunction(placeableType, "sellFromStorage", ManvelStorageSale.sellFromStorage)
end

function ManvelStorageSale.registerEventListeners(placeableType)
    SpecializationUtil.registerEventListener(placeableType, "onLoad", ManvelStorageSale)
    SpecializationUtil.registerEventListener(placeableType, "onDelete", ManvelStorageSale)
    SpecializationUtil.registerEventListener(placeableType, "onFinalizePlacement", ManvelStorageSale)
    SpecializationUtil.registerEventListener(placeableType, "onUpdate", ManvelStorageSale)
end

function ManvelStorageSale:onLoad(savegame)
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    spec.checked = false
    spec.activatable = ManvelStorageSaleActivatable.new(self)
    spec.position = self.xmlFile:getValue("placeable.manvelStorageSale#position", nil, true) or {0, 0, 0}

    local filename = self.xmlFile:getValue("placeable.manvelStorageSale#triggerFilename")
    if filename == nil then
        Logging.xmlWarning(self.xmlFile, "Missing manvelStorageSale#triggerFilename, no sale trigger")
        return
    end
    filename = Utils.getFilename(filename, self.baseDirectory)
    local args = {loadingTask = self:createLoadingTask(spec), filename = filename}
    spec.sharedLoadRequestId = g_i3DManager:loadSharedI3DFileAsync(filename, false, false, self.onStorageSaleTriggerLoaded, self, args)

    -- Same marker base diesel tanks put over their walk-up refill trigger.
    local markerFilename = self.xmlFile:getValue("placeable.manvelStorageSale#markerFilename")
    if markerFilename ~= nil then
        markerFilename = Utils.getFilename(markerFilename, self.baseDirectory)
        local markerArgs = {loadingTask = self:createLoadingTask(spec), filename = markerFilename}
        spec.markerLoadRequestId = g_i3DManager:loadSharedI3DFileAsync(markerFilename, false, false, self.onStorageSaleMarkerLoaded, self, markerArgs)
    end
end

-- Linked as a whole like PlaceableTriggerMarkers does; put on the ground in onFinalizePlacement.
function ManvelStorageSale:onStorageSaleMarkerLoaded(i3dNode, failedReason, args)
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    if i3dNode == 0 then
        Logging.xmlError(self.xmlFile, "Could not load storage sale marker '%s'", args.filename)
    else
        link(self.rootNode, i3dNode)
        setTranslation(i3dNode, spec.position[1], spec.position[2], spec.position[3])
        spec.markerNode = i3dNode
    end
    self:finishLoadingTask(args.loadingTask)
end

function ManvelStorageSale:onStorageSaleTriggerLoaded(i3dNode, failedReason, args)
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    if i3dNode == 0 then
        Logging.xmlError(self.xmlFile, "Could not load storage sale trigger '%s'", args.filename)
        self:finishLoadingTask(args.loadingTask)
        return
    end

    local node = getChildAt(i3dNode, 0)
    link(self.rootNode, node)
    setTranslation(node, spec.position[1], spec.position[2], spec.position[3])
    delete(i3dNode)

    -- The trigger shape is the group's first child.
    spec.triggerNode = getChildAt(node, 0)
    addTrigger(spec.triggerNode, "onStorageSaleTriggerCallback", self)
    self:finishLoadingTask(args.loadingTask)
end

function ManvelStorageSale:onDelete()
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    if spec == nil then
        return
    end
    if spec.triggerNode ~= nil then
        removeTrigger(spec.triggerNode)
        spec.triggerNode = nil
    end
    if spec.activatable ~= nil then
        g_currentMission.activatableObjectsSystem:removeActivatable(spec.activatable)
    end
    if spec.markerNode ~= nil then
        g_currentMission:removeTriggerMarker(spec.markerNode)
        spec.markerNode = nil
    end
    if spec.markerLoadRequestId ~= nil then
        g_i3DManager:releaseSharedI3DFile(spec.markerLoadRequestId)
        spec.markerLoadRequestId = nil
    end
    if spec.sharedLoadRequestId ~= nil then
        g_i3DManager:releaseSharedI3DFile(spec.sharedLoadRequestId)
        spec.sharedLoadRequestId = nil
    end
end

function ManvelStorageSale:onFinalizePlacement()
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    if spec.markerNode ~= nil then
        if g_terrainNode ~= nil then
            local x, _, z = getWorldTranslation(spec.markerNode)
            local y = getTerrainHeightAtWorldPos(g_terrainNode, x, 0, z) + 0.03
            setWorldTranslation(spec.markerNode, x, y, z)
        end
        -- Public site: shown to everyone, hidden with the game's trigger marker setting.
        g_currentMission:addTriggerMarker(spec.markerNode)
    end

    -- Other placeables may still be loading here; check once on the first update.
    self:raiseActive()
end

function ManvelStorageSale:onUpdate(dt)
    local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
    if spec.checked then
        return
    end
    spec.checked = true

    local station = ManvelStorageSale.findCoopSellingStation()
    Logging.info("[Manvel] storage sale: active on '%s'; trigger %s; marker %s; co-op selling station %s",
        self:getName(),
        spec.triggerNode ~= nil and "loaded" or "MISSING",
        spec.markerNode ~= nil and "loaded" or "MISSING",
        station ~= nil and "found" or "NOT FOUND")
end

-- Same shape as PlaceableSilo's playerActionTrigger, minus its owner check:
-- the co-op storage is public (farm 0), the storages inside it are per farm.
function ManvelStorageSale:onStorageSaleTriggerCallback(triggerId, otherId, onEnter, onLeave, onStay)
    if g_localPlayer ~= nil and otherId == g_localPlayer.rootNode then
        local spec = self[ManvelStorageSale.SPEC_TABLE_NAME]
        if onEnter then
            g_currentMission.activatableObjectsSystem:addActivatable(spec.activatable)
        elseif onLeave then
            g_currentMission.activatableObjectsSystem:removeActivatable(spec.activatable)
        end
    end
end

function ManvelStorageSale.findCoopSellingStation()
    local suffix = ManvelStorageSale.SELL_PLACEABLE_XML
    for _, placeable in ipairs(g_currentMission.placeableSystem.placeables) do
        local filename = placeable.configFileName
        if filename ~= nil and filename:sub(-#suffix) == suffix and placeable.spec_sellingStation ~= nil then
            return placeable.spec_sellingStation.sellingStation
        end
    end
    return nil
end

-- Liters of fillTypeIndex this farm holds here, summed over the storages
-- the farm can reach (one per farm, since the storage is perFarm).
local function getFarmFillLevel(loadingStation, farmId, fillTypeIndex)
    local level = 0
    for _, storage in pairs(loadingStation.sourceStorages) do
        if loadingStation:hasFarmAccessToStorage(farmId, storage) then
            level = level + (storage:getFillLevel(fillTypeIndex) or 0)
        end
    end
    return level
end

-- What this farm could sell right now: stored fill types the co-op pit
-- accepts and currently pays for. Returns a list of {fillTypeIndex, title, liters, price}.
function ManvelStorageSale:getStorageSaleOffers(farmId)
    local offers = {}
    local station = ManvelStorageSale.findCoopSellingStation()
    local loadingStation = self.spec_silo.loadingStation
    if station == nil or loadingStation == nil then
        return offers
    end

    local seen = {}
    for _, storage in pairs(loadingStation.sourceStorages) do
        if loadingStation:hasFarmAccessToStorage(farmId, storage) then
            for fillTypeIndex, _ in pairs(storage:getFillLevels()) do
                if not seen[fillTypeIndex] then
                    seen[fillTypeIndex] = true
                    local liters = getFarmFillLevel(loadingStation, farmId, fillTypeIndex)
                    if liters >= ManvelStorageSale.MIN_LITERS and station.acceptedFillTypes[fillTypeIndex] then
                        local price = station:getEffectiveFillTypePrice(fillTypeIndex)
                        if price ~= nil and price > 0 then
                            local fillType = g_fillTypeManager:getFillTypeByIndex(fillTypeIndex)
                            table.insert(offers, {fillTypeIndex = fillTypeIndex, title = fillType.title, liters = liters, price = price})
                        end
                    end
                end
            end
        end
    end
    table.sort(offers, function(a, b) return a.title < b.title end)
    return offers
end

-- Server only. Takes the grain out of the farm's storage first, then sells
-- exactly what came out, so a stale client amount can't sell grain that
-- isn't there.
function ManvelStorageSale:sellFromStorage(farmId, fillTypeIndex, liters)
    if not self.isServer or farmId == nil or farmId == FarmManager.SPECTATOR_FARM_ID then
        return
    end
    local station = ManvelStorageSale.findCoopSellingStation()
    local loadingStation = self.spec_silo.loadingStation
    if station == nil or loadingStation == nil or not station.acceptedFillTypes[fillTypeIndex] then
        return
    end
    local price = station:getEffectiveFillTypePrice(fillTypeIndex)
    if price == nil or price <= 0 then
        return
    end

    local available = getFarmFillLevel(loadingStation, farmId, fillTypeIndex)
    liters = math.min(liters, available)
    if liters < ManvelStorageSale.MIN_LITERS then
        return
    end

    local remaining = loadingStation:removeFillLevel(fillTypeIndex, liters, farmId)
    local sold = liters - remaining
    if sold > 0.001 then
        station:sellFillType(farmId, sold, fillTypeIndex, ToolType.UNDEFINED)
    end
end


-- Activatable: the "Sell from co-op storage" prompt and its dialogs.

ManvelStorageSaleActivatable = {}
local ManvelStorageSaleActivatable_mt = Class(ManvelStorageSaleActivatable)

function ManvelStorageSaleActivatable.new(placeable)
    local self = setmetatable({}, ManvelStorageSaleActivatable_mt)
    self.placeable = placeable
    self.activateText = text("manvel_storageSale_action")
    return self
end

function ManvelStorageSaleActivatable:getIsActivatable()
    return g_currentMission:getFarmId() ~= FarmManager.SPECTATOR_FARM_ID
end

function ManvelStorageSaleActivatable:run()
    local offers = self.placeable:getStorageSaleOffers(g_currentMission:getFarmId())
    if #offers == 0 then
        InfoDialog.show(text("manvel_storageSale_nothing"))
        return
    end
    -- One crop stored: nothing to pick, go straight to how much.
    if #offers == 1 then
        self:chooseAmount(offers[1])
        return
    end

    local options = {}
    for i, offer in ipairs(offers) do
        options[i] = string.format(text("manvel_storageSale_cropLine"), offer.title,
            g_i18n:formatVolume(offer.liters, 0), g_i18n:formatMoney(offer.price * 1000, 0, true, true))
    end

    OptionDialog.show(function(index)
        local offer = index ~= nil and offers[index] or nil
        if offer ~= nil then
            self:chooseAmount(offer)
        end
    -- OptionDialog shows its second argument as the line under the heading
    -- and its third as the big heading (seen in game).
    end, text("manvel_storageSale_chooseCrop"), text("manvel_storageSale_title"), options)
end

-- One text box, pre-filled with everything stored: Sell sells it all, a
-- smaller number sells part. Keep the prompt short; the dialog doesn't wrap
-- long text inside its frame.
function ManvelStorageSaleActivatable:chooseAmount(offer)
    local prompt = string.format(text("manvel_storageSale_amountPrompt"), offer.title,
        g_i18n:formatVolume(offer.liters, 0), g_i18n:formatMoney(offer.liters * offer.price, 0, true, true))
    TextInputDialog.show(function(input, clickedOk)
        local liters = clickedOk and tonumber(input) or nil
        if liters ~= nil and liters > 0 then
            self:sell(offer.fillTypeIndex, math.min(liters, offer.liters))
        end
    end, nil, tostring(math.floor(offer.liters)), prompt, nil, 9, text("manvel_storageSale_confirm"))
end

function ManvelStorageSaleActivatable:sell(fillTypeIndex, liters)
    -- Always through the event, also for the host: the server works out the
    -- farm from the sending connection rather than trusting the client.
    g_client:getServerConnection():sendEvent(ManvelStorageSaleEvent.new(self.placeable, fillTypeIndex, liters))
end


-- Event: client -> server sale request.

ManvelStorageSaleEvent = {}
local ManvelStorageSaleEvent_mt = Class(ManvelStorageSaleEvent, Event)
InitEventClass(ManvelStorageSaleEvent, "ManvelStorageSaleEvent")

function ManvelStorageSaleEvent.emptyNew()
    return Event.new(ManvelStorageSaleEvent_mt)
end

function ManvelStorageSaleEvent.new(placeable, fillTypeIndex, liters)
    local self = ManvelStorageSaleEvent.emptyNew()
    self.placeable = placeable
    self.fillTypeIndex = fillTypeIndex
    self.liters = liters
    return self
end

function ManvelStorageSaleEvent:readStream(streamId, connection)
    self.placeable = NetworkUtil.readNodeObject(streamId)
    self.fillTypeIndex = streamReadUIntN(streamId, FillTypeManager.SEND_NUM_BITS)
    self.liters = streamReadFloat32(streamId)
    self:run(connection)
end

function ManvelStorageSaleEvent:writeStream(streamId, connection)
    NetworkUtil.writeNodeObject(streamId, self.placeable)
    streamWriteUIntN(streamId, self.fillTypeIndex, FillTypeManager.SEND_NUM_BITS)
    streamWriteFloat32(streamId, self.liters)
end

function ManvelStorageSaleEvent:run(connection)
    if connection:getIsServer() or self.placeable == nil or self.placeable.sellFromStorage == nil then
        return
    end
    local userId = g_currentMission.userManager:getUserIdByConnection(connection)
    local farm = userId ~= nil and g_farmManager:getFarmByUserId(userId) or nil
    if farm ~= nil then
        self.placeable:sellFromStorage(farm.farmId, self.fillTypeIndex, self.liters)
    end
end
