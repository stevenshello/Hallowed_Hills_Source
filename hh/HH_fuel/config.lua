Config = {}

Config.Debug = false
Config.Framework = 'qb-core'
Config.Inventory = 'ox_inventory' -- 'ox_inventory' or 'qb'
Config.UseTarget = true            -- qb-target when present; E fallback always remains available
Config.Notification = 'qb'         -- qb notification styling
Config.RefuelDurationPerLiter = 115 -- milliseconds per litre after payment
Config.InteractDistance = 2.2
Config.StationManageDistance = 2.2
Config.SaveAllVehicleFuelTypes = false
Config.EnableWrongFuelDamage = true
Config.WrongFuelEngineHealth = 180.0
Config.DefaultVehicleFuel = { min = 42.0, max = 78.0 }
Config.NoFuelVehicles = { bmx = true, cruiser = true, fixter = true, scorcher = true, tribike = true, tribike2 = true, tribike3 = true }
Config.IgnoreVehicleModels = { longLightbar = true, longLightbarRed = true, lightbarTwoSticks = true, fbiold = true }

Config.Accounts = { cash = true, bank = true }
Config.JobDiscounts = {
    police = 10,
    ambulance = 20,
}

Config.FuelTypes = {
    regular = { label = 'Regular', defaultPrice = 1.55, minPrice = 1.00, maxPrice = 3.00, wholesale = 1.00 },
    plus = { label = 'Plus', defaultPrice = 1.69, minPrice = 1.10, maxPrice = 3.25, wholesale = 1.15 },
    premium = { label = 'Premium', defaultPrice = 1.98, minPrice = 1.25, maxPrice = 3.60, wholesale = 1.35 },
    diesel = { label = 'Diesel', defaultPrice = 1.49, minPrice = 0.95, maxPrice = 3.10, wholesale = 0.95 },
    electric = { label = 'Electric', defaultPrice = 0.85, minPrice = 0.35, maxPrice = 2.00, wholesale = 0.32 },
}

Config.JerryCan = {
    enabled = true,
    item = 'WEAPON_PETROLCAN', -- ox_inventory weapon item; change to 'weapon_petrolcan' for QBCore item tables
    price = 300,
    litres = 10,
    metadata = { ammo = 100, fuel = 100 },
}

Config.Ownership = {
    enabled = true,
    purchaseFromBankOnly = true,
    purchasePrice = 250000,
    startingBusinessBalance = 0,
    startingStock = { regular = 1200, plus = 800, premium = 600, diesel = 1200, electric = 5000 },
    capacity = { regular = 8000, plus = 5000, premium = 4000, diesel = 8000, electric = 10000 },
    unownedSupplyUnlimited = true,
    allowOwnerPriceControl = true,
    enableElectricUtilityStock = true,
}

Config.Delivery = {
    enabled = true,
    vehicleModel = 'phantom',
    trailerModel = 'tanker',
    deliverySizes = { 1000, 2500, 5000 },
    minimumTravelSeconds = 35,
    businessPaysByDefault = true,
    spawn = vector4(1720.46, -1657.55, 112.53, 17.0),
    trailerSpawn = vector4(1715.27, -1670.23, 112.50, 15.0),
    pickup = vector3(1717.42, -1674.16, 112.54),
    depotLabel = 'Los Santos Fuel Terminal',
}

Config.Blips = {
    enabled = true,
    sprite = 361,
    colour = 27,
    scale = 0.62,
    showDeliveryDepot = true,
    deliverySprite = 477,
    deliveryColour = 27,
}

Config.PumpModels = {
    'prop_gas_pump_1a', 'prop_gas_pump_1b', 'prop_gas_pump_1c', 'prop_gas_pump_1d',
    'prop_vintage_pump', 'prop_gas_pump_old2', 'prop_gas_pump_old3'
}

