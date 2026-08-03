local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = QBCore.Functions.GetPlayerData()
local isLoggedIn = LocalPlayer.state.isLoggedIn
local playerPed = PlayerPedId()
local playerCoords = GetEntityCoords(playerPed)
local closestCityhall = nil
local closestDrivingSchool = nil
local inRangeCityhall = false
local inRangeDrivingSchool = false
local pedsSpawned = false
local ticketUiOpen = false
local blips = {}
local weaponTestState = nil

-- Functions

local function getClosestHall()
    local distance = #(playerCoords - Config.Cityhalls[1].coords)
    local closest = 1
    for i = 1, #Config.Cityhalls do
        local hall = Config.Cityhalls[i]
        local dist = #(playerCoords - hall.coords)
        if dist < distance then
            distance = dist
            closest = i
        end
    end
    return closest
end

local function getClosestSchool()
    local distance = #(playerCoords - Config.DrivingSchools[1].coords)
    local closest = 1
    for i = 1, #Config.DrivingSchools do
        local school = Config.DrivingSchools[i]
        local dist = #(playerCoords - school.coords)
        if dist < distance then
            distance = dist
            closest = i
        end
    end
    return closest
end

local function createBlip(options)
    if not options.coords or type(options.coords) ~= 'table' and type(options.coords) ~= 'vector3' then return error(('createBlip() expected coords in a vector3 or table but received %s'):format(options.coords)) end
    local blip = AddBlipForCoord(options.coords.x, options.coords.y, options.coords.z)
    SetBlipSprite(blip, options.sprite or 1)
    SetBlipDisplay(blip, options.display or 4)
    SetBlipScale(blip, options.scale or 1.0)
    SetBlipColour(blip, options.colour or 1)
    SetBlipAsShortRange(blip, options.shortRange or false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(options.title or 'No Title Given')
    EndTextCommandSetBlipName(blip)
    return blip
end

local function deleteBlips()
    if not next(blips) then return end
    for i = 1, #blips do
        local blip = blips[i]
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    blips = {}
end

local function initBlips()
    for i = 1, #Config.Cityhalls do
        local hall = Config.Cityhalls[i]
        if hall.showBlip then
            blips[#blips + 1] = createBlip({
                coords = hall.coords,
                sprite = hall.blipData.sprite,
                display = hall.blipData.display,
                scale = hall.blipData.scale,
                colour = hall.blipData.colour,
                shortRange = true,
                title = hall.blipData.title
            })
        end
    end
    for i = 1, #Config.DrivingSchools do
        local school = Config.DrivingSchools[i]
        if school.showBlip then
            blips[#blips + 1] = createBlip({
                coords = school.coords,
                sprite = school.blipData.sprite,
                display = school.blipData.display,
                scale = school.blipData.scale,
                colour = school.blipData.colour,
                shortRange = true,
                title = school.blipData.title
            })
        end
    end
end

local function openCityhallMenu()
    local mainMenu = {
        {
            header = 'City Hall',
            isMenuHeader = true
        },
        {
            header = 'ID Card',
            txt = 'Get your ID Card',
            params = {
                event = 'qb-cityhall:client:openIdentityMenu'
            }
        },
        {
            header = 'Job Center',
            txt = 'Available Jobs',
            params = {
                event = 'qb-cityhall:client:openJobMenu'
            }
        },
        {
            header = 'Pay Tickets',
            txt = 'Pay police tickets from Hallowed MDT',
            params = {
                event = 'qb-cityhall:client:openTicketPay'
            }
        },
        {
            header = 'Close Menu',
            txt = '',
            params = {
                event = 'qb-menu:client:closeMenu'
            }
        }
    }

    exports['qb-menu']:openMenu(mainMenu)
end

local function openIdentityMenu()
    QBCore.Functions.TriggerCallback('qb-cityhall:server:getIdentityData', function(licenses)
        local identityMenu = {
            {
                header = 'Identity',
                isMenuHeader = true
            },
            {
                header = '← Go Back',
                params = {
                    event = 'qb-cityhall:client:openCityhallMenu'
                }
            }
        }

        for license, data in pairs(licenses) do
            table.insert(identityMenu, {
                header = data.label,
                txt = 'Cost: $' .. data.cost,
                params = {
                    event = 'qb-cityhall:client:requestId',
                    args = {
                        type = license,
                        cost = data.cost
                    }
                }
            })
        end

        exports['qb-menu']:openMenu(identityMenu)
    end, closestCityhall)
