/*
 * File:        06_reference_data.sql
 * Purpose:     Lookup and code reference data
 * Platform:    SAP Sybase ASE 15.7
 */

/* Claim statuses */
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('PE', 'Pending', 'N', 1)
GO
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('RV', 'In Review', 'N', 2)
GO
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('AD', 'Adjudicated', 'N', 3)
GO
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('PD', 'Paid', 'Y', 4)
GO
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('DN', 'Denied', 'Y', 5)
GO
INSERT INTO ref_claim_status (status_code, status_desc, is_terminal, sort_order) VALUES ('VD', 'Voided', 'Y', 6)
GO

/* Claim types */
INSERT INTO ref_claim_type (type_code, type_desc, form_type) VALUES ('PR', 'Professional', 'CMS1500')
GO
INSERT INTO ref_claim_type (type_code, type_desc, form_type) VALUES ('IN', 'Institutional', 'UB04')
GO
INSERT INTO ref_claim_type (type_code, type_desc, form_type) VALUES ('DM', 'Dental', 'ADA')
GO
INSERT INTO ref_claim_type (type_code, type_desc, form_type) VALUES ('PH', 'Pharmacy', 'NCPDP')
GO

/* ICD-10 diagnosis codes */
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('J06.9', 'Acute upper respiratory infection', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('M54.5', 'Low back pain', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('E11.9', 'Type 2 diabetes mellitus', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('I10', 'Essential hypertension', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('Z00.00', 'General adult medical exam', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('S82.001A', 'Fracture right patella initial', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('K21.9', 'Gastro-esophageal reflux disease', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('F32.9', 'Major depressive disorder', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('J45.909', 'Unspecified asthma uncomplicated', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('N39.0', 'Urinary tract infection', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('R51.9', 'Headache unspecified', '01/01/2020', 'Y')
GO
INSERT INTO diagnosis_codes (diag_code, description, effective_date, is_valid_primary) VALUES ('M17.11', 'Primary osteoarthritis right knee', '01/01/2020', 'Y')
GO

/* CPT / procedure codes */
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('99213', 'Office visit established level 3', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('99214', 'Office visit established level 4', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('99203', 'Office visit new level 3', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('80053', 'Comprehensive metabolic panel', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('85025', 'Complete blood count', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('27447', 'Total knee arthroplasty', 'Y', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('73721', 'MRI lower extremity', 'Y', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('71046', 'Chest X-ray 2 views', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('93000', 'Electrocardiogram complete', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('36415', 'Routine venipuncture', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('97110', 'Therapeutic exercises', 'N', '01/01/2020')
GO
INSERT INTO procedure_codes (proc_code, description, requires_auth, effective_date) VALUES ('45378', 'Colonoscopy diagnostic', 'Y', '01/01/2020')
GO
