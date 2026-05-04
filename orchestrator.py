"""
orchestrator.py — Python Orchestrator for Cancer Staging & Treatment System
=============================================================================
Manages the patient session lifecycle:
  1. Loads current patient facts into Prolog
  2. Queries stage and treatment plan
  3. Accepts new clinical findings from the user
  4. Detects restaging events when new facts change the derived stage
  5. Persists updated facts back to the patient file at session end

DEPENDENCIES:
    pip install pyswip

    pyswip requires SWI-Prolog to be installed on your system:
    - macOS:   brew install swi-prolog
    - Ubuntu:  sudo apt install swi-prolog
    - Windows: https://www.swi-prolog.org/download/stable

USAGE:
    python orchestrator.py
    python orchestrator.py --patient patient_P001.pl
=============================================================================
"""

import sys
import argparse
from datetime import datetime

try:
    from pyswip import Prolog, Atom, Variable, Functor
except ImportError:
    print("[ERROR] pyswip not installed. Run: pip install pyswip")
    sys.exit(1)


# =============================================================================
# CONFIGURATION
# =============================================================================

MAIN_PL        = "main.pl"          # Prolog entry point (always loaded)
DEFAULT_PATIENT = "patient_P001.pl" # Fallback patient file


# =============================================================================
# HELPERS — thin wrappers around pyswip queries
# =============================================================================

def prolog_query_one(prolog: Prolog, goal: str, var: str):
    """
    Run a deterministic goal and return the binding for `var`.
    Returns None if the query fails.
    """
    try:
        results = list(prolog.query(goal))
        if results:
            return results[0].get(var)
    except Exception as e:
        print(f"[PROLOG ERROR] Goal: {goal} => {e}")
    return None


def prolog_query_list(prolog: Prolog, goal: str, var: str) -> list:
    """
    Run a goal that may produce multiple solutions and return all bindings.
    """
    try:
        return [r[var] for r in prolog.query(goal)]
    except Exception as e:
        print(f"[PROLOG ERROR] Goal: {goal} => {e}")
        return []


def prolog_call(prolog: Prolog, goal: str) -> bool:
    """
    Call a goal for its side effect (assert/retract/save).
    Returns True if it succeeded at least once.
    """
    try:
        list(prolog.query(goal))
        return True
    except Exception as e:
        print(f"[PROLOG ERROR] Goal: {goal} => {e}")
        return False


# =============================================================================
# SESSION CLASS
# =============================================================================

