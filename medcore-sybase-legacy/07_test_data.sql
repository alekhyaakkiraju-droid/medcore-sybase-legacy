/*
 * File:        07_test_data.sql
 * Purpose:     Test fixtures - claims, payments, audit entries
 * Requires:    05_seed_data.sql and 06_reference_data.sql applied first
 * Platform:    SAP Sybase ASE 15.7
 */

/* Batch control records */
INSERT INTO batch_control (batch_number, batch_type, batch_status, record_count, total_amount, created_date)
VALUES ('BATCH-2024-001', 'PY', 'O', 0, 0.00, '03/01/2024')
GO
INSERT INTO batch_control (batch_number, batch_type, batch_status, record_count, total_amount, created_date, processed_date)
VALUES ('BATCH-2024-002', 'PY', 'C', 3, 425.00, '02/15/2024', '02/16/2024')
GO

/* Claims (12+) */
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1)
VALUES ('CLM20240001', 1, 2, 1, 'PR', 'AD', '01/10/2024', '01/15/2024', 150.00, 125.00, 125.00, 'J06.9')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1)
VALUES ('CLM20240002', 1, 2, 1, 'PR', 'PD', '01/20/2024', '01/25/2024', 200.00, 185.00, 185.00, 'M54.5')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1)
VALUES ('CLM20240003', 2, 3, 2, 'PR', 'PE', '02/05/2024', '02/10/2024', 9000.00, 'M17.11')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, diag_code_1)
VALUES ('CLM20240004', 3, 1, 1, 'IN', 'RV', '02/12/2024', '02/18/2024', 1200.00, 0.00, 'E11.9')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1)
VALUES ('CLM20240005', 4, 2, 3, 'PR', 'AD', '02/20/2024', '02/25/2024', 110.00, 95.00, 95.00, 'I10')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1)
VALUES ('CLM20240006', 5, 2, 2, 'PR', 'PE', '03/01/2024', '03/05/2024', 185.00, 'Z00.00')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1, cob_flag)
VALUES ('CLM20240007', 2, 4, 2, 'PR', 'AD', '03/08/2024', '03/12/2024', 500.00, 450.00, 200.00, 'M54.5', 'Y')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1, claim_status)
VALUES ('CLM20240008', 1, 4, 1, 'PR', 'DN', '03/15/2024', '03/20/2024', 450.00, 0.00, 0.00, 'S82.001A')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1)
VALUES ('CLM20240009', 3, 2, 1, 'PR', 'PE', '03/18/2024', '03/22/2024', 125.00, 'K21.9')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1)
VALUES ('CLM20240010', 5, 3, 2, 'PR', 'PD', '03/20/2024', '03/25/2024', 8500.00, 8500.00, 8500.00, 'M17.11')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1)
VALUES ('CLM20240011', 4, 1, 3, 'IN', 'PE', '04/01/2024', '04/05/2024', 2500.00, 'F32.9')
GO
INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, total_allowed, total_paid, diag_code_1)
VALUES ('CLM20240012', 1, 2, 1, 'PR', 'VD', '04/10/2024', '04/12/2024', 75.00, 0.00, 0.00, 'R51.9')
GO

/* Claim lines */
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, allowed_amount, paid_amount)
VALUES (1, 1, '99213', '01/10/2024', 1, 150.00, 125.00, 125.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, allowed_amount, paid_amount)
VALUES (2, 1, '99214', '01/20/2024', 1, 200.00, 185.00, 185.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount)
VALUES (3, 1, '27447', '02/05/2024', 1, 9000.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount)
VALUES (4, 1, '80053', '02/12/2024', 1, 45.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, allowed_amount, paid_amount)
VALUES (5, 1, '99213', '02/20/2024', 1, 110.00, 95.00, 95.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount)
VALUES (6, 1, '99214', '03/01/2024', 1, 185.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, allowed_amount, paid_amount)
VALUES (7, 1, '73721', '03/08/2024', 1, 500.00, 450.00, 200.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, denial_code)
VALUES (8, 1, '73721', '03/15/2024', 1, 450.00, 'ME001')
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount)
VALUES (9, 1, '99213', '03/18/2024', 1, 125.00)
GO
INSERT INTO claim_lines (claim_id, line_number, proc_code, service_date, units, billed_amount, allowed_amount, paid_amount)
VALUES (10, 1, '27447', '03/20/2024', 1, 8500.00, 8500.00, 8500.00)
GO

