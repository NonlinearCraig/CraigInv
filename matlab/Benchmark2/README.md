# CraigInv on the 18 masked benchmarks

[中文说明](README.zh-CN.md) · [Candidate invariants and timings](Results.md) · [Table reproduction](../../reproduction/README.md)

MATLAB synthesizes candidate invariants. A separate Wolfram kernel reconstructs them as rational polynomials and checks them over the reals. The main and ablation runs use the same settings in separate processes. Each archived run verified 18 of 18 instances, with 12 initial successes and six instances requiring one refinement.

## Setup

The recorded runs used Windows 11, MATLAB R2023a Update 7, YALMIP 20250626, MOSEK 11.1.10 and Mathematica 14.0. Add `yalmip` and `mosekopt` to the MATLAB path. Ensure `matlab.exe` and `wolframscript.exe` are on the PowerShell path and that both products and MOSEK have working local licenses. No license files are distributed.

Run the following commands from this directory. Use a new destination each time.

```powershell
.\Run.ps1 -Destination .\runs\experiment
```

The runner starts separate processes for `main` and `ablation`. Use `-Run main` or `-Run ablation` for one run. With a nondefault MOSEK license, pass `-LicenseFile` followed by the local file path. The runner restores the original environment when it exits. Results are written as `candidates.json` and `verification.json` under each run directory.

To aggregate both fresh runs with the historical observations, run the following from this directory.

```powershell
python ..\..\reproduction\tables.py --runs .\runs\experiment --output .\runs\experiment\tables
```

## Check the archived candidates

This step requires WolframScript. It can be run without MATLAB, YALMIP or MOSEK. Choose output filenames that do not already exist.

```sh
wolframscript -file Verify.wls evidence/main main-recheck.json
wolframscript -file Verify.wls evidence/ablation ablation-recheck.json
```

The verifier checks the input and MATLAB source hashes, the program order, template and coefficient layout, and the final trace entries. It then issues 18 initiation, 53 branch preservation and 18 exit queries. For each query, `unsat` means that no counterexample exists. Auxiliary checks, including initial feasibility, are reported separately. Preserve the original line endings of the source files and JSON logs. After editing the solver, generate new candidates before verifying.

## Method and inputs

[Input declarations](source-18.json) come from the first 18 entries of the [invSDP masked suite](https://github.com/EcstasyH/invSDP/tree/ae724b11a7d4365b8e7de4831d9da0763fd6985e/benchmarks/masked). Each `*_le` list is a conjunction of polynomial inequalities with right-hand side zero. Branch updates are simultaneous. A true postcondition still requires initiation and inductiveness. Template choices and the side conditions for `sqrt` and `wensley` are specified in [craig_solve.m](craig_solve.m) and checked independently by [Verify.wls](Verify.wls).

Each equation `z = P(y)` is represented by a pair of non-strict inequalities with shared coefficients. Initialization uses linear constraints on the initial states and one-step images. Refinement alternates multiplier and coefficient optimization using Gram matrices. The synthesis limits are 90 seconds and eight iterations per instance. A numerical residual can stop refinement. Only the exact verifier can certify a result.

The synthesis timer covers per-instance processing, model construction, solving and rational reconstruction. The final verification timer covers the primary queries and candidate reconstruction. Process startup, shared input loading, license checks, logging and auxiliary audits are excluded. Runtimes can vary between machines.
