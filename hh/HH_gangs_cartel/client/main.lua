-- Debug print function with timestamp
local QBCore = nil

local function debugPrint(...)
  if not Config.Debug then
    return
  end
  local args = {...}
  local str = '^3[Gangs Debug]^7 '
  for i = 1, #args do
    local arg = args[i]
    if type(arg) == 'table' then
      str = str .. json.encode(arg) .. ' '
    else
      str = str .. tostring(arg) .. ' '
    end
  end
  print(str)
end

local function debugQuestPayload(context, gangData)
  if not gangData then
    debugPrint(context, 'gangData=nil')
    return
  end

  local progression = gangData.progression or {}
  local questLog = gangData.questLog or {}
  local daily = (type(questLog.daily) == 'table') and #questLog.daily or 0
  local weekly = (type(questLog.weekly) == 'table') and #questLog.weekly or 0
  local monthly = (type(questLog.monthly) == 'table') and #questLog.monthly or 0

  debugPrint(context, ('gang=%s level=%s xp=%s/%s quests(d/w/m)=%d/%d/%d'):format(
    tostring(gangData.id or 'nil'),
    tostring(progression.level or 'nil'),
    tostring(progression.xpIntoLevel or progression.xp or 'nil'),
    tostring(progression.nextLevelRequirement or progression.nextLevelXp or 'nil'),
    daily, weekly, monthly
  ))
end

local function ensureGangProgressionData(gangData, context, cb)
  if type(cb) ~= 'function' then return end
  if not gangData or type(gangData) ~= 'table' then
    cb(gangData)
    return
  end

  local hasProgression = type(gangData.progression) == 'table'
  local questLog = gangData.questLog
  local hasQuestLog = type(questLog) == 'table' and (
    type(questLog.daily) == 'table' or
    type(questLog.weekly) == 'table' or
    type(questLog.monthly) == 'table'
  )

  if hasProgression and hasQuestLog then
    cb(gangData)
    return
  end

  if not (QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback) then
    debugPrint(context or 'ensureGangProgressionData', 'QBCore callback unavailable for snapshot fallback')
    cb(gangData)
    return
  end

  debugPrint(context or 'ensureGangProgressionData', 'requesting progression snapshot fallback')
  QBCore.Functions.TriggerCallback('gangs:server:getGangProgressionSnapshot', function(snapshot)
    if snapshot and type(snapshot) == 'table' then
      gangData.progression = snapshot.progression or gangData.progression
      gangData.questLog = snapshot.quests or gangData.questLog
      gangData.questResets = snapshot.resetsAt or gangData.questResets
      debugPrint(context or 'ensureGangProgressionData', 'snapshot fallback merged')
    else
      debugPrint(context or 'ensureGangProgressionData', 'snapshot fallback missing')
    end
    cb(gangData)
  end, gangData.id)
end

-- Initialize QBCore
local gangUiOpen = false
local hasReportedSpawnReady = false

local function isPlayerSpawnReadyForGangTrucks()
  local ped = PlayerPedId()
  if not ped or ped == 0 or not DoesEntityExist(ped) then
    return false
  end

  if not NetworkIsPlayerActive(PlayerId()) then
    return false
  end

  if not (QBCore and QBCore.Functions and QBCore.Functions.GetPlayerData) then
    return false
  end

  local playerData = QBCore.Functions.GetPlayerData()
  return playerData ~= nil and playerData.citizenid ~= nil
end

local function reportSpawnReadyIfNeeded(context)
  if hasReportedSpawnReady or not isPlayerSpawnReadyForGangTrucks() then
    return false
  end

  hasReportedSpawnReady = true
  debugPrint('Reporting player spawn-ready to server:', context or 'unknown')
  TriggerServerEvent('gc:playerSpawnReady')
  return true
end

local function SetGangUiOpenState(isOpen)
  gangUiOpen = isOpen == true
  SetNuiFocus(gangUiOpen, gangUiOpen)
  -- Critical: do not forward game controls while NUI is open.
  SetNuiFocusKeepInput(false)
end

