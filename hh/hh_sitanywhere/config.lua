Config = {}

-- Main behavior
Config.MaxSitDistance = 2.0
Config.RaycastDistance = 3.0
Config.UseClosestChairFallback = true

-- Keep this false for live servers.
-- True lets you sit on any object you aim at, useful for finding custom MLO chair hashes.
Config.AllowAnyObject = false

-- Show chair model hash/name info in F8 + on screen while testing.
Config.Debug = false

-- Sitting setup.
-- Chair props often have their origin at/near the floor, not the cushion.
-- Raise/lower the Z value if the ped is floating or sitting too low.
-- Good starting range: 0.42 to 0.58
Config.Scenario = 'PROP_HUMAN_SEAT_CHAIR_MP_PLAYER'
Config.SeatOffset = vector3(0.0, 0.0, 0.50)
Config.HeadingOffset = 180.0
Config.FreezeWhileSitting = true

-- Controls
Config.SitControl = 38      -- E
Config.StandControl = 73    -- X
Config.StandCommand = 'stand'
Config.DebugCommand = 'sitdebug'

-- Marker/prompt
Config.DrawPrompt = true
Config.PromptText = '[E] Sit'
Config.StandText = '[X] Stand'

-- Optional per-model corrections.
-- Add custom MLO props here if one chair needs a different offset/heading.
-- Example:
-- Config.ModelOverrides = {
--     ['my_custom_chair_model'] = {
--         seatOffset = vector3(0.0, -0.05, 0.55),
--         headingOffset = 180.0
--     }
-- }
Config.ModelOverrides = {}

