# Recipe R4: CFL by Lagrangian relaxation, with `PrimalProximalHeur` {#rec-R4}

[Source: [`tests/CapacitatedFacilityLocationBlock/CFLBForm-ld.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBForm-ld.txt)
and the files it leads to, run by the `CFL_test` of
[Recipe R3](R3-cfl-three-ways.md#rec-R3) in
[`batches/batch-ld`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/batches/batch-ld);
[`LagrangianDualSolver.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h),
[`PrimalProximalHeur.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/PrimalProximalHeur.h),
[`R3BSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/R3BSolver.h)]

We are concerned in this recipe with the solution of a Capacitated
Facility Location problem by *Lagrangian relaxation*: the problem is
put in its knapsack formulation, the customer satisfaction constraints
(and the bound on the number of open facilities) are dualized by a
`LagrangianDualSolver`, and the result is a strong
lower bound together with a convexified primal solution. The
convexified (fractional) solution is then turned into feasible ones by
`PrimalProximalHeur`, which derives from `LagrangianDualSolver` and takes
its place in the same configuration file, although some parameters
change meaning in the exchange; all this rests on the decomposition
machinery of Chapters [12](12-sub-block.md#ch-12) and
[14](14-lag-benders-bfunction.md#ch-14).

## Concepts used

- the tree of sub-`Block`s of KskForm ([Chapter 12](12-sub-block.md#ch-12));
- `LagBFunction` and `LagrangianDualSolver`
  ([Chapter 14](14-lag-benders-bfunction.md#ch-14));
- `BundleSolver` and the reoptimization vocabulary
  ([Chapter 13](13-function-family.md#ch-13));
- the configuration of the formulation and of the `Solver`
  ([Chapter 11](11-configuration.md#ch-11)), and the `R3BSolver` (since
  SMS++ 0.9.0) that solves a `Block` through an R3 Block of it
  ([§10.9](10-r3block.md#sec-10-9)).

## What the configuration sets up

The driver is the `CFL_test` of [Recipe R3](R3-cfl-three-ways.md#rec-R3). The
list
[`CFLBForm-ld.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBForm-ld.txt)
names the two files of the original `Block` $B_1$: its `BlockConfig`
[`CFLBCfg-NF-SF.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBCfg-NF-SF.txt)
(the natural formulation) and its `BlockSolverConfig`
[`CFLBSCfg-ld.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBSCfg-ld.txt),
which registers two `:Solver`s, a `GRBMILPSolver` computing the strong
continuous relaxation of $B_1$ (`intRelaxIntVars` 2, `intCutSepPar` 1) and an
`R3BSolver`. The latter solves $B_1$ through an R3 Block $B_2$ of it, which it
makes and keeps in sync out of the three files named by
[`R3BSCfg-ld.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/R3BSCfg-ld.txt),
the extra `Configuration` of its `ComputeConfig`:
[`R3BCfg-copy.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/R3BCfg-copy.txt),
by which $B_2$ is a copy, and the two files below, which are therefore the
ones that matter here.

- [`CFLBCfg-KF-LD.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBCfg-KF-LD.txt) puts the copy in the knapsack
  formulation (a `SimpleConfiguration< int >` of value 1 in the
  `f_static_variables_Configuration`, and the same in the
  `f_structure_Configuration`, by which the sub-`Block`s exist as soon as
  the `BlockConfig` is applied). As
  [Chapter 12](12-sub-block.md#ch-12) described, this grows one
  `BinaryKnapsackBlock` sub-`Block` per facility, leaving only the
  linking constraints in the master, i.e., $\sum_i X_{ij} = 1$ and the row
  $\sum_i Y_i \le k$ of the bound $k$ on the number of open facilities
  (the number of facilities if there is none). Its
  `f_static_constraints_Configuration` of value 9 builds these linking
  constraints (bits 0 and 3; the second since SMS++ 0.9.0, the value having
  been 1 before), but not the abstract knapsack constraints inside the
  sub-`Block`s, which bit 1 (value 2) would build. They are not needed,
  since the knapsack `Solver`s used here read the physical data of their
  `BinaryKnapsackBlock`, and a leaf `:MILPSolver` generates the abstract
  representation of its `Block` by itself when it is registered.
- [`CFLBSCfg-ld-LDS.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBSCfg-ld-LDS.txt) attaches a single `LagrangianDualSolver`, with
  a `ComputeConfig` whose parameters mostly configure the inner
  `Solver` that drives the dual (`str_LDSlv_ISName`, here
  `BundleSolver`): the norm of the stopping condition, the size of the
  bundle per component, the strategy of the proximal parameter, and so
  on. Its `str_LagBF_BSCfg` names the `BlockSolverConfig` of the
  knapsacks of the facilities, [`LPBSCfg-K-DP.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/LPBSCfg-K-DP.txt).

With this, `LagrangianDualSolver`
([§14.2](14-lag-benders-bfunction.md#sec-14-2)) builds a hidden
`LagrangianDualBlock`, wraps the `BinaryKnapsackBlock` of each facility
in a `LagBFunction` that dualizes the linking constraints, and runs the
inner `BundleSolver` on the sum of those `LagBFunction`s. Each
`LagBFunction` is evaluated by solving its knapsack, by a `CoreDPBinaryKnapsackSolver` in [`LPBSCfg-K-DP.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/LPBSCfg-K-DP.txt) or
by a `:MILPSolver` ([`LPBSCfg-K-CX.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/LPBSCfg-K-CX.txt), or [`LPBSCfg-K-LP.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/LPBSCfg-K-LP.txt) for the
continuous relaxation of the knapsack), and the solutions of the
knapsacks are combined into the convexified primal solution that the
dual returns with the bound.

```text
            LagrangianDualBlock (hidden, built by LagrangianDualSolver)
              |   BundleSolver drives the dual over the sum below
              +-- LagBFunction_0  --> BinaryKnapsackBlock (facility 0)  --> DP solver
              +-- LagBFunction_1  --> BinaryKnapsackBlock (facility 1)  --> DP solver
              +-- ...
   master CFL Block: linking constraints, satisfaction and maxF (dualized)
```

## How a solve proceeds

The arrangement is made by applying configuration files, and no
line of the driver is specific to it; on the side of $B_2$, the pieces
are built and used in the following order.

<span id="alg-R4-1"></span>**Algorithm R4.1** (Lagrangian dual of the CFL
through an R3 Block).

```text
 1  B₂ ← the R3 Block of B₁ described by R3BCfg-copy.txt (a copy)
 2  apply CFLBCfg-KF-LD.txt to B₂     (KskForm: its structure grows the Kᵢ)
 3  generate the abstract Variables of B₂ and of the sub-Blocks Kᵢ
 4  apply CFLBSCfg-ld-LDS.txt to B₂: it registers a LagrangianDualSolver S
 5  for each facility i:
 6      Lᵢ ← a LagBFunction holding Kᵢ, with the linking rows dualized
 7      apply LPBSCfg-K-DP.txt to Kᵢ              (the knapsack Solver)
 8  register the inner Solver (str_LDSlv_ISName) to the Block of ∑ᵢ Lᵢ
 9  compute S: the inner Solver optimizes ∑ᵢ Lᵢ over the multipliers
10  return the bound of S, and its convexified solution mapped back to B₁
```

Steps 1 to 4 are made by `R3BSolver` as soon as it has both its `Block`
and its `ComputeConfig`
([`R3BSolver.cpp`](https://gitlab.com/smspp/smspp/-/blob/develop/src/R3BSolver.cpp)). Steps 5 to 8 are made by
`LagrangianDualSolver::set_Block()`
([`LagrangianDualSolver.cpp`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/src/LagrangianDualSolver.cpp)), which makes each $K_i$ the
inner `Block` of its $L_i$ (or a copy of it, if `int_LDSlv_iBCopy` is
nonzero). The $K_i$ stay in the $L_i$ only while the inner `:Solver`
runs and while a solution is read, and are given back to $B_2$ in
between ([§14.2](14-lag-benders-bfunction.md#sec-14-2)). Step 10 is
made by `R3BSolver::get_lb()` and `R3BSolver::get_var_solution()`; both
bounds of the inner `:Solver` are valid for $B_1$, since the copy is a
Reformulation (`intR3BKind` 0, the default).

## Walk-through

- The `BlockConfig` selects KskForm
  ([§11.8](11-configuration.md#sec-11-8)), and its structure
  `Configuration` builds the tree of the `BinaryKnapsackBlock`s as soon as
  it is applied ([§12.5](12-sub-block.md#sec-12-5)), while the generation of
  the abstract representation builds the linking constraints, the only
  `Constraint`s of the master, as `LagrangianDualSolver` requires
  ([§14.2](14-lag-benders-bfunction.md#sec-14-2)).
- `LagrangianDualSolver` is a `CDASolver`
  ([Chapter 6](06-solver.md#ch-6)): `compute()` solves the Lagrangian
  dual, the bound is read with `get_lb()` (the CFL being a
  minimization), and the convexified primal solution is read from the
  `Variable`s of the `Block` once `get_var_solution()` has written it
  there (`Block::get_valid_lower_bound()` gives instead a bound that the
  `:Block` computes from its own data, independently of any `:Solver`).
- The reoptimization vocabulary of
  [Chapter 13](13-function-family.md#ch-13) makes the inner loop
  efficient. The multipliers are the outer `Variable`s of the
  `LagBFunction`s, and moving them changes the Lagrangian costs of the
  knapsacks, which the knapsack `Solver`s absorb as changes of profits;
  meanwhile, the bundle keeps the linearizations of
  [Lemma 14.1](14-lag-benders-bfunction.md#lem-14-1), which do not
  depend on the point.

## From a bound to a feasible solution: `PrimalProximalHeur`

`LagrangianDualSolver` returns a bound and a convexified primal
solution, which is in general fractional, hence not a feasible CFL
solution. Feasible ones are obtained by
[`PrimalProximalHeur`](https://smspp.gitlab.io/smspp-project/d4/d41/class_s_m_spp__di__unipi__it_1_1_primal_proximal_heur.html),
which derives from `LagrangianDualSolver` and implements the
primal-proximal heuristic of
[Daniilidis and Lemaréchal 2005](Z-bibliography.md#ref-daniilidis2005).
At each iteration, it augments the Lagrangian objective with a quadratic
proximal term $M \lVert x - \hat x \rVert^2$ that pushes the
convexified solution towards a point $\hat x$ (the proximal center),
and keeps the best feasible solutions found along the way. The term can
be passed to the inner `LagrangianDualSolver` as a change of the linear
costs because of the following identity.

<span id="lem-R4-1"></span>**Lemma R4.1.** *For $x \in \{0, 1\}^n$ and any
$\hat x \in \mathbb{R}^n$, $\lVert x - \hat x \rVert^2 = \sum_i (1 - 2 \hat
x_i) x_i + \lVert \hat x \rVert^2$; hence, on binary points the proximal term
is an affine function of $x$.*

*Proof.* $\lVert x - \hat x \rVert^2 = \sum_i ( x_i^2 - 2 \hat x_i x_i +
\hat x_i^2 )$, and $x_i^2 = x_i$ for $x_i \in \{0, 1\}$. $\square$

Hence, the heuristic only changes the objective coefficients of the
binary `Variable`s by $M (1 - 2 \hat x_i)$ (the constant being
irrelevant), which the `LagBFunction`s pass to their knapsacks as
ordinary changes of costs. The original coefficients, which the term is
taken off to and of which the value of a recovered solution is made, are
read again after any change of the costs of a component, also one made
while the component is with its father (since SMS++ 0.9.0).
The switch is made in [`CFLBSCfg-ld-LDS.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/CFLBSCfg-ld-LDS.txt) by replacing the name `LagrangianDualSolver`
with `PrimalProximalHeur`, which accepts all the parameters of the
former; however, some of them then refer to the
heuristic rather than to the inner `:Solver`
([`PrimalProximalHeur.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/PrimalProximalHeur.h)), and the file has to be
adapted accordingly:

- `intMaxIter`, `dblRelAcc` and `dblMaxTime` are those of the heuristic
  as a whole and are not passed to the inner `:Solver`, whose own
  iteration limit and accuracy go in the `ComputeConfig` of the file
  named by `str_LDSlv_ISCfg`;
- `intMaxThread` is the number of threads that solve the components of
  the consensus recovery, the calling one included (1 by default, and 0 for
  one per core), and it is not passed to the inner `:Solver` either (since
  SMS++ 0.9.0; before, it counted the threads besides the calling one, 0 by
  default);
- `intLogVerb` encodes two verbosities as $v + 4 w$, $v \in \{0, 1, 2,
  3\}$ being that of the heuristic and $w$ the one passed on to the inner
  `:Solver`; hence, the value 2 of the shipped file would give a detailed
  log of the heuristic and a silent `BundleSolver`. The value $v = 3$
  (since SMS++ 0.9.0) adds to that log the `PPHSTAT` lines, with the
  distance of each solution from the proximal center and the times of the
  Lagrangian Dual and of the primal recovery.

The heuristic adds a few parameters, chiefly `dbl_penaltyFactor` (the
$M$, 0 by default, with which the heuristic reduces to a warm-started
`LagrangianDualSolver`) and `intMaxSol` (how many of the feasible
solutions found are kept, 1 by default). Also, `strRecoveryBSC` is the
`BlockSolverConfig` of the *primal recovery*, i.e., of the `:Solver`
that solves the restricted problem on the `Block`, coupling constraints
included, with the binary `Variable`s driven by the proximal term fixed
at their (rounded) values; its optimum is then a feasible completion of
the integer point. If that problem is infeasible, it is solved again with
only the binaries at 1 fixed, and then with none fixed. Each of these
problems is a restriction of the original one, and hence any of its
solutions gives a valid upper bound. Also, a `:Solver` of `strRecoveryBSC`
that returns `kLowPrecision` with a solution, as a heuristic does, counts
as one that has found it (since SMS++ 0.9.0). An integral convexified
solution that fails the feasibility check once its binary `Variable`s are
rounded, because of the tiny values that the linearizations weighted next
to nothing leave on the continuous ones, is passed to this recovery with
the binaries fixed rather than discarded, and the `:Solver` of
`strRecoveryBSC` may be any `:Solver`, since only its primal solution is
read (since SMS++ 0.9.0). The default of `strRecoveryBSC` is
`RecoveryCfg.txt`, installed with the module in
`share/LagrangianDualSolver`, which attaches a `GRBMILPSolver`. With the
empty string (written `-` in a configuration file, whose strings cannot be
empty) there is no recovery, and the only feasible solutions are the
iterates that happen to be feasible.

The other parameters of the heuristic are described in
[`PrimalProximalHeur.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/PrimalProximalHeur.h).
The parameter `strWarmStartBSC` names the `BlockSolverConfig` of a
`:Solver` that computes a warm start for the multipliers (none by default),
and `intUseWarmStartPSol` takes its primal solution as the first proximal
center. With `intWarmStartOnce` (since SMS++ 0.9.0), that warm start is run
only once, in `set_Block()`; in a branch-and-bound it is then solved at the
root, and the other nodes start from the multipliers of their father. The
recovery is skipped by `intNoRecoveryIfFeasible` when the point is already
feasible, and it is given the best solution found as a MIP start by
`intRecoveryMIPStart`. Also, `intPenConstrBins` penalizes the binaries that
appear in the `Constraint`s of a sub-`Block` but not in its `Objective`.
The restricted problems of the recovery are solved on a copy of the `Block`
configured by the `BlockConfig` of `strRecoveryBCfg` (say, with the rows that
the formulation of the Lagrangian dual leaves out), if it is not empty, rather
than on the `Block` itself; the fixings are carried over to the copy by
position, as are the weights of the `Block` and of its sub-`Block`s at any
depth, once the abstract `Variable`s of the copy are generated (since SMS++
0.9.0; before, the copy had none), and its solution is mapped back. The copy is made with the
`Block` `read_lock()`-ed with the identity of the `PrimalProximalHeur`,
unless it owns it already (since SMS++ 0.9.0; before, with no lock), and
`compute()` throws `std::runtime_error` if it cannot. With `intRecoveryStart` the best
solution found is written into the `Variable`s that a stage of the recovery
does not fix before its `:Solver` is called (in the stage that fixes nothing
whatever the `:Solver` is, in the other two only when it is not a
`:MILPSolver`, which gets it by `intRecoveryMIPStart`), so that a heuristic
that improves the point the `Variable`s hold starts from it; with
`intRecoveryPrices` the current multipliers are written as the dual values of
the relaxed `Constraint`s, where a `:Solver` that prices its moves by them
finds them. Two more `:Solver`s start from the incumbent, i.e., the best
solution found since `set_Block()`. The one of `strImproveBSC` (say, a local
search), which is made once and kept until the next `set_Block()`, runs at the
end of the first `compute()` that comes after more than `intImproveAfter`
calls and `dblImproveAfter` seconds since `set_Block()`, so that a
branch-and-bound that closes the instance fast spends no time on it at the
root, and then at the end of each one where the incumbent has improved. The
one of `strRINSBSC`, typically a `:MILPSolver` with a limit on the nodes,
solves every `intRINSFreq` calls, and whenever the incumbent has improved,
the restricted problem of RINS ([Danna et al.
2005](Z-bibliography.md#ref-danna2005)), where the binaries whose value in
the convexified solution is within `dblRINSAgreeTol` of the one in the
incumbent are fixed to the latter and the incumbent is the MIP start. All of
these are off by default (since SMS++ 0.9.0). On the Generalized Assignment
Problem the recovery and the improvement may also be the
`RepairGeneralizedAssignmentSolver` of its module, a greedy construction and a
local search in place of a restricted MIP.
Finally, `dblMaxTime` is the time given to the heuristic as a whole, out of
which the iterations leave a reserve for the final recovery (the
`dblMaxTime` of the `:Solver` of `strRecoveryBSC`, but at most half of the
total).

The parameters of the heuristic are collected in [Table
R4.1](R4-cfl-lagrangian.md#tab-R4-1), while those of the
`LagrangianDualSolver` from which it derives are in [Table
14.2](14-lag-benders-bfunction.md#tab-14-2).

<span id="tab-R4-1"></span>**Table R4.1.** The parameters of
`PrimalProximalHeur` and their defaults.

| Parameter | Default | Meaning |
|---|---|---|
| `dbl_penaltyFactor` | 0 | the $M$ of the proximal term; each penalized cost becomes $c_i + M (1 - 2 \hat x_i)$ |
| `intMaxSol` | 1 | feasible solutions kept |
| `intMaxIter`, `dblRelAcc`, `dblMaxTime` | those of `Solver` | of the heuristic as a whole, not of the inner `:Solver` |
| `intMaxThread` | 1 | threads of the consensus recovery, the calling one included (since SMS++ 0.9.0) |
| `intLogVerb` | 0 | $v + 4 w$, $v$ of the heuristic and $w$ of the inner `:Solver` |
| `intUseWarmStartPSol` | 0 | 1 takes the primal solution of the warm start as the first center |
| `intWarmStartOnce` | 0 | 1 runs the warm start once, in `set_Block()` (since SMS++ 0.9.0) |
| `intNoRecoveryIfFeasible` | 0 | 1 skips the recovery of a point already feasible |
| `intRecoveryMIPStart` | 0 | 1 gives the recovery the best solution as a MIP start |
| `intPenConstrBins` | 0 | 1 also penalizes the binaries only in the `Constraint`s |
| `dblFAccSol` | $10^{-6}$ | largest relative violation of a recorded solution, the relaxed rows included (since SMS++ 0.9.0) |
| `strWarmStartBSC` | `""` | `BlockSolverConfig` of the warm start (none) |
| `strRecoveryBSC` | `RecoveryCfg.txt` | `BlockSolverConfig` of the primal recovery (`""`, or `-` in a file, none) |
| `strRecoveryBCfg` | `""` | `BlockConfig` of the copy the recovery is solved on (none: the `Block` itself) (since SMS++ 0.9.0) |
| `intRecoveryStart` | 0 | 1 starts the stages of the recovery from the best solution (since SMS++ 0.9.0) |
| `intRecoveryPrices` | 0 | 1 writes the multipliers as the duals of the relaxed rows before the recovery (since SMS++ 0.9.0) |
| `strImproveBSC` | `""` | `BlockSolverConfig` of the improvement of the incumbent (none) (since SMS++ 0.9.0) |
| `intImproveAfter`, `dblImproveAfter` | 0, 0 | calls and seconds since `set_Block()` before the first improvement (since SMS++ 0.9.0) |
| `strRINSBSC` | `""` | `BlockSolverConfig` of the restricted problem of RINS (none) (since SMS++ 0.9.0) |
| `intRINSFreq` | 0 | RINS every that many calls, and when the incumbent improves (0: never) (since SMS++ 0.9.0) |
| `dblRINSAgreeTol` | $10^{-2}$ | the most a binary may differ from the incumbent and be fixed by RINS (since SMS++ 0.9.0) |

## Expected behavior

- `LagrangianDualSolver` returns a strong lower bound, equal to the
  bound of the strong LP of [Recipe R3](R3-cfl-three-ways.md#rec-R3) for
  the splittable CFL ([Lemma R3.1](R3-cfl-three-ways.md#lem-R3-1)),
  together with a convexified primal solution that is optimal for the
  strong LP ([Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1)) but,
  in general, not integer. As in [Recipe R3](R3-cfl-three-ways.md#rec-R3),
  `CFL_test` checks that the bound of the `R3BSolver` agrees with that of
  the `GRBMILPSolver` on $B_1$.
- `PrimalProximalHeur` returns, as lower bound, that of the Lagrangian
  dual of its first iteration, which is unpenalized (with
  `dbl_penaltyFactor` 0 this is the bound of the inner `:Solver`, as for
  `LagrangianDualSolver`). However, when `intUseWarmStartPSol` is nonzero
  and a warm start is given by `strWarmStartBSC`, the first iteration is
  penalized as well, and the lower bound is $-\infty$. As upper bound it returns the
  value of the best feasible solution found, which comes from the primal
  recovery of `strRecoveryBSC`; it stops when the two are within
  `dblRelAcc` of each other, or at its limits. The quality of the
  feasible solutions depends on the penalty factor $M$, the main tuning
  parameter of the heuristic.

## Variations

*The leaf `Solver`.* The knapsacks of the facilities can be solved by
`CoreDPBinaryKnapsackSolver` or `DPBinaryKnapsackSolver` (exact, for
integer weights) or by a `:MILPSolver`, a choice made in the
configuration of the leaf `Block`s (the file named by `str_LagBF_BSCfg`)
that leaves the decomposition unchanged.

*In parallel.* Naming `ParallelBundleSolver` instead of `BundleSolver` as the
inner `:Solver` (`str_LDSlv_ISName`, a line already present, commented out, in
the file) evaluates the `LagBFunction`s of the facilities concurrently
([§19.4](19-nondifferentiable.md#sec-19-4)), which is sound since the
knapsacks are independent.

*Another inner `Solver`.* A `CDASolver` that minimizes a sum of
`C05Function`s can drive the dual in place of `BundleSolver`, e.g., the
`SubGradSolver` of [§19.6](19-nondifferentiable.md#sec-19-6), whose
step-size and deflection rules are named by `strStepsize` and
`strDeflection`. No shipped file does so on the CFL; the `ComputeConfig`
[`LDCfg-SG.txt`](https://gitlab.com/smspp/tests/-/blob/develop/GeneralizedAssignmentBlock/LDCfg-SG.txt)
of the battery of `GeneralizedAssignmentBlock` (since SMS++ 0.9.0,
[§D.2](D-concept-block-map.md#sec-D-2)) does it on a `Block` of the
same shape, i.e., a set of knapsacks linked by assignment constraints.

*The dual alone.* The two files of $B_2$ can be given to `CFL_test` as
those of the original `Block`, with `-B` and `-S` in place of `-F` (since
SMS++ 0.9.0), and then the Lagrangian dual is solved with no R3
Block and no comparison. For instance, `CFL_test cap41.txt -B
CFLBCfg-KF-LD.txt -S CFLBSCfg-ld-LDS.txt -n 0` solves it once, without the
rounds of random changes of the data, and with `-v 2` the log of the bundle
goes to the standard output rather than to `logLD.txt`. The tool
`smspp_cflblock_solver` takes the same `-B` and `-S` and does the same
outside of the tests.

*Tuning the heuristic.* `dbl_penaltyFactor` trades the pressure
towards integrality against the fidelity to the convexified solution:
too small an $M$ may not lead to any feasible point, while too large an
$M$ pins the solution to a possibly poor proximal center.
