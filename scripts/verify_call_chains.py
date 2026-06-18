#!/usr/bin/env python3
"""Verify stored procedure EXEC call chains in MedCore Sybase SQL."""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

# Expected caller -> callees (subset of documented orchestration)
EXPECTED_CHAINS: dict[str, set[str]] = {
    "sp_submit_claim": {
        "sp_check_eligibility", "sp_check_duplicate_claim",
        "sp_validate_diagnosis_codes", "sp_check_timely_filing",
    },
    "sp_adjudicate_claim": {
        "sp_calculate_allowed_amount", "sp_check_authorization",
        "sp_apply_medical_edits", "sp_process_cob",
    },
    "sp_recalculate_claim": {"sp_adjudicate_claim"},
    "sp_process_payment_batch": {"sp_generate_eob", "sp_generate_remittance"},
    "sp_submit_authorization": {"sp_check_eligibility"},
}

ALL_PROCS = {
    "sp_submit_claim", "sp_adjudicate_claim", "sp_calculate_allowed_amount",
    "sp_check_duplicate_claim", "sp_validate_diagnosis_codes", "sp_process_payment_batch",
    "sp_generate_remittance", "sp_submit_authorization", "sp_check_authorization",
    "sp_override_claim_decision", "sp_check_eligibility", "sp_get_claim_status",
    "sp_update_fee_schedule", "sp_add_provider", "sp_update_provider_network",
    "sp_recalculate_claim", "sp_void_payment", "sp_generate_eob", "sp_process_cob",
    "sp_apply_medical_edits", "sp_check_timely_filing", "sp_manage_enrollment",
    "sp_approve_authorization", "sp_deny_authorization",
}


def split_procedures(content: str) -> dict[str, str]:
    blocks: dict[str, str] = {}
    parts = re.split(r"(?=CREATE\s+PROCEDURE\s+)", content, flags=re.IGNORECASE)
    for part in parts:
        m = re.match(r"CREATE\s+PROCEDURE\s+(\w+)", part, re.IGNORECASE)
        if m:
            blocks[m.group(1).lower()] = part
    return blocks


def find_exec_calls(body: str) -> set[str]:
    calls = set(re.findall(r"EXEC\s+@?\w*\s*=\s*(sp_\w+)", body, re.IGNORECASE))
    calls.update(re.findall(r"EXEC\s+(sp_\w+)", body, re.IGNORECASE))
    return {c.lower() for c in calls}


def verify(sql_dir: Path) -> list[str]:
    errors: list[str] = []
    content = (sql_dir / "02_stored_procedures.sql").read_text(encoding="utf-8")
    procs = split_procedures(content)

    if len(procs) != len(ALL_PROCS):
        errors.append(f"Expected {len(ALL_PROCS)} procedure bodies, parsed {len(procs)}")

    for caller, callees in EXPECTED_CHAINS.items():
        body = procs.get(caller.lower(), "")
        if not body:
            errors.append(f"Missing procedure body for {caller}")
            continue
        actual = find_exec_calls(body)
        missing = callees - actual
        if missing:
            errors.append(f"{caller} missing EXEC calls to: {sorted(missing)}")
        unknown = actual - ALL_PROCS
        if unknown:
            errors.append(f"{caller} calls unknown procedures: {sorted(unknown)}")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sql-dir", type=Path, default=Path(__file__).resolve().parent.parent / "medcore-sybase-legacy")
    args = parser.parse_args()
    errors = verify(args.sql_dir)
    if errors:
        print("Call chain verification FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  {e}", file=sys.stderr)
        return 1
    print("Call chain verification PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
