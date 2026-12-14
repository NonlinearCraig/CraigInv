# invSDP Mask on Benchmark 2

These files reproduce the invSDP column of Table 1(b) for the first 18 masked programs. The inputs and algorithm are from [Wu et al., invSDP](https://github.com/EcstasyH/invSDP/tree/ae724b11a7d4365b8e7de4831d9da0763fd6985e). Benchmark 1 is unchanged.

## Inspect the archive

The [per-case observations](evidence/mask-summary.csv) record all 18 attempts in seconds. The MATLAB session used R2023a Update 7, YALMIP 20250626 and MOSEK 11.1.10 on Windows 11. See the [run metadata](evidence/run.json), [stock text output](evidence/mask/), [decoded coefficients](evidence/candidates.json) and [independent Wolfram 14.0 report](evidence/verification.json).

There were 14 verified solutions, one incorrect candidate and three unsupported cases. The 15 candidates required 79 checks of initiation, branch preservation and exit. Two of these queries have counterexamples, both for cohencu. In particular, n = x = 0, y = 1, z = 6 satisfies its precondition, but its printed polynomial for y evaluates to 28111/28112.

Following [Wu et al., Table 2](https://lcs.ios.ac.cn/~znj/papers/24TOPLAS___Synthesizing_Program_Invariants_Using_SDP.pdf#page=27), NS records a limitation of the original Mask formulation. We ran the three files as distributed. None produced a candidate. YALMIP returned problem code 2 for freire2 and wensley and code -4 for sqrt. The diagnostic strings and durations are preserved. This does not establish that these programs have no invariant.

The inputs for both implementations have the same preconditions, guards, simultaneous updates and postconditions. Mask retains its own variable partitions, degrees and supplied inequalities. CraigInv reverses the supplied partition on sqrt and checks extra inequalities on wensley. The parameter r = 0 applies to CraigInv. Mask synthesizes polynomial equalities directly.

## Check saved results

From this directory, use Python 3.9 or newer. A new WolframScript check needs a fresh output filename.

```powershell
python -B decode.py
python -B summarize.py
wolframscript -file .\VerifyMask.wls .\evidence .\mask-recheck.json
```

The decoder reads the exact continued fractions and monomials written by the upstream code with rat(value,1e-5). It checks the result against the saved floating-point array. It does not repair coefficients. The verifier reconstructs the graph and all original side conditions over the reals. Each counterexample query has a 15-second limit. Any unknown result stops automatic aggregation.

## Run synthesis

Download [the pinned upstream ZIP](https://codeload.github.com/EcstasyH/invSDP/zip/ae724b11a7d4365b8e7de4831d9da0763fd6985e) or use the corresponding local checkout with its original line endings. Pass the file or directory as the Upstream argument. MATLAB and WolframScript must be available to PowerShell, and MATLAB must have YALMIP and MOSEK on its path. Use the optional LicenseFile argument for a nondefault local MOSEK license.

```powershell
.\Run.ps1 -Upstream C:\data\invSDP.zip -Destination .\runs\replay
python ..\..\reproduction\tables.py --mask-run .\runs\replay\results --output .\runs\replay\tables
```

The [preparation script](prepare.py) checks the source digest and each of the 18 input digests. It adds a dedicated timer handle, passes the remainder of the 600-second budget to MOSEK and captures diagnostic information before file output. The template construction, SOS constraints, optimization objective and stock rational conversion are unchanged. The upstream code is materialized in the new run directory. A solver return after the synthesis cutoff counts as a timeout.

The synthesis timer starts before YALMIP is cleared for each problem and ends when the SDP call returns. As in the upstream code, startup, license setup and output formatting are outside the timer. The parenthesized total in Table 1 adds independent formula construction and verification time. File loading, evidence checks and witness extraction are excluded. The first case includes the cold start of solver functions. The table uses one complete run, with no selection across attempts.
