# MedCore Claims Processing Platform (Sybase ASE Legacy)

## System Overview

MedCore is a healthcare claims processing platform whose legacy persistence layer runs on
**SAP Sybase ASE 15.7**. This repository contains the database DDL, stored procedures,
triggers, views, seed/reference data, and Python verification tooling used to validate
Sybase dialect compliance before migration to Microsoft SQL Server.

The schema models a full claims adjudication lifecycle: member enrollment, provider network
management, prior authorization, claim intake, line-level adjudication, payment batching,
EOB generation, and audit trails.

## Sybase ASE Version

- **Target platform:** SAP Sybase ASE 15.7
- **Batch separator:** `GO` on its own line between objects
- **Identity:** `IDENTITY` columns with `@@identity` (not `SCOPE_IDENTITY()`)
- **Large text:** `text` type (not `varchar(max)`)
- **SSN storage:** `varbinary(256)` for encrypted member SSN values

## File Organization

All SQL artifacts live under `medcore-sybase-legacy/` in numeric deployment order:

| File | Purpose | Object counts |
|------|---------|---------------|
| `01_schema.sql` | Table DDL, indexes, FK constraints | 16 domain tables + 2 lookup tables |
| `02_stored_procedures.sql` | Claims, payment, auth, admin workflows | 24 stored procedures |
| `03_triggers.sql` | Audit, validation, expiration triggers | 5 triggers |
| `04_views.sql` | Reporting and operational views | 5 views |
| `05_seed_data.sql` | Plans, providers, members, enrollments, fees, auths | Operational seed |
| `06_reference_data.sql` | Status/type lookups, ICD-10, CPT codes | Reference seed |
| `07_test_data.sql` | Claims, lines, payments, audit fixtures | Test data |

Supporting Python tools live under `scripts/`:

| Script | Purpose |
|--------|---------|
| `lint_sybase.py` | Scan for prohibited MSSQL keywords; verify ASE pattern coverage |
| `verify_objects.py` | Count tables, procedures, triggers, views |
| `verify_call_chains.py` | Validate orchestration EXEC call chains |
| `tests/test_lint_sybase.py` | Unit tests for lint script |

## Prerequisites

- Python 3.9+ (for verification scripts)
- `pytest` (optional, for unit tests)
- SAP Sybase ASE 15.7 instance with `isql` or `dbisql` for deployment

## Deployment Order

Apply scripts in this order against an empty MedCore database:

```bash
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/01_schema.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/02_stored_procedures.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/03_triggers.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/04_views.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/06_reference_data.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/05_seed_data.sql
isql -U sa -P password -S MEDCORE -i medcore-sybase-legacy/07_test_data.sql
```

Note: `06_reference_data.sql` must run before `05_seed_data.sql` and `07_test_data.sql`
because `claims` foreign-key to `ref_claim_status` and `ref_claim_type`.

## Verification (local, no database required)

```bash
python3 scripts/lint_sybase.py
python3 scripts/verify_objects.py
python3 scripts/verify_call_chains.py
pytest scripts/tests/test_lint_sybase.py -q
```

## Stored Procedure Catalog

| Procedure | Purpose |
|-----------|---------|
| `sp_submit_claim` | Intake with eligibility, duplicate, diagnosis, timely filing checks |
| `sp_adjudicate_claim` | Orchestrates allowed amount, auth, edits, COB |
| `sp_calculate_allowed_amount` | Fee schedule lookup with cursor over claim lines |
| `sp_check_duplicate_claim` | Duplicate detection by member/provider/date |
| `sp_validate_diagnosis_codes` | ICD-10 effective-date validation |
| `sp_process_payment_batch` | Batch payment insert, EOB, remittance |
| `sp_generate_remittance` | Batch total aggregation via cursor |
| `sp_submit_authorization` | Prior auth intake with eligibility check |
| `sp_check_authorization` | Units and effective-date validation |
| `sp_override_claim_decision` | Manual status override with audit |
| `sp_check_eligibility` | Member eligibility as-of service date |
| `sp_get_claim_status` | Claim status inquiry |
| `sp_update_fee_schedule` | Term-and-insert fee schedule maintenance |
| `sp_add_provider` | Provider onboarding |
| `sp_update_provider_network` | Network participation updates |
| `sp_recalculate_claim` | Re-adjudication wrapper |
| `sp_void_payment` | Payment void with audit |
| `sp_generate_eob` | EOB record creation |
| `sp_process_cob` | Coordination of benefits calculation |
| `sp_apply_medical_edits` | Procedure code validation edits |
| `sp_check_timely_filing` | Received vs service date window |
| `sp_manage_enrollment` | Add/terminate member eligibility |
| `sp_approve_authorization` | Approve pending authorization |
| `sp_deny_authorization` | Deny authorization with reason |

## Migration Notes

When porting to MSSQL, replace `@@identity`, `SET ROWCOUNT`, `text`, and `RAISERROR nnnnn`
patterns with their T-SQL equivalents. Use `lint_sybase.py` in CI to block MSSQL-only syntax
from entering the Sybase baseline.

## Related Documentation

- `data_dictionary.md` — column-level documentation for all 16 domain tables (WO-044)
