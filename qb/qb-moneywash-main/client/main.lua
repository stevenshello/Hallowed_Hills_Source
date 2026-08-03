function openwasher()
    local input = lib.inputDialog('Wash Money', {
        { type = 'number', label = 'Amount', required = true, min = 1 },
        {
            type = 'select',
            label = 'Money Type',
            required = true,
            default = 'auto',
            options = {
                { value = 'auto', label = 'Auto (Black then Marked)' },
                { value = 'black_money', label = 'Black Money' },
                { value = 'markedbills', label = 'Marked Money' }
            }
        }
    })
        
    if not input then return end

    local amount = math.floor(tonumber(input[1]) or 0)
    local washType = input[2] or 'auto'

    if amount == 0 then 
         lib.notify({
             title = 'Moneywash | Error',
            description = 'Value cant be 0',
           type = 'info',
             position = 'top'
         })
        return
    end

    if amount < 0  then 
         lib.notify({
           title = 'Moneywash | Error',
           description = 'Value must be above 0',
            type = 'info',
             position = 'top'
         })
        return
    end

    local currentLocation = nil
for i = 1, #Config.Locations do
    local loc = Config.Locations[i]
    local dist = #(GetEntityCoords(cache.ped) - vector3(loc.x, loc.y, loc.z))
    if dist < 5.0 then
        currentLocation = loc
        break
    end
    end
    
    local tax = currentLocation.tax
    local bidentax = (amount * tax) / 100

    if Config.Misc.UseprogressCircle then 
        if lib.progressCircle({
            duration = Config.Misc.Progressduration,
            position = 'bottom',
            useWhileDead = false,
            canCancel = false,
            disable = {
                move = true,
                car = true,
            },
        }) then
            local amounttobegivenincash = amount - bidentax
            print(tonumber(amounttobegivenincash))
            local playerCoords = GetEntityCoords(cache.ped)
            TriggerServerEvent('kezi:moneywash', amount, playerCoords, washType)
        end
    end

    if not Config.Misc.UseprogressCircle then 
        local amounttobegivenincash = amount - bidentax
        local playerCoords = GetEntityCoords(cache.ped)
        TriggerServerEvent('kezi:moneywash', amount, playerCoords, washType)
    
    end
end 

RegisterCommand("washmoney", function()
    local pos = GetEntityCoords(cache.ped)
    local atLocation = false

    for i = 1, #Config.Locations do
        local loc = Config.Locations[i]
        local distance = #(pos - vector3(loc.x, loc.y, loc.z))

        if distance < 5.0 then
            atLocation = true
            break
        end
    end

    if atLocation then
        openwasher()
    end
end, false)

for i = 1, #Config.Locations do
    local loc = Config.Locations[i]
    local point = lib.points.new({
        coords = vector3(loc.x, loc.y, loc.z),
        distance = 5,
    })


function point:onEnter()
    lib.showTextUI('[E] - Wash Money')
end 

function point:onExit()
lib.hideTextUI()
end 
end
RegisterKeyMapping('washmoney', 'Wash Money', 'keyboard', 'E') 
