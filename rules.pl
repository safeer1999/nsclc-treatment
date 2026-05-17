% =============================================================================
% rules.pl — Clinical Staging and Treatment Rules
% =============================================================================
% All reasoning logic lives here. This file is STATELESS — it never asserts
% or retracts facts. It only defines rules that derive conclusions from
% whatever facts are currently loaded in the knowledge base.
%
% SECTIONS:
%   1. Staging Rules       — derive cancer_stage/1 from patient facts
%   2. Evaluation Guards   — detect when data is missing or inconsistent
%   3. Treatment Rules     — derive treatment_plan/1 from stage + patient context
%   4. Restaging Trigger   — detect when new facts change the stage
%   5. Explanation Hooks   — record why a conclusion was reached
% =============================================================================


% =============================================================================
% SECTION 1: STAGING RULES (TNM-based with Stage IA specificity)
% =============================================================================
% Rules are ordered most-to-least severe. The first matching rule wins
% because main.pl queries with once/1.
%
% Implements NCCN Guidelines v5.2026 for NSCLC Stage IA classification.
% Stage IA is defined by: T1 (≤3cm), N0 (no regional nodes), M0 (no metastasis),
% located peripherally (outer third of lung).
%
% cancer_stage(?Stage)
%   Stage ∈ {stage_ia_peripheral, stage_ib, stage_i_central, stage_ii,
%            stage_iib, stage_iiia, stage_iv, unstaged}
% =============================================================================

% Helper: safe predicate calls for optional facts used by newer pathways.
safe_call(Goal) :-
    catch(call(Goal), _, fail).

% Helper: T category derived from tumor size.
t_category(t1) :-
    tumor_size_cm(Size),
    Size =< 3.

t_category(t2a) :-
    tumor_size_cm(Size),
    Size > 3,
    Size =< 4.

t_category(t2b) :-
    tumor_size_cm(Size),
    Size > 4,
    Size =< 5.

t_category(t3) :-
    tumor_size_cm(Size),
    Size > 5,
    Size =< 7.

% Helper: normalized nodal categories used by Stage IB/I/II/IIB/IIIA pathway.
n_category(n0) :-
    lymph_node_status(none).

n_category(n1) :-
    lymph_node_status(regional).

n_category(n2_or_n3) :-
    lymph_node_status(extensive).

% If mediastinal sampling is explicitly positive, treat as N2/N3-equivalent.
n_category(n2_or_n3) :-
    safe_call(mediastinal_node_status(positive)).

% Helper: stages covered by Stage IB/I/II/IIB/IIIA pathway.
stage1b_pathway_stage(Stage) :-
    memberchk(Stage, [stage_ib, stage_i_central, stage_ii, stage_iib, stage_iiia]).

in_stage1b_pathway :-
    once(cancer_stage(Stage)),
    stage1b_pathway_stage(Stage).

% Stage IV — any distant metastasis
cancer_stage(stage_iv) :-
    metastasis(present).

% Stage IA (Peripheral T1, N0) — NCCN v5.2026
% Rule 1: Entry Condition
cancer_stage(stage_ia_peripheral) :-
    tumor_size_cm(Size),
    Size =< 3,
    lymph_node_status(none),
    metastasis(absent),
    tumor_location(peripheral).

% Stage IIIA — T3, N1
cancer_stage(stage_iiia) :-
    metastasis(absent),
    t_category(t3),
    n_category(n1).

% Stage IIB — T1 with N2a-equivalent (modeled as N2/N3), or T3 N0
cancer_stage(stage_iib) :-
    metastasis(absent),
    t_category(t1),
    n_category(n2_or_n3).

cancer_stage(stage_iib) :-
    metastasis(absent),
    t_category(t3),
    n_category(n0).

% Stage II — T1/T2a/T2b with N1, or T2b N0
cancer_stage(stage_ii) :-
    metastasis(absent),
    n_category(n1),
    ( t_category(t1)
    ; t_category(t2a)
    ; t_category(t2b)
    ).

cancer_stage(stage_ii) :-
    metastasis(absent),
    t_category(t2b),
    n_category(n0).

% Stage IB — Peripheral T2a, N0
cancer_stage(stage_ib) :-
    metastasis(absent),
    t_category(t2a),
    n_category(n0),
    tumor_location(peripheral).

% Stage I (central) — Central T1-T2a, N0
cancer_stage(stage_i_central) :-
    metastasis(absent),
    n_category(n0),
    tumor_location(central),
    ( t_category(t1)
    ; t_category(t2a)
    ).

