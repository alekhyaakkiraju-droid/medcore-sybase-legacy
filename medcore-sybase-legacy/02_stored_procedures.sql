/*
 * File:        02_stored_procedures.sql
 * Purpose:     Stored procedures for claims adjudication, payments, and admin workflows
 * Platform:    SAP Sybase ASE 15.7
 */

CREATE PROCEDURE sp_check_eligibility
    @member_id int, @service_date datetime
AS
BEGIN
    DECLARE @cnt int
    SET @service_date = CONVERT(datetime, CONVERT(varchar(10), @service_date, 101))
    SELECT @cnt = count(*) FROM member_eligibility e
    WHERE e.member_id = @member_id AND e.eligibility_status = 'A'
      AND e.effective_date <= @service_date
      AND (e.term_date IS NULL OR e.term_date >= @service_date)
    IF @@error <> 0 BEGIN RAISERROR 51001 'Eligibility query failed' RETURN -1 END
    IF @cnt = 0 BEGIN RAISERROR 51002 'Member not eligible' RETURN 1 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_check_duplicate_claim
    @member_id int, @provider_id int, @service_date datetime
AS
BEGIN
    DECLARE @dup_cnt int
    SET @service_date = CONVERT(datetime, CONVERT(varchar(10), @service_date, 101))
    SELECT @dup_cnt = count(*) FROM claims c
    WHERE c.member_id = @member_id AND c.provider_id = @provider_id
      AND CONVERT(varchar(10), c.service_date, 101) = CONVERT(varchar(10), @service_date, 101)
      AND c.claim_status NOT IN ('VD','DN')
    IF @@error <> 0 BEGIN RAISERROR 51010 'Duplicate check failed' RETURN -1 END
    IF @dup_cnt > 0 BEGIN RAISERROR 51011 'Duplicate claim' RETURN 1 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_validate_diagnosis_codes
    @diag_code_1 varchar(10), @diag_code_2 varchar(10) = NULL, @service_date datetime
AS
BEGIN
    DECLARE @valid_cnt int
    SET @service_date = CONVERT(datetime, CONVERT(varchar(10), @service_date, 101))
    SELECT @valid_cnt = count(*) FROM diagnosis_codes d
    WHERE d.diag_code = @diag_code_1 AND d.effective_date <= @service_date
      AND (d.term_date IS NULL OR d.term_date >= @service_date)
    IF @@error <> 0 BEGIN RAISERROR 51020 'Diag validation failed' RETURN -1 END
    IF @valid_cnt = 0 BEGIN RAISERROR 51021 'Invalid primary diag' RETURN 1 END
    IF @diag_code_2 IS NOT NULL BEGIN
        SELECT @valid_cnt = count(*) FROM diagnosis_codes d
        WHERE d.diag_code = @diag_code_2 AND d.effective_date <= @service_date
          AND (d.term_date IS NULL OR d.term_date >= @service_date)
        IF @@error <> 0 BEGIN RAISERROR 51022 'Secondary diag failed' RETURN -2 END
        IF @valid_cnt = 0 BEGIN RAISERROR 51023 'Invalid secondary diag' RETURN 2 END
    END
    RETURN 0
END
GO

CREATE PROCEDURE sp_check_timely_filing
    @service_date datetime, @received_date datetime, @days_allowed int = 365
AS
BEGIN
    DECLARE @days_elapsed int
    SET @service_date = CONVERT(datetime, CONVERT(varchar(10), @service_date, 101))
    SET @received_date = CONVERT(datetime, CONVERT(varchar(10), @received_date, 101))
    SET @days_elapsed = datediff(day, @service_date, @received_date)
    IF @@error <> 0 BEGIN RAISERROR 51030 'Timely filing calc failed' RETURN -1 END
    IF @days_elapsed > @days_allowed BEGIN RAISERROR 51031 'Untimely filing' RETURN 1 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_calculate_allowed_amount @claim_id int
