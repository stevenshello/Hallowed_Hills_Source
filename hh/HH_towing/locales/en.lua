local Translations = {
    error = {
        finish_work = 'Finish your current tow first',
        vehicle_not_correct = 'This is not the right vehicle',
        failed = 'You have failed',
        not_towing_vehicle = 'You need to be in or near a tow vehicle',
        too_far_away = 'You are too far away',
        no_work_done = 'You have not done any completed tows yet',
        no_deposit = '$%{value} deposit required',
        not_allowed = 'You cannot use this tow system right now',
        no_vehicle_found = 'No towable vehicle found in front of you',
        exit_vehicle_first = 'Step out of the vehicle before hooking it up',
        invalid_vehicle = 'That tow vehicle is not configured',
        not_at_dropoff = 'Bring the vehicle closer to the HH tow drop off',
        spawn_in_progress = 'Tow truck is already being spawned',
        spawn_timeout = 'Tow truck spawn timed out. Try again.',
        spawn_failed = 'Tow truck failed to spawn',
    },
    success = {
        paid_with_cash = '$%{value} deposit paid with cash',
        paid_with_bank = '$%{value} deposit paid from bank',
        refund_to_cash = '$%{value} deposit refunded to bank',
        you_earned = 'You earned $%{value}',
    },
    menu = {
        header = 'HH Tow Trucks',
        close_menu = '⬅ Close Menu',
        open_garage = 'Open Tow Garage',
        start_npc = 'Start Tow Job',
        stop_npc = 'Stop Tow Calls',
        start_stop_npc = 'Start Tow Job / Stop Tow Calls',
        collect_pay = 'Collect Tow Pay',
    },
    mission = {
        delivered_vehicle = 'Vehicle delivered',
        get_new_vehicle = 'A new tow call is ready',
        towing_vehicle = 'Hooking the vehicle...',
        goto_depot = 'Take the vehicle to the HH tow drop off',
        goto_custom_dropoff = 'Take the vehicle to your custom map waypoint drop off',
        vehicle_towed = 'Vehicle hooked',
        untowing_vehicle = 'Unhooking the vehicle...',
        vehicle_takenoff = 'Vehicle unhooked',
        job_started = 'Tow calls started. Check your GPS.',
        player_waypoint_call = 'Using your map waypoint for this HH tow call.',
        player_waypoint_destination = 'Saved your map waypoint as the tow destination.',
        job_stopped = 'Tow calls stopped',
        spawning_tow_truck = 'Spawning your tow truck at the nearest roadway...',
        tow_truck_ready = 'Tow truck ready. You are clocked in for HH tow calls.',
    },
    info = {
        tow = 'Hook or unhook a vehicle from your tow truck',
        toggle_npc = 'Start or stop tow calls',
        skick = 'Attempted exploit abuse',
    },
    label = {
        payslip = 'Collect Tow Pay',
        vehicle = 'Tow Garage',
        npcz = 'Tow Call Area',
    }
}

Lang = Lang or Locale:new({
    phrases = Translations,
    warnOnMissing = true
})
