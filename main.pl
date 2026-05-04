% =============================================================================
% main.pl — Entry Point for Cancer Staging & Treatment System
% =============================================================================
% This file is the ONLY file the orchestrator consults directly.
% It loads the rules and a specified patient file, then exposes a clean
% query interface that the Python orchestrator calls into.
%
% USAGE (from SWI-Prolog REPL or via pyswip):
%   ?- consult('main.pl').
%   ?- load_patient('patient_P001.pl').
%   ?- query_stage(Stage).
%   ?- query_plan(Plan).
%   ?- patient_summary.
% =============================================================================

:- use_module(library(lists)).

% Load rules (always required)
:- consult('rules.pl').

% Patient file is loaded dynamically by the orchestrator via load_patient/1.
% It is NOT hard-coded here so the same main.pl works for any patient.


% =============================================================================
% PATIENT LOADING
% =============================================================================

%% load_patient(+FilePath)
% Consult the given patient fact file. Called once per session by orchestrator.
load_patient(FilePath) :-
    consult(FilePath).


% =============================================================================
% CORE QUERY API
% =============================================================================
% These predicates are the only interface the orchestrator needs to call.
% All use once/1 to ensure a single deterministic answer.

%% query_stage(-Stage)
% Returns the single most appropriate stage given current facts.
query_stage(Stage) :-
    once(cancer_stage(Stage)).

%% query_plan(-Plan)
% Returns the recommended treatment plan (or a pending_evaluation term).
query_plan(Plan) :-
    once(treatment_plan(Plan)).

%% query_explanation(+Stage, -Explanation)
% Returns a human-readable explanation for why a stage was derived.
query_explanation(Stage, Explanation) :-
    once(why_stage(Stage, Explanation)).

%% query_evaluations(-Reasons)
% Returns a list of all currently required evaluations (may be empty).
query_evaluations(Reasons) :-
    findall(R, evaluation_required(R), Reasons).

%% query_stage_changed(+PreviousStage, -NewStage)
% Succeeds if the current stage differs from PreviousStage.
query_stage_changed(PreviousStage, NewStage) :-
    stage_changed(PreviousStage, NewStage).


% =============================================================================
% FACT MUTATION API
% =============================================================================
% These predicates let the orchestrator update individual facts safely.
% Each one retracts all previous values for that predicate before asserting.

%% update_tumor_size(+NewSize)
update_tumor_size(NewSize) :-
    retractall(tumor_size_cm(_)),
    assertz(tumor_size_cm(NewSize)).

%% update_lymph_node_status(+NewStatus)
% NewStatus ∈ {none, regional, extensive}
update_lymph_node_status(NewStatus) :-
    retractall(lymph_node_status(_)),
    assertz(lymph_node_status(NewStatus)).

%% update_metastasis(+NewStatus)
% NewStatus ∈ {absent, present}
update_metastasis(NewStatus) :-
    retractall(metastasis(_)),
    assertz(metastasis(NewStatus)).

%% update_performance_status(+NewPS)
% NewPS ∈ 0..4 (ECOG scale)
update_performance_status(NewPS) :-
    retractall(performance_status(_)),
    assertz(performance_status(NewPS)).

%% update_biopsy_result(+Result)
% Result ∈ {not_done, confirmed_malignant, benign}
update_biopsy_result(Result) :-
    retractall(biopsy_result(_)),
    assertz(biopsy_result(Result)).

%% update_prior_treatment(+Treatment)
update_prior_treatment(Treatment) :-
    retractall(prior_treatment(_)),
    assertz(prior_treatment(Treatment)).

%% update_treatment_response(+Response)
% Response ∈ {not_assessed, complete, partial, none}
update_treatment_response(Response) :-
    retractall(treatment_response(_)),
    assertz(treatment_response(Response)).

%% clear_pending_evaluations
% Remove all pending evaluation markers (e.g., after results are in).
clear_pending_evaluations :-
    retractall(pending_evaluation(_)).

%% update_tumor_location(+Location)
% Location ∈ {peripheral, central}
update_tumor_location(Location) :-
    retractall(tumor_location(_)),
    assertz(tumor_location(Location)).

%% update_mediastinal_node_status(+Status)
% Status ∈ {positive, negative}
update_mediastinal_node_status(Status) :-
    retractall(mediastinal_node_status(_)),
    assertz(mediastinal_node_status(Status)).

%% update_operability_status(+Status)
% Status ∈ {operable, inoperable}
update_operability_status(Status) :-
    retractall(operability_status(_)),
    assertz(operability_status(Status)).

%% update_pft_done(+Done)
% Done ∈ {true, false}
update_pft_done(Done) :-
    retractall(pft_done(_)),
    assertz(pft_done(Done)).

%% update_fdg_pet_ct_done(+Done)
% Done ∈ {true, false}
update_fdg_pet_ct_done(Done) :-
    retractall(fdg_pet_ct_done(_)),
    assertz(fdg_pet_ct_done(Done)).

%% update_bronchoscopy_done(+Done)
% Done ∈ {true, false}
update_bronchoscopy_done(Done) :-
    retractall(bronchoscopy_done(_)),
    assertz(bronchoscopy_done(Done)).

%% update_biopsy_confirmed(+Confirmed)
% Confirmed ∈ {true, false}
update_biopsy_confirmed(Confirmed) :-
    retractall(biopsy_confirmed(_)),
    assertz(biopsy_confirmed(Confirmed)).

%% update_treatment_modality_preference(+Preference)
% Preference ∈ {sabr, igta}
update_treatment_modality_preference(Preference) :-
    retractall(treatment_modality_preference(_)),
    assertz(treatment_modality_preference(Preference)).


