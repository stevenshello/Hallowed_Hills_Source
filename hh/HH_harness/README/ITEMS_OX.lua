-- ox_inventory/data/items.lua
-- Add this if your server does not already have a harness item.

['harness'] = {
    label = 'Racing Harness',
    weight = 1000,
    stack = false,
    close = true,
    consume = 0,
    description = 'Keeps you planted when things get spicy.',
    server = {
        export = 'HH_harness.harness'
    }
},
