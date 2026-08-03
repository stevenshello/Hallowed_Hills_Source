QBCore = exports['qb-core']:GetCoreObject()

local PlayerData = {}
local monitoringSpeed = false
local hasBeenCaught = false

local speedCoeff = 3.6
local speedUnit = " KPH"
local blacklistedVehicleHashes = {}

if Config.MPH then
    speedCoeff = 2.236936
    speedUnit = " MPH"
end

for _, model in pairs(Config.blacklistedVehicles or {}) do
    if type(model) == 'number' then
        blacklistedVehicleHashes[model] = true
    else
        blacklistedVehicleHashes[GetHashKey(tostring(model))] = true
    end
end

---Dummy function for users to modify when they dont want to use the standard billing function provided
local function nonbilling()
    -- Insert code here to execute when player is caught by speedcamera and you don't want to fine them
end

local cameraBlips = {}

---Removes any speed camera map blips created by this resource.
local function removeBlips()
    for _, blip in pairs(cameraBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    cameraBlips = {}
end

---Creates map blips for speed camera locations. Requires Config.useBlips to be enabled.
local function createBlips()
    removeBlips()
    if not Config.useBlips then return end

    for camera_speed, camera_data in pairs(Config.Cameras) do
        local camera_title = "Speed Camera [" .. tostring(camera_speed) .. speedUnit .. "]"
        for _, camera_location in pairs(camera_data.locations) do
            local blip = AddBlipForCoord(camera_location.x, camera_location.y, camera_location.z)
            SetBlipSprite(blip, camera_data.blipSprite)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, camera_data.blipSize)
            SetBlipColour(blip, camera_data.blipColour)
            SetBlipAsShortRange(blip, true)
            SetBlipHiddenOnLegend(blip, true)
            BeginTextCommandSetBlipName("STRING")
            AddTextComponentString(camera_title)
            EndTextCommandSetBlipName(blip)
            cameraBlips[#cameraBlips + 1] = blip
        end
    end
end

---Checks whether the player's job is in the Config.ignoredJobs table.
---@return boolean
local function isJobExempt()
    local playerJob = PlayerData.job
    if not playerJob then return false end
    local playerJobName = string.lower(tostring(playerJob.name or ''))
    for _, job in pairs(Config.ignoredJobs) do
        if playerJobName == string.lower(tostring(job or '')) and playerJob.onduty then return true end
    end
    for _, keyword in pairs(Config.ignoredJobKeywords or {}) do
        local kw = string.lower(tostring(keyword or ''))
        if kw ~= '' and string.find(playerJobName, kw, 1, true) and playerJob.onduty then
            return true
        end
    end
    return false
end

local function isVehicleBlacklisted(vehicle)
    if not vehicle or vehicle == 0 then return false end
    return blacklistedVehicleHashes[GetEntityModel(vehicle)] == true
end

---Sends a bill to the client for the configured amount.
---@param camera_data table
---@param maxSpeed number
---@param units string
local function billPlayer(camera_data, maxSpeed, units)
    local msg = Lang:t('info.mail_msg', {
        fineAmount = tostring(camera_data.fineAmount),
        maxSpeed = tostring(maxSpeed),
        speedUnit = units
    })

    if Config.showNotification then
        QBCore.Functions.Notify(msg, "error")
    end

    if Config.sendEmail then
        TriggerServerEvent('qb-phone:server:sendNewMail', {
        sender = Lang:t('info.mail_sender'),
        subject = Lang:t('info.mail_subject'),
        message = msg,
        button = {}
        })
    end
    QBCore.Functions.Notify('Speed camera ticket added. Pay it at City Hall.', "primary")
    local playerPed = PlayerPedId()
    local playerCar = GetVehiclePedIsIn(playerPed, false)
    local plate = playerCar ~= 0 and QBCore.Functions.GetPlate(playerCar) or ''
    local currentSpeed = math.ceil(GetEntitySpeed(playerPed) * speedCoeff)
    TriggerServerEvent('qb-speedcameras:server:PayBill', {
        maxSpeed = maxSpeed,
        speedUnit = units,
        vehicleSpeed = currentSpeed,
        plate = plate
    })
end

---Handles billing logic when player is caught speeding if enabled in config
---@param playerCar number
---@param camera_data table
---@param maxSpeed number
local function handleBilling(playerCar, camera_data, maxSpeed)
    if not Config.useBilling then nonbilling() return end
    if not Config.OnlyBillIfOwned then billPlayer(camera_data, maxSpeed, speedUnit) return end

    local plate = QBCore.Functions.GetPlate(playerCar)
    QBCore.Functions.TriggerCallback("qb-speedcameras:server:checkOwnership", function(result)
        if result then
            billPlayer(camera_data, maxSpeed, speedUnit)
        end
    end, plate)

end

---Sends a police alert if enabled in config
local function policeAlert(vehSpeed, maxSpeed, playerCar)
    if not Config.alertPolice and vehSpeed > Config.alertSpeed then return end

    local message = Lang:t('alert.caught_speeding', {
        vehicle_plate = GetVehicleNumberPlateText(playerCar),
        veh_speed = tostring(math.ceil(vehSpeed)),
        max_speed = tostring(maxSpeed),
        speedUnit = speedUnit
    })

    TriggerServerEvent("police:server:policeAlert", message)
end

---Displays a flash and camera sound for player when caught if enabled in config
local function cameraFlash()
    if Config.useFlashingScreen then
        TriggerServerEvent('qb-speedcameras:server:openGUI')

        if Config.useCameraSound then
            TriggerServerEvent("InteractSound_SV:PlayOnSource", "speedcamera", 0.5)
        end

        Wait(200)
        TriggerServerEvent('qb-speedcameras:server:closeGUI')
    end
end

---Main loop to check player speed when in vehicle and detect when caught speeding
local function monitorSpeed()
    CreateThread(function()
        monitoringSpeed = true
        local sleep
        if isJobExempt() then return end
        while monitoringSpeed do
            sleep = 1000
            local playerPed = PlayerPedId()
            local playerCar = GetVehiclePedIsIn(playerPed, false)

            if not IsPedInAnyVehicle(playerPed, false) then return end
            if GetPedInVehicleSeat(playerCar, -1) ~= playerPed then sleep = 5000 goto continue end
            if isVehicleBlacklisted(playerCar) then sleep = 3000 goto continue end

            for maxSpeed, camera_data in pairs(Config.Cameras) do
                for _, camera_location in pairs(camera_data.locations) do
                    local plyCoords = GetEntityCoords(playerPed, false)
                    local dist = #(plyCoords - camera_location)
                    local vehSpeed = GetEntitySpeed(playerPed) * speedCoeff

                    if dist > 100.0 then goto next end
                    if vehSpeed < maxSpeed then goto continue end
                    if hasBeenCaught then goto continue end
                    sleep = 100

                    policeAlert(vehSpeed, maxSpeed, playerCar)

                    cameraFlash()

                    handleBilling(playerCar, camera_data, maxSpeed)

                    hasBeenCaught = true
                    Wait(5000)
                    -- API calls
                    TriggerEvent("qb-speedcameras:client:caught", playerCar, camera_location)
                    TriggerServerEvent("qb-speedcameras:server:caught", NetworkGetNetworkIdFromEntity(playerCar), camera_location)

                    ::next::
                end
                hasBeenCaught = false
            end
            ::continue::
            Wait(sleep)
        end
    end)
end

RegisterNetEvent('onResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        PlayerData = QBCore.Functions.GetPlayerData()
        createBlips()
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    createBlips()
end)

RegisterNetEvent('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        removeBlips()
    end
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerData.job = JobInfo
    if isJobExempt() then
        monitoringSpeed = false
    else
        monitorSpeed()
    end
end)

RegisterNetEvent('qb-speedcameras:client:openGUI', function()
    SetNuiFocus(false,false)
    SendNUIMessage({type = 'openSpeedcamera'})
end)

RegisterNetEvent('qb-speedcameras:client:closeGUI', function()
    SendNUIMessage({type = 'closeSpeedcamera'})
end)

RegisterNetEvent("QBCore:Client:EnteredVehicle", function()
    monitorSpeed()
end)

RegisterNetEvent("QBCore:Client:LeftVehicle", function()
    monitoringSpeed = false
end)