CreateThread(function()
  while true do
    if gangUiOpen then
      -- Block movement/combat/vehicle controls while menu is open.
      DisableControlAction(0, 1, true)   -- Look left/right
      DisableControlAction(0, 2, true)   -- Look up/down
      DisableControlAction(0, 21, true)  -- Sprint
      DisableControlAction(0, 22, true)  -- Jump
      DisableControlAction(0, 24, true)  -- Attack
      DisableControlAction(0, 25, true)  -- Aim
      DisableControlAction(0, 30, true)  -- Move left/right
      DisableControlAction(0, 31, true)  -- Move forward/back
      DisableControlAction(0, 32, true)  -- Move up only
      DisableControlAction(0, 33, true)  -- Move down only
      DisableControlAction(0, 34, true)  -- Move left only
      DisableControlAction(0, 35, true)  -- Move right only
      DisableControlAction(0, 37, true)  -- Weapon wheel
      DisableControlAction(0, 44, true)  -- Cover
      DisableControlAction(0, 45, true)  -- Reload
      DisableControlAction(0, 71, true)  -- Vehicle accelerate
      DisableControlAction(0, 72, true)  -- Vehicle brake
      DisableControlAction(0, 75, true)  -- Exit vehicle
      DisableControlAction(0, 140, true) -- Melee light
      DisableControlAction(0, 141, true) -- Melee heavy
      DisableControlAction(0, 142, true) -- Melee alt
      DisableControlAction(0, 257, true) -- Attack 2
      DisablePlayerFiring(PlayerId(), true)
      Wait(0)
    else
      Wait(250)
    end
  end
end)

CreateThread(function()
  while not QBCore do
    QBCore = exports['qb-core']:GetCoreObject()
    if not QBCore then
      debugPrint('Waiting for QBCore to be ready...')
      Wait(500)
    end
  end
  debugPrint('QBCore is now available')
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
  hasReportedSpawnReady = false
  CreateThread(function()
    Wait(3000)
    reportSpawnReadyIfNeeded('qb_loaded')
  end)
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
  hasReportedSpawnReady = false
end)

AddEventHandler('playerSpawned', function()
  CreateThread(function()
    Wait(2000)
    reportSpawnReadyIfNeeded('player_spawned')
  end)
end)

AddEventHandler('onClientResourceStart', function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  CreateThread(function()
    for _ = 1, 60 do
      if reportSpawnReadyIfNeeded('resource_start') then
        return
      end
      Wait(1000)
    end
  end)
end)

-- Notify player
RegisterNetEvent('gc:notify', function(msg)
  debugPrint('Showing notification:', msg)
  BeginTextCommandThefeedPost('STRING')
  AddTextComponentSubstringPlayerName(tostring(msg))
  EndTextCommandThefeedPostTicker(false, false)
end)

-- Centralized menu focus handler
RegisterNetEvent('gc:openMenuWithFocus', function(gangData, mode)
  debugPrint('Opening menu with focus - gangData:', gangData, 'mode:', mode)
  SetNuiFocus(true, true)
  SetGangUiOpenState(true)
end)

-- Global variable to store current invites
local currentInvites = {}

-- Update stored invites when server sends update
RegisterNetEvent('gc:updateInvites', function(invites)
  debugPrint('Updating invites:', invites)
  currentInvites = invites or {}
  SendNUIMessage({
    type = 'updateInvites',
    invites = currentInvites
  })
end)