Config.Electric = {
    enabled = true,
    chargerProp = 'prop_electric_01',
    vehicleModels = {
        airtug = true, caddy = true, caddy2 = true, caddy3 = true, cyclone = true,
        dilettante = true, dilettante2 = true, imorgon = true, khamelion = true,
        neon = true, raiden = true, surge = true, tezeract = true, voltic = true,
        voltic2 = true, iwagen = true, omnisegt = true, virtue = true,
    },
    chargers = {
        vector4(175.9, -1546.65, 28.26, 225.29), vector4(-51.09, -1767.02, 28.26, 48.16),
        vector4(-514.06, -1216.25, 17.46, 67.29), vector4(-704.64, -935.71, 18.21, 91.02),
        vector4(279.79, -1237.35, 28.35, 182.07), vector4(834.27, -1028.70, 26.16, 89.39),
        vector4(1194.41, -1394.44, 34.37, 271.30), vector4(1168.38, -323.56, 68.30, 281.22),
        vector4(633.64, 247.22, 102.30, 61.29), vector4(-1420.51, -278.76, 45.26, 138.35),
        vector4(-2080.61, -338.52, 12.26, 353.21), vector4(-98.12, 6403.39, 30.64, 142.49),
        vector4(181.14, 6636.17, 30.61, 180.96), vector4(1714.14, 6425.44, 31.79, 156.94),
        vector4(1703.57, 4937.23, 41.08, 56.74), vector4(1994.54, 3778.44, 31.18, 216.25),
        vector4(1770.86, 3337.97, 40.43, 302.10),
    }
}

Config.DieselVehicles = {
    benson = true, benson2 = true, biff = true, cerberus = true, cerberus2 = true, cerberus3 = true,
    hauler = true, hauler2 = true, mule = true, mule2 = true, mule3 = true, mule4 = true, mule5 = true,
    packer = true, phantom = true, phantom2 = true, phantom3 = true, phantom4 = true,
    pounder = true, pounder2 = true, stockade = true, stockade3 = true, terbyte = true,
    bulldozer = true, cutter = true, dump = true, flatbed = true, handler = true, mixer = true, mixer2 = true,
    rubble = true, tiptruck = true, tiptruck2 = true, barracks = true, barracks2 = true, barracks3 = true,
    vetir = true, airbus = true, brickade = true, brickade2 = true, bus = true, coach = true,
    pbus2 = true, trash = true, trash2 = true, linerunner = true,
}

Config.TankSize = {
    perClass = { [0]=45, [1]=60, [2]=75, [3]=55, [4]=70, [5]=65, [6]=60, [7]=70, [8]=15, [9]=80,
        [10]=150, [11]=120, [12]=90, [13]=0, [14]=180, [15]=300, [16]=500, [17]=80,
        [18]=90, [19]=120, [20]=300, [21]=400, [22]=50 },
    perVehicle = { panto = 40 }
}

Config.ConsumptionClassMultiplier = {
    [0]=0.5, [1]=0.7, [2]=1.0, [3]=0.6, [4]=1.3, [5]=1.1, [6]=1.2, [7]=1.4, [8]=0.3,
    [9]=1.2, [10]=2.0, [11]=1.6, [12]=1.5, [13]=0.0, [14]=1.1, [15]=2.5, [16]=4.0,
    [17]=1.3, [18]=1.4, [19]=2.0, [20]=2.2, [21]=3.0, [22]=1.5
}

Config.FuelEfficiency = { regular = 1.0, plus = 0.9, premium = 0.8, diesel = 1.0, electric = 0.65 }
Config.FuelUsage = { [1.0]=0.43, [0.9]=0.37, [0.8]=0.30, [0.7]=0.27, [0.6]=0.23, [0.5]=0.17, [0.4]=0.10, [0.3]=0.07, [0.2]=0.03, [0.1]=0.03, [0.0]=0.0 }

-- Master manual fuel-burn tuning. HH uses its own consumption loop below and disables FiveM native burn.
-- 0.01 is an extra-long RP economy tune; increase this only if fuel lasts too long.
Config.VehicleFuelBurnMultiplier = 0.01
Config.FuelConsumptionTickMs = 1000 -- rate is already calibrated per second; keep at 1000 unless retuning.
Config.DisableNativeFuelConsumption = true -- prevents the GTA/FiveM native system from draining fuel a second time.

