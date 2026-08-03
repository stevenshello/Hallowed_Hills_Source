local function draw3DText(x,y,z, text)
  SetDrawOrigin(x,y,z, 0)
  SetTextFont(0); SetTextProportional(1); SetTextScale(0.0, 0.35)
  SetTextColour(255,255,255,215); SetTextEdge(2, 0,0,0,150)
  SetTextOutline(); SetTextCentre(1); SetTextEntry("STRING"); AddTextComponentString(text)
  DrawText(0.0,0.0); ClearDrawOrigin()
end

local function isPoliceOwner(owner)
  local ownerKey = string.lower(tostring(owner or ''))
  if ownerKey == '' then return false end
  if ownerKey == 'police' or ownerKey:sub(1, 4) == 'leo:' then return true end

  for _, jobName in ipairs(Config.PoliceJobs or {}) do
    if ownerKey == string.lower(tostring(jobName or '')) then
      return true
    end
  end

  return false
end

local function blipColourFor(owner, capturing)
  if capturing then return Config.Blips.colours.capturing end
  if isPoliceOwner(owner) then return Config.Blips.colours.police end
  if owner == 'neutral' or not owner then return Config.Blips.colours.neutral end
  return Config.Blips.colours.gang
end

local zoneBlips, zoneRings, zoneStatusMapBlips, flagPoles = {}, {}, {}, {}
local zoneStates = {}
local QBCore = exports['qb-core']:GetCoreObject()
local captureProgress = {
  active = false,
  zoneId = nil
}
local unloadProgress = {
  active = false,
  zoneId = nil
}
local drugMissionProgress = {
  active = false,
  zoneId = nil
}
local activeDrugMission = nil

local function asVector3(value)
  if not value then return nil end
  if type(value) == 'vector3' then return value end
  if type(value) == 'vector4' then return vector3(value.x, value.y, value.z) end
  if type(value) == 'table' and value.x and value.y and value.z then
    return vector3(tonumber(value.x) or 0.0, tonumber(value.y) or 0.0, tonumber(value.z) or 0.0)
  end
  return nil
end

local function removeDrugMissionBlips()
  if not activeDrugMission or not activeDrugMission.blips then return end
  for _, blip in pairs(activeDrugMission.blips) do
    if blip and DoesBlipExist(blip) then
      RemoveBlip(blip)
    end
  end
  activeDrugMission.blips = {}
end

local function addCoordBlip(coords, label, sprite, colour)
  if not coords then return nil end
  local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
  SetBlipSprite(blip, sprite or 1)
  SetBlipColour(blip, colour or 5)
  SetBlipScale(blip, 0.85)
  BeginTextCommandSetBlipName('STRING')
  AddTextComponentString(label or 'Cartel Mission')
  EndTextCommandSetBlipName(blip)
  return blip
end

local function clearDrugMissionRoutes()
  if not activeDrugMission or not activeDrugMission.blips then return end
  for _, blip in pairs(activeDrugMission.blips) do
    if blip and DoesBlipExist(blip) then
      SetBlipRoute(blip, false)
    end
  end
end

local function routeDrugMissionBlip(key)
  if not activeDrugMission or not activeDrugMission.blips then return end
  local blip = activeDrugMission.blips[key]
  if not blip or not DoesBlipExist(blip) then return end
  if activeDrugMission.routeStage == key then return end

  clearDrugMissionRoutes()
  SetBlipRoute(blip, true)
  SetBlipRouteColour(blip, GetBlipColour(blip))
  activeDrugMission.routeStage = key

  local coords = GetBlipCoords(blip)
  if coords then
    SetNewWaypoint(coords.x, coords.y)
  end
end

local function endDrugMissionClient()
  removeDrugMissionBlips()
  activeDrugMission = nil
end

local function isTargetReady()
  return GetResourceState('qb-target') == 'started' and exports['qb-target'] ~= nil
end

local function isPlayerOnDutyPolice()
  if not (QBCore and QBCore.Functions and QBCore.Functions.GetPlayerData) then
    return false
  end

  local playerData = QBCore.Functions.GetPlayerData()
  local job = playerData and playerData.job or nil
  local jobName = string.lower(tostring(job and job.name or ''))

  if jobName == '' or job.onduty ~= true then
    return false
  end

  for _, policeJob in ipairs(Config.PoliceJobs or {}) do
    if jobName == string.lower(tostring(policeJob or '')) then
      return true
    end
  end

  return false
