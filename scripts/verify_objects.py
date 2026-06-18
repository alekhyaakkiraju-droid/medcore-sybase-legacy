#!/usr/bin/env python3
"""Verify MedCore Sybase SQL object counts."""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

EXPECTED = {
    "tables": 16,
    "procedures": 24,
    "triggers": 5,
    "views": 5,
}

TABLE_NAMES = {
    "plans", "members", "member_eligibility", "providers", "provider_networks",
    "diagnosis_codes", "procedure_codes", "authorizations", "claims", "claim_lines",
    "fee_schedules", "payments", "claim_adjustments", "audit_log", "eob_records", "batch_control",
}

PROC_NAMES = {
    "sp_submit_claim", "sp_adjudicate_claim", "sp_calculate_allowed_amount",
    "sp_check_duplicate_claim", "sp_validate_diagnosis_codes", "sp_process_payment_batch",
    "sp_generate_remittance", "sp_submit_authorization", "sp_check_authorization",
    "sp_override_claim_decision", "sp_check_eligibility", "sp_get_claim_status",
    "sp_update_fee_schedule", "sp_add_provider", "sp_update_provider_network",
    "sp_recalculate_claim", "sp_void_payment", "sp_generate_eob", "sp_process_cob",
    "sp_apply_medical_edits", "sp_check_timely_filing", "sp_manage_enrollment",
    "sp_approve_authorization", "sp_deny_authorization",
}

TRIGGER_NAMES = {
    "trg_claim_status_audit", "trg_claim_insert_validate", "trg_payment_audit",
    "trg_authorization_expire", "trg_member_eligibility_check",
}

VIEW_NAMES = {
    "vw_claim_summary", "vw_pending_claims", "vw_payment_detail",
    "vw_provider_performance", "vw_audit_trail",
}


def count_create_objects(content: str, kind: str) -> set[str]:
    if kind == "table":
        pattern = r"CREATE\s+TABLE\s+(\w+)"
    elif kind == "procedure":
        pattern = r"CREATE\s+PROCEDURE\s+(\w+)"
    elif kind == "trigger":
        pattern = r"CREATE\s+TRIGGER\s+(\w+)"
    elif kind == "view":
        pattern = r"CREATE\s+VIEW\s+(\w+)"
    else:
        raise ValueError(kind)
    return set(re.findall(pattern, content, re.IGNORECASE))


def verify(sql_dir: Path) -> list[str]:
    errors: list[str] = []
    schema = (sql_dir / "01_schema.sql").read_text(encoding="utf-8")
    procs = (sql_dir / "02_stored_procedures.sql").read_text(encoding="utf-8")
    triggers = (sql_dir / "03_triggers.sql").read_text(encoding="utf-8")
    views = (sql_dir / "04_views.sql").read_text(encoding="utf-8")

    tables = count_create_objects(schema, "table")
    domain_tables = tables - {"ref_claim_status", "ref_claim_type"}
    if len(domain_tables) != EXPECTED["tables"]:
        errors.append(f"Expected {EXPECTED['tables']} domain tables, found {len(domain_tables)}: {sorted(domain_tables)}")
    missing_tables = TABLE_NAMES - domain_tables
    if missing_tables:
        errors.append(f"Missing tables: {sorted(missing_tables)}")

    found_procs = count_create_objects(procs, "procedure")
    if len(found_procs) != EXPECTED["procedures"]:
        errors.append(f"Expected {EXPECTED['procedures']} procedures, found {len(found_procs)}")
    missing_procs = PROC_NAMES - found_procs
    if missing_procs:
        errors.append(f"Missing procedures: {sorted(missing_procs)}")

    found_triggers = count_create_objects(triggers, "trigger")
    if len(found_triggers) != EXPECTED["triggers"]:
        errors.append(f"Expected {EXPECTED['triggers']} triggers, found {len(found_triggers)}")
    missing_trg = TRIGGER_NAMES - found_triggers
    if missing_trg:
        errors.append(f"Missing triggers: {sorted(missing_trg)}")

    found_views = count_create_objects(views, "view")
    if len(found_views) != EXPECTED["views"]:
        errors.append(f"Expected {EXPECTED['views']} views, found {len(found_views)}")
    missing_views = VIEW_NAMES - found_views
    if missing_views:
        errors.append(f"Missing views: {sorted(missing_views)}")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sql-dir", type=Path, default=Path(__file__).resolve().parent.parent / "medcore-sybase-legacy")
    args = parser.parse_args()
    errors = verify(args.sql_dir)
    if errors:
        print("Object verification FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  {e}", file=sys.stderr)
        return 1
    print("Object verification PASSED: 16 tables, 24 procedures, 5 triggers, 5 views")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
