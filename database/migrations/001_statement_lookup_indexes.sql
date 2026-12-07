-- Optional performance indexes. Check existing indexes before applying on an established database.
ALTER TABLE bank_statements ADD INDEX idx_bank_statements_citizenid_date (citizenid, date);
ALTER TABLE bank_statements ADD INDEX idx_bank_statements_account_date (account_name, date);
