Config = {}

Config.MPH = true                 -- bool: false for KMH / true for MPH
Config.useFlashingScreen = false  -- bool: Disable camera flash/photo UI to avoid blinding players
Config.useCameraSound = true      -- bool: Makes a camera shutter sound effect
Config.useBlips = false           -- bool: Turns speed camera map blips on/off
Config.alertPolice = true         -- bool: Whether to alert police above certain speed
Config.alertSpeed = 130           -- number: Alerts police when caught above this speed
Config.useBilling = true          -- bool: Bills player by fineAmount automatically if true - Only change if you know what you're doing
Config.OnlyBillIfOwned = false    -- bool: Only bill the player if they own the vehicle they are driving
Config.showNotification = false   -- bool: Shows a notification when caught
Config.sendEmail = true           -- bool: Sends an email when caught, false shows a notification

Config.blacklistedVehicles = {    -- Vehicle models ignored by speed cameras
    'tram',
    'metrotrain',
    'freight',
    'freightcar',
    'freightcar2',
    'freightgrain',
    'freightcont1',
    'freightcont2',
    'freighttrailer',
    'tankercar'
}

Config.ignoredJobs = {            -- Exact job names exempt when on duty
    'police',
    'gtf',
    'atf',
    'dea',
    'ambulance',
    'ems'
}

Config.ignoredJobKeywords = {     -- Job name contains any of these -> exempt when on duty
    'police',
    'leo',
    'sheriff',
    'state',
    'trooper',
    'highway',
    'marshal',
    'fbi',
    'dea',
    'atf',
    'swat',
    'gtf',
    'ems',
    'ambulance',
    'fire'
}

