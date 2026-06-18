/*
 * File:        04_views.sql
 * Platform:    SAP Sybase ASE 15.7
 */

CREATE VIEW vw_claim_summary AS
SELECT c.claim_id, c.claim_number, c.claim_status, rs.status_desc,
       c.claim_type, rt.type_desc, m.member_number, m.last_name, m.first_name,
       p.provider_name, p.npi, c.service_date, c.received_date,
       c.total_billed, c.total_allowed, c.total_paid, c.patient_responsibility
FROM claims c
INNER JOIN ref_claim_status rs ON c.claim_status = rs.status_code
INNER JOIN ref_claim_type rt ON c.claim_type = rt.type_code
INNER JOIN members m ON c.member_id = m.member_id
INNER JOIN providers p ON c.provider_id = p.provider_id
GO

CREATE VIEW vw_pending_claims AS
SELECT c.claim_id, c.claim_number, c.member_id, c.provider_id,
       c.service_date, c.received_date, c.total_billed, c.claim_status
FROM claims c
WHERE c.claim_status IN ('PE', 'RV')
GO

CREATE VIEW vw_payment_detail AS
SELECT p.payment_id, p.claim_id, c.claim_number, p.batch_id, b.batch_number,
       p.payment_amount, p.payment_date, p.check_number, p.payment_status,
       m.member_number, m.last_name, m.first_name
FROM payments p
INNER JOIN claims c ON p.claim_id = c.claim_id
INNER JOIN members m ON c.member_id = m.member_id
LEFT JOIN batch_control b ON p.batch_id = b.batch_id
GO

CREATE VIEW vw_provider_performance AS
SELECT p.provider_id, p.npi, p.provider_name, p.specialty_code,
       count(c.claim_id) AS claim_count,
       sum(c.total_billed) AS total_billed,
       sum(c.total_paid) AS total_paid,
       avg(c.total_paid) AS avg_paid
FROM providers p
LEFT JOIN claims c ON p.provider_id = c.provider_id AND c.claim_status NOT IN ('VD')
GROUP BY p.provider_id, p.npi, p.provider_name, p.specialty_code
GO

CREATE VIEW vw_audit_trail AS
SELECT a.audit_id, a.table_name, a.record_id, a.action_type,
       a.column_name, a.old_value, a.new_value, a.user_id, a.audit_date
FROM audit_log a
GO