end

local function canUseTruckUnloadTarget()
  if isPlayerOnDutyPolice() then
    return true
  end

  -- The gang cache is populated by the menu/app flow. If it is not available
  -- yet, leave the option visible and let the server-side check authorise it.
  if cachedGangData == nil then
    return true
  end

  return cachedGangData.official == true
end

local function removeFlagPoleTarget(entity)
  if not entity or not DoesEntityExist(entity) or not isTargetReady() then
    return
  end

  pcall(function()
    exports['qb-target']:RemoveTargetEntity(entity)
  end)
end

local function getZoneConfig(zoneId)
  for _, z in ipairs(Config.Zones or {}) do
    if z.id == zoneId then
      return z
    end
  end
  return nil
end

local function formatTimeLeft(seconds)
  local s = math.max(0, math.floor(tonumber(seconds) or 0))
  local mins = math.floor(s / 60)
  local secs = s % 60
  return ('%d:%02d'):format(mins, secs)
end

local function estimateServerNow(zoneState)
  if type(zoneState) ~= 'table' then
    return 0
  end

  local base = math.floor(tonumber(zoneState.serverNow) or 0)
  if base <= 0 then
    return 0
  end

  local receivedAtMs = math.floor(tonumber(zoneState._receivedAtMs) or 0)
  if receivedAtMs <= 0 then
    return base
  end

  local elapsed = math.floor(math.max(0, GetGameTimer() - receivedAtMs) / 1000)
  return base + elapsed
end

local function isDrugStatusZone(zoneDef, zoneState)
  local label = string.lower(tostring((zoneState and zoneState.label) or (zoneDef and zoneDef.label) or ''))
  if label:find('(drugs)', 1, true) then
    return true
  end

  local zoneId = string.lower(tostring((zoneState and zoneState.id) or (zoneDef and zoneDef.id) or ''))
  return zoneId:find('drug', 1, true) ~= nil
end

local function getTrueOwnerId(zoneState)
  if type(zoneState) ~= 'table' then
    return 'none'
  end

  local trueOwner = tostring(zoneState.trueOwner or '')
  if trueOwner == '' or trueOwner == 'neutral' then
    return 'none'
  end

  return trueOwner
end

local function appendDrugTrueOwner(text, zoneDef, zoneState)
  if not isDrugStatusZone(zoneDef, zoneState) then
    return text
  end

  return ('%s True ownership - %s'):format(text, getTrueOwnerId(zoneState))
end

local function getZoneMapStatusText(zoneDef, zoneState)
  local zoneLabel = tostring((zoneState and zoneState.label) or (zoneDef and zoneDef.label) or 'Capture Flag')

  if type(zoneState) ~= 'table' then
    return appendDrugTrueOwner(('~w~%s: not captured'):format(zoneLabel), zoneDef, zoneState)
  end

  local owner = tostring(zoneState.owner or 'neutral')

  if zoneState.capturing == true then
    local capName = tostring(zoneState.capturingName or zoneState.capturingBy or '')
    local endsAt = tonumber(zoneState.captureEndsAt) or 0
    local now = estimateServerNow(zoneState)
    local timeLeft = (endsAt > 0 and now > 0) and math.max(0, endsAt - now) or 0
    if capName ~= '' and capName ~= 'Unknown gang' then
      if timeLeft > 0 then
        return appendDrugTrueOwner(('~o~%s: %s Capturing time: %s'):format(zoneLabel, capName, formatTimeLeft(timeLeft)), zoneDef, zoneState)
      end
      return appendDrugTrueOwner(('~o~%s: %s Capturing time: --'):format(zoneLabel, capName), zoneDef, zoneState)
    end
    if timeLeft > 0 then
      return appendDrugTrueOwner(('~o~%s: Contested time: %s'):format(zoneLabel, formatTimeLeft(timeLeft)), zoneDef, zoneState)
    end
    return appendDrugTrueOwner(('~o~%s: Contested time: --'):format(zoneLabel), zoneDef, zoneState)
  end

  if isPoliceOwner(owner) then
    local ownerName = tostring(zoneState.ownerName or 'Police')
    return appendDrugTrueOwner(('~b~%s: %s Captured'):format(zoneLabel, ownerName), zoneDef, zoneState)
  end

  if owner == '' or owner == 'neutral' then
    return appendDrugTrueOwner(('~w~%s: not captured'):format(zoneLabel), zoneDef, zoneState)
  end

  local ownerName = tostring(zoneState.ownerName or owner)
  return appendDrugTrueOwner(('~r~%s: %s Captured'):format(zoneLabel, ownerName), zoneDef, zoneState)