end

local function openJobMenu()
    QBCore.Functions.TriggerCallback('qb-cityhall:server:receiveJobs', function(jobs)
        local jobMenu = {
            {
                header = 'Job Center',
                isMenuHeader = true
            },
            {
                header = '← Go Back',
                params = {
                    event = 'qb-cityhall:client:openCityhallMenu'
                }
            }
        }

        for jobName, jobData in pairs(jobs) do
            table.insert(jobMenu, {
                header = jobData.label,
                txt = 'Apply for this job',
                params = {
                    event = 'qb-cityhall:client:applyJob',
                    args = {
                        job = jobName
                    }
                }
            })
        end

        exports['qb-menu']:openMenu(jobMenu)
    end)
end

local function openTicketPayUI()
    if ticketUiOpen then return end

    QBCore.Functions.TriggerCallback('hallowed_mdt:server:getMyTickets', function(result)
        if not result or not result.ok then
            QBCore.Functions.Notify((result and result.message) or 'Unable to load tickets right now.', 'error')
            return
        end

        ticketUiOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({
            action = 'openTickets',
            tickets = result.tickets or {}
        })
    end)
end

local function openWeaponTestQuestion()
    if not weaponTestState then return end

    local testCfg = Config.WeaponLicenseTest
    local idx = weaponTestState.index
    local total = #testCfg.questions
    local question = testCfg.questions[idx]
    if not question then return end

    local menu = {
        {
            header = ('Firearm Safety Test (%s/%s)'):format(idx, total),
            txt = question.question,
            isMenuHeader = true
        },
        {
            header = 'Yes',
            txt = 'Answer: Yes',
            params = {
                event = 'qb-cityhall:client:answerWeaponTestQuestion',
                args = { answer = true }
            }
        },
        {
            header = 'No',
            txt = 'Answer: No',
            params = {
                event = 'qb-cityhall:client:answerWeaponTestQuestion',
                args = { answer = false }
            }
        },
        {
            header = 'Cancel Test',
            txt = '',
            params = {
                event = 'qb-cityhall:client:cancelWeaponTest'
            }
        }
    }

    exports['qb-menu']:openMenu(menu)
end

local function startWeaponLicenseTest(licenseData)
    local testCfg = Config.WeaponLicenseTest
    if not testCfg or not testCfg.enabled then
        TriggerServerEvent('qb-cityhall:server:requestId', 'weaponlicense', closestCityhall)
        return
    end

    weaponTestState = {
        data = licenseData,
        index = 1,
        answers = {}
    }

    openWeaponTestQuestion()
end

local function closeTicketPayUI()
    if not ticketUiOpen then return end
    ticketUiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeTickets' })
end

local function spawnPeds()
    if not Config.Peds or not next(Config.Peds) or pedsSpawned then return end
    for i = 1, #Config.Peds do
        local current = Config.Peds[i]
        current.model = type(current.model) == 'string' and joaat(current.model) or current.model
        RequestModel(current.model)
        while not HasModelLoaded(current.model) do
            Wait(0)
        end
        local ped = CreatePed(0, current.model, current.coords.x, current.coords.y, current.coords.z, current.coords.w, false, false)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        TaskStartScenarioInPlace(ped, current.scenario, true, true)
        current.pedHandle = ped
        if Config.UseTarget then
            local opts = nil
            if current.drivingschool then
                opts = {
                    label = 'Take Driving Lessons',
                    icon = 'fa-solid fa-car-side',
                    action = function()
                        TriggerServerEvent('qb-cityhall:server:sendDriverTest', Config.DrivingSchools[closestDrivingSchool].instructors)
                    end
                }
            elseif current.cityhall then
                opts = {
                    {
                        label = 'Open Cityhall',
                        icon = 'fa-solid fa-city',
                        action = function()
                            inRangeCityhall = true
                            openCityhallMenu()
                        end
                    },
                    {
                        label = 'Pay Tickets',
                        icon = 'fa-solid fa-file-invoice-dollar',
                        action = function()
                            inRangeCityhall = true
                            openTicketPayUI()
                        end
                    }
                }
            end
            if opts then
                exports['qb-target']:AddTargetEntity(ped, {
                    options = current.cityhall and opts or { opts },
                    distance = 2.0
                })
            end
        else
            local options = current.zoneOptions
            if options then
                local zone = BoxZone:Create(current.coords.xyz, options.length, options.width, {
                    name = 'zone_cityhall_' .. ped,
                    heading = current.coords.w,
                    debugPoly = false,
                    minZ = current.coords.z - 3.0,
                    maxZ = current.coords.z + 2.0
                })
                zone:onPlayerInOut(function(inside)
                    if isLoggedIn and closestCityhall and closestDrivingSchool then
                        if inside then
                            if current.drivingschool then
                                inRangeDrivingSchool = true
                                exports['qb-core']:DrawText('[E] Take Driving Lessons')
                            elseif current.cityhall then
                                inRangeCityhall = true
                                exports['qb-core']:DrawText('[E] Open Cityhall')
                            end
                        else
                            exports['qb-core']:HideText()
                            if current.drivingschool then
                                inRangeDrivingSchool = false
                            elseif current.cityhall then
                                inRangeCityhall = false
                            end
                        end
                    end
                end)
            end
        end
    end
    pedsSpawned = true
