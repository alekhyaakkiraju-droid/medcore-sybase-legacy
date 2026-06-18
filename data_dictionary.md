# MedCore Data Dictionary (WO-044)

Column definitions for the 16 domain tables in the MedCore Claims Processing schema.
Platform: SAP Sybase ASE 15.7. Lookup tables `ref_claim_status` and `ref_claim_type` are
documented inline under **claims**.

---

## plans

Health insurance plan master.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| plan_id | int IDENTITY | NO | Surrogate primary key |
| plan_code | varchar(20) | NO | Unique business plan identifier |
| plan_name | varchar(100) | NO | Display name |
| plan_type | char(1) | NO | M=HMO, P=PPO, E=EPO |
| effective_date | datetime | NO | Plan effective start |
| term_date | datetime | YES | Plan termination date |
| copay_amount | decimal(8,2) | YES | Default office copay |
| deductible_amount | decimal(10,2) | YES | Annual deductible |
| max_out_of_pocket | decimal(10,2) | YES | Annual OOP maximum |
| notes | text | YES | Free-form plan notes |
| created_date | datetime | NO | Row creation timestamp |

**Keys:** PK `plan_id`, UQ `plan_code`

---

## members

Enrolled member demographics and plan assignment.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| member_id | int IDENTITY | NO | Surrogate primary key |
| member_number | varchar(20) | NO | Unique member identifier |
| ssn | varbinary(256) | YES | Encrypted SSN storage |
| last_name | varchar(50) | NO | Member surname |
| first_name | varchar(50) | NO | Member given name |
| middle_initial | char(1) | YES | Middle initial |
| date_of_birth | datetime | NO | Date of birth |
| gender | char(1) | YES | M/F/U |
| address_line1 | varchar(60) | YES | Street address |
| address_line2 | varchar(60) | YES | Address line 2 |
| city | varchar(30) | YES | City |
| state_code | char(2) | YES | US state |
| zip_code | varchar(10) | YES | Postal code |
| phone | varchar(15) | YES | Contact phone |
| plan_id | int | YES | FK to plans |
| enroll_date | datetime | NO | Initial enrollment date |
| term_date | datetime | YES | Membership termination |
| member_status | char(1) | NO | A=Active, T=Terminated |

**Keys:** PK `member_id`, UQ `member_number`, FK `plan_id` → plans

---

## member_eligibility

Coverage period history per member/plan.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| eligibility_id | int IDENTITY | NO | Surrogate primary key |
| member_id | int | NO | FK to members |
| plan_id | int | NO | FK to plans |
| coverage_type | char(1) | NO | M=Medical, D=Dental, V=Vision |
| effective_date | datetime | NO | Coverage start |
| term_date | datetime | YES | Coverage end |
| relationship_code | char(2) | YES | Subscriber/dependent code |
| group_number | varchar(20) | YES | Employer group number |
| eligibility_status | char(1) | NO | A=Active, T=Terminated |
| created_date | datetime | NO | Row creation timestamp |

**Keys:** PK `eligibility_id`, FK `member_id`, FK `plan_id`

---

## providers

Healthcare provider master.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| provider_id | int IDENTITY | NO | Surrogate primary key |
| npi | varchar(10) | NO | National Provider Identifier |
| tax_id | varchar(15) | YES | Tax ID / TIN |
| provider_name | varchar(100) | NO | Legal or practice name |
| provider_type | char(1) | NO | P=Professional, F=Facility |
| specialty_code | varchar(10) | YES | Specialty taxonomy code |
| address_line1 | varchar(60) | YES | Street address |
| city | varchar(30) | YES | City |
| state_code | char(2) | YES | US state |
| zip_code | varchar(10) | YES | Postal code |
| phone | varchar(15) | YES | Contact phone |
| provider_status | char(1) | NO | A=Active, I=Inactive |
| effective_date | datetime | NO | Provider effective date |
| term_date | datetime | YES | Provider termination |
| notes | text | YES | Free-form notes |

**Keys:** PK `provider_id`, UQ `npi`

---

## provider_networks

Provider participation by plan and tier.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| network_id | int IDENTITY | NO | Surrogate primary key |
| provider_id | int | NO | FK to providers |
| plan_id | int | NO | FK to plans |
| network_tier | char(1) | NO | P=Primary, S=Secondary |
| par_status | char(1) | NO | Y=Participating, N=Non-par |
| effective_date | datetime | NO | Network effective date |
| term_date | datetime | YES | Network termination |
| contract_rate_pct | decimal(5,2) | YES | Contract percentage |

