CREATE TABLE IF NOT EXISTS hd_trucker_profiles (
  citizenid VARCHAR(50) PRIMARY KEY,
  level INT NOT NULL DEFAULT 1,
  xp INT NOT NULL DEFAULT 0,
  reputation INT NOT NULL DEFAULT 0,
  total_deliveries INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS hd_trucker_history (
  id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  citizenid VARCHAR(50) NOT NULL,
  tier VARCHAR(32) NOT NULL,
  distance_m INT NOT NULL,
  payout INT NOT NULL,
  vehicle_damage INT NOT NULL,
  xp_gain INT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS hd_trucker_drivers (
  id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  citizenid VARCHAR(50) NOT NULL,
  driver_key VARCHAR(50) NOT NULL,
  driver_name VARCHAR(64) NOT NULL,
  active TINYINT(1) NOT NULL DEFAULT 1,
  last_payout INT NOT NULL DEFAULT 0,
  total_earned INT NOT NULL DEFAULT 0,
  hired_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_trucker_driver (citizenid, driver_key),
  INDEX idx_trucker_drivers_citizenid (citizenid)
);