Config.LowFuel = {
    enabled = true,
    threshold = 15.0, -- warning triggers at or below this fuel percentage
    resetAt = 20.0,   -- refueling above this percentage allows a future warning
    message = 'Fuel is low: 15% or less remaining. Stop for fuel soon.'
}

-- Station centers are also the owner management points. Move a manager point in this table later if you add store interiors/NPCs.
Config.Stations = {
    { id='gas_station_1',  label='Popular Street LTD',           coords=vector3(264.95,-1259.45,29.14), radius=35.0 },
    { id='gas_station_2',  label='Capital Blvd Ron',              coords=vector3(819.61,-1028.21,26.40), radius=35.0 },
    { id='gas_station_3',  label='El Rancho Ron',                 coords=vector3(1208.61,-1402.29,35.22), radius=35.0 },
    { id='gas_station_4',  label='Mirror Park LTD',               coords=vector3(1180.96,-329.84,69.32), radius=35.0 },
    { id='gas_station_5',  label='Clinton Avenue LTD',            coords=vector3(620.80,268.74,103.09), radius=35.0 },
    { id='gas_station_6',  label='Palomino Freeway Ron',          coords=vector3(2581.18,362.01,108.47), radius=35.0 },
    { id='gas_station_7',  label='Davis Avenue Ron',              coords=vector3(175.56,-1562.21,29.26), radius=35.0 },
    { id='gas_station_8',  label='Dutch London Xero',             coords=vector3(-319.43,-1471.82,30.55), radius=35.0 },
    { id='gas_station_9',  label='Sandy Airfield Xero',           coords=vector3(1785.90,3330.90,41.38), radius=35.0 },
    { id='gas_station_10', label='Route 68 East Xero',            coords=vector3(49.80,2779.32,58.04), radius=35.0 },
    { id='gas_station_11', label='Route 68 Harmony Globe',        coords=vector3(263.92,2607.41,44.98), radius=35.0 },
    { id='gas_station_12', label='Route 68 South Ron',            coords=vector3(1039.12,2671.31,39.55), radius=35.0 },
    { id='gas_station_13', label='Route 68 West Ron',             coords=vector3(1208.04,2660.49,37.90), radius=35.0 },
    { id='gas_station_14', label='Joshua Road Globe',             coords=vector3(2539.33,2594.61,37.94), radius=35.0 },
    { id='gas_station_15', label='Senora Freeway Xero',           coords=vector3(2679.94,3264.10,55.24), radius=35.0 },
    { id='gas_station_16', label='Sandy Shores Ron',              coords=vector3(2005.01,3774.20,32.40), radius=35.0 },
    { id='gas_station_17', label='Grapeseed LTD',                 coords=vector3(1687.26,4929.63,42.08), radius=35.0 },
    { id='gas_station_18', label='Great Ocean Ron North',         coords=vector3(1702.01,6417.00,32.76), radius=35.0 },
    { id='gas_station_19', label='Paleto Boulevard Ron',          coords=vector3(165.68,6616.95,31.90), radius=52.0 },
    { id='gas_station_20', label='Paleto Freeway Xero',           coords=vector3(-94.21,6419.50,31.49), radius=35.0 },
    { id='gas_station_21', label='Great Ocean Ron West',          coords=vector3(-2555.13,2334.27,33.08), radius=38.0 },
    { id='gas_station_22', label='Richman Glen LTD',              coords=vector3(-1799.42,802.82,138.65), radius=35.0 },
    { id='gas_station_23', label='Morningwood Xero',              coords=vector3(-1436.97,-276.55,46.21), radius=35.0 },
    { id='gas_station_24', label='Del Perro Xero',                coords=vector3(-2096.59,-321.49,13.17), radius=35.0 },
    { id='gas_station_25', label='Little Seoul LTD',              coords=vector3(-723.30,-935.55,19.21), radius=35.0 },
    { id='gas_station_26', label='Calais Avenue Ron',             coords=vector3(-525.35,-1211.32,18.18), radius=35.0 },
    { id='gas_station_27', label='Grove Street LTD',              coords=vector3(-70.51,-1761.26,29.66), radius=35.0 },
}
