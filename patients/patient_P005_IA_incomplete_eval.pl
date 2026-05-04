% Patient P005 — Stage IA with INCOMPLETE EVALUATION
% Scenario: Meets T1 N0 M0 peripheral criteria but missing mediastinal assessment and operability assessment
% Demonstrates: Rule 2 & Rule 4 (Pretreatment Evaluation Guards + Operability Assessment required)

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

patient_id('P005').
tumor_size_cm(3.0).
tumor_location(peripheral).
lymph_node_status(none).
metastasis(absent).
performance_status(1).
biopsy_result(confirmed_malignant).
pft_done(true).
fdg_pet_ct_done(true).
bronchoscopy_done(true).
biopsy_confirmed(false).
prior_treatment(none).
treatment_response(not_assessed).
staging_timestamp('2026-05-03T12:45:00').
treatment_modality_preference(sabr).

% NOTE: mediastinal_node_status and operability_status are MISSING
%       System should request mediastinal_node_assessment_required
%       System should request operability_assessment_required
