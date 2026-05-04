% Patient P006 — Stage II NSCLC (NOT Stage IA — tumor too large)
% Scenario: 4.5 cm tumor (exceeds T1 ≤3cm limit) with no lymph nodes
% Demonstrates: Different staging pathway — does NOT trigger IA-specific rules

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

patient_id('P006').
tumor_size_cm(4.5).
tumor_location(central).
lymph_node_status(none).
metastasis(absent).
mediastinal_node_status(negative).
operability_status(operable).
performance_status(1).
biopsy_result(confirmed_malignant).
pft_done(true).
fdg_pet_ct_done(true).
bronchoscopy_done(false).
biopsy_confirmed(true).
prior_treatment(none).
treatment_response(not_assessed).
staging_timestamp('2026-05-03T13:00:00').
treatment_modality_preference(sabr).

% NOTE: Tumor size = 4.5 cm (exceeds ≤3 cm limit) + central location
%       Expected: Stage II (node-negative but tumor > 3cm)
%       Expected: Does NOT qualify for Stage IA pathway