AS
BEGIN
    DECLARE @line_id int, @proc_code varchar(10), @billed decimal(12,2)
    DECLARE @allowed decimal(12,2), @plan_id int, @fee decimal(12,2), @sum_allowed decimal(12,2)
    SET @sum_allowed = 0
    SELECT @plan_id = plan_id FROM claims WHERE claim_id = @claim_id
    IF @@error <> 0 OR @plan_id IS NULL BEGIN RAISERROR 51040 'Claim not found' RETURN -1 END
    DECLARE line_cursor CURSOR FOR
        SELECT line_id, proc_code, billed_amount FROM claim_lines WHERE claim_id = @claim_id ORDER BY line_number
    OPEN line_cursor
    FETCH line_cursor INTO @line_id, @proc_code, @billed
    WHILE @@sqlstatus = 0 BEGIN
        SET @fee = NULL
        SET ROWCOUNT 1
        SELECT @fee = fee_amount FROM fee_schedules WHERE plan_id = @plan_id AND proc_code = @proc_code ORDER BY effective_date DESC
        SET ROWCOUNT 0
        IF @fee IS NULL SET @allowed = @billed * 0.80
        ELSE IF @billed < @fee SET @allowed = @billed
        ELSE SET @allowed = @fee
        UPDATE claim_lines SET allowed_amount = @allowed WHERE line_id = @line_id
        IF @@error <> 0 BEGIN CLOSE line_cursor DEALLOCATE CURSOR line_cursor RAISERROR 51041 'Line update failed' RETURN -2 END
        SET @sum_allowed = @sum_allowed + @allowed
        FETCH line_cursor INTO @line_id, @proc_code, @billed
    END
    CLOSE line_cursor
    DEALLOCATE CURSOR line_cursor
    UPDATE claims SET total_allowed = @sum_allowed WHERE claim_id = @claim_id
    IF @@error <> 0 BEGIN RAISERROR 51042 'Claim update failed' RETURN -3 END
    SELECT @sum_allowed AS total_allowed
    RETURN 0
END
GO

CREATE PROCEDURE sp_check_authorization
    @member_id int, @provider_id int, @proc_code varchar(10), @units int, @service_date datetime
AS
BEGIN
    DECLARE @auth_id int, @units_auth int, @units_used int, @req char(1)
    SET @service_date = CONVERT(datetime, CONVERT(varchar(10), @service_date, 101))
    SET ROWCOUNT 1
    SELECT @auth_id = auth_id, @units_auth = units_authorized, @units_used = units_used
    FROM authorizations WHERE member_id = @member_id AND provider_id = @provider_id
      AND proc_code = @proc_code AND auth_status = 'A'
      AND auth_date <= @service_date AND expire_date >= @service_date
    ORDER BY auth_date DESC
    SET ROWCOUNT 0
    IF @@error <> 0 BEGIN RAISERROR 51050 'Auth lookup failed' RETURN -1 END
    IF @auth_id IS NULL BEGIN
        SELECT @req = requires_auth FROM procedure_codes WHERE proc_code = @proc_code
        IF @req = 'Y' BEGIN RAISERROR 51051 'Auth required' RETURN 1 END
        RETURN 0
    END
    IF (@units_used + @units) > @units_auth BEGIN RAISERROR 51052 'Auth units exceeded' RETURN 2 END
    UPDATE authorizations SET units_used = units_used + @units WHERE auth_id = @auth_id
    IF @@error <> 0 BEGIN RAISERROR 51053 'Auth update failed' RETURN -3 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_apply_medical_edits @claim_id int
