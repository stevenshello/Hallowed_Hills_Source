Config = {
    RadioItemName = 'gang_radio',
    RadioItemLabel = 'Gang Radio',
    RadioItemDescription = 'Use this radio to communicate with your gang members',
    RadioItemImage = 'gang_radio.png',

    PoliceRadio = {
        ItemName = 'police_radio',
        ScannerItemName = 'radioscanner',
        Frequency = 911,
        AllowScanner = true,
        AllowedJobs = {
            police = true,
            sheriff = true,
            state = true,
            trooper = true,
            ranger = true,
            fbi = true,
            fib = true,
            usms = true,
            marshal = true,
            bsco = true,
            doc = true,
            corrections = true,
            leo = true
        }
    },

    Notifications = {
        Connected = 'Connected to gang radio (Freq: %d)',
        Disconnected = 'Disconnected from gang radio (Freq: %d)',
        NoGang = 'You are not in a gang!',
        NoFrequency = 'Your gang does not have a radio frequency set!',
        FrequencyChanged = 'Gang radio updated to new frequency: %d',
        FrequencyRemoved = 'Gang radio frequency removed!',
        RadioGiven = 'You received a Gang Radio!',
        LeftGang = 'Disconnected from gang radio - left gang',
        PoliceConnected = 'Connected to encrypted police radio (Freq: %d)',
        PoliceDisconnected = 'Disconnected from encrypted police radio (Freq: %d)',
        ScannerConnected = 'Scanner locked onto encrypted police traffic (Freq: %d)',
        ScannerDisconnected = 'Scanner disconnected from encrypted police traffic (Freq: %d)',
        NotPolice = 'You are not authorized to use the police radio.',
        ScannerBlocked = 'You need a radio scanner to monitor this channel.',
        ScannerListenOnly = 'Scanner mode is listen-only.',
        ScannerConflict = 'Disconnect your scanner before transmitting on another radio.'
    },

    Voice = {
        MicClicks = true,
        RadioEnabled = true
    },

    Debug = false
}

function DebugPrint(...)
    if Config.Debug then
        print('[HD Gang Radio]', ...)
    end
end

exports('GetConfig', function()
    return Config
end)
