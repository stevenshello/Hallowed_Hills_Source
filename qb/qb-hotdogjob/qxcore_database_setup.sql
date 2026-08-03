-- SQL Script to create missing database tables for QB-Core + ox_inventory
-- Run this in your MySQL database before starting the server

-- Create licenses table
CREATE TABLE IF NOT EXISTS `licenses` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `type` varchar(255) NOT NULL,
  `label` varchar(255) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

-- Insert standard QB-Core licenses
INSERT IGNORE INTO `licenses` (`type`, `label`) VALUES
('weapon', 'Weapon License'),
('driver', 'Driver License'),
('business', 'Business License'),
('driver_weapon', 'Driver and Weapon License');

-- Create owned_vehicles table
CREATE TABLE IF NOT EXISTS `owned_vehicles` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `plate` varchar(12) NOT NULL,
  `vehicle` longtext DEFAULT NULL,
  `hash` varchar(50) DEFAULT NULL,
  `owner` varchar(46) NOT NULL,
  `citizenid` varchar(50) NOT NULL DEFAULT '',
  `stored` int(11) NOT NULL DEFAULT 0,
  `mods` longtext DEFAULT NULL,
  `state` int(11) NOT NULL DEFAULT 0,
  `payment` int(11) DEFAULT 0,
  `balance` int(11) DEFAULT 0,
  `modelname` varchar(50) DEFAULT NULL,
  `firm` varchar(130) DEFAULT NULL,
  `depotprice` int(11) DEFAULT NULL,
  `garage` varchar(50) DEFAULT NULL,
  `damage` longtext DEFAULT NULL,
  `job` varchar(50) DEFAULT NULL,
  `personaldata` longtext DEFAULT NULL,
  `fuel` int(11) DEFAULT 0,
  `body` int(11) DEFAULT 0,
  `engine` int(11) DEFAULT 0,
  `drivingdistance` bigint(20) NOT NULL DEFAULT 0,
  `lastparking` varchar(50) DEFAULT NULL,
  `seized` int(11) NOT NULL DEFAULT 0,
  PRIMARY KEY (`plate`),
  KEY `id` (`id`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create inventory table (ox_inventory specific)
CREATE TABLE IF NOT EXISTS `inventory` (
  `owner` varchar(46) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `data` longtext DEFAULT NULL,
  `lastupdated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  UNIQUE KEY `owner_name` (`owner`,`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create stashitems table (ox_inventory specific)
CREATE TABLE IF NOT EXISTS `stashitems` (
  `owner` varchar(60) DEFAULT NULL,
  `stash` varchar(100) NOT NULL,
  `items` longtext DEFAULT NULL,
  `lastupdated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  UNIQUE KEY `owner_stash` (`owner`,`stash`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