end

local function getZoneMapStatusTextPlain(zoneDef, zoneState)
  local zoneLabel = tostring((zoneState and zoneState.label) or (zoneDef and zoneDef.label) or 'Capture Flag')

  if type(zoneState) ~= 'table' then
    return appendDrugTrueOwner(('%s: not captured'):format(zoneLabel), zoneDef, zoneState)
  end

  local owner = tostring(zoneState.owner or 'neutral')

  if zoneState.capturing == true then
    local capName = tostring(zoneState.capturingName or zoneState.capturingBy or '')
    local endsAt = tonumber(zoneState.captureEndsAt) or 0
    local now = estimateServerNow(zoneState)
    local timeLeft = (endsAt > 0 and now > 0) and math.max(0, endsAt - now) or 0
    if capName ~= '' and capName ~= 'Unknown gang' then
      if timeLeft > 0 then
        return appendDrugTrueOwner(('%s: %s Capturing time: %s'):format(zoneLabel, capName, formatTimeLeft(timeLeft)), zoneDef, zoneState)
      end
      return appendDrugTrueOwner(('%s: %s Capturing time: --'):format(zoneLabel, capName), zoneDef, zoneState)
    end
    if timeLeft > 0 then
      return appendDrugTrueOwner(('%s: Contested time: %s'):format(zoneLabel, formatTimeLeft(timeLeft)), zoneDef, zoneState)
    end
    return appendDrugTrueOwner(('%s: Contested time: --'):format(zoneLabel), zoneDef, zoneState)
  end

  if isPoliceOwner(owner) then
    local ownerName = tostring(zoneState.ownerName or 'Police')
    return appendDrugTrueOwner(('%s: %s Captured'):format(zoneLabel, ownerName), zoneDef, zoneState)
  end

  if owner == '' or owner == 'neutral' then
    return appendDrugTrueOwner(('%s: not captured'):format(zoneLabel), zoneDef, zoneState)
  end

  local ownerName = tostring(zoneState.ownerName or owner)
  return appendDrugTrueOwner(('%s: %s Captured'):format(zoneLabel, ownerName), zoneDef, zoneState)
end

local function getZoneStatusTextColor(zoneState)
  if type(zoneState) == 'table' and zoneState.capturing == true then
    return 255, 170, 0, 230 -- orange
  end

  local owner = type(zoneState) == 'table' and tostring(zoneState.owner or 'neutral') or 'neutral'
  if isPoliceOwner(owner) then
    return 90, 160, 255, 230 -- police blue
  end
  if owner == '' or owner == 'neutral' then
    return 255, 255, 255, 230 -- white
  end
  return 255, 70, 70, 230 -- gang red
end

local function getStatusLabelCoord(zoneDef)
  local sourcePos = (zoneDef and zoneDef.center) or (zoneDef and zoneDef.flagPos)
  if not sourcePos then
    return nil
  end

  return {
    x = sourcePos.x,
    y = sourcePos.y + 125.0,
    z = sourcePos.z + 2.0
  }
end

local function getStatusBlipColour(zoneState)
  local owner = type(zoneState) == 'table' and tostring(zoneState.owner or 'neutral') or 'neutral'
  if type(zoneState) == 'table' and zoneState.capturing == true then
    return Config.Blips.colours.capturing -- orange
  end
  if isPoliceOwner(owner) then
    return Config.Blips.colours.police -- blue
  end
  if owner == '' or owner == 'neutral' then
    return Config.Blips.colours.neutral -- white
  end
  return Config.Blips.colours.gang -- red
end

local function updateZoneStatusMapBlip(zoneDef, zoneState)
  if not zoneDef then return end
  local blip = zoneStatusMapBlips[zoneDef.id]
  if not blip or not DoesBlipExist(blip) then return end

  BeginTextCommandSetBlipName('STRING')
  AddTextComponentString(getZoneMapStatusTextPlain(zoneDef, zoneState))
  EndTextCommandSetBlipName(blip)

  SetBlipColour(blip, getStatusBlipColour(zoneState))
