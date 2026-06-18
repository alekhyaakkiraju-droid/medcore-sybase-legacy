/*
 * File:        03_triggers.sql
 * Platform:    SAP Sybase ASE 15.7
 */

CREATE TRIGGER trg_claim_status_audit ON claims FOR UPDATE AS
BEGIN
    DECLARE @claim_id int, @old_status char(2), @new_status char(2)
    IF UPDATE(claim_status) BEGIN
        SELECT @claim_id = claim_id, @new_status = claim_status FROM inserted
        SELECT @old_status = claim_status FROM deleted
        IF @old_status <> @new_status BEGIN
            INSERT INTO audit_log (table_name, record_id, action_type, column_name, old_value, new_value, user_id)
            VALUES ('claims', @claim_id, 'U', 'claim_status', @old_status, @new_status, 'trigger')
            IF @@error <> 0 BEGIN RAISERROR 52001 'Claim status audit failed' END
        END
    END
END
GO

CREATE TRIGGER trg_claim_insert_validate ON claims FOR INSERT AS
BEGIN
    DECLARE @member_id int, @provider_id int, @plan_id int, @svc datetime
    SELECT @member_id = member_id, @provider_id = provider_id, @plan_id = plan_id, @svc = service_date FROM inserted
    IF @member_id IS NULL OR @provider_id IS NULL BEGIN
        RAISERROR 52010 'Claim insert missing required keys'
        ROLLBACK TRANSACTION
        RETURN
    END
    IF NOT EXISTS (SELECT 1 FROM member_eligibility e WHERE e.member_id = @member_id AND e.plan_id = @plan_id
        AND e.effective_date <= @svc AND (e.term_date IS NULL OR e.term_date >= @svc)) BEGIN
        RAISERROR 52011 'Member not eligible at insert'
        ROLLBACK TRANSACTION
    END
END
GO

CREATE TRIGGER trg_payment_audit ON payments FOR INSERT, UPDATE AS
BEGIN
    DECLARE @payment_id int, @amount decimal(12,2), @status char(1)
    SELECT @payment_id = payment_id, @amount = payment_amount, @status = payment_status FROM inserted
    INSERT INTO audit_log (table_name, record_id, action_type, new_value, user_id)
    VALUES ('payments', @payment_id, 'I', CONVERT(varchar(20), @amount), 'trg_payment_audit')
    IF @@error <> 0 BEGIN RAISERROR 52020 'Payment audit failed' END
END
GO

CREATE TRIGGER trg_authorization_expire ON authorizations FOR UPDATE AS
BEGIN
    DECLARE @auth_id int, @expire datetime, @status char(1)
    SELECT @auth_id = auth_id, @expire = expire_date, @status = auth_status FROM inserted
    IF @status = 'A' AND @expire < CONVERT(datetime, CONVERT(varchar(10), getdate(), 101)) BEGIN
        UPDATE authorizations SET auth_status = 'X' WHERE auth_id = @auth_id
        IF @@error <> 0 BEGIN RAISERROR 52030 'Auth expire update failed' END
        INSERT INTO audit_log (table_name, record_id, action_type, old_value, new_value, user_id)
        VALUES ('authorizations', @auth_id, 'U', 'A', 'X', 'trg_authorization_expire')
    END
END
GO

CREATE TRIGGER trg_member_eligibility_check ON member_eligibility FOR INSERT, UPDATE AS
BEGIN
    DECLARE @member_id int, @plan_id int, @eff datetime, @term datetime
    SELECT @member_id = member_id, @plan_id = plan_id, @eff = effective_date, @term = term_date FROM inserted
    IF @term IS NOT NULL AND @term < @eff BEGIN
        RAISERROR 52040 'Eligibility term before effective'
        ROLLBACK TRANSACTION
        RETURN
    END
    IF EXISTS (SELECT 1 FROM member_eligibility e WHERE e.member_id = @member_id AND e.plan_id = @plan_id
        AND e.eligibility_id <> (SELECT eligibility_id FROM inserted)
        AND e.effective_date <= ISNULL(@term, '12/31/2099')
        AND ISNULL(e.term_date, '12/31/2099') >= @eff) BEGIN
        RAISERROR 52041 'Overlapping eligibility period'
        ROLLBACK TRANSACTION
    END
END
GO
