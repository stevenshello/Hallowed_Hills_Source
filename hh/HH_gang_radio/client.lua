local QBCore = exports['qb-core']:GetCoreObject()

local currentMode = nil
local currentFrequency = nil
local latestRoster = { active = false, channel = nil, members = {} }
local radioTalkingByServerId = {}
local updateRadioRoster

local function debugPrint(...)
    if Config.Debug then
        print('[HD Gang Radio]', ...)
    end
end

local function notify(message, level, duration)
    QBCore.Functions.Notify(message, level or 'primary', duration or 3000)
end

local function getPlayerData()
    return QBCore.Functions.GetPlayerData() or {}
end

local function isLeoJob(jobData)
    local job = jobData or {}
    local jobName = tostring(job.name or ''):lower()
    local jobType = tostring(job.type or ''):lower()
    local allowed = Config.PoliceRadio and Config.PoliceRadio.AllowedJobs or {}
    return jobType == 'leo' or allowed[jobName] == true or allowed[jobType] == true
end

local function clearRadioChannel()
    exports['pma-voice']:setVoiceProperty('radioEnabled', false)
    exports['pma-voice']:setRadioChannel(0)
end

local function isPlayerRadioActive(serverId)
    if type(Player) ~= 'function' then
        return false
    end

    local ok, state = pcall(function()
        return Player(serverId).state
    end)

    return ok and state and state.radioActive == true
end

local function isRosterMemberTalking(serverId)
    serverId = tonumber(serverId)
    if not serverId then
        return false
    end

    if radioTalkingByServerId[serverId] == true or isPlayerRadioActive(serverId) then
        return true
    end

    local playerId = GetPlayerFromServerId(tonumber(serverId) or -1)
    if playerId == -1 then
        return false
    end
    return NetworkIsPlayerTalking(playerId) == true
end

local function setRosterMemberTalking(serverId, talking)
    serverId = tonumber(serverId)
    if not serverId then
        return
    end

    radioTalkingByServerId[serverId] = talking == true or nil

    if latestRoster and latestRoster.active and currentMode == 'gang' then
        updateRadioRoster(latestRoster)
    end
end

local function withTalkingState(data)
    local payload = data or { active = false, channel = nil, members = {} }
    local members = {}

    for i = 1, #(payload.members or {}) do
        local member = payload.members[i]
        members[#members + 1] = {
            id = member.id,
            name = member.name,
            talking = isRosterMemberTalking(member.id)
        }
    end

    return {
        active = payload.active == true,
        channel = payload.channel,
        members = members
    }
end

updateRadioRoster = function(data)
    SendNUIMessage({
        action = 'gangRadioRoster',
        data = withTalkingState(data)
    })
end

AddStateBagChangeHandler('radioActive', nil, function(bagName, _, value)
    local serverId = tostring(bagName or ''):match('^player:(%d+)$')
    setRosterMemberTalking(serverId, value == true)
end)

RegisterNetEvent('pma-voice:radioActive', function(talking)
    setRosterMemberTalking(GetPlayerServerId(PlayerId()), talking == true)
end)

RegisterNetEvent('pma-voice:setTalkingOnRadio', function(talking)
    setRosterMemberTalking(GetPlayerServerId(PlayerId()), talking == true)
end)

local function hideRadioRoster()
    latestRoster = { active = false, channel = nil, members = {} }
    TriggerServerEvent('qb-gangradio:server:clearRosterChannel')
    updateRadioRoster(latestRoster)
end

local function applyRadioChannel(frequency, enableRadio)
    clearRadioChannel()
    Wait(100)
    exports['pma-voice']:setRadioChannel(frequency)
    exports['pma-voice']:setVoiceProperty('radioEnabled', enableRadio == true)
end

local function disconnectActiveRadio(silent)
    if not currentMode or not currentFrequency then
        clearRadioChannel()
        currentMode = nil
        currentFrequency = nil
        return
    end

    local previousMode = currentMode
    local previousFrequency = currentFrequency

    clearRadioChannel()
    if previousMode == 'gang' then
        hideRadioRoster()
    end
    currentMode = nil
    currentFrequency = nil

    if silent then
        return
    end

    if previousMode == 'gang' then
        notify(string.format(Config.Notifications.Disconnected, previousFrequency), 'success')
    elseif previousMode == 'police' then
        notify(string.format(Config.Notifications.PoliceDisconnected, previousFrequency), 'success')
    elseif previousMode == 'scanner' then
        notify(string.format(Config.Notifications.ScannerDisconnected, previousFrequency), 'success')
    end
end