end

local function updateZoneBlipName(zoneDef, zoneState)
  if not zoneDef then return end
  local blip = zoneBlips[zoneDef.id]
  if not blip or not DoesBlipExist(blip) then return end

  local text = getZoneMapStatusText(zoneDef, zoneState)
  BeginTextCommandSetBlipName('STRING')
  AddTextComponentString(text)
  EndTextCommandSetBlipName(blip)
end

local function addFlagPoleTarget(zoneId, entity)
  if not entity or not DoesEntityExist(entity) or not isTargetReady() then
    return
  end

  removeFlagPoleTarget(entity)

  local zoneDef = getZoneConfig(zoneId)
  local options = {
    {
      type = 'client',
      icon = 'fas fa-flag',
      label = 'Capture Zone',
      action = function()
        local ped = PlayerPedId()
        local weapon = GetSelectedPedWeapon(ped)
        if not weapon or weapon == 0 or weapon == GetHashKey('WEAPON_UNARMED') then
          QBCore.Functions.Notify('You must have a gun in your hand to capture this zone.', 'error')
          return
        end
        TriggerServerEvent('gc:startCapture', zoneId)
      end
    }
  }

  if not zoneDef or zoneDef.truckEnabled ~= false then
    if not (Config.GlobalTruckMissions and Config.GlobalTruckMissions.Enabled) then
      options[#options + 1] = {
        type = 'client',
        icon = 'fas fa-truck',
        label = 'Start Truck Mission',
        action = function()
          TriggerServerEvent('gc:startTruckMission', zoneId)
        end
      }
    end
    options[#options + 1] = {
      type = 'client',
      icon = 'fas fa-box-open',
      label = 'Unload Truck',
      canInteract = function()
        return canUseTruckUnloadTarget()
      end,
      action = function()
        if cachedGangData ~= nil and not canUseTruckUnloadTarget() then
          QBCore.Functions.Notify('Your gang must be OFFICIAL to unload trucks!', 'error')
          return
        end
        TriggerServerEvent('gc:startUnload', zoneId)
      end
    }
  end

  local drugMissionCfg = (Config.CartelCampaign and Config.CartelCampaign.DrugMissions) or {}
  if drugMissionCfg.Enabled == true and tostring(drugMissionCfg.ZoneId or Config.CartelCampaign.DefaultZoneId or '') == tostring(zoneId) then
    options[#options + 1] = {
      type = 'client',
      icon = 'fas fa-handshake',
      label = 'Run Drug Mission',
      canInteract = function()
        return canUseTruckUnloadTarget()
      end,
      action = function()
        if cachedGangData ~= nil and not canUseTruckUnloadTarget() then
          QBCore.Functions.Notify('Your gang must be OFFICIAL to run cartel drug missions!', 'error')
          return
        end
        TriggerServerEvent('gc:startDrugZoneMission', zoneId)
      end
    }
  end

  exports['qb-target']:AddTargetEntity(entity, {
    options = options,
    distance = 3.0
  })
end

-- Client-side validation for capper state
RegisterNetEvent('gc:validateCapper')
AddEventHandler('gc:validateCapper', function(zoneId, cb)
    local ped = PlayerPedId()
    local isValid = true

    if not DoesEntityExist(ped) or IsPedFatallyInjured(ped) or GetEntityHealth(ped) <= 0 then
        isValid = false
    end

    -- Check if player is still in the zone
    local zone = nil
    for _, z in ipairs(Config.Zones) do
        if z.id == zoneId then zone = z; break end
    end

    if zone then
        local pos = GetEntityCoords(ped)
        local dist = #(pos - zone.flagPos)
        if dist > 10.0 then  -- Slightly larger than interaction distance
            isValid = false
        end
    end

    cb(isValid)
end)

-- Load the flagpole model
local function loadModel(model)
  RequestModel(model)
  while not HasModelLoaded(model) do
    Wait(0)
  end
end