AS
BEGIN
    DECLARE @line_id int, @proc_code varchar(10), @denial_code varchar(10), @edit_count int
    SET @edit_count = 0
    DECLARE edit_cursor CURSOR FOR SELECT cl.line_id, cl.proc_code FROM claim_lines cl WHERE cl.claim_id = @claim_id
    OPEN edit_cursor
    FETCH edit_cursor INTO @line_id, @proc_code
    WHILE @@sqlstatus = 0 BEGIN
        SET @denial_code = NULL
        IF NOT EXISTS (SELECT 1 FROM procedure_codes pc WHERE pc.proc_code = @proc_code) BEGIN
            SET @denial_code = 'ME001'
            SET @edit_count = @edit_count + 1
        END
        IF @denial_code IS NOT NULL BEGIN
            UPDATE claim_lines SET denial_code = @denial_code WHERE line_id = @line_id
            IF @@error <> 0 BEGIN CLOSE edit_cursor DEALLOCATE CURSOR edit_cursor RAISERROR 51060 'Edit failed' RETURN -1 END
        END
        FETCH edit_cursor INTO @line_id, @proc_code
    END
    CLOSE edit_cursor
    DEALLOCATE CURSOR edit_cursor
    IF @edit_count > 0 BEGIN
        UPDATE claims SET claim_status = 'DN', remark_codes = 'ME' WHERE claim_id = @claim_id
        IF @@error <> 0 BEGIN RAISERROR 51061 'Deny update failed' RETURN -2 END
        RETURN 1
    END
    RETURN 0
END
GO

CREATE PROCEDURE sp_process_cob @claim_id int, @other_paid decimal(12,2)
AS
BEGIN
    DECLARE @total_allowed decimal(12,2), @cob_paid decimal(12,2)
    SELECT @total_allowed = total_allowed FROM claims WHERE claim_id = @claim_id
    IF @@error <> 0 OR @total_allowed IS NULL BEGIN RAISERROR 51070 'COB lookup failed' RETURN -1 END
    SET @cob_paid = @total_allowed - @other_paid
    IF @cob_paid < 0 SET @cob_paid = 0
    UPDATE claims SET total_paid = @cob_paid, cob_flag = 'Y',
        patient_responsibility = @total_allowed - @cob_paid - @other_paid WHERE claim_id = @claim_id
    IF @@error <> 0 BEGIN RAISERROR 51071 'COB update failed' RETURN -2 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_adjudicate_claim @claim_id int
AS
BEGIN
    DECLARE @rc int, @member_id int, @provider_id int, @proc_code varchar(10), @units int, @service_date datetime, @cob_flag char(1)
    SELECT @member_id = member_id, @provider_id = provider_id, @service_date = service_date, @cob_flag = cob_flag
    FROM claims WHERE claim_id = @claim_id
    IF @@error <> 0 BEGIN RAISERROR 51080 'Adjudication lookup failed' RETURN -1 END
    EXEC @rc = sp_calculate_allowed_amount @claim_id
    IF @rc <> 0 RETURN @rc
    SET ROWCOUNT 1
    SELECT @proc_code = proc_code, @units = units FROM claim_lines WHERE claim_id = @claim_id ORDER BY line_number
    SET ROWCOUNT 0
    EXEC @rc = sp_check_authorization @member_id, @provider_id, @proc_code, @units, @service_date
    IF @rc > 0 BEGIN UPDATE claims SET claim_status = 'DN' WHERE claim_id = @claim_id RETURN @rc END
    EXEC @rc = sp_apply_medical_edits @claim_id
    IF @rc <> 0 RETURN @rc
    IF @cob_flag = 'Y' BEGIN EXEC @rc = sp_process_cob @claim_id, 0 IF @rc <> 0 RETURN @rc END
    ELSE BEGIN
        UPDATE claims SET total_paid = total_allowed, claim_status = 'AD', processed_date = getdate() WHERE claim_id = @claim_id
        IF @@error <> 0 BEGIN RAISERROR 51081 'Adjudication update failed' RETURN -2 END
    END
    RETURN 0
END
GO

CREATE PROCEDURE sp_submit_claim
    @member_id int, @provider_id int, @plan_id int, @claim_type char(2),
    @service_date datetime, @total_billed decimal(12,2), @diag_code_1 varchar(10), @received_date datetime = NULL