% Fallback: cannot determine stage without sufficient data
cancer_stage(unstaged) :-
    \+ tumor_size_cm(_).
cancer_stage(unstaged) :-
    \+ lymph_node_status(_).
cancer_stage(unstaged) :-
    \+ metastasis(_).
cancer_stage(unstaged) :-
    \+ tumor_location(_).


% =============================================================================
% SECTION 2: EVALUATION GUARDS
% =============================================================================
% These predicates fire when required information is absent or pending.
% The orchestrator checks these BEFORE attempting to derive a treatment plan.
% Each clause names what is specifically missing.
%
% evaluation_required(?Reason)
% =============================================================================

% General evaluations
evaluation_required(biopsy_needed) :-
    \+ biopsy_result(confirmed_malignant).

evaluation_required(imaging_required) :-
    \+ tumor_size_cm(_).

evaluation_required(tumor_location_required) :-
    \+ tumor_location(_).

evaluation_required(nodal_assessment_required) :-
    \+ lymph_node_status(_).

evaluation_required(metastasis_workup_required) :-
    \+ metastasis(_).

evaluation_required(performance_reassessment) :-
    \+ performance_status(_).

% Stage IA specific evaluations (Rule 2: Pretreatment Evaluation)
evaluation_required(pulmonary_function_tests_required) :-
    once(cancer_stage(stage_ia_peripheral)),
    \+ pft_done(true).

evaluation_required(fdg_pet_ct_required) :-
    once(cancer_stage(stage_ia_peripheral)),
    \+ fdg_pet_ct_done(true).

evaluation_required(bronchoscopy_required) :-
    once(cancer_stage(stage_ia_peripheral)),
    \+ bronchoscopy_done(true).

evaluation_required(mediastinal_node_assessment_required) :-
    once(cancer_stage(stage_ia_peripheral)),
    \+ mediastinal_node_status(_).

evaluation_required(operability_assessment_required) :-
    once(cancer_stage(stage_ia_peripheral)),
    \+ operability_status(_).

% Stage IB / I / II / IIB / IIIA pretreatment evaluations (Rule 2)
evaluation_required(perioperative_systemic_therapy_evaluation_required) :-
    in_stage1b_pathway,
    \+ safe_call(perioperative_systemic_therapy_evaluated(true)).

evaluation_required(egfr_testing_required) :-
    in_stage1b_pathway,
    \+ safe_call(biomarker_egfr_tested(true)).

evaluation_required(alk_testing_required) :-
    in_stage1b_pathway,
    \+ safe_call(biomarker_alk_tested(true)).

evaluation_required(pdl1_testing_required) :-
    in_stage1b_pathway,
    \+ safe_call(biomarker_pdl1_tested(true)).

evaluation_required(pulmonary_function_tests_required) :-
    in_stage1b_pathway,
    \+ pft_done(true).

evaluation_required(bronchoscopy_required) :-
    in_stage1b_pathway,
    \+ bronchoscopy_done(true).

evaluation_required(pathologic_lymph_node_evaluation_required) :-
    in_stage1b_pathway,
    \+ safe_call(pathologic_lymph_node_evaluation_done(true)).

evaluation_required(fdg_pet_ct_required) :-
    in_stage1b_pathway,
    \+ fdg_pet_ct_done(true).

evaluation_required(brain_mri_required) :-
    once(cancer_stage(Stage)),
    memberchk(Stage, [stage_ii, stage_iiia]),
    \+ safe_call(brain_mri_done(true)).

evaluation_required(restaging_after_treatment) :-
    prior_treatment(T),
    T \= none,
    treatment_response(not_assessed).


% =============================================================================
% SECTION 3: TREATMENT RULES
% =============================================================================
% Treatment is only derived when:
%   (a) no evaluation is required, AND
%   (b) a valid stage is determined
%
% Rule 3: Mediastinal Node Assessment — if positive, patient is upstaged
% Rule 4: Operability Assessment
% Rule 5: Surgical Pathway (operable, mediastinal nodes negative)
% Rule 6: Non-Surgical Pathway (inoperable, SABR/SBRT preferred)
%
% treatment_plan(?Plan)
%   Plan ∈ atom describing the recommended pathway
% =============================================================================

% Guard: block treatment derivation if evaluation is pending
treatment_plan(pending_evaluation(Reason)) :-
    evaluation_required(Reason),
    !.