local function connectGangRadio(frequency)
    disconnectActiveRadio(true)
    applyRadioChannel(frequency, true)
    currentMode = 'gang'
    currentFrequency = frequency
    TriggerServerEvent('qb-gangradio:server:setRosterChannel', frequency)
    notify(string.format(Config.Notifications.Connected, frequency), 'success')
    debugPrint('Connected gang radio', frequency)
end

local function connectPoliceRadio(mode)
    local frequency = math.max(1, math.floor(tonumber(Config.PoliceRadio and Config.PoliceRadio.Frequency) or 911))
    disconnectActiveRadio(true)
    applyRadioChannel(frequency, true)
    currentMode = mode
    currentFrequency = frequency

    if mode == 'scanner' then
        notify(string.format(Config.Notifications.ScannerConnected, frequency), 'success')
    else
        notify(string.format(Config.Notifications.PoliceConnected, frequency), 'success')
    end

    debugPrint('Connected mode', mode, 'frequency', frequency)
end

local function toggleGangRadio()
    local player = getPlayerData()
    if not player.gang or not player.gang.name then
        notify(Config.Notifications.NoGang, 'error')
        return false
    end

    if currentMode == 'gang' and currentFrequency then
        disconnectActiveRadio(false)
        return true
    end

    QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
        local frequency = tonumber(gangData and gangData.freq or 0) or 0
        if frequency <= 0 then
            notify(Config.Notifications.NoFrequency, 'error')
            return
        end

        connectGangRadio(frequency)
    end)

    return true
end

local function togglePoliceRadio()
    local player = getPlayerData()
    local job = player.job or {}
    if not isLeoJob(job) then
        notify(Config.Notifications.NotPolice, 'error')
        return false
    end

    if currentMode == 'police' and currentFrequency then
        disconnectActiveRadio(false)
        return true
    end

    connectPoliceRadio('police')
    return true
end

local function togglePoliceScanner()
    if not (Config.PoliceRadio and Config.PoliceRadio.AllowScanner) then
        notify(Config.Notifications.ScannerBlocked, 'error')
        return false
    end

    if currentMode == 'scanner' and currentFrequency then
        disconnectActiveRadio(false)
        return true
    end

    connectPoliceRadio('scanner')
    return true
end

CreateThread(function()
    if not exports or not exports['pma-voice'] then
        print('ERROR: PMA-Voice is not loaded or not accessible!')
        notify('PMA-Voice not found!', 'error', 5000)
        return
    end

    RegisterCommand('+gangradio_ptt', function()
        if currentMode == 'scanner' then
            notify(Config.Notifications.ScannerListenOnly, 'error', 2000)
            return
        end

        if not currentMode then
            toggleGangRadio()
        end
    end, false)

    RegisterCommand('-gangradio_ptt', function()
    end, false)

    RegisterKeyMapping('+gangradio_ptt', 'Gang Radio Push-to-Talk', 'keyboard', 'caps')
end)

RegisterNetEvent('qb-gangradio:use', function()
    toggleGangRadio()
end)

RegisterNetEvent('qb-gangradio:usePoliceRadio', function()
    togglePoliceRadio()
end)

RegisterNetEvent('qb-gangradio:useRadioScanner', function()
    togglePoliceScanner()
end)

RegisterNetEvent('qb-gangradio:frequencyChanged', function(newFreq, oldFreq)
    if currentMode ~= 'gang' or currentFrequency ~= oldFreq then
        return
    end

    local frequency = tonumber(newFreq or 0) or 0
    if frequency <= 0 then
        disconnectActiveRadio(true)
        notify(Config.Notifications.FrequencyRemoved, 'error')
        return
    end

    applyRadioChannel(frequency, true)
    currentFrequency = frequency
    TriggerServerEvent('qb-gangradio:server:setRosterChannel', frequency)
    notify(string.format(Config.Notifications.FrequencyChanged, frequency), 'success')
end)

RegisterNetEvent('qb-gangradio:client:updateRoster', function(data)
    latestRoster = data or { active = false, channel = nil, members = {} }
    updateRadioRoster(latestRoster)
end)

CreateThread(function()
    while true do
        if latestRoster and latestRoster.active and currentMode == 'gang' then
            updateRadioRoster(latestRoster)
            Wait(150)
        else
            Wait(750)
        end
    end
end)

RegisterNetEvent('qb-gangradio:leftGang', function()
    if currentMode == 'gang' then
        disconnectActiveRadio(true)
        notify(Config.Notifications.LeftGang, 'info')
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        disconnectActiveRadio(true)
    end
end)
