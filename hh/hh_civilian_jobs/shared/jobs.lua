Config.Jobs = {
    bus = {
        enabled = true,
        label = 'HH Bus Driver',
        jobName = 'bus-driver',
        howTo = 'Drive the assigned route. Stop at each marked stop while passengers board and exit. Payment is handled by the server each completed stop.',
        boss = vector4(454.06, -622.56, 28.51, 251.65),
        bossModel = 'u_m_y_proldriver_01',
        blip = { sprite = 513, color = 27, scale = 0.72, label = 'HH Bus Terminal' },
        vehicles = {
            { model = 'bus', label = 'City Bus', minLevel = 1 },
            { model = 'coach', label = 'Coach Bus', minLevel = 12 }
        },
        spawns = {
            vector4(463.03, -614.61, 28.5, 215.97),
            vector4(461.93, -628.29, 28.5, 215.96),
            vector4(459.14, -641.05, 28.5, 215.46)
        },
        routes = {
            city_10 = {
                label = 'City Route 10',
                minLevel = 1,
                xp = 22,
                payMin = 260,
                payMax = 425,
                steps = {
                    { label = 'Bus Stop 1', action = 'stop', coords = vector4(303.53, -766.33, 29.31, 247.1), requireVehicle = true },
                    { label = 'Bus Stop 2', action = 'stop', coords = vector4(264.42, -1213.14, 29.4, 183.4), requireVehicle = true },
                    { label = 'Bus Stop 3', action = 'stop', coords = vector4(25.38, -1354.62, 29.34, 178.19), requireVehicle = true },
                    { label = 'Bus Stop 4', action = 'stop', coords = vector4(-491.41, -1294.74, 27.23, 75.57), requireVehicle = true },
                    { label = 'Bus Stop 5', action = 'stop', coords = vector4(-523.75, -1025.82, 22.84, 83.65), requireVehicle = true },
                    { label = 'Bus Stop 6', action = 'stop', coords = vector4(-529.46, -718.97, 33.08, 137.54), requireVehicle = true },
                    { label = 'Bus Stop 7', action = 'stop', coords = vector4(-119.96, -313.5, 39.21, 63.21), requireVehicle = true },
                    { label = 'Bus Stop 8', action = 'stop', coords = vector4(244.79, -582.04, 43.22, 244.21), requireVehicle = true }
                }
            },
            airport_45 = {
                label = 'Airport Route 45',
                minLevel = 6,
                xp = 30,
                payMin = 330,
                payMax = 560,
                steps = {
                    { label = 'Downtown Pickup', action = 'stop', coords = vector4(303.53, -766.33, 29.31, 247.1), requireVehicle = true },
                    { label = 'Southside Stop', action = 'stop', coords = vector4(69.92, -1471.49, 29.29, 240.16), requireVehicle = true },
                    { label = 'Davis Stop', action = 'stop', coords = vector4(-226.08, -1793.37, 29.67, 214.71), requireVehicle = true },
                    { label = 'LSIA Terminal 1', action = 'stop', coords = vector4(-1071.45, -2566.53, 20.17, 239.76), requireVehicle = true },
                    { label = 'LSIA Terminal 2', action = 'stop', coords = vector4(-1027.37, -2736.93, 20.17, 337.3), requireVehicle = true },
                    { label = 'Return Stop', action = 'stop', coords = vector4(344.46, -741.74, 29.27, 74.19), requireVehicle = true }
                }
            },
            metro_21 = {
                label = 'Metro Route 21',
                minLevel = 12,
                xp = 36,
                payMin = 420,
                payMax = 680,
                steps = {
                    { label = 'Textile City', action = 'stop', coords = vector4(399.54, -805.7, 29.29, 265.71), requireVehicle = true },
                    { label = 'Legion Square', action = 'stop', coords = vector4(114.57, -780.98, 31.41, 147.72), requireVehicle = true },
                    { label = 'Little Seoul', action = 'stop', coords = vector4(-509.85, -645.99, 33.14, 185.41), requireVehicle = true },
                    { label = 'Rockford', action = 'stop', coords = vector4(-1011.6, -307.85, 37.87, 118.21), requireVehicle = true },
                    { label = 'Del Perro', action = 'stop', coords = vector4(-1190.37, -337.7, 37.42, 249.9), requireVehicle = true },
                    { label = 'Vespucci Return', action = 'stop', coords = vector4(83.43, -802.18, 31.52, 333.73), requireVehicle = true }
                }
            }
        }
    },

    taxi = {
        enabled = true,
        label = 'HH Taxi Service',
        jobName = 'taxi-driver',
        howTo = 'Pick up the rider, drive them to their destination, then press E at the dropoff. Higher levels unlock better fares.',
        boss = vector4(896.22, -177.72, 74.7, 232.65),
        bossModel = 'cs_manuel',
        blip = { sprite = 198, color = 27, scale = 0.72, label = 'HH Taxi Service' },
        vehicles = {
            { model = 'taxi', label = 'Taxi Cab', minLevel = 1 },
            { model = 'stanier', label = 'Town Sedan', minLevel = 8 }
        },
        spawns = {
            vector4(916.45, -170.62, 74.44, 103.39),
            vector4(918.35, -167.02, 74.63, 98.34),
            vector4(921.18, -163.46, 74.86, 96.32),
            vector4(909.29, -183.58, 74.19, 60.71)
        },
        routes = {
            short_fares = {
                label = 'Short City Fares',
                minLevel = 1,
                xp = 65,
                payMin = 1100,
                payMax = 1900,
                steps = {
                    { label = 'Pick up rider', action = 'pickup_ped', coords = vector4(1131.52, -855.23, 53.57, 3.32), requireVehicle = true },
                    { label = 'Drop off rider', action = 'dropoff_ped', coords = vector4(-239.38, -990.13, 29.29, 245.29), requireVehicle = true }
                }
            },
            casino_fare = {
                label = 'Casino Fare',
                minLevel = 7,
                xp = 95,
                payMin = 1850,
                payMax = 2900,
                steps = {
                    { label = 'Pick up rider', action = 'pickup_ped', coords = vector4(1231.03, -1305.17, 34.96, 257.42), requireVehicle = true },
                    { label = 'Drop off at casino', action = 'dropoff_ped', coords = vector4(922.03, 46.71, 81.11, 34.44), requireVehicle = true }
                }
            },
            premium_fare = {
                label = 'Premium Cross-Town Fare',
                minLevel = 16,
                xp = 135,
                payMin = 2900,
                payMax = 4500,
                steps = {
                    { label = 'Pick up client', action = 'pickup_ped', coords = vector4(1259.85, -1737.57, 50.02, 207.62), requireVehicle = true },
                    { label = 'Drop off client', action = 'dropoff_ped', coords = vector4(-1200.08, -273.57, 37.79, 254.29), requireVehicle = true }
                }
            }
        }
    },

    garbage = {
        enabled = true,
        label = 'HH Trash Management',
        jobName = 'garbage-driver',
        howTo = 'Drive the trash truck to each pickup. Press E at each stop to load trash. Payout is server-side per completed stop.',
        boss = vector4(-319.23, -1545.41, 27.8, 327.55),
        bossModel = 's_m_y_garbage',
        blip = { sprite = 318, color = 27, scale = 0.72, label = 'HH Trash Management' },
        vehicles = {
            { model = 'trash', label = 'Trashmaster', minLevel = 1 },
            { model = 'trash2', label = 'Heavy Trashmaster', minLevel = 10 }
        },
        spawns = {
            vector4(-319.49, -1520.59, 27.55, 180.76),
            vector4(-325.97, -1520.99, 27.54, 179.45),
            vector4(-332.25, -1520.61, 27.54, 183.55)
        },
        routes = {
            south_ls = {
                label = 'South LS Route',
                minLevel = 1,
                xp = 45,
                payMin = 450,
                payMax = 725,
                steps = {
                    { label = 'Trash Pickup 1', action = 'load_trash', coords = vector3(114.83, -1462.31, 29.29), requireVehicle = true },
                    { label = 'Trash Pickup 2', action = 'load_trash', coords = vector3(-6.04, -1566.23, 29.20), requireVehicle = true },
                    { label = 'Trash Pickup 3', action = 'load_trash', coords = vector3(-1.88, -1729.55, 29.30), requireVehicle = true },
                    { label = 'Trash Pickup 4', action = 'load_trash', coords = vector3(159.09, -1816.69, 27.91), requireVehicle = true }
                }
            },
            city_route = {
                label = 'City Cleanup Route',
                minLevel = 8,
                xp = 60,
                payMin = 575,
                payMax = 900,
                steps = {
                    { label = 'Trash Pickup 1', action = 'load_trash', coords = vector3(481.36, -1274.82, 29.64), requireVehicle = true },
                    { label = 'Trash Pickup 2', action = 'load_trash', coords = vector3(127.94, -1057.73, 29.19), requireVehicle = true },
                    { label = 'Trash Pickup 3', action = 'load_trash', coords = vector3(342.78, -1036.47, 29.19), requireVehicle = true },
                    { label = 'Trash Pickup 4', action = 'load_trash', coords = vector3(383.03, -903.60, 29.15), requireVehicle = true },
                    { label = 'Trash Pickup 5', action = 'load_trash', coords = vector3(443.96, -574.33, 28.49), requireVehicle = true }
                }
            },
            beach_route = {
                label = 'Beach Cleanup Route',
                minLevel = 18,
                xp = 75,
                payMin = 750,
                payMax = 1150,
                steps = {
                    { label = 'Trash Pickup 1', action = 'load_trash', coords = vector3(-1463.92, -623.96, 30.20), requireVehicle = true },
                    { label = 'Trash Pickup 2', action = 'load_trash', coords = vector3(-1255.41, -1286.82, 3.58), requireVehicle = true },
                    { label = 'Trash Pickup 3', action = 'load_trash', coords = vector3(-1229.35, -1221.41, 6.44), requireVehicle = true },
                    { label = 'Trash Pickup 4', action = 'load_trash', coords = vector3(-1239.42, -1401.13, 3.75), requireVehicle = true }
                }
            }
        }
    },

    forklift = {
        enabled = true,
        label = 'HH Dock Forklift',
        jobName = 'forklift-driver',
        howTo = 'Drive the forklift to a pallet pickup, secure the pallet with E, then drop it at the marked truck bay.',
        boss = vector4(289.75, -3151.43, 5.81, 71.32),
        bossModel = 's_m_m_dockwork_01',
        blip = { sprite = 473, color = 27, scale = 0.72, label = 'HH Loading Company' },
        vehicles = {
            { model = 'forklift', label = 'Forklift', minLevel = 1 }
        },
        spawns = {
            vector4(289.28, -3160.55, 5.82, 90.54),
            vector4(289.23, -3158.36, 5.81, 93.03),
            vector4(289.17, -3156.27, 5.8, 91.92)
        },
        routes = {
            dock_order = {
                label = 'Dock Pallet Order',
                minLevel = 1,
                xp = 80,
                payMin = 1300,
                payMax = 2200,
                steps = {
                    { label = 'Secure pallet', action = 'pickup_object', prop = 'prop_boxpile_06a', coords = vector3(161.96, -3115.75, 5.96), requireVehicle = true },
                    { label = 'Deliver pallet', action = 'dropoff_object', coords = vector3(283.87, -3173.38, 7.22), requireVehicle = true }
                }
            },
            warehouse_order = {
                label = 'Warehouse Pallet Order',
                minLevel = 10,
                xp = 105,
                payMin = 1900,
                payMax = 3100,
                steps = {
                    { label = 'Secure pallet', action = 'pickup_object', prop = 'prop_boxpile_02b', coords = vector3(204.32, -3317.35, 5.82), requireVehicle = true },
                    { label = 'Deliver pallet', action = 'dropoff_object', coords = vector3(275.99, -3204.97, 7.29), requireVehicle = true }
                }
            }
        }
    },

    heli = {
        enabled = true,
        label = 'HH Air Cargo',
        jobName = 'heli-driver',
        howTo = 'Fly to the cargo pickup, secure the crate, then deliver it to the drop zone. This pays more because helicopters are chaos with rotors.',
        boss = vector4(-1177.19, -2832.88, 13.95, 157.16),
        bossModel = 's_m_y_airworker',
        blip = { sprite = 64, color = 27, scale = 0.72, label = 'HH Air Cargo' },
        vehicles = {
            { model = 'frogger', label = 'Frogger', minLevel = 1 }, -- Level 1 starter air cargo
            { model = 'maverick', label = 'Maverick', minLevel = 22 }
        },
        spawns = {
            vector4(-1178.76, -2846.53, 13.95, 151.0),
            vector4(-1145.75, -2865.18, 13.95, 146.33)
        },
        routes = {
            training_air = {
                label = 'Starter Air Cargo',
                minLevel = 1,
                xp = 75,
                payMin = 1800,
                payMax = 2800,
                steps = {
                    { label = 'Secure starter cargo', action = 'pickup_object', prop = 'prop_box_wood02a_pu', coords = vector3(-1199.59, -2885.95, 13.95), requireVehicle = true },
                    { label = 'Deliver starter cargo', action = 'dropoff_object', coords = vector3(-1029.26, -3016.73, 13.95), requireVehicle = true }
                }
            },
            city_air = {
                label = 'City Air Cargo',
                minLevel = 15,
                xp = 160,
                payMin = 3800,
                payMax = 5900,
                steps = {
                    { label = 'Secure cargo crate', action = 'pickup_object', prop = 'prop_box_wood02a_pu', coords = vector3(-1199.59, -2885.95, 13.95), requireVehicle = true },
                    { label = 'Deliver cargo', action = 'dropoff_object', coords = vector3(910.77, -1681.53, 51.13), requireVehicle = true }
                }
            },
            county_air = {
                label = 'County Air Cargo',
                minLevel = 22,
                xp = 220,
                payMin = 5800,
                payMax = 8500,
                steps = {
                    { label = 'Secure cargo crate', action = 'pickup_object', prop = 'prop_box_wood05a', coords = vector3(-1079.36, -3060.27, 14.81), requireVehicle = true },
                    { label = 'Deliver cargo', action = 'dropoff_object', coords = vector3(2135.45, 4816.68, 41.2), requireVehicle = true }
                }
            }
        }
    },

    lifeguard = {
        enabled = true,
        label = 'HH Lifeguard Rescue',
        jobName = 'lifeguard',
        howTo = 'Take the jet ski to the swimmer, press E to rescue them, then return to the lifeguard dock.',
        boss = vector4(-1533.22, -1281.41, 1.5, 102.75),
        bossModel = 's_m_y_baywatch_01',
        blip = { sprite = 153, color = 27, scale = 0.72, label = 'HH Lifeguard' },
        vehicles = {
            { model = 'seashark', label = 'Rescue Jet Ski', minLevel = 1 }
        },
        spawns = {
            vector4(-1543.41, -1282.93, 0.66, 116.65)
        },
        routes = {
            pier_rescue = {
                label = 'Pier Rescue',
                minLevel = 1,
                xp = 70,
                payMin = 1500,
                payMax = 2400,
                steps = {
                    {
                        label = 'Rescue swimmer',
                        action = 'pickup_ped',
                        coords = vector4(-1618.35, -1476.85, -1.00, 338.0),
                        requireVehicle = true,
                        swim = true,
                        waterOnly = true,
                        pickupVariants = {
                            { label = 'Rescue swimmer - Pier West Water', coords = vector4(-1618.35, -1476.85, -1.00, 338.0), waterOnly = true },
                            { label = 'Rescue swimmer - Vespucci Surf Line', coords = vector4(-1348.20, -1797.90, -1.00, 18.0), waterOnly = true },
                            { label = 'Rescue swimmer - North Beach Water', coords = vector4(-1518.70, -1658.35, -1.00, 305.0), waterOnly = true },
                            { label = 'Rescue swimmer - Beach Break Water', coords = vector4(-1739.85, -1467.40, -1.00, 72.0), waterOnly = true },
                            { label = 'Rescue swimmer - Pier Outer Water', coords = vector4(-1882.55, -1296.10, -1.00, 96.0), waterOnly = true },
                            { label = 'Rescue swimmer - Marina Mouth Water', coords = vector4(-1228.60, -1824.25, -1.00, 28.0), waterOnly = true }
                        }
                    },
                    { label = 'Return swimmer', action = 'dropoff_ped', coords = vector4(-1548.5458, -1285.8890, -0.1136, 112.8290), requireVehicle = true }
                }
            },
            deep_rescue = {
                label = 'Deep Water Rescue',
                minLevel = 14,
                xp = 145,
                payMin = 3200,
                payMax = 5000,
                steps = {
                    {
                        label = 'Rescue swimmer',
                        action = 'pickup_ped',
                        coords = vector4(-1948.80, -1398.70, -1.00, 338.0),
                        requireVehicle = true,
                        swim = true,
                        waterOnly = true,
                        pickupVariants = {
                            { label = 'Rescue swimmer - Deep Pier Current', coords = vector4(-1948.80, -1398.70, -1.00, 338.0), waterOnly = true },
                            { label = 'Rescue swimmer - Pacific Break Water', coords = vector4(-2120.35, -1196.85, -1.00, 42.0), waterOnly = true },
                            { label = 'Rescue swimmer - Offshore Channel Water', coords = vector4(-2252.70, -1138.50, -1.00, 12.0), waterOnly = true },
                            { label = 'Rescue swimmer - Western Drift Water', coords = vector4(-2378.20, -982.45, -1.00, 305.0), waterOnly = true }
                        }
                    },
                    { label = 'Return swimmer', action = 'dropoff_ped', coords = vector4(-1548.5458, -1285.8890, -0.1136, 112.8290), requireVehicle = true }
                }
            }
        }
    },

    scuba = {
        enabled = true,
        label = 'HH Scuba Salvage',
        jobName = 'scuba-diver',
        howTo = 'Take the boat to the marked dive area. Use /hhscuba or the diving_gear item if configured, then salvage each crate with E.',
        boss = vector4(-775.8531, -1433.42, 1.595, 288.679),
        bossModel = 's_m_m_dockwork_01',
        blip = { sprite = 729, color = 27, scale = 0.72, label = 'HH Scuba Salvage' },
        vehicles = {
            { model = 'dinghy', label = 'Dinghy', minLevel = 1 }
        },
        spawns = {
            vector4(-776.09, -1429.82, -0.47, 134.08)
        },
        routes = {
            marina_training = {
                label = 'Marina Starter Salvage',
                minLevel = 1,
                xp = 55,
                payMin = 650,
                payMax = 950,
                steps = {
                    { label = 'Salvage crate 1', action = 'salvage_crate', prop = 'prop_drop_armscrate_01', coords = vector3(-805.26, -1498.41, -6.2), requireVehicle = false },
                    { label = 'Salvage crate 2', action = 'salvage_crate', prop = 'prop_drop_armscrate_01b', coords = vector3(-829.91, -1518.75, -8.4), requireVehicle = false }
                }
            },
            wreck_one = {
                label = 'Paleto Wreck Salvage',
                minLevel = 12,
                xp = 90,
                payMin = 1350,
                payMax = 2100,
                steps = {
                    { label = 'Salvage crate 1', action = 'salvage_crate', prop = 'prop_drop_armscrate_01', coords = vector3(-916.26, 6645.24, -25.98), requireVehicle = false },
                    { label = 'Salvage crate 2', action = 'salvage_crate', prop = 'prop_drop_armscrate_01b', coords = vector3(-902.3, 6632.37, -26.21), requireVehicle = false },
                    { label = 'Salvage crate 3', action = 'salvage_crate', prop = 'prop_drop_armscrate_01', coords = vector3(-884.39, 6676.81, -25.79), requireVehicle = false }
                }
            },
            military_wreck = {
                label = 'Military Wreck Salvage',
                minLevel = 20,
                xp = 120,
                payMin = 1900,
                payMax = 2850,
                steps = {
                    { label = 'Salvage crate 1', action = 'salvage_crate', prop = 'prop_drop_armscrate_01', coords = vector3(3893.63, 3058.47, -22.01), requireVehicle = false },
                    { label = 'Salvage crate 2', action = 'salvage_crate', prop = 'prop_drop_armscrate_01b', coords = vector3(3918.02, 3053.14, -22.01), requireVehicle = false },
                    { label = 'Salvage crate 3', action = 'salvage_crate', prop = 'prop_drop_armscrate_01', coords = vector3(3919.13, 3019.82, -29.72), requireVehicle = false },
                    { label = 'Salvage crate 4', action = 'salvage_crate', prop = 'prop_drop_armscrate_01b', coords = vector3(3861.16, 3097.67, -15.15), requireVehicle = false }
                }
            }
        }
    }
}
