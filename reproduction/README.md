# Reconstructing Tables 1 and 2

Run `python reproduction/tables.py` from the repository root with Python 3.9 or newer. The script uses the standard library. It checks that the candidate logs, verifier logs, MATLAB source, Wolfram verifier and benchmark input have matching hashes. It also checks the instance identifiers and the 89 recorded primary queries in each run. It recomputes the tables and compares the resulting CSV files with the published copies.

| Output | Contents |
|---|---|
| [Table 1](table1.csv) | All 33 instances and six methods |
| [Table 2](table2.csv) | Five ablation configurations, with the number solved, number incorrect and average time |

An independent symbolic recheck is available in the [solver instructions](../matlab/Benchmark2/README.md). To generate new CSVs without overwriting the published tables, use a fresh destination.

```sh
python reproduction/tables.py --output reproduction/regenerated
```

## Inputs and rounding

- [Instance order](inputs/instances.csv) maps the program identifiers to the labels in the paper. The Benchmark 2 names `readerswriters`, `sqrt` and `wensley` correspond to `readerwriter`, `ex_sqrt` and `wensely`.
- [Main run](../matlab/Benchmark2/evidence/main/) and [ablation run](../matlab/Benchmark2/evidence/ablation/) are separate MATLAB and Wolfram runs. Each supplies 18 CraigInv entries. Synthesis and final verification times are added before rounding.
- [Comparison inputs](inputs/comparison.csv) and [ablation inputs](inputs/ablation.csv) are transcriptions of the remaining historical observations, including the timing corrections below. Source directories refer to the full repository. The script reads the transcriptions directly, so it also works with just the `matlab/Benchmark2` and `reproduction` directories. It does not execute the older solvers or parse their notebook caches.
- Units are seconds. Each cell lists solving time followed by the total including post-verification in parentheses when available. `TO` denotes timeout, `NF` denotes no candidate and `INC` denotes a rejected candidate. Averages include successful instances only. All calculations use decimal arithmetic and round half up to two places at the end.

## Timing reconciliation

Historical result files can contain rounded observations or times from a different iteration. The CSVs use the per-instance solver and verification records. A corrected total combines the matched solver time with the archived verification duration. The latter is obtained by subtracting the solver time used by the notebook from its recorded total. These are reconstructed totals. No time from a later symbolic recheck is added to a historical result.

| Method and case | Treatment |
|---|---|
| CraigInv, Benchmark 1 | Use the text logs and the matching verification notebook. The 15 ablation entries total 10.86 seconds for synthesis and 65.250625 including verification. |
| Prajna, freire2 | The verified expression uses coefficients from iteration 6. The notebook had added the iteration 7 time. The corrected total is 6.742628 + (8.806259 − 8.337509). |
| Prajna, illinois | The checked candidate is from iteration 1. The corrected total is 1.006973 + (3.251966 − 2.158216). |
| BCDC, petter | Subtract the recorded validation time of 0.101057 from the full invocation time of 83.4559349. The resulting 83.3548779 includes model construction as well as the numerical solve. |
| OnlyCraig | Use the original CraigInv candidates that passed at iteration zero, as defined by the historical result files. The logs show an initial success on freire1 and a third-iteration success on freire2. This corrects the swapped membership in the old summary and retains 11 successes. |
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