AS
BEGIN
    DECLARE @rc int, @claim_id int, @claim_number varchar(20), @rcv datetime
    IF @member_id IS NULL BEGIN RAISERROR 51090 'Member required' RETURN -1 END
    IF @received_date IS NULL SET @rcv = CONVERT(datetime, CONVERT(varchar(10), getdate(), 101))
    ELSE SET @rcv = CONVERT(datetime, CONVERT(varchar(10), @received_date, 101))
    EXEC @rc = sp_check_eligibility @member_id, @service_date IF @rc <> 0 RETURN @rc
    EXEC @rc = sp_check_duplicate_claim @member_id, @provider_id, @service_date IF @rc <> 0 RETURN @rc
    EXEC @rc = sp_validate_diagnosis_codes @diag_code_1, NULL, @service_date IF @rc <> 0 RETURN @rc
    EXEC @rc = sp_check_timely_filing @service_date, @rcv IF @rc <> 0 BEGIN END
    SET @claim_number = 'CLM' + CONVERT(varchar(12), datediff(second, '01/01/2020', getdate()))
    INSERT INTO claims (claim_number, member_id, provider_id, plan_id, claim_type, claim_status, service_date, received_date, total_billed, diag_code_1)
    VALUES (@claim_number, @member_id, @provider_id, @plan_id, @claim_type, 'PE', @service_date, @rcv, @total_billed, @diag_code_1)
    IF @@error <> 0 BEGIN RAISERROR 51091 'Insert failed' RETURN -2 END
    SET @claim_id = @@identity
    INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id)
    VALUES ('claims', @claim_id, 'I', @claim_number, 'sp_submit_claim')
    IF @@error <> 0 BEGIN RAISERROR 51092 'Audit failed' RETURN -3 END
    SELECT @claim_id AS claim_id, @claim_number AS claim_number
    RETURN 0
END
GO

CREATE PROCEDURE sp_get_claim_status @claim_id int = NULL, @claim_number varchar(20) = NULL
AS
BEGIN
    IF @claim_id IS NULL AND @claim_number IS NULL BEGIN RAISERROR 51100 'Id or number required' RETURN -1 END
    SELECT c.claim_id, c.claim_number, c.claim_status, rs.status_desc, c.service_date, c.total_billed, c.total_paid
    FROM claims c INNER JOIN ref_claim_status rs ON c.claim_status = rs.status_code
    WHERE (@claim_id IS NULL OR c.claim_id = @claim_id) AND (@claim_number IS NULL OR c.claim_number = @claim_number)
    IF @@error <> 0 BEGIN RAISERROR 51101 'Status query failed' RETURN -2 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_override_claim_decision
    @claim_id int, @new_status char(2), @user_id varchar(30), @reason varchar(255)
AS
BEGIN
    DECLARE @old_status char(2)
    SELECT @old_status = claim_status FROM claims WHERE claim_id = @claim_id
    IF @@error <> 0 OR @old_status IS NULL BEGIN RAISERROR 51110 'Claim not found' RETURN -1 END
    UPDATE claims SET claim_status = @new_status, processed_date = getdate() WHERE claim_id = @claim_id
    IF @@error <> 0 BEGIN RAISERROR 51111 'Override failed' RETURN -2 END
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id)
    VALUES ('claims', @claim_id, 'U', @old_status, @new_status, @user_id)
    IF @@error <> 0 BEGIN RAISERROR 51112 'Audit failed' RETURN -3 END
    INSERT INTO claim_adjustments (claim_id, adjustment_type, adjustment_amount, reason_code, adjusted_by, notes)
    VALUES (@claim_id, 'OR', 0, 'OVR', @user_id, @reason)
    IF @@error <> 0 BEGIN RAISERROR 51113 'Adjustment failed' RETURN -4 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_recalculate_claim @claim_id int
AS
BEGIN
    DECLARE @rc int
    UPDATE claims SET total_allowed = 0, total_paid = 0 WHERE claim_id = @claim_id
    IF @@error <> 0 BEGIN RAISERROR 51120 'Reset failed' RETURN -1 END
    EXEC @rc = sp_adjudicate_claim @claim_id
    RETURN @rc
END
GO

