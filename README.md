# OD Banking — Modular Edition

**Resource name:** `od_banking`  
**Compatibility provider:** `qb-banking`  
**Version:** `3.3.2`

A modular multi-framework banking resource based on the supplied `qb-banking` resource. It is installed and started as `od_banking`, while exposing the legacy `qb-banking` provider name for existing resources.

## Compatibility contract

The manifest declares a resource replacement:

```lua
provide 'qb-banking'
```

This lets `od_banking` satisfy resources that declare `dependency 'qb-banking'`. The server bridge also registers each public export under the legacy `qb-banking` export namespace, so existing calls continue to work:

```lua
exports['qb-banking']:AddMoney('police', 5000, 'Society income')
exports['qb-banking']:GetAccount('police')
exports['qb-banking']:GetJobAccountBalance('police')
exports['qb-banking']:SyncJobAccounts()
```

New integrations should use the actual resource name:

```lua
exports['od_banking']:AddMoney('police', 5000, 'Society income')
```

The existing callback/event namespace is intentionally unchanged (`qb-banking:server:*`, `qb-banking:client:*`) so scripts using the old callbacks continue to communicate with the new resource. The public exports include `CreatePlayerAccount`, `CreateJobAccount`, `CreateGangAccount`, `CreateBankStatement`, `AddMoney`, `AddGangMoney`, `RemoveMoney`, `RemoveGangMoney`, `GetAccount`, `GetGangAccount`, `GetAccountBalance`, `GetJobAccountBalance`, and `SyncJobAccounts`.

> Keep only one banking implementation active. Remove/rename the old `qb-banking` folder before starting `od_banking`; do not run both banking resources together.

## Installation / migration

1. Back up the old resource folder and database.
2. Rename or replace the resource folder with exactly `od_banking` (the folder containing this `fxmanifest.lua`).
3. Remove the old `qb-banking` resource folder so there are not two banking implementations.
4. In `server.cfg`, replace `ensure qb-banking` with `ensure od_banking`.
5. Ensure `oxmysql`, `ox_lib`, and the selected framework start before `od_banking`.
6. Start the resource once. Before loading any repository, OD Banking automatically creates any missing tables (`bank_accounts`, `bank_statements`, `bank_cards`, and `od_banking_schema_migrations`) and applies safe compatibility upgrades. Manual SQL execution is not required for normal installations.
7. Configure `Config.Framework` in `config.lua` (`auto`, `qbx`, `qb`, or `esx`), target, locale, and inventory item as needed.
8. If using card/ATM access, make sure `bank_card` exists in the active inventory.

### Qbox / qbx_core compatibility

OD Banking uses native `qbx_core` exports for its Qbox implementation and also obtains the **QBCore compatibility object from `exports['qb-core']:GetCoreObject()`** when available. It does not call `GetCoreObject` on `qbx_core`.

Keep the Qbox compatibility bridge enabled in `server.cfg`:

```cfg
setr qbx:enableBridge "true"
ensure qbx_core
ensure od_banking
```

This lets existing QBCore resources continue using `exports['qb-core']:GetCoreObject()`, QBCore callbacks and documented QBCore events on Qbox. Do not install a separate `qb-core` alongside `qbx_core`.

### PIN secret migration

For already-issued cards, keep the existing convar unchanged so stored PIN hashes remain valid:

```cfg
set qb-banking:cardPinSecret "YOUR_EXISTING_LONG_RANDOM_SECRET"
```

The resource still reads this legacy convar first. `od_banking:cardPinSecret` is supported as a fallback for new installations. Do not rotate either value after cards have been issued unless you intentionally migrate/reissue those cards.

## Supported integrations

- Frameworks: QB-Core, Qbox (`qbx_core` with QB compatibility bridge), and ESX.
- Dependencies: oxmysql and ox_lib.
- Inventory: ox_inventory, QB inventory APIs, or ESX inventory APIs. New cards store the card number in metadata and the PIN hash server-side.
- Target: qb-target, ox_target, and flow-target when it exposes the qb-target-compatible `AddCircleZone` API. With target disabled, ox_lib zones provide interaction without a permanent proximity polling thread.
- NUI: Vue 3 with isolated API, action, state, and formatting modules.

## Automatic job bank accounts

By default, the resource discovers registered jobs when it starts and creates a matching `job` account in `bank_accounts`. The account name matches the framework job name (for example, `police`). Existing balances are never reset.

- Qbox: `exports.qbx_core:GetJobs()`.
- QB-Core: `QBCore.Shared.Jobs` (with `GetShared('Jobs')` fallback).
- ESX Legacy: `ESX.GetJobs()` (with `ESX.Jobs` fallback).

