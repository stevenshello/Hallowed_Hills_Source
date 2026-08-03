local Translations = {
    error = {
        not_in_vehicle = 'You must be in a vehicle to install a harness.',
        wrong_class = 'You cannot install a harness in this type of vehicle.',
        canceled_installation = 'Canceled installation.',
        already_installed = 'This vehicle already has a harness installed.',
        no_harness = 'This vehicle does not have a harness installed.',
        not_owned = 'This vehicle is not owned, so a harness cannot be installed.',
        not_owner = 'You do not own this vehicle.',
        no_item = 'You need a harness item to install one.',
        no_permission = 'You are not allowed to do that.',
        vehicle_mismatch = 'Vehicle check failed. Try again while sitting in the vehicle.',
        inventory_failed = 'Inventory update failed.',
    },
    success = {
        installed = 'Harness installed successfully.',
        uninstalled = 'Harness removed successfully.',
    },
    progress = {
        installing = 'Installing Harness',
        uninstalling = 'Uninstalling Harness',
    },
}

Lang = Locale:new({
    phrases = Translations,
    warnOnMissing = true
})
