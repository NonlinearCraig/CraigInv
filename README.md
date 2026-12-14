# CraigInv

CraigInv synthesizes polynomial loop invariants and checks them against the initial states, every loop branch and the exit condition.

[Benchmark 2 instructions](matlab/Benchmark2/README.md) · [Results and timing notes](reproduction/README.md) · [中文运行说明](matlab/Benchmark2/README.zh-CN.md)

The [invSDP column in Table 1(b)](bench2/invSDP/README.md) uses the upstream Mask algorithm. It produced 14 verified solutions, one incorrect candidate and three unsupported cases. [Recorded diagnostics and times](bench2/invSDP/evidence/mask-summary.csv) cover all 18 attempts.

## Tables and verification

[Table 1](reproduction/table1.csv) · [Table 2](reproduction/table2.csv) · [OnlyCraig decisions](reproduction/onlycraig.csv) · [Independent checks](reproduction/verification/README.md)

The two tables use archived timings. The [additional proof for `motivate`](reproduction/verification/motivate-result.txt) checks a strengthened invariant over the reals. The reported time covers the original bounded check. See the [verification records](reproduction/verification/README.md) for the domains and the two Benchmark 2 template adjustments.

## Reproduce the experiments

Run these commands from the repository root. The first command needs only Python 3.9 or later. It checks the saved Benchmark 2 logs and reconstructs both tables from the CraigInv and Mask logs plus archived observations for the other methods.

```sh
python reproduction/tables.py
```

To check the saved candidates independently, run the Wolfram verifier with a new output filename for each run.

```sh
wolframscript -file matlab/Benchmark2/Verify.wls matlab/Benchmark2/evidence/main main-recheck.json
wolframscript -file matlab/Benchmark2/Verify.wls matlab/Benchmark2/evidence/ablation ablation-recheck.json
```

For a fresh synthesis and verification run, configure MATLAB, YALMIP, MOSEK and WolframScript as described in the [setup guide](matlab/Benchmark2/README.md). On Windows, run the following in PowerShell.

```powershell
.\matlab\Benchmark2\Run.ps1
```

Both benchmarks use initialization depth `r = 0`. The two independent Benchmark 2 runs use 600 seconds and eight refinement iterations per instance. Each verified all 18 candidates, four at initialization and fourteen after one refinement. The combined results are **33/33 for CraigInv and 8/33 for OnlyCraig**. The [timing notes](reproduction/README.md) describe the aggregation and the comparison inputs.

Check the initial-candidate failures using the saved evidence.

```sh
python reproduction/checks/check_initial.py
```

## Repository contents

| Location | Contents |
|---|---|
| [matlab/Benchmark2](matlab/Benchmark2/) | Current MATLAB implementation for the 18 masked programs, Wolfram verifier and independent main and ablation runs |
| [reproduction](reproduction/) | Machine-readable [Table 1](reproduction/table1.csv) and [Table 2](reproduction/table2.csv), raw timing inputs, aggregation code and a record of timing corrections |
| [bench1](bench1/) | Benchmark 1 programs, drivers, notebooks and saved results |
| [bench2](bench2/) | Current invSDP Mask results and archived comparison methods for Benchmark 2 |
| [ablation](ablation/) | Original variant implementations, verification notebooks and per-instance logs |

The current CraigInv column for Benchmark 2 comes from `matlab/Benchmark2`. The older `bench2/CraigInv/run_all.m` targets a single legacy example. The invSDP Mask results for Benchmark 2 come from `bench2/invSDP`. The remaining comparisons use archived runs. Their original entry points can require local path edits, external solvers or manual notebook evaluation. Run historical drivers only in a working copy because some write results beside the source files.

## Benchmarks and attribution

The masked input declarations follow [Wu et al., invSDP](https://github.com/EcstasyH/invSDP/tree/ae724b11a7d4365b8e7de4831d9da0763fd6985e/benchmarks/masked). The [input file](matlab/Benchmark2/source-18.json) records the source URL and SHA-256 for each case. External comparison tools include [PolySynth](https://github.com/hitarths/polysynth) and [LaM4Inv](https://github.com/SoftWiser-group/LaM4Inv).

See [LICENSE](LICENSE) for the original project license. Third-party tools and materials retain their respective terms. Install the proprietary software and configure licenses locally.