-- Multi-seat models.
-- Benches use multiple seat slots, so two players can sit beside each other.
-- seatSpacing is left/right spacing between people.
-- localX uses the object's local left/right axis.
Config.MultiSeatModels = {
    -- Benches: 2 seats by default
    ['prop_bench_01a'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_01b'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_01c'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_02'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_03'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_04'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_05'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_06'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_07'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_08'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_09'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_10'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_bench_11'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_fib_3b_bench'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_ld_bench01'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_wait_bench_01'] = { seatCount = 2, seatSpacing = 0.80 },
    ['prop_waiting_seat_01'] = { seatCount = 2, seatSpacing = 0.80 },

    -- Optional sofa/couch examples. Comment these out if you only want benches multi-seat.
    ['prop_couch_lg_02'] = { seatCount = 3, seatSpacing = 0.70 },
    ['prop_couch_lg_05'] = { seatCount = 3, seatSpacing = 0.70 },
    ['prop_couch_lg_06'] = { seatCount = 3, seatSpacing = 0.70 },
    ['prop_couch_lg_07'] = { seatCount = 3, seatSpacing = 0.70 },
    ['prop_couch_lg_08'] = { seatCount = 3, seatSpacing = 0.70 },
    ['v_res_fh_sofa'] = { seatCount = 3, seatSpacing = 0.70 },
    ['v_res_mp_sofa'] = { seatCount = 3, seatSpacing = 0.70 },
    ['v_res_tt_sofa'] = { seatCount = 3, seatSpacing = 0.70 },
    ['v_res_tre_sofa'] = { seatCount = 3, seatSpacing = 0.70 },
}

-- Starter whitelist.
-- Add more model names here as you find them.
Config.ChairModels = {
    -- Basic chairs
    'prop_chair_01a',
    'prop_chair_01b',
    'prop_chair_02',
    'prop_chair_03',
    'prop_chair_04a',
    'prop_chair_04b',
    'prop_chair_05',
    'prop_chair_06',
    'prop_chair_07',
    'prop_chair_08',
    'prop_chair_09',
    'prop_chair_10',
    'prop_chateau_chair_01',
    'prop_clown_chair',
    'prop_cs_office_chair',
    'prop_direct_chair_01',
    'prop_direct_chair_02',
    'prop_gc_chair02',
    'prop_off_chair_01',
    'prop_off_chair_03',
    'prop_off_chair_04',
    'prop_old_deck_chair',
    'prop_old_wood_chair',
    'prop_rock_chair_01',
    'prop_skid_chair_01',
    'prop_sol_chair',
    'prop_wheelchair_01',
    'prop_wheelchair_01_s',
    'prop_yacht_seat_01',
    'prop_yacht_seat_02',
    'prop_yacht_seat_03',
    'p_armchair_01_s',
    'p_clb_officechair_s',
    'p_dinechair_01_s',
    'p_folding_chair_01_s',
    'p_ilev_p_easychair_s',
    'p_soloffchair_s',
    'p_yacht_chair_01_s',

    -- Dining/table chairs
    'prop_table_01_chr_a',
    'prop_table_01_chr_b',
    'prop_table_02_chr',
    'prop_table_03_chr',
    'prop_table_03b_chr',
    'prop_table_04_chr',
    'prop_table_05_chr',
    'prop_table_06_chr',
    'prop_table_07_chr',
    'prop_table_08_chr',
    'prop_ven_market_table1',
    'v_res_m_dinechair',
    'v_res_tre_chair',
    'v_res_tre_officechair',
    'v_res_tre_stool',
    'v_res_tre_stool_leather',
    'v_res_fa_chair01',
    'v_res_fh_barcchair',
    'v_res_fh_dineeamesa',
    'v_res_fh_dineeamesb',
    'v_res_fh_dineeamesc',
    'v_res_fh_easychair',
    'v_res_jarmchair',
    'v_res_j_dinechair',
    'v_res_mbchair',
    'v_res_m_armchair',
    'v_res_m_dinechair',
    'v_res_study_chair',

    -- Stools/bar seats
    'prop_bar_stool_01',
    'prop_bar_stool_02',
    'prop_bar_stool_03',
    'prop_bar_stool_04',
    'prop_barstool_01',
    'prop_stool_01',
    'prop_stool_02',
    'prop_stool_03',
    'prop_torture_ch_01',
    'v_ilev_leath_chr',
    'v_ilev_fh_dineeamesa',
    'v_ilev_fh_dineeamesb',
    'v_ilev_fh_dineeamesc',

    -- Benches
    'prop_bench_01a',
    'prop_bench_01b',
    'prop_bench_01c',
    'prop_bench_02',
    'prop_bench_03',
    'prop_bench_04',
    'prop_bench_05',
    'prop_bench_06',
    'prop_bench_07',
    'prop_bench_08',
    'prop_bench_09',
    'prop_bench_10',
    'prop_bench_11',
    'prop_fib_3b_bench',
    'prop_ld_bench01',
    'prop_wait_bench_01',
    'prop_waiting_seat_01',
    'hei_prop_heist_off_chair',
    'hei_prop_yah_seat_01',
    'hei_prop_yah_seat_02',
    'hei_prop_yah_seat_03',

    -- Couches/sofas
    'prop_couch_01',
    'prop_couch_03',
    'prop_couch_04',
    'prop_couch_lg_02',
    'prop_couch_lg_05',
    'prop_couch_lg_06',
    'prop_couch_lg_07',
    'prop_couch_lg_08',
    'prop_couch_sm1_07',
    'prop_couch_sm2_07',
    'prop_couch_sm_02',
    'prop_couch_sm_05',
    'prop_couch_sm_06',
    'v_res_fh_sofa',
    'v_res_mp_sofa',
    'v_res_tt_sofa',
    'v_res_tre_sofa',
    'v_tre_sofa_mess_a_s',
    'v_tre_sofa_mess_b_s',
    'v_tre_sofa_mess_c_s',
    'apa_mp_h_stn_sofa_daybed_01',
    'apa_mp_h_stn_sofa_daybed_02',
    'apa_mp_h_stn_sofacorn_01',
    'apa_mp_h_stn_sofacorn_05',
    'apa_mp_h_stn_sofacorn_06',
    'apa_mp_h_stn_sofacorn_07',
    'apa_mp_h_stn_sofacorn_08',
    'apa_mp_h_stn_sofacorn_09',
    'apa_mp_h_stn_sofacorn_10',
    'apa_mp_h_stn_sofa2seat_02',
    'apa_mp_h_stn_sofa2seat_03',
    'apa_mp_h_stn_sofa2seat_06',
    'apa_mp_h_stn_sofa3seat_01',
    'apa_mp_h_stn_sofa3seat_02',
    'apa_mp_h_stn_sofa3seat_06',
}