-- Open gang app
RegisterNetEvent('gc:openApp', function(gangData)
  debugPrint('Opening gang app with data:', gangData)

  -- Set NUI focus and send data
  SetNuiFocus(true, true)
  SetGangUiOpenState(true)

  -- Send NUI message with current invites (not empty)
  SendNUIMessage({
    type = 'open',
    gang = gangData,
    invites = currentInvites
  })

  debugPrint('NUI message sent successfully with invites count:', #currentInvites)
end)

RegisterNetEvent('gc:receiveInvite', function(payload)
  debugPrint('Received gang invite payload:', payload)
  if payload and type(payload) == 'table' and type(payload.invites) == 'table' then
    currentInvites = payload.invites
  end

  local gangLabel = payload and payload.gangLabel or 'a gang'
  local inviterName = payload and payload.inviterName or 'Someone'
  QBCore.Functions.Notify(('%s invited you to %s. Use /gang to accept.'):format(inviterName, gangLabel), 'primary', 6500)

  SendNUIMessage({
    type = 'updateInvites',
    invites = currentInvites
  })
end)

local function fetchGangInvites(cb)
  if not (QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback) then
    if type(cb) == 'function' then
      cb(currentInvites or {})
    end
    return
  end

  QBCore.Functions.TriggerCallback('gangs:server:getGangInvites', function(invites)
    currentInvites = invites or {}
    if type(cb) == 'function' then
      cb(currentInvites)
    end
  end)
end

-- NUI Callbacks
RegisterNUICallback('close', function(_, cb)
  debugPrint('Closing NUI')

  -- Ensure proper order of disabling focus
  SetGangUiOpenState(false)
  SetNuiFocus(false, false)

  -- Additional safeguard thread to ensure cursor is disabled
  Citizen.CreateThread(function()
    Citizen.Wait(50)
    if IsNuiFocused() then
      debugPrint('NUI still focused after close, forcing disable')
      SetGangUiOpenState(false)
      SetNuiFocus(false, false)
    end

    -- Additional check after another delay
    Citizen.Wait(50)
    if IsNuiFocused() then
      debugPrint('NUI STILL focused, final force disable')
      SetGangUiOpenState(false)
      SetNuiFocus(false, false)
    end

    -- Re-enable player controls if they were disabled
    EnableAllControlActions(0)
    SetPlayerCanDoDriveBy(PlayerId(), true)
  end)
  cb(true)
end)

RegisterNUICallback('createGang', function(data, cb)
  debugPrint('Creating gang:', data.label)
  TriggerServerEvent('gc:createGang', data.label)
  cb(true)
end)

RegisterNUICallback('setFreq', function(data, cb)
  local freq = tonumber(data.freq)
  debugPrint('Setting frequency:', freq)
  if freq then
    TriggerServerEvent('gc:setFreq', freq)
  end
  cb(true)
end)

RegisterNUICallback('invite', function(data, cb)
  local target = tonumber(data.target)
  debugPrint('Inviting player:', target)
  if target then
    TriggerServerEvent('gc:invite', target)
  end
  cb(true)
end)

RegisterNUICallback('acceptInvite', function(data, cb)
  local gangId = tonumber(data.gangId)
  debugPrint('Accepting invite to gang:', gangId)
  if gangId then
    TriggerServerEvent('gc:acceptInvite', gangId)
  end
  cb(true)
end)

RegisterNUICallback('setMemberRankByCitizenId', function(data, cb)
  local citizenid = data.citizenid
  local rank = tonumber(data.rank)
  debugPrint('Setting rank by citizenid:', {citizenid = citizenid, rank = rank})
  if citizenid and rank then
    TriggerServerEvent('gc:setMemberRankByCitizenId', citizenid, rank)
  end
  cb(true)
end)

RegisterNUICallback('kickMember', function(data, cb)
  local target = data.target
  debugPrint('Kicking member:', target)
  if target and target ~= '' then
    TriggerServerEvent('gc:kickMember', target)
  end
  cb(true)
end)

RegisterNUICallback('deposit', function(data, cb)
  local amount = tonumber(data.amount)
  debugPrint('Depositing money:', amount)
  if amount and amount > 0 then
    TriggerServerEvent('gc:deposit', amount)
  end
  cb(true)
end)

RegisterNUICallback('withdraw', function(data, cb)
  local amount = tonumber(data.amount)
  debugPrint('Withdrawing money:', amount)
  if amount and amount > 0 then
    TriggerServerEvent('gc:withdraw', amount)
  end
  cb(true)
end)

RegisterNUICallback('leaveGang', function(data, cb)
  debugPrint('NUI Callback: leaveGang request received')
  TriggerServerEvent('gc:leaveGang')
  debugPrint('Server event gc:leaveGang triggered, callback done')
  cb(true)
end)

RegisterNUICallback('setPermission', function(data, cb)
  local rankId = tonumber(data.rankId)
  local key = data.key
  local value = data.value
  debugPrint('Setting permission:', {rankId = rankId, key = key, value = value})
  if rankId and key then
    TriggerServerEvent('gc:setPermission', rankId, key, value)
  end
  cb(true)
end)

RegisterNUICallback('inviteByName', function(data, cb)
  local name = data.name
  debugPrint('Inviting player by name:', name)
  if name and name ~= '' then
    TriggerServerEvent('gc:inviteByName', name)
  end
  cb(true)
end)

RegisterNUICallback('switchMode', function(data, cb)
  local mode = data.mode
  debugPrint('Switching mode to:', mode)
  -- Process callback first
  cb(true)
  -- Reopen with new mode after small delay
  Citizen.Wait(100)
  if mode == 'enhanced' then
    QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
      SendNUIMessage({
        type = 'open',
        gang = gangData,
        invites = currentInvites,
        mode = 'enhanced'
      })
      SetNuiFocus(true, true)
      SetGangUiOpenState(true)
    end)
  end
end)

RegisterNUICallback('getGangData', function(_, cb)
  if not (QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback) then
    cb({ ok = false, reason = 'qbcore_unavailable' })
    return
  end

  QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
    SendNUIMessage({
      type = 'updateGang',
      gang = gangData
    })
    cb({ ok = true })
  end)
end)

-- Gang data updates
RegisterNetEvent('gc:updateGang', function(gangData)
  debugPrint('Updating gang data:', gangData)
  SendNUIMessage({
    type = 'updateGang',
    gang = gangData
  })
end)

RegisterNetEvent('gc:updateInvites', function(invites)
  debugPrint('Updating invites:', invites)
  currentInvites = invites or {}
  SendNUIMessage({
    type = 'updateInvites',
    invites = currentInvites
  })
end)

-- Handle gang menu reset after leaving gang
RegisterNetEvent('gc:resetGangMenu', function()
  debugPrint('Resetting gang menu after leave')

  -- Disable focus and cursor first
  SetGangUiOpenState(false)
  SetNuiFocus(false, false)

  -- Send a close message to hide the menu immediately
  SendNUIMessage({
    type = 'close'
  })

  debugPrint('Gang menu reset and closed')
end)

