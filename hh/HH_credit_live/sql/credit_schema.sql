CREATE TABLE IF NOT EXISTS `credit_profiles` (
  `citizenid` varchar(64) NOT NULL,
  `score` int NOT NULL DEFAULT 580,
  `used_limit` int NOT NULL DEFAULT 0,
  `total_credit_paid` bigint NOT NULL DEFAULT 0,
  `ontime_payments` int NOT NULL DEFAULT 0,
  `missed_payments` int NOT NULL DEFAULT 0,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `credit_cards` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(64) NOT NULL,
  `card_label` varchar(64) NOT NULL DEFAULT 'Standard Credit Card',
  `card_limit` int NOT NULL DEFAULT 10000,
  `current_balance` int NOT NULL DEFAULT 0,
  `apr` decimal(8,4) NOT NULL DEFAULT 0.2400,
  `next_due_at` datetime NOT NULL,
  `status` varchar(24) NOT NULL DEFAULT 'active',
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_credit_cards_citizenid` (`citizenid`),
  KEY `idx_credit_cards_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `credit_loans` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(64) NOT NULL,
  `item_type` varchar(32) NOT NULL DEFAULT 'other',
  `item_ref` varchar(128) NOT NULL DEFAULT 'unknown',
  `principal` int NOT NULL,
  `interest_rate` decimal(8,4) NOT NULL,
  `total_with_interest` int NOT NULL,
  `installment_amount` int NOT NULL,
  `term_weeks` int NOT NULL,
  `payments_made` int NOT NULL DEFAULT 0,
  `missed_payments` int NOT NULL DEFAULT 0,
  `balance_due` int NOT NULL,
  `next_due_at` datetime NOT NULL,
  `last_missed_at` datetime DEFAULT NULL,
  `status` varchar(24) NOT NULL DEFAULT 'active',
  `issuer_citizenid` varchar(64) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_credit_loans_citizenid` (`citizenid`),
  KEY `idx_credit_loans_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `credit_applications` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(64) NOT NULL,
  `application_type` varchar(24) NOT NULL,
  `requested_amount` int NOT NULL DEFAULT 0,
  `status` varchar(24) NOT NULL DEFAULT 'pending',
  `officer_citizenid` varchar(64) DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `metadata` longtext DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_credit_applications_status` (`status`),
  KEY `idx_credit_applications_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `credit_transactions` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(64) NOT NULL,
  `account_type` varchar(24) NOT NULL,
  `account_id` int DEFAULT NULL,
  `tx_type` varchar(32) NOT NULL,
  `amount` int NOT NULL DEFAULT 0,
  `description` varchar(255) DEFAULT NULL,
  `metadata` longtext DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_credit_transactions_citizenid` (`citizenid`),
  KEY `idx_credit_transactions_account` (`account_type`,`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `repo_cases` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(64) NOT NULL,
  `loan_id` int unsigned DEFAULT NULL,
  `item_type` varchar(32) NOT NULL DEFAULT 'other',
  `item_ref` varchar(128) NOT NULL DEFAULT 'unknown',
  `amount_due` int NOT NULL DEFAULT 0,
  `reason` varchar(255) DEFAULT NULL,
  `status` varchar(24) NOT NULL DEFAULT 'open',
  `assigned_to_citizenid` varchar(64) DEFAULT NULL,
  `notes` text DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_repo_cases_status` (`status`),
  KEY `idx_repo_cases_loan_id` (`loan_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