CREATE PROCEDURE sp_generate_remittance @batch_id int
AS
BEGIN
    DECLARE @paid decimal(12,2), @total decimal(14,2)
    SET @total = 0
    DECLARE remit_cursor CURSOR FOR SELECT p.payment_amount FROM payments p WHERE p.batch_id = @batch_id AND p.payment_status = 'P'
    OPEN remit_cursor
    FETCH remit_cursor INTO @paid
    WHILE @@sqlstatus = 0 BEGIN SET @total = @total + @paid FETCH remit_cursor INTO @paid END
    CLOSE remit_cursor
    DEALLOCATE CURSOR remit_cursor
    UPDATE batch_control SET total_amount = @total, processed_date = getdate(), batch_status = 'C' WHERE batch_id = @batch_id
    IF @@error <> 0 BEGIN RAISERROR 51130 'Remittance failed' RETURN -1 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_generate_eob @claim_id int, @payment_id int = NULL
AS
BEGIN
    DECLARE @member_id int, @total_billed decimal(12,2), @total_allowed decimal(12,2), @total_paid decimal(12,2)
    DECLARE @eob_id int, @eob_number varchar(20), @eob_date datetime
    SELECT @member_id = member_id, @total_billed = total_billed, @total_allowed = total_allowed, @total_paid = total_paid
    FROM claims WHERE claim_id = @claim_id
    IF @@error <> 0 OR @member_id IS NULL BEGIN RAISERROR 51140 'Claim not found' RETURN -1 END
    SET @eob_date = CONVERT(datetime, CONVERT(varchar(10), getdate(), 101))
    SET @eob_number = 'EOB' + CONVERT(varchar(12), @claim_id)
    INSERT INTO eob_records (claim_id, member_id, payment_id, eob_date, eob_number, total_billed, total_allowed, total_paid, patient_owes, eob_data)
    VALUES (@claim_id, @member_id, @payment_id, @eob_date, @eob_number, @total_billed, @total_allowed, @total_paid, @total_allowed - @total_paid, 'EOB generated')
    IF @@error <> 0 BEGIN RAISERROR 51141 'EOB insert failed' RETURN -2 END
    SET @eob_id = @@identity
    SELECT @eob_id AS eob_id
    RETURN 0
END
GO

CREATE PROCEDURE sp_process_payment_batch @batch_id int
AS
BEGIN
    DECLARE @claim_id int, @pay_amount decimal(12,2), @pay_id int, @rc int, @cnt int
    SET @cnt = 0
    DECLARE pay_cursor CURSOR FOR
        SELECT c.claim_id, c.total_paid FROM claims c WHERE c.claim_status = 'AD' AND c.total_paid > 0
          AND NOT EXISTS (SELECT 1 FROM payments p WHERE p.claim_id = c.claim_id AND p.payment_status = 'P')
    OPEN pay_cursor
    FETCH pay_cursor INTO @claim_id, @pay_amount
    WHILE @@sqlstatus = 0 BEGIN
        INSERT INTO payments (claim_id, batch_id, payment_amount, payment_date, payment_status, created_by)
        VALUES (@claim_id, @batch_id, @pay_amount, getdate(), 'P', 'sp_process_payment_batch')
        IF @@error <> 0 BEGIN CLOSE pay_cursor DEALLOCATE CURSOR pay_cursor RAISERROR 51150 'Payment failed' RETURN -1 END
        SET @pay_id = @@identity
        SET @cnt = @cnt + 1
        EXEC @rc = sp_generate_eob @claim_id, @pay_id
        FETCH pay_cursor INTO @claim_id, @pay_amount
    END
    CLOSE pay_cursor
    DEALLOCATE CURSOR pay_cursor
    UPDATE batch_control SET record_count = @cnt WHERE batch_id = @batch_id
    IF @@error <> 0 BEGIN RAISERROR 51151 'Batch update failed' RETURN -2 END
    EXEC @rc = sp_generate_remittance @batch_id
    RETURN @rc
END
GO

