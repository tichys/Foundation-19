CREATE TABLE IF NOT EXISTS `known_alts` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `ckey` varchar(32) NOT NULL,
  `alt_ckey` varchar(32) NOT NULL,
  `first_seen` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `idx_ckey_alt` (`ckey`,`alt_ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
