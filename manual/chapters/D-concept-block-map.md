# Appendix D: concept-to-Block map {#app-D}

[Source: the registrations in the factories
(`SMSpp_insert_in_factory_cpp_*`) in the `src/` of each module, and the
class comments of the headers named in [§D.2](D-concept-block-map.md#sec-D-2)]

We are concerned in this appendix with the cross-index of the manual: for each
concept, the `Block` (or other class) that carries the worked example and the
sections where the example is developed. The manual threads three running
`Block`s through the whole of Part II and Part III, using whichever one shows
a given concept most clearly: `MCFBlock` (a leaf `Block` with a wrapper-style
specialized `Solver`), `BinaryKnapsackBlock` (a leaf `Block` with a *native*
specialized `Solver`), and `CapacitatedFacilityLocationBlock` (a non-leaf
`Block` with four formulations, a non-trivial `R3Block`, and a hidden
`BendersBFunction`). The table below maps the concepts to them;
[§D.1](D-concept-block-map.md#sec-D-1) lists the `:Block`s and `:Solver`s that
every module of the distribution registers, and
[§D.2](D-concept-block-map.md#sec-D-2) describes the modules that no chapter
develops, together with two results on their decompositions that follow from
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1).

| Concept | Illustrated mainly by | Section(s) |
|---|---|---|
| `Block` tree, the identity-is-address rule | `MCFBlock` | [§4](04-block.md#ch-4) |
| `Variable` / `Constraint` / `Objective` | `BinaryKnapsackBlock` | [§5](05-variable-constraint-objective.md#ch-5) |
| Specialized `Solver` on a leaf `Block` (wrapper) | `MCFSolver` | [§6](06-solver.md#ch-6) |
| Specialized `Solver` on a leaf `Block` (native) | `DPBinaryKnapsackSolver` | [§6](06-solver.md#ch-6), [R2](R2-knapsack-reopt.md#rec-R2) |
| `is_feasible` / `is_dual_feasible` / `is_optimal` | `MCFBlock` | [§6](06-solver.md#ch-6), [§7](07-physical-abstract.md#ch-7) |
| Physical vs abstract representation | `MCFBlock`, `BinaryKnapsackBlock` | [§7](07-physical-abstract.md#ch-7) |
| `Modification`, abstract `Modification`, the Janus discipline | `MCFBlock`, `BinaryKnapsackBlock` | [§8](08-modification-janus.md#ch-8) |
| Typing a `Modification` by `memo_cast()` (since SMS++ 0.9.0) | `BinPackingBlock` (pedagogical) | [§8](08-modification-janus.md#ch-8), [§A.6](A-writing-block.md#sec-A-6) |
| `Solution` (`Block`-specific, physical and abstract) | `MCFSolution`, `BinaryKnapsackSolution` | [§9](09-solution.md#ch-9) |
| Reduced cost of a `ColVariable` out of the dual values, `reduced_cost()` (since SMS++ 0.9.0) | the abstract representation of any `Block` | [§9.4](09-solution.md#sec-9-4) |
| R3 Block (non-trivial relaxation) | CFL, `MCFBlock` flow relaxation | [§10](10-r3block.md#ch-10), [R3](R3-cfl-three-ways.md#rec-R3) |
| The LP dual of an `AbstractBlock`, or of the mirror of any `Block`, as an R3 Block that follows the changes of the costs and of the sides (since SMS++ 0.9.0) | any `AbstractBlock` that is an LP | [§10.4](10-r3block.md#sec-10-4) |
| The primal solution of an `AbstractBlock` solved through its LP dual, by the `R3BSolver` with `intR3BDualSol` (since SMS++ 0.9.0) | any `AbstractBlock` that is an LP | [§10.4](10-r3block.md#sec-10-4), [§10.9](10-r3block.md#sec-10-9) |
| The copy as R3 Block through the netCDF group in memory (since SMS++ 0.9.0) | `UCBlock`, `UnitBlock`, `NetworkBlock` | [§10.4](10-r3block.md#sec-10-4) |
| Keeping an R3 Block in sync (`UpdateSolver`), and solving a `Block` through it (`R3BSolver`, since SMS++ 0.9.0) | CFL, `MCFBlock` flow relaxation | [§10.6](10-r3block.md#sec-10-6), [§10.9](10-r3block.md#sec-10-9), [R3](R3-cfl-three-ways.md#rec-R3), [R4](R4-cfl-lagrangian.md#rec-R4), [R5](R5-cfl-benders.md#rec-R5) |
| `Configuration` tree, `[C/O/R]BlockConfig` | CFL formulations | [§11](11-configuration.md#ch-11) |
| Sub-`Block` composition and recursive `Modification` flow | CFL / KskForm with `BinaryKnapsackBlock` sub-`Block`s | [§12](12-sub-block.md#ch-12), [R4](R4-cfl-lagrangian.md#rec-R4) |
| The `Function` family (C05/C15, linear / quadratic / polyhedral) | `MCFBlock`, `BinaryKnapsackBlock` | [§13](13-function-family.md#ch-13) |
| `LagBFunction` wrapping a `Block` | CFL / KskForm | [§14](14-lag-benders-bfunction.md#ch-14), [R4](R4-cfl-lagrangian.md#rec-R4) |
| `BendersBFunction` wrapping a `Block` | CFL / BenForm | [§14](14-lag-benders-bfunction.md#ch-14), [R5](R5-cfl-benders.md#rec-R5) |
| The methods factory | `BinaryKnapsackBlock::chg_weights` | [§15](15-methods-factory.md#ch-15), [R2](R2-knapsack-reopt.md#rec-R2) |
| `Change` | `BinaryKnapsackBlockChange` | [§16](16-change.md#ch-16), [R2](R2-knapsack-reopt.md#rec-R2) |
| Parallel / asynchronous computation (`lock`, `compute_async`, `State`) | CFL / KskForm with a parallel `BundleSolver` | [§17](17-parallel.md#ch-17) |
| Factories and netCDF [de]serialization | all three `Block`s | [§18](18-factories-netcdf.md#ch-18), [R3](R3-cfl-three-ways.md#rec-R3) |
| Factories across shared libraries, and plugins (since SMS++ 0.9.0) | `BinPackingBlock` (pedagogical) | [§18.7](18-factories-netcdf.md#sec-18-7), [§18.8](18-factories-netcdf.md#sec-18-8), [§A.2](A-writing-block.md#sec-A-2) |
| `LagrangianDualSolver` | CFL / KskForm | [R4](R4-cfl-lagrangian.md#rec-R4) |
| `PrimalProximalHeur` | CFL / KskForm | [R4](R4-cfl-lagrangian.md#rec-R4) |
| The nondifferentiable `:Solver`s (bundle, subgradient, Frank-Wolfe) | CFL / KskForm, `GeneralizedAssignmentBlock` (since SMS++ 0.9.0) | [§19](19-nondifferentiable.md#ch-19), [R4](R4-cfl-lagrangian.md#rec-R4), [§D.2](D-concept-block-map.md#sec-D-2) |
| Benders cuts generated on the request of the master `:MILPSolver` | CFL / BenForm | [R5](R5-cfl-benders.md#rec-R5) |
| `BendersDecompositionSolver` | CFL as a two-level `AbstractBlock` | [§14.6](14-lag-benders-bfunction.md#sec-14-6), [R5](R5-cfl-benders.md#rec-R5) |
| Writing a new `:Block`, `:Solver`, `:Modification` / `:Change` from scratch | `BinPackingBlock` (pedagogical) | Appendices [A](A-writing-block.md#app-A), [B](B-writing-solver.md#app-B), [C](C-writing-modification.md#app-C) |

Read the table in either direction: a reader following a concept can
jump to the `Block` that exercises it, and a reader interested in one
of the three `Block`s can collect, by scanning the middle column, every
place that `Block` appears in the manual.

## D.1 The modules of the distribution {#sec-D-1}

The concepts above are not confined to the three running `Block`s: every
module of the umbrella project ([§2.2](02-installation.md#sec-2-2)) exercises
some of them, and its sources are a further worked example of each. For the
reader who wants one, the table lists the modules of the umbrella with the
`:Block`s and the `:Solver`s they register in the factories ([Chapter
18](18-factories-netcdf.md#ch-18)); the classes of the core library are in the
first row, and the bases of a module that are not in the factories (e.g.,
`NetworkBlock`, `SATSolver`) are left out. A `:Solver` that depends on an
optional external library is in the factory only if the module has been built
with it ([Chapter 2](02-installation.md#ch-2)); the rules of `SubGradSolver`
and the branching rule of `SATBlock` are in factories of their own, and are
named in the configuration of the `:Solver` that uses them.

| Module | `:Block`s | `:Solver`s |
|------|----------|----------|
| `SMS++` (core) | `AbstractBlock`, `PolyhedralFunctionBlock`, `MasterProblemBlock`, `BendersBlock`, `LagBFunction` and `BendersBFunction` (also `C05Function`s) | `UpdateSolver`, `R3BSolver`, `BoxSolver`, `FakeSolver` |
| `MCFBlock` | `MCFBlock` | |
| `MCFClassSolver` | | `MCFSolver` (a template over the `MCFClass` solvers) |
| `MCFLemonSolver` | | `MCFLemonSolverNetworkSimplex`, `MCFLemonSolverCycleCanceling`, `MCFLemonSolverCostScaling`, `MCFLemonSolverCapacityScaling`, each as `< GR , C , V >` with `GR` either `SmartDigraph` or `MCFListDigraph` |
| `MMCFBlock` | `MMCFBlock`, `MMCFNetworkDesignBlock` | `MMCFMaxMinSolver` (since SMS++ 0.9.0) |
| `BinaryKnapsackBlock` | `BinaryKnapsackBlock` | `DPBinaryKnapsackSolver`, `CoreDPBinaryKnapsackSolver`, `COMBOBinaryKnapsackSolver`, `RECORDBinaryKnapsackSolver` (these two with COMBO and RECORD), `GreedyRelaxationBinaryKnapsackSolver` |
| `MultiKnapsackAssignBlock` | `MultiKnapsackAssignBlock` | |
| `GeneralizedAssignmentBlock` | `GeneralizedAssignmentBlock` | `RepairGeneralizedAssignmentSolver` (since the next release) |
| `CapacitatedFacilityLocationBlock` | `CapacitatedFacilityLocationBlock` | |
| `UCBlock` | `UCBlock`, `UnitBlock`, `ThermalUnitBlock`, `NuclearUnitBlock`, `HydroUnitBlock`, `HydroSystemUnitBlock`, `BatteryUnitBlock`, `IntermittentUnitBlock`, `SlackUnitBlock`, `ConversionUnitBlock`, `DCNetworkBlock`, `ACNetworkBlock`, `OTSNetworkBlock`, `ECNetworkBlock`, `DesignNetworkBlock` | `ThermalUnitDPSolver`, `ThermalUnitExtDPSolver`, `NuclearUnitDPSolver` (since SMS++ 0.9.0), `NuclearUnitExtDPSolver` |
| `InvestmentBlock` | `InvestmentBlock`, `InvestmentFunction` (also a `C05Function`) | |
| `StochasticBlock` | `StochasticBlock`, `ScenarioReductionBlock` | |
| `TwoStageStochasticBlock` | `TwoStageStochasticBlock` | |
| `MultiStageStochasticBlock` | `MultiStageStochasticBlock` | |
| `SDDPBlock` | `SDDPBlock` | `SDDPSolver`, `ParallelSDDPSolver`, `SDDPGreedySolver`, `SDDPSimulationSolver` |
| `ScenarioReductionSolver` | | `ScenarioReductionSolver`, `CSSCScenarioReductionSolver` |
| `LukFiBlock` | `LukFiBlock` | |
| `SVMBlock` | `SVCBlock`, `SVRBlock` | `SMOSolver`, `LIBSVMSolver`, `LIBLINEARSolver` |
| `SingleFlowDCRBlock` | `SingleFlowDCRBlock`, `MultiFlowDCRBlock` | `SingleFlowDCRBendersSolver` |
| `SATBlock` | `SATBlock` | `CaDiCaLSATSolver`, `MiniSATSolver`; the branching rule `GQSAT` in the library `SATBlockML`, built where Torch is |
| `CSPBlock` (since SMS++ 0.9.0) | `CSPBlock` | `FlatZincCSPSolver`, `TableCSPSolver` |
| `PlanningBlock` (since SMS++ 0.9.0) | `PlanningBlock` | `PlanningRelaxationSolver`, `FastDownwardSolver`, `PlanningSearchSolver` |
| `SatellitesBlock` | `SatelliteBlock`, `SingleTargetBlock`, `MultiTargetBlock`, `MultiTargetBlockv2`, `ConstellationBlock`, `DiscreteSatelliteBlock`, `DiscreteConstellationBlock` | `SatelliteSolver`, `DiscreteSatelliteSolver` |
| `HQPBlock` | `HQPBlock`, `HQPDistBlock` | `HQPSolver`, `HQPStageSolver`, `HQPDAQPSolver` (since SMS++ 0.9.0, built where DAQP is) |
| `MILPSolver` | | `MILPSolver` (which only builds the matrix form), `CPXMILPSolver`, `GRBMILPSolver`, `SCIPMILPSolver`, `HiGHSMILPSolver`, `MOSEKMILPSolver`, `ClarabelMILPSolver`, `DAQPMILPSolver`, `FASTQPAMILPSolver`, `HPIPMMILPSolver`, `OSQPMILPSolver`, `PERMONMILPSolver`, `PIPSMILPSolver`, `PIQPMILPSolver`, `ProxQPMILPSolver`, `QPMADMILPSolver`, `QPOASESMILPSolver`, `QuadProgMILPSolver` |
| `BundleSolver` | | `BundleSolver`, `ParallelBundleSolver`; `BundleSolverML` in the library `BundleSolverML`, built where Torch is |
| `BDMinQuadSolver` (not distributed) | | `BDMinQuadSolver` (a `:Solver` of the primal `MasterProblemBlock`) |
| `SubGradSolver` | | `SubGradSolver`, with the step-size rules `Polyak`, `ColorTV`, `FumeroTV`, `PrimalDual` and the deflection rules `Volume`, `PrimalDual` |
| `FrankWolfeSolver` | | `FrankWolfeSolver`, `IntegralityBarrierSolver` |
| `LagrangianDualSolver` | | `LagrangianDualSolver`, `PrimalProximalHeur`, `LagrangianDualRelaxationSolver`, `FakeCDASolver` (the default inner `Solver`, which does nothing); `LagrangianDualRelaxationSolverML` in the library `LagrangianDualSolverML`, built where Torch is |
| `BendersDecompositionSolver` | | `BendersDecompositionSolver` |
| `BranchAndXSolver` | | `BranchAndXSolver` |

## D.2 Notes on the other modules {#sec-D-2}

The modules developed in [§6.10](06-solver.md#sec-6-10) and in
[Chapter 19](19-nondifferentiable.md#ch-19) are recalled here in a short
paragraph each, with a link to their treatment, while the modules that
no chapter develops are described in full. For each of the latter we
give the model it represents, its `:Solver`s with their algorithm in a
sentence or two, the optional dependencies, the sources, and the shipped
configurations that show it in use; the details are in the headers.

*`SubGradSolver`.* The deflected, projected and possibly incremental
subgradient methods of
[Frangioni et al. 2017](Z-bibliography.md#ref-frangioni2017), on the
same `Block`s that `BundleSolver` reads, with the stepsize and
deflection rules registered in factories of their own; they are
developed in [§19.6](19-nondifferentiable.md#sec-19-6), and the module
has no external dependency.

*`FrankWolfeSolver` and `IntegralityBarrierSolver`.* The first minimizes
a differentiable function of the `Variable`s of the sub-`Block`s, plus
their `Objective`s, over the product of the convex hulls of their
feasible regions, the `:Solver`s of the sub-`Block`s acting as linear
minimization oracles; the second is a heuristic for a feasible point of
a mixed-integer linear program, which minimizes by `FrankWolfeSolver` a
nonconvex function whose global minima are the integer points. Both are
developed in [§19.7](19-nondifferentiable.md#sec-19-7), and the module
has no external dependency.

*The `:Solver`s that learn.* `BundleSolverML` is a `BundleSolver` that
sets the proximal parameter $t$ by a small neural network
([§19.4](19-nondifferentiable.md#sec-19-4)), and
`LagrangianDualRelaxationSolverML` a `LagrangianDualRelaxationSolver`
that learns its branching rule while the branch-and-bound proceeds
([§16.12](16-change.md#sec-16-12)); the branching rule `GQSAT` of
`SATBlock` is described with that module below. All three need Torch:
each is in a separate library (`BundleSolverML`,
`LagrangianDualSolverML`, `SATBlockML`), built only where Torch is
found, which a program has to link in order to use them.

*`BDMinQuadSolver`.* A `:Solver` of the primal `MasterProblemBlock` of
`BundleSolver`, in the proximal and in the doubly stabilized forms, by
the active-set method of
[Frangioni 1996](Z-bibliography.md#ref-frangioni1996), developed in
[§19.5](19-nondifferentiable.md#sec-19-5). The module is not
distributed, since its repository is private, and it is built only
where its submodule has been initialized by hand.

*The back-ends of `MILPSolver`.* The derived classes of `MILPSolver`,
with the class of problems each accepts and the CMake options that
build them, are in [§6.10](06-solver.md#sec-6-10) and
[Table 6.2](06-solver.md#tab-6-2); each engine is an optional
dependency, and PIPS-IPM++, the engine of `PIPSMILPSolver`, is
available on Linux only. Only `CPXMILPSolver`, `GRBMILPSolver` and
`SCIPMILPSolver` give a mixed-integer master the dynamic `Constraint`s
of its `Block` from a callback of the branch-and-cut
([Recipe R5](R5-cfl-benders.md#rec-R5)): `HiGHSMILPSolver` throws when
asked for user cuts, and it cannot yet give HiGHS the lazy constraints
it separates. The separation loop of `intRelaxIntVars` 2, which
`MILPSolver` itself runs around each solve of a continuous problem,
needs no callback and works with any back-end.

*`SATBlock`.* This `Block` represents the weighted partial MaxSAT
problem ([`SATBlock.h`](https://gitlab.com/smspp/satblock/-/blob/develop/include/SATBlock.h)). There are $n$ Boolean variables,
and clauses in the DIMACS convention, each with a weight, which is
infinite for a hard clause and finite and nonnegative for a soft one;
each variable also has a cost $c_i$ of any sign, paid if it is true.
One looks for values that satisfy the hard clauses and minimize the
weights of the violated soft ones plus the costs. Its abstract
representation is the MILP
$$
\min \Bigl\{ \sum_c w_c r_c + \sum_i c_i x_i \;:\;
\sum_{i \in P_c} x_i - \sum_{i \in N_c} x_i + r_c \ge 1 - |N_c|
\;\; \forall c ,\; x \in \{0, 1\}^n ,\; r \in \{0, 1\}^m \Bigr\} ,
$$
where $P_c$ and $N_c$ are the variables that appear in the clause $c$ as they
are and negated, and $r_c$ is fixed to 0 for a hard clause. The variables may
be dealt out to groups, out of which `set_structure()` builds one
sub-`SATBlock` per group. With `kRelaxation`, the clauses that link the groups
are rows of the father. With `kDecomposition`, each linking clause goes to the
group having most of its variables, which gets a copy of the variables of the
others, and the rows of the father are the equalities between the copies and
the originals; [Proposition D.1](D-concept-block-map.md#prop-D-1) below
compares the two Lagrangian bounds. `CaDiCaLSATSolver` and `MiniSATSolver`
solve the satisfiability problem of the hard clauses or, with `intMaxSAT` 1,
the MaxSAT problem by the core-guided OLL method of [Andres et al.
2012](Z-bibliography.md#ref-andres2012) and [Morgado et al.
2014](Z-bibliography.md#ref-morgado2014), incrementally over the calls. They
are also `:RelaxationSolver`s ([Chapter 16](16-change.md#ch-16)) for a
`BranchAndXSolver` that fixes the variables, and may delegate the choice of
the branching variable to a branching rule given by name, such as the `GQSAT`
of the library `SATBlockML`, a policy learned after [Kurin et al.
2020](Z-bibliography.md#ref-kurin2020) and run by Torch. CaDiCaL and MiniSat
are optional dependencies, each `:Solver` being built with its library. In the
battery of `SATBlock`,
[`BPar-R.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/BPar-R.txt)
and
[`BPar-D.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/BPar-D.txt)
give the two structures, relaxed by the `LagrangianDualSolver` of
`BSPar-LD.txt`, and `OLLCfg.txt` configures the OLL method.

*`SVMBlock`.* The abstract `SVMBlock`, with its concrete `SVCBlock` and
`SVRBlock`, represents the training of a Support Vector Machine for
classification and for regression
([`SVMBlock.h`](https://gitlab.com/smspp/svmblock/-/blob/develop/include/SVMBlock.h)). Both problems are instances of
one parametric problem over $N$ dual indices,
$$
\min_{w, b, \xi} \; \tfrac{1}{2} \lVert w \rVert^2 + C \sum_{k = 0}^{N - 1}
\xi_k^p \;:\; s_k ( \langle w , x_{i(k)} \rangle + b ) + \xi_k \ge r_k ,\;
\xi_k \ge 0 ,
$$
with $p \in \{1, 2\}$, to which the term $\tfrac{1}{2} b^2$ is added if
the bias is regularized. At the choice of the `Configuration`, the
abstract representation is this primal form (for the linear kernel
only), its Wolfe dual
$\max \{ - q^\top \alpha - \tfrac{1}{2} \alpha^\top Q \alpha :
0 \le \alpha \le u ,\; s^\top \alpha = 0 \}$, the only form for a
nonlinear kernel (without the equality if the bias is regularized), or
the dual with the weights $z = Z^\top \alpha$ made explicit; all three
have the same optimal value. For the linear kernel there are also two
structures, a consensus and a Benders one, whose chunks are
sub-`Block`s. `SMOSolver` reads the physical representation, solves the
dual by the two-multiplier step of
[Platt 1998](Z-bibliography.md#ref-platt1998) with the working set and
the stopping thresholds of
[Keerthi et al. 2001](Z-bibliography.md#ref-keerthi2001), and
reoptimizes after a change of the data. `LIBSVMSolver` and
`LIBLINEARSolver` wrap the two libraries, which are optional
dependencies. The battery of `SVMBlock` cross-checks these `:Solver`s
with `:MILPSolver`s on each formulation, and with a
`LagrangianDualSolver` on the consensus structure; its `test_bds.cpp`
sets the consensus and the Benders structures against each other on the
same instance.

*`CSPBlock`.* This `Block` represents a constraint
satisfaction problem of constraint programming
([`CSPBlock.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/CSPBlock.h)). Each of its $n$ variables has a finite
universe of integer values and a current domain within it, and each of
its $m$ constraints is of one of the kinds of a catalog (positive and
negative table, linear, all-different, element, cumulative), hard or soft
with a weight, and possibly inactive; a cost $c_{v,d}$ of any sign is paid
if the variable $v$ takes the value $d$. One looks for values in the
current domains that satisfy the active hard constraints and minimize
the costs plus the weights of the violated active soft constraints. The
abstract representation has one integer `ColVariable` per variable,
bounded by the extremes of its current domain, one `FRowConstraint` per
linear hard constraint with $\le$ or $=$, and one `:CSPConstraint` per
other hard constraint, which checks it and carries a linear relaxation
of it. Soft constraints and holes in the domains are not in it; the
costs are in it only with the indicators, which a `SimpleConfiguration<
int >` of value 1 as the configuration of the static variables asks for:
a binary $y_{v,d}$ per value of each universe, the rows
$\sum_d y_{v,d} = 1$ and $x_v = \sum_d d\, y_{v,d}$, and the `Objective`
$\min \sum_{v,d} c_{v,d}\, y_{v,d}$, whose changes (e.g., the
Lagrangian term of a `LagBFunction`) become changes of the costs.
Without them there is no abstract `Objective`. The variables may be dealt
out to groups, out of which `set_structure()` builds, with
`kDecomposition`, one sub-`CSPBlock` per group, as for `SATBlock`: a
constraint over more groups goes to the group having most of its
variables (the one of the first such variable of the scope in a tie),
which gets a copy of the variables of the others, and the rows of the
father are $y'_{v,d} - y_{v,d} = 0$ between the indicators of each copy
and of its original, so that `LagrangianDualSolver` gives the Lagrangian
decomposition, whose bound is the optimum over the intersection of the
convex hulls of the sub-`Block`s; each sub-`Block` gives its `Solution`
as a `ColVariableSolution` of its abstract representation. In a crossword
whose groups are the
slots, the rows of the father are the crossings, one per letter. The annotations of the search in
the solve item of FlatZinc (e.g., `int_search`) are kept, in netCDF too,
and written back, so that a backend explores the problem as the instance
asks. A `CSPBlockChange` represents the changes of the domains that a
branching makes. `FlatZincCSPSolver`
writes the `CSPBlock` as a MiniZinc model, runs the MiniZinc driver on
it as a separate process with the backend given in its configuration
(e.g., CP-SAT, Gecode or Chuffed), and reads back the last complete
assignment
([`FlatZincCSPSolver.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/FlatZincCSPSolver.h)). It solves exactly the hard problems,
minimizing the costs of the values through an objective it adds to the
model, with fractional costs scaled and rounded to integers and
`get_lb()` lowered by the rounding error so that it remains a bound; for
a solution it cannot prove optimal, e.g., with soft constraints, which
the backend enforces as hard ones, it returns `kLowPrecision`.
`TableCSPSolver` solves exactly, soft constraints included, a `CSPBlock`
one of whose tables covers all its variables, going through the tuples of
that table with no process to start, and is what the sub-`CSPBlock` of a
slot gets in the Lagrangian decomposition of a crossword
([`TableCSPSolver.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/TableCSPSolver.h)). The MiniZinc bundle is a
dependency at run time only, installed by `INSTALL.sh` and
`INSTALL.ps1`. The tool `smspp_cspblock_solver`
(`tools/cspblock_solver/`) reads a `CSPBlock` from FlatZinc or from
netCDF and solves it, by default with CP-SAT. The tests of the module are
in its `test/` directory, and the battery on the RCPSP, colouring, Golomb
and quasigroup benchmarks in the suite `tests/CSPBlock`, together with the
battery `batch-structure`, which compares the Lagrangian decomposition with
the optimum on the random crosswords of the tool `smspp_cwgen`.

*`PlanningBlock`.* This `Block` represents a classical planning task in
the finite-domain (SAS+) representation
([`PlanningBlock.h`](https://gitlab.com/smspp/planningblock/-/blob/develop/include/PlanningBlock.h)):
state variables with finite domains, an initial state, a partial goal and
operators with prevail conditions, effects and costs, read from the file
`output.sas` that the translator of Fast Downward writes out of a PDDL
task, and the plan of least cost is sought. Its `set_structure()` gives
it one of four trees of sub-`Block`s, all but the third with one
`MCFBlock` per state variable, holding the unit flow from the initial
value to the goal on its domain transition graph. In the first
(`kStatic`) the graph has no time index, and an `AbstractBlock`
holds the counts of the operators, which the rows of the father tie to
the flows on their arcs; its continuous relaxation is the state
equation heuristic of optimal planning, whose Lagrangian dual is the
optimal cost partitioning over the projections to single variables. In
the second (`kTimeExpanded`) the graphs are expanded over a horizon,
the `AbstractBlock` holds the operator of each step, and further rows
hold the prevail conditions; an integer solution is a plan. The third
(`kGroups`) has one `MCFBlock` per group of variables instead, on
the transition graph of the projection of the task on the group (by
default, the pairs of variables that some operator links, or with
`set_systematic_groups()` the interesting patterns of at most $k$
variables that the systematic generator of Fast Downward builds), and its
Lagrangian dual is the optimal cost partitioning over these projections,
usually stronger than that over single variables. With
`set_label_combination()`, the operators that induce the same transitions
in the graph of a factor share one set of arcs and one linking row, which
keeps the value with fewer arcs, rows and multipliers. A fifth value
(`kChoose`, since the next release) picks `kGroups` or `kStatic` when the
structure is set, the former when its graphs are small enough and its
relaxation at the initial state is enough above that of the latter. In
`kStatic` and `kGroups` (since the next release) the `AbstractBlock` of the
counts may also hold dynamic rows that strengthen the relaxation: the
landmark rows $\sum_{o \in L} Y_o \geq 1$ of the disjunctive action
landmarks $L$ of LM-cut at the initial state (`set_landmark_rows()`),
renewed as the task changes, and the transport rows
(`separate_transport_rows()`, `add_transport_rows()`), which for a fact
$u = b$ whose producers all fix a variable $v$, and a set $S$ of values of
$v$, bound the operators that consume $u = b$ with $v \in S$ by those that
produce it with $v \in S$, the entries of $v$ into $S$ and the indicator
that $u = b$ and $v \in S$ hold in the initial state; only their
right-hand side follows the initial state, and the most violated of each
pair is found by a minimum cut in the domain transition graph of $v$.
`prune_task()` removes beforehand the operators that the $h^2$ mutexes of
the task prove dead. These options are given by the extra `Configuration`
of the `BlockConfig`, a `SimpleConfiguration<std::pair<int,int>>` for the
groups alone or, since the next release, a map from the name of each
option (`groups`, `landmarks`, `h2`, `h2_time`, `h2_memory`,
`choice_solver`, `choice_ratio`, `choice_arcs`, `choice_time`) to its
`Configuration`. In these three the
father has the shape that `LagrangianDualSolver` decomposes, with each
`MCFBlock` solved by an `MCFSolver` or an `MCFLemonSolver`. The fourth
(`kStar`) takes the second to the star topology of Gnad and Hoffmann, in
the shape that `BendersDecompositionSolver` decomposes with the master in
position 0: the `PlanningBlock` holds the operators that change the
center, its first sub-`Block` the flows of the center, and each other
sub-`Block` a leaf, with its flow and its own operators, whose linear
relaxation is exact once the master is integer. The initial
state, the goal, the costs and the availability of the operators can be
changed in place (`chg_init()`, `chg_goal()`, `chg_costs()`,
`open_ops()`, `close_ops()`): the change goes to the `MCFBlock`s as a
moved supply and as arcs closed and opened, and to the `AbstractBlock` as
`Variable`s fixed to 0 and new coefficients of the `Objective`, so that
the `Solver`s of the sub-`Block`s see it as their own `Modification`s.
These methods are registered in the methods factory, with their getters,
so that a `StochasticBlock` can apply a scenario to a `PlanningBlock`, which
is then the scenario of a `TwoStageStochasticBlock` or of a
`MultiStageStochasticBlock` (the generator `planning_stochastic_gen` and
the batteries `batch-planning` of the suites
`tests/TwoStageStochasticBlock` and `tests/MultiStageStochasticBlock`
write and solve such stochastic planning tasks, by the deterministic
equivalent, by the Lagrangian dual over the scenarios and, with the
design costs of the operators, `set_design_costs()`, by Benders on the
design); a
`PlanningBlockChange` holds such a change, with its undo and its netCDF
format, and the copy of a `PlanningBlock` is its R3 `Block`. With
`set_future_cost()`, a `PlanningBlock` over a horizon
is the problem of a stage of an `SDDPBlock`: a last sub-`Block`, a
`PolyhedralFunctionBlock`, holds the future cost of its final state, the
flows into the sink at the last step, i.e., the one-hot encoding of the
values of the variables, and the `BendersBFunction` of the stage writes
the initial state, with the same encoding, into the flow conservation rows
of the nodes of step 0 (`get_end_state_var()`, `get_state_row()`); the
generator `planning_sddp_gen` and the battery `batch-sddp` of the suite
`tests/PlanningBlock` split a task into stages and train the cuts by
`sddp_solver`. With `set_state_copy()` the stage takes the form of SDDiP:
its only sub-`Block` is the `PlanningBlock` of the stage, whose initial
state is the flow out of a source to each value at step 0, binary when the
stage is an integer program, and its rows $z = x$ copy the state into
these flows (one per value of each variable but the last, which is
implied); a `LagrangianDualSolver` relaxing them, with the stage solved as
an integer program, gives the Lagrangian cuts, which are tight at each
binary state. `set_goal_penalty()` makes the goal soft, a penalty for each
variable that misses it, so that every stage has a solution from any
state, as SDDP needs when the last stage is too short to reach the goal
from some of the states before it. The
tool `smspp_planningblock_solver` (`tools/planningblock_solver/`) reads a
`PlanningBlock` from `output.sas` or from netCDF, gives it the structure
of its `BlockConfig` (by default, the state equation) and prints the plan,
or the counts of the operators, that each `Solver` finds. Its
`PlanningRelaxationSolver` is the relaxation of a `BranchAndXSolver` over
the prefixes of the plans, whose bound is the cost of the prefix plus that
of an inner `:Solver` from the state it reaches ([Section
16.12](16-change.md#sec-16-12)). Its `FastDownwardSolver` writes the task as
it is in the format of Fast Downward and runs on it that planner, or one
built on it (e.g., Scorpion), as a separate process ([Chapter
2](02-installation.md#ch-2)). Its `PlanningSearchSolver` (since the next
release) finds an optimal plan by A* over the states of the task, or by
HDA* on several workers: the heuristic of a state is the bound of an
inner `:Solver` (the `BlockSolverConfig` of the
file `str_PSS_BSCfg`) of a copy of the `PlanningBlock` with that state as
its initial state, reoptimized from one state to the next, so that the
same relaxations that bound the prefixes of `PlanningRelaxationSolver`
guide the search; a state whose relaxation has no solution is a dead
end, and one where the inner `:Solver` returns `kLowPrecision` (e.g., a
bundle method short of its accuracy) takes its lower bound, which is
still a bound. Its parameter `intPSSHeur` selects the heuristic: the inner
`:Solver` alone (0); the bounds that the dual solutions of the relaxation
in some states give in any other state by one look-up per `MCFBlock`,
as potentials, to order the states before the inner `:Solver` is called
(1) or alone (2); the saturated cost partitioning over the projections of
the task on its interesting patterns (3), over the Cartesian abstractions
of its landmark subtasks refined by CEGAR (4), or over both (5), whose
abstract states with no path to the goal also prune the dead ends
(`intPSSDeadEnds`). The successors of a state may be those of a strong
stubborn set alone (`intPSSStubborn`, 1 by default); a satisficing search
may give a plan of cost $U$ first (`intPSSUBSearch`), below which A* then
searches, proving the plan optimal without expanding the states of
$f = U$; and `intPSSTRounds` and `intPSSTState` (0 by default) separate
the transport rows in the relaxation of the initial state, for every
worker, and of every state solved, for the worker that solves it. The
tests of the
module are in its `test/` directory, and the battery in the suite
`tests/PlanningBlock`.

*`HQPBlock`.* This `Block` represents a hierarchical (lexicographic) Quadratic
Program in $n$ variables $x$ with $P$ levels, level 0 having the highest
priority
([`HQPBlock.h`](https://gitlab.com/smspp/hqpblock/-/blob/develop/include/HQPBlock.h)).
Level $p$ has the equality rows $W^e_p ( A_p x - b_p ) = v_p$ and the
inequality rows $W^i_p ( C_p x - d_p ) \le w_p$, $w_p \ge 0$, with diagonal
weights $W^e_p$ and $W^i_p$. It is the problem
$$
\min \Bigl\{ \tfrac{1}{2} \| v_p \|^2 + \tfrac{1}{2} \| w_p \|^2 +
\tfrac{\varepsilon}{2} \sum_j r_j ( x_j - c_j )^2 \;:\;
v_q = v^*_q ,\; w_q = w^*_q \;\; q < p \Bigr\} ,
$$
where the slacks of the higher levels are fixed at their optimal values, as in
[Escande et al. 2014](Z-bibliography.md#ref-escande2014). Hard rows outside the
levels (linear, convex quadratic, sum-exp or $p$-norm ones) hold at all of
them. Moving from a level to the next one is a set of `Modification`s of the
same abstract representation, and so is a change of the data (e.g., a new step
of a Model Predictive Control). The nonlinear hard rows are imposed by the cuts
of an outer approximation, which `generate_dynamic_constraints()` separates at
the current $x$ into the dynamic group `"hard_cuts"`; a `:MILPSolver` with
`intRelaxIntVars` 2 solves and separates in a loop
([§6.10](06-solver.md#sec-6-10)). `HQPSolver` solves the levels one after the
other, each by an inner `Solver` attached to the `HQPBlock` (the
`BlockSolverConfig` of `strInnerBSC`). `HQPStageSolver` solves one level of a
hierarchy with the stage structure of an optimal control problem, by a primal
active-set method whose subproblems are solved by a Riccati recursion over the
stages. Finally, `HQPDistBlock` splits the hierarchy among sub-`Block`s, one
for each robot of a multi-robot Model Predictive Control, and an `HQPSolver`
whose inner `Solver` is a `LagrangianDualSolver` (or a
`BendersDecompositionSolver`) solves it by decomposition.

The `BlockConfig` of the `HQPBlock` decides how its hard rows enter the model.
Bit 1 of `static_constraints` has the quadratic hard rows imposed by cuts as
well, for the inner `Solver`s that take no quadratic row; the rest of this
paragraph holds since SMS++ 0.9.0. With bit 2 the linear hard inequality rows
are lazy, i.e., each of them enters the dynamic group `"hard_lazy"` only once
the current $x$ violates it. A `SimpleConfiguration< std::pair< int , int > >`
gives as its second entry the largest number $k$ of rows (the most violated
ones) that enter at each separation. With bits 2 and 4, the lazy rows with a
single nonzero are rather bounds, in the static group `"hard_bounds"`, always
in the model. A third entry $h$, in a
`SimpleConfiguration< std::vector< int > >`, gives each nonlinear row a few
initial cuts at points of its boundary known a priori, which save the first
solves of the loop and are never removed. The bits 1, 2 and 4 of
`static_variables` select the lifted formulation of, respectively, the sum-exp
rows, the $p$-norm rows and the quadratic rows with a diagonal Hessian (the
other quadratic rows are not lifted). In it, each term of a row has an
auxiliary column and is cut in the space of that column and of $x$, and its
cuts stay valid when the data change. The cuts in the space of $x$ only may
need exponentially many more rows to give the same outer approximation
([Lubin et al. 2016](Z-bibliography.md#ref-lubin2016)). A `dynamic_constraints`
that is a `SimpleConfiguration< std::vector< double > >` gives the tolerance
$\tau$ of the separation and the bits of its method, followed by the number of
cuts that a violated row gets at each separation (1 by default), by the number
of consecutive separations after which an inactive cut is removed (its default
0 keeps all the cuts, since their removal may make the loop of solves cycle)
and by the tolerance $\tau_L$ of the lazy linear rows, $\tau$ if not given. The
latter may be larger than $\tau$, since an interior-point inner `Solver` leaves
the rows violated by about its accuracy, and a lazy row so violated would enter
the model a few at a time. A nonlinear row
$g_i(x) = \varphi_i(x) + l_i^\top x \leq u_i$ is violated if
$(g_i(x) - u_i) / \sigma_i(x) > \tau$, with
$\sigma_i(x) = \max\{ 1 , |u_i| , |\varphi_i(x)| , |l_i|^\top |x| \}$ the scale
of the values that the row compares, of which the computed violation carries an
error of the order of the machine precision; the right-hand side alone would
give no scale to the epigraph $\varphi_i(x) - t \leq 0$ of a nonlinear
objective. The same measure, that of `ConeConstraint::relative_violation()`, is
used by `cut_rows_hold()` and by `is_feasible()`. Also, a level of `HQPSolver`
that its inner `Solver` ends with `kOK` while a row imposed by separation is
still violated (e.g., because the loop of solves has stopped at its largest
number of passes) counts as solved with `kStopIter`.

Also since SMS++ 0.9.0, `HQPSolver` can give the levels different inner
`Solver`s, as a `LagrangianDualSolver` does with its sub-`Block`s.
`vstrInnerCfg` holds the filenames of some `BlockSolverConfig`s, and
`vintLevelBSCfg[ p ]` is the position in it of that of level $p$ (a level that
it maps to none has that of `strInnerBSC`). For instance, a dense active-set
`Solver` may solve the small levels and another one a large level, or
`HQPStageSolver` the levels where it applies. With `intOneInner` 1 there is
then one inner `Solver` for each `BlockSolverConfig`. Furthermore,
`dblSlackRelTol` $\delta$ fixes the slacks of the inequality rows of a level at
$1 + \delta$ times their values (plus the absolute `dblSlackTol`), and the next
levels keep each row within a fraction $\delta$ of its excess, whatever its
scale. With `intIncremental` 1 (the default), each subproblem of
`HQPStageSolver` writes anew only the stages whose data have changed, also from
a `compute()` to the next one. The Riccati recursion then runs only from the
last of them down to stage 0, as in [Nielsen and Axehill
2018](Z-bibliography.md#ref-nielsen2018), and the result is the same, bit by
bit. With `intRankQR` 1 (the default), the rank decisions of the recursion are
taken by QR factorizations with column pivoting, and a singular value
decomposition is computed only where these cannot prove the rank.

`HQPDAQPSolver` (since SMS++ 0.9.0) is built where DAQP is found, in a version
with `daqp_set_soft_weights()`. It solves all the levels of an `HQPBlock` with
linear hard rows one after the other, on a single workspace of the dual
active-set method of DAQP
([Arnström et al. 2022](Z-bibliography.md#ref-arnstrom2022)). The hard rows are
the first level of DAQP, and the rows of each level of the `HQPBlock` are soft
constraints whose violation $s$ costs $\tfrac{1}{2} \| s \|^2$. After each
level the slack of an equality row is fixed on both sides, and therefore the
results are those of an `HQPSolver` with `intProxCenter` 0. It reads the data
of the `HQPBlock`, not its abstract representation. It learns which rows have
changed from the physical `HQPBlockMod` that the `HQPBlock` issues whenever the
data of its linear rows change (e.g., `set_A()` or `set_hard_C()`), also when
the change does not show in the abstract representation, as for the lazy hard
rows not yet in the model. Between two calls to `compute()` it keeps the
workspace and forms again only the rows that have changed; with `intWarmStart`
1 (the default), it also starts each level from its rows in the previous
working set. Since its rows are dense, it is meant for hierarchies of moderate
size, such as those of a Model Predictive Control. The tests of the module are
in its `test/` directory, and the battery in the suite `tests/HQPBlock`.

*`MMCFMaxMinSolver`.* A `:Solver` of `MMCFBlock` (since SMS++ 0.9.0)
that computes the max-min fair rates of the pairs of an origin and a
destination of the commodities, each commodity having one origin or one
destination, by the exact sequence of linear programs of
[Danna et al. 2012](Z-bibliography.md#ref-danna2012) (`intSearch` chooses
the linear or the binary and linear algorithm). All the linear programs are
the same `Block`, built once out of the slack copy of the `MMCFBlock`
without `Variable`s of its own, so that a `LagrangianDualSolver` can
decompose it; a pair is frozen by changing the bound of its slack arc and
the right-hand side of its row, and each program is solved by the
`CDASolver` of the `BlockSolverConfig` named by `strInnerBSC`, whose result
of low precision is used only if its bounds on the value are within
`dblLevelTol`. The same `CDASolver` solves all the programs, each one
starting from the solution of the previous one; with `intScratch` 1 each
program is solved instead by a new one, made out of the same
`BlockSolverConfig`, which loads the `Block` as it is and starts from
scratch, so that the programs and the rates are the same and only the work
of the `CDASolver` changes (the reference against which the
re-optimization is measured). The battery `batch-mmf` of the suite
`MMCFBlock` of `tests` compares it, with both, with the exact rates on
small instances of NCFlow, which `tools/ncflow2nc4.py` converts.

*`TwoStageStochasticBlock`.* Its static constraints are the
non-anticipativity constraints, which tie the here-and-now `Variable`s of
the scenarios in one of two forms, chosen by the `SimpleConfiguration<int>`
`f_static_constraints_Configuration` of its `BlockConfig`: 0, the anchor
form $x^0 = x^s$, and 1, the sequential form $x^{s-1} = x^s$, for
$s = 1, \dots, S - 1$. The two define the same set and the same Lagrangian
bound, but the dual of the anchor form is usually far better conditioned,
and the anchor form is the default (since SMS++ 0.9.0; before, the
sequential one was).

*`MultiStageStochasticBlock`.* This `Block` aggregates one
`TwoStageStochasticBlock` per outer scenario, which it can build on several
threads while it is de-serialized if its `BlockConfig` is set before
([§11.6](11-configuration.md#sec-11-6)); in the tools,
`smspp_mssb_solver` applies the `BlockConfig` of its `-B` both before and
after the de-serialization (since SMS++ 0.9.0), so that `-B
InnerBCfg-par.txt` has the inner `Block`s built on 8 threads, while the
other tools apply it after only, as before. Its `get_Benders_form()` (since
SMS++ 0.9.0) gives the nested Benders form of the whole tree, at any depth
and in both the baked and the shared-tree formats, which give the same tree
of `Block`s: a `BendersDecompositionSolver` on the root solves it with its
subproblems solved by another one, and so on
([§14.6](14-lag-benders-bfunction.md#sec-14-6)); the
leaves go back to the `MultiStageStochasticBlock` with
`give_back_Benders_form()`.

*`SDDPBlock`.* This `Block` represents a multistage stochastic program
whose stages are sub-`Block`s, each with a polyhedral approximation of its
future cost function, and whose uncertainty is a finite set of scenarios,
each made of one sub-scenario per stage
([`SDDPBlock.h`](https://gitlab.com/smspp/sddpblock/-/blob/develop/include/SDDPBlock.h)).
`SDDPSolver` trains the cuts by the Stochastic Dual Dynamic Programming
(SDDP) method of the StOpt library, an optional dependency, and
`ParallelSDDPSolver` does the same with the subproblems of a pass solved in
parallel. Then `SDDPGreedySolver` simulates one scenario on the cuts, and
`SDDPSimulationSolver` all of them. As usual in SDDP, the first stage is
deterministic: the training gives it the data of a single scenario
(`intFirstStageScenarioId`, by default the 0-th), rather than their
expectation, while a simulation gives each stage, the first one included,
the data of its scenario. The simulations of a pass (`intNbSimulForward`,
`intNbSimulBackward` and `intNbSimulCheckForConv`) are distinct scenarios,
drawn without replacement; hence, `compute()` throws if one asks for more
of them than the scenarios (since the next release). Since the backward
pass draws the same sample at each iteration, its value is a lower bound
only if it takes all the scenarios (the default); also, the forward value
is the expected cost of the policy only if the check of the convergence
takes them all. With smaller samples both values are estimates, and the
training may stop early with the status `kCurveCross` when their
difference changes sign. When the scenarios change after a training
(`SDDPBlock::set_scenarios()`, or `-r` of the tool), `intCutsOnChange`
decides what the next `compute()` does of the cuts: 0 keeps them as they
are, valid or not; 1 (since SMS++ 0.9.0) moves them by the amount that keeps
them valid under the Lipschitz constants of `vdblScenarioLipschitz`,
removing them at the stages where that amount is not finite; 2, the
default, removes them, as a solution from scratch does. The constants say
by how much a unit change of each group of random data can lower the value
of a stage (e.g., the cost of the deficit for a demand), and every cut of
stage \(t\) goes down by the sum, over the later stages, of the mean
change of the value of a stage that they allow, which keeps it below the
new cost-to-go function by a backward induction (the proof, and how to
find the constants, are in the notes of `SDDPSolver`). The shift does not
depend on the state, hence it costs nothing; yet, with the constants at
hand being far above the marginal prices, it saves part of the solution
only for small changes of the data. Updating each cut by its own dual
solution would be exact, as the cut sharing of [Infanger and Morton
1996](Z-bibliography.md#ref-infanger1996) does for right-hand sides that
depend on the previous stage, but it needs the derivative of the value of
a stage with respect to the data, which `SDDPBlock` does not give. In the tools, `smspp_sddp_solver` trains and
simulates an `SDDPBlock` read from netCDF, and it is run by the battery
`batches-sddp/batch` of the suite `tests/InvestmentBlock`. Its `-n` is the
number of sub-`Block`s per stage, which the dimension `NumSubBlocksPerStage`
of the file overrides (the tool warns when it does), and under MPI only the
first rank prints the outcome and writes the files (since SMS++ 0.9.0).

*`GeneralizedAssignmentBlock` and `MultiKnapsackAssignBlock`.* The first
represents the Generalized Assignment Problem
$$
\min \Bigl\{ \sum_{i = 1}^M \sum_{j = 1}^N C_{ij} x_{ij} \;:\;
\sum_{i = 1}^M x_{ij} = 1 \;\; j = 1, \ldots, N ,\;
\sum_{j = 1}^N A_{ij} x_{ij} \le B_i \;\; i = 1, \ldots, M ,\;
x \in \{0, 1\}^{M \times N} \Bigr\}
$$
of [Cattrysse and Van Wassenhove 1992](Z-bibliography.md#ref-cattrysse1992)
([`GeneralizedAssignmentBlock.h`](https://gitlab.com/smspp/generalizedassignmentblock/-/blob/develop/include/GeneralizedAssignmentBlock.h)).
It has one minimization `BinaryKnapsackBlock` per agent $i$, whose items are
the jobs with weights $A_{ij}$ and profits $C_{ij}$, and the father holds only
the $N$ assignment rows. The second represents the Multiple Knapsack
Assignment Problem of [Kataoka and Yamada
2014](Z-bibliography.md#ref-kataoka2014), in which each of $M$ knapsacks is
given at most one of $R$ classes of items and holds items of that class only
([`MultiKnapsackAssignBlock.h`](https://gitlab.com/smspp/multiknapsackassignblock/-/blob/develop/include/MultiKnapsackAssignBlock.h)).
It has one `BinaryKnapsackBlock` per pair of a knapsack $i$ and a class $k$,
whose capacity is 0 and whose first item is the binary $y_{ik}$, with weight
$-C_i$ and profit 0; the father holds the assignment rows and the rows $\sum_k
y_{ik} \le 1$. The `BlockConfig` of
`MultiKnapsackAssignBlock` can select instead, by its structure
`Configuration` (since the next release), the surrogate formulation of
[Lalonde, Côté and Gendron 2022](Z-bibliography.md#ref-lalonde2022), in
which the profits go on the binaries $t_j$ of one more `BinaryKnapsackBlock`,
with all the items and capacity $\sum_i C_i$, linked to the $x$ by the rows
$t_j \le \sum_i x_{ij}$ of the father; relaxing these together with the
others gives a Lagrangian dual that is not weaker than the original one. A `:MILPSolver` solves either problem out of the abstract
representation, while a `LagrangianDualSolver` relaxes the rows of the father
and leaves independent knapsacks to the `:Solver`s of `BinaryKnapsackBlock`.
The first module also has a heuristic `:Solver`,
`RepairGeneralizedAssignmentSolver`, which turns the point the `Variable`s
hold, say the Lagrangian solution, into a feasible assignment by a greedy
construction guided by it and a local search with shift and swap moves, and
which may be the primal recovery of a `PrimalProximalHeur` ([Recipe
R4](R4-cfl-lagrangian.md#rec-R4); since the next release). With a positive
`intChainLength` it goes on with the ejection chains of [Yagiura et al.
2004](Z-bibliography.md#ref-yagiura2004), in which each job moves only to the
`intCandAgents` agents of smallest reduced cost, out of the Lagrangian costs
that the sub-`Block`s hold (or of the duals of the assignment rows, with
`intPrices` = 1), and with a positive `intPathRelink` it relinks the best
assignment with a pool of `intElite` good ones, as in [Yagiura et al.
2006](Z-bibliography.md#ref-yagiura2006); with `intStart` = 1 it improves the
assignment given by `set_start()`, or held by the `Variable`s, instead of
building one, and with `intKeepElite` = 1 the pool survives from a
`compute()` to the next (all since SMS++ 0.9.0). The batteries of
both modules compare the two approaches
([`BSPar.txt`](https://gitlab.com/smspp/tests/-/blob/develop/GeneralizedAssignmentBlock/BSPar.txt):
a `GRBMILPSolver` and two `LagrangianDualSolver`s, over a `BundleSolver` and
over a `SubGradSolver`); that of `MultiKnapsackAssignBlock` also has a
`BranchAndXSolver` whose nodes are solved by the
`LagrangianDualRelaxationSolver` on the same Lagrangian dual (since SMS++
0.9.0), which solves the problem itself and is held to the interval of the
`GRBMILPSolver`, and an `R3BSolver` that solves the same Lagrangian dual on a
copy in the surrogate formulation (since the next release), declared a
relaxation. For the Generalized Assignment Problem, the
Lagrangian bound is that of the Dantzig-Wolfe reformulation ([Dantzig and
Wolfe 1960](Z-bibliography.md#ref-dantzig1960)), as [Proposition
D.2](D-concept-block-map.md#prop-D-2) states.

These two decompositions rest on
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1), which is stated
for a maximization with equality rows. For rows $G x \le d$ with
multipliers $y \ge 0$ its proof applies verbatim, the dual constraints
becoming $\sum_k \lambda_k ( d - G x^k ) \ge 0$, and a minimization is
the maximization of the opposite objective. In the first statement,
$v_R$ and $v_D$ denote the bounds of the Lagrangian duals of the rows
of the father under the structures `kRelaxation` and `kDecomposition`.

<span id="prop-D-1"></span>**Proposition D.1.** *Let the variables of
a `SATBlock` be dealt out to groups, and let its hard clauses be
satisfiable. Then $v_D \ge v_R$.*

*Proof.* For each group $g$, let $X_g$ be the set of the binary points $(x_g,
r_g)$ that satisfy the clauses of $g$, i.e., those whose variables are all in
$g$, $r_g$ being the $r_c$ of these clauses; let $L$ be the set of the linking
clauses. With `kRelaxation`, the sub-`Block` of $g$ holds $X_g$ and the $r_c$
of the soft linking clauses whose first literal is in $g$, which appear in no
clause of it, while the father holds the rows of the clauses of $L$. By
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1) (in the form for
inequalities), $v_R$ is then the minimum of the objective over the set $R$ of
the points with $(x_g, r_g) \in \mathrm{conv}(X_g)$ for all $g$, $r_c \in [0,
1]$ for the soft $c \in L$, and the rows of the clauses of $L$. With
`kDecomposition`, the sub-`Block` of $g$ holds the set $Y_g$ of the binary
points $(x_g, x'_g, r_g, r_{L_g})$ that satisfy the clauses of $g$ and those
of the set $L_g \subseteq L$ of the linking clauses assigned to $g$, the
latter written with the copies $x'_g$, which have cost 0. By [Theorem
14.1](14-lag-benders-bfunction.md#thm-14-1), $v_D$ is the minimum of the same
objective over the points with $(x_g, x'_g, r_g, r_{L_g}) \in
\mathrm{conv}(Y_g)$ for all $g$ and with the copies equal to their originals.
A solution of the hard clauses gives a point of both sets, which are therefore
not empty, as [Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1) requires.
Now take a point of the second set. The projection of $\mathrm{conv}(Y_g)$ on
$(x_g, r_g)$ is the convex hull of the projection of $Y_g$, which is contained
in $X_g$; hence, $(x_g, r_g) \in \mathrm{conv}(X_g)$, and also $r_c \in [0,
1]$. The row of each $c \in L_g$ is a linear inequality satisfied by every
point of $Y_g$, hence by every point of $\mathrm{conv}(Y_g)$, and, with the
copies equal to the originals, it is the row of $c$ in the father of
`kRelaxation`. Thus, the point without its copies belongs to $R$, with the
same objective value, and the minimum over $R$ is not larger than the minimum
over the second set. $\square$

The inequality may be strict, since `kDecomposition` convexifies each
linking clause together with the clauses of the group it is assigned
to, while `kRelaxation` imposes it only as a row on the convex hulls of
the groups. The price is a different set of multipliers, one per copy
of a variable in a group other than that of the variable instead of one per
linking clause.

<span id="prop-D-2"></span>**Proposition D.2.** *Let
$K_i = \{ x_i \in \{0, 1\}^N : \sum_j A_{ij} x_{ij} \le B_i \}$ be the
feasible set of the knapsack of the agent $i$, and let the linear
relaxation of the Dantzig-Wolfe reformulation of the Generalized
Assignment Problem over the sets $K_i$ be feasible. Then its value
equals the bound of the Lagrangian dual of the assignment rows,
$\max_u \{ \sum_j u_j + \sum_i \min \{ \sum_j ( C_{ij} - u_j ) x_{ij}
: x_i \in K_i \} \}$, and both equal
$\min \{ \sum_{ij} C_{ij} x_{ij} : \sum_i x_{ij} = 1 \;\; \forall j ,\;
x_i \in \mathrm{conv}(K_i) \;\; \forall i \}$.*

*Proof.* The set $X = K_1 \times \cdots \times K_M$ is finite, and
$\mathrm{conv}(X) = \mathrm{conv}(K_1) \times \cdots \times
\mathrm{conv}(K_M)$. [Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1),
applied to the maximization of $- \sum_{ij} C_{ij} x_{ij}$ over $X$ with the
equality rows $\sum_i x_{ij} = 1$ and with the multipliers $u = - y$, gives
that the Lagrangian dual bound is the minimum of $\sum_{ij} C_{ij} x_{ij}$
over $\mathrm{conv}(X)$ and the assignment rows, whenever this problem is
feasible. The linear relaxation of the Dantzig-Wolfe reformulation has a
variable $\lambda_i^k \ge 0$ per point $x_i^k$ of $K_i$, the rows $\sum_k
\lambda_i^k = 1$ for each $i$, and the assignment rows written in $x_i =
\sum_k \lambda_i^k x_i^k$. As $\lambda_i$ ranges over the simplex, $x_i$
ranges over $\mathrm{conv}(K_i)$, with the same objective value; therefore,
the two problems are feasible together and have the same value. $\square$

Hence, the bound is at least that of the continuous relaxation of the
problem, and it may be better, since $\mathrm{conv}(K_i)$ is in general
strictly contained in the continuous relaxation of the knapsack (which
does not have the integrality property). Note that the Dantzig-Wolfe
master is never formed: the knapsacks are solved by the specialized
`:Solver`s of `BinaryKnapsackBlock`.
