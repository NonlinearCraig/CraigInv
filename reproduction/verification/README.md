# Verification records

The [timing extract](benchmark1-times.csv) contains the 15 Benchmark 1 CraigInv entries for each table from the original notebook outputs. Their solving times and totals match the corresponding [main](../inputs/comparison.csv) and [ablation](../inputs/ablation.csv) records. The checks below were performed separately. Their durations are excluded from the paper tables.

## Benchmark 1

These standalone Wolfram scripts contain the archived polynomials and loop data, with decimal coefficients interpreted as exact rationals. Run them from this directory using WolframScript. Each triple tests for counterexamples to initiation, preservation and the exit condition, in that order. An `unsat` result means that no counterexample exists.

| Command | Output | Scope |
|---|---|---|
| `wolframscript -file exact-b1.wls` | [Original domains](b1result.txt) | All 15 candidates passed the 45 checks on the domains used for the experiment. |
| `wolframscript -file global-b1.wls` | [Unrestricted check](global-b1-result.txt) | 14 original candidates passed without domain restrictions. The file also tests two insufficient constraints for `motivate`. |
| `wolframscript -file motivate.wls` | [Additional proof](motivate-result.txt) | The original polynomial conjoined with the box [−12,12]³ satisfies all three obligations over the reals. |

For `motivate` the original verification was restricted to [−10,10]³. All executions start there, take one step and exit inside the box. The unrestricted polynomial admits the unreachable exit counterexample (11,11,61). The additional proof uses the larger box as part of the invariant and checks that a loop step preserves it. This strengthening was verified separately from the timed run.

The [main](nb-main.txt) and [ablation](nb-ablation.txt) notebook replays use the 15 paper instances. The notebook entry points retain the archived initial-candidate selection. To check the initial failures, run `python reproduction/checks/check_initial.py` from the repository root.

## Benchmark 2

- CraigInv [main](main-fresh.json) and [ablation](ablation-fresh.json) rechecks each verified 18 candidates with 89 queries. Four initial candidates succeeded in each run.
- The [invSDP Mask recheck](Mask-fresh.json) tested 15 candidates. Fourteen passed. The candidate for `cohencu` failed initiation and preservation. Three cases produced no candidate and carry the source classification `NS`.
- The loop specifications match across these two solvers. CraigInv reverses the template direction for `sqrt` and supplies six inequalities for `wensley`, which are checked together with the synthesized equalities. The paper labels are `ex_sqrt` and `wensely`.

The [CraigInv instructions](../../matlab/Benchmark2/README.md) and [Mask instructions](../../bench2/invSDP/README.md) describe how to rerun the checks. The [table notes](../README.md) identify historical baseline observations, noncomparable inputs and timing adjustments.
