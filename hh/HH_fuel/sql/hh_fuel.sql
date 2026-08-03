CREATE TABLE IF NOT EXISTS `hh_fuel_stations` (
  `station_id` varchar(50) NOT NULL,
  `label` varchar(100) NOT NULL,
  `owner_citizenid` varchar(64) DEFAULT NULL,
  `owner_name` varchar(100) DEFAULT NULL,
  `purchase_price` decimal(12,2) NOT NULL DEFAULT 250000.00,
  `business_balance` decimal(12,2) NOT NULL DEFAULT 0.00,
  `total_revenue` decimal(12,2) NOT NULL DEFAULT 0.00,
  `stock_regular` decimal(12,2) NOT NULL DEFAULT 0.00,
  `stock_plus` decimal(12,2) NOT NULL DEFAULT 0.00,
  `stock_premium` decimal(12,2) NOT NULL DEFAULT 0.00,
  `stock_diesel` decimal(12,2) NOT NULL DEFAULT 0.00,
  `stock_electric` decimal(12,2) NOT NULL DEFAULT 0.00,
  `price_regular` decimal(8,2) NOT NULL DEFAULT 1.55,
  `price_plus` decimal(8,2) NOT NULL DEFAULT 1.69,
  `price_premium` decimal(8,2) NOT NULL DEFAULT 1.98,
  `price_diesel` decimal(8,2) NOT NULL DEFAULT 1.49,
  `price_electric` decimal(8,2) NOT NULL DEFAULT 0.85,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`station_id`)
);

CREATE TABLE IF NOT EXISTS `hh_fuel_transactions` (
  `id` int NOT NULL AUTO_INCREMENT,
  `station_id` varchar(50) NOT NULL,
  `citizenid` varchar(64) DEFAULT NULL,
  `transaction_type` varchar(32) NOT NULL,
  `fuel_type` varchar(24) DEFAULT NULL,
  `litres` decimal(12,2) NOT NULL DEFAULT 0.00,
  `amount` decimal(12,2) NOT NULL DEFAULT 0.00,
  `description` varchar(255) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`), KEY `idx_hh_fuel_transaction_station` (`station_id`)
);

CREATE TABLE IF NOT EXISTS `hh_fuel_deliveries` (
  `id` int NOT NULL AUTO_INCREMENT,
  `station_id` varchar(50) NOT NULL,
  `citizenid` varchar(64) NOT NULL,
  `fuel_type` varchar(24) NOT NULL,
  `litres` decimal(12,2) NOT NULL,
  `wholesale_total` decimal(12,2) NOT NULL,
  `payment_source` varchar(20) NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'ordered',
  `ordered_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `loaded_at` timestamp NULL DEFAULT NULL,
  `completed_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`), KEY `idx_hh_fuel_delivery_station` (`station_id`), KEY `idx_hh_fuel_delivery_citizen` (`citizenid`)
);

CREATE TABLE IF NOT EXISTS `hh_vehicle_fuel_types` (
  `plate` varchar(16) NOT NULL,
  `fuel_type` varchar(24) NOT NULL,
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`plate`)
);