Run `banking_syncjobs` from the server console to rescan. In-game, the command requires `qb-banking.syncjobs` or `group.admin` / `group.god` when enabled. Existing ACE identifiers are retained for compatibility. After registering jobs at runtime, call:

```lua
exports['od_banking']:SyncJobAccounts()
-- Existing scripts may continue to use exports['qb-banking']:SyncJobAccounts().
```

`GetJobAccountBalance(jobName)` ensures a registered job account exists before reading its balance. This is useful for integrations such as the OS bossmenu when jobs are added after `od_banking` starts; it returns an error instead of treating a missing or conflicting account as a zero balance.

A job whose name is already used by an account of another type is reported as a conflict and is not overwritten.

## Configuration

`Config.Framework` supports `auto`, `qbx`, `qb`, or `esx`. `Config.JobAccounts` controls automatic job-account synchronization. `Config.TargetResource` selects `qb-target`, `ox_target`, or `flow-target` when target mode is enabled.

## Architecture

Framework providers are separated by framework name. The selected provider is detected from `Config.Framework` and only its matching implementation is activated.

```text
bridge/
  framework/
    client/
      init.lua       Framework detection and client bootstrap
      qb.lua         QB-Core client provider
      qbx.lua        Qbox client provider
      esx.lua        ESX client provider
    server/
      init.lua       Framework detection and server bootstrap
      qb.lua         QB-Core server provider
      qbx.lua        Qbox server provider
      esx.lua        ESX server provider
  notifications/
    client/          qb.lua, qbx.lua, esx.lua
    server/          qb.lua, qbx.lua, esx.lua
  inventory/
    qb.lua           QB-Core native inventory fallback
    qbx.lua          Qbox native inventory fallback
    esx.lua          ESX native inventory fallback
    server.lua       Inventory facade; prefers ox_inventory when started
  callbacks/
    client.lua       Framework-independent NUI request transport
    server.lua       Framework-independent server callback dispatcher
  target/
    client.lua       Client-only target integration
server/database/     Automatic schema creation and safe upgrades
client/core/         Class-based bank and NUI controllers
server/core/         Runtime state and domain helpers
server/repositories/ SQL persistence adapters
server/services/     Dependency-injected account and transaction services
server/controllers/  Callback and export boundary
html/js/             NUI API client, actions and formatters
html/css/            Base, layout and component styles
```

To add a framework, create its provider file in `bridge/framework/client/` and/or `bridge/framework/server/`, then register the file in `fxmanifest.lua`. Framework-specific notification and inventory implementations belong in their corresponding module folders. Generic modules such as the internal callback transport do not need per-framework copies.

## Callback compatibility

These callback names are retained under `qb-banking:server:`: `openBank`, `openATM`, `verifyCardPin`, `withdraw`, `deposit`, `internalTransfer`, `externalTransfer`, `orderCard`, `openAccount`, `renameAccount`, `deleteAccount`, `addUser`, and `removeUser`.

The old ATM callback no longer sends valid PINs to clients. Use `verifyCardPin`; PIN checks remain server-side.

## Important notes

- ESX shared accounts use the regular `bank` account. Gang account behavior is not exposed by the ESX adapter unless an ESX gang integration is added.
- Qbox native integration and QBCore compatibility are separate: native operations use `qbx_core`; old QBCore scripts use the `qb-core` provider bridge.
- New card PINs are stored as SHA-256 digests salted with the card number and a server-only secret in `bank_cards`. The table is created automatically when the resource starts.
- Existing cards containing `cardPin` metadata are accepted temporarily for backward compatibility.
- PIN lockout is configurable and currently held in memory, so it resets after resource restart.
- The NUI visual layout remains based on the original Vue interface; its transport, actions and styles are modularized.
- Test on staging with the exact framework, inventory and target resources before replacing production banking.


## Automatic database setup

On every resource start, `server/database/schema_manager.lua` checks the active oxmysql database before loading account or statement repositories. It creates only missing tables, widens legacy `citizenid` columns when needed, and adds missing lookup indexes. The process is idempotent: rerunning it does not truncate tables, reset balances, or delete existing records. If duplicate account names prevent creation of the unique account index, the resource reports the conflict and leaves the original data untouched.

Database setup can be controlled in `config.lua`:

```lua
Config.Database = {
    AutoMigrate = true,
    IdentifierLength = 80,
    EnsureIndexes = true
}
```

`AutoMigrate` is enabled by default and is required for automatic first-run setup.
