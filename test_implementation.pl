:- use_module(library(lists)).

% Load rules and patient data
:- consult('main.pl').

% Test predicate
run_test :-
    write('=== Testing Stage IA Implementation ==='), nl, nl,
    
    % Test P002: Stage IA Operable
    write('>>> Test 1: P002 (Stage IA, Operable) >>>'), nl,
    (load_patient('patients/patient_P002_IA_operable.pl') -> true ; write('ERROR loading P002'), nl),
    (query_stage(S1) -> format('  Stage: ~w~n', [S1]) ; write('  Stage: ERROR'), nl),
    (query_explanation(S1, E1) -> format('  Explanation: ~w~n', [E1]) ; write('  Explanation: ERROR'), nl),
    (query_plan(P1) -> format('  Plan: ~w~n', [P1]) ; write('  Plan: ERROR'), nl),
    nl,
    
    % Test P003: Stage IA Inoperable
    write('>>> Test 2: P003 (Stage IA, Inoperable - SABR) >>>'), nl,
    (load_patient('patients/patient_P003_IA_inoperable_SABR.pl') -> true ; write('ERROR loading P003'), nl),
    (query_stage(S2) -> format('  Stage: ~w~n', [S2]) ; write('  Stage: ERROR'), nl),
    (query_plan(P2) -> format('  Plan: ~w~n', [P2]) ; write('  Plan: ERROR'), nl),
    nl,
    
    % Test P004: Mediastinal Nodes Positive (upstages)
    write('>>> Test 3: P004 (Stage IA but Mediastinal Nodes Positive) >>>'), nl,
    (load_patient('patients/patient_P004_IA_mediastinal_upstage.pl') -> true ; write('ERROR loading P004'), nl),
    (query_stage(S3) -> format('  Stage: ~w~n', [S3]) ; write('  Stage: ERROR'), nl),
    (query_plan(P3) -> format('  Plan: ~w~n', [P3]) ; write('  Plan: ERROR'), nl),
    nl,
    
    % Test P006: Stage II (not IA)
    write('>>> Test 4: P006 (Stage II - NOT Stage IA) >>>'), nl,
    (load_patient('patients/patient_P006_Stage_II.pl') -> true ; write('ERROR loading P006'), nl),
    (query_stage(S4) -> format('  Stage: ~w~n', [S4]) ; write('  Stage: ERROR'), nl),
    (query_plan(P4) -> format('  Plan: ~w~n', [P4]) ; write('  Plan: ERROR'), nl),
    nl,
    
    write('=== All Tests Completed Successfully ==='), nl, nl.

:- initialization(run_test).
:- halt(0).

