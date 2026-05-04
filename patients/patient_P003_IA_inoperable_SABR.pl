% Patient P003 — Stage IA NSCLC (Peripheral, T1 N0 M0), INOPERABLE
% Scenario: High surgical risk, poor lung function — should receive SABR/SBRT
% Demonstrates: Rule 6 (Non-Surgical Pathway — SABR preferred)

:- dynamic patient_id/1.
:- dynamic tumor_size_cm/1.
:- dynamic tumor_location/1.
:- dynamic lymph_node_status/1.
:- dynamic metastasis/1.
:- dynamic mediastinal_node_status/1.
:- dynamic operability_status/1.
:- dynamic performance_status/1.
:- dynamic biopsy_result/1.
:- dynamic pft_done/1.
:- dynamic fdg_pet_ct_done/1.
:- dynamic bronchoscopy_done/1.
:- dynamic biopsy_confirmed/1.
:- dynamic prior_treatment/1.
:- dynamic treatment_response/1.
:- dynamic staging_timestamp/1.
:- dynamic treatment_modality_preference/1.

patient_id('P003').
tumor_size_cm(2.8).
tumor_location(peripheral).
lymph_node_status(none).
metastasis(absent).
mediastinal_node_status(negative).
operability_status(inoperable).
performance_status(2).
biopsy_result(confirmed_malignant).
pft_done(true).
fdg_pet_ct_done(true).
bronchoscopy_done(true).
biopsy_confirmed(true).
prior_treatment(none).
treatment_response(not_assessed).
staging_timestamp('2026-05-03T12:15:00').
treatment_modality_preference(sabr).
