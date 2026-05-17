NSCLC Treatment Pathways — Project Overview
===========================================

Objective
---------
This project implements a rule-based clinical decision support system to determine lung cancer staging and recommended treatment pathways (based on NCCN guidelines) for individual patients. It loads patient facts, derives a stage and rationale using Prolog rules, and produces a treatment plan; it also supports updating clinical facts and detecting restaging events.

Implementation overview
-----------------------
- Core logic: Prolog rules and facts are defined in `main.pl` and the `rules.pl` files; patient-specific facts live under the `patients/` directory as individual `.pl` files.
- Orchestration: `orchestrator.py` initializes a Prolog engine (via `pyswip`), loads `main.pl` and a chosen patient file, queries the derived stage, plan, and explanations, and provides helpers to update facts and persist state back to the patient file.
- Session handling: `PatientSession` (in `orchestrator.py`) tracks session updates, records an audit log, and detects restaging when derived stage changes.

How to run
----------
1) Install system dependencies
- Install SWI-Prolog (required by `pyswip`):
  - macOS: `brew install swi-prolog`
  - Ubuntu/Debian: `sudo apt install swi-prolog`
  - Windows: download from https://www.swi-prolog.org/download/stable
2) Setup the Python environment (recommended)

- Create a virtual environment (if you don't already have one):

```bash
python3 -m venv pl_env
```

- Activate the virtual environment:

```bash
source pl_env/bin/activate
```

3) Install Python dependencies

```bash
pip install -r requirements.txt
```

If you don't have a `requirements.txt`, install the minimum dependency manually:

```bash
pip install pyswip
```

4) Run the orchestrator

- Default patient (fallback):

```bash
python orchestrator.py
```

- Specify a patient file from the `patients/` folder:

```bash
python orchestrator.py --patient patients/patient_P003_IA_inoperable_SABR.pl
```

Notes and tips
---------------
- The current `orchestrator.py` defaults to non-interactive summary mode (prints stage, rationale, pending evaluations and plan). To apply interactive updates, use the provided `PatientSession` methods or edit the patient `.pl` files directly and re-run the orchestrator.
- If `pyswip` fails to import, ensure SWI-Prolog is installed and accessible on your `PATH`.

Files of interest
-----------------
- `orchestrator.py` — orchestrator and session implementation
- `main.pl`, `rules.pl` — Prolog rules and entry points
- `patients/` — patient fact files (one `.pl` per patient)


Lessons Learned
-----------------
- Learned how to convert treatment guidelines into a logic program.
- How to address what path to follow in what scenarios.
- There are default rules and if there are exceptions how to alter the treatment pathways.