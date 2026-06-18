/*
 * File:        05_seed_data.sql
 * Purpose:     Core operational seed data (requires 06_reference_data for lookup FKs on claims)
 * Platform:    SAP Sybase ASE 15.7
 */

/* Plans */
INSERT INTO plans (plan_code, plan_name, plan_type, effective_date, copay_amount, deductible_amount, max_out_of_pocket)
VALUES ('HMO-GOLD', 'MedCore HMO Gold', 'M', '01/01/2020', 25.00, 500.00, 5000.00)
GO
INSERT INTO plans (plan_code, plan_name, plan_type, effective_date, copay_amount, deductible_amount, max_out_of_pocket)
VALUES ('PPO-SILV', 'MedCore PPO Silver', 'P', '01/01/2020', 40.00, 1000.00, 7500.00)
GO
INSERT INTO plans (plan_code, plan_name, plan_type, effective_date, copay_amount, deductible_amount, max_out_of_pocket)
VALUES ('EPO-BRON', 'MedCore EPO Bronze', 'E', '01/01/2021', 50.00, 2000.00, 8500.00)
GO

/* Providers */
INSERT INTO providers (npi, tax_id, provider_name, provider_type, specialty_code, city, state_code, zip_code, effective_date)
VALUES ('1234567890', '12-3456789', 'Metro General Hospital', 'F', 'GEN', 'Chicago', 'IL', '60601', '01/01/2019')
GO
INSERT INTO providers (npi, tax_id, provider_name, provider_type, specialty_code, city, state_code, zip_code, effective_date)
VALUES ('9876543210', '98-7654321', 'Lakeview Family Practice', 'P', 'FAM', 'Chicago', 'IL', '60614', '01/01/2019')
GO
INSERT INTO providers (npi, tax_id, provider_name, provider_type, specialty_code, city, state_code, zip_code, effective_date)
VALUES ('1122334455', '11-2233445', 'Advanced Orthopedics LLC', 'P', 'ORT', 'Evanston', 'IL', '60201', '03/01/2020')
GO
INSERT INTO providers (npi, tax_id, provider_name, provider_type, specialty_code, city, state_code, zip_code, effective_date)
VALUES ('5566778899', '55-6677889', 'Northside Imaging Center', 'F', 'RAD', 'Skokie', 'IL', '60076', '06/01/2020')
GO

/* Provider networks */
INSERT INTO provider_networks (provider_id, plan_id, network_tier, par_status, effective_date, contract_rate_pct)
VALUES (1, 1, 'P', 'Y', '01/01/2020', 100.00)
GO
INSERT INTO provider_networks (provider_id, plan_id, network_tier, par_status, effective_date, contract_rate_pct)
VALUES (2, 1, 'P', 'Y', '01/01/2020', 95.00)
GO
INSERT INTO provider_networks (provider_id, plan_id, network_tier, par_status, effective_date, contract_rate_pct)
VALUES (2, 2, 'P', 'Y', '01/01/2020', 90.00)
GO
INSERT INTO provider_networks (provider_id, plan_id, network_tier, par_status, effective_date, contract_rate_pct)
VALUES (3, 2, 'S', 'Y', '03/01/2020', 85.00)
GO

/* Members (SSN stored as varbinary placeholder) */
INSERT INTO members (member_number, ssn, last_name, first_name, date_of_birth, gender, city, state_code, zip_code, plan_id, enroll_date)
VALUES ('M100001', 0x010203040506, 'Johnson', 'Alice', '03/15/1985', 'F', 'Chicago', 'IL', '60601', 1, '01/01/2020')
GO
INSERT INTO members (member_number, ssn, last_name, first_name, date_of_birth, gender, city, state_code, zip_code, plan_id, enroll_date)
VALUES ('M100002', 0x0A0B0C0D0E0F, 'Smith', 'Robert', '07/22/1978', 'M', 'Evanston', 'IL', '60201', 2, '01/01/2020')
GO
INSERT INTO members (member_number, ssn, last_name, first_name, date_of_birth, gender, city, state_code, zip_code, plan_id, enroll_date)
VALUES ('M100003', 0xAABBCCDDEEFF, 'Martinez', 'Maria', '11/08/1992', 'F', 'Skokie', 'IL', '60076', 1, '06/01/2021')
GO
INSERT INTO members (member_number, ssn, last_name, first_name, date_of_birth, gender, city, state_code, zip_code, plan_id, enroll_date)
VALUES ('M100004', 0x112233445566, 'Chen', 'David', '01/30/1965', 'M', 'Chicago', 'IL', '60614', 3, '01/01/2022')
GO
INSERT INTO members (member_number, ssn, last_name, first_name, date_of_birth, gender, city, state_code, zip_code, plan_id, enroll_date)
VALUES ('M100005', 0xFFEEDDCCBBAA, 'Williams', 'Sarah', '09/12/1988', 'F', 'Chicago', 'IL', '60601', 2, '03/01/2022')
GO

/* Member eligibility / enrollments */
INSERT INTO member_eligibility (member_id, plan_id, coverage_type, effective_date, group_number, eligibility_status)
VALUES (1, 1, 'M', '01/01/2020', 'GRP-ACME-01', 'A')
GO
INSERT INTO member_eligibility (member_id, plan_id, coverage_type, effective_date, group_number, eligibility_status)
VALUES (2, 2, 'M', '01/01/2020', 'GRP-ACME-02', 'A')
GO
INSERT INTO member_eligibility (member_id, plan_id, coverage_type, effective_date, group_number, eligibility_status)
VALUES (3, 1, 'M', '06/01/2021', 'GRP-ACME-01', 'A')
GO
INSERT INTO member_eligibility (member_id, plan_id, coverage_type, effective_date, group_number, eligibility_status)
VALUES (4, 3, 'M', '01/01/2022', 'GRP-BETA-01', 'A')
GO
INSERT INTO member_eligibility (member_id, plan_id, coverage_type, effective_date, group_number, eligibility_status)
VALUES (5, 2, 'M', '03/01/2022', 'GRP-ACME-02', 'A')
GO

/* Fee schedules */
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (1, '99213', 125.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (1, '99214', 185.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (1, '80053', 45.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (2, '99213', 110.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (2, '27447', 8500.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (2, '73721', 450.00, '01/01/2020', 'seed')
GO
INSERT INTO fee_schedules (plan_id, proc_code, fee_amount, effective_date, created_by)
VALUES (3, '99213', 95.00, '01/01/2021', 'seed')
GO

/* Authorizations */
INSERT INTO authorizations (auth_number, member_id, provider_id, plan_id, proc_code, units_authorized, units_used, auth_status, auth_date, expire_date, approved_by)
VALUES ('AUTH20240001', 2, 3, 2, '27447', 1, 0, 'A', '01/15/2024', '04/15/2024', 'auth_clerk')
GO
INSERT INTO authorizations (auth_number, member_id, provider_id, plan_id, proc_code, units_authorized, units_used, auth_status, auth_date, expire_date)
VALUES ('AUTH20240002', 1, 4, 1, '73721', 2, 0, 'P', '02/01/2024', '05/01/2024')
GO
INSERT INTO authorizations (auth_number, member_id, provider_id, plan_id, proc_code, units_authorized, units_used, auth_status, auth_date, expire_date, approved_by)
VALUES ('AUTH20240003', 5, 2, 2, '99214', 4, 1, 'A', '03/10/2024', '06/10/2024', 'auth_clerk')
GO
