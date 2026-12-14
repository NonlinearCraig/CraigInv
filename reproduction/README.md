# Reconstructing Tables 1 and 2

Run `python reproduction/tables.py` from the repository root with Python 3.9 or newer. The script uses the standard library. It checks that the candidate logs, verifier logs, MATLAB source, Wolfram verifier and benchmark input have matching hashes. It also checks the instance identifiers and the 89 recorded primary queries in each run. It recomputes the tables and compares the resulting CSV files with the published copies.

| Output | Contents |
|---|---|
| [Table 1](table1.csv) | All 33 instances and six methods |
| [Table 2](table2.csv) | Five ablation configurations, with the number solved, number of incorrect candidates (INC) and average time |

An independent symbolic recheck is available in the [solver instructions](../matlab/Benchmark2/README.md). To generate new CSVs without overwriting the published tables, use a fresh destination.

```sh
python reproduction/tables.py --output reproduction/regenerated
```

## Inputs and rounding

- [Instance order](inputs/instances.csv) maps the program identifiers to the labels in the paper. The Benchmark 2 names `readerswriters`, `sqrt` and `wensley` correspond to `readerwriter`, `ex_sqrt` and `wensely`.
- [Main run](../matlab/Benchmark2/evidence/main/) and [ablation run](../matlab/Benchmark2/evidence/ablation/) are separate MATLAB and Wolfram runs. Each supplies 18 CraigInv entries. Synthesis and final verification times are added before rounding.
- [Comparison inputs](inputs/comparison.csv) and [ablation inputs](inputs/ablation.csv) are transcriptions of the remaining historical observations, including the timing corrections below. Source directories refer to the full repository. OnlyCraig is computed from the initial candidates as described below. The script reads the transcriptions directly, and reads the separate Mask logs in `bench2/invSDP/evidence`. It does not execute the older solvers or parse their notebook caches.
- Units are seconds. Each cell lists solving time followed by the total including post-verification in parentheses when available. `TO` denotes timeout, `NF` denotes no candidate and `INC` denotes a rejected candidate. Averages include successful instances only. All calculations use decimal arithmetic and round half up to two places at the end.

## Initialization and ablation

CraigInv uses `r = 0` for both suites. Initialization covers the precondition and enforces exit separation. Benchmark 1 uses degree 2, up to 20 refinements and epsilon values of 0, 1e-8 or 1e-6. Benchmark 2 uses degrees 1, 2, 3 or 6 and up to eight refinements. Iter counts refinements only.

The [OnlyCraig records](onlycraig.csv) combine four verified Benchmark 1 initial candidates with four in the independent Benchmark 2 ablation log. Each successful Benchmark 2 case uses `initialSeconds` plus the verification time of the identical final candidate for the parenthesized total. Auxiliary diagnostics are excluded. Both timings are averaged over eight successes. CraigInv solves 33/33 with a mean of 0.46 (2.13) seconds. OnlyCraig solves 8/33 with a mean of 0.07 (0.12) seconds.

The INC row contains 25 OnlyCraig failures. Run `python reproduction/checks/check_initial.py` from the repository root. It checks [eleven rational witnesses](checks/initial-counterexamples.json) against the archived first polynomials for Benchmark 1, using guards and updates transcribed from the verification notebook. It also matches fourteen program identifiers against `sat` results in `audit.initialSteps` from the independent Benchmark 2 ablation log. For a new symbolic check on Benchmark 2, follow the solver instructions. Benchmark 1 uses the archived verification domains, including [-10,10]^3 for `motivate`.

## Scope of the baseline comparison

- `N/A` marks a noncomparable input. PolySynth's archived `freire2.c` uses `s + 6*r + 1` where the masked input uses `s + 6*r + 3`. LaM4Inv's archived `sqrt.c` uses undeclared `s` and its SMT transition leaves `su` unchanged. Their source inputs and historical logs are retained. The corresponding cells have no reported time.
- Table 1(b) uses the [upstream Mask implementation](../bench2/invSDP/README.md) on the 18 original input files. The [measurements](../bench2/invSDP/evidence/mask-summary.csv) include 14 verified solutions. The candidate for cohencu failed initiation and preservation. NS identifies the three benchmarks classified as unsupported by Wu et al. Although all three were attempted, none returned a candidate. The invSDP entries for Benchmark 1 still use the archived observations.
- To build tables for another Mask run, pass `--mask-run` followed by its results directory, and use `--output` with an unused destination. Solver and verification times are added before rounding. The bundled data retain the full diagnostics for unsuccessful runs.
- The two saved CraigInv runs on Benchmark 2 use a 600-second synthesis limit. Symbolic verification is timed separately.

## Timing reconciliation

Historical result files can contain rounded observations or times from a different iteration. The CSVs use the per-instance solver and verification records. A corrected total combines the matched solver time with the archived verification duration. The latter is obtained by subtracting the solver time used by the notebook from its recorded total. These are reconstructed totals. No time from a later symbolic recheck is added to a historical result.

| Method and case | Treatment |
|---|---|
| CraigInv, Benchmark 1 | Use the text logs and the matching verification notebook. The 15 ablation entries total 10.86 seconds for synthesis and 65.250625 including verification. |
| Prajna, freire2 | The verified expression uses coefficients from iteration 6. The notebook had added the iteration 7 time. The corrected total is 6.742628 + (8.806259 − 8.337509). |
| Prajna, illinois | The checked candidate is from iteration 1. The corrected total is 1.006973 + (3.251966 − 2.158216). |
| BCDC, petter | Subtract the recorded validation time of 0.101057 from the full invocation time of 83.4559349. The resulting 83.3548779 includes model construction as well as the numerical solve. |
| OnlyCraig | Derive successes from the four Benchmark 1 initial successes and the independently checked Benchmark 2 ablation candidates. See [the 33 decisions](onlycraig.csv). |
| CraigPrajna, discrete | Use the output associated with the current notebook input In[16], giving 0.148320 (0.476445). |
| CraigPrajna, firefly | The first occurrence of the checked candidate is iteration 1. The corrected total is 1.032042 + (3.141344 − 1.985094). |
| CraigPrajna, freire1 | The candidate matches the method's own log. Use 0.526389 + (0.597117 − 0.331492). |

For CraigPrajna on circuit, z3sqrt and mannadiv, the historical solver and verification files contain different coefficients. The recorded pairs are retained because the solver times match and both forms passed a separate check on the archived domains. For Prajna on freire1, freire2 and petter, some terms were omitted in the archived verification expressions. Both forms passed the same follow-up check. This does not establish that identical coefficients were used in the original timed checks.

## Checking disputed candidates

From the repository root, run the following command with WolframScript.

```sh
wolframscript -file reproduction/checks/ReviewCandidates.wls
```

The [saved output](checks/review-output.txt) includes two intentional negative controls. The initial CraigInv candidate on freire2 and the second CraigPrajna iterate on firefly each admit a counterexample. The check uses the archived verification domains. Different Wolfram versions may return different witnesses.
