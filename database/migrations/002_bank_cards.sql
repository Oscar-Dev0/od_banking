-- Required by the modular bank-card PIN storage. Safe to run more than once.
CREATE TABLE IF NOT EXISTS `bank_cards` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `citizenid` varchar(80) NOT NULL,
  `card_number` varchar(32) NOT NULL,
  `pin_hash` char(64) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `card_number` (`card_number`),
  KEY `citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