class PatientSession:
    """
    Encapsulates one clinical session for a patient.

    Responsibilities:
      - Initialize Prolog and load main.pl + patient file
      - Expose methods for querying and updating clinical facts
      - Detect restaging when facts change
      - Persist state to disk at session end
    """

    def __init__(self, patient_file: str):
        self.patient_file = patient_file
        self.prolog = Prolog()
        self._initialize_prolog()
        self.session_log = []          # Human-readable audit trail for this session
        self.stage_at_session_start = self.get_stage()

    def _initialize_prolog(self):
        print(f"[INIT] Loading Prolog engine...")
        self.prolog.consult(MAIN_PL)
        print(f"[INIT] Loading patient file: {self.patient_file}")
        prolog_call(self.prolog, f"load_patient('{self.patient_file}')")
        print(f"[INIT] Ready.\n")

    # -------------------------------------------------------------------------
    # QUERIES
    # -------------------------------------------------------------------------

    def get_stage(self) -> str:
        result = prolog_query_one(self.prolog, "query_stage(Stage)", "Stage")
        return str(result) if result else "unknown"

    def get_plan(self) -> str:
        result = prolog_query_one(self.prolog, "query_plan(Plan)", "Plan")
        return str(result) if result else "unknown"

    def get_explanation(self, stage: str) -> str:
        result = prolog_query_one(
            self.prolog,
            f"query_explanation({stage}, Explanation)",
            "Explanation"
        )
        return str(result) if result else "No explanation available"

    def get_pending_evaluations(self) -> list:
        return [
            str(r) for r in
            prolog_query_list(self.prolog, "query_evaluations(Reasons), member(R, Reasons)", "R")
        ]

    def print_summary(self):
        print("\n" + "=" * 50)
        stage = self.get_stage()
        plan  = self.get_plan()
        explanation = self.get_explanation(stage)
        pending = self.get_pending_evaluations()

        print(f"  Current Stage     : {stage.upper()}")
        print(f"  Rationale         : {explanation}")
        if pending:
            print(f"  ⚠  Evaluations Needed:")
            for e in pending:
                print(f"      - {e}")
        print(f"  Treatment Plan    : {plan}")
        print("=" * 50 + "\n")

    # -------------------------------------------------------------------------
    # UPDATES — each update checks for restaging
    # -------------------------------------------------------------------------

    def _check_restaging(self, update_description: str):
        """
        Compare stage before and after an update.
        If it changed, log a restaging event.
        """
        new_stage = self.get_stage()
        old_stage = getattr(self, "_last_known_stage", self.stage_at_session_start)

        if new_stage != old_stage:
            msg = (
                f"⚠  RESTAGING EVENT: {old_stage.upper()} → {new_stage.upper()}\n"
                f"   Triggered by: {update_description}"
            )
            print(f"\n{msg}\n")
            self.session_log.append({
                "type": "restaging",
                "timestamp": datetime.now().isoformat(),
                "from_stage": old_stage,
                "to_stage": new_stage,
                "trigger": update_description,
            })

        self._last_known_stage = new_stage

    def update_tumor_size(self, size_cm: float):
        prolog_call(self.prolog, f"update_tumor_size({size_cm})")
        self._log_update("tumor_size_cm", size_cm)
        self._check_restaging(f"tumor_size_cm updated to {size_cm} cm")

    def update_lymph_node_status(self, status: str):
        # status must be one of: none, regional, extensive
        prolog_call(self.prolog, f"update_lymph_node_status({status})")
        self._log_update("lymph_node_status", status)
        self._check_restaging(f"lymph_node_status updated to {status}")

    def update_metastasis(self, status: str):
        # status: absent | present
        prolog_call(self.prolog, f"update_metastasis({status})")
        self._log_update("metastasis", status)
        self._check_restaging(f"metastasis updated to {status}")

    def update_performance_status(self, ecog: int):
        prolog_call(self.prolog, f"update_performance_status({ecog})")
        self._log_update("performance_status", ecog)
        # Performance status changes may change treatment plan but not stage
        print(f"[UPDATE] Performance status → ECOG {ecog}")

    def update_biopsy_result(self, result: str):
        # result: not_done | confirmed_malignant | benign
        prolog_call(self.prolog, f"update_biopsy_result({result})")
        self._log_update("biopsy_result", result)
        print(f"[UPDATE] Biopsy result → {result}")

    def update_prior_treatment(self, treatment: str):
        prolog_call(self.prolog, f"update_prior_treatment({treatment})")
        self._log_update("prior_treatment", treatment)
        print(f"[UPDATE] Prior treatment → {treatment}")

    def update_treatment_response(self, response: str):
        # response: not_assessed | complete | partial | none
        prolog_call(self.prolog, f"update_treatment_response({response})")
        self._log_update("treatment_response", response)
        self._check_restaging(f"treatment_response updated to {response}")

    def _log_update(self, field: str, value):
        self.session_log.append({
            "type": "fact_update",
            "timestamp": datetime.now().isoformat(),
            "field": field,
            "value": str(value),
        })

    # -------------------------------------------------------------------------
    # PERSISTENCE
    # -------------------------------------------------------------------------

    def save(self):
        """Persist current Prolog dynamic facts back to the patient file."""
        prolog_call(self.prolog, f"save_patient_state('{self.patient_file}')")
        print(f"[SAVE] Patient state written to {self.patient_file}")

    def print_session_log(self):
        if not self.session_log:
            print("[LOG] No changes in this session.")
            return
        print("\n--- Session Log ---")
        for entry in self.session_log:
            ts = entry["timestamp"]
            if entry["type"] == "restaging":
                print(f"  [{ts}] RESTAGING: {entry['from_stage']} → {entry['to_stage']} (trigger: {entry['trigger']})")
            elif entry["type"] == "fact_update":
                print(f"  [{ts}] UPDATE: {entry['field']} = {entry['value']}")
        print("-------------------\n")