-- Create or update flagpole at the given position
local function createFlagPole(zoneId, pos, heading)
  if flagPoles[zoneId] and DoesEntityExist(flagPoles[zoneId]) then
    removeFlagPoleTarget(flagPoles[zoneId])
    DeleteEntity(flagPoles[zoneId])
  end

  local model = Config.FlagPole.model
  loadModel(model)

  flagPoles[zoneId] = CreateObject(
    GetHashKey(model),
    pos.x, pos.y, pos.z - Config.FlagPole.zOffset,
    false, true, true
  )

  SetEntityHeading(flagPoles[zoneId], heading)
  FreezeEntityPosition(flagPoles[zoneId], true)
  SetEntityAsMissionEntity(flagPoles[zoneId], true, true)
  SetModelAsNoLongerNeeded(model)

  addFlagPoleTarget(zoneId, flagPoles[zoneId])
end

local function refreshBlips()
  -- Clean up existing blips
  for _, b in pairs(zoneBlips) do if DoesBlipExist(b) then RemoveBlip(b) end end
  for _, r in pairs(zoneRings) do if DoesBlipExist(r) then RemoveBlip(r) end end
  for _, s in pairs(zoneStatusMapBlips) do if DoesBlipExist(s) then RemoveBlip(s) end end

  zoneBlips, zoneRings, zoneStatusMapBlips = {}, {}, {}

  -- Create new blips and flagpoles
  for _, z in ipairs(Config.Zones) do
    -- Create zone blip
    local blip = AddBlipForCoord(z.flagPos.x, z.flagPos.y, z.flagPos.z)
    SetBlipSprite(blip, Config.Blips.sprite)
    SetBlipScale(blip, Config.Blips.scale)
    SetBlipColour(blip, Config.Blips.colours.neutral)
    SetBlipAsShortRange(blip, false)
    zoneBlips[z.id] = blip
    updateZoneBlipName(z, zoneStates[z.id])

    -- Create zone radius ring
    local ring = AddBlipForRadius(z.center.x, z.center.y, z.center.z, z.radius + 0.0)
    SetBlipColour(ring, Config.Blips.colours.neutral)
    SetBlipAlpha(ring, 128)
    zoneRings[z.id] = ring

    local statusPos = getStatusLabelCoord(z)
    if statusPos then
      local statusBlip = AddBlipForCoord(statusPos.x, statusPos.y, statusPos.z)
      SetBlipSprite(statusBlip, 1)
      SetBlipScale(statusBlip, 0.25)
      SetBlipDisplay(statusBlip, 4) -- pause map only
      SetBlipAsShortRange(statusBlip, false)
      SetBlipHiddenOnLegend(statusBlip, true)
      zoneStatusMapBlips[z.id] = statusBlip
      updateZoneStatusMapBlip(z, zoneStates[z.id])
    end

    -- Create flagpole
    createFlagPole(z.id, z.flagPos, z.flagHeading or 0.0)
  end
end

-- Initialize blips and flagpoles
CreateThread(function()
  while not NetworkIsSessionStarted() do Wait(0) end
  refreshBlips()
end)

CreateThread(function()
  while GetResourceState('qb-target') ~= 'started' do
    Wait(1000)
  end

  Wait(500)
  for zoneId, entity in pairs(flagPoles) do
    addFlagPoleTarget(zoneId, entity)
  end
end)

RegisterNetEvent('gc:zonesData', function(states)
  local receivedAtMs = GetGameTimer()
  for _, z in ipairs(Config.Zones) do
    local s = states[z.id]
    if s then
      s._receivedAtMs = receivedAtMs
      zoneStates[z.id] = s
      local colour = blipColourFor(s.owner, s.capturing)
      if zoneBlips[z.id] and DoesBlipExist(zoneBlips[z.id]) then SetBlipColour(zoneBlips[z.id], colour) end
      if zoneRings[z.id] and DoesBlipExist(zoneRings[z.id]) then SetBlipColour(zoneRings[z.id], colour) end
      updateZoneBlipName(z, s)
      updateZoneStatusMapBlip(z, s)
    end
  end
end)

CreateThread(function()
  while true do
    local hasActiveCapture = false
    for _, z in ipairs(Config.Zones or {}) do
      local s = zoneStates[z.id]
      if s and s.capturing == true then
        hasActiveCapture = true
        updateZoneBlipName(z, s)
        updateZoneStatusMapBlip(z, s)
      end
    end

    if hasActiveCapture then
      Wait(1000)
    else
      Wait(2500)
    end
  end
end)