% Post-treatment surveillance — check BEFORE initiating new treatment
% Post-surgical Stage IA: Proceed to surveillance (NSCL-17)
treatment_plan(active_surveillance_post_surgery) :-
    once(cancer_stage(stage_ia_peripheral)),
    prior_treatment(surgical_resection),
    treatment_response(complete).

% Post-radiation Stage IA: Proceed to surveillance (NSCL-17)
treatment_plan(active_surveillance_post_radiation) :-
    once(cancer_stage(stage_ia_peripheral)),
    prior_treatment(sabr_therapy),
    treatment_response(complete).

% Rule 3 & 4: Stage IA — Mediastinal nodes positive → upstage and exit pathway
treatment_plan(upstage_to_iiib_iiic_mediastinal_nodes_positive) :-
    once(cancer_stage(stage_ia_peripheral)),
    mediastinal_node_status(positive).

% Rule 4 & 5: Stage IA — Operable → Surgical resection (lobectomy + lymph node dissection)
treatment_plan(surgical_resection_lobectomy_with_lymph_node_dissection) :-
    once(cancer_stage(stage_ia_peripheral)),
    mediastinal_node_status(negative),
    operability_status(operable).

% Rule 6: Stage IA — SABR preferred for confirmed inoperable cases
treatment_plan(stereotactic_ablative_radiotherapy_sabr) :-
    once(cancer_stage(stage_ia_peripheral)),
    mediastinal_node_status(negative),
    operability_status(inoperable),
    biopsy_confirmed(true),
    \+ treatment_modality_preference(igta).

% Rule 6: Stage IA — Alternative: Image-Guided Thermal Ablation (IGTA)
treatment_plan(image_guided_thermal_ablation_igta_select_patients) :-
    once(cancer_stage(stage_ia_peripheral)),
    mediastinal_node_status(negative),
    operability_status(inoperable),
    biopsy_confirmed(true),
    treatment_modality_preference(igta).

% Rule 6: Stage IA — Inoperable/high-risk/declines → Multidisciplinary evaluation required (if not yet confirmed)
treatment_plan(multidisciplinary_team_evaluation_required_for_biopsy_approach) :-
    once(cancer_stage(stage_ia_peripheral)),
    mediastinal_node_status(negative),
    operability_status(inoperable),
    \+ biopsy_confirmed(true).

% Rule 3: Stage IB / I / II / IIB / IIIA — N2/N3 nodes upstage and exit pathway
treatment_plan(upstage_to_nscl8_or_nscl13_n2_n3_nodes) :-
    in_stage1b_pathway,
    n_category(n2_or_n3).

% Rule 6b-i: For N1 operable patients, neoadjuvant systemic therapy is a preferred option
treatment_plan(neoadjuvant_systemic_therapy_then_surgery) :-
    in_stage1b_pathway,
    n_category(n1),
    operability_status(operable),
    safe_call(perioperative_systemic_therapy_evaluated(true)).

% Rule 5: Operable with N0/N1 — surgical resection + nodal dissection
treatment_plan(surgical_resection_with_lymph_node_dissection_after_perioperative_evaluation) :-
    in_stage1b_pathway,
    n_category(N),
    memberchk(N, [n0, n1]),
    operability_status(operable).

% Rule 5 post-surgical branch: pathologic N0 in high-risk Stage II -> consider adjuvant therapy then surveillance
treatment_plan(adjuvant_systemic_therapy_consideration_then_surveillance_high_risk_stage_ii) :-
    once(cancer_stage(stage_ii)),
    prior_treatment(surgical_resection),
    safe_call(pathologic_node_status(n0)).

% Rule 5 post-surgical branch: pathologic N1 -> NSCL-10
treatment_plan(refer_to_nscl10_post_surgery_pathologic_n1) :-
    in_stage1b_pathway,
    prior_treatment(surgical_resection),
    safe_call(pathologic_node_status(n1)).

% Rule 6: non-surgical pathway requires multidisciplinary review if biopsy is not yet confirmed
treatment_plan(multidisciplinary_team_evaluation_required_stage1b_non_surgical) :-
    in_stage1b_pathway,
    n_category(N),
    memberchk(N, [n0, n1]),
    operability_status(inoperable),
    \+ biopsy_confirmed(true).