-- Handle gang data refresh when progress updates
RegisterNetEvent('gc:refreshGangData', function()
  debugPrint('🔄 Refreshing gang data after progress update triggered')

  -- Ensure we have a proper delay to avoid conflicts
  Citizen.Wait(100)

  -- Request fresh gang data from server and update menu
  if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
    debugPrint('🔄 Using QBCore callback for refresh')

    QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
      debugPrint('Received refreshed gang data:', type(gangData))
      debugQuestPayload('refreshGangData payload', gangData)

      if gangData then
        debugPrint('🔄 Gang data found - ID:', gangData.id, 'Official:', tostring(gangData.official))
        debugPrint('🔄 Bank balance:', gangData.bank or 'nil')
        debugPrint('🔄 Member count: checking...')

        -- Log task progress
        if gangData.tasks then
          debugPrint('🔄 Task progress:')
          for taskKey, progress in pairs(gangData.tasks) do
            debugPrint('  -', taskKey, ':', progress)
          end
        end
      else
        debugPrint('🔄 No gang data received - player may not be in a gang')
      end

      -- Always send update to NUI, even if nil (will show creation mode)
      SendNUIMessage({
        type = 'updateGang',
        gang = gangData
      })

      debugPrint('✅ Gang data refresh completed')
    end)
  else
    debugPrint('❌ QBCore callback system not available for refresh')
    -- Fallback: send nil to trigger creation mode
    SendNUIMessage({
      type = 'updateGang',
      gang = nil
    })
  end
end)

-- Zone events
RegisterNetEvent('gc:zonesData', function(data)
  debugPrint('Received zones data - sending to NUI only')
  SendNUIMessage({
    type = 'zones',
    zones = data or {}
  })
  -- Don't automatically show UI - let the NUI handle it if needed
end)

-- Add zone interaction events
RegisterNetEvent('gc:showZoneCapture', function(zoneData)
  debugPrint('Showing zone capture UI for:', zoneData)

  -- Send zone capture data to NUI
  SendNUIMessage({
    type = 'zoneCapture',
    zone = zoneData
  })

  -- Show zone capture UI
  SendNUIMessage({
    type = 'open',
    gang = nil,
    invites = currentInvites,
    mode = 'zones'
  })
  SetNuiFocus(true, true)
  SetGangUiOpenState(true)
end)

RegisterNetEvent('gc:zoneCaptured', function(zoneId, owner)
  debugPrint('Zone captured:', zoneId, 'by', owner)
  TriggerEvent('gc:notify', ('%s captured by %s'):format(zoneId, owner))
end)

-- Store truck blips plus lightweight state so transient net-id resolution
-- failures do not instantly delete a valid truck blip.
local activeTruckBlips = {}
local truckBlipMissingTimeoutMs = 30000
local ResolveTruckEntityFromNetId

local function RemoveTrackedTruckBlip(netId, reason)
  local data = activeTruckBlips[netId]
  if not data then
    return
  end

  if data.blip and DoesBlipExist(data.blip) then
    RemoveBlip(data.blip)
  end

  activeTruckBlips[netId] = nil

  if reason then
    debugPrint(reason, netId, data.zoneId or 'unknown')
  end
end

local function IsTrackedTruckDestroyed(vehicle)
  if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
    return false
  end

  local okDead, isDead = pcall(IsEntityDead, vehicle)
  if okDead and isDead then
    return true
  end

  local okHealth, health = pcall(GetEntityHealth, vehicle)
  if okHealth and tonumber(health) and tonumber(health) <= 0 then
    return true
  end

  return false
end

local function FormatTruckBlipLabel(zoneLabel, zoneId)
  local label = tostring(zoneLabel or zoneId or 'Truck')
  if label == '' then
    label = 'Truck'
  end

  local lower = string.lower(label)
  if not string.find(lower, 'truck', 1, true) then
    label = label .. ' Truck'
  end

  return label
end

local function ApplyTruckBlipStyle(blip, zoneLabel, zoneId)
  SetBlipSprite(blip, 318)  -- Truck icon
  SetBlipColour(blip, 1)    -- Red color for gang vehicles
  SetBlipScale(blip, 0.8)
  SetBlipDisplay(blip, 4)
  SetBlipAsShortRange(blip, false)
  BeginTextCommandSetBlipName('STRING')
  AddTextComponentSubstringPlayerName(FormatTruckBlipLabel(zoneLabel, zoneId))
  EndTextCommandSetBlipName(blip)
end

local function CreateTruckBlipHandle(vehicle, fallbackCoords)
  if fallbackCoords and fallbackCoords.x and fallbackCoords.y and fallbackCoords.z then
    return AddBlipForCoord(fallbackCoords.x + 0.0, fallbackCoords.y + 0.0, fallbackCoords.z + 0.0), 'coord'
  end

  if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
    return AddBlipForEntity(vehicle), 'entity'
  end

  return nil, nil
