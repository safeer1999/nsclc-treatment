% Patient P008 — Stage IA NSCLC, INOPERABLE, Prefers IGTA
% Scenario: High surgical risk, eligible for either SABR or Image-Guided Thermal Ablation
% Demonstrates: Rule 6 (Non-Surgical Pathway) with IGTA modality preference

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

patient_id('P008').
tumor_size_cm(2.2).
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
staging_timestamp('2026-05-03T13:30:00').
treatment_modality_preference(igta).

% NOTE: treatment_modality_preference = igta (not sabr)
%       Expected: Plan = image_guided_thermal_ablation_igta_select_patients (Rule 6 alternative)
