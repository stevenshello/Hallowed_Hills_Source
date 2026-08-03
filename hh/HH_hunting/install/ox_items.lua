-- Add these to ox_inventory/data/items.lua

['hh_hunting_license'] = {
    label = 'Hunting License',
    weight = 50,
    stack = true,
    description = 'Hallowed Hills hunting permit.'
},
['hh_animal_tracker'] = {
    label = 'Animal Tracker',
    weight = 500,
    stack = true,
    close = true,
    allowArmed = true,
    client = { event = 'HH_hunting:client:UseTrackerItem' },
    description = 'Marks nearby hunting tracks for a short time.'
},
['hh_huntingbait'] = {
    label = 'Hunting Bait',
    weight = 200,
    stack = true,
    close = true,
    allowArmed = true,
    client = { event = 'HH_hunting:client:UseBaitItem' },
    description = 'Attracts an animal while inside a hunting zone.'
},
['hh_campfire'] = {
    label = 'Campfire Kit',
    weight = 1000,
    stack = true,
    close = true,
    allowArmed = true,
    client = { event = 'HH_hunting:client:UseCampfireItem' },
    description = 'Portable campfire for cooking meat.'
},
['hh_raw_meat'] = { label = 'Raw Meat', weight = 250, stack = true },
['hh_cooked_meat'] = { label = 'Cooked Meat', weight = 200, stack = true },
['hh_pelt_ruined'] = { label = 'Ruined Pelt', weight = 350, stack = true },
['hh_pelt_low'] = { label = 'Low-Grade Pelt', weight = 350, stack = true },
['hh_pelt_good'] = { label = 'Good Pelt', weight = 350, stack = true },
['hh_pelt_perfect'] = { label = 'Perfect Pelt', weight = 350, stack = true },
['hh_deer_horn'] = { label = 'Deer Horn', weight = 300, stack = true },
['hh_boar_tusk'] = { label = 'Boar Tusk', weight = 300, stack = true },
['hh_coyote_tail'] = { label = 'Coyote Tail', weight = 250, stack = true },
['hh_cougar_claw'] = { label = 'Cougar Claw', weight = 250, stack = true },
['hh_rabbit_foot'] = { label = 'Rabbit Foot', weight = 100, stack = true },