end

local function EnsureTrackedTruckBlip(netId, zoneId, zoneLabel, fallbackCoords)
  netId = tonumber(netId)
  if not netId or netId <= 0 then
    return false
  end

  local vehicle = ResolveTruckEntityFromNetId(netId)
  local data = activeTruckBlips[netId]
  if not data then
    data = {
      zoneId = tostring(zoneId or ''),
      zoneLabel = zoneLabel or zoneId or 'Gang Mission',
      fallbackCoords = fallbackCoords,
      lastEntity = nil,
      missingSince = nil,
      destroyReported = false,
      blip = nil,
      blipKind = nil,
      boundEntity = nil
    }
    activeTruckBlips[netId] = data
  end

  data.zoneId = tostring(zoneId or data.zoneId or '')
  data.zoneLabel = zoneLabel or data.zoneLabel or zoneId or 'Gang Mission'
  data.fallbackCoords = fallbackCoords or data.fallbackCoords

  if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
    data.lastEntity = vehicle
    data.missingSince = nil
    data.destroyReported = false
  elseif data.lastEntity and DoesEntityExist(data.lastEntity) then
    vehicle = data.lastEntity
    data.missingSince = nil
  end

  local needsNewBlip = not data.blip or not DoesBlipExist(data.blip)
  if not needsNewBlip and data.fallbackCoords and data.blipKind ~= 'coord' then
    needsNewBlip = true
  end
  if not needsNewBlip and vehicle and data.blipKind == 'entity' and data.boundEntity ~= vehicle then
    needsNewBlip = true
  end

  if needsNewBlip and data.blip and DoesBlipExist(data.blip) then
    RemoveBlip(data.blip)
    data.blip = nil
    data.blipKind = nil
    data.boundEntity = nil
  end

  if needsNewBlip then
    local blip, kind = CreateTruckBlipHandle(vehicle, data.fallbackCoords)
    if not blip then
      return false
    end

    data.blip = blip
    data.blipKind = kind
    data.boundEntity = (kind == 'entity') and vehicle or nil
  elseif data.blipKind == 'coord' and data.fallbackCoords then
    SetBlipCoords(data.blip, data.fallbackCoords.x + 0.0, data.fallbackCoords.y + 0.0, data.fallbackCoords.z + 0.0)
  end

  ApplyTruckBlipStyle(data.blip, data.zoneLabel, data.zoneId)
  return true
end

ResolveTruckEntityFromNetId = function(netId)
  netId = tonumber(netId)
  if not netId or netId <= 0 then
    return 0
  end

  if not NetworkDoesNetworkIdExist(netId) then
    return 0
  end

  if not NetworkDoesEntityExistWithNetworkId(netId) then
    return 0
  end

  local entity = NetworkGetEntityFromNetworkId(netId)
  if not entity or entity == 0 or not DoesEntityExist(entity) then
    return 0
  end

  return entity
end

RegisterNetEvent('gc:createTruckBlip', function(netId, zoneId, zoneLabel)
  debugPrint('Creating truck blip:', netId, zoneId, zoneLabel)

  if EnsureTrackedTruckBlip(netId, zoneId, zoneLabel) then
    local data = activeTruckBlips[tonumber(netId)]
    debugPrint('Created truck blip for vehicle:', netId, 'blip handle:', data and data.blip or 'nil')
  else
    debugPrint('Could not get vehicle entity for blip creation:', netId, zoneId)
  end
end)

-- Clean up truck blips when missions complete or trucks are removed
RegisterNetEvent('gc:removeTruckBlip', function(netId)
  RemoveTrackedTruckBlip(tonumber(netId), 'Removed truck blip for vehicle:')
end)

-- Create the actual blip when vehicle is confirmed spawned
RegisterNetEvent('gc:createTruckBlipFromNetId', function(netId, zoneId, zoneLabel, fallbackCoords)
  debugPrint('Received actual truck blip creation for:', netId, zoneId)

  if EnsureTrackedTruckBlip(netId, zoneId, zoneLabel, fallbackCoords) then
    local data = activeTruckBlips[tonumber(netId)]
    debugPrint('Created actual truck blip for netId:', netId, 'blip handle:', data and data.blip or 'nil')
  else
    debugPrint('Could not get vehicle entity for actual blip creation:', netId, zoneId)
  end
end)

