# hh_dojdoc_suite

Standalone DOJ/DOC backend module for QBCore.

## What this resource adds
- Case management (`hh_doj_cases`)
- Judge-approved warrant workflow (`hh_doj_warrant_requests` -> `hh_doj_warrants`)
- Court hearing scheduling (`hh_doj_hearings`)
- Evidence registry + chain of custody (`hh_doj_evidence`, `hh_doj_evidence_chain`)
- Plea deals / bargaining workflow (`hh_doj_plea_deals`)
- DOC inmate intake/release (`hh_doj_inmates`)
- Probation tracking + violation workflow (`hh_doj_probation`)
- Civil filings (`hh_doj_civil`)
- Asset seizure/release (`hh_doj_assets`)

## Install
1. Put resource in `[hd]/hh_dojdoc_suite`.
2. Ensure dependencies are running: `qb-core`, `oxmysql`.
3. Add `ensure hh_dojdoc_suite` to your server config.
4. Optional: run `sql/install.sql` manually. The resource also auto-creates tables on startup.

## Role access
Edit `config.lua` -> `Config.RoleAccess` to match your server job names and grade minimums.

## Core callbacks
- `hh-dojdoc:server:getDashboard`
- `hh-dojdoc:server:listCases`
- `hh-dojdoc:server:getCaseDetail`
- `hh-dojdoc:server:createCase`
- `hh-dojdoc:server:updateCaseStatus`
- `hh-dojdoc:server:addCaseEvent`
- `hh-dojdoc:server:requestWarrant`
- `hh-dojdoc:server:reviewWarrantRequest`
- `hh-dojdoc:server:serveWarrant`
- `hh-dojdoc:server:submitEvidence`
- `hh-dojdoc:server:transferEvidence`
- `hh-dojdoc:server:scheduleHearing`
- `hh-dojdoc:server:intakeInmate`
- `hh-dojdoc:server:releaseInmate`
- `hh-dojdoc:server:createProbation`
- `hh-dojdoc:server:addProbationViolation`
- `hh-dojdoc:server:createCivil`
- `hh-dojdoc:server:createPleaDeal`
- `hh-dojdoc:server:updatePleaDealStatus`
- `hh-dojdoc:server:seizeAsset`
- `hh-dojdoc:server:releaseAsset`

## Exports
- `exports['hh_dojdoc_suite']:GetActiveWarrantsForCitizen(citizenid)`
- `exports['hh_dojdoc_suite']:GetCaseByNumber(caseNumber)`
- `exports['hh_dojdoc_suite']:CreateEvidenceRecord(payload, createdByCid, createdByName)`

## Quick client commands
- `/dojpanel` shows summary counts
- `/dojcases [search]` shows top matching case