CREATE PROCEDURE sp_void_payment @payment_id int, @void_reason varchar(100), @user_id varchar(30)
AS
BEGIN
    DECLARE @claim_id int, @old_status char(1)
    SELECT @claim_id = claim_id, @old_status = payment_status FROM payments WHERE payment_id = @payment_id
    IF @@error <> 0 OR @claim_id IS NULL BEGIN RAISERROR 51160 'Payment not found' RETURN -1 END
    UPDATE payments SET payment_status = 'V', void_date = getdate(), void_reason = @void_reason WHERE payment_id = @payment_id
    IF @@error <> 0 BEGIN RAISERROR 51161 'Void failed' RETURN -2 END
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id)
    VALUES ('payments', @payment_id, 'U', @old_status, 'V', @user_id)
    IF @@error <> 0 BEGIN RAISERROR 51162 'Void audit failed' RETURN -3 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_update_fee_schedule
    @plan_id int, @proc_code varchar(10), @fee_amount decimal(12,2), @effective_date datetime, @user_id varchar(30)
AS
BEGIN
    DECLARE @fee_id int
    SET @effective_date = CONVERT(datetime, CONVERT(varchar(10), @effective_date, 101))
    UPDATE fee_schedules SET term_date = dateadd(day, -1, @effective_date)
    WHERE plan_id = @plan_id AND proc_code = @proc_code AND term_date IS NULL
    IF @@error <> 0 BEGIN RAISERROR 51170 'Fee term failed' RETURN -1 END
    INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
    VALUES (@plan_id, @proc_code, @fee_amount, @effective_date, @user_id)
    IF @@error <> 0 BEGIN RAISERROR 51171 'Fee insert failed' RETURN -2 END
    SET @fee_id = @@identity
    SELECT @fee_id AS fee_id
    RETURN 0
END
GO

CREATE PROCEDURE sp_add_provider
    @npi varchar(10), @provider_name varchar(100), @specialty_code varchar(10), @state_code char(2), @effective_date datetime
AS
BEGIN
    DECLARE @provider_id int
    IF EXISTS (SELECT 1 FROM providers WHERE npi = @npi) BEGIN RAISERROR 51180 'NPI exists' RETURN 1 END
    SET @effective_date = CONVERT(datetime, CONVERT(varchar(10), @effective_date, 101))
    INSERT INTO providers (npi, provider_name, specialty_code, state_code, effective_date)
    VALUES (@npi, @provider_name, @specialty_code, @state_code, @effective_date)
    IF @@error <> 0 BEGIN RAISERROR 51181 'Provider insert failed' RETURN -1 END
    SET @provider_id = @@identity
    SELECT @provider_id AS provider_id
    RETURN 0
END
GO

CREATE PROCEDURE sp_update_provider_network
    @provider_id int, @plan_id int, @network_tier char(1), @par_status char(1), @effective_date datetime
AS
BEGIN
    DECLARE @network_id int
    SET @effective_date = CONVERT(datetime, CONVERT(varchar(10), @effective_date, 101))
    UPDATE provider_networks SET term_date = dateadd(day, -1, @effective_date)
    WHERE provider_id = @provider_id AND plan_id = @plan_id AND term_date IS NULL
    IF @@error <> 0 BEGIN RAISERROR 51190 'Network term failed' RETURN -1 END
    INSERT INTO provider_networks (provider_id, plan_id, network_tier, par_status, effective_date)
    VALUES (@provider_id, @plan_id, @network_tier, @par_status, @effective_date)
    IF @@error <> 0 BEGIN RAISERROR 51191 'Network insert failed' RETURN -2 END
    SET @network_id = @@identity
    SELECT @network_id AS network_id
    RETURN 0
END
GO

CREATE PROCEDURE sp_submit_authorization
    @member_id int, @provider_id int, @plan_id int, @proc_code varchar(10), @units int, @auth_date datetime
AS
BEGIN
    DECLARE @rc int, @auth_id int, @auth_number varchar(20), @expire datetime
    EXEC @rc = sp_check_eligibility @member_id, @auth_date IF @rc <> 0 RETURN @rc
    SET @auth_date = CONVERT(datetime, CONVERT(varchar(10), @auth_date, 101))
    SET @expire = dateadd(day, 90, @auth_date)
    SET @auth_number = 'AUTH' + CONVERT(varchar(12), datediff(second, '01/01/2020', getdate()))
    INSERT INTO authorizations (auth_number, member_id, provider_id, plan_id, proc_code, units_authorized, auth_status, auth_date, expire_date)
    VALUES (@auth_number, @member_id, @provider_id, @plan_id, @proc_code, @units, 'P', @auth_date, @expire)
    IF @@error <> 0 BEGIN RAISERROR 51200 'Auth insert failed' RETURN -1 END
    SET @auth_id = @@identity
    SELECT @auth_id AS auth_id, @auth_number AS auth_number
    RETURN 0