% Rule 6b: Medically inoperable with N1 follows the mediastinal-biopsy pathway (NSCL-10)
treatment_plan(definitive_concurrent_chemoradiation_nscl10) :-
    in_stage1b_pathway,
    n_category(n1),
    operability_status(inoperable),
    biopsy_confirmed(true).

% Post-chemoradiation consolidation: choose durvalumab vs osimertinib based on EGFR driver status
% Applies after definitive concurrent (or sequential) chemoradiation for N1/N2 disease
treatment_plan(consolidation_durvalumab_after_chemoradiation) :-
    in_stage1b_pathway,
    n_category(N),
    memberchk(N, [n1, n2_or_n3]),
    safe_call(prior_treatment(definitive_concurrent_chemoradiation)),
    safe_call(biomarker_egfr_tested(true)),
    \+ safe_call(biomarker_egfr_exon19_or_l858r(true)).

treatment_plan(consolidation_osimertinib_after_chemoradiation) :-
    in_stage1b_pathway,
    n_category(N),
    memberchk(N, [n1, n2_or_n3]),
    safe_call(prior_treatment(definitive_concurrent_chemoradiation)),
    safe_call(biomarker_egfr_exon19_or_l858r(true)).

% Rule 6: SABR preferred when feasible (applies to N0 non-surgical cases)
treatment_plan(definitive_sabr_then_surveillance) :-
    in_stage1b_pathway,
    n_category(n0),
    operability_status(inoperable),
    biopsy_confirmed(true),
    \+ safe_call(sabr_feasible(false)).

% Rule 6 fallback: if SABR not feasible -> definitive RT or concurrent chemoradiation (applies to N0)
treatment_plan(definitive_rt_or_concurrent_chemoradiation_then_surveillance) :-
    in_stage1b_pathway,
    n_category(n0),
    operability_status(inoperable),
    biopsy_confirmed(true),
    safe_call(sabr_feasible(false)).

% Fallback for unstaged patients
treatment_plan(no_plan_determinable) :-
    once(cancer_stage(unstaged)).


% =============================================================================
% SECTION 4: RESTAGING TRIGGER
% =============================================================================
% Used by the orchestrator to detect whether new input has changed the stage.
% Call stage_changed/2 by passing the stage recorded BEFORE the update.
%
% stage_changed(+PreviousStage, -NewStage)
% =============================================================================

stage_changed(PreviousStage, NewStage) :-
    once(cancer_stage(NewStage)),
    NewStage \= PreviousStage.


% =============================================================================
% SECTION 5: EXPLANATION HOOKS
% =============================================================================
% why_stage/2 provides a human-readable rationale for the derived stage.
% Useful for audit trails and clinical documentation.
%
% why_stage(+Stage, -Explanation)
% =============================================================================

why_stage(stage_ia_peripheral, 'Peripheral T1 tumor (≤3cm), N0 (no regional nodes), M0 (no metastasis) — NCCN v5.2026 Stage IA') :-
    tumor_size_cm(Size), Size =< 3,
    lymph_node_status(none),
    metastasis(absent),
    tumor_location(peripheral).

why_stage(stage_ib, 'Peripheral T2a tumor (>3cm to ≤4cm), N0, M0 — Stage IB') :-
    metastasis(absent),
    t_category(t2a),
    n_category(n0),
    tumor_location(peripheral).

why_stage(stage_i_central, 'Central T1-T2a tumor with N0 and M0 — Stage I (central)') :-
    metastasis(absent),
    n_category(n0),
    tumor_location(central),
    ( t_category(t1)
    ; t_category(t2a)
    ).

why_stage(stage_ii, 'T1-T2b with N1, or T2b with N0, no metastasis — Stage II') :-
    metastasis(absent),
    ( ( n_category(n1), (t_category(t1); t_category(t2a); t_category(t2b)) )
    ; ( n_category(n0), t_category(t2b) )
    ).

why_stage(stage_iib, 'T1 with N2a-equivalent or T3 with N0, no metastasis — Stage IIB') :-
    metastasis(absent),
    ( ( t_category(t1), n_category(n2_or_n3) )
    ; ( t_category(t3), n_category(n0) )
    ).

why_stage(stage_iiia, 'T3 with N1 nodal involvement, no metastasis — Stage IIIA') :-
    metastasis(absent),
    t_category(t3),
    n_category(n1).

why_stage(stage_iv, 'Distant metastasis present (M1)') :-
    metastasis(present).

why_stage(unstaged, 'Insufficient data to determine stage').
