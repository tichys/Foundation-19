CREATE TABLE IF NOT EXISTS `stickyban` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `ckey` varchar(32) DEFAULT NULL,
  `ip` varchar(45) DEFAULT NULL,
  `cid` varchar(64) DEFAULT NULL,
  `reason` varchar(255) NOT NULL,
  `admin_ckey` varchar(32) DEFAULT NULL,
  `timestamp` datetime DEFAULT NULL,
  `active` tinyint(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`id`),
  KEY `idx_ckey` (`ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