-- Handle unload progress bar start
RegisterNetEvent('gc:startUnloadProgress')
AddEventHandler('gc:startUnloadProgress', function(duration, zoneId)
    local seconds = math.max(1, math.floor(tonumber(duration) or 1))
    unloadProgress.active = true
    unloadProgress.zoneId = zoneId

    QBCore.Functions.Progressbar('unloadTruck', 'Unloading Truck...', seconds * 1000, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = false,
    }, {}, {}, {}, function() -- On success
        unloadProgress.active = false
        unloadProgress.zoneId = nil
        TriggerServerEvent('gc:unloadTruck', zoneId)
    end, function() -- On cancel
        unloadProgress.active = false
        unloadProgress.zoneId = nil
        TriggerServerEvent('gc:cancelUnload', zoneId)
        QBCore.Functions.Notify('Unload cancelled.', 'error')
    end)
end)

RegisterNetEvent('gc:stopUnloadProgress')
AddEventHandler('gc:stopUnloadProgress', function(zoneId)
  if not unloadProgress.active then return end
  if zoneId and unloadProgress.zoneId and zoneId ~= unloadProgress.zoneId then return end

  TriggerEvent('progressbar:client:cancel')
  unloadProgress.active = false
  unloadProgress.zoneId = nil
end)

RegisterNetEvent('gc:startDrugZoneMissionProgress')
AddEventHandler('gc:startDrugZoneMissionProgress', function(duration, zoneId, label)
  if drugMissionProgress.active then
    QBCore.Functions.Notify('You are already running a cartel mission.', 'error')
    return
  end

  local seconds = math.max(1, math.floor(tonumber(duration) or 1))
  drugMissionProgress.active = true
  drugMissionProgress.zoneId = zoneId

  QBCore.Functions.Progressbar('drugZoneMission', tostring(label or 'Running cartel mission...'), seconds * 1000, false, true, {
    disableMovement = false,
    disableCarMovement = false,
    disableMouse = false,
    disableCombat = false
  }, {}, {}, {}, function()
    drugMissionProgress.active = false
    drugMissionProgress.zoneId = nil
    TriggerServerEvent('gc:completeDrugZoneMission', zoneId)
  end, function()
    drugMissionProgress.active = false
    drugMissionProgress.zoneId = nil
    TriggerServerEvent('gc:cancelDrugZoneMission', zoneId)
    QBCore.Functions.Notify('Cartel mission cancelled.', 'error')
  end)
end)

RegisterNetEvent('gc:stopDrugZoneMissionProgress')
AddEventHandler('gc:stopDrugZoneMissionProgress', function(zoneId)
  if activeDrugMission and (not zoneId or activeDrugMission.zoneId == zoneId) then
    endDrugMissionClient()
  end

  if not drugMissionProgress.active then return end
  if zoneId and drugMissionProgress.zoneId and zoneId ~= drugMissionProgress.zoneId then return end

  TriggerEvent('progressbar:client:cancel')
  drugMissionProgress.active = false
  drugMissionProgress.zoneId = nil
end)

RegisterNetEvent('gc:startDrugZoneMissionClient')
AddEventHandler('gc:startDrugZoneMissionClient', function(data)
  endDrugMissionClient()

  local payload = data or {}
  activeDrugMission = {
    active = true,
    zoneId = payload.zoneId,
    kind = tostring(payload.kind or 'gather'),
    label = tostring(payload.label or 'Cartel Mission'),
    vehicleNetId = tonumber(payload.vehicleNetId),
    vehicleCoords = asVector3(payload.vehicleCoords),
    cargoLabel = tostring(payload.cargoLabel or 'drug cargo'),
    pickupLabel = tostring(payload.pickupLabel or 'package'),
    pickupCoords = asVector3(payload.pickupCoords),
    returnCoords = asVector3(payload.returnCoords),
    collectSeconds = math.max(1, math.floor(tonumber(payload.collectSeconds) or 8)),
    pickupRadius = tonumber(payload.pickupRadius) or 3.0,
    returnRadius = tonumber(payload.returnRadius) or 18.0,
    pickupCollected = tostring(payload.kind or '') == 'vehicle',
    collecting = false,
    routeStage = nil,
    blips = {}
  }

  if activeDrugMission.kind == 'gather' and activeDrugMission.pickupCoords then
    activeDrugMission.blips.pickup = addCoordBlip(activeDrugMission.pickupCoords, activeDrugMission.label, 501, 5)
    routeDrugMissionBlip('pickup')
  elseif activeDrugMission.kind == 'vehicle' and activeDrugMission.vehicleCoords then
    activeDrugMission.blips.vehicleSpawn = addCoordBlip(activeDrugMission.vehicleCoords, 'Loaded Drug Vehicle', 67, 5)
    routeDrugMissionBlip('vehicleSpawn')
  end

  if activeDrugMission.returnCoords then
    activeDrugMission.blips.returnPoint = addCoordBlip(activeDrugMission.returnCoords, 'Drug Yard Turn-In', 514, 2)
  end
end)

