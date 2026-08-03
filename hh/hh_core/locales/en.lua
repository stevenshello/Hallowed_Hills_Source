Translations ={
    -- General
    ["press_to_interact"] = "Press [E] to interact",
    ["placeholder"] = "Press [E] to interact",
    ["not_enough_money"] = "You don't have enough money",
    ["not_enough_items"] = "You don't have enough ~s~items~s~",
    ["not_enough_space"] = "You don't have enough inventory space",
    ["already_owned"] = "You already own this",
    ["gang_not_found"] = "Gang not found",
    ["no_gang_hideout"] = "You don't own a gang hideout",
    ["not_in_gang"] = "You are not in a gang",
    ["not_gang_leader"] = "You are not the gang leader",
    ["not_enough_gang_points"] = "You don't have enough gang points",
    ["not_enough_gang_level"] = "Your gang level is not high enough",
    
    -- Resource Gathering
    ["gathering_resource"] = "Gathering ~s~~{resource}~~s~...",
    ["resource_gathered"] = "You gathered ~g~~{amount}~s~ ~s~~{resource}~~s~",
    ["no_tool_required"] = "No tool required",
    ["need_tool"] = "You need a ~s~~{tool}~~s~ to gather this resource",
    ["need_level"] = "You need to be level %{level} to gather this resource!",
    ["too_far_from_zone"] = "You are too far from the gathering zone",
    ["gathering_failed"] = "You failed to gather the resource",
    
    -- Gang Hideout
    ["hideout_purchased"] = "You purchased a gang hideout for ~g~$~{price}~s~",
    ["hideout_spawned"] = "Your gang hideout has been spawned",
    ["hideout_already_owned"] = "Your gang already owns a hideout",
    ["upgrade_purchased"] = "You purchased ~s~~{upgrade}~~s~ for ~g~$~{price}~s~",
    ["upgrade_already_owned"] = "Your gang already has this upgrade",
    ["upgrade_not_found"] = "Upgrade not found",
    ["hideout_locked"] = "This hideout is locked",
    ["hideout_not_owned"] = "This hideout is not owned by your gang",
    
    -- Processing
    ["processing_started"] = "Processing ~s~~{item}~~s~...",
    ["processing_completed"] = "You processed ~g~~{amount}~s~ ~s~~{item}~~s~",
    ["processing_failed"] = "Processing failed",
    ["not_enough_ingredients"] = "You don't have enough ingredients",
    ["no_processing_station"] = "You need a processing station to do this",
    
    -- Growing
    ["planting_started"] = "Planting ~s~~{plant}~~s~...",
    ["planting_completed"] = "You planted ~g~~{amount}~s~ ~s~~{plant}~~s~",
    ["planting_failed"] = "Planting failed",
    ["watering_started"] = "Watering plants...",
    ["watering_completed"] = "You watered the plants",
    ["watering_failed"] = "You don't have any water",
    ["harvesting_started"] = "Harvesting ~s~~{plant}~~s~...",
    ["harvesting_completed"] = "You harvested ~g~~{amount}~s~ ~s~~{plant}~~s~",
    ["harvesting_failed"] = "Harvesting failed",
    ["plant_not_ready"] = "The plants are not ready to harvest",
    ["no_plants_to_water"] = "You don't have any plants to water",
    ["no_plants_to_harvest"] = "You don't have any plants to harvest",
    ["light_broken"] = "The grow light is broken",
    ["need_weed_room"] = "You need a weed room to grow plants",
    
    -- Seed Shop
    ["seed_shop_title"] = "Seed Shop",
    ["buy_seeds"] = "Buy Seeds",
    ["buy_fertilizer"] = "Buy Fertilizer",
    ["buy_water"] = "Buy Water",
    ["seed_shop_welcome"] = "Welcome to the Seed Shop",
    ["seed_shop_goodbye"] = "Thanks for visiting!",
    
    -- Gang System
    ["gang_created"] = "Gang ~s~~{name}~~s~ created",
    ["gang_joined"] = "You joined gang ~s~~{name}~~s~",
    ["gang_left"] = "You left gang ~s~~{name}~~s~",
    ["gang_disbanded"] = "Gang ~s~~{name}~~s~ disbanded",
    ["gang_kicked"] = "You were kicked from gang ~s~~{name}~~s~",
    ["gang_promoted"] = "You promoted ~s~~{player}~~s~ in gang ~s~~{name}~~s~",
    ["gang_demoted"] = "You demoted ~s~~{player}~~s~ in gang ~s~~{name}~~s~",
    ["gang_points_gained"] = "Your gang gained ~g~~{points}~s~ points",
    ["gang_level_up"] = "Your gang leveled up to level ~g~~{level}~s~",
    ["gang_xp_gained"] = "Your gang gained ~g~~{xp}~s~ XP",
    
    -- UI
    ["gang_hideout"] = "Gang Hideout",
    ["seed_shop"] = "Seed Shop",
    ["resource_gathering"] = "Resource Gathering",
    ["processing"] = "Processing",
    ["growing"] = "Growing",
    ["gang_management"] = "Gang Management",
    ["upgrades"] = "Upgrades",
    ["storage"] = "Storage",
    ["buy"] = "Buy",
    ["sell"] = "Sell",
    ["cancel"] = "Cancel",
    ["confirm"] = "Confirm",
    ["back"] = "Back",
    ["close"] = "Close",
    ["price"] = "Price: $~{price}",
    ["required_level"] = "Required Level: ~{level}",
    ["required_points"] = "Required Points: ~{points}",
    ["owned"] = "Owned",
    ["not_owned"] = "Not Owned",
    ["gang_level"] = "Gang Level: ~{level}",
    ["gang_points"] = "Gang Points: ~{points}",
    ["gang_xp"] = "Gang XP: ~{xp}",
    ["perk_points"] = "Perk Points: ~{points}",
    
    -- Notifications
    ["notification_title"] = "Hallowed Hills",
    ["success"] = "Success",
    ["error"] = "Error",
    ["info"] = "Information",
    
    -- Commands
    ["cmd_gang"] = "Manage your gang",
    ["cmd_hideout"] = "Manage your gang hideout",
    ["cmd_upgrade"] = "Purchase gang upgrades",
    ["cmd_seedshop"] = "Open the seed shop",
    ["cmd_gather"] = "Gather resources",
    ["cmd_process"] = "Process items",
    ["cmd_grow"] = "Manage your plants"
}

-- Fallback Lang implementation if qb-locale is not available
if not Lang then
    Lang = {
        t = function(key, vars)
            if not Translations then return key end
            local str = Translations[key] or key
            if vars and type(vars) == "table" then
                for k,v in pairs(vars) do
                    str = str:gsub("{"..k.."}", tostring(v))
                end
            end
            return str
        end
    }
end