% =============================================================================
% STATE SERIALIZATION
% =============================================================================
% Called by orchestrator at session end to persist current dynamic facts.
% Writes all current dynamic fact values to a file for the next session.

%% save_patient_state(+FilePath)
save_patient_state(FilePath) :-
    open(FilePath, write, Stream),
    write_header(Stream),
    save_dynamic_fact(Stream, patient_id, 1),
    save_dynamic_fact(Stream, tumor_size_cm, 1),
    save_dynamic_fact(Stream, lymph_node_status, 1),
    save_dynamic_fact(Stream, metastasis, 1),
    save_dynamic_fact(Stream, performance_status, 1),
    save_dynamic_fact(Stream, biopsy_result, 1),
    save_dynamic_fact(Stream, prior_treatment, 1),
    save_dynamic_fact(Stream, treatment_response, 1),
    save_dynamic_fact(Stream, pending_evaluation, 1),
    save_dynamic_fact(Stream, tumor_location, 1),
    save_dynamic_fact(Stream, mediastinal_node_status, 1),
    save_dynamic_fact(Stream, operability_status, 1),
    save_dynamic_fact(Stream, pft_done, 1),
    save_dynamic_fact(Stream, fdg_pet_ct_done, 1),
    save_dynamic_fact(Stream, bronchoscopy_done, 1),
    save_dynamic_fact(Stream, biopsy_confirmed, 1),
    save_dynamic_fact(Stream, treatment_modality_preference, 1),
    save_timestamp(Stream),
    close(Stream).

write_header(Stream) :-
    get_time(T),
    format_time(atom(TS), '%FT%T', T),
    format(Stream, '% Auto-saved by orchestrator at ~w~n~n', [TS]),
    % Re-emit all dynamic declarations so the file is self-contained
    forall(
        member(F/A, [
            patient_id/1, tumor_size_cm/1, lymph_node_status/1,
            metastasis/1, performance_status/1, biopsy_result/1,
            prior_treatment/1, treatment_response/1,
            pending_evaluation/1, staging_timestamp/1,
            tumor_location/1, mediastinal_node_status/1,
            operability_status/1, pft_done/1, fdg_pet_ct_done/1,
            bronchoscopy_done/1, biopsy_confirmed/1,
            treatment_modality_preference/1
        ]),
        format(Stream, ':- dynamic ~w/~w.~n', [F, A])
    ),
    nl(Stream).

save_dynamic_fact(Stream, Functor, Arity) :-
    length(Args, Arity),
    Goal =.. [Functor | Args],
    forall(
        call(Goal),
        ( Term =.. [Functor | Args],
          format(Stream, '~q.~n', [Term]) )
    ).

save_timestamp(Stream) :-
    get_time(T),
    format_time(atom(TS), '%FT%T', T),
    format(Stream, 'staging_timestamp(\'~w\').~n', [TS]).


% =============================================================================
% HUMAN-READABLE SUMMARY (for debugging / REPL use)
% =============================================================================

patient_summary :-
    nl,
    write('=== PATIENT SUMMARY ==='), nl,
    ( patient_id(ID)               -> format('Patient ID         : ~w~n', [ID])   ; true ),
    ( tumor_size_cm(S)             -> format('Tumor Size         : ~w cm~n', [S]) ; write('Tumor Size         : UNKNOWN'), nl ),
    ( tumor_location(L)            -> format('Tumor Location     : ~w~n', [L])    ; write('Tumor Location     : UNKNOWN'), nl ),
    ( lymph_node_status(L)         -> format('Lymph Node Status  : ~w~n', [L])    ; write('Lymph Node Status  : UNKNOWN'), nl ),
    ( mediastinal_node_status(MNS) -> format('Mediastinal Nodes  : ~w~n', [MNS]) ; write('Mediastinal Nodes  : UNKNOWN'), nl ),
    ( metastasis(M)                -> format('Metastasis         : ~w~n', [M])    ; write('Metastasis         : UNKNOWN'), nl ),
    ( performance_status(PS)       -> format('Performance Status : ECOG ~w~n', [PS]) ; write('Performance Status : UNKNOWN'), nl ),
    ( biopsy_result(B)             -> format('Biopsy Result      : ~w~n', [B])    ; write('Biopsy Result      : UNKNOWN'), nl ),
    ( operability_status(OS)       -> format('Operability Status : ~w~n', [OS])   ; write('Operability Status : UNKNOWN'), nl ),
    ( pft_done(P)                  -> format('PFTs Done          : ~w~n', [P])    ; write('PFTs Done          : UNKNOWN'), nl ),
    ( fdg_pet_ct_done(F)           -> format('FDG-PET/CT Done    : ~w~n', [F])    ; write('FDG-PET/CT Done    : UNKNOWN'), nl ),
    ( bronchoscopy_done(B)         -> format('Bronchoscopy Done  : ~w~n', [B])    ; write('Bronchoscopy Done  : UNKNOWN'), nl ),
    ( prior_treatment(PT)          -> format('Prior Treatment    : ~w~n', [PT])   ; write('Prior Treatment    : UNKNOWN'), nl ),
    ( treatment_response(TR)       -> format('Treatment Response : ~w~n', [TR])   ; write('Treatment Response : UNKNOWN'), nl ),
    nl,
    write('--- DERIVED CONCLUSIONS ---'), nl,
    query_stage(Stage),
    format('Stage              : ~w~n', [Stage]),
    query_explanation(Stage, Explanation),
    format('Rationale          : ~w~n', [Explanation]),
    query_evaluations(Evals),
    ( Evals = [] ->
        true
    ;
        write('Pending Evaluations: '), nl,
        forall(member(E, Evals), format('  - ~w~n', [E]))
    ),
    query_plan(Plan),
    format('Treatment Plan     : ~w~n', [Plan]),
    write('======================='), nl, nl.
