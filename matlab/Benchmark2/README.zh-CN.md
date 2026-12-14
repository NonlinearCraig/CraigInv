# CraigInv · MATLAB 合成与 Mathematica 验证

本目录是 Benchmark 2 的独立实现。程序直接从 18 道题的声明生成候选，合成时不读取参考不变式、其他运行的输出或验证结果。旧版单条不等式脚本与本目录的入口相互独立。

[逐题结果与完整不变式](Results.md) · [合成程序](craig_solve.m) · [独立验证器](Verify.wls) · [输入](source-18.json)

## 在 Windows 上复跑

本次运行使用 MATLAB R2023a Update 7、YALMIP 20250626、MOSEK 11.1.10、Mathematica 14.0。MATLAB 路径中须有 yalmip 和 mosekopt，PowerShell 可调用 matlab.exe 和 wolframscript.exe。解压后在本目录运行以下命令。运行日志默认写入 runs 下的新目录。

```powershell
.\Run.ps1
```

若需指定许可证，可传入 `-LicenseFile` 和本机许可证文件的路径。脚本在结束时恢复原环境变量。请勿提交许可证文件。

单独指定 -Run main 或 -Run ablation 可只运行其中一组。两组均为同一个 CraigInv 配置，使用各自独立的 MATLAB 和 Mathematica 进程。脚本拒绝覆盖已有日志。

也可在本目录分开运行。先在 MATLAB 中调用以下函数。

```matlab
run_benchmark(fullfile(pwd,'runs','test'))
```

然后从 PowerShell 运行验证器。

```powershell
wolframscript -file .\Verify.wls .\runs\test
```

仅复核存档结果时，无需 MATLAB 和 MOSEK。以下命令将复核结果写入新的文件。再次执行时请选择其他文件名。

```powershell
wolframscript -file .\Verify.wls .\evidence\main .\main-recheck.json
wolframscript -file .\Verify.wls .\evidence\ablation .\ablation-recheck.json
```

## 输入与算法

[Wu 等人的 invSDP 仓库](https://github.com/EcstasyH/invSDP/tree/ae724b11a7d4365b8e7de4831d9da0763fd6985e/benchmarks/masked) 中 masked 列表前 18 项的程序声明按原字节保存，文件中的 status 和 paper_mask 是来源标注。运行配置由程序确定。所有带 _le 的条件列表都解释为每项小于等于零的合取。更新按 state 的顺序同时执行，实变量不另加有界域。

- 各题的变量分组、次数和已知条件定义在 `craig_solve.m` 中。sqrt 用 n 和 a 求 su、t，保留 a² ≤ n。wensley 使用四个非负条件和在 ve = vd 处得到的两个边界条件。验证器将所有这些条件放入待证不变式。
- MATLAB 将每个 z = P(y) 表示为共享系数的成对非严格不等式。从初态提取多项式恒等约束，用退出条件构造分离约束。MOSEK 单纯形法最小化系数及辅助变量的绝对值之和。预条件中的等式以正负成对多项式识别，使用多项式约化消元。
- 当初始候选没有通过分支残差测试时，在 YALMIP 中构造 Gram 矩阵半定规划。先固定多项式系数求每个分支的常数乘子矩阵，再固定矩阵更新系数。以两种符号的残差构造 SOS 约束，并消去依赖目标变量的残差项。当前入口的合成预算为每题 600 秒，最多精化 8 轮。主表和消融存档均采用这套设置。求解器使用剩余时间作为时限，MATLAB 在求解前后检查耗时。该预算不包括外部符号验证。
- MATLAB 采用双精度数值计算和有理数恢复。残差小只用于结束求解。成功必须有 Mathematica 的独立精确验证。该实现移植自项目的 masked GramSOS 实验，使用 MATLAB 数值线性规划代替 Wolfram 的精确初始化。不同最优解可能改变初始候选及精化次数。

## 验证与日志

每次 MATLAB 运行输出 candidates.json，记录输入、MATLAB 文件的 SHA-256、数值求解时间、初始系数、每轮优化和最终系数。initial 和 candidate 的每一行先列出 y 的单项式指数，再按 z 的顺序列出所有分子，最后列出所有正分母。所有数据都是整数。trace 内的 A、B 分别对应乘子和系数优化。

Verify.wls 在独立内核中校验输入及代码摘要、题目次序、变量分组、模板、侧条件、系数格式和轨迹末项。它以有理数重建不变式，并用 Resolve 在实数域中查找下列反例。

1. 初态满足 Pre 却不满足 Inv。
2. 满足 Inv、循环守卫及分支条件，执行同步更新后违反 Inv。
3. 满足 Inv 且退出循环，却违反 Post。

每次共 18 + 53 + 18 项主检查。只有全部得到 unsat 才能判为通过。每个反例查询的时限为 15 秒，未能判定的查询不会计入通过。verification.json 还单列初态可满足性、初始候选的一步覆盖、初始分离、各分支归纳性及闭退出区域检查。后置条件恒真的题目仍须满足完整初始条件和分支归纳性。

## 时间口径

合成时间从单题解析开始，包括建立模型、求解、残差测试和有理数恢复。最终验证计入 Mathematica 构造公式、重建最终候选及执行三类主检查的时间。两者相加得到含验证时间。未计入进程启动、共享文件读取、许可证自检、YALMIP 清理、日志读写及额外的初始候选审计。第一题包含首次使用相关函数的开销。未扣除首题耗时。数值来自单次运行，机器负载会影响计时。

初始化深度 `r=0`。初值只需覆盖前置条件并满足退出分离约束。此后才构造分支映射。A1 仅用于记录一步覆盖情况。OnlyCraig 的成功需要初值通过初始性、各分支归纳保持和退出检查。

固定乘子后，仅当缺失系数在初始化及全部分支约束中对应的列均严格为零时才可将其设为零。两次运行中均只有 readerswriters 触发此项，对应第 17 个系数。最终不变式由独立的精确验证器确认。