RegisterNetEvent('gc:updateTruckBlipCoords', function(netId, zoneId, zoneLabel, coords)
  if EnsureTrackedTruckBlip(netId, zoneId, zoneLabel, coords) then
    local data = activeTruckBlips[tonumber(netId)]
    if data and data.blip and DoesBlipExist(data.blip) and coords and coords.x and coords.y and coords.z then
      SetBlipCoords(data.blip, coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    end
  end
end)

RegisterNetEvent('gc:removeTruckBlipsForZone', function(zoneId)
  local targetZoneId = tostring(zoneId or '')
  if targetZoneId == '' then
    return
  end

  for netId, data in pairs(activeTruckBlips) do
    if tostring(data.zoneId or '') == targetZoneId then
      RemoveTrackedTruckBlip(netId, 'Removed truck blip for zone:')
    end
  end
end)

-- Monitor trucks so entity-backed blips can be refreshed when the truck becomes
-- locally resolvable, but do not self-delete here. The server is authoritative
-- for turn-in, destruction, and stale mission cleanup.
CreateThread(function()
  while true do
    Wait(5000) -- Check every 5 seconds

    for netId, data in pairs(activeTruckBlips) do
      local vehicle = ResolveTruckEntityFromNetId(netId)

      if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
        if IsTrackedTruckDestroyed(vehicle) then
          if not data.destroyReported then
            data.destroyReported = true
            TriggerServerEvent('gc:truckVehicleDestroyed', data.zoneId, netId)
            RemoveTrackedTruckBlip(netId, 'Removed destroyed truck blip for vehicle:')
          end
        else
        data.lastEntity = vehicle
        data.missingSince = nil
        if data.blipKind ~= 'entity' or data.boundEntity ~= vehicle or not data.blip or not DoesBlipExist(data.blip) then
          EnsureTrackedTruckBlip(netId, data.zoneId, data.zoneLabel, data.fallbackCoords)
        end
        end
      elseif data.lastEntity and DoesEntityExist(data.lastEntity) then
        if IsTrackedTruckDestroyed(data.lastEntity) then
          if not data.destroyReported then
            data.destroyReported = true
            TriggerServerEvent('gc:truckVehicleDestroyed', data.zoneId, netId)
            RemoveTrackedTruckBlip(netId, 'Removed destroyed truck blip for last known vehicle:')
          end
        else
          data.missingSince = nil
        end
      end
    end
  end
end)

RegisterNetEvent('gc:truckSpawned', function(zoneId, netId)
  debugPrint('Truck spawned:', zoneId, netId)
  -- Handle truck spawn if needed
end)

-- Handle truck vehicle spawning from server request
RegisterNetEvent('gc:spawnTruckVehicle', function(zoneId, model, zoneDef)
  debugPrint('Received truck spawn request:', zoneId, model)
  debugPrint('Zone definition details:', json.encode({
    hasTruckSpawn = zoneDef.truckSpawn ~= nil,
    spawnX = zoneDef.truckSpawn and zoneDef.truckSpawn.x,
    spawnY = zoneDef.truckSpawn and zoneDef.truckSpawn.y,
    spawnZ = zoneDef.truckSpawn and zoneDef.truckSpawn.z,
    spawnHeading = zoneDef.truckSpawnHeading or '90.0'
  }))

  if not zoneDef or not zoneDef.truckSpawn then
    debugPrint('❌ Invalid zone definition for truck spawn')
    return
  end

  -- Try alternative model names for mule
  local availableModels = {model, 'mule', 'mule2', 'mule3', 'mule4', 'mule5'}
  local actualModel = model

  debugPrint('Vehicle spawning - trying models in order:')

  for _, testModel in ipairs(availableModels) do
    debugPrint('  Testing model:', testModel)

    -- Request the vehicle model
    if not HasModelLoaded(GetHashKey(testModel)) then
      RequestModel(GetHashKey(testModel))
      local timeout = 0
      while not HasModelLoaded(GetHashKey(testModel)) and timeout < 1000 do
        Wait(10)
        timeout = timeout + 1
      end
    end

    -- Try to create the vehicle if model loaded successfully
    if HasModelLoaded(GetHashKey(testModel)) then
      debugPrint('✅ Model', testModel, 'loaded successfully, creating vehicle')

      debugPrint('Creating vehicle with details:', {
        model = testModel,
        x = zoneDef.truckSpawn.x,
        y = zoneDef.truckSpawn.y,
        z = zoneDef.truckSpawn.z + 1.0,
        heading = zoneDef.truckSpawnHeading or 0.0
      })

      -- Create vehicle at spawn location
      local vehicle = CreateVehicle(
        GetHashKey(testModel),
        zoneDef.truckSpawn.x,
        zoneDef.truckSpawn.y,
        zoneDef.truckSpawn.z + 1.0, -- Slight Z offset for stability
        zoneDef.truckSpawnHeading or 0.0,
        true,
        false
      )

      if DoesEntityExist(vehicle) then
        debugPrint('✅ Vehicle created successfully:', vehicle, 'model:', testModel)

        -- Set vehicle as mission entity to prevent cleanup
        SetEntityAsMissionEntity(vehicle, true, true)

        -- Set vehicle properties
        SetVehicleDoorsLocked(vehicle, 0) -- Unlock doors
        SetVehicleEngineOn(vehicle, false, false, false) -- Engine off initially

        -- Get network ID and notify server
        local netId = NetworkGetNetworkIdFromEntity(vehicle)
        if netId and netId ~= 0 then
          -- Notify server of successful spawn
          TriggerServerEvent('gc:truckVehicleSpawned', zoneId, netId)

          -- Create truck blip
          TriggerEvent('gc:createTruckBlip', netId, zoneId, zoneDef.label)

          debugPrint('✅ Truck mission successfully started - netId:', netId, 'in zone:', zoneId)
          return -- Success, exit function
        else
          debugPrint('❌ Failed to get network ID for vehicle')
          DeleteEntity(vehicle)
        end
      else
        debugPrint('❌ Failed to create vehicle:', testModel)
      end

      -- Unload model for next attempt
      SetModelAsNoLongerNeeded(GetHashKey(testModel))
    else
      debugPrint('❌ Failed to load model:', testModel)
    end
  end

  -- If we reach here, all model attempts failed
  debugPrint('❌ All vehicle model attempts failed for zone:', zoneId)
end)

-- Handle truck spawn confirmation from client
RegisterNetEvent('gc:truckVehicleSpawned', function()
  debugPrint('Truck spawn confirmed by client')
end)

-- Handle truck cleanup when mission is completed
RegisterNetEvent('gc:deleteTruckVehicle', function(netId)
  debugPrint('Received truck deletion request for netId:', netId)

  -- Get the vehicle entity from the network ID
  local vehicle = ResolveTruckEntityFromNetId(netId)
  if vehicle and vehicle ~= 0 then
    debugPrint('Found vehicle entity:', vehicle, 'proceeding with deletion')

    -- Make sure the vehicle isn't being used by players before deleting
    local driver = GetPedInVehicleSeat(vehicle, -1)
    if driver and driver ~= 0 and not IsPedAPlayer(driver) then
      -- If there's an NPC driver, remove them first
      DeleteEntity(driver)
      debugPrint('Removed NPC driver before deleting vehicle')
      Wait(100)
    end

    -- Check if vehicle has any passengers
    for i = 0, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
      local ped = GetPedInVehicleSeat(vehicle, i)
      if ped and ped ~= 0 and not IsPedAPlayer(ped) then
        DeleteEntity(ped)
        debugPrint('Removed NPC passenger from seat', i)
      end
    end

    -- Clear vehicle from mission entity status if set
    SetEntityAsMissionEntity(vehicle, false, false)

    -- Delete the vehicle
    DeleteEntity(vehicle)
    debugPrint('✅ Truck vehicle deleted successfully:', vehicle)

    -- Remove from active truck blips tracker
    if activeTruckBlips[netId] then
      RemoveTrackedTruckBlip(netId, 'Cleaned up truck blip tracking for netId:')
    end
  else
    debugPrint('❌ Could not find vehicle entity for netId:', netId)
  end
end)

RegisterNetEvent('gc:missionReadyComplete', function(zoneId, owner)
  debugPrint('Mission ready complete:', zoneId, owner)
  TriggerServerEvent('gc:missionComplete', zoneId)
end)

-- Initialize zones WITHOUT triggering UI
CreateThread(function()
  debugPrint('Initializing gang zones in background...')
  Wait(5000) -- Wait for everything to be ready
  TriggerServerEvent('gc:requestZones')  -- Request initial zone data
end)

-- F5 Key bind for gang UI (for admin access)
Citizen.CreateThread(function()
  while true do
    Citizen.Wait(0)
    if IsControlJustPressed(0, 166) then -- F5 key
      debugPrint('F5 pressed - opening gang UI')
      if QBCore ~= nil then
        fetchGangInvites(function()
          QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
            debugPrint('F5 trigger: Received gang data:', gangData)
            if gangData and gangData.id then
              -- Player is in a gang - show enhanced management
              debugPrint('F5 trigger: Player is in gang - showing enhanced UI')
              SendNUIMessage({
                type = 'open',
                gang = gangData,
                invites = currentInvites,
                mode = 'enhanced'
              })
              SetNuiFocus(true, true)
              SetGangUiOpenState(true)
            else
              -- Player not in gang - show creation interface
              debugPrint('F5 trigger: Player not in gang - showing creation UI')
              SendNUIMessage({
                type = 'open',
                gang = nil,
                invites = currentInvites,
                mode = 'creation'
              })
              SetNuiFocus(true, true)
              SetGangUiOpenState(true)
            end
          end)
        end)
      else
        debugPrint('F5 trigger: QBCore not available yet')
      end
    end
  end
end)

