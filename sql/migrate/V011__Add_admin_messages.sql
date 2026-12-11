CREATE TABLE IF NOT EXISTS `admin_messages` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `type` varchar(16) NOT NULL,
  `target_ckey` varchar(32) NOT NULL,
  `admin_ckey` varchar(32) DEFAULT NULL,
  `text` mediumtext NOT NULL,
  `timestamp` datetime DEFAULT NULL,
  `server_name` varchar(64) DEFAULT NULL,
  `deleted` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_target` (`target_ckey`,`type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
