# Changelog

## 3.3.2

- Added a Qbox-style compatibility export bridge for the `qb-banking` namespace alongside native `od_banking` exports.
- Clarified the distinction between manifest `provide` and runtime export registration.

## 3.3.1

- Split framework integration into named QB-Core, Qbox and ESX providers (`qb.lua`, `qbx.lua`, `esx.lua`) for client and server.
- Split notification providers by framework on both client and server.
- Split native inventory fallbacks by framework and keep `ox_inventory` as the preferred backend when running.
- Renamed framework-independent callback transport files to `bridge/callbacks/client.lua` and `server.lua`.
- Moved the target integration to `bridge/target/client.lua`; target resources remain independent from framework selection.
- Added framework bootstrap/selection files and updated the resource manifest and architecture documentation.

## 3.3.0
- Added automatic database schema setup before any repository reads.
- Creates `bank_accounts`, `bank_statements`, `bank_cards`, and schema migration tracking tables when missing.
- Safely upgrades legacy identifier columns to `varchar(80)` and creates missing lookup indexes.
- Existing rows and balances are preserved; conflicting duplicate account names are reported and never deleted.
- Reorganized bridge adapters into per-module files with client/server split for shared modules.
- Added dedicated framework, callbacks, notifications, inventory, and target bridge modules.
- Updated resource version and schema reference SQL.


## 3.2.0 - OD Banking rename and compatibility providers

- Renamed the actual FiveM resource to `od_banking`.
- Added `provide 'qb-banking'` so existing resource dependencies and legacy exports can resolve to OD Banking.
- Preserved the public qb-banking export names and the `qb-banking:server:*` / `qb-banking:client:*` callback and event namespaces.
- Updated NUI transport fallback and callback URLs to `od_banking`; NUI resolves the actual parent resource name at runtime.
- Qbox bridge now attempts `exports['qb-core']:GetCoreObject()` directly instead of relying on `GetResourceState('qb-core')`, while native operations remain on `qbx_core`.
- Added a warning when Qbox native integration works but the QBCore compatibility bridge is unavailable.
- Preserved the legacy `qb-banking:cardPinSecret` convar lookup to avoid invalidating existing card PIN hashes.

## 3.1.0 — Automatic framework job accounts

- Added framework job-registry discovery for Qbox, QB-Core, and ESX Legacy.
- Added an idempotent synchronizer that creates missing `job` bank accounts without resetting existing balances.
- Added configurable excluded jobs, unemployed handling, initial balances, startup synchronization, and an ACE-protected sync command.
- Added the `SyncJobAccounts` server export for resources that register jobs at runtime.
- Added conflict reporting when a framework job name is already used by a non-job bank account.

## 3.0.0 — Modular architecture

- Split framework integration, client controllers, server repositories, services, and controller registration.
- Added framework bridge detection for QB-Core, Qbox, and ESX.
- Added inventory adapters for ox_inventory, QB inventory APIs, and ESX inventory APIs.
- Replaced the PolyZone dependency and client-side distance polling loop with target adapters or event-driven ox_lib zones.
- Added a framework-independent callback transport for NUI requests.
- Modularized NUI request transport and formatting utilities.
- Added positive integer amount validation, transaction bounds, shared-account permission checks, and optional daily withdrawal limits.
- Moved ATM PIN verification server-side and added configurable temporary lockouts for repeated invalid attempts.
- Added server-side hashed PIN storage for new bank cards and a migration for the `bank_cards` table; legacy card metadata is temporarily supported.
- Preserved existing banking callback names and public exports.
- Removed nonexistent AntiDump manifest paths and the hard dependency on QB locale files.


## 3.3.1

- Split framework integration into named QB-Core, Qbox and ESX providers (`qb.lua`, `qbx.lua`, `esx.lua`) for client and server.
- Split notification providers by framework on both client and server.
- Split native inventory fallbacks by framework and keep `ox_inventory` as the preferred backend when running.
- Renamed framework-independent callback transport files to `bridge/callbacks/client.lua` and `server.lua`.
- Moved the target integration to `bridge/target/client.lua`; target resources remain independent from framework selection.
- Added framework bootstrap/selection files and updated the resource manifest and architecture documentation.