Config.Cameras = {
    -- [Speed] = {}
    
    
    -- MID LOS SANTOS (Person 2)
    [45] = {
        fineAmount = 5,
        blipColour = 17,
        blipSprite = 184,
        blipSize = 0.9,
        locations = {
            -- Mid Los Santos locations
            vector3(-781.6324, -1138.7722, 10.6500),
            vector3(-614.0955, -1249.6235, 11.7427),
            vector3(-1055.9415, -764.4781, 19.2323),
            vector3(-1259.9379, -919.7235, 11.1530),
            vector3(-1100.7512, -1291.3127, 5.4372),
            vector3(-1094.8350, -1445.7937, 4.9573),
            vector3(-1056.8116, -1611.1023, 4.3917),
            vector3(-1319.8168, -1088.0150, 6.8696),
            vector3(-485.3732, -823.0259, 30.3617),
            vector3(-557.3604, -671.2460, 33.1426),
            vector3(186.9984, -841.5793, 30.9950),
            vector3(211.0473, -1022.6655, 29.3569),
            vector3(392.2991, -962.7470, 29.3668),
            vector3(415.4377, -685.4511, 29.2220),
            vector3(-50.1282, -560.2228, 39.5603),
            vector3(-254.1520, -1126.2107, 22.9984),
            vector3(226.0331, -1121.6433, 29.2122),
            vector3(490.4267, -1123.8778, 29.3521),
            vector3(-656.7123, -1468.9882, 10.6657),
            vector3(1141.2979, -959.8882, 47.5258),
            vector3(1212.1115, -746.4304, 58.3053),
            vector3(1223.6039, -391.2242, 68.6112),
            vector3(912.7144, -581.0042, 57.3690),
            vector3(1686.2836, 3514.4114, 36.3687),
            vector3(1557.0554, 3751.6030, 34.3862),    
            vector3(2055.6489, 3724.3000, 33.0398), 
            vector3(2754.5823, 4406.3691, 48.6587),
            vector3(1881.4818, -979.9271, 78.9029),
            vector3(-403.5710, 5986.9795, 31.8146),
            vector3(-377.4789, 6172.4932, 31.4088),
            vector3(76.3173, 6596.7402, 31.3194),
            vector3(1438.5890, 2705.2712, 37.4576),
            vector3(395.6654, -107.9857, 65.5825),
            vector3(-57.0388, 29.0698, 72.1404),
            vector3(-551.4413, 114.0110, 63.0343),
            vector3(-977.0713, 72.5107, 51.8157),
            vector3(-1430.9717, -55.0773, 52.8148),
            vector3(-1072.8610, 246.1365, 63.7822),
            vector3(-546.0784, 245.0779, 82.9586),
            vector3(43.5969, 245.0785, 109.5878),
            vector3(685.1598, 32.9334, 84.1486),
            vector3(771.0511, 155.2401, 80.8408),
            vector3(267.7811, 330.0300, 105.5193),
            vector3(296.1958, -363.4745, 45.1420),
            vector3(-127.7260, -242.1732, 44.6683),
            vector3(-628.2572, -317.2443, 34.7031),
            vector3(-1041.6372, -191.1890, 37.8713),
            vector3(-1381.6466, -383.8877, 36.6518),
            vector3(-1647.1010, -576.2716, 33.7000),
            vector3(-2173.2075, -346.6254, 13.1768),
            vector3(-259.1763, -46.9299, 49.5404),

        }
    },
    
    -- HIGHWAY LOCATIONS (Person 2)
    [100] = {
        fineAmount = 10,
        blipColour = 17,
        blipSprite = 184,
        blipSize = 0.9,
        locations = {   
            -- Highway locations (removed duplicates)
            vector3(43.7096, -1170.6305, 40.9653),
            vector3(440.6349, -1216.0209, 41.1419),
            vector3(-372.4412, -840.9013, 38.5930),
            vector3(-437.1648, -839.9761, 38.6781),
            vector3(-868.0224, -564.6419, 21.1932),
            vector3(-888.8058, -500.6699, 22.1535),
            vector3(-1751.8138, -617.2451, 10.8463),
            vector3(-1785.3964, -657.3461, 10.4087),
            vector3(-3094.6304, 806.9333, 18.4043),
            vector3(-2670.6458, 2457.9424, 16.6908),
            vector3(-2696.8975, 2462.6680, 16.6900),
            vector3(-1282.2356, 2518.9097, 19.9355),
            vector3(276.5052, 2644.1831, 44.5601),
            vector3(276.1438, 3413.1006, 37.4281),
            vector3(2698.7732, 3167.7910, 52.6018),
            vector3(2660.5969, 3192.0706, 52.5363),
            vector3(1984.0206, 2498.1487, 54.5550),
            vector3(1961.7391, 2520.4939, 54.6597),
            vector3(1904.5513, 2006.0365, 56.5141),
            vector3(1844.0449, 1985.6566, 56.9874),
            vector3(1830.0496, 1986.4580, 56.9375),
            vector3(1753.0520, 1997.0941, 69.7804),
            vector3(1819.4764, 1986.6710, 76.9243),
            vector3(1661.0046, 1200.0408, 84.8527),
            vector3(2357.1572, 1047.5159, 81.9764),
            vector3(2529.3530, 409.1638, 112.5856),
            vector3(2636.2224, 393.1787, 96.6722),
            vector3(2291.4038, -441.9211, 88.5576),
            vector3(1488.1710, -1011.8995, 56.8286),
            vector3(978.5976, -901.7900, 30.9333),
            vector3(1006.5041, -893.3340, 30.7162),
            vector3(1192.5154, -1973.5071, 41.3537),
            vector3(1208.0315, -1969.5428, 41.4472),
            vector3(893.0894, -2622.4250, 50.8565),
            vector3(886.4192, -2597.2244, 50.9674),
            vector3(-163.8376, -2499.9373, 49.3702),
            vector3(-587.8613, -2202.9028, 56.0108),
            vector3(-1765.9351, 4752.1587, 57.2482),
            vector3(2583.0725, 5293.4126, 44.6104),


           
        }
    },
    
    
    -- LOWER LOS SANTOS / AIRPORT AREA (Person 3)
    [60] = {
        fineAmount = 7,
        blipColour = 1,
        blipSprite = 184,
        blipSize = 0.9,
        locations = {
            vector3(-504.0091, -2154.4209, 8.9777),
            vector3( -776.6414, -1696.3320, 29.2555),
            vector3(-336.6907, -1808.7511, 23.8034),
            vector3(-140.2819, -2073.7217, 25.8449),
            vector3(-125.5824, -1701.5228, 29.4408),
            vector3(67.8989, -1523.2952, 28.7174),
            vector3(64.6457, -1339.8862, 28.7175),
            vector3(235.8770, -1275.0654, 28.7427),
            vector3(507.5743, -1212.5820, 28.6847),
            vector3(527.9972, -1418.3669, 28.6176),
            vector3(-441.0772, -1629.1581, 28.7646),
            vector3(536.9587, -1716.2987, 28.7379),
            vector3(847.6797, -1768.0659, 28.7066),
            vector3(751.6235, -2083.9880, 28.8986),
            vector3(719.8908, -2495.4417, 19.8789),
            vector3(881.8279, -2462.5828, 27.8988),
            vector3(925.2720, -2243.8022, 29.9762),
            vector3(944.3841, -2055.3423, 29.7825),
            vector3(227.2159, -1923.6829, 23.9054),
            vector3(-283.3598, -1435.5829, 31.3579),
            vector3(-957.1929, -2164.9141, 8.9571),
            vector3(-895.4966, -2645.5571, 13.7562),
            vector3(-1036.6985, -2572.8357, 13.7568),
            vector3(-1318.6047, -1611.1082, 52.5175),
            vector3(325.4207, 994.3430, 210.4141),
            vector3(141.8095, 1659.5809, 228.8091),
            vector3(729.6960, 2213.9924, 56.1458),
            vector3(827.6578, 2235.3984, 48.7825),
            vector3(1181.6813, 1805.4541, 75.2983),
            vector3(1305.0569, 1197.8264, 107.2471),
            vector3(1098.9219, 552.4116, 96.1913),
            vector3(-512.5939, 653.7610, 139.0084),
            vector3(-708.9484, 980.4590, 237.8726),
            vector3(-785.2771, 1670.8865, 200.0206),
            vector3(-450.8878, 2827.5757, 38.0303),
            vector3(-848.6993, 431.9892, 87.1245),
            vector3(-1233.3230, 473.9528, 92.7092),
            vector3(-1196.4468, 697.2573, 148.2403),
            vector3(-758.3928, 840.8560, 212.6857),
            vector3(-1755.2263, 53.9243, 68.0528),
            vector3(-1949.5868, 322.4208, 89.6777),
            vector3(-1775.2714, 768.0841, 138.7220),
            vector3(-1584.9199, 1355.0364, 130.7276),
            vector3(-1519.5450, 2141.6843, 55.9840),
            vector3(-2106.8594, 2294.7185, 37.4839)

            
            -- Lower Los Santos / Airport area locations

        }
    }
}