**Keys:** PK `network_id`, FK `provider_id`, FK `plan_id`

---

## diagnosis_codes

ICD-10 diagnosis reference.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| diag_code | varchar(10) | NO | ICD-10 code (PK) |
| description | varchar(255) | NO | Code description |
| code_type | char(1) | NO | I=ICD-10 |
| effective_date | datetime | NO | Code effective date |
| term_date | datetime | YES | Code termination |
| is_valid_primary | char(1) | NO | Y/N primary diagnosis flag |

**Keys:** PK `diag_code`

---

## procedure_codes

CPT/HCPCS procedure reference.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| proc_code | varchar(10) | NO | Procedure code (PK) |
| description | varchar(255) | NO | Code description |
| proc_type | char(1) | NO | P=Procedure |
| default_units | int | YES | Default unit count |
| requires_auth | char(1) | NO | Y/N prior auth required |
| effective_date | datetime | NO | Code effective date |
| term_date | datetime | YES | Code termination |

**Keys:** PK `proc_code`

---

## authorizations

Prior authorization records.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| auth_id | int IDENTITY | NO | Surrogate primary key |
| auth_number | varchar(20) | NO | Unique authorization number |
| member_id | int | NO | FK to members |
| provider_id | int | NO | FK to providers |
| plan_id | int | NO | FK to plans |
| proc_code | varchar(10) | YES | Authorized procedure |
| diag_code | varchar(10) | YES | Related diagnosis |
| units_authorized | int | NO | Total authorized units |
| units_used | int | NO | Consumed units |
| auth_status | char(1) | NO | P=Pending, A=Approved, D=Denied, X=Expired |
| auth_date | datetime | NO | Authorization issue date |
| expire_date | datetime | NO | Authorization expiration |
| approved_by | varchar(30) | YES | Approver user id |
| denial_reason | varchar(255) | YES | Denial explanation |
| notes | text | YES | Free-form notes |

**Keys:** PK `auth_id`, UQ `auth_number`, FKs to members, providers, plans

---

## claims

Claim header for professional and institutional claims.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| claim_id | int IDENTITY | NO | Surrogate primary key |
| claim_number | varchar(20) | NO | Unique claim number |
| member_id | int | NO | FK to members |
| provider_id | int | NO | FK to providers |
| plan_id | int | NO | FK to plans |
| claim_type | char(2) | NO | FK to ref_claim_type |
| claim_status | char(2) | NO | FK to ref_claim_status; default PE |
| service_date | datetime | NO | Primary date of service |
| received_date | datetime | NO | Claim receipt date |
| processed_date | datetime | YES | Adjudication completion |
| total_billed | decimal(12,2) | NO | Sum of billed charges |
| total_allowed | decimal(12,2) | NO | Sum of allowed amounts |
| total_paid | decimal(12,2) | NO | Plan payment amount |
| patient_responsibility | decimal(12,2) | NO | Member owes |
| diag_code_1 | varchar(10) | YES | Primary diagnosis |
| diag_code_2 | varchar(10) | YES | Secondary diagnosis |
| auth_number | varchar(20) | YES | Linked authorization |
| timely_filing_flag | char(1) | NO | Y/N timely filing met |
| cob_flag | char(1) | NO | Y/N coordination of benefits |
| remark_codes | varchar(100) | YES | Adjudication remark codes |
| notes | text | YES | Free-form notes |
| created_by | varchar(30) | YES | Creating user/process |

**Lookup FKs:** ref_claim_status (PE, RV, AD, PD, DN, VD), ref_claim_type (PR, IN, DM, PH)

**Keys:** PK `claim_id`, UQ `claim_number`, FKs to members, providers, plans, lookups

---

## claim_lines

Service line detail for claims.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| line_id | int IDENTITY | NO | Surrogate primary key |
| claim_id | int | NO | FK to claims |
| line_number | int | NO | Line sequence within claim |
| proc_code | varchar(10) | NO | Procedure code |
| modifier_1 | char(2) | YES | CPT modifier |
| modifier_2 | char(2) | YES | Second modifier |
| service_date | datetime | NO | Line service date |
| place_of_service | char(2) | YES | POS code |
| units | int | NO | Units of service |
| billed_amount | decimal(12,2) | NO | Billed charge |
| allowed_amount | decimal(12,2) | NO | Allowed amount |
| paid_amount | decimal(12,2) | NO | Paid amount |
| denial_code | varchar(10) | YES | Line denial reason |
| remark | varchar(100) | YES | Line remark |