/* Payments */
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, check_number, payment_status, created_by)
VALUES (1, 2, 125.00, '02/16/2024', 'CHK10001', 'P', 'batch_job')
GO
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, check_number, payment_status, created_by)
VALUES (2, 2, 185.00, '02/16/2024', 'CHK10002', 'P', 'batch_job')
GO
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, check_number, payment_status, created_by)
VALUES (5, 2, 95.00, '02/16/2024', 'CHK10003', 'P', 'batch_job')
GO
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, check_number, payment_status, created_by)
VALUES (7, 2, 200.00, '03/15/2024', 'CHK10004', 'P', 'batch_job')
GO
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, check_number, payment_status, created_by)
VALUES (10, 2, 8500.00, '03/28/2024', 'CHK10005', 'P', 'batch_job')
GO
INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, payment_status, void_date, void_reason, created_by)
VALUES (12, NULL, 0.00, '04/12/2024', 'V', '04/13/2024', 'Duplicate submission', 'admin')
GO

/* Claim adjustments */
INSERT INTO claim_adjustments (claim_id, adjustment_type, adjustment_amount, reason_code, adjusted_by, notes)
VALUES (8, 'DN', 450.00, 'ME001', 'system', 'Medical edit denial')
GO
INSERT INTO claim_adjustments (claim_id, adjustment_type, adjustment_amount, reason_code, adjusted_by, notes)
VALUES (2, 'CO', 15.00, 'CONTR', 'adjudicator', 'Contractual adjustment')
GO

/* EOB records */
INSERT INTO eob_records (claim_id, member_id, payment_id, eob_date, eob_number, total_billed, total_allowed, total_paid, patient_owes, eob_data)
VALUES (1, 1, 1, '02/17/2024', 'EOB20240001', 150.00, 125.00, 125.00, 0.00, 'Office visit covered in full')
GO
INSERT INTO eob_records (claim_id, member_id, payment_id, eob_date, eob_number, total_billed, total_allowed, total_paid, patient_owes, eob_data)
VALUES (2, 1, 2, '02/17/2024', 'EOB20240002', 200.00, 185.00, 185.00, 15.00, 'Patient responsibility copay')
GO

/* Audit log entries */
INSERT INTO audit_log (table_name, record_id, action_type, column_name, old_value, new_value, user_id, audit_date)
VALUES ('claims', 1, 'U', 'claim_status', 'PE', 'AD', 'adjudicator1', '01/16/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, column_name, old_value, new_value, user_id, audit_date)
VALUES ('claims', 2, 'U', 'claim_status', 'AD', 'PD', 'payment_batch', '02/16/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id, audit_date)
VALUES ('claims', 3, 'I', 'CLM20240003', 'sp_submit_claim', '02/10/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id, audit_date)
VALUES ('authorizations', 1, 'U', 'P', 'A', 'auth_clerk', '01/14/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id, audit_date)
VALUES ('payments', 6, 'U', 'P', 'V', 'admin', '04/13/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, column_name, old_value, new_value, user_id, audit_date)
VALUES ('claims', 8, 'U', 'claim_status', 'PE', 'DN', 'medical_edit', '03/21/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id, audit_date)
VALUES ('members', 3, 'I', 'M100003', 'enrollment', '06/01/2021')
GO
INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id, audit_date)
VALUES ('fee_schedules', 1, 'U', '120.00', '125.00', 'rate_admin', '01/01/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id, audit_date)
VALUES ('batch_control', 1, 'I', 'BATCH-2024-001', 'batch_job', '03/01/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, column_name, old_value, new_value, user_id, audit_date)
VALUES ('claims', 10, 'U', 'claim_status', 'AD', 'PD', 'payment_batch', '03/28/2024')
GO
INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id, audit_date)
VALUES ('providers', 3, 'I', '1122334455', 'sp_add_provider', '03/01/2020')
GO
INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id, audit_date)
VALUES ('claims', 12, 'U', 'claim_status', 'PE', 'VD', 'admin', '04/13/2024')
GO