-- Update cached proper QBCore reference for commands
cachedGangData = nil

local function getGangData(callback)
  local attempts = 0
  local maxAttempts = 2

  local function tryGetData()
    attempts = attempts + 1
    debugPrint('Gang data retrieval attempt #' .. attempts)

    if QBCore and QBCore.Functions.TriggerCallback then
      debugPrint('Using QBCore callback to get gang data...')
      QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
        debugPrint('QBCore callback result received:', type(gangData))

        -- Check if gangData is valid
        if gangData and type(gangData) == 'table' and gangData.id then
          debugPrint('✅ Valid gang data found - ID:', tostring(gangData.id), '- Label:', tostring(gangData.label))
          cachedGangData = gangData
          callback(gangData, 'enhanced')
          return
        else
          debugPrint('❌ Invalid gang data:', json.encode(gangData or 'nil'))

          -- If this isn't our last attempt, try fallback
          if attempts < maxAttempts then
            debugPrint('Trying server event fallback...')
            Citizen.Wait(200)
            TriggerServerEvent('gc:getGangData')
            -- Wait a bit for server response
            Citizen.SetTimeout(500, function()
              if attempts < maxAttempts then
                tryGetData()
              else
                debugPrint('All attempts exhausted, showing creation mode')
                callback(nil, 'creation')
              end
            end)
          else
            debugPrint('All attempts exhausted, showing creation mode')
            callback(nil, 'creation')
          end
        end
      end)
    else
      debugPrint('❌ QBCore callback not available, using fallback')
      TriggerServerEvent('gc:getGangData')
      Citizen.Wait(300)
      callback(nil, 'creation')
    end
  end

  tryGetData()
