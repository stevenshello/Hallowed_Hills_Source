CREATE TABLE IF NOT EXISTS `hh_auto_parts_profiles` (
    `citizenid` varchar(64) NOT NULL,
    `xp` int(11) NOT NULL DEFAULT 0,
    `level` int(11) NOT NULL DEFAULT 1,
    `selected_vehicle` varchar(32) NOT NULL DEFAULT 'burrito3',
    `drivers` int(11) NOT NULL DEFAULT 0,
    `total_runs` int(11) NOT NULL DEFAULT 0,
    `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
    `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
    PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
