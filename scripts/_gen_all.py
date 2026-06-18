#!/usr/bin/env python3
"""Generate all MedCore Sybase legacy artifacts."""
from pathlib import Path
import textwrap

ROOT = Path("/Users/alekhyaakkiraju/Projects/medcore-sybase-legacy")
SQL = ROOT / "medcore-sybase-legacy"
SCRIPTS = ROOT / "scripts"
(SQL).mkdir(parents=True, exist_ok=True)
(SCRIPTS / "tests").mkdir(parents=True, exist_ok=True)

def wc(p):
    return len(p.read_text(encoding="utf-8").splitlines())

# --- 01_schema.sql ---
(SQL / "01_schema.sql").write_text(textwrap.dedent("""
/*
 * File:        01_schema.sql
 * Platform:    SAP Sybase ASE 15.7
 * Convention:  GO on its own line after each object
 */

CREATE TABLE ref_claim_status (
    status_code   char(2)      NOT NULL,
    status_desc   varchar(50)  NOT NULL,
    is_terminal   char(1)      NOT NULL DEFAULT 'N',
    sort_order    smallint     NULL,
    CONSTRAINT pk_ref_claim_status PRIMARY KEY (status_code)
)
GO

CREATE TABLE ref_claim_type (
    type_code     char(2)      NOT NULL,
    type_desc     varchar(50)  NOT NULL,
    form_type     varchar(10)  NULL,
    CONSTRAINT pk_ref_claim_type PRIMARY KEY (type_code)
)
GO

CREATE TABLE plans (
    plan_id           int          IDENTITY,
    plan_code         varchar(20)  NOT NULL,
    plan_name         varchar(100) NOT NULL,
    plan_type         char(1)      NOT NULL DEFAULT 'M',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    copay_amount      decimal(8,2) NULL,
    deductible_amount decimal(10,2) NULL,
    max_out_of_pocket decimal(10,2) NULL,
    notes             text         NULL,
    created_date      datetime     NOT NULL DEFAULT getdate(),
    CONSTRAINT pk_plans PRIMARY KEY (plan_id),
    CONSTRAINT uq_plans_code UNIQUE (plan_code)
)
GO

CREATE INDEX idx_plans_effective ON plans (effective_date, term_date)
GO

CREATE TABLE members (
    member_id         int          IDENTITY,
    member_number     varchar(20)  NOT NULL,
    ssn               varbinary(256) NULL,
    last_name         varchar(50)  NOT NULL,
    first_name        varchar(50)  NOT NULL,
    middle_initial    char(1)      NULL,
    date_of_birth     datetime     NOT NULL,
    gender            char(1)      NULL,
    address_line1     varchar(60)  NULL,
    address_line2     varchar(60)  NULL,
    city              varchar(30)  NULL,
    state_code        char(2)      NULL,
    zip_code          varchar(10)  NULL,
    phone             varchar(15)  NULL,
    plan_id           int          NULL,
    enroll_date       datetime     NOT NULL,
    term_date         datetime     NULL,
    member_status     char(1)      NOT NULL DEFAULT 'A',
    CONSTRAINT pk_members PRIMARY KEY (member_id),
    CONSTRAINT uq_members_number UNIQUE (member_number),
    CONSTRAINT fk_members_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
)
GO

CREATE INDEX idx_members_plan ON members (plan_id)
GO
CREATE INDEX idx_members_name ON members (last_name, first_name)
GO

CREATE TABLE member_eligibility (
    eligibility_id    int          IDENTITY,
    member_id         int          NOT NULL,
    plan_id           int          NOT NULL,
    coverage_type     char(1)      NOT NULL DEFAULT 'M',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    relationship_code char(2)      NULL,
    group_number      varchar(20)  NULL,
    eligibility_status char(1)     NOT NULL DEFAULT 'A',
    created_date      datetime     NOT NULL DEFAULT getdate(),
    CONSTRAINT pk_member_eligibility PRIMARY KEY (eligibility_id),
    CONSTRAINT fk_elig_member FOREIGN KEY (member_id) REFERENCES members(member_id),
    CONSTRAINT fk_elig_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
)
GO

CREATE INDEX idx_elig_member_dates ON member_eligibility (member_id, effective_date, term_date)
GO

CREATE TABLE providers (
    provider_id       int          IDENTITY,
    npi               varchar(10)  NOT NULL,
    tax_id            varchar(15)  NULL,
    provider_name     varchar(100) NOT NULL,
    provider_type     char(1)      NOT NULL DEFAULT 'P',
    specialty_code    varchar(10)  NULL,
    address_line1     varchar(60)  NULL,
    city              varchar(30)  NULL,
    state_code        char(2)      NULL,
    zip_code          varchar(10)  NULL,
    phone             varchar(15)  NULL,
    provider_status   char(1)      NOT NULL DEFAULT 'A',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    notes             text         NULL,
    CONSTRAINT pk_providers PRIMARY KEY (provider_id),
    CONSTRAINT uq_providers_npi UNIQUE (npi)
)
GO

CREATE INDEX idx_providers_specialty ON providers (specialty_code, provider_status)
GO

CREATE TABLE provider_networks (
    network_id        int          IDENTITY,
    provider_id       int          NOT NULL,
    plan_id           int          NOT NULL,
    network_tier      char(1)      NOT NULL DEFAULT 'P',
    par_status        char(1)      NOT NULL DEFAULT 'Y',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    contract_rate_pct decimal(5,2) NULL,
    CONSTRAINT pk_provider_networks PRIMARY KEY (network_id),
    CONSTRAINT fk_net_provider FOREIGN KEY (provider_id) REFERENCES providers(provider_id),
    CONSTRAINT fk_net_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
)
GO

CREATE INDEX idx_net_provider_plan ON provider_networks (provider_id, plan_id)
GO

CREATE TABLE diagnosis_codes (
    diag_code         varchar(10)  NOT NULL,
    description       varchar(255) NOT NULL,
    code_type         char(1)      NOT NULL DEFAULT 'I',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    is_valid_primary  char(1)      NOT NULL DEFAULT 'Y',
    CONSTRAINT pk_diagnosis_codes PRIMARY KEY (diag_code)
)
GO

CREATE INDEX idx_diag_effective ON diagnosis_codes (effective_date, term_date)
GO

CREATE TABLE procedure_codes (
    proc_code         varchar(10)  NOT NULL,
    description       varchar(255) NOT NULL,
    proc_type         char(1)      NOT NULL DEFAULT 'P',
    default_units     int          NULL DEFAULT 1,
    requires_auth     char(1)      NOT NULL DEFAULT 'N',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    CONSTRAINT pk_procedure_codes PRIMARY KEY (proc_code)
)
GO

CREATE INDEX idx_proc_effective ON procedure_codes (effective_date, term_date)
GO

CREATE TABLE authorizations (
    auth_id           int          IDENTITY,
    auth_number       varchar(20)  NOT NULL,
    member_id         int          NOT NULL,
    provider_id       int          NOT NULL,
    plan_id           int          NOT NULL,
    proc_code         varchar(10)  NULL,
    diag_code         varchar(10)  NULL,
    units_authorized  int          NOT NULL DEFAULT 1,
    units_used        int          NOT NULL DEFAULT 0,
    auth_status       char(1)      NOT NULL DEFAULT 'P',
    auth_date         datetime     NOT NULL,
    expire_date       datetime     NOT NULL,
    approved_by       varchar(30)  NULL,
    denial_reason     varchar(255) NULL,
    notes             text         NULL,
    CONSTRAINT pk_authorizations PRIMARY KEY (auth_id),
    CONSTRAINT uq_auth_number UNIQUE (auth_number),
    CONSTRAINT fk_auth_member FOREIGN KEY (member_id) REFERENCES members(member_id),
    CONSTRAINT fk_auth_provider FOREIGN KEY (provider_id) REFERENCES providers(provider_id),
    CONSTRAINT fk_auth_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
)
GO

CREATE INDEX idx_auth_member ON authorizations (member_id, auth_status)
GO
CREATE INDEX idx_auth_expire ON authorizations (expire_date, auth_status)
GO

CREATE TABLE claims (
    claim_id          int          IDENTITY,
    claim_number      varchar(20)  NOT NULL,
    member_id         int          NOT NULL,
    provider_id       int          NOT NULL,
    plan_id           int          NOT NULL,
    claim_type        char(2)      NOT NULL,
    claim_status      char(2)      NOT NULL DEFAULT 'PE',
    service_date      datetime     NOT NULL,
    received_date     datetime     NOT NULL DEFAULT getdate(),
    processed_date    datetime     NULL,
    total_billed      decimal(12,2) NOT NULL DEFAULT 0,
    total_allowed     decimal(12,2) NOT NULL DEFAULT 0,
    total_paid        decimal(12,2) NOT NULL DEFAULT 0,
    patient_responsibility decimal(12,2) NOT NULL DEFAULT 0,
    diag_code_1       varchar(10)  NULL,
    diag_code_2       varchar(10)  NULL,
    auth_number       varchar(20)  NULL,
    timely_filing_flag char(1)     NOT NULL DEFAULT 'Y',
    cob_flag          char(1)      NOT NULL DEFAULT 'N',
    remark_codes      varchar(100) NULL,
    notes             text         NULL,
    created_by        varchar(30)  NULL,
    CONSTRAINT pk_claims PRIMARY KEY (claim_id),
    CONSTRAINT uq_claims_number UNIQUE (claim_number),
    CONSTRAINT fk_claims_member FOREIGN KEY (member_id) REFERENCES members(member_id),
    CONSTRAINT fk_claims_provider FOREIGN KEY (provider_id) REFERENCES providers(provider_id),
    CONSTRAINT fk_claims_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id),
    CONSTRAINT fk_claims_type FOREIGN KEY (claim_type) REFERENCES ref_claim_type(type_code),
    CONSTRAINT fk_claims_status FOREIGN KEY (claim_status) REFERENCES ref_claim_status(status_code)
)
GO

CREATE INDEX idx_claims_member ON claims (member_id, service_date)
GO
CREATE INDEX idx_claims_provider ON claims (provider_id, received_date)
GO
CREATE INDEX idx_claims_status ON claims (claim_status, received_date)
GO

CREATE TABLE claim_lines (
    line_id           int          IDENTITY,
    claim_id          int          NOT NULL,
    line_number       int          NOT NULL,
    proc_code         varchar(10)  NOT NULL,
    modifier_1        char(2)      NULL,
    modifier_2        char(2)      NULL,
    service_date      datetime     NOT NULL,
    place_of_service  char(2)      NULL,
    units             int          NOT NULL DEFAULT 1,
    billed_amount     decimal(12,2) NOT NULL DEFAULT 0,
    allowed_amount    decimal(12,2) NOT NULL DEFAULT 0,
    paid_amount       decimal(12,2) NOT NULL DEFAULT 0,
    denial_code       varchar(10)  NULL,
    remark            varchar(100) NULL,
    CONSTRAINT pk_claim_lines PRIMARY KEY (line_id),
    CONSTRAINT fk_lines_claim FOREIGN KEY (claim_id) REFERENCES claims(claim_id),
    CONSTRAINT uq_lines_claim_line UNIQUE (claim_id, line_number)
)
GO

CREATE INDEX idx_lines_claim ON claim_lines (claim_id)
GO
CREATE INDEX idx_lines_proc ON claim_lines (proc_code, service_date)
GO

CREATE TABLE fee_schedules (
    fee_id            int          IDENTITY,
    plan_id           int          NOT NULL,
    proc_code         varchar(10)  NOT NULL,
    fee_amount        decimal(12,2) NOT NULL,
    fee_type          char(1)      NOT NULL DEFAULT 'F',
    effective_date    datetime     NOT NULL,
    term_date         datetime     NULL,
    created_by        varchar(30)  NULL,
    created_date      datetime     NOT NULL DEFAULT getdate(),
    CONSTRAINT pk_fee_schedules PRIMARY KEY (fee_id),
    CONSTRAINT fk_fee_plan FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
)
GO

CREATE INDEX idx_fee_plan_proc ON fee_schedules (plan_id, proc_code, effective_date)
GO

CREATE TABLE payments (
    payment_id        int          IDENTITY,
    claim_id          int          NOT NULL,
    batch_id          int          NULL,
    payment_amount    decimal(12,2) NOT NULL,
    payment_date      datetime     NOT NULL,
    check_number      varchar(20)  NULL,
    payment_method    char(1)      NOT NULL DEFAULT 'C',
    payment_status    char(1)      NOT NULL DEFAULT 'P',
    void_date         datetime     NULL,
    void_reason       varchar(100) NULL,
    created_by        varchar(30)  NULL,
    CONSTRAINT pk_payments PRIMARY KEY (payment_id),
    CONSTRAINT fk_pay_claim FOREIGN KEY (claim_id) REFERENCES claims(claim_id)
)
GO

CREATE INDEX idx_payments_claim ON payments (claim_id)
GO
CREATE INDEX idx_payments_batch ON payments (batch_id, payment_status)
GO

CREATE TABLE claim_adjustments (
    adjustment_id     int          IDENTITY,
    claim_id          int          NOT NULL,
    adjustment_type   char(2)      NOT NULL,
    adjustment_amount decimal(12,2) NOT NULL,
    reason_code       varchar(10)  NOT NULL,
    adjustment_date   datetime     NOT NULL DEFAULT getdate(),
    adjusted_by       varchar(30)  NULL,
    notes             text         NULL,
    CONSTRAINT pk_claim_adjustments PRIMARY KEY (adjustment_id),
    CONSTRAINT fk_adj_claim FOREIGN KEY (claim_id) REFERENCES claims(claim_id)
)
GO

CREATE INDEX idx_adj_claim ON claim_adjustments (claim_id, adjustment_date)
GO

CREATE TABLE audit_log (
    audit_id          int          IDENTITY,
    table_name        varchar(50)  NOT NULL,
    record_id         int          NOT NULL,
    action_type       char(1)      NOT NULL,
    column_name       varchar(50)  NULL,
    old_value         text         NULL,
    new_value         text         NULL,
    user_id           varchar(30)  NOT NULL,
    audit_date        datetime     NOT NULL DEFAULT getdate(),
    session_id        varchar(30)  NULL,
    CONSTRAINT pk_audit_log PRIMARY KEY (audit_id)
)
GO

CREATE INDEX idx_audit_table_record ON audit_log (table_name, record_id, audit_date)
GO
CREATE INDEX idx_audit_date ON audit_log (audit_date)
GO

CREATE TABLE eob_records (
    eob_id            int          IDENTITY,
    claim_id          int          NOT NULL,
    member_id         int          NOT NULL,
    payment_id        int          NULL,
    eob_date          datetime     NOT NULL,
    eob_number        varchar(20)  NOT NULL,
    total_billed      decimal(12,2) NOT NULL,
    total_allowed     decimal(12,2) NOT NULL,
    total_paid        decimal(12,2) NOT NULL,
    patient_owes      decimal(12,2) NOT NULL DEFAULT 0,
    eob_data          text         NULL,
    mailed_date       datetime     NULL,
    CONSTRAINT pk_eob_records PRIMARY KEY (eob_id),
    CONSTRAINT uq_eob_number UNIQUE (eob_number),
    CONSTRAINT fk_eob_claim FOREIGN KEY (claim_id) REFERENCES claims(claim_id),
    CONSTRAINT fk_eob_member FOREIGN KEY (member_id) REFERENCES members(member_id)
)
GO

CREATE INDEX idx_eob_claim ON eob_records (claim_id)
GO
CREATE INDEX idx_eob_member ON eob_records (member_id, eob_date)
GO

CREATE TABLE batch_control (
    batch_id          int          IDENTITY,
    batch_number      varchar(20)  NOT NULL,
    batch_type        char(2)      NOT NULL,
    batch_status      char(1)      NOT NULL DEFAULT 'O',
    record_count      int          NOT NULL DEFAULT 0,
    total_amount      decimal(14,2) NOT NULL DEFAULT 0,
    created_date      datetime     NOT NULL DEFAULT getdate(),
    processed_date    datetime     NULL,
    processed_by      varchar(30)  NULL,
    error_count       int          NOT NULL DEFAULT 0,
    notes             text         NULL,
    CONSTRAINT pk_batch_control PRIMARY KEY (batch_id),
    CONSTRAINT uq_batch_number UNIQUE (batch_number)
)
GO

CREATE INDEX idx_batch_status ON batch_control (batch_status, batch_type)
GO
""").lstrip())

print("01_schema.sql", wc(SQL / "01_schema.sql"))