end

-- Register /gang command
RegisterCommand('gang', function()
  if Config.Debug then
    print('^3[Gangs Debug]^7 Executing /gang command - Creation/Overview interface')
  end
  if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
    fetchGangInvites(function()
      QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
        if Config.Debug then
          print('^3[Gangs Debug]^7 /gang command callback result:', json.encode(gangData or 'nil'))
        end
        ensureGangProgressionData(gangData, '/gang callback', function(resolvedData)
          debugQuestPayload('/gang callback payload', resolvedData)
          if resolvedData and type(resolvedData) == 'table' and resolvedData.id then
            if Config.Debug then
              print('^3[Gangs Debug]^7 Player IS in a gang, showing enhanced management')
            end
            SendNUIMessage({
              type = 'open',
              gang = resolvedData,
              invites = currentInvites,
              mode = 'enhanced'
            })
          else
            if Config.Debug then
              print('^3[Gangs Debug]^7 Player NOT in a gang, showing creation interface')
            end
            SendNUIMessage({
              type = 'open',
              gang = nil,
              invites = currentInvites,
              mode = 'creation'
            })
          end
          SetNuiFocus(true, true)
          SetGangUiOpenState(true)
        end)
      end)
    end)
  else
    if Config.Debug then
      print('^3[Gangs Debug]^7 QBCore not available, cannot execute /gang command')
    end
  end
end, false)

-- Register /gangui command
RegisterCommand('gangui', function()
  if Config.Debug then
    print('^3[Gangs Debug]^7 Executing /gangui command - Full Management interface')
  end
  if QBCore and QBCore.Functions.TriggerCallback then
    fetchGangInvites(function()
      QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
        debugPrint('Received gang data for /gangui:', gangData)
        ensureGangProgressionData(gangData, '/gangui callback', function(resolvedData)
          debugQuestPayload('/gangui callback payload', resolvedData)
          -- Always show enhanced management interface, even without gang (will show creation)
          SendNUIMessage({
            type = 'open',
            gang = resolvedData,
            invites = currentInvites,
            mode = 'enhanced'  -- Always enhanced for full management
          })
          SetNuiFocus(true, true)
          SetGangUiOpenState(true)
        end)
      end)
    end)
  else
    debugPrint('QBCore callback not available, using fallback')
    TriggerServerEvent('gc:getGangData')
  end
end, false)

-- Register /debuggang command
RegisterCommand('debuggang', function()
  debugPrint('Manually triggering gang UI')
  if QBCore and QBCore.Functions.TriggerCallback then
    QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
      debugPrint('Received gang data in debug command:', gangData)
      TriggerEvent('gc:openApp', gangData)
    end)
  else
    debugPrint('QBCore callback not available, using fallback')
    TriggerEvent('gc:openApp', nil)
  end
end, false)

-- Client helper commands to trigger server quest debug/regen safely from chat.
RegisterCommand('gangquestdebug', function()
  debugPrint('Triggering server gang quest debug event')
  TriggerServerEvent('hh_gangquests:server:requestQuestDebug')
end, false)

RegisterCommand('gangquestregen', function()
  debugPrint('Triggering server gang quest regenerate event')
  TriggerServerEvent('hh_gangquests:server:requestQuestRegen')
end, false)

