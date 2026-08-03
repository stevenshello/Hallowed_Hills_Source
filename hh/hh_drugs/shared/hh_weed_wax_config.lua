-- Hallowed Hills weed wax consumable settings
-- Grow/harvest remains in qb-weed. Wax production and use are owned by hh_drugs.

HHWeedWax = HHWeedWax or {}

HHWeedWax.Enabled = true

-- Both aliases are supported because older/newer weed lab builds may produce either name.
HHWeedWax.Items = {
    'weed_wax',
    'hh_wax',
    'wax' -- legacy stock alias support
}

HHWeedWax.UseTime = 7500                -- Milliseconds to heat the rig and take a dab
HHWeedWax.PendingUseSeconds = 25        -- Server-side window after using the inventory item
HHWeedWax.CooldownSeconds = 10          -- Stops rapid repeated use
HHWeedWax.AllowUseInVehicle = false

-- Dab animation/prop. Tune these values if a custom ped clothing pack clips with the bong.
HHWeedWax.DabAnimation = {
    Dict = 'anim@safehouse@bong',
    Name = 'bong_stage3',
    Flags = 49
}

HHWeedWax.DabBongProp = {
    Model = 'hei_heist_sh_bong_01',
    Bone = 18905,
    Coords = { x = 0.10, y = -0.25, z = 0.00 },
    Rotation = { x = 95.00, y = 190.00, z = 180.00 }
}

-- Visible accessibility-conscious wax high:
-- - Fixed 30 seconds.
-- - Uses one steady timecycle filter with a soft fade in/out.
-- - Does NOT play/restart flashing GTA drug post-fx.
-- - Does NOT use motion blur or camera shake by default.
HHWeedWax.EffectDuration = 30000        -- Fixed 30-second high in milliseconds
HHWeedWax.BaseEffectStrength = 0.65     -- Clearly visible steady haze
HHWeedWax.QualityStrengthBonus = 0.10  -- Mild strength difference by quality
HHWeedWax.StressRelief = 35

HHWeedWax.VisualEffect = {
    Enabled = true,
    -- Steady filter only. Alternatives to test manually: 'Barry1_Stoned', 'drug_flying_base'.
    Timecycle = 'drug_drive_blend01',
    FadeInSeconds = 2.0,
    FadeOutMilliseconds = 2500,
    MotionBlur = false,                 -- Kept off for comfort/accessibility
    CameraShakeEnabled = false,         -- Kept off for comfort/accessibility
    CameraShake = '',
    BaseCameraShake = 0.00,
    QualityCameraShakeBonus = 0.00
}

HHWeedWax.Debug = false
