CREATE TABLE IF NOT EXISTS hh_doj_cases (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_number VARCHAR(64) UNIQUE,
  case_type VARCHAR(32) NOT NULL,
  title VARCHAR(255) NOT NULL,
  details TEXT NULL,
  status VARCHAR(32) NOT NULL,
  filed_by_cid VARCHAR(64) NOT NULL,
  filed_by_name VARCHAR(128) NOT NULL,
  defendant_cid VARCHAR(64) NULL,
  defendant_name VARCHAR(128) NULL,
  created_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_warrant_requests (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_id INT NULL,
  request_type VARCHAR(32) NOT NULL,
  target_cid VARCHAR(64) NOT NULL,
  target_name VARCHAR(128) NOT NULL,
  reason TEXT NOT NULL,
  status VARCHAR(32) NOT NULL,
  requested_by_cid VARCHAR(64) NOT NULL,
  requested_by_name VARCHAR(128) NOT NULL,
  reviewed_by_cid VARCHAR(64) NULL,
  reviewed_by_name VARCHAR(128) NULL,
  review_notes TEXT NULL,
  expires_at DATETIME NULL,
  created_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_case_events (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_id INT NOT NULL,
  event_type VARCHAR(64) NOT NULL,
  event_data TEXT NULL,
  actor_cid VARCHAR(64) NOT NULL,
  actor_name VARCHAR(128) NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_plea_deals (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_id INT NOT NULL,
  status VARCHAR(32) NOT NULL,
  offer_summary VARCHAR(255) NOT NULL,
  terms_text TEXT NULL,
  offered_to_cid VARCHAR(64) NULL,
  offered_to_name VARCHAR(128) NULL,
  offered_by_cid VARCHAR(64) NOT NULL,
  offered_by_name VARCHAR(128) NOT NULL,
  reviewed_by_cid VARCHAR(64) NULL,
  reviewed_by_name VARCHAR(128) NULL,
  review_notes TEXT NULL,
  expires_at DATETIME NULL,
  created_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_warrants (
  id INT AUTO_INCREMENT PRIMARY KEY,
  request_id INT NULL,
  case_id INT NULL,
  warrant_type VARCHAR(32) NOT NULL,
  target_cid VARCHAR(64) NOT NULL,
  target_name VARCHAR(128) NOT NULL,
  reason TEXT NOT NULL,
  status VARCHAR(32) NOT NULL,
  issued_by_cid VARCHAR(64) NOT NULL,
  issued_by_name VARCHAR(128) NOT NULL,
  served_by_cid VARCHAR(64) NULL,
  served_by_name VARCHAR(128) NULL,
  issued_at DATETIME NOT NULL,
  expires_at DATETIME NULL,
  served_at DATETIME NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_hearings (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_id INT NOT NULL,
  hearing_type VARCHAR(32) NOT NULL,
  courtroom VARCHAR(64) NOT NULL,
  scheduled_for DATETIME NOT NULL,
  status VARCHAR(32) NOT NULL,
  created_by_cid VARCHAR(64) NOT NULL,
  created_by_name VARCHAR(128) NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_evidence (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evidence_uid VARCHAR(64) UNIQUE,
  case_id INT NULL,
  item_name VARCHAR(128) NOT NULL,
  details TEXT NULL,
  holder VARCHAR(128) NOT NULL,
  created_by_cid VARCHAR(64) NOT NULL,
  created_by_name VARCHAR(128) NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_evidence_chain (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evidence_uid VARCHAR(64) NOT NULL,
  action VARCHAR(32) NOT NULL,
  from_holder VARCHAR(128) NULL,
  to_holder VARCHAR(128) NULL,
  actor_cid VARCHAR(64) NOT NULL,
  actor_name VARCHAR(128) NOT NULL,
  notes TEXT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_inmates (
  id INT AUTO_INCREMENT PRIMARY KEY,
  citizenid VARCHAR(64) UNIQUE,
  name VARCHAR(128) NOT NULL,
  sentence_minutes INT NOT NULL,
  reason TEXT NULL,
  status VARCHAR(32) NOT NULL,
  parole_eligible_at DATETIME NULL,
  release_at DATETIME NULL,
  intake_by_cid VARCHAR(64) NOT NULL,
  intake_by_name VARCHAR(128) NOT NULL,
  updated_at DATETIME NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_probation (
  id INT AUTO_INCREMENT PRIMARY KEY,
  citizenid VARCHAR(64) NOT NULL,
  name VARCHAR(128) NOT NULL,
  case_id INT NULL,
  status VARCHAR(32) NOT NULL,
  violation_count INT NOT NULL DEFAULT 0,
  conditions_text TEXT NULL,
  notes TEXT NULL,
  officer_cid VARCHAR(64) NOT NULL,
  officer_name VARCHAR(128) NOT NULL,
  start_at DATETIME NOT NULL,
  end_at DATETIME NOT NULL,
  updated_at DATETIME NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_civil (
  id INT AUTO_INCREMENT PRIMARY KEY,
  plaintiff_cid VARCHAR(64) NOT NULL,
  plaintiff_name VARCHAR(128) NOT NULL,
  defendant_cid VARCHAR(64) NULL,
  defendant_name VARCHAR(128) NOT NULL,
  filing_type VARCHAR(64) NOT NULL,
  summary TEXT NOT NULL,
  status VARCHAR(32) NOT NULL,
  resolution TEXT NULL,
  updated_at DATETIME NOT NULL,
  created_at DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hh_doj_assets (
  id INT AUTO_INCREMENT PRIMARY KEY,
  case_id INT NULL,
  citizenid VARCHAR(64) NULL,
  owner_name VARCHAR(128) NOT NULL,
  asset_type VARCHAR(64) NOT NULL,
  asset_identifier VARCHAR(128) NOT NULL,
  reason TEXT NOT NULL,
  status VARCHAR(32) NOT NULL,
  seized_by_cid VARCHAR(64) NOT NULL,
  seized_by_name VARCHAR(128) NOT NULL,
  seized_at DATETIME NOT NULL,
  released_at DATETIME NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
