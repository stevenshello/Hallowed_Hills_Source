Config = {}
Config.Debug = true -- set false to disable HH_builder debug logs

Config.JobName = 'builder' -- QB job name
Config.BlipSprite = 819 -- Blip icon
Config.BlipColor = 5 -- Blip color
Config.BlipScale = 0.8

Config.JobCenter = {
    coords = vector3(243.0, -1146.0, 29.0), -- At QB City Hall
    blipSprite = 525,
    blipColor = 1,
    blipName = 'Job Center - Builder Hiring',
    vehicleSpawn = vector3(243.0, -1150.0, 29.0), -- Nearby spawn point for supply truck
    vehicleHeading = 90.0
}

Config.Locations = {
{
name = 'Downtown Site',
coords = vector3(-184.5580, -1077.4106, 30.1394),
heading = 237.9451,
pipesLocations = {
vector3(-184.5580, -1077.4106, 30.1394),
vector3(-184.5580, -1077.4106, 30.1394)
},
concreteLocations = {
vector3(-184.5580, -1077.4106, 30.1394),
vector3(-184.5580, -1077.4106, 30.1394)
}
},
{
name = 'Paleto Site',
coords = vector3(80.5101, 6538.3799, 31.6764),
heading = 226.8689,
wallLocations = {
vector3(80.5101, 6538.3799, 31.6764),
vector3(80.5101, 6538.3799, 31.6764)
},
weldLocations = {
vector3(80.5101, 6538.3799, 31.6764),
vector3(80.5101, 6538.3799, 31.6764)
}
}
}

Config.Items = {
    concrete = 'concrete',
    pipes = 'pipes',
    walls = 'wall_parts',
    weld = 'welding_kit'
}

Config.ItemPrices = {
    pipes = 5,
    concrete = 5,
    wall_parts = 5,
    welding_kit = 5
}

Config.Payout = {
    pipes = 250,
    concrete = 250,
    walls = 250,
    welds = 250
}

Config.Tutorials = {
    mixer = "Use /getcar to spawn the concrete mixer, drive it to the site.",
    pipes = "Lay pipes by interacting with marked spots.",
    concrete = "Pour concrete over installed pipes.",
    walls = "Build walls step by step.",
    welds = "Weld metal structures."
}

Config.VehicleModel = 'cement' -- Concrete mixer vehicle
Config.SupplyVehicle = 'utillitruck2' -- Supply truck for job start