# =============================================================================
# INTERACTIVE MENU
# =============================================================================

MENU = """
Select an action:
  1  → Update tumor size
  2  → Update lymph node status  (none / regional / extensive)
  3  → Update metastasis status  (absent / present)
  4  → Update performance status (ECOG 0-4)
  5  → Update biopsy result      (not_done / confirmed_malignant / benign)
  6  → Update prior treatment    (none / surgery / chemotherapy / radiation)
  7  → Update treatment response (not_assessed / complete / partial / none)
  8  → Show current summary
  9  → Show session log
  0  → Save & exit
"""

LYMPH_NODE_OPTIONS     = ["none", "regional", "extensive"]
METASTASIS_OPTIONS     = ["absent", "present"]
BIOPSY_OPTIONS         = ["not_done", "confirmed_malignant", "benign"]
TREATMENT_OPTIONS      = ["none", "surgery", "chemotherapy", "radiation"]
RESPONSE_OPTIONS       = ["not_assessed", "complete", "partial", "none"]


def get_choice(prompt: str, valid: list) -> str:
    while True:
        val = input(f"{prompt} {valid}: ").strip().lower()
        if val in valid:
            return val
        print(f"  Invalid. Choose from: {valid}")


def get_float(prompt: str) -> float:
    while True:
        try:
            return float(input(f"{prompt}: ").strip())
        except ValueError:
            print("  Enter a valid number (e.g. 3.5)")


def get_int(prompt: str, lo: int, hi: int) -> int:
    while True:
        try:
            v = int(input(f"{prompt} ({lo}-{hi}): ").strip())
            if lo <= v <= hi:
                return v
        except ValueError:
            pass
        print(f"  Enter an integer between {lo} and {hi}")


def run_interactive(session: PatientSession):
    print("\n=== Cancer Staging & Treatment System ===")
    print(f"Patient file : {session.patient_file}")
    print(f"Session start stage: {session.stage_at_session_start.upper()}")
    session.print_summary()

    while True:
        print(MENU)
        choice = input("Choice: ").strip()

        if choice == "1":
            size = get_float("New tumor size (cm)")
            session.update_tumor_size(size)

        elif choice == "2":
            status = get_choice("Lymph node status", LYMPH_NODE_OPTIONS)
            session.update_lymph_node_status(status)

        elif choice == "3":
            status = get_choice("Metastasis status", METASTASIS_OPTIONS)
            session.update_metastasis(status)

        elif choice == "4":
            ecog = get_int("ECOG performance status", 0, 4)
            session.update_performance_status(ecog)

        elif choice == "5":
            result = get_choice("Biopsy result", BIOPSY_OPTIONS)
            session.update_biopsy_result(result)

        elif choice == "6":
            treatment = get_choice("Prior treatment", TREATMENT_OPTIONS)
            session.update_prior_treatment(treatment)

        elif choice == "7":
            response = get_choice("Treatment response", RESPONSE_OPTIONS)
            session.update_treatment_response(response)

        elif choice == "8":
            session.print_summary()

        elif choice == "9":
            session.print_session_log()

        elif choice == "0":
            session.print_session_log()
            session.save()
            print("Session ended. Goodbye.")
            break

        else:
            print("  Unknown option.")

        # After every update, show the current stage and plan
        if choice in {"1", "2", "3", "4", "5", "6", "7"}:
            stage = session.get_stage()
            plan  = session.get_plan()
            print(f"\n  → Stage: {stage.upper()}  |  Plan: {plan}\n")


# =============================================================================
# ENTRY POINT
# =============================================================================

def main():
    parser = argparse.ArgumentParser(description="Cancer Staging Orchestrator")
    parser.add_argument(
        "--patient",
        default=DEFAULT_PATIENT,
        help=f"Path to patient .pl file (default: {DEFAULT_PATIENT})"
    )
    args = parser.parse_args()

    session = PatientSession(patient_file=args.patient)
    run_interactive(session)


if __name__ == "__main__":
    main()
