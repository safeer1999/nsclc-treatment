% Patient P007 — Stage IA Post-Surgical with Complete Response
% Scenario: Had surgery (lobectomy + lymph node dissection), complete response
% Demonstrates: Post-treatment pathway → Active Surveillance (Rule 5 follow-up → NSCL-17)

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

patient_id('P007').
tumor_size_cm(2.5).
tumor_location(peripheral).
lymph_node_status(none).
metastasis(absent).
mediastinal_node_status(negative).
operability_status(operable).
performance_status(1).
biopsy_result(confirmed_malignant).
pft_done(true).
fdg_pet_ct_done(true).
bronchoscopy_done(true).
biopsy_confirmed(true).
prior_treatment(surgical_resection).
treatment_response(complete).
staging_timestamp('2026-05-03T13:15:00').
treatment_modality_preference(sabr).

% NOTE: prior_treatment = surgical_resection, treatment_response = complete
%       Expected: Plan = active_surveillance_post_surgery (Rule 5 follow-up → NSCL-17)
