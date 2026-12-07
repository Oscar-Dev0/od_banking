-- Allows full ESX/license-style identifiers; safe to re-run.
ALTER TABLE `bank_accounts` MODIFY COLUMN `citizenid` varchar(80) DEFAULT NULL;
ALTER TABLE `bank_statements` MODIFY COLUMN `citizenid` varchar(80) DEFAULT NULL;