end

local function deletePeds()
    if not Config.Peds or not next(Config.Peds) or not pedsSpawned then return end
    for i = 1, #Config.Peds do
        local current = Config.Peds[i]
        if current.pedHandle then
            DeletePed(current.pedHandle)
        end
    end
    pedsSpawned = false
end

-- Events

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    isLoggedIn = true
    spawnPeds()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerData = {}
    isLoggedIn = false
    deletePeds()
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function(val)
    PlayerData = val
end)

RegisterNetEvent('qb-cityhall:client:openCityhallMenu', function()
    openCityhallMenu()
end)

RegisterNetEvent('qb-cityhall:client:openIdentityMenu', function()
    openIdentityMenu()
end)

RegisterNetEvent('qb-cityhall:client:openJobMenu', function()
    openJobMenu()
end)

RegisterNetEvent('qb-cityhall:client:openTicketPay', function()
    if not inRangeCityhall then
        QBCore.Functions.Notify(Lang:t('error.not_in_range'), 'error')
        return
    end
    openTicketPayUI()
end)

RegisterNetEvent('qb-cityhall:client:getIds', function()
    TriggerServerEvent('qb-cityhall:server:getIDs')
end)

RegisterNetEvent('qb-cityhall:client:requestId', function(data)
    if inRangeCityhall then
        local license = Config.Cityhalls[closestCityhall].licenses[data.type]
        if license and data.cost == license.cost then
            if data.type == 'weaponlicense' then
                startWeaponLicenseTest(data)
            else
                TriggerServerEvent('qb-cityhall:server:requestId', data.type, closestCityhall)
            end
        else
            QBCore.Functions.Notify(Lang:t('error.not_in_range'), 'error')
        end
    else
        QBCore.Functions.Notify(Lang:t('error.not_in_range'), 'error')
    end
end)

RegisterNetEvent('qb-cityhall:client:answerWeaponTestQuestion', function(data)
    if not weaponTestState then return end
    local testCfg = Config.WeaponLicenseTest
    if not testCfg or not testCfg.questions then
        weaponTestState = nil
        return
    end

    local idx = weaponTestState.index
    weaponTestState.answers[idx] = data and data.answer == true
    weaponTestState.index = idx + 1

    if weaponTestState.index > #testCfg.questions then
        local submitAnswers = weaponTestState.answers
        weaponTestState = nil

        QBCore.Functions.TriggerCallback('qb-cityhall:server:submitWeaponTest', function(passed, correct, total, required)
            if not passed then
                QBCore.Functions.Notify(('Test failed (%s/%s). You need %s correct.'):format(correct or 0, total or 0, required or 0), 'error')
                return
            end

            QBCore.Functions.Notify(('Test passed (%s/%s). Purchasing license...'):format(correct or 0, total or 0), 'success')
            TriggerServerEvent('qb-cityhall:server:requestId', 'weaponlicense', closestCityhall)
        end, submitAnswers)
    else
        openWeaponTestQuestion()
    end
end)

RegisterNetEvent('qb-cityhall:client:cancelWeaponTest', function()
    weaponTestState = nil
    TriggerEvent('qb-menu:client:closeMenu')
    QBCore.Functions.Notify('Weapon license test cancelled.', 'error')
end)

RegisterNetEvent('qb-cityhall:client:applyJob', function(data)
    if inRangeCityhall then
        TriggerServerEvent('qb-cityhall:server:ApplyJob', data.job, Config.Cityhalls[closestCityhall].coords)
    else
        QBCore.Functions.Notify(Lang:t('error.not_in_range'), 'error')
    end
end)