RegisterNetEvent('gc:drugZoneMissionPickupCollected')
AddEventHandler('gc:drugZoneMissionPickupCollected', function(zoneId)
  if not activeDrugMission or (zoneId and activeDrugMission.zoneId ~= zoneId) then return end
  activeDrugMission.pickupCollected = true
  if activeDrugMission.blips and activeDrugMission.blips.pickup and DoesBlipExist(activeDrugMission.blips.pickup) then
    RemoveBlip(activeDrugMission.blips.pickup)
    activeDrugMission.blips.pickup = nil
  end
  if activeDrugMission.blips and activeDrugMission.blips.returnPoint and DoesBlipExist(activeDrugMission.blips.returnPoint) then
    routeDrugMissionBlip('returnPoint')
  end
end)

RegisterNetEvent('gc:finishDrugZoneMissionClient')
AddEventHandler('gc:finishDrugZoneMissionClient', function(zoneId)
  if zoneId and activeDrugMission and activeDrugMission.zoneId ~= zoneId then return end
  endDrugMissionClient()
end)

RegisterNetEvent('gc:removeDrugMissionVehicle')
AddEventHandler('gc:removeDrugMissionVehicle', function(netId)
  if activeDrugMission and tonumber(activeDrugMission.vehicleNetId) == tonumber(netId) then
    endDrugMissionClient()
  end

  local entity = NetworkGetEntityFromNetworkId(tonumber(netId) or 0)
  if entity and entity ~= 0 and DoesEntityExist(entity) then
    SetEntityAsMissionEntity(entity, false, false)
    DeleteEntity(entity)
  end
end)

