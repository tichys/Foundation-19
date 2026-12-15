-- Persistence tables for systems that previously wrote JSON files under data/.
-- Applied once on a live DB (or created by sql/schema.sql on a fresh install).

CREATE TABLE IF NOT EXISTS `erro_engagement` (
  `ckey` varchar(32) NOT NULL,
  `first_login` bigint NOT NULL DEFAULT 0,
  `last_login` bigint NOT NULL DEFAULT 0,
  `current_streak` int NOT NULL DEFAULT 0,
  `longest_streak` int NOT NULL DEFAULT 0,
  `total_playtime` bigint NOT NULL DEFAULT 0,
  `total_xp` bigint NOT NULL DEFAULT 0,
  `prestige_level` int NOT NULL DEFAULT 0,
  `unlocked_titles` mediumtext,
  `current_title` varchar(96) DEFAULT NULL,
  `round_awards` mediumtext,
  PRIMARY KEY (`ckey`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

CREATE TABLE IF NOT EXISTS `erro_scp_instances` (
  `designation` varchar(64) NOT NULL,
  `containment_status` varchar(32) NOT NULL DEFAULT 'contained',
  `containment_health` int NOT NULL DEFAULT 100,
  `containment_class` varchar(32) NOT NULL DEFAULT 'safe',
  `times_breached_total` int NOT NULL DEFAULT 0,
  `total_recontained` int NOT NULL DEFAULT 0,
  `last_breach` bigint NOT NULL DEFAULT 0,
  `breach_history` mediumtext,
  `interaction_history` mediumtext,
  `containment_protocols` mediumtext,
  PRIMARY KEY (`designation`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

CREATE TABLE IF NOT EXISTS `erro_scp_persistence_meta` (
  `id` int NOT NULL DEFAULT 1,
  `global_containment_stability` int NOT NULL DEFAULT 100,
  `active_breaches` int NOT NULL DEFAULT 0,
  `enabled_scps` mediumtext,
  `disabled_scps` mediumtext,
  `global_scp_management_mode` varchar(32) NOT NULL DEFAULT 'standard',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

CREATE TABLE IF NOT EXISTS `erro_filing_archive` (
  `id` int NOT NULL AUTO_INCREMENT,
  `cabinet_tag` varchar(255) NOT NULL,
  `sort_order` int NOT NULL DEFAULT 0,
  `kind` varchar(16) NOT NULL,
  `item_type` varchar(255) NOT NULL,
  `item_name` text,
  `paper_raw` mediumtext,
  `stamped` mediumtext,
  `stamps_text` mediumtext,
  `language` varchar(64) DEFAULT NULL,
  `author_ckey` varchar(32) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `cabinet_tag` (`cabinet_tag`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

CREATE TABLE IF NOT EXISTS `erro_scp_research` (
  `id` int NOT NULL DEFAULT 1,
  `site_research_points` int NOT NULL DEFAULT 0,
  `total_points_earned` int NOT NULL DEFAULT 0,
  `safety_violations` int NOT NULL DEFAULT 0,
  `achievements_total` int NOT NULL DEFAULT 0,
  `tech_tree` mediumtext,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1;

CREATE TABLE IF NOT EXISTS `erro_foundation_chronicle` (
  `id` int NOT NULL AUTO_INCREMENT,
  `entry_time` varchar(32) NOT NULL,
  `world_time` bigint NOT NULL DEFAULT 0,
  `mode` varchar(64) NOT NULL,
  `sections` mediumtext,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

