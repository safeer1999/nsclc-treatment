% Patient P012 — Stage IIB (T1 with N2/N3-equivalent), upstage branch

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
:- dynamic perioperative_systemic_therapy_evaluated/1.
:- dynamic biomarker_egfr_tested/1.
:- dynamic biomarker_alk_tested/1.
:- dynamic biomarker_pdl1_tested/1.
:- dynamic pathologic_lymph_node_evaluation_done/1.
:- dynamic brain_mri_done/1.
:- dynamic sabr_feasible/1.

patient_id('P012').
tumor_size_cm(2.1).
tumor_location(peripheral).
lymph_node_status(extensive).
metastasis(absent).
mediastinal_node_status(positive).
operability_status(operable).
performance_status(1).
biopsy_result(confirmed_malignant).
pft_done(true).
fdg_pet_ct_done(true).
bronchoscopy_done(true).
biopsy_confirmed(true).
prior_treatment(none).
treatment_response(not_assessed).
staging_timestamp('2026-05-03T19:15:00').
perioperative_systemic_therapy_evaluated(true).
biomarker_egfr_tested(true).
biomarker_alk_tested(true).
biomarker_pdl1_tested(true).
pathologic_lymph_node_evaluation_done(true).
brain_mri_done(true).
sabr_feasible(true).
