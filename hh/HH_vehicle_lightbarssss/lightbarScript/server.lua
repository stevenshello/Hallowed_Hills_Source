-- Version 0.1
-- Devloped by Everett aka Mr. Yellow aka Munky aka De_verett
local lightbarCars = {}
local lightbarCars2 = {}

local function trim(value)
    return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function ensureTable()
    exports.oxmysql:query([[
        CREATE TABLE IF NOT EXISTS hh_vehicle_lightbar_persist (
            id INT NOT NULL AUTO_INCREMENT,
            plate VARCHAR(20) NOT NULL,
            model VARCHAR(64) NOT NULL,
            off_x FLOAT NOT NULL DEFAULT 0,
            off_y FLOAT NOT NULL DEFAULT 0,
            off_z FLOAT NOT NULL DEFAULT 0,
            rot_x FLOAT NOT NULL DEFAULT 0,
            rot_y FLOAT NOT NULL DEFAULT 0,
            rot_z FLOAT NOT NULL DEFAULT 0,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            KEY idx_hh_vlb_plate (plate)
        )
    ]], {}, function() end)
end

CreateThread(function()
    ensureTable()
end)

local function getOrCreateLightbarCarEntry(hostVehPlate, hvp)
    local plate = trim(hostVehPlate)
    for _, v in pairs(lightbarCars) do
        if v["LP"] == plate then
            if hvp and hvp ~= 0 then
                v.hostVehiclePointer = hvp
            end
            return v
        end
    end

    local entry = {["hostVehiclePointer"] = hvp, ["LP"] = plate, ["lights"] = {}, ["lightStatus"] = false, ["sirenStatus"] = false}
    table.insert(lightbarCars, entry)
    return entry
end

RegisterServerEvent('addLightbar')
AddEventHandler('addLightbar', function(hostVehPlate, lightbarNetworkID, hvp, placementData, shouldPersist)
	local source = source
    local plate = trim(hostVehPlate)
    local entry = getOrCreateLightbarCarEntry(plate, hvp)

    if lightbarNetworkID and lightbarNetworkID ~= 0 then
        local exists = false
        for _, netId in ipairs(entry.lights) do
            if netId == lightbarNetworkID then
                exists = true
                break
            end
        end
        if not exists then
            table.insert(entry.lights, lightbarNetworkID)
        end
    end

    if shouldPersist ~= false and type(placementData) == 'table' and placementData.model then
        ensureTable()
        exports.oxmysql:insert([[
            INSERT INTO hh_vehicle_lightbar_persist
            (plate, model, off_x, off_y, off_z, rot_x, rot_y, rot_z)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            plate,
            tostring(placementData.model),
            tonumber(placementData.x) or 0.0,
            tonumber(placementData.y) or 0.0,
            tonumber(placementData.z) or 0.0,
            tonumber(placementData.rx) or 0.0,
            tonumber(placementData.ry) or 0.0,
            tonumber(placementData.rz) or 0.0
        }, function() end)
    end
end)			

RegisterServerEvent('toggleLights2')
AddEventHandler('toggleLights2', function(hostVehPlate)
	local source = source
	local veh = nil
	for k,v in pairs(lightbarCars) do 
		if v["LP"] == trim(hostVehPlate) then
			TriggerClientEvent("clientToggleLights", source, v.lights, v.lightStatus, v.hostVehiclePointer) 
			v.lightStatus = not v.lightStatus
		end
	end
end)

RegisterServerEvent("ToggleSound1Server")
AddEventHandler("ToggleSound1Server", function(plate)
	local source = source
	local toggle = nil
	for k,v in pairs(lightbarCars) do 
		if v["LP"] == trim(plate) then
			toggle = not v.sirenStatus
			v.sirenStatus = toggle
			TriggerClientEvent("sound1Client", -1, source, toggle)
		end
	end
end)

RegisterServerEvent('returnLightBarVehiclePlates')
AddEventHandler('returnLightBarVehiclePlates', function()
	local source = source
	local plates = {}
    local seen = {}
	for k,v in pairs(lightbarCars) do 
        local p = trim(v.LP)
        if p ~= '' and not seen[p] then
            seen[p] = true
            table.insert(plates, p)
        end
	end
    ensureTable()
    exports.oxmysql:query('SELECT DISTINCT plate FROM hh_vehicle_lightbar_persist', {}, function(rows)
        rows = rows or {}
        for _, row in ipairs(rows) do
            local p = trim(row.plate)
            if p ~= '' and not seen[p] then
                seen[p] = true
                table.insert(plates, p)
            end
        end
        TriggerClientEvent("sendLightBarVehiclePlates", source, plates)
    end)
end)


RegisterServerEvent('returnLightbarsForMainVeh')
AddEventHandler('returnLightbarsForMainVeh', function(mainVehPlate)
	local source = source
    local plate = trim(mainVehPlate)
	local plates = {}
	for k,v in pairs(lightbarCars) do 
		if v.LP == plate then
			plates = v.lights
			lightbarCars[k] = nil -- removes main vehicle from arr
		end
	end
    ensureTable()
    exports.oxmysql:query('DELETE FROM hh_vehicle_lightbar_persist WHERE plate = ?', { plate }, function() end)
	--removeAllFromTable(mainVehPlate)
	TriggerClientEvent("updateLightbarArray", source, plates) 
end)

RegisterServerEvent('requestPersistedLightbars')
AddEventHandler('requestPersistedLightbars', function(mainVehPlate)
    local source = source
    local plate = trim(mainVehPlate)
    ensureTable()
    exports.oxmysql:query([[
        SELECT model, off_x, off_y, off_z, rot_x, rot_y, rot_z
        FROM hh_vehicle_lightbar_persist
        WHERE plate = ?
        ORDER BY id ASC
    ]], { plate }, function(rows)
        TriggerClientEvent('receivePersistedLightbars', source, plate, rows or {})
    end)
end)

function removeKey(key)
	lightbarCars[key] = nil
end

function removeAllFromTable(mainVehPlate)
	for k,v in pairs(lightbarCars) do 
		if v.LP == mainVehPlate then
			table.remove(k)
			return
		end
	end
end