CreateThread(function()
  while true do
    if not activeDrugMission or not activeDrugMission.active then
      Wait(750)
    else
      local wait = 250
      local ped = PlayerPedId()
      local coords = GetEntityCoords(ped)

      if activeDrugMission.kind == 'vehicle' then
        local vehicle = NetworkGetEntityFromNetworkId(tonumber(activeDrugMission.vehicleNetId) or 0)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) and (not activeDrugMission.blips.vehicle or not DoesBlipExist(activeDrugMission.blips.vehicle)) then
          activeDrugMission.blips.vehicle = AddBlipForEntity(vehicle)
          SetBlipSprite(activeDrugMission.blips.vehicle, 67)
          SetBlipColour(activeDrugMission.blips.vehicle, 5)
          SetBlipScale(activeDrugMission.blips.vehicle, 0.85)
          BeginTextCommandSetBlipName('STRING')
          AddTextComponentString('Loaded Drug Vehicle')
          EndTextCommandSetBlipName(activeDrugMission.blips.vehicle)
          if not activeDrugMission.inMissionVehicle then
            routeDrugMissionBlip('vehicle')
          end
        end

        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
          local inMissionVehicle = GetVehiclePedIsIn(ped, false) == vehicle
          if inMissionVehicle and not activeDrugMission.inMissionVehicle then
            activeDrugMission.inMissionVehicle = true
            if activeDrugMission.blips.vehicleSpawn and DoesBlipExist(activeDrugMission.blips.vehicleSpawn) then
              RemoveBlip(activeDrugMission.blips.vehicleSpawn)
              activeDrugMission.blips.vehicleSpawn = nil
            end
            routeDrugMissionBlip('returnPoint')
          elseif (not inMissionVehicle) and activeDrugMission.inMissionVehicle then
            activeDrugMission.inMissionVehicle = false
          end
        end
      end

      if activeDrugMission.kind == 'gather' and not activeDrugMission.pickupCollected and activeDrugMission.pickupCoords then
        local dist = #(coords - activeDrugMission.pickupCoords)
        if dist < 35.0 then
          wait = 0
          DrawMarker(2, activeDrugMission.pickupCoords.x, activeDrugMission.pickupCoords.y, activeDrugMission.pickupCoords.z + 0.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 52, 211, 153, 190, false, true, 2, false, nil, nil, false)
          if dist <= activeDrugMission.pickupRadius then
            draw3DText(activeDrugMission.pickupCoords.x, activeDrugMission.pickupCoords.y, activeDrugMission.pickupCoords.z + 0.65, ('~g~E~w~ - Collect %s'):format(activeDrugMission.pickupLabel))
            if IsControlJustPressed(0, 38) and not activeDrugMission.collecting then
              activeDrugMission.collecting = true
              QBCore.Functions.Progressbar('drugMissionCollect', ('Collecting %s...'):format(activeDrugMission.pickupLabel), activeDrugMission.collectSeconds * 1000, false, true, {
                disableMovement = true,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true
              }, {}, {}, {}, function()
                if activeDrugMission then
                  activeDrugMission.collecting = false
                  activeDrugMission.pickupCollected = true
                  TriggerServerEvent('gc:collectDrugZoneMissionPickup', activeDrugMission.zoneId)
                end
              end, function()
                if activeDrugMission then activeDrugMission.collecting = false end
                QBCore.Functions.Notify('Collection cancelled.', 'error')
              end)
            end
          end
        end
      elseif activeDrugMission.returnCoords then
        local dist = #(coords - activeDrugMission.returnCoords)
        if dist < 45.0 then
          wait = 0
          DrawMarker(1, activeDrugMission.returnCoords.x, activeDrugMission.returnCoords.y, activeDrugMission.returnCoords.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, activeDrugMission.returnRadius * 2.0, activeDrugMission.returnRadius * 2.0, 1.0, 52, 211, 153, 80, false, true, 2, false, nil, nil, false)
          if dist <= activeDrugMission.returnRadius then
            local text = activeDrugMission.kind == 'vehicle'
              and ('~g~E~w~ - Turn in loaded vehicle (%s)'):format(activeDrugMission.cargoLabel)
              or '~g~E~w~ - Turn in package'
            draw3DText(activeDrugMission.returnCoords.x, activeDrugMission.returnCoords.y, activeDrugMission.returnCoords.z + 0.8, text)
            if IsControlJustPressed(0, 38) then
              TriggerServerEvent('gc:completeDrugZoneMission', activeDrugMission.zoneId)
            end
          end
        end
      end

      Wait(wait)
    end
  end
end)

RegisterNetEvent('gc:startCaptureProgress')
AddEventHandler('gc:startCaptureProgress', function(duration, zoneId)
  local seconds = math.max(1, math.floor(tonumber(duration) or 1))
  captureProgress.active = true
  captureProgress.zoneId = zoneId

  QBCore.Functions.Progressbar('captureZone', 'Capturing Zone...', seconds * 1000, false, false, {
    disableMovement = false,
    disableCarMovement = false,
    disableMouse = false,
    disableCombat = false
  }, {}, {}, {}, function()
    captureProgress.active = false
    captureProgress.zoneId = nil
  end, function()
    captureProgress.active = false
    captureProgress.zoneId = nil
  end)
end)

RegisterNetEvent('gc:stopCaptureProgress')
AddEventHandler('gc:stopCaptureProgress', function(zoneId)
  if not captureProgress.active then return end
  if zoneId and captureProgress.zoneId and zoneId ~= captureProgress.zoneId then return end

  TriggerEvent('progressbar:client:cancel')
  captureProgress.active = false
  captureProgress.zoneId = nil
end)

CreateThread(function()
  while true do
    local sleep = 1000
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    for _, z in ipairs(Config.Zones) do
      local dist = #(pos - z.flagPos)
      if dist < 3.0 then
        sleep = 0
        draw3DText(z.flagPos.x, z.flagPos.y, z.flagPos.z + 1.0, ("~y~%s~s~\nUse Third Eye (ALT)"):format(z.label))
      end
    end
    Wait(sleep)
  end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
  if resourceName ~= GetCurrentResourceName() then return end
  for _, entity in pairs(flagPoles) do
    removeFlagPoleTarget(entity)
  end
end)