**Keys:** PK `line_id`, UQ (`claim_id`, `line_number`), FK `claim_id`

---

## fee_schedules

Plan-specific fee amounts by procedure.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| fee_id | int IDENTITY | NO | Surrogate primary key |
| plan_id | int | NO | FK to plans |
| proc_code | varchar(10) | NO | Procedure code |
| fee_amount | decimal(12,2) | NO | Allowed fee |
| fee_type | char(1) | NO | F=Fee schedule |
| effective_date | datetime | NO | Rate effective date |
| term_date | datetime | YES | Rate termination |
| created_by | varchar(30) | YES | Creating user |
| created_date | datetime | NO | Row creation timestamp |

**Keys:** PK `fee_id`, FK `plan_id`

---

## payments

Claim payment transactions.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| payment_id | int IDENTITY | NO | Surrogate primary key |
| claim_id | int | NO | FK to claims |
| batch_id | int | YES | FK to batch_control |
| payment_amount | decimal(12,2) | NO | Payment amount |
| payment_date | datetime | NO | Payment date |
| check_number | varchar(20) | YES | Check/EFT reference |
| payment_method | char(1) | NO | C=Check, E=EFT |
| payment_status | char(1) | NO | P=Paid, V=Void |
| void_date | datetime | YES | Void timestamp |
| void_reason | varchar(100) | YES | Void reason |
| created_by | varchar(30) | YES | Creating user/process |

**Keys:** PK `payment_id`, FK `claim_id`

---

## claim_adjustments

Post-adjudication adjustments and overrides.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| adjustment_id | int IDENTITY | NO | Surrogate primary key |
| claim_id | int | NO | FK to claims |
| adjustment_type | char(2) | NO | OR=Override, DN=Denial, CO=Contractual |
| adjustment_amount | decimal(12,2) | NO | Adjustment amount |
| reason_code | varchar(10) | NO | Standard reason code |
| adjustment_date | datetime | NO | Adjustment timestamp |
| adjusted_by | varchar(30) | YES | User id |
| notes | text | YES | Free-form notes |

**Keys:** PK `adjustment_id`, FK `claim_id`

---

## audit_log

Cross-table audit trail.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| audit_id | int IDENTITY | NO | Surrogate primary key |
| table_name | varchar(50) | NO | Source table name |
| record_id | int | NO | PK of affected row |
| action_type | char(1) | NO | I=Insert, U=Update, D=Delete |
| column_name | varchar(50) | YES | Changed column |
| old_value | text | YES | Previous value |
| new_value | text | YES | New value |
| user_id | varchar(30) | NO | Actor user/process |
| audit_date | datetime | NO | Audit timestamp |
| session_id | varchar(30) | YES | Session identifier |

**Keys:** PK `audit_id`

---

## eob_records

Explanation of Benefits documents.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| eob_id | int IDENTITY | NO | Surrogate primary key |
| claim_id | int | NO | FK to claims |
| member_id | int | NO | FK to members |
| payment_id | int | YES | FK to payments |
| eob_date | datetime | NO | EOB generation date |
| eob_number | varchar(20) | NO | Unique EOB number |
| total_billed | decimal(12,2) | NO | Billed total on EOB |
| total_allowed | decimal(12,2) | NO | Allowed total |
| total_paid | decimal(12,2) | NO | Paid total |
| patient_owes | decimal(12,2) | NO | Member responsibility |
| eob_data | text | YES | EOB narrative/content |
| mailed_date | datetime | YES | Date mailed to member |

**Keys:** PK `eob_id`, UQ `eob_number`, FKs to claims, members

---

## batch_control

Payment and processing batch headers.

| Column | Type | Nullable | Description |
|--------|------|----------|-------------|
| batch_id | int IDENTITY | NO | Surrogate primary key |
| batch_number | varchar(20) | NO | Unique batch number |
| batch_type | char(2) | NO | PY=Payment, CL=Claim |
| batch_status | char(1) | NO | O=Open, C=Closed |
| record_count | int | NO | Records in batch |
| total_amount | decimal(14,2) | NO | Batch dollar total |
| created_date | datetime | NO | Batch creation |
| processed_date | datetime | YES | Batch completion |
| processed_by | varchar(30) | YES | Processor user id |
| error_count | int | NO | Error count |
| notes | text | YES | Batch notes |

**Keys:** PK `batch_id`, UQ `batch_number`
