# HH Credit System (QBCore)

## Install
1. Import SQL: `sql/credit_schema.sql`.
2. Add resource to server config:
   - `ensure HH_credit_live`
3. Set jobs in `config.lua`:
   - `Config.CreditOfficeJob`
   - `Config.RepoJob`
4. Restart resource/server.

## Player Commands
- `/credit` -> open credit dashboard

## Staff Commands
- `/creditoffice` -> pending applications + repo cases
- `/repocases` -> open repo cases
- `/credittick` -> run manual delinquency pass (credit office job or console)

## Exports For Other Scripts
- `exports['HH_credit_live']:ChargeToCredit(citizenid, amount, description, metadata)`
- `exports['HH_credit_live']:CreateLoan(payload)`
  - payload keys: `citizenid`, `amount`, `termWeeks`, `itemType`, `itemRef`, `issuerCitizenId`, `disburseMoney`
- `exports['HH_credit_live']:GetCreditScore(citizenid)`
- `exports['HH_credit_live']:GetCreditProfile(citizenid)`

## Example Integration (Charge purchase to credit)
```lua
local ok, result = exports['HH_credit_live']:ChargeToCredit(citizenid, 450, 'Gas station purchase', {
    store = 'Gas Station',
    item = 'fuel'
})

if ok then
    -- complete purchase
else
    -- deny purchase, result contains reason
end
```