END
GO

CREATE PROCEDURE sp_approve_authorization @auth_id int, @approved_by varchar(30)
AS
BEGIN
    DECLARE @status char(1)
    SELECT @status = auth_status FROM authorizations WHERE auth_id = @auth_id
    IF @@error <> 0 OR @status IS NULL BEGIN RAISERROR 51210 'Auth not found' RETURN -1 END
    IF @status <> 'P' BEGIN RAISERROR 51211 'Not pending' RETURN 1 END
    UPDATE authorizations SET auth_status = 'A', approved_by = @approved_by WHERE auth_id = @auth_id
    IF @@error <> 0 BEGIN RAISERROR 51212 'Approve failed' RETURN -2 END
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id)
    VALUES ('authorizations', @auth_id, 'U', 'P', 'A', @approved_by)
    IF @@error <> 0 BEGIN RAISERROR 51213 'Approve audit failed' RETURN -3 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_deny_authorization @auth_id int, @denial_reason varchar(255), @denied_by varchar(30)
AS
BEGIN
    DECLARE @status char(1)
    SELECT @status = auth_status FROM authorizations WHERE auth_id = @auth_id
    IF @@error <> 0 OR @status IS NULL BEGIN RAISERROR 51220 'Auth not found' RETURN -1 END
    UPDATE authorizations SET auth_status = 'D', denial_reason = @denial_reason, approved_by = @denied_by WHERE auth_id = @auth_id
    IF @@error <> 0 BEGIN RAISERROR 51221 'Deny failed' RETURN -2 END
    INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id)
    VALUES ('authorizations', @auth_id, 'U', @status, 'D', @denied_by)
    IF @@error <> 0 BEGIN RAISERROR 51222 'Deny audit failed' RETURN -3 END
    RETURN 0
END
GO

CREATE PROCEDURE sp_manage_enrollment
    @member_id int, @plan_id int, @action char(1), @effective_date datetime, @user_id varchar(30)
AS
BEGIN
    DECLARE @elig_id int
    SET @effective_date = CONVERT(datetime, CONVERT(varchar(10), @effective_date, 101))
    IF @action = 'E' BEGIN
        UPDATE member_eligibility SET term_date = dateadd(day, -1, @effective_date), eligibility_status = 'T'
        WHERE member_id = @member_id AND plan_id = @plan_id AND term_date IS NULL
        IF @@error <> 0 BEGIN RAISERROR 51230 'Term failed' RETURN -1 END
        UPDATE members SET term_date = @effective_date, member_status = 'T' WHERE member_id = @member_id
        IF @@error <> 0 BEGIN RAISERROR 51231 'Member term failed' RETURN -2 END
    END
    ELSE IF @action = 'A' BEGIN
        INSERT INTO member_eligibility (member_id, plan_id, effective_date, eligibility_status)
        VALUES (@member_id, @plan_id, @effective_date, 'A')
        IF @@error <> 0 BEGIN RAISERROR 51232 'Enroll failed' RETURN -3 END
        SET @elig_id = @@identity
        UPDATE members SET plan_id = @plan_id, member_status = 'A', term_date = NULL WHERE member_id = @member_id
        IF @@error <> 0 BEGIN RAISERROR 51233 'Member update failed' RETURN -4 END
        INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id)
        VALUES ('member_eligibility', @elig_id, 'I', CONVERT(varchar(10), @plan_id), @user_id)
        IF @@error <> 0 BEGIN RAISERROR 51234 'Enroll audit failed' RETURN -5 END
    END
    ELSE BEGIN RAISERROR 51235 'Invalid action' RETURN 1 END
    RETURN 0
END
GO