RegisterNetEvent('qb-cityhall:client:setWaypoint', function(coords, jobLabel)
    SetNewWaypoint(coords.x, coords.y)
    QBCore.Functions.Notify('GPS set to ' .. jobLabel .. ' starting location!', 'success', 5000)
end)

RegisterNetEvent('qb-cityhall:client:setGPS', function(data)
    if type(data) == 'table' then
        if data.job == 'garbage' then
            if data.coords then
                -- Direct coords provided from garbage job
                SetNewWaypoint(data.coords.x, data.coords.y)
                if data.stop then
                    QBCore.Functions.Notify('GPS updated to next stop!', 'success', 3000)
                elseif data.depot then
                    QBCore.Functions.Notify('GPS set to depot for shift end!', 'success', 3000)
                else
                    QBCore.Functions.Notify('GPS updated!', 'success', 3000)
                end
            end
        elseif data.job == 'bus' then
            if data.coords then
                SetNewWaypoint(data.coords.x, data.coords.y)
                QBCore.Functions.Notify('GPS updated to next bus stop!', 'success', 3000)
            end
        elseif data.job == 'taxi' then
            if data.coords then
                SetNewWaypoint(data.coords.x, data.coords.y)
                QBCore.Functions.Notify('GPS updated to passenger destination!', 'success', 3000)
            end
        end
    elseif type(data) == 'vector3' then
        -- Direct coordinate input
        SetNewWaypoint(data.x, data.y)
        QBCore.Functions.Notify('GPS waypoint updated!', 'success', 3000)
    elseif type(data) == 'string' and data == 'clear' then
        -- Clear waypoint
        SetWaypointOff()
        QBCore.Functions.Notify('GPS waypoint cleared!', 'info', 3000)
    end
end)

RegisterNetEvent('qb-cityhall:client:sendDriverEmail', function(charinfo)
    SetTimeout(math.random(2500, 4000), function()
        local gender = Lang:t('email.mr')
        if PlayerData.charinfo.gender == 1 then
            gender = Lang:t('email.mrs')
        end
        TriggerServerEvent('qb-phone:server:sendNewMail', {
            sender = Lang:t('email.sender'),
            subject = Lang:t('email.subject'),
            message = Lang:t('email.message', { gender = gender, lastname = charinfo.lastname, firstname = charinfo.firstname, phone = charinfo.phone }),
            button = {}
        })
    end)
end)

RegisterNUICallback('ticketpay:close', function(_, cb)
    closeTicketPayUI()
    cb({ ok = true })
end)

RegisterNUICallback('ticketpay:pay', function(data, cb)
    local ticketId = data and data.ticketId
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:payTicket', function(result)
        if not result or not result.ok then
            cb(result or { ok = false, message = 'Payment failed.' })
            return
        end

        QBCore.Functions.TriggerCallback('hallowed_mdt:server:getMyTickets', function(refresh)
            cb({
                ok = true,
                message = result.message,
                tickets = (refresh and refresh.tickets) or {}
            })
        end)
    end, ticketId)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    closeTicketPayUI()
    deleteBlips()
    deletePeds()
end)

-- Threads

CreateThread(function()
    while true do
        if isLoggedIn then
            playerPed = PlayerPedId()
            playerCoords = GetEntityCoords(playerPed)
            closestCityhall = getClosestHall()
            closestDrivingSchool = getClosestSchool()
        end
        Wait(1000)
    end
end)

CreateThread(function()
    initBlips()
    spawnPeds()
    if not Config.UseTarget then
        while true do
            local sleep = 1000
            if isLoggedIn and closestCityhall and closestDrivingSchool then
                if inRangeCityhall then
                    sleep = 0
                    if IsControlJustPressed(0, 38) then
                        openCityhallMenu()
                        exports['qb-core']:KeyPressed()
                        Wait(500)
                        exports['qb-core']:HideText()
                        sleep = 1000
                    end
                elseif inRangeDrivingSchool then
                    sleep = 0
                    if IsControlJustPressed(0, 38) then
                        TriggerServerEvent('qb-cityhall:server:sendDriverTest', Config.DrivingSchools[closestDrivingSchool].instructors)
                        sleep = 5000
                        exports['qb-core']:KeyPressed()
                        Wait(500)
                        exports['qb-core']:HideText()
                    end
                end
            end
            Wait(sleep)
        end
    end
end)
