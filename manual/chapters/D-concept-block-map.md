# Appendix D: concept-to-Block map {#app-D}

[Source: the registrations in the factories
(`SMSpp_insert_in_factory_cpp_*`) in the `src/` of each module, and the
class comments of the headers named in [§D.2](D-concept-block-map.md#sec-D-2)]

We are concerned in this appendix with the cross-index of the manual: for each
concept, the `Block` (or other class) that carries the worked example and the
sections where the example is developed. The manual threads three running
`Block`s through the whole of Part II and Part III, using whichever one shows
a given concept most clearly; they are `MCFBlock` (a leaf `Block` with a wrapper-style
specialized `Solver`), `BinaryKnapsackBlock` (a leaf `Block` with a *native*
specialized `Solver`), and `CapacitatedFacilityLocationBlock` (a non-leaf
`Block` with four formulations, a non-trivial `R3Block`, and a hidden
`BendersBFunction`). In the table below the concepts are mapped to them; then,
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
| A `VariableGroupMod` taken whole, `Modification::eVariableOp` and `Block::variable_ops_taken_whole()` (since SMS++ 0.9.0) | the dual representation of `PolyhedralFunctionBlock`, the `:MILPSolver`s that delete columns at once | [§8.7](08-modification-janus.md#sec-8-7), [§B.4](B-writing-solver.md#sec-B-4) |
| Typing a `Modification` by `memo_cast()` (since SMS++ 0.9.0) | `BinPackingBlock` (pedagogical) | [§8](08-modification-janus.md#ch-8), [§A.6](A-writing-block.md#sec-A-6) |
| `Solution` (`Block`-specific, physical and abstract) | `MCFSolution`, `BinaryKnapsackSolution` | [§9](09-solution.md#ch-9) |
| Reduced cost of a `ColVariable` out of the dual values, `reduced_cost()` (since SMS++ 0.9.0) | the abstract representation of any `Block` | [§9.4](09-solution.md#sec-9-4) |
| A `Solution` moved to new sides of the `Constraint`s, `follow_sides()`, and the global pool of `LagBFunction` that follows them (`intPoolSides`) (since SMS++ 0.9.0) | `MCFSolution`, the flow of the same spanning forest for new deficits | [§9](09-solution.md#ch-9), [§14.2](14-lag-benders-bfunction.md#sec-14-2) |
| R3 Block (non-trivial relaxation) | CFL, `MCFBlock` flow relaxation | [§10](10-r3block.md#ch-10), [R3](R3-cfl-three-ways.md#rec-R3) |
| The LP dual of an `AbstractBlock`, or of the mirror of any `Block`, as an R3 Block that follows the changes of the costs and of the sides (since SMS++ 0.9.0) | any `AbstractBlock` that is an LP | [§10.4](10-r3block.md#sec-10-4) |
| The primal solution of an `AbstractBlock` solved through its LP dual, by the `R3BSolver` with `intR3BDualSol` (since SMS++ 0.9.0) | any `AbstractBlock` that is an LP | [§10.4](10-r3block.md#sec-10-4), [§10.9](10-r3block.md#sec-10-9) |
| The copy as R3 Block through the netCDF group in memory, and the physical `Modification` mapped to it by `map_forward_Modification()` (since SMS++ 0.9.0) | `UCBlock`, `UnitBlock`, `NetworkBlock` | [§10.4](10-r3block.md#sec-10-4) |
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
| Factories across shared libraries, and plugins (the latter since SMS++ 0.9.0, for all six factories since SMS++ 0.9.0) | `BinPackingBlock` (pedagogical) | [§18.7](18-factories-netcdf.md#sec-18-7), [§18.8](18-factories-netcdf.md#sec-18-8), [§A.2](A-writing-block.md#sec-A-2) |
| The map of the classes of the modules, with the externals needed at run time only, brought up to date when a module adds or removes a class, and the line on a class of a module that is not there (since SMS++ 0.9.0) | `ClassMap_test` of the core, the job `linux-plugins` of the workflow `Platforms`, the workflow `Class map` | [§18.8](18-factories-netcdf.md#sec-18-8), [§2.5](02-installation.md#sec-2-5) |
| The resolver: the module of a missing class built on the fly (`SMSpp_RESOLVE`), its externals installed by the installers of the modules, the trust in the owners of the tree, its journal and the stop asked by the program, and the first available `:Solver` of a list, `SMSpp_first_available()` (since SMS++ 0.9.0) | `ClassMap_test` and `Runner_test` of the core, `HQPSolver`, `MMCFMaxMinSolver` | [§18.8](18-factories-netcdf.md#sec-18-8) |
| `LagrangianDualSolver` | CFL / KskForm | [R4](R4-cfl-lagrangian.md#rec-R4) |
| The `ComputeConfig` of all the `LagBFunction`s of a `LagrangianDualSolver` (`str_LagBF_CCfg`), and the log of their global pools (`intPoolLog`) (since SMS++ 0.9.0) | `MMCFBlock`, with the global pools following the deficits of the commodities | [§14.2](14-lag-benders-bfunction.md#sec-14-2) |
| `PrimalProximalHeur` | CFL / KskForm | [R4](R4-cfl-lagrangian.md#rec-R4) |
| The duals of the components that the inner `BundleSolver` of a `LagrangianDualSolver` handles as easy, read by `int_InnerS_WVarSCfg` (since SMS++ 0.9.0) | the `UCBlock` inside the `InvestmentFunction` of `investmentblock_solver`, `easy_duals_test` of `LagrangianDualSolver` | [§14.2](14-lag-benders-bfunction.md#sec-14-2), [§19.3](19-nondifferentiable.md#sec-19-3) |
| The solution of the Lagrangian subproblem at the multipliers of the bound, rather than the convexified one, in the sub-`Block`s of the classes of `vstr_LDSl_LagrSol` of `LagrangianDualSolver` (since SMS++ 0.9.0) | the units of `UCBlock` sized by their copies, `lagrangian_solution_test` of `LagrangianDualSolver` | [§14.2](14-lag-benders-bfunction.md#sec-14-2) |
| The nondifferentiable `:Solver`s (bundle, subgradient, Frank-Wolfe) | CFL / KskForm, `GeneralizedAssignmentBlock` (since SMS++ 0.9.0) | [§19](19-nondifferentiable.md#ch-19), [R4](R4-cfl-lagrangian.md#rec-R4), [§D.2](D-concept-block-map.md#sec-D-2) |
| The master problem solved by `compute()` of its `:Solver` as any other `Block`, the dual solution read only if `MasterProblemBlock::needs_dual_solution()`, the cutoffs of that `:Solver` moved by `get_objective_shift()`, the stability centre and t given together by `set_reference()`, and the solution saved by `MasterProblemBlockSolution` (since SMS++ 0.9.0) | `MasterProblemBlock_unit_test` and `MasterProblemBlockSolution_unit_test` of the core, `tests/SMS++/MasterProblemBlock` | [§19.2](19-nondifferentiable.md#sec-19-2), [§9.5](09-solution.md#sec-9-5) |
| The rows of each hard component of the master problem kept on its support, in any order, and changed in place when a component gains or loses a coordinate that another one keeps (`MasterProblemBlock::remove_from_support()` and `add_to_support()`, `intMPSupports` of `BundleSolver`, since SMS++ 0.9.0) | `mpb_supports_test` and `support_change_test` of `BundleSolver` | [§19.2](19-nondifferentiable.md#sec-19-2), [§19.3](19-nondifferentiable.md#sec-19-3) |
| The aggregate that replaces the rows of a full bundle (`MasterProblemBlock::get_aggregate_combination()`, since SMS++ 0.9.0) | `aggregation_test` of `BundleSolver` | [§19.2](19-nondifferentiable.md#sec-19-2), [§19.3](19-nondifferentiable.md#sec-19-3) |
| The vertical rows kept in the bundle (`intVrtMng` of `BundleSolver`, since SMS++ 0.9.0), and what happens to them (`get_vertical_stats()`, `MasterProblemBlock::get_vertical_count()`, also per component) | `aggregation_test` of `BundleSolver`, `tests/SMS++/MasterProblemBlock` | [§19.2](19-nondifferentiable.md#sec-19-2), [§19.3](19-nondifferentiable.md#sec-19-3) |
| The estimate [ lo , up ] of the optimal value for the next `compute()`, `set_value_estimate()` (since SMS++ 0.9.0), which `BundleSolver` gives each hard component out of its model at the point, and the dynamic programs of the thermal units use (`intUseEstimate`) | the knapsack of `test_value_estimate` of `MILPSolver`, `value_estimate_test` of `BundleSolver`, `-k 32768` of `TUDPS_test` and `LDCfg-DPe-est.txt` of `tests/UCBlock` | [§6.4](06-solver.md#sec-6-4), [§6.10](06-solver.md#sec-6-10), [§14](14-lag-benders-bfunction.md#ch-14), [§19](19-nondifferentiable.md#ch-19) |
| The components computed at the stability centre at the start of `compute()` (bit 2 of `intFrcLstSS`) and a cutoff reached by the centre within a margin (`dblCutOffGap`) of `BundleSolver` (since SMS++ 0.9.0) | the Newton method of `MMCFMaxMinSolver` on the Lagrangian decomposition of `MMCFBlock`, `center_reeval_test` and `cutoff_gap_test` of `BundleSolver` | [§19.3](19-nondifferentiable.md#sec-19-3) |
| The accuracy of the master problem given to its `:Solver` as a fraction of that of the `BundleSolver` (`dblMPAcc`, since SMS++ 0.9.0), tightened when the error of the master, measured on the value of the model at its solution (`MasterProblemModelValueSolver`, `MasterProblemBlock::get_model_values()`), is too large for the step to be decided, and the accuracy and the cutoffs given to the components (`intTrgtMng`) | `master_accuracy_test` and `trgt_mng_test` of `BundleSolver` | [§19.3](19-nondifferentiable.md#sec-19-3) |
| Benders cuts generated on the request of the master `:MILPSolver` | CFL / BenForm | [R5](R5-cfl-benders.md#rec-R5) |
| `BendersDecompositionSolver` | CFL as a two-level `AbstractBlock`; the Benders forms of `TwoStageStochasticBlock` and `MultiStageStochasticBlock` | [§14.6](14-lag-benders-bfunction.md#sec-14-6), [R5](R5-cfl-benders.md#rec-R5) |
| The no-good cuts of a `BendersBFunction` on binary outer `Variable`s, in both regimes of `BendersDecompositionSolver`, also for mixed-integer subproblems (since SMS++ 0.9.0) | the two-stage `AbstractBlock` of `AbstractBlock_BDS_test` with binary design | [§14.3](14-lag-benders-bfunction.md#sec-14-3), [§14.6](14-lag-benders-bfunction.md#sec-14-6) |
| The nested Benders' decomposition in the convex regime of `BendersDecompositionSolver`: no dual solution while the lower bound is not finite, the phase one of a nested subproblem with the `Variable`s of the `Objective` of its root (since SMS++ 0.9.0) | the nested Benders forms of `MultiStageStochasticBlock` in `batch-planning` (`BSPar-NBDS.txt`, `BSPar-NBDS-4.txt`) | [§14.6](14-lag-benders-bfunction.md#sec-14-6) |
| The stop of the cut loop of the MILP regime of `BendersDecompositionSolver` when the master value is within `dblRelAcc` of the best upper bound, at the solution of that bound (since SMS++ 0.9.0) | the master with an optimal face of more than one point of `AbstractBlock_BDS_test` (`BSPar-BDS-Gap.txt`) | [§14.6](14-lag-benders-bfunction.md#sec-14-6) |
| The reformulation of `BendersDecompositionSolver` that throws, which leaves $(B)$ as it was (since SMS++ 0.9.0) | the two-stage `AbstractBlock` of `AbstractBlock_BDS_test` whose second subproblem has no sense | [§14.6](14-lag-benders-bfunction.md#sec-14-6) |
| The coupling $u - z = 0$ of the Benders forms, $u - z \le 0$ where bit 1 of `static_constraints` declares the recourse monotone | the forms of `TwoStageStochasticBlock` and `MultiStageStochasticBlock` | [§14.6](14-lag-benders-bfunction.md#sec-14-6), [§D.2](D-concept-block-map.md#sec-D-2) |
| The feasibility pump of `intRoundRelaxation` 2 of `MILPRelaxationSolver` inside `BranchAndXSolver`, and the source of each true solution of a `RelaxationSolver` (`get_true_solution_source()`), counted by `BranchAndXSolver::get_incumbent_sources()` (since SMS++ 0.9.0) | the linear instances and the equality knapsacks with a planted solution of `batch-pump` of `tests/MILPSolver/ConvexMIQP` (`BSPar-MILP.txt`), `test_rounding` of `MILPSolver` | [§16.7](16-change.md#sec-16-7), [§16.9](16-change.md#sec-16-9), [§16.12](16-change.md#sec-16-12) |
| The pool of solutions of `BranchAndXSolver` (`intMaxSol`, `dblRAccSol`, `dblAAccSol`, `new_var_solution()`), in which the points of the feasibility pump end when they are bettered, carried across `compute()` with `intReoptimize` as the incumbent is, by every exploration, its best solution taking the place of an incumbent lost or worse, written to the checkpoint file, and whose `Solution`s are those that `f_solution_Configuration` in the `BlockConfig` of the `Block` chooses (since SMS++ 0.9.0) | the rows 41-43 of `BSPar.txt` and 12 of `BSPar-reopt.txt` of `tests/BinaryKnapsackBlock`, the rows 24-25 of `BSPar-MILP.txt` of `tests/MILPSolver/ConvexMIQP`, `test_solution_pool`, `test_solution_configuration`, `test_pool_promotion` and `test_carried_solutions` of `BranchAndXSolver` | [§16.8](16-change.md#sec-16-8), [§16.9](16-change.md#sec-16-9), [§16.10](16-change.md#sec-16-10), [§16.12](16-change.md#sec-16-12) |
| Writing a new `:Block`, `:Solver`, `:Modification` / `:Change` from scratch | `BinPackingBlock` (pedagogical) | Appendices [A](A-writing-block.md#app-A), [B](B-writing-solver.md#app-B), [C](C-writing-modification.md#app-C) |

The table may be read in either direction, since a reader following a
concept finds there the `Block` that exercises it, while one interested in
any of the three `Block`s can collect, by scanning the middle column, all
the places of the manual where that `Block` appears.

## D.1 The modules of the distribution {#sec-D-1}

The concepts above are not confined to the three running `Block`s: every
module of the umbrella project ([§2.2](02-installation.md#sec-2-2)) exercises
some of them, and its sources are a further worked example of each. For the
reader who wants one, the table lists the modules of the umbrella with the
`:Block`s and the `:Solver`s they register in the factories ([Chapter
18](18-factories-netcdf.md#ch-18)). Its first row holds the classes of the
core library, and the bases of a module that are not in the factories (e.g.,
`NetworkBlock`, `SATSolver`) are left out. A `:Solver` that depends on an
optional external library is in the factory only if the module has been built
with it ([Chapter 2](02-installation.md#ch-2)). Also, the rules of `SubGradSolver`
and the branching rule of `SATBlock` are in separate factories, and are
named in the configuration of the `:Solver` that uses them.

| Module | `:Block`s | `:Solver`s |
|------|----------|----------|
| `SMS++` (core) | `AbstractBlock`, `PolyhedralFunctionBlock`, `MasterProblemBlock` (whose `get_step_scale()`, since SMS++ 0.9.0, is the parameter of the proximal MP with the same step), `BendersBlock`, `LagBFunction` and `BendersBFunction` (also `C05Function`s) | `UpdateSolver`, `R3BSolver` (since SMS++ 0.9.0), `BoxSolver`, `FakeSolver` |
| `MCFBlock` | `MCFBlock` | |
| `MCFClassSolver` | | `MCFSolver` (a template over the `MCFClass` solvers) |
| `MCFLemonSolver` | | `MCFLemonSolverNetworkSimplex`, `MCFLemonSolverCycleCanceling`, `MCFLemonSolverCostScaling`, `MCFLemonSolverCapacityScaling`, each as `< GR , C , V >` with `GR` either `SmartDigraph` or `MCFListDigraph` |
| `MMCFBlock` | `MMCFBlock`, `MMCFNetworkDesignBlock` | `MMCFMaxMinSolver` (since SMS++ 0.9.0) |
| `BinaryKnapsackBlock` | `BinaryKnapsackBlock` | `DPBinaryKnapsackSolver`, `CoreDPBinaryKnapsackSolver`, `COMBOBinaryKnapsackSolver`, `RECORDBinaryKnapsackSolver` (these two with COMBO and RECORD), `GreedyRelaxationBinaryKnapsackSolver` |
| `MultiKnapsackAssignBlock` | `MultiKnapsackAssignBlock` | |
| `GeneralizedAssignmentBlock` (since SMS++ 0.9.0) | `GeneralizedAssignmentBlock` | `RepairGeneralizedAssignmentSolver` |
| `CapacitatedFacilityLocationBlock` | `CapacitatedFacilityLocationBlock` | |
| `UCBlock` | `UCBlock`, `UnitBlock`, `ThermalUnitBlock`, `NuclearUnitBlock`, `HydroUnitBlock`, `HydroSystemUnitBlock`, `BatteryUnitBlock`, `IntermittentUnitBlock`, `SlackUnitBlock`, `ConversionUnitBlock`, `DCNetworkBlock`, `ACNetworkBlock`, `OTSNetworkBlock`, `ECNetworkBlock`, `DesignNetworkBlock` | `ThermalUnitDPSolver`, `ThermalUnitExtDPSolver`, `NuclearUnitDPSolver` (since SMS++ 0.9.0), `NuclearUnitExtDPSolver`, `BatteryUnitDPSolver` (since SMS++ 0.9.0), `ConversionUnitDPSolver` (since SMS++ 0.9.0), `ConversionUnitExtDPSolver` (since SMS++ 0.9.0) |
| `InvestmentBlock` | `InvestmentBlock`, `InvestmentFunction` (also a `C05Function`) | |
| `StochasticBlock` | `StochasticBlock`, `ScenarioReductionBlock` | |
| `TwoStageStochasticBlock` | `TwoStageStochasticBlock` | |
| `MultiStageStochasticBlock` | `MultiStageStochasticBlock` | |
| `SDDPBlock` | `SDDPBlock` | `SDDPSolver`, `ParallelSDDPSolver`, `SDDPGreedySolver`, `SDDPSimulationSolver` |
| `ScenarioReductionSolver` | | `ScenarioReductionSolver`, `CSSCScenarioReductionSolver` |
| `LukFiBlock` | `LukFiBlock` | |
| `SVMBlock` | `SVCBlock`, `SVRBlock` | `SMOSolver`, `LIBSVMSolver`, `LIBLINEARSolver` |
| `SingleFlowDCRBlock` | `SingleFlowDCRBlock`, `MultiFlowDCRBlock` | `SingleFlowDCRBendersSolver` |
| `SATBlock` | `SATBlock` | `CaDiCaLSATSolver`, `MiniSATSolver` |
| `CSPBlock` (since SMS++ 0.9.0) | `CSPBlock` | `FlatZincCSPSolver`, `TableCSPSolver` |
| `PlanningBlock` (since SMS++ 0.9.0) | `PlanningBlock` | `PlanningRelaxationSolver`, `FastDownwardSolver`, `PlanningSearchSolver` |
| `SatellitesBlock` | `SatelliteBlock`, `SingleTargetBlock`, `MultiTargetBlock`, `MultiTargetBlockv2`, `ConstellationBlock`, `DiscreteSatelliteBlock`, `DiscreteConstellationBlock` | `SatelliteSolver`, `DiscreteSatelliteSolver` |
| `HQPBlock` | `HQPBlock`, `HQPDistBlock` | `HQPSolver`, `HQPStageSolver`, `HQPDAQPSolver` (since SMS++ 0.9.0, built where DAQP is) |
| `MILPSolver` | | `MILPSolver` (which only builds the matrix form), `CPXMILPSolver` and `GRBMILPSolver` (which, since SMS++ 0.9.0, may open CPLEX and Gurobi when they are used instead of linking them, by `MILPSolver_CPLEX_RUNTIME` and `MILPSolver_GUROBI_RUNTIME`), `SCIPMILPSolver`, `HiGHSMILPSolver`, `MOSEKMILPSolver` (on MOSEK 12.0 or later since SMS++ 0.9.0), `ClarabelMILPSolver`, `DAQPMILPSolver`, `FASTQPAMILPSolver` (since SMS++ 0.9.0), `FASTQPARelaxationSolver` (a `:RelaxationSolver`, since SMS++ 0.9.0), `HPIPMMILPSolver`, `OSQPMILPSolver`, `PDHCGMILPSolver` (since SMS++ 0.9.0), `PERMONMILPSolver`, `PIPSMILPSolver`, `PIQPMILPSolver`, `ProxQPMILPSolver`, `QPMADMILPSolver`, `QPOASESMILPSolver`, `QuadProgMILPSolver`, all of them `:RelaxationSolver`s of `BranchAndXSolver` through their base `MILPRelaxationSolver` (since SMS++ 0.9.0); `SCIPMILPSolver` keeps the search of a MIP across `compute()` calls under changes of the `Objective` and restrictions (`intReoptimize`, since SMS++ 0.9.0); `HiGHSMILPSolver`, `GRBMILPSolver` and `CPXMILPSolver` answer a Linear Program whose sides and bounds changed by the optimal basis of the last solve, without solving it (`intCertifyBasis`, since SMS++ 0.9.0) |
| `BundleSolver` | | `BundleSolver`, `ParallelBundleSolver`; `BundleSolverML` in the library `BundleSolverML`, built where Torch is |
| `BDMinQuadSolver` (not distributed) | | `BDMinQuadSolver` (a `:Solver` of the `MasterProblemBlock`) |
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
deflection rules registered in separate factories. They are
developed in [§19.6](19-nondifferentiable.md#sec-19-6), and the module
has no external dependency.

*`FrankWolfeSolver` and `IntegralityBarrierSolver`.* The first minimizes
a differentiable function of the `Variable`s of the sub-`Block`s, plus
their `Objective`s, over the product of the convex hulls of their
feasible regions, the `:Solver`s of the sub-`Block`s acting as linear
minimization oracles. The second is a heuristic for a feasible point of
a mixed-integer linear program, which minimizes by `FrankWolfeSolver` a
nonconvex function whose global minima are the integer points. Both are
developed in [§19.7](19-nondifferentiable.md#sec-19-7), and the module
has no external dependency.

*The `:Solver`s that learn.* `BundleSolverML` is a `BundleSolver` that
sets the proximal parameter $t$ by a small neural network
([§19.4](19-nondifferentiable.md#sec-19-4)), and
`LagrangianDualRelaxationSolverML` a `LagrangianDualRelaxationSolver`
that learns its branching rule while the branch-and-bound proceeds
([§16.12](16-change.md#sec-16-12)). Both need Torch: each is in a
separate library (`BundleSolverML`, `LagrangianDualSolverML`), built only
where Torch is found, which a program has to link in order to use them
(with the makefiles, since SMS++ 0.9.0, they are plugins of their
modules, loaded when they are asked for); `tools/install_torch.sh`
(`.ps1`) of `BundleSolver` installs Torch (since SMS++ 0.9.0).

*`BDMinQuadSolver`.* A `:Solver` of the `MasterProblemBlock` of
`BundleSolver`, in its primal and (since SMS++ 0.9.0) in its dual form
and with all its stabilizations, by the active-set method of
[Frangioni 1996](Z-bibliography.md#ref-frangioni1996), developed in
[§19.5](19-nondifferentiable.md#sec-19-5). This module is not
distributed, since its repository is private, and it is built only
where its submodule has been initialized by hand.

*The back-ends of `MILPSolver`.* The derived classes of `MILPSolver`,
with the class of problems each accepts and the CMake options that
build them, are in [§6.10](06-solver.md#sec-6-10) and
[Table 6.2](06-solver.md#tab-6-2). Each engine is an optional
dependency, and PIPS-IPM++, the engine of `PIPSMILPSolver`, is
available on Linux only. Only `CPXMILPSolver`, `GRBMILPSolver` and
`SCIPMILPSolver` give a mixed-integer master the dynamic `Constraint`s
of its `Block` from a callback of the branch-and-cut
([Recipe R5](R5-cfl-benders.md#rec-R5)). In fact, `HiGHSMILPSolver` throws if
the separation of user cuts is required, and it cannot yet give HiGHS the
lazy constraints that it separates (the C interface of HiGHS has no way to
add them from a callback). The separation loop of `intRelaxIntVars` 2, which
`MILPSolver` runs around each solve of a continuous problem,
needs no callback and works with any back-end. The feasibility pump of
`intRoundRelaxation` 2 (since SMS++ 0.9.0), which writes the costs in the
engine only ([§16.12](16-change.md#sec-16-12)), runs with
`CPXMILPSolver`, `GRBMILPSolver`, `HiGHSMILPSolver` and `SCIPMILPSolver`.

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
sub-`SATBlock` per group. With `kRelaxation` the clauses that link the groups
are rows of the father. With `kDecomposition`, instead, each linking clause
goes to the group having most of its variables (the one of smallest index in a
tie), which gets a copy of the variables of the others, and the rows of the
father are the equalities between the copies and the originals. [Proposition D.1](D-concept-block-map.md#prop-D-1) below
compares the two Lagrangian bounds. `CaDiCaLSATSolver` and `MiniSATSolver`
solve the satisfiability problem of the hard clauses or, with `intMaxSAT` 1,
the MaxSAT problem by the core-guided OLL method of [Andres et al.
2012](Z-bibliography.md#ref-andres2012) and [Morgado et al.
2014](Z-bibliography.md#ref-morgado2014), incrementally over the calls.
In OLL each soft clause is enforced by an assumption, and when the SAT solver
finds that a set $K$ of them (a core) cannot hold together, any solution
violates at least one of them. Hence, with $\underline{w} = \min_{i \in K}
w_i$, the lower bound grows by $\underline{w}$ and the weights of $K$
decrease by $\underline{w}$. A totalizer ([Bailleux and Boufkhad
2003](Z-bibliography.md#ref-bailleux2003)) over the violation literals
$v_i$ of $K$ then gives the new assumption $\sum_{i \in K} v_i \leq 1$
with weight $\underline{w}$ (which becomes $\leq k + 1$ when $\leq k$ is
in a core in turn). Assumptions are given by decreasing weight, as in
the stratification of [Ansótegui et al.
2012](Z-bibliography.md#ref-ansotegui2012). As in the solver RC2 of
[Ignatiev et al. 2019](Z-bibliography.md#ref-ignatiev2019), each core is
first trimmed, i.e., given again as the only assumptions, at most
`intMaxSATTrim` times (5 by default). It is then minimized by deletion
with a budget of `intMaxSATMinBudget` conflicts per call (1000 by
default, 0 for no minimization). With `intMaxSATHarden` 1, the default,
an assumption with $w_i > UB - LB$ (which any solution better than the
incumbent satisfies) is kept in the SAT solver for the rest of the
`compute()`, again as in RC2. With `intMaxSATWCE` 1, the new assumptions
of the totalizers wait until the others hold together, which is the
weight-aware core extraction of [Berg and Järvisalo
2017](Z-bibliography.md#ref-berg2017). Furthermore, the learnt clauses,
the totalizers and the cores stay in the SAT solver for the next
`compute()`, where the cores whose fixed variables are still fixed are
relaxed again with the new weights; this typically makes the subproblems
of a Lagrangian decomposition with different multipliers cheaper than
from scratch. However, the totalizers weigh on each call, and hence
`intMaxSATRestart` $k > 0$ (0, i.e., never, by default) makes a new SAT
solver when OLL has given it more than $k$ times the clauses of the
first `compute()`. With `intMaxSATKeepCores` 1, the new solver starts
from the cores that the last `compute()` relaxed, which are still valid,
since a core depends only on the hard clauses and on the fixed variables
in its reason (the restart and the kept cores are our construction). Both
`:Solver`s are also `:RelaxationSolver`s ([Chapter 16](16-change.md#ch-16))
for a `BranchAndXSolver` that fixes the variables. They may also delegate the
choice of the branching variable to a branching rule given by name
(`strBranchRule`). CaDiCaL and MiniSat are optional dependencies, each
`:Solver` being built with its library, in a plugin of its own when the
libraries are shared (since SMS++ 0.9.0,
[Table 18.1](18-factories-netcdf.md#tab-18-1)). In the battery of
`SATBlock`,
[`BPar-R.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/BPar-R.txt)
and
[`BPar-D.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/BPar-D.txt)
give the two structures, relaxed by the `LagrangianDualSolver` of
`BSPar-LD.txt`, and `OLLCfg.txt` configures the OLL method. A clause can be
switched off and on again by `chg_active()` (since SMS++ 0.9.0), a clause that
is off being a soft clause of weight 0 that keeps its weight for when it is
switched on, and the change is that of the effective weights, $w_c$ for a
clause that is on and 0 for one that is off; switching a hard clause off
enlarges the feasible region, and the `:SATSolver`s, which cannot take a
clause out of the SAT solver, load the clauses again. The weights, the costs
and the clauses that are on are changed by the methods
`"SATBlock::chg_weights"`, `"SATBlock::chg_costs"` and
`"SATBlock::chg_active"` of the methods factory
([§15.3](15-methods-factory.md#sec-15-3)), so that a `SATBlock` can be the
inner `Block` of a `TwoStageStochasticBlock` whose scenarios change them.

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
the bias is regularized. Its abstract representation is chosen by the
`Configuration`, and it is either this primal form (`kPrimal`, for the linear
kernel only), or its Wolfe dual
$\max \{ - q^\top \alpha - \tfrac{1}{2} \alpha^\top Q \alpha :
0 \le \alpha \le u ,\; s^\top \alpha = 0 \}$, the only form for a
nonlinear kernel (`kWolfeDual`, without the equality if the bias is
regularized), or the dual with the weights $z = Z^\top \alpha$ made
explicit (`kWDual`); all three have the same optimal value. For the
linear kernel there are also two structures, a consensus (`kConsensus`)
and a Benders (`kBenders`) one, whose chunks are sub-`Block`s.
`SMOSolver` reads the physical representation and solves the dual by the
two-multiplier step of [Platt 1998](Z-bibliography.md#ref-platt1998).
Both the first index of the pair and the stopping test are those of [Keerthi
et al. 2001](Z-bibliography.md#ref-keerthi2001) (and of [Shevade et al.
2000](Z-bibliography.md#ref-shevade2000) for regression), while the
second index is that of the second-order selection of [Fan, Chen and Lin
2005](Z-bibliography.md#ref-fan2005). `SMOSolver` also reoptimizes after a
change of the data. Let $f$ be the dual objective, $g_k = - s_k \nabla_k
f(\alpha)$, $I_{up}$ the indices whose multiplier can move in the
direction of $s_k$ and $I_{low}$ those that can move against it; then
`SMOSolver` stops when $\max_{k \in I_{up}} g_k - \min_{k \in I_{low}}
g_k \le$ `dblSMOTol` ($10^{-3}$, as in LIBSVM). If the bias is
regularized and the dual has no equality, it stops instead when the
projected gradient is at most `dblSMOTol` in absolute value. With
`intSMOPath` 1 (the default), the samples added since the previous
`compute()` are learnt by following the exact solution path of
[Cauwenberghs and Poggio
2001](Z-bibliography.md#ref-cauwenberghs2001), which keeps the solution
optimal at each step, provided that nothing else has changed. With
`intSMOShrink` 1 (the default), the multipliers that cannot be selected
at the current point leave the active set (a form of the shrinking that
LIBSVM also does), although the optimality conditions are still checked on
all the indices before stopping. Its kernel is chosen among the linear one,
$( \gamma \langle x , z \rangle + r )^d$ (`kPoly`), $e^{- \gamma \lVert
x - z \rVert_2^2}$ (`kGaussian`), $e^{- \gamma \lVert x - z \rVert_1}$
(`kLaplacian`) and $\tanh( \gamma \langle x , z \rangle + r )$
(`kSigmoid`). A nonpositive $\gamma$ is computed out of the data, as
$1 / ( m \, \mathrm{Var}(X) )$ for `dGammaScale` (0) and as $1 / m$ for
`dGammaAuto` ($-1$), where $m$ is the number of active features. `LIBSVMSolver`
and `LIBLINEARSolver` wrap the two libraries ([Chang and Lin
2011](Z-bibliography.md#ref-chang2011), [Fan et al.
2008](Z-bibliography.md#ref-fan2008)), which are optional dependencies;
each of the two is in a plugin of its own when the libraries are shared
(since SMS++ 0.9.0, [Table 18.1](18-factories-netcdf.md#tab-18-1)).
LIBSVM takes any kernel but the Laplacian one, only the linear loss and
an unregularized bias. Its parameters are the tolerance `dblLSVMTol`
($10^{-3}$), the cache `dblLSVMCache` (100 MB, 0 meaning the budget of
the Gram matrix of the `SVMBlock`) and the shrinking (`intLSVMShrink`,
1). Note that it trains from scratch at each `compute()`. LIBLINEAR takes the
linear kernel only, both losses and a regularized bias, which it handles
by its dual coordinate descent for the linear loss and by its primal
solver for the squared one, with the tolerance
`dblLLINTol` ($10^{-3}$, tighter than the default of LIBLINEAR). In its
battery, the module cross-checks these `:Solver`s
with `:MILPSolver`s on each formulation, and with a
`LagrangianDualSolver` on the consensus structure. Its `test_bds.cpp`
sets the consensus and the Benders structures against each other on the
same instance.

*`CSPBlock`.* This `Block` (since SMS++ 0.9.0) represents a constraint
satisfaction problem of constraint programming
([`CSPBlock.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/CSPBlock.h)). Each of its $n$ variables has a finite
universe of integer values and a current domain within it, and each of
its $m$ constraints is of one of the kinds of a catalog (positive and
negative table, linear, all-different, element, cumulative), hard or soft
with a weight, and possibly inactive. A cost $c_{v,d}$ of any sign is paid
if the variable $v$ takes the value $d$. One looks for values in the
current domains that satisfy the active hard constraints and minimize
the costs plus the weights of the violated active soft constraints. Its
abstract representation has one integer `ColVariable` per variable,
bounded by the extremes of its current domain, one `FRowConstraint` per
linear constraint with $\le$ or $=$, and one `:CSPConstraint` per other
constraint, which checks it at the values of its scope and carries a
linear relaxation of it where a cheap one is valid; a constraint that is
inactive or soft has its abstract `Constraint` relaxed, which follows its
activity and its weight (since SMS++ 0.9.0). For an all-different
constraint whose
distinct variables $x_1, \ldots, x_k$ have in their current domains the
values $v_1 < \cdots < v_p$ altogether, this is the single row
$\sum_{j=1}^k v_j \le \sum_{i=1}^k x_i \le \sum_{j=1}^k v_{p-j+1}$ if
$p \ge k$ (weak, but far cheaper than the pairwise big-M rows or the
clique inequalities of [Williams and Yan
2001](Z-bibliography.md#ref-williams2001)). If $p < k$, it is instead the row
$1 \le \sum_{i=1}^k x_i \le 0$, which no point satisfies. For
a positive table, the relaxation is the box of each variable between the
smallest and the largest value that the tuples give it. There is none for
the negative table, whose feasible set is not convex, nor for the
element, the cumulative and the linear constraint with $\ne$, whose
relaxations would need auxiliary variables. The costs are in it only with
the indicators. These are built if the configuration of the static
variables is a `SimpleConfiguration< int >` of value 1, and they are a
binary $y_{v,d}$ per value of each universe, the indicators of the values
out of the current domain being fixed to 0, the rows $\sum_d y_{v,d} = 1$
and $x_v = \sum_d d\, y_{v,d}$, and the `Objective` $\min \sum_{v,d}
c_{v,d}\, y_{v,d}$; without the indicators there is no abstract
`Objective`, a hole of a domain has no abstract view, and a soft
constraint is never enforced in it. With the indicators, each constraint
$k$ that is soft has also a binary `ColVariable` $b_k$ and the
`HalfReifiedConstraint` $H_k$, i.e., $b_k = 1 \Rightarrow T_k$ with $T_k$
the constraint, and the `Objective` is $\min \sum_{v,d} c_{v,d}\,
y_{v,d} + \sum_{k \in S} w_k (1 - b_k)$, $S$ being the active soft
constraints, written as the coefficient $-w_k$ of $b_k$ (0 if $k$ is
inactive or hard, the terms of the $b_k$ in the order of the groups `b`
and `b+`) and the constant $\sum_{k \in S} w_k$; $H_k$ is relaxed
unless $k$ is active and soft. After the generation, a constraint that
turns soft, or is added soft, gets its $b_k$ and $H_k$ in the dynamic
groups `b+` and `half+`, in the order it comes, and keeps them when it is
hard again; a constraint added after the generation gets its abstract
`Constraint` in the dynamic group of its kind; `chg_weights()`,
`chg_active()` and `add_constraints()` keep them in step (since SMS++
0.9.0).
The current domains are the source of
truth, and the boxes, the fixings and the relaxations are their abstract
view, which hides values of a domain $B_v \supseteq D_v$ beneath it (since
SMS++ 0.9.0). The invariant, which every method keeps, is that $D_v$ is
what the view leaves of $B_v$: with $l_v \le x_v \le u_v$ the box of $v$,
$D_v = \{ d \in B_v : l_v \le d \le u_v ,\ y_{v,d} \text{ not fixed to }
0 \}$, and only $d$ if $x_v$ is fixed to $d$ or $y_{v,d}$ to 1. A fixing,
an unfixing or a bound of a box made by someone else (e.g., the
`AbstractChange` of a branching, with an `issueAMod` whose
`concerns_Block()` is true) is brought into the domain from the state
alone, so that its undo gives back the domain of before, holes included. A
change of a domain (by `chg_domains()`, `add_values()` or a
`CSPBlockChange`) makes the new domain $B_v$ and writes the view so as to
let it through, i.e., the box is its min..max, the indicators out of it
are fixed to 0 and a fixing stays only within its value; the undo of a
`CSPBlockChange` writes back the whole state of before (the domain, $B_v$,
the box and the fixings). Hence changes of both kinds undone in the
reverse order give back what was there; `add_values()`, which is not
undone, is the exception. With a structure, the father gives its
sub-`Block`s the values that leave and join a domain, so that a fixing of
their own stays, and its `:Solver`s are told both by its `CSPBlockMod` and
by those of the sub-`Block`s; a fixing in a sub-`Block` stays in it. A
change of the `Objective`
(e.g., the Lagrangian term of a `LagBFunction`) is a change of the costs,
a coefficient $\kappa_v$ of $x_v$ adding $\kappa_v d$ to the cost of each
value $d$ of $v$, exact since $x_v = \sum_d d\, y_{v,d}$ and $\sum_d
y_{v,d} = 1$; any other change of the abstract representation from outside
throws, the change being made by then; a relaxation or an enforcement of
$H_k$ from outside is a change of the activity of $k$, and the coefficient
of $b_k$ may only be rewritten with its own value. Once the abstract
variables are there, `add_variables()` is refused. `is_sol_feasible()` reads a
`ColVariableSolution` and checks its values, each within a tolerance of an
integer, against the physical
representation, without touching the variables, so that a `LagBFunction`
purges by it the columns that a removal of values makes infeasible. As for
`SATBlock`, the variables may be dealt out to groups, out of which
`set_structure()` builds one sub-`CSPBlock` per group with `kDecomposition`,
the weight of a soft constraint going into the `Objective` of the
sub-`Block` that gets it (since SMS++ 0.9.0). A
constraint over more groups goes to the group having most of its
variables (the one of the first such variable of the scope in a tie),
which gets a copy of the variables of the others, and the rows of the
father are $y'_{v,d} - y_{v,d} = 0$ between the indicators of each copy
and of its original. Hence, `LagrangianDualSolver` gives the Lagrangian
decomposition, whose bound is the optimum over the intersection of the
convex hulls of the sub-`Block`s, each of which gives its `Solution` as a
`ColVariableSolution` of its abstract representation. In a crossword whose
groups are the slots, for instance, the rows of the father tie the two
copies of each crossing, one row per letter of the alphabet. The copy of a
`CSPBlock` is its R3 `Block` (since SMS++ 0.9.0): `get_R3_Block()` with no
`Configuration` gives a `CSPBlock` with the same physical representation,
the same structure and the indicators if the original has them. The copy
generates its abstract representation with each part in the group and in
the position that the original has when the copy generates, the dynamic
groups included;
`map_forward_Modification()` replays each `CSPBlockMod` on the copy with
the current data of the original, a value being found by its variable and
itself even when the replay comes late, after an add of values that
shifts the slots, and after the replay the copy takes the $b_k$ and the
$H_k$ of the dynamic groups of the original that it misses, in their
order, those of the constraints hard again included. Hence, if the copy
generates after the original and after the replay of all the changes of
the original (or with neither changed since the copy was made), their
abstract `Variable`s, `Constraint`s and `Objective` correspond group by
group and position by position, and a `Solution` of one is one of the
other; a copy whose layout cannot match the one of the original is told
by a `std::logic_error` of the replay and of the mapping of the solutions. With
the copy, `LagrangianDualSolver` with `int_LDSlv_iBCopy` 1 works on copies
of the sub-`CSPBlock`s and `BranchAndXSolver` explores in parallel. The
annotations of the search in the solve item of FlatZinc (e.g.,
`int_search`) are kept, in netCDF too, and written back, so that a backend
explores the problem in the order given by the instance. Also, a
`CSPBlockChange` represents the changes of the domains that a branching
makes; with a structure, a change of the domains of the father goes to the
sub-`Block` of each variable and to its copies, while a fixing of an
indicator of a sub-`Block` is digested by it and stays in it, since the
sub-`Block`s of a decomposition are solved apart. `FlatZincCSPSolver`
writes the `CSPBlock` as a model of MiniZinc ([Nethercote et al.
2007](Z-bibliography.md#ref-nethercote2007)), runs the MiniZinc driver
on it as a separate process, and reads back the last complete
assignment
([`FlatZincCSPSolver.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/FlatZincCSPSolver.h)).
Its executable is the string parameter `strFlatZincSolver` (`minizinc`,
or a path to it), which has no default in the code; hence, `compute()`
throws if it is empty, and returns `kError` if it is not found. Its
arguments are the entries of the vector-of-string parameter
`vstrFlatZincArgs` (empty by default), e.g., `--solver` followed by
`cp-sat` for the CP-SAT of OR-Tools, by `org.gecode.gecode` for Gecode or
by `org.chuffed.chuffed` for Chuffed. The CP-SAT of the bundle of
MiniZinc is `cp-sat` from MiniZinc 2.8.6 on and `com.google.ortools.sat`
before, and either name is taken and passed to the driver as the one it
lists with `--solvers`. Its configuration is one ComputeConfig,
`config/FlatZincCfg.txt` of the module, with no time limit, which is
installed with it and which the tests of the module, the suite
`tests/CSPBlock` and the tool `smspp_cspblock_solver` read by their own
override (since SMS++ 0.9.0). The parameters of `:Solver` are flags of FlatZinc
(since SMS++ 0.9.0): `intMaxThread` is `-p` (0 for all the cores), the
int parameter `intFZFreeSearch` of value 1 is `-f`, `intMaxSol` is `-n`
for a problem without an objective, and `-i` and `-s` are passed;
the driver is given only the flags that its solver declares in the
`stdFlags` that it lists with `--solvers-json` (`-i` also to a solver
that declares only `-a`), and the time limit `dblMaxTime` as its
`--time-limit`, or, for a solver that it runs as a process, as the `-t`
of that solver by `--fzn-flags` if it declares `-t`, since the driver
stops such a solver at its own limit by a Ctrl-C to the whole console on
Windows, which would stop the caller too; a FlatZinc solver called directly,
whose flags are not known, gets only those that a parameter asks for, the
time limit as `-t`, and neither `-i` nor `-s`. The backend thus stops by
itself and
prints its last assignment and its statistics, the process group being
terminated only $\max\{1, T/10\}$ seconds after the limit $T$, if it is
still running.
`FlatZincCSPSolver` minimizes the costs of the values through an
objective that it adds to the model; an active soft constraint $T_k$ is
half reified, by a variable `csp_b`$k$ of type `bool` and the constraint
`csp_b`$k$ `->` $T_k$, with the term $w_k (1 - b_k)$ in the objective
(since SMS++ 0.9.0), so that the solver is exact on soft constraints too
and `kInfeasible` means that the active hard constraints have no solution.
Since the backends minimize integers, the costs and the weights are
multiplied by a factor $s$ and rounded, a weight counting as one more
variable with its own rounding error in what follows. Let $M = \sum_v
\max_d |c_{v,d}| + \sum_{k \in S} w_k$ be the largest value that the
objective can take; then $s = 1$ if the costs and the weights are
integers and $M \le 2^{30}$ (the width of the integers of the backends),
and $s =
\min\{ 10^6, 2^{30} / M \}$ otherwise. Let $e_v = \max_d | s\, c_{v,d} -
\mathrm{rnd}(s\, c_{v,d}) | \le 1/2$ be the largest rounding error of
$v$, and $\bar x$ the assignment returned, of value $\bar z$; after
`kOK`, `get_lb()` is then
$$
\min\Bigl\{ \bar z \,,\, \frac{1}{s} \Bigl( \sum_v
\mathrm{rnd}(s\, c_{v,\bar x_v}) - \sum_v e_v \Bigr) \Bigr\} ,
$$
which is a lower bound whatever the rounding (for any feasible $x$ one
has $s \sum_v c_{v,x_v} \ge \sum_v \mathrm{rnd}(s\, c_{v,x_v}) -
\sum_v e_v$, and $\bar x$ minimizes the rounded costs). This bound is at
most $2 \sum_v e_v / s \le (n + |S|) / s$ below $\bar z$, and equal to
it with integer costs and weights. For a solution that the backend cannot
prove optimal the solver returns `kLowPrecision`, and `get_lb()` is then
$-\infty$.
After `kInfeasible`, `get_lb()` is $+\infty$, in this solver and in
`TableCSPSolver` (since SMS++ 0.9.0). With $E = \sum_v e_v$, a finite
`dblUpCutOff` $U$ is the constraint $\sum_v \mathrm{rnd}(s\,
c_{v,x_v}) \le \lceil s U + E \rceil - 1$ of the model, which keeps
every $x$ of value below $U$ and whose refutation proves that none is, so
that the solver returns `kCutOff` with `get_lb()` $= U$ rather than
`kInfeasible`, whose $+\infty$ would make a bundle take the component as
unbounded; a finite `dblLwCutOff` stops the backend at the first
assignment of value at most it, with `kCutOff`. After `kStopTime`, the
bound $\eta$ that the backend prints as `objectiveBound` gives `get_lb()`
$= \min\{ (\eta - E)/s , U \}$, and $-\infty$ without the statistic. If
every `Modification` since the last solve is a
change of the costs, the last assignment is still feasible: it is
returned after a refutation or an empty `kStopTime`, at the new costs,
and with the int parameter `intFZWarmStart` of value 1 it is the
`warm_start` annotation of the solve item (since SMS++ 0.9.0).
`TableCSPSolver` solves exactly, soft constraints included, a `CSPBlock`
one of whose active hard positive tables covers all its variables, going
through the tuples of that table (the one with fewest tuples, if there
are more) with no process to start; in the Lagrangian decomposition of a
crossword, it is the `:Solver` of the sub-`CSPBlock` of each slot
([`TableCSPSolver.h`](https://gitlab.com/smspp/cspblock/-/blob/develop/include/TableCSPSolver.h)).
The MiniZinc bundle is a dependency at run time only, installed by
`tools/install_flatzinc_backends.sh` (`.ps1`) of the module, which
`INSTALL.sh` and `INSTALL.ps1` call. The tool `smspp_cspblock_solver`
(`tools/cspblock_solver/`) reads a `CSPBlock` from FlatZinc or from
netCDF and solves it, by default with CP-SAT. The tests of the module are
in its `test/` directory, and the battery on the RCPSP, graph coloring,
Golomb and quasigroup benchmarks is in the suite `tests/CSPBlock`,
together with the battery `batch-structure`, which compares the
Lagrangian decomposition, also on copies of the sub-`CSPBlock`s, with the
optimum on the random crosswords of the tool `smspp_cwgen`.

*`PlanningBlock`.* This `Block` represents a classical planning task in
the finite-domain (SAS+) representation
([`PlanningBlock.h`](https://gitlab.com/smspp/planningblock/-/blob/develop/include/PlanningBlock.h)):
state variables with finite domains, an initial state, a partial goal and
operators with prevail conditions, effects, possibly conditional (since
SMS++ 0.9.0), and costs, read from the file `output.sas` that the
translator of Fast Downward writes out of a PDDL task ([Helmert
2009](Z-bibliography.md#ref-helmert2009)), and the plan of least cost is
sought. Its `set_structure()` gives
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
(`kGroups`) has instead one `MCFBlock` per group of variables, on the
transition graph of the projection of the task on the group. The groups
are, by default, the pairs of variables that some operator links, or,
with `set_systematic_groups()`, the interesting patterns of at most $k$
variables that the systematic generator of Fast Downward builds; the
Lagrangian dual is then the optimal cost partitioning over these
projections, usually stronger than that over single variables. With
`set_label_combination()`, the operators that induce the same transitions
in the graph of a factor share one set of arcs and one linking row, which
keeps the value with fewer arcs, rows and multipliers. A fifth value
(`kChoose`) picks `kGroups` or `kStatic` when the structure is set, the
former when its graphs are small enough and its relaxation at the initial
state is enough above that of the latter. On a task with conditional
effects, `kStatic` and `kGroups` give an operator an arc from each node of
a graph to every node that its effects may lead to there (an effect being
sure, false or open by its conditions on the factor), which keeps the
relaxation a lower bound, weaker than with no conditions, with no
compilation of the operators into one per set of firing effects, whose
size is exponential ([Nebel 2000](Z-bibliography.md#ref-nebel2000)); LM-cut
drops the conditions, a relaxation weaker than the version of [Röger et
al. 2014](Z-bibliography.md#ref-roger2014), `prune_task()` skips the $h^2$
mutexes, and `kTimeExpanded` and `kStar` refuse the task. On such a task
`PlanningSearchSolver` runs without strong stubborn sets, its projections
(`intPSSHeur` and `intPSSMaxSCP` 3, and 5, which keeps them alone) give an
operator a transition to every abstract state that its effects may lead
to, and the Cartesian abstractions of 4 refuse the task.

A task may also have axioms (since SMS++ 0.9.0): its derived variables,
which no operator sets, are a function of the primary ones, each reset to
its default in every state and set by the rules of its layer, the layers
applied in order until no rule changes anything, a rule asking the
variables of lower layers also at their defaults (negation by failure);
this is the stratified semantics of [Thiébaux et al.
2005](Z-bibliography.md#ref-thiebaux2005), who show that in general the
axioms cannot be compiled away keeping the task of polynomial size and
the plans of linear length.
`applicable()`, `apply_op()`, `is_goal()` and `is_plan()` read the states
extended by `evaluate_axioms()`, and `PlanningSASTask` evaluates the rules
of a layer in time linear in their size, by a counter of the unsatisfied
facts of each body. In the flows of `kStatic` and `kGroups` only the
primary variables move (`kStatic` keeps for a derived variable a graph
with no arc of an operator, so that the flow of index $v$ stays that of
variable $v$), the derived facts of the preconditions and of the goal
being dropped, which is a relaxation; LM-cut takes the axioms as
operators of cost 0, `prune_task()` skips the $h^2$ mutexes, and
`kTimeExpanded` and `kStar` refuse a task that asks a derived variable.
`PlanningSearchSolver` runs without strong stubborn sets, with its
abstractions over the primary variables, and refuses those of
`intPSSHeur` and `intPSSMaxSCP` 3 to 5 if a condition of a conditional
effect asks a derived variable.

In `kStatic` and `kGroups` the `AbstractBlock` of the counts may also
hold dynamic rows that strengthen the relaxation. The landmark rows
$\sum_{o \in L} Y_o \geq 1$ (`set_landmark_rows()`) are those of the
disjunctive action landmarks $L$ of LM-cut at the initial state, renewed
as the task changes. The transport rows (`separate_transport_rows()`,
`add_transport_rows()`) are written for a fact $u = b$ whose producers all
fix a variable $v$, and for a set $S$ of values of $v$. They bound the
operators that consume $u = b$ with $v \in S$ by those that produce it
with $v \in S$, the entries of $v$ into $S$ and the indicator that $u = b$
and $v \in S$ hold in the initial state. Only their right-hand side
follows the initial state, and the most violated of each pair is found by
a minimum cut in the domain transition graph of $v$. The pair rows
$\sum_o c'_o Y_o \geq d_g^{c'}( n_g( s ) )$ (option `pairs`) are written
for a default group $g$ of `kGroups` that is not a factor and a cost
function $c'$ of the operators, $d_g^{c'}( n )$ being the distance from
the node $n$ to the sink in the graph of $g$ under $c'$ and $n_g( s )$
the node of the initial state. `generate_dynamic_constraints()` finds the
most violated row of each group by a linear program, solved by the
`Solver` of the `BlockSolverConfig` of the `dynamic_constraints` slot of
the `BlockConfig`, and adds those violated by more than `pairs_eps`; a
`:MILPSolver` with `intRelaxIntVars` 2 calls it after each solve, and the
rows separated until none is violated give the value of `kGroups` with
the groups as factors, as the column generation of Pommerening et al.
does over the cost functions of the projections. Only their left-hand
sides follow the initial state. `prune_task()` removes beforehand the
operators that the $h^2$ mutexes of the task prove dead. With the option
`h2_disambiguation`, which implies the pruning, the graphs of `kStatic`
and `kGroups` also lose the arcs that the same mutexes prove of no use to
any plan from a reachable state, as Fišer, Horčík and Komenda do for the
potential heuristics: the relaxation is still a lower bound, at least as
high as without them. With the option `bisimulation`, each of these graphs
is shrunk to the coarsest bisimulation of its nodes, which keeps the
distances to the sink under every cost function (Helmert, Haslum,
Hoffmann and Nissim), hence the value of the relaxation in every state,
with fewer nodes and arcs. Once the structure is built with either of the
two, `chg_goal()` throws. These options are given by the extra
`Configuration` of the `BlockConfig`, either a
`SimpleConfiguration<std::pair<int,int>>` for the groups only or a map
from the name of each option (`groups`, `landmarks`, `h2`, `h2_time`,
`h2_memory`, `h2_disambiguation`, `bisimulation`, `pairs`, `pairs_eps`,
`choice_solver`, `choice_ratio`, `choice_arcs`, `choice_time`, `visits`,
`cover`) to its `Configuration`; `cover` (since SMS++ 0.9.0) completes the
systematic groups of `kGroups` by a group for each variable in none of
them. `visits` (`set_visit_rows()`, since SMS++ 0.9.0) adds to the
`AbstractBlock` of the counts, in `kStatic` and `kGroups`, a binary
variable $y_{v,d}$ (continuous in $[0, 1]$ in the continuous relaxation)
for each fact $v = d$ that some operator needs, which a plan that never
reaches the fact holds at 0, and the rows
$y_{v,d} - \sum_{o \in E(v,d)} Y_o \le [ s(v) = d ]$, with $E(v,d)$ the
operators that enter $v = d$, and $Y_o - U_o\, y_{v,d} \le 0$ for each
operator $o$ that needs it, with $U_o$ the bound on $Y_o$ below; these
big-M rows are active when $U_o$ is finite, i.e., with a bound $\bar C$
on the optimal cost ($U_o = \lfloor \bar C / c_o \rfloor$), a soft
goal or a finite budget, and inactive otherwise. For a
variable $u$ that a plan enters each value of at most once (one with no
effect from any value, and either an acyclic domain transition graph or
no operator that needs it and whose operators change it alone), they are
also $\sum_{o \in E(u,b)} Y_o \le 1 - [ s(u) = b ]$, and the operators
that need $v = d$ and change $u$ from $b$ have the single row
$\sum_o Y_o - y_{v,d} \le 0$ in place of their big-M rows, and further
rows that tie those of them that set $u$ to the same value to a second
variable, whether $v = d$ is entered again. These rows hold for some
optimal plan, hence the relaxation is still a lower bound, and their
right-hand sides follow the initial state. In these three
structures the father has the shape that `LagrangianDualSolver`
decomposes, with each `MCFBlock` solved by an `MCFSolver` or an
`MCFLemonSolver`. The fourth (`kStar`) takes the second to the star
topology of Gnad and Hoffmann, in the shape that
`BendersDecompositionSolver` decomposes with the master in position 0.
The `PlanningBlock` holds the operators that change the center, its first
sub-`Block` the flows of the center, and each other sub-`Block` a leaf,
with its flow and the operators that change it; the linear relaxation of
a leaf is exact once the master is integer.

The initial state, the goal, the costs and the availability of the
operators can be changed in place (`chg_init()`, `chg_goal()`,
`chg_costs()`, `open_ops()`, `close_ops()`), and so can the budgets of the
operators, the most times a plan may apply each of them (+INF by
default; `set_operator_budgets()`, `chg_operator_budgets()`, since SMS++
0.9.0), which are in netCDF as the optional variable `Budget`, are checked
by `is_plan()` and bound the counts of `kStatic` and `kGroups` as
$U_o = \min\{ \lfloor \bar C / c_o \rfloor , b_o \}$; the structures
over a horizon refuse finite budgets, `write_sas()` leaves out the
operators of budget 0 and refuses a positive finite one, and the
`PlanningStepChange` of a child of `PlanningRelaxationSolver` takes 1
from the budget of its operator, an operator of budget 0 having no
child. The change goes to the
`MCFBlock`s as a moved supply and as arcs closed and opened, and to the
`AbstractBlock` as `Variable`s fixed to 0 and new coefficients of the
`Objective`, so that the `Solver`s of the sub-`Block`s see it as
`Modification`s of their `Block`s. These methods are registered in the
methods factory, with their getters, so that a `StochasticBlock` can apply
a scenario to a `PlanningBlock`, which is then the scenario of a
`TwoStageStochasticBlock` or of a `MultiStageStochasticBlock`. The
generator `planning_stochastic_gen` and the batteries `batch-planning` of
the suites `tests/TwoStageStochasticBlock` and
`tests/MultiStageStochasticBlock` write such stochastic planning tasks
and solve them by the deterministic equivalent, by the Lagrangian dual
over the scenarios and, with the design costs of the operators
(`set_design_costs()`), by Benders on the design. A
`PlanningBlockChange` holds such a change, with its undo and its netCDF
format, and the copy of a `PlanningBlock` is its R3 `Block`.

With `set_future_cost()`, a `PlanningBlock` over a horizon is the problem
of a stage of an `SDDPBlock`. A last sub-`Block`, a
`PolyhedralFunctionBlock`, holds the future cost of its final state, i.e.,
of the flows into the sink at the last step (the one-hot encoding of the
values of the variables), and the `BendersBFunction` of the stage writes
the initial state, with the same encoding, into the flow conservation rows
of the nodes of step 0 (`get_end_state_var()`, `get_state_row()`). The
generator `planning_sddp_gen` and the battery `batch-sddp` of the suite
`tests/PlanningBlock` split a task into stages and train the cuts by
`sddp_solver`. With `set_state_copy()` the stage takes the form of SDDiP. Its
only sub-`Block` is the `PlanningBlock` of the stage, whose initial
state is the flow out of a source to each value at step 0 (binary when
the stage is an integer program), and its rows $z = x$ copy the state into
these flows (one per value of each variable but the last, which is
implied). A `LagrangianDualSolver` relaxing these rows, with the stage
solved as an integer program, gives the Lagrangian cuts, which are tight
at each binary state. `set_goal_penalty()` makes the goal soft, with a
penalty for each variable that misses it, so that every stage has a
solution from any state, as SDDP needs when the last stage is too short to
reach the goal from some of the states before it.

The tool `smspp_planningblock_solver` (`tools/planningblock_solver/`)
reads a `PlanningBlock` from `output.sas` or from netCDF, gives it the
structure of its `BlockConfig` (by default, the state equation) and prints
the plan, or the counts of the operators, that each `Solver` finds. Its
`PlanningRelaxationSolver` is the relaxation of a `BranchAndXSolver` over
the prefixes of the plans, whose bound is the cost of the prefix plus that
of an inner `:Solver` from the state it reaches ([Section
16.12](16-change.md#sec-16-12)). Its `FastDownwardSolver` writes the task as
it is in the format of Fast Downward and runs on it that planner, or one
built on it (e.g., Scorpion), as a separate process ([Chapter
2](02-installation.md#ch-2)). Its `PlanningSearchSolver` finds an optimal
plan by A* over the states of the task, or by HDA* on several workers. The
heuristic of a state is the bound of an inner `:Solver` (the
`BlockSolverConfig` of the file `str_PSS_BSCfg`) of a copy of the
`PlanningBlock` with that state as its initial state, reoptimized from one
state to the next, so that the same relaxations that bound the prefixes of
`PlanningRelaxationSolver` guide the search. The copy is made with the
`PlanningBlock` `read_lock()`-ed with the identity of the
`PlanningSearchSolver`, unless it owns it already (since SMS++ 0.9.0; before,
with no lock), and `compute()` throws `std::runtime_error` if it cannot. The
copy (`PlanningBlock::get_configured_copy()`) has the structure and the
options that the `PlanningBlock` has when it is made, also when they have
been changed after its `BlockConfig` was applied, and a clone of the
`BlockConfig` that is not applied, so that the structure is not decided
again from it (since SMS++ 0.9.0; before, the copy applied the clone and
took its structure); it has no weights, since those of the sub-`Block`s, which the `PlanningBlock`
never gives, are not in the task that the search solves. A state whose relaxation has
no solution is a dead end, and one where the inner `:Solver` returns
`kLowPrecision` (e.g., a bundle method short of its accuracy) takes its
lower bound, which is still a bound. The parameter `intPSSHeur` selects
the heuristic. With 0 it is the inner `:Solver` only; with 1 and 2 the
dual solutions of the relaxation in some states give a bound in any other
state by one look-up per `MCFBlock`, as potentials, which order the states
before the inner `:Solver` is called (1) or replace it (2). With kStatic and
kGroups, `intPSSDualTables` (a bit mask, 0 by default) reweights these
potentials into tables: `PlanningBlock::get_dual_distances()` gives the
distances $\bar{d}_i$ of the nodes of the $i$-th `MCFBlock` to its sink under
the reduced costs of the same dual solution, by Dijkstra on the lengths
$\max\{ d_a , 0 \}$ of the open arcs, and the potentials
$\pi_i - \bar{d}_i$ are dual feasible too, so that the bound
$h_P( s ) = c_P - \sum_i \pi_i( n_i( s ) )$ of a state becomes
$h_T( s ) = h_P( s ) + \sum_i \bar{d}_i( n_i( s ) )$, with
$h_P \le h_T \le h_{LP}$ and the same look-up, a node at an infinite
distance proving the state a dead end. Bit 0 does it for the dual solutions
kept, bit 1 for the last one of `intPSSLastPot`; a dual solution whose
tables exceed its own lower bound in its state keeps its potentials, and one
with tables that disagrees with those kept, which an inexact lower bound can
give, is not kept instead of being an error. With 3 to 5 it
is the saturated cost partitioning over the projections of the task on
its interesting patterns (3), over the Cartesian abstractions of its
landmark subtasks refined by CEGAR (4), or over both (5); the abstraction
of a landmark $l$ out of the goal maps a state with a fact that cannot come
before $l$ to one more abstract goal state, with a self-loop of every
operator, since otherwise it is not an abstraction of the task and its
saturated costs may be below 0. In these, the abstract states with no path
to the goal also prune the dead ends (`intPSSDeadEnds`).
The successors of a state may be those of a
strong stubborn set (`intPSSStubborn`, 1 by default). A satisficing search
may first give a plan of cost $U$ (`intPSSUBSearch`), below which A* then
searches, proving the plan optimal without expanding the states of
$f = U$. Finally, `intPSSTRounds` and `intPSSTState` (0 by default) separate
the transport rows in the relaxation of the initial state, for every
worker, and of every state solved, for the worker that solves it. With
`intPSSMaxSCP` 3 to 5 (0 by default) the heuristic of `intPSSHeur` 0 to 2
is maxed with the cost partitionings of `intPSSHeur` 3 to 5, which is
admissible, and the lazy A* of 1 solves the relaxation only for the
states it selects whose look-ups (the cost partitionings, the potentials)
do not already give the heuristic; since the state enters the relaxation
only by right-hand sides, `intPSSLPMemo` (0 by default) keeps per worker
that many values of the relaxation by the key of its right-hand sides,
and a state of a key already met is not solved again. The search keeps
with each state the counts of the operators of finite budget and applies
none beyond its budget, with the strong stubborn sets off; with
`intPSSFrontier` 1 (0 by default, since SMS++ 0.9.0) the heuristic is
that of the task without budgets, and when no plan is found
`get_blocked_operators()` gives the operators whose budgets have blocked a
successor, a set within whose budgets alone there is no plan either among
the operators available (one closed by `close_ops()` is never blocked,
hence an operator meant to be in the conflict is closed by a budget of 0)
and, if the copy of the heuristic has a bound $\bar C$ on the optimal
cost, among the plans of cost at most $\bar C$. The
tests of the module are in its `test/` directory, and the battery in the
suite `tests/PlanningBlock`.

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
[Escande et al. 2014](Z-bibliography.md#ref-escande2014), and the last term
is a regularization of weight $\varepsilon \geq 0$, with a weight $r_j > 0$
(1 if not given) for each variable and the center $c$ (0 if not given). Hard rows outside the
levels (linear, convex quadratic, sum-exp or $p$-norm ones) hold at all of
them. Moving from a level to the next one is a set of `Modification`s of the
same abstract representation, and so is a change of the data (e.g., a new step
of a Model Predictive Control). Its nonlinear hard rows are imposed by the cuts
of an outer approximation, which `generate_dynamic_constraints()` separates at
the current $x$ into the dynamic group `"hard_cuts"`, and a `:MILPSolver` with
`intRelaxIntVars` 2 solves and separates in a loop
([§6.10](06-solver.md#sec-6-10)). `HQPSolver` solves the levels one after the
other, each by an inner `Solver` attached to the `HQPBlock` (the
`BlockSolverConfig` of `strInnerBSC`). `HQPStageSolver` solves one level of a
hierarchy with the stage structure of an optimal control problem, by a primal
active-set method whose subproblems are solved by a Riccati recursion over the
stages. Finally, `HQPDistBlock` splits the hierarchy among sub-`Block`s, one
for each owner of a part of the variables (e.g., each robot of a multi-robot
Model Predictive Control), and an `HQPSolver`
whose inner `Solver` is a `LagrangianDualSolver` (or a
`BendersDecompositionSolver`) solves it by decomposition.

How the hard rows of an `HQPBlock` enter the model is set by its
`BlockConfig`. With bit 1 of `static_constraints`, the quadratic hard rows
are imposed by cuts as well, for the inner `Solver`s that take no quadratic
row. The rest of this paragraph holds since SMS++ 0.9.0. With bit 2, the
linear hard inequality rows are lazy, i.e., each of them enters the dynamic
group `"hard_lazy"` only once the current $x$ violates it. The second
entry $k$ of a `SimpleConfiguration< std::pair< int , int > >` then bounds the
number of them (the most violated ones) that enter at each separation (all
of them if $k = 0$, the default). With bits 2 and 4, the lazy rows with a
single nonzero are rather bounds, in the static group `"hard_bounds"`, and
hence always in the model. A third entry $h$, in a
`SimpleConfiguration< std::vector< int > >`, gives the nonlinear rows a few
initial cuts at points of their boundary known a priori (none for a
sum-exp row that is not lifted, nor for a quadratic row whose Hessian is
not diagonal), which save the first solves of the loop and are never
removed. The bits 1, 2 and 4 of `static_variables` select the lifted
formulation of, respectively, the sum-exp rows, the $p$-norm rows and the
quadratic rows with a diagonal Hessian (the other quadratic rows are not
lifted). In a lifted formulation each term of a row has an auxiliary column,
and it is cut in the space of that column and of $x$. A cut of a term is then kept, with
its right-hand side shifted, when the vector $b_i$ of the row changes,
while the cuts of a sum-exp row that is not lifted are removed. In the
space of $x$ only, the cuts may need exponentially many more rows to give the
same outer approximation
([Lubin et al. 2016](Z-bibliography.md#ref-lubin2016)). A
`dynamic_constraints` that is a `SimpleConfiguration< std::vector< double >
>` gives the tolerance $\tau$ of the separation ($10^{-9}$ by default) and
the bits of its method, followed by the largest number of cuts that a
violated row gets at each separation (1 by default, 0 meaning all of
them). Then come the number of consecutive separations after which an
inactive cut is removed (its default 0 keeps all the cuts, since their
removal may make the loop of solves cycle) and the tolerance $\tau_L$ of
the lazy linear rows, $\tau$ if not given. This tolerance may be larger than $\tau$,
since an interior-point inner `Solver` leaves the rows violated by about
its accuracy, and a lazy row so violated would enter the model a few at a
time. A nonlinear row $g_i(x) = \varphi_i(x) + l_i^\top x \leq u_i$ is
violated if $(g_i(x) - u_i) / \sigma_i(x) > \tau$, where
$\sigma_i(x) = \max\{ 1 , |u_i| , |\varphi_i(x)| , |l_i|^\top |x| \}$.
This is the scale of the values that the row compares, and the computed
violation carries an error of the order of the machine precision times it (the
right-hand side alone would give no scale to the epigraph
$\varphi_i(x) - t \leq 0$ of a nonlinear objective). This measure,
that of `ConeConstraint::relative_violation()`, is also used by
`cut_rows_hold()` and by `is_feasible()` on the data of the rows. Also, a level that the inner
`Solver` of `HQPSolver` ends with `kOK` while a row imposed by separation
is still violated (e.g., because the loop of solves has stopped at its
largest number of passes) gets the status `kStopIter`.

What follows holds since SMS++ 0.9.0 as well. With bit 64 of
`static_constraints`, a violated sum-exp or $p$-norm row also brings into the
dynamic group `"hard_implied"` the linear rows that its violated terms imply
alone, the most violated first and at most $k$ at each separation. A term
$c_k e^{a_k^\top x + b_k}$ of a row $\sum_k c_k e^{a_k^\top x + b_k} \leq u$
with no linear part implies $a_k^\top x \leq \ln ( u / c_k ) - b_k$; with a
linear part $l^\top x$, the row implies the tangent at the current $x$ of
$a_k^\top x + b_k \leq \ln ( u - l^\top x ) - \ln c_k$; a term of a $p$-norm
row $s \| A x + b \|_p + l^\top x \leq u$ implies $\pm s ( a_k^\top x + b_k ) +
l^\top x \leq u$. The first and the last ones are shifted when the
right-hand side or $b$ of the row changes, the tangents are removed, and
all of them age as the cuts do. A sixth entry $\theta \in [ 0 , 1 ]$ of
`dynamic_constraints` makes a violated row of a lifted formulation get the
cuts of its most violated terms until these cover the fraction $\theta$
of the excess of its terms, besides those violated beyond $\tau$, within
the largest number of cuts of a row (0 by default, i.e., only the
latter); the outer approximation then improves by many terms at a pass, as
in [Kronqvist et al. 2016](Z-bibliography.md#ref-kronqvist2016). For the
lifted sum-exp and quadratic rows, three more devices hold since SMS++
0.9.0, all off by default. A seventh entry $n_t \geq 1$ gives each term
cut at a separation $n_t$ tangents, at $\bar z + j h$ for $j = 0, -1, 1,
-2, \dots$, where the eighth entry $h$ is the step, or, if 0, $h = ( 8
\varepsilon / \phi'' )^{1/2}$ (at most 1 for a sum-exp row), at which the
gap between the term (of second derivative $\phi''$) and the larger of two
tangents is within its tolerance $\varepsilon$. With bit 4 of the method,
a term becomes active once it is cut, a term not active is a candidate
only if worth at least the ninth entry $\mu$ (1 by default) times the mean
share of the room of the terms, and the other terms stay in one aggregate
cut of the row, with the active terms in their columns and the tangents of
the others in $x$, valid for any set of active terms. With bit 8, $\theta$
is adaptive for each row: it becomes $( 1 + \theta ) / 2$ when a
separation removes less than the tenth entry $\kappa$ (0.5) of the excess
of the terms, and halves when the row has more than the eleventh entry
$\gamma$ (4) cuts for each term. Finally, the netCDF variable
`IneqTolForm` of an `HQPBlock` (or
`set_ineq_tol_form()`) gives each inequality row of the levels the form of
the margin that it keeps when its slack $w^*$ is fixed: 0, the default,
fixes the slack at $(1 + \delta) w^* + \tau$; 1, for a row on the logarithm
$\rho$ of a value, at $w^* + \omega \ln ( 1 + \delta ) + \tau$, i.e., the
value within $1 + \delta$ times its optimum, the margin of the two-phase
$\varepsilon$-constraint method of [Breedveld et al.
2009](Z-bibliography.md#ref-breedveld2009); 2 at $w^* + \delta | w^* +
\omega d | + \tau$, i.e., a fraction $\delta$ of the value of the row
rather than of its excess ($\omega$ the weight of the row, $d$ its
right-hand side, and $\tau$ alone if $w^* \leq 0$).

What this paragraph describes also holds since SMS++ 0.9.0. `HQPSolver`
can give the levels different inner `Solver`s, as a `LagrangianDualSolver`
does with its sub-`Block`s: `vstrInnerCfg` holds the filenames of some
`BlockSolverConfig`s, and `vintLevelBSCfg[ p ]` is the position in it of that of level $p$ (a level that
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
decomposition is computed only where these cannot prove the rank. The search
along the step takes the breakpoints of the objective in increasing order from
a heap, in $O( l + j \log l )$ rather than $O( j l )$ for $l$ inequality tasks
and $j$ breakpoints passed, and computes the slope anew on the segment that it
finds (and on the previous one), so that its result is the same. With
`intResUpdate` $k > 0$ (since SMS++ 0.9.0, 0 by default), an iteration
computes the products of the rows with the step $\Delta z$ once, and the
residuals $e = A_p z - b_p$ and $r = C_p z - d_p$ of the tasks of the level
and the slacks $\varsigma = f - F z$ of the hard rows are updated along a
step of length $t$ as $e
\leftarrow e + t A_p \Delta z$, $r \leftarrow r + t C_p \Delta z$ and
$\varsigma \leftarrow \varsigma - t F \Delta z$, rather than computed anew
by about seven products of the rows with a vector. They are computed anew
every $k$ steps and at each iteration that does not move, where the
multipliers are read and the method may stop, so that optimality is decided
on exact residuals; the rounding of the updates may change the path, and
hence the iterations, on degenerate levels, but not the solution beyond
rounding.

With the other parameters of `HQPSolver` one chooses how the levels are
presented to the inner `Solver`s. With `intRelaxLower` 1 (the default),
the rows of the levels below the current one are relaxed and their slacks
fixed to 0, while with 0 the rows are kept and their slacks are free and
out of the objective. Either way these rows constrain nothing and the
solution is the same, but with 1 the Hessian of the problem of the level
is positive definite in the free columns (if $\varepsilon > 0$), which
some inner `Solver`s require.
With `intProxCenter` 1, the center of the regularization is $c_0 = 0$ at
level 0 and the solution $x^*_{p-1}$ of the previous level afterwards. For
$\varepsilon > 0$, each level then gives, up to the regularization of the
slacks, the solution of the classical approach that solves level $p$ in the
null space of the equality tasks of the higher levels ([Kanoun et al.
2011](Z-bibliography.md#ref-kanoun2011), [Escande et al.
2014](Z-bibliography.md#ref-escande2014)). With 0 (the default), the center
is 0 at all the levels. With `intLevelScale` 1 (0 by default), the
objective of level $p$ is multiplied by $1 / f_p$, where $f_p$ is its value
at its solution in the previous `compute()`. At the first `compute()`, $f_p$ is the
value found by solving the level unscaled, and the level is solved again if
$f_p < 0.1$ (a level whose value is below $10^{-10}$ is not scaled). This
changes only the value that the inner `Solver` sees, which is then about 1,
and hence its tolerances (in practice often absolute) become relative to
the level. For instance, a decomposition whose levels have values of the
order of $10^{-6}$ would otherwise stop at a gap comparable to the value.
With `intMergeZero` 1 or 2 (since SMS++ 0.9.0, 0 by default), a level that
was zero at the previous `compute()`, i.e., ended with `kOK` and all of its
slacks within `dblMergeTol` ($10^{-9}$), is not solved but merged into the
next one, its slacks fixed at 0 and its rows enforced: if the solutions of
the higher levels satisfy all of its tasks, the next level over them is the
next level with those tasks as hard rows, which is infeasible if and only
if the merged level is no longer zero. With 1 only the leading run of such
levels is merged (e.g., the levels of the joint limits of a Model
Predictive Control, zero at every step), with 2 every one but the last
level; if the level solved after merged ones does not end with `kOK`, the
cascade is solved anew without merging in the same `compute()`.

`HQPStageSolver` is a primal active-set method for convex QPs (see, e.g.,
[Nocedal and Wright 2006](Z-bibliography.md#ref-nocedal2006), chapter 16).
In it, the rows of the higher levels are the constraints and the violated
inequality tasks of the current level are least-squares terms of the
objective, with an exact search along the step (on which the objective is
convex and piecewise quadratic). This treatment of the tasks is our
construction. Its subproblems are linear-quadratic optimal control problems
with stage equalities, which are solved by a Riccati recursion of a cost-to-go and of
a constraint-to-go as in [Laine and Tomlin
2019](Z-bibliography.md#ref-laine2019) (the recursion of the cost-to-go
only is that of [Rao et al. 1998](Z-bibliography.md#ref-rao1998) for Model Predictive
Control). With $\tau_f$ the value of `dblFeasTol` ($10^{-9}$), a row is
active if $f - a^\top x \le \tau_f ( 1 + |f| )$ and violated if $a^\top x -
f > \tau_f ( 1 + |f| )$. A row leaves the working set if its multiplier is
below $-$`dblDualTol` ($10^{-9}$). For its rank decisions, the recursion uses
the relative tolerance `dblRankTol`, whose default 0 means the machine
precision times the size of the matrix. Rows that are dependent but for
rounding may make a subproblem ill-conditioned; hence, a subproblem whose
solution violates a row of the working set by more than `dblFeasTol`
(relative to $1 + |f|$) is solved again with a rank tolerance 100 times
larger (at least $10^{-14}$), and so on until the rows hold or the
tolerance reaches $10^{-6}$. With `intWarmStart` 1 (the default), a `compute()` first
solves the subproblem with the rows of the working set and the violated
tasks of the previous one, recognized by their index in the `HQPBlock`. It
starts from the solution of this subproblem (e.g., for the same level in the
next step of a Model Predictive Control) if it satisfies all the rows and,
since SMS++ 0.9.0, if its objective is not above that at the starting point
(by more than $10^{-12}$ relative), unless the starting point violates some
row: the method only descends, and the rows of a working set that keeps it
above are not active at the optimum, each costing a step and a subproblem to
leave the working set (e.g., a level whose tasks hold at the solution of the
previous one, which with `intProxCenter` 1 is the center of the
regularization and hence solves the level too).
With 0, it starts from the rows active at its starting point only. With 2
(since SMS++ 0.9.0), it first tries them shifted by one stage, since stage $k$
of a step of a Model Predictive Control is stage $k + 1$ of the previous one:
the $\pi$-th inequality row of a level at stage $k$ takes the state of the
$\pi$-th one at stage $k + 1$ if the two stages have as many rows of that
level, and keeps its own otherwise (e.g., at the last stage); if the solution
of this subproblem is not taken, it tries them by index as with 1. With
`intWarmRepair` $k > 0$ (since SMS++ 0.9.0, 0 by default), the rows that the
solution of the subproblem by index violates enter its working set, and the
subproblem is solved again, up to $k$ times, before the warm start is given
up, the repaired solution being taken under the same test of its objective;
with `intWarmStart` 2 the shifted subproblem is taken only if it needs no
repair. Since SMS++ 0.9.0, the first iteration does not solve again the
subproblem whose solution it starts from if the tasks violated there are
those of the previous `compute()`, nor does a step taken in full solve again
the subproblem of the new point if the tasks violated there have not changed,
a task whose residual is within `dblFeasTol` (relative to $1 + |d|$) counting
on either side, since rounding decides it and its term changes the solution
only by its residual.
With `intSplit` 1 (since SMS++ 0.9.0, 0 by default), the recursion of each
subproblem is split by the subsystems of the dynamics, i.e., the connected
components of the columns that its rows link (`HQPBlock::get_subsystems()`),
grouped as `intSplitGroup` says: $k > 0$ (1 by default) puts $k$ consecutive
subsystems into a group, and 0 the subsystems that the same rows of the levels
couple. With $K_c$ the last stage of a row coupling two groups, among the rows
of the higher levels and the tasks of the current one, the stages after $K_c$
run a recursion for each group, and the stages up to $K_c$ one on all the
columns, whose cost-to-go and constraint-to-go at stage $K_c + 1$ are those
that the groups give; this is a primal Schur complement on the state of that
stage, which needs no factorization besides those of the recursions. With
`intIncremental` 1, a change of the working set at a stage after $K_c$ then
recomputes the recursion of its group only (e.g., of one robot of a
multi-robot Model Predictive Control). If $K_c \geq N - 1$, or if there is a
single group, the recursion is that of `intSplit` 0, bit by bit; otherwise the
solution is the same but for rounding. The split recursion keeps its storage
from a subproblem to the next one, sized at the first subproblem of a level for
the rows that the hard rows of the level can bring to each stage, so that the
next subproblems of the level allocate no memory, unless a stage needs a
singular value decomposition or its reduced Hessian is singular.

`HQPDAQPSolver` (since SMS++ 0.9.0) is built where DAQP is found, in a version
with `daqp_set_soft_weights()`, in a plugin of its own when the libraries are
shared ([Table 18.1](18-factories-netcdf.md#tab-18-1)). Derived from
`HQPSolver`, whose interface it
keeps for the results, it solves all the levels of an `HQPBlock` with
linear hard rows one after the other, on a single workspace of the dual
active-set method of DAQP
([Arnström et al. 2022](Z-bibliography.md#ref-arnstrom2022)). The hard rows are
the first level of DAQP, and the rows of each level of the `HQPBlock` are soft
constraints whose violation $s$ costs $\tfrac{1}{2} \| s \|^2$. After each
level the slack of an equality row is fixed on both sides, up to the
primal tolerance of DAQP (at the value itself, rows of the levels solved
that put $x$ on the boundary of a hard row may make DAQP find the next level
infeasible by rounding), and therefore the results are those of an
`HQPSolver` with `intProxCenter` 0. The value 1
makes `compute()` throw, as do nonzero `dblSlackTol` or `dblSlackRelTol`
(since the regularization of DAQP has the same center at all the levels
and the slacks are fixed). It reads the data of the `HQPBlock`,
not its abstract representation, and keeps the workspace of DAQP between
two calls to `compute()`. Whenever the data of its linear rows change (e.g.,
by `set_A()` or `set_hard_C()`), the `HQPBlock` issues a physical
`HQPBlockMod`, also when the change does not show in the abstract
representation (as for the lazy hard rows not yet in the model). The next
`compute()` then compares the rows with those in the workspace, and forms
again only those that differ. With `intWarmStart` 1 (the default), each
level also starts from its rows in the previous working set. With
`intEqReduction` 1 (since SMS++ 0.9.0, 0 by default), the equality rows of
each level but the last, their slacks then fixed exactly, are eliminated
before the next level together with the coordinates they fix, and so are
the hard equality rows in the working set, by Householder reflections with
column pivoting ([Businger and Golub
1965](Z-bibliography.md#ref-businger1965)); a row implied by those before
it is left out, so that the working set of the next levels carries no
dependent rows, on which DAQP may cycle (e.g., the dynamics of a Model
Predictive Control). Its tolerances
are `dblFAccSol` ($10^{-6}$), the primal tolerance of DAQP relative to the
norm of the rows, `dblDualTol` ($10^{-12}$), the most negative multiplier of
a row of the working set that DAQP accepts, and `dblZeroReg` ($10^{-8}$).
The latter is the weight of the regularization used in place of
$\varepsilon$ when $\varepsilon = 0$, since DAQP requires a positive definite
Hessian in its hierarchical mode. Its rows are dense, and
therefore it is meant for hierarchies of moderate size, such as those of a
Model Predictive Control. The tests of the module are
in its `test/` directory, and the battery in the suite `tests/HQPBlock`.

*`MCFClassSolver`.* The template `MCFSolver< MCFC >` of
[§6.7](06-solver.md#sec-6-7) wraps the solvers of the `MCFClass`
interface ([Frangioni and Manca 2006](Z-bibliography.md#ref-frangioni2006c)).
Each of them is registered in the factory if the module is built with it,
and `MCFSolver< MCFCplex >` is (since SMS++ 0.9.0) in a plugin of its own,
`MCFCplexSolver`, the only binary that links CPLEX
([Table 18.1](18-factories-netcdf.md#tab-18-1)).
They are `MCFSimplex` (the primal and dual network simplex), `RelaxIV` (the
relaxation method of [Bertsekas and Tseng
1988](Z-bibliography.md#ref-bertsekas1988),
in their RELAX-IV code, [Bertsekas and Tseng
1994](Z-bibliography.md#ref-bertsekas1994)),
`CS2` (the cost scaling code of [Goldberg
1997](Z-bibliography.md#ref-goldberg1997)),
`MCFZIB` (the network simplex of [Löbel
1996](Z-bibliography.md#ref-loebel1996)),
`MCFCplex` (the network simplex of CPLEX) and `SPTree` (the shortest
path tree algorithms, for the uncapacitated problems with one source).
All of them have the `int` parameter `kReopt` (1, i.e., start from the
last optimal solution, while 0 starts from scratch), and the
string parameter `strDMXFile` (empty by default), the name of a file to
which `compute()` writes the instance in DIMACS format. The default of
each parameter of an `MCFSolver` is the value that it has in the
`:MCFClass` as constructed, which `MCFSolver` does not change; hence,
`kReopt` is 1 by default, save for `MCFSimplex`, which is constructed with
0, its reoptimization not being trusted yet (since SMS++ 0.9.0
`get_dflt_int_par()` says so; before, it gave 1, which was taken only when
the parameters were reset to their defaults). In
`MCFSolver<MCFSimplex>`, furthermore, `kAlgPrimal` chooses the primal
(1, the default) or the dual (0) simplex, and `kAlgPricing` the pricing rule
(0 Dantzig's one, which only the primal simplex accepts, 1 the first
eligible arc, 2 the candidate list, the default). Also, `kNumCandList` and
`kHotListSize` are the number of candidate lists and the size of the hot
list, which with their default 0 are chosen by the size of the network
(the number of arcs for the primal simplex, that of nodes for the dual
one). `MCFSolver<RelaxIV>` has `kAuction`, the auction
initialization, 0 by default (since SMS++ 0.9.0; before, the default
was 1, and a reset to the defaults threw), which is also the only value
that `RelaxIV` accepts unless it has been compiled with it, and
`MCFSolver<MCFCplex>` has `kQPMethod`, the algorithm of CPLEX for
a quadratic problem (from 0, automatic, to 4, barrier; 1 by default),
and passes `intMaxThread` to CPLEX as `Threads`, whose default 0 it
takes, as `CPXMILPSolver` does (since SMS++ 0.9.0; before, it ignored
it). A
deleted arc, to which `MCFBlock` gives a NaN cost, is loaded in the
`:MCFClass` with cost 0 and then deleted (since SMS++ 0.9.0; before, the NaN
cost was passed on, and the network simplex of CPLEX did not end on it).
Finally, `kNegCycl` of `MCFSolver<SPTree>` declares what the costs may be:
0 (the default) that no cost is negative, 1 that some are but no cycle
is, and 2 that there may be a negative cycle, which is found, and
reported as unbounded, only with this last value. In `MCFClass` the
tolerances are absolute, while the size they should have depends on the
magnitude of the data; hence, `dblRelAcc` and `dblFAccSol`, if positive,
are relative to the instance: $\varepsilon_c$ is `dblRelAcc` times
$\max_{ij} |c_{ij}|$ and $\varepsilon_x$ is `dblFAccSol` times the
largest finite capacity or absolute deficit (1 if there is none), both
computed again after each change of the data. By default `dblRelAcc` is
0, i.e., the absolute tolerance of the costs of `MCFClass` is kept, while
`dblFAccSol` is $10^{-12}$ (which gives way to a `dblAbsAcc` that is
set). In fact, the default absolute tolerance of the flows of `MCFClass`,
100 times the machine epsilon, is below the rounding of flows larger than
about 100, and made some feasible instances with fractional data look
infeasible.

*`MCFLemonSolver`.* The four `:Solver`s of [Recipe R1](R1-mcf.md#rec-R1)
wrap the min-cost flow algorithms of LEMON ([Dezső et al.
2011](Z-bibliography.md#ref-dezso2011)), in the version abLEMON; these
algorithms are compared in [Kovács
2015](Z-bibliography.md#ref-kovacs2015). In
`MCFLemonSolverNetworkSimplex` the parameter `kPivot` is the pivot rule
of the primal network simplex (0 the first eligible arc, 1 the best
eligible arc, 2 the best one in a block of arcs, the default, 3 a
candidate list, 4 an altering candidate list). In
`MCFLemonSolverCycleCanceling` the parameter `kMethod` chooses among the
cancelling of negative cycles found by Bellman-Ford of [Klein
1967](Z-bibliography.md#ref-klein1967) (0), and the minimum mean cycle
cancelling (1) and the cancel-and-tighten (2, the default) of [Goldberg
and Tarjan 1989](Z-bibliography.md#ref-goldberg1989). Cancel-and-tighten is
faster in theory and, usually, in practice. In `MCFLemonSolverCapacityScaling`
the parameter `kFactor` (at least 2, default 4) is the factor of the
scaling of [Edmonds and Karp 1972](Z-bibliography.md#ref-edmonds1972).
`MCFLemonSolverCostScaling` is the cost scaling of [Goldberg and Tarjan
1990](Z-bibliography.md#ref-goldberg1990) in the implementation of
[Goldberg 1997](Z-bibliography.md#ref-goldberg1997). Its parameter
`kMethod` chooses the push (0), augment (1) or partial augment (2)
operations. Its default 3 takes the last one when the capacities
and the deficits are given as they are and the second one when they are
scaled. When `intMaxSol` is larger than 1, all four also give other
flows and other potentials. Other flows are chosen by `kKBest`: with 0,
the default, they come from the cycles of least reduced cost from the
optimal vertex. With 1 they are the $k$ best vertices in order,
found exactly when the data are integer by the partition of [Lawler
1972](Z-bibliography.md#ref-lawler1972), and otherwise by the ranking of
[Murty 1968](Z-bibliography.md#ref-murty1968). Other potentials are
chosen by `kPotMethod`: 0, the default, by the trees of shortest paths from and
to each node, 1 by the pivots of the dual simplex from the optimal
vertex.

*`MMCFBlock` and `MMCFNetworkDesignBlock`.* The first represents the
linear Multicommodity Min-Cost Flow problem
$\min \{ \sum_k c^k x^k : E x^k = b^k ,\ 0 \leq x^k \leq u^k\ (k \in K) ,\
\sum_k x^k_{ij} \leq u_{ij}\ ((i,j) \in A) \}$ in one of its two natural
structures, chosen by `set_structure()` (or by the `Configuration` of its
static `Variable`s). With 0, the default, there is one `MCFBlock` per
commodity, and the `MMCFBlock` holds the mutual capacity constraints,
whose Lagrangian relaxation is the flow relaxation. With 1 there is one
`BinaryKnapsackBlock` per arc, whose items are the flows of the
commodities on the arc scaled by their individual capacities, and the
`MMCFBlock` holds the flow conservation constraints, whose relaxation is
the knapsack relaxation. With fixed costs on the arcs, each knapsack also
has the binary design variable of its arc. With the value 1, the
`Configuration` of its static constraints adds the strong forcing
constraints $x^k_{ij} \leq \bar u^k_{ij} y_{ij}$ wherever there are
design variables, which tighten the continuous relaxation at the cost of
$|K||A|$ rows. Both relaxations, and the role of these constraints in
them, are those of [Crainic et al.
2001](Z-bibliography.md#ref-crainic2001). In turn, the
`MMCFNetworkDesignBlock` represents the fixed-charge network design problem on the same data, in
which the arcs open ($y_{ij} = 1$) are those that can carry flow, at the
fixed cost $F_{ij}$ (cf. [Gendron et al.
1999](Z-bibliography.md#ref-gendron1999)). Since SMS++ 0.9.0, it may
also have a budget $\sum_{ij} y_{ij} \leq K_A$ given by `set_budget()`.
Its formulation is one of four, chosen by the `Configuration` of its
static `Variable`s. With 0 (`kMonolithic`, the default), it is the whole
problem with the `MMCFBlock` in the flow structure as sub-`Block`, e.g.,
for a `:MILPSolver`. With 1 (`kBenders`), it has only $y$ and the
epigraph variable of the cost of the flows, whose Benders cuts are
separated by `generate_dynamic_constraints()` out of a copy of the
`MMCFBlock` with slack arcs; these cuts are valid by weak duality
whatever the accuracy of its `:Solver`. With 2 (`kSeparable`, since
SMS++ 0.9.0), it is the reformulation of [Frangioni et al.
2024](Z-bibliography.md#ref-frangioni2024) with a copy $z$ of $y$, one
sub-`Block` per arc and one with the $y$. Relaxing the flow conservation
and the copy constraints then separates the problem into a small MILP
per arc and one over the $y$. With 3 (`kArc`, since SMS++ 0.9.0), it is
the `MMCFBlock` in the knapsack structure, whose Lagrangian relaxation of
the flow conservation constraints is one binary knapsack per arc.

*`MMCFMaxMinSolver`.* A `:Solver` of `MMCFBlock` (since SMS++ 0.9.0)
that computes the max-min fair rates of the pairs of an origin and a
destination of the commodities, each commodity having one origin or one
destination. It runs the exact sequence of linear programs of
[Danna et al. 2012](Z-bibliography.md#ref-danna2012) (`intSearch` chooses
the linear or the binary and linear algorithm). All the linear programs are
the same `Block`, built once out of the slack copy of the `MMCFBlock`
without `Variable`s of its own, so that a `LagrangianDualSolver` can
decompose it. The slack copy (`MMCFBlock::get_slack_copy()`) adds a hub
node $z$ and the arcs $v \to z$, open to the commodities of which $v$ is an
origin, and $z \to v$, open to those of which $v$ is a destination, i.e.,
$2Kn$ slack flow variables rather than one per pair and commodity; the
slack of the pair $(o, d)$ is the flow on $z \to d$ if its commodity has
one origin, on $o \to z$ otherwise. A pair is frozen by changing the bound
of its slack arc and the right-hand side of its row, and each program is solved by the
`CDASolver` of the `BlockSolverConfig` named by `strInnerBSC`. A result
of low precision of this `CDASolver` is used only if its bounds
$\underline{v} \leq v \leq \bar v$ on the value $v$ satisfy $\bar v -
\underline{v} \leq \varepsilon \max\{ 1 , |\underline{v}| \}$, where
$\varepsilon$ is `dblLevelTol` (default $10^{-6}$). After each program,
the commodities whose row has a dual larger in absolute value than
`dblFreezeTol` (default $10^{-6}$) times the largest one among the rows
not yet frozen are frozen (since SMS++ 0.9.0; the threshold was absolute
before), or the one of largest absolute dual if there is none. The duals of
these rows sum up to 1, and a solution in the relative interior of the
optimal face (an interior point method without crossover, a
`LagrangianDualSolver`) shares that among all the pairs at the level, so
that with thousands of them an absolute threshold froze one pair per
program. They are frozen at the level that the primal solution certifies
(since SMS++ 0.9.0): its flows, divided by their largest ratio $\rho \geq
1$ to the capacities (mutual and individual), give each pair $(D_h -
s_h)/\rho$, and the level is the smallest of these over the pairs not yet
frozen if it differs from the value $t$ of the program by more than
`dblLevelTol` times $\max\{ 1 , t \}$, and $t$ otherwise, as with a
simplex method. An inexact `CDASolver` (e.g., an interior point method
without crossover) thus does not freeze the pairs above the level, which
would make the excess sum up from one program to the next until one is
empty, although it may still end a program with low precision and bounds
too far apart, or with a solution in which a frozen pair loses more than
`dblLevelTol` times $\max\{ 1 , D_h \}$. Then the same program is solved
by the `Solver` of the `BlockSolverConfig` named by `strFallbackBSC` (e.g.,
a dual simplex), if there is one, and the pairs are frozen by its duals
(since SMS++ 0.9.0); if the rates of the frozen pairs are not routable each
is lowered by `dblLevelTol` times $\max\{ 1 , \mathrm{rate} \}$, for
the programs that follow too, and `compute()` returns `kLowPrecision`.
Without `strFallbackBSC` `compute()` fails, as before. `get_level_gaps()`
gives by how much the level is below $t$, and `get_level_closings()` which
levels were closed by the program of `strFallbackBSC`. The same `CDASolver` solves all the programs, each
one starting from the solution of the previous one. With `intScratch` 1,
instead, each program is solved by a new `CDASolver` made out of the same
`BlockSolverConfig`, which loads the `Block` as it is and starts from
scratch; the programs and the rates are then the same, and only the work
of the `CDASolver` changes, which makes this the reference against which
the re-optimization is measured. With `intSearch` 2 each level is
found instead by Lagrangian duality on the capacities alone. For a level
$t$, the pairs not yet frozen ask $r_h(t) = \min\{ t , D_h \}$ and the
frozen ones their rate $\bar s_h$; the demand $V(t)$ that the slack copy
alone cannot send (its slack arcs costing 1, the other arcs 0, the hub
uncapacitated) is zero exactly up to the level $t^*$, and the
`CDASolver` is registered to the copy. Given multipliers $\mu \geq 0$ of
the capacities $\kappa$ and the potentials $\pi$ of the `MCFBlock`s of
the copy, each pair $h$ has $w_h$, the difference of the potentials of its
origin and of its destination taken between 0 and 1, a lower bound on
$\min\{ 1 , \delta_h(\mu) \}$, with $\delta_h(\mu)$ the length of its
shortest path with lengths $\mu$, so that
$\ell_\mu(t) = \sum_h r_h(t) w_h - \kappa^\top \mu \leq V(t)$ (the dual
bound of the max concurrent flow of [Shahrokhi and Matula
1990](Z-bibliography.md#ref-shahrokhi1990)) and the root of $\ell_\mu$ is
an upper bound $t_{hi}$ on $t^*$; the Newton (Dinkelbach) method from the
right, which moves to the root of the multipliers of the current $t$,
ends in finitely many steps when these are optimal ([Dinkelbach
1967](Z-bibliography.md#ref-dinkelbach1967)). The lower bound $t_{lo}$
comes from the primal solution of the `CDASolver`, whose flows, divided by
the largest ratio $\rho \geq 1$ between the load of an arc and its
capacity, are feasible, and the level is certified when $t_{hi} - t_{lo}
\leq$ `dblLevelTol` $\max\{ 1 , t_{lo} \}$. The multipliers of $t_{hi}$
then bound the rate of each pair $h$ that is not frozen, in every
solution that gives at least $t_{lo}$ to these pairs, by $t_{lo} + (
\kappa^\top \mu - \sum_{k \in F} \bar s_k w_k - t_{lo} \sum_{k \in U'}
w_k ) / w_h$, with $F$ the frozen pairs and $U'$ the others, and the pairs
whose bound is within `dblFreezeTol` $\max\{ 1 , t_{lo} \}$ of $t_{lo}$
are frozen there; if none is, the multipliers of $t_{hi}$ being those of
a step at a larger $t$, one more step is done at $t_{hi}$ (since SMS++
0.9.0), and `compute()` fails if still none is; with an exact level
this is the rule of [Nace et al.
2008](Z-bibliography.md#ref-nace2008), a pair being blocked when each of
its paths crosses an arc of positive price, which is the water-filling of
[Radunović and Le Boudec 2007](Z-bibliography.md#ref-radunovic2007) if the
multipliers have maximal support, and otherwise a later level has the
same value and freezes the others. Any multipliers give a valid bound, so
that a step that ends with `kLowPrecision` is used as well, as that of a
bundle method near $t^*$, where $V(t) = 0$ leaves no relative accuracy. A
`LagrangianDualSolver` that relaxes the mutual capacity constraints of the
copy has one uncapacitated `MCFBlock` per commodity as component, solved
by `MCFSolver<MCFSimplex>` (the arcs closed to a commodity rule out
`MCFSolver<SPTree>`), and its `BundleSolver` with `intFrcLstSS` 1 leaves
the components evaluated at the multipliers that it returns, so that
their potentials are the distances that the bound needs. The battery
`batch-mmf` of the suite `MMCFBlock` of `tests` compares all of these with
the exact rates on small instances of NCFlow, which `tools/ncflow2nc4.py`
of the module converts, the Newton method with HiGHS and with the
Lagrangian decomposition of the capacities whose master problem is solved
by `BDMinQuadSolver`.
The steps of this Newton method can be inexact (since SMS++ 0.9.0; all the
parameters are 0 by default, the exact method above). With `dblNewtonAcc`
$\alpha$ each step asks the `CDASolver` for an accuracy proportional to
$\alpha$, `dblLevelTol` and the weight of the best certificate, and with
`dblNewtonSigma` $\sigma \in (0, 1)$ it gives it the cutoff $L_j = 2 \cdot
10^{-9} \max\{ 1 , 2 \sum_h \tilde d_h \}$ and the margin `dblCutOffGap`
$(1 - \sigma)/\sigma$ of `BundleSolver` ([§19.3](19-nondifferentiable.md#sec-19-3)),
so that the step stops at a certificate $\ell_\mu(t_j) > 0$ worth about
$\sigma$ times what the model predicts. A certificate is used only if
$\ell_\mu(t_j)$ agrees with the dual value `get_lb()` within $(4 \cdot
10^{-9} + \epsilon_c) \max\{ 1 , s \}$, $s = \kappa^\top \mu + \sum_h
\tilde d_h w_h$, with $\epsilon_c$ the `dblRelAcc` of the `CDASolver` as
configured plus the largest one of the `Solver`s of the components, both
values being computed by them at the same multipliers only up to their
accuracy; after a stop at the cutoff $L$ the tolerance also has $g |
\ell_\mu(t_j) - L |$, $g$ the `dblCutOffGap` the `CDASolver` used, within
which its bound is that of the multipliers (since SMS++ 0.9.0;
`get_rejected_certificates()` counts the others). The last
`intNewtonArchive` certificates are kept: each level starts from the
lowest of their roots, a pair is frozen if any of them freezes it, and a
level is closed only once some pair is frozen. A step with no progress is
repeated at most `intNewtonRetry` times and followed by at most
`intNewtonBisect` bisection steps; a level whose budgets are spent fails
(`intNewtonClose` 0), is closed at its lower bound with `compute()`
returning `kLowPrecision` (1), or is closed by the linear program of the
linear algorithm given the frozen pairs (2), solved by the `Solver` of
`strFallbackBSC`, which `get_level_closings()` reports. `max_level()`
solves that program with any pairs fixed, and with it `MMCFMaxMin_test
-k` checks every level of a run against its max-min value.

*`UCBlock`.* This `Block` represents the Unit Commitment problem of a
power system over $T$ instants, and its sub-`Block`s are the units (all
`:UnitBlock`s, cf. the table of [§D.1](D-concept-block-map.md#sec-D-1)) and
the networks. The
`UCBlock` itself holds the rows that link them (the balance of the injections and the
reserve, inertia and pollutant requirements), which the model page of its
Doxygen describes in full. For a `ThermalUnitBlock`, the
`Configuration` of the static `Variable`s is an `int` $w_f$ coded bit by bit, whose part
$w_f \,\&\, 7$ chooses among seven formulations of the same schedules.
With 0 it is the three binaries (3bin) one, with the variables and the
logical rows of [Garver 1962](Z-bibliography.md#ref-garver1962) and the
ramp rows of [Arroyo and Conejo 2000](Z-bibliography.md#ref-arroyo2000)
and [Carrión and Arroyo 2006](Z-bibliography.md#ref-carrion2006). With 1,
the default, it is the T formulation of [Knueven et al.
2020](Z-bibliography.md#ref-knueven2020), with the minimum up and down
time rows of [Rajan and Takriti 2005](Z-bibliography.md#ref-rajan2005)
and the ramp rows of [Damcı-Kurt et al.
2016](Z-bibliography.md#ref-damcikurt2016). The values 2, 3 and 4 give
the pt, DP and SU formulations of [Bacci et al.
2024](Z-bibliography.md#ref-bacci2024), which describe a schedule as a
path in the graph of the runs on and off of the unit of [Frangioni and
Gentile 2006b](Z-bibliography.md#ref-frangioni2006b), and 5 and 6 the SD
and SUSD formulations of [Bacci et al.
2021](Z-bibliography.md#ref-bacci2021) (7 is refused). A negative value, or
a bit that neither `ThermalUnitBlock` nor a derived class reads, is
refused with an exception (since SMS++ 0.9.0).
With the bit 8 (`PCuts`), the perspective reformulation of the quadratic
cost is added ([Frangioni and Gentile 2006a](Z-bibliography.md#ref-frangioni2006a),
[Frangioni et al. 2009](Z-bibliography.md#ref-frangioni2009)). Its cuts
$z \geq 2 \check p\, p - \check p^2 y$, tangent to the perspective of
$p^2$ at the point $\check p = \hat p / \hat y$, are separated by
`generate_dynamic_constraints()` when the violation of $z y \geq p^2$ is
larger than $\delta$ (default $10^{-7}$) relative to its size and the
commitment $\hat y$ is larger than $\varepsilon$ (default $10^{-6}$).
Both values are read from the slot `dynamic_constraints` of the
`BlockConfig` (a `SimpleConfiguration<double>` for $\delta$, or one of a
pair for $\delta$ and $\varepsilon$; cf. the example of
[§11.7](11-configuration.md#sec-11-7)). Also, the bit 16 (`ZWCont`) makes the
start-up and shut-down variables continuous in $[0,1]$, which does not
change the optimum but may change the behavior of a `:Solver`. Finally,
the bit 262144 (`TRes`), with the T formulation only, puts the
spinning reserves in the rows that bound the active power, and therefore
tightens the continuous relaxation. A unit whose data have start-up tiers
(since SMS++ 0.9.0) pays more for a start-up the longer it has been off: a
start-up at $t$ after $d$ instants off costs $c^{su}_t + \kappa_{s(d)}$,
$s(d)$ being the last tier whose delay $L_s$ is at most $d$, the tiers
having increasing delays and nondecreasing costs. The pt, DP, SU, SD and
SUSD formulations pay the tier on the arc of the off run, which knows its
duration, while 3bin and T pay it by the matching variables of [Knueven et
al. 2020b](Z-bibliography.md#ref-knueven2020b), one for each shut-down and
each start-up less than $L_S$ instants after it, or, with the bit 8388608
(`SUTypes`), by the start-up type indicators of [Morales-España et al.
2013](Z-bibliography.md#ref-moralesespana2013), one for each tier and
start-up, fewer variables and a weaker continuous relaxation; both are
exact because the costs are nondecreasing, which the data and the setter
`set_startup_tier_costs()` check. In 3bin and T the cost of the last tier
is on the start-up variables, hence it changes only by the setter, and not
through the `Objective`, nor through the coefficient of a matching
variable before the horizon in the last tier, which is refused. A change
through the `Objective` that the setter would refuse is refused before
anything changes, and the `Objective` gets its coefficients back. Of
course, the strength of the relaxation does not tell the time of a
`:MILPSolver`: on a `NuclearUnitBlock` of 48 instants with the default
rows of its rules, T with the matching variables and no Perspective Cuts
took Gurobi over 100 seconds, against a few with `SUTypes` or with
`PCuts`. The bit 16777216 (`DPRestr`, since SMS++ 0.9.0) makes the DP
formulation restricted, i.e., it begins with the arcs of two paths of the
graph, that of the minimum commitment and that of the unit always on, and
`generate_dynamic_variables()` adds those of the path of each schedule it is
given, with their powers and their rows; it requires the DP formulation, and
it is refused with start-up tiers and, in a `NuclearUnitBlock`, with the rows
of its run rules. Among the networks, `DCNetworkBlock` writes the DC flows in
the KIRCHHOFF formulation (the default), or in the PTDF and CYCLE ones of
[Hörsch et al. 2018](Z-bibliography.md#ref-horsch2018), all with the same
optimal value. `ACNetworkBlock` adds by default the strengthened
second-order cone relaxation of [Coffrin et al.
2016](Z-bibliography.md#ref-coffrin2016). In turn, `OTSNetworkBlock` is
the Optimal Transmission Switching of [Fisher et al.
2008](Z-bibliography.md#ref-fisher2008), with four big-M forms of the
voltage law of an open line.

*`NuclearUnitBlock`.* A `ThermalUnitBlock` whose
output may change only by modulations, i.e., runs of bounded length of
steps in one direction, all but the last at the full ramp, separated by a
stability time. At most a given number of modulations, start-ups and deep
decreases is allowed per day, and of start-ups per week (since SMS++
0.9.0); with power bands, each modulation crosses exactly one boundary
between two bands. In the same `int`, the bits 8 to 11 (since SMS++ 0.9.0, as
the bits 12 to 17, 19 to 22 and 25 below) choose the formulation of these
rules, as $256 k$ for its code $k$ from 0 to 9. The default is F1 (0),
which the bits `TightRules` 32 and `TightRamp` 64 strengthen and,
with `TightRules`, `TightCuts` 128 separates. F0 has the indicators of the
states of the modulations, while F2 writes the modulations as the status
of a second unit nested in the instants on of the real one, whose rows are
thus those of [Garver 1962](Z-bibliography.md#ref-garver1962), [Rajan and
Takriti 2005](Z-bibliography.md#ref-rajan2005) and [Queyranne and Wolsey
2017](Z-bibliography.md#ref-queyranne2017). F3a is F2 with the ends of the
modulations projected out, and F4 has the runs of the modulations. F5, F6
and F7 are the flows on the graph of the labels of the dynamic program, as
the path formulations of [Bacci et al.
2024](Z-bibliography.md#ref-bacci2024) are for a thermal unit. F5 is without
the counters of the day, F6 with them, and F7 with the output restricted to a
finite set as in [Guan et al. 2018](Z-bibliography.md#ref-guan2018). The
labels of F5 and F6 count the steps of a modulation also where the
longest modulation cannot bind, so that their relaxations are at least as
tight as that of F2. Finally, F2A
is F2 with the flow on the automaton of the modulations with the counters
of the day, and JZ has the big-M rows of [Jenkins et al.
2018](Z-bibliography.md#ref-jenkins2018). The bit `BandConfig` (524288)
turns F2 into F3b, which keeps and moves the band of the output by
configurations. All of them describe the same schedules (F7 with a cost
linear in the output) on top of any formulation of the thermal part, and
differ in their size and in the strength of their continuous relaxation.
In F2, F3a, F4 and F2A the output after and before each move is bounded by
the cases of the move, which gives the convex hull of the cases in the
outputs of two consecutive instants, but where a ramp exceeds the span of
the outputs or a case is empty (since SMS++ 0.9.0); the stability after a
start-up longer than the minimum up time is written by the rows that go
back to the start-up, $m_t + \sum_{k=j+1}^{\min\{t,j+\tau^+\}} w_k \leq
u_j$, in place of the cliques, in every compact formulation and in F1
(since SMS++ 0.9.0).
With F2, F3a, F3b and F2A, the bit `TightCuts` separates as lazy
constraints the rows of the stability and of the longest modulation.
Since these rows are part of the description of the schedules, a
`:MILPSolver` has then to separate them also at its integer solutions.
The other bits (12 to 17, 20 to 22 and 25) add or replace families of rows
(bit 25, `F1Strong`, since SMS++ 0.9.0, writes in F1 the stability after a
start-up by the turn-on row of each instant, which is exact with the rows
that go back to the start-up, and bounds the starts of the modulations
from above where they exist; it is off by default),
or make continuous the starts and the ends of the modulations but for the
ends at the horizon (bit 22),
each with the formulations listed with it in the Doxygen of
`NuclearUnitBlock::generate_abstract_variables()`; a bit set with a
formulation it does not apply to, as a code above 9, throws an exception.

*The dynamic programming `:Solver`s of UCBlock.*
`ThermalUnitDPSolver` solves a `ThermalUnitBlock` exactly by the dynamic
program of [Frangioni and Gentile 2006b](Z-bibliography.md#ref-frangioni2006b)
on the acyclic graph whose nodes are the instants at which the unit
starts up or shuts down, with an economic dispatch solved for each run
on. Its parameters are `intParMinN` (768 by default, the shortest
horizon on which the dispatches are solved in parallel; cf.
[§17.5](17-parallel.md#sec-17-5)), `intBoundPrune` and `strAStarScheme`
(both since SMS++ 0.9.0). With `intBoundPrune` 0, the default, all the dispatches are solved and
the shortest path is computed in topological order. With 1 the graph is
searched in the same order as in a branch-and-bound, and with 2 by a
best-first search in the order of $\Lambda(v) + h(v)$. Here $\Lambda(v)$
is the cost of the best path from the source to $v$ found so far, and
$h(v)$ that of the shortest path from $v$ to the sink with each dispatch
replaced by the sum over its instants of the least cost of an instant.
On a `ThermalUnitBlock` $h$ costs $O(T \log T)$ rather than a scan of
the $O(T^2)$ arcs, since the bound of most arcs is a term of the head
minus one of the tail, and its value is that of the scan bit for bit
(since SMS++ 0.9.0).
This $h$ is consistent, and since it accounts for the minimum up and down
times but not for the ramps, it is strengthened by the cost-to-go of the
relaxation that keeps the ramps and drops those times. At an instant at
which a reserve is rewarded, this relaxation bounds the band of the
reserves either by a fixed tent or, splitting the range of the power into
intervals, by the ramp terms of each of them, as many as
`intWCtgIntervals` says (since SMS++ 0.9.0): 0, the default, $\lfloor T
/ 8 \rfloor$ from $T = 128$ on and the fixed tent below, $K > 0$ $K$
intervals at every horizon, $-1$ the fixed tent at every horizon and a
value below $-1$ no cost-to-go at all, so that $h$ is the shortest path
alone and no dispatch is stopped by the cost-to-go (nor by the one with the
multipliers of bit 1 of `intBoundLag` below, which is built only with it);
each choice changes the work only, not the value nor the schedule. A node whose bound exceeds
the cost of the best schedule found is not expanded, and the dispatch of
an expanded node is stopped as soon as its bound does. The scheme is the
bounding of a dynamic program by a lower bound and an incumbent of [Morin
and Marsten 1976](Z-bibliography.md#ref-morin1976); the bound, the stopping
rule and the proof that the value and the schedule are those of
`intBoundPrune` 0 are specific to this graph, and given in the Doxygen of
the class. The best-first search is chosen by the name in `strAStarScheme`
among the A* of [Hart et al.
1968](Z-bibliography.md#ref-hart1968) (`"astar"`), the batch A*
(`"batch"`, the default), the hash distributed A* of [Kishimoto et al.
2009](Z-bibliography.md#ref-kishimoto2009) (`"hda"`), a farm (`"farm"`)
and its synchronous form, the K-best-first search of [Felner et al.
2003](Z-bibliography.md#ref-felner2003) (`"kbfs"`). In the batch A*,
the `:Solver` expands the 8 nodes of least bound at once on its pool,
which gives the same nodes whatever the threads. With `intMaxThread` 1,
or on a horizon shorter than `intParMinN`, every scheme is A*. All the
schemes give the same value and schedule, while `"hda"` and `"farm"` may expand different nodes
from one run to the next. `ThermalUnitExtDPSolver` solves the same
problem by the dynamic program on the length of the current run of
[Wuijts et al. 2021](Z-bibliography.md#ref-wuijts2021), whose states are
convex piecewise quadratic functions of the output, pruned by domination
and by bounds. Its parameters are all since SMS++ 0.9.0. The first,
`intDomination` (default 1), lets a state be
dominated also by one of a run that reaches the minimum up time no later,
which is our extension (0 is the rule of the paper, i.e., domination only
by a run past the minimum up time). Also, `intTrimDomination` (default 0)
removes the part of the domain of a state where another one is not
larger. `intBoundPrune` (default 1) removes the states that no
completion can take below a feasible schedule. The bounds are controlled
by `intWCtg` (0 none, 1 the default, the cost-to-go of the relaxation
that keeps the ramps, 2 also one per label for a `NuclearUnitBlock`),
`intWCtgMinStates` (default 4) and `intCBMinStates` (default 0).
Since SMS++ 0.9.0, `intWCtgIntervals` gives the intervals of the band of
the reserves in that cost-to-go with the values of the parameter of the
same name of `ThermalUnitDPSolver` above, its default being $-1$, the
fixed tent at every horizon, and a value below $-1$ no cost-to-go at all,
as `intWCtg` 0. With `intBoundLag` and `intBoundLagSteps`, also since
SMS++ 0.9.0 and with the defaults of `ThermalUnitDPSolver`, a state of a
unit with no labels is removed by the Lagrangian bound of its completion
as well, with the same rows and multipliers: the smaller of the cost of a
run that goes on, made of the least cost of each instant in its role in
the run (first, inside, last, alone) with the term of the next row in the
output of the state, and of the shut-down of the state at the next
instant, which the bound has to cover, since the shut-down of a state is
read after its bounding. Bits 0 and 2 ask for this same test, while bit
1, the cost-to-go with the multipliers of `ThermalUnitDPSolver`, is
ignored. With the multipliers at 0 the bound, which `intCBRoles` 1 (since
SMS++ 0.9.0, 0 by default) uses alone, is not smaller than the one of
`intCBMinStates`, since the start-up and shut-down limits make the boxes
of the first and of the last instant of a run smaller; the multipliers are
moved at each call as in `ThermalUnitDPSolver`, on the bound from the
initial state, and kept until the data are loaded again or the initial
state or the fixings change. None of the three changes the value, and
with a log the line of a run gives the seconds of the bounding of the
states (`bounds time`), of the building of the cost-to-go (`bounds W
time`) and of the ascent (`bounds LAG time`), as in `ThermalUnitDPSolver`.
With `intMaxSol` larger than 1 (since SMS++ 0.9.0),
`ThermalUnitExtDPSolver` also gives, after the optimal schedule, up to
`intMaxSol` - 1 others, the backtracks of the other states at the last
instant in increasing order of their value, each feasible, as a
`LagBFunction` asks for further linearizations. Note
that `intBoundPrune` has the same name in the two `:Solver`s, but neither
the same meaning nor the same default. In `ThermalUnitDPSolver` it
chooses the order of the search (0 meaning no search by bounds), in
`ThermalUnitExtDPSolver` whether the states are removed by bounds at
all. Hence, a `BlockSolverConfig` that attaches both has to set it for
each of them. With start-up tiers (since SMS++ 0.9.0),
`ThermalUnitDPSolver` prices each start-up by the duration of the off run
of its arc, while `ThermalUnitExtDPSolver` keeps the off states by their
duration from the minimum down time $\tau^-$ to $\min\{ L_S , T - 1 +
\max\{ -\tau_0 , 0 \} \}$, the cold delay $L_S$ if the horizon reaches it,
the longer runs being all cold (a unit off since at least $L_S > T$
instants has at most $T - \tau^- + 1$ layers, the durations up to $T - 1$
and one for the cold start), and drops a layer that is not cheaper than a
younger one; the cost-to-go of both `:Solver`s and the completion bound of
`ThermalUnitExtDPSolver` charge each start-up the tier of its layer, an
off node of `ThermalUnitDPSolver` being bounded by the cost-to-go of the
layer 0 at the end of its minimum down time, hence all remain lower
bounds. `NuclearUnitDPSolver` and `NuclearUnitExtDPSolver` are the two
`:Solver`s on a `NuclearUnitBlock`, with the same parameters. Their nodes
or states also carry the label of the operating rules (the state of the
modulations and the counters of the day), and the moves between the labels
are those of the rules. They solve all the formulations of the rules
alike, since these describe the same schedules. The costs of the rules
that a decomposition writes in the `Objective` may be negative: the two
`:Solver`s are exact for any sign, and so are the rows of every
formulation, whether the deep decreases are counted at every instant or
once per downward modulation, the rows (70) bounding them from above too
(since SMS++ 0.9.0). Of course, with the labels the search by bounds of
`NuclearUnitDPSolver` still gives the value of `intBoundPrune` 0, but its
schedule may be another one of the same value, since the on nodes
dominated by another one of the same instant make the ties go otherwise.
Both have `dblDomEps` (0 by default, since SMS++ 0.9.0): with $\varepsilon
> 0$ the domination of the states also removes a state when another one is
not larger than it plus $\varepsilon / T$, the schedule found costs at
most the optimum plus $\varepsilon$, and `get_lb()` is its value less, at
each instant at which a state has been so removed, the largest excess over
it of the state that removed one there, at most $\varepsilon / T$.
`dblDomAcc` takes as $\varepsilon$ a share of the accuracy that the caller
asks (`dblAbsAcc`, `dblRelAcc`), e.g., a `LagBFunction` on behalf of the
bundle method; either accuracy is enough, as in the `:MILPSolver`s, so the
larger of the two is taken, the relative one on the value of the last run.
In `ThermalUnitExtDPSolver`, `intDomPieces` 1 also spends the error on the
pieces, replacing a value function by a convex majorant within
$\varepsilon / T$ with fewer pieces as in [Burkard et al.
1991](Z-bibliography.md#ref-burkard1991), and `intUseCutOff` 1 bounds the
states by `dblUpCutOff`, the `Solver` returning `kCutOff` when no schedule
is as good; all three are off by default. When no schedule of the last run
is an incumbent, `ThermalUnitExtDPSolver` builds one from the initial
state by a forward pass guided by its cost-to-go, as soon as the latter is
built. The search by bounds of `ThermalUnitDPSolver` may start with an
incumbent too (since SMS++ 0.9.0), the least of those that three parameters,
all 0 by default, ask for: `intUseCutOff` 1 takes `dblUpCutOff`, the
`Solver` returning `kCutOff` when no schedule is as good, as above;
`intUseEstimate` 1 takes the upper end of the estimate of
`set_value_estimate()` ([§6.4](06-solver.md#sec-6-4)), made weaker by the
accuracy of the `Solver` as in `MILPSolver`; bit 0 of `intIncumbent` takes
the cost at the current data of the schedule of the last call, on a
`ThermalUnitBlock` with no labels, until the graph is made again (a change
of the initial state or of the fixings). With an incumbent above the optimum
the value and the schedule are those without it, since the nodes of an
optimal path are not removed; one below it, i.e., a wrong estimate, leaves
no schedule within it, and the search is then made again without it. With
`intReuse` $K > 0$ (since SMS++ 0.9.0, 0 by default), on a
`ThermalUnitBlock` with no labels, the `:Solver` also keeps, from each of
its last $K$ calls, the cost of the power of the arcs whose dispatch the
search has solved exactly, with the prices of that call, and the bound $h$
of each node in that search; at the next call, the bound of such an arc is
also that cost, or for an arc $(v, w)$ whose dispatch is not known
$h(v) - h(w)$ less its fixed part ($h$ being consistent, until the fixed costs
change), plus the least change of the cost of the power from those prices to
the current ones, over the output of each of its instants in the box that
the start-up and shut-down caps and the ramps from the initial power leave,
lowered by the rounding, while the fixed part of the arc is exact. The bound
is valid whatever the change, and the closer the prices the more nodes it
removes, as between the iterations of a
Lagrangian dual. Bit 1 of `intIncumbent` takes as incumbent the best path on
the same costs raised by the largest change, the cost of a schedule or more.
The costs kept are dropped when the graph is made again or the quadratic
term changes. With `intBoundLag` (since SMS++ 0.9.0, 0 by default) the
bounds of the search also use the Lagrangian relaxation of the rows of the
band and of the ramps inside an on run, $r_t + p_t - p_{t-1} \le
\Delta^+_t$ and $r_t - p_t + p_{t-1} \le \Delta^-_t$, with one pair of
multipliers $\mu_t \ge 0$ per instant shared by all the arcs: bit 0 raises
the bound of each arc of an on node to the Lagrangian bound of its run, a
sum of least costs by instant in which the multipliers shift the linear
term and the costs of the reserves; bit 1 adds the cost-to-go of the
relaxation that keeps the ramps computed with the same multipliers, whose
larger value is taken; bit 2 also stops a dispatch when the Lagrangian
bound of the rest of its run, from the instant reached, exceeds the
incumbent. The multipliers are moved at each call by `intBoundLagSteps`
(10 by default) steps of AdaGrad on the bound of the source, starting
from those of the last call, and dropped with the costs of `intReuse`; every
choice is a lower bound whatever the multipliers, so that the value and the
schedule remain those of `intBoundPrune` 0, and both parameters are
ignored with `intBoundPrune` 0. With `intSweepDom` 1 (since SMS++ 0.9.0,
0 by default), on a `ThermalUnitBlock` with no labels and with one node
expanded at a time (`intBoundPrune` 1, or 2 by `strAStarScheme` `astar` or
with one thread), the dispatch of an on node $i$ stops at an instant $k$
where the state $\Lambda(w) + z_{w,k}(p)$ of the dispatch of another on
node $w$ of the same search, $\Lambda$ being the label and $z_{w,k}(p)$
the least cost of the run of $w$ up to $k$ with the power $p$ there, is
below its own by more than the rounding of the search on its whole domain,
provided every shut-down after $k$ allowed to the run of $i$ is allowed to
that of $w$. The states are taken only before the first instant fixed off,
they are emptied at every search, a dispatch stopped is made again when
its label decreases, and the arcs it leaves unknown are not taken as
infeasible by `intReuse`; with `dblDomEps` $\varepsilon > 0$ the margin
grows by $\varepsilon / T$ and `get_lb()` subtracts the error, as for the
labels, while with 0 the value and the schedule are those of
`intBoundPrune` 0. With a log, the line of a search by bounds
gives the seconds of all its bounds (`bounds time`), of which those of the
building of the cost-to-go (`bounds W time`, with the one with the
multipliers), with `intBoundLag`, of the ascent of the multipliers
(`bounds LAG time`), and with `intSweepDom` the dispatches stopped by it
(`sweeps dominated`). `ThermalUnitExtDPSolver` has `intUseEstimate` as well, which
bounds its states as `intUseCutOff` does, with the same rule when no
schedule is within it. Both count, as `MILPSolver` does, the calls that the
estimate has limited and those made again without it
(`get_num_estimate_limits()` and `get_num_estimate_retries()` of
`ThermalUnitDPSolverBase`).
The `Solution` of the two nuclear `:Solver`s is the one of the
`NuclearUnitBlock` with the schedule written in its `Variable`, hence of
the same shape as those of the `Block`, and every `Variable` of the rules
travels in it, so that a convex combination of `Solution`s, as a
`LagBFunction` makes, satisfies the rows and costs the combination of the
costs. A deep decrease fixed to 1 is honored, keeping only the deep moves
at that instant (since SMS++ 0.9.0).

`BatteryUnitDPSolver` (since SMS++ 0.9.0) solves a `BatteryUnitBlock`
without the binary variables of the charge exactly, by a dynamic program on
the level: the cost of reaching each level is convex and piecewise linear,
the infimal convolution of the cost of an instant (the value function of
its LP in the energy it moves, with the reserves, the converter, the
reference schedule and any price that a `LagBFunction` writes in the
`Objective`) with that of the previous instant scaled by the standing loss.
The cyclic level is handled by the dual of the row that closes the cycle,
maximized by intersecting tangents, and a change of the coefficients of the
`Objective` resumes the recursion at the first instant whose price changed.
A unit with ramps, a design variable or the binary variables of the charge
is refused with an exception.

`ConversionUnitDPSolver` and `ConversionUnitExtDPSolver` (since SMS++
0.9.0) solve exactly a `ConversionUnitBlock` with no continuous design
whose ramps cannot bind. The cost of an instant at each position in a run
(inside it, at its start-up, last before its shut-down, alone) is the
minimum of the current prices over the vertices of the region of the
instant, read off the rows of the unit and enumerated once (at most
`intMaxVertices`, 1000 by default), and the commitment is then solved by
`ThermalUnitDPSolver` or by `ThermalUnitExtDPSolver`, respectively, on a
`ThermalUnitBlock` of unit power whose costs carry those values; the
parameters of the two `:Solver`s are those of the inner one, plus
`intMaxVertices`. Modules with no start-up or shut-down limit are split
into those on and those off before the horizon, and a binary or integer
design is chosen among the ends of its range. With a minimum up time of 1,
a run of one instant that costs more than the `ThermalUnitBlock` can say is
handled by a best-first branching on the commitment around it. A ramp row
is dropped if no vertex of the regions of two consecutive instants can
violate it at any transition of one module (on at both, a start-up, a
shut-down, off at both), which is exact, e.g., for the ramps of PyPSA-Eur
(one `p_nom` per hour); a ramp that can bind, a continuous design, a
quadratic cost with several generators, modules or reserves, and modules
with start-up or shut-down limits are refused with `std::logic_error`.

*`InvestmentBlock`.* Its `InvestmentFunction` is the value
$$
\mathcal F(x) = \sum_{i=1}^m \bigl( c_i (x_i - \bar x_i)^+
                + d_i (\bar x_i - x_i)^+ \bigr) + Q(x)
$$
of an investment $x$ in $m$ assets (units or lines of the `UCBlock`s of
its inner `Block`), where $\bar x_i$ is the installed quantity and $c_i$ and
$d_i$ are the costs of investing and of disinvesting one unit. Also, $Q(x)$
is the value that the first `Solver` of the inner `Block` gives once $x$ has
been written into it, through the setters and queries of the methods
factory ([Chapter 15](15-methods-factory.md#ch-15)). The inner `Block`
may be a `UCBlock`, a `TwoStageStochasticBlock` or an `SDDPBlock` of
them, and $Q$ is then an expected cost, a Lagrangian bound or the mean of
simulations, according to the `Solver`. If `intComputeLinearization` is
nonzero (the default), `compute()` also gives a linearization of
$\mathcal F$, made of the derivative of the investment cost and of the
derivatives of $Q$ read off the dual values of the inner `Block`. This
allows a `BundleSolver` to minimize $\mathcal F$. If
`strOutputFilename` (empty by default) is given, each evaluation appends
the investment and the value to that file. Also, the handlers of the
event `eAtTheBeginning` are called at the start of each `compute()`,
before the inner `Block` is solved; there `get_value()` and the estimates
give the infinite value of the sense and `has_linearization()` is `false`,
since the information of the previous `compute()` is not of the current
one (since SMS++ 0.9.0).
The parameters of the first `Solver` of the inner `Block` are set as those
of the `InvestmentFunction`, as for `LagBFunction`: `intMaxThread`,
`dblMaxTime` and the others of `ThinComputeInterface` by their name,
`intLPMaxSz` as `intMaxDSol`, and those of the `:Solver` itself by name;
they are kept and given to the `Solver` by `compute()`, so that they reach
one that comes after them or replaces the one they were given with, and
`compute( false )` at the same point solves the inner `Block` again when
one of them, or the inner `Block`, has changed, as `BendersBFunction` does
(since SMS++ 0.9.0). A dual value that the `Solver` does not write (that of
a component of a `LagrangianDualSolver` solved by a DP, say) is NaN, and a
linearization that reads it makes `compute()` return `kError` rather than
give a coefficient out of another evaluation. A `Modification` of the inner
`Block` is the shift that `FunctionMod::shift_of()` gives, with the global
pool kept when its linearizations stay below the function, and a changed
constant of an `Objective` inside is the exact shift; removing an active
`Variable` fixes its assets to 0, with the shift of their cost there. The
key `"UnitBlockConfig"` of the extra `Configuration` is the `BlockConfig`,
read from a file, of every `UCBlock` of the inner `Block`, whose extra
`Configuration` is the `BlockSolverConfig` of one copy of a replicated unit
(since SMS++ 0.9.0). The copy is solved alone, for the derivative where the
unit has fewer than `UCBlock::kMinReadCopies` ($10^{-6}$) copies and for the
coefficient of the copies in a feasibility cut, and its `Solver` has to solve
it as the unit is solved in the inner `Block` (e.g., its continuous
relaxation), which a `LagrangianDualSolver` cannot do, since the `Block` of
the copy has a nonempty `Objective`; without the key, neither can be
computed, and `compute()` returns `kError`.
Also, `set_global_lower_bound()` and `set_phase_one()` are those of
`BendersBFunction` (both since SMS++ 0.9.0).

*`TwoStageStochasticBlock`.* This `Block` holds the extensive form of the
two-stage program $\min\{ c^\top x + \sum_s p_s Q(x, \xi_s) : x \in X \}$
of [Birge and Louveaux 2011](Z-bibliography.md#ref-birge2011), i.e., one
copy of the inner `Block` per scenario, with the probability $p_s$ as the
weight of its `Objective`, plus the non-anticipativity constraints, its
static constraints, which tie the here-and-now `Variable`s of the copies.
These take one of two forms, chosen by the `SimpleConfiguration<int>`
`f_static_constraints_Configuration` of its `BlockConfig`: the anchor form
$x^0 = x^s$ with bit 0 at 0, the default (since SMS++ 0.9.0; before, the
sequential one was), and the sequential form $x^{s-1} = x^s$ with bit 0 at 1
(before SMS++ 0.9.0, any nonzero value), for $s = 1, \dots, S - 1$. Both
forms define the same set and the same Lagrangian bound, but the dual of
the anchor form is better conditioned; in fact (the argument is ours), the
Gram matrix $A A^\top$ of the $S - 1$
rows is $I + \mathbf{1}\mathbf{1}^\top$ for the anchor form, with
eigenvalues 1 and $S$, while for the sequential form it is the tridiagonal
matrix with 2 on the diagonal and $-1$ beside it, with eigenvalues
$2 - 2\cos(k\pi/S)$, $k = 1, \dots, S - 1$, and hence the condition
numbers are $S$ and about $4S^2/\pi^2$. Its
`get_Benders_form()` gives the same problem in the form of the L-shaped
method of [Van Slyke and Wets 1969](Z-bibliography.md#ref-vanslyke1969)
([§14.6](14-lag-benders-bfunction.md#sec-14-6)), the copy in a scenario
being coupled to its master by $u - z = 0$ (since SMS++ 0.9.0; before, by
$u - z \le 0$); bit 1 of the same value declares the recourse monotone, i.e.,
that raising a here-and-now `Variable` never increases the value of a
scenario, and then the coupling is $u - z \le 0$, a relaxation of the
problem where the declaration is wrong, which is not checked. The inner
`Block` may be of
any class that registers in the methods factory the setters its scenarios
name ([§15.3](15-methods-factory.md#sec-15-3)); for instance, a `SATBlock`
(since SMS++ 0.9.0), whose scenarios change the weights of its clauses, the
costs of its variables and which of its clauses are on.

*`MultiStageStochasticBlock`.* This `Block` aggregates one
`TwoStageStochasticBlock` per outer scenario, which it can build on several
threads while it is de-serialized if its `BlockConfig` is set before
([§11.6](11-configuration.md#sec-11-6)). In the tools,
`smspp_mssb_solver` applies the `BlockConfig` of its `-B` both before and
after the de-serialization (since SMS++ 0.9.0), so that `-B
InnerBCfg-par.txt` has the inner `Block`s built on 8 threads, while the
other tools apply it after only, as before. Its `get_Benders_form()` (since
SMS++ 0.9.0) gives the nested Benders form ([Birge
1985](Z-bibliography.md#ref-birge1985)) of the whole tree, at any depth
and in both the baked and the shared-tree formats, which give the same tree
of `Block`s. A `BendersDecompositionSolver` on the root solves it with its
subproblems solved by another one, and so on, each in the convex regime and
keeping its reformulation, the copy that is its master following the sides
of the rows that the value function of the level above changes at each
evaluation ([§14.6](14-lag-benders-bfunction.md#sec-14-6)), and the
leaves go back to the `MultiStageStochasticBlock` with
`give_back_Benders_form()`. As for `TwoStageStochasticBlock`, the coupling
is $u - z = 0$, and $u - z \le 0$ at every stage if bit 1 of the
`f_static_constraints_Configuration` of the root declares the recourse
monotone, which makes the form the problem only if the recourse is monotone
at every stage, a relaxation otherwise.

*`SDDPBlock`.* This `Block` represents a multistage stochastic program
whose stages are sub-`Block`s, each with a polyhedral approximation of its
future cost function, and whose uncertainty is a finite set of scenarios,
each made of one sub-scenario per stage
([`SDDPBlock.h`](https://gitlab.com/smspp/sddpblock/-/blob/develop/include/SDDPBlock.h)).
`SDDPSolver` trains the cuts by the Stochastic Dual Dynamic Programming
(SDDP) method of [Pereira and Pinto
1991](Z-bibliography.md#ref-pereira1991) (a sampled form of the nested
Benders decomposition of [Birge 1985](Z-bibliography.md#ref-birge1985)),
as implemented by the StOpt library ([Gevret et
al.](Z-bibliography.md#ref-gevret-stopt)), an optional dependency.
`ParallelSDDPSolver` does the same with the subproblems of a pass solved in
parallel. Then `SDDPGreedySolver` simulates one scenario on the cuts, and
`SDDPSimulationSolver`, after the training, all of them. As usual in SDDP, the first stage is
deterministic: the training gives it the data of a single scenario
(`intFirstStageScenarioId`, by default the 0-th), rather than their
expectation, while a simulation gives each stage, the first one included,
the data of its scenario. The simulations of a pass (`intNbSimulForward`,
`intNbSimulBackward` and `intNbSimulCheckForConv`) are distinct scenarios,
drawn without replacement; hence, `compute()` throws if one asks for more
of them than the scenarios (since SMS++ 0.9.0). Since the backward
pass draws the same sample at each iteration, its value is a lower bound
only if it takes all the scenarios (the default). Also, the forward value
is the expected cost of the policy only if the check of the convergence
takes them all. With smaller samples both values are estimates, and the
training may stop early with the status `kCurveCross` when their
difference changes sign. When the scenarios change after a training
(`SDDPBlock::set_scenarios()`, or `-r` of the tool), `intCutsOnChange`
decides what the next `compute()` does of the cuts. The value 0 keeps them
as they are, valid or not, and 2, the default, removes them, as a solution
from scratch does. The value 1 (since SMS++ 0.9.0) moves them by the amount
that keeps them valid under the Lipschitz constants of
`vdblScenarioLipschitz`, removing them at the stages where that amount is not
finite (and at all the stages if the number of scenarios changes). These
constants bound how much a unit change of each group of random data can lower
the value of a stage (e.g., the cost of the deficit for a demand). Every cut
of stage $t$ then goes down by the sum, over the later stages, of the change
of the value of a stage that they allow, which by a backward induction keeps
it below the new cost-to-go function (the proof, and how to find the
constants, are in the notes of `SDDPSolver`). This change is the mean over the
scenarios when the backward pass averages the cuts of all of them with equal
weights, as it does by default, and the largest one otherwise. The shift
depends neither on the state nor on the cut, and hence it costs nothing
beyond reading the scenarios; however, when the constants are costs of the deficit, which are
usually far above the marginal prices of the stages, it saves part of the
solution only for small changes of the data, while after larger ones the next
`compute()` does about what a solution from scratch does, and for this
reason the default is 2. A tighter amount would come from updating each cut by the
derivative of the value of its stage with respect to the data, read off the
dual solution that gave the cut, as the cut sharing of [Infanger and Morton
1996](Z-bibliography.md#ref-infanger1996) does for right-hand sides that
depend on the previous stage; `SDDPBlock`, however, does not give that
derivative. In the tools, `smspp_sddp_solver` trains and
simulates an `SDDPBlock` read from netCDF, and it is run by the battery
`batches-sddp/batch` of the suite `tests/InvestmentBlock`. Its `-n` is the
number of sub-`Block`s per stage, which the dimension `NumSubBlocksPerStage`
of the file overrides (the tool warns when it does), and under MPI only the
first rank prints the outcome and writes the files (since SMS++ 0.9.0).

Two tests, which differ in the denominator, stop the training. Every
`intNStepConv` iterations (1 by default), StOpt computes the forward value
$\bar z$ on `intNbSimulCheckForConv` scenarios. With $\underline z$ the
backward value and $\epsilon$ the `dblAccuracy` (1e-4 by default), it
stops the iterations when $|\underline z - \bar z| \le \epsilon\, |\bar
z|$, when the sign of $\underline z - \bar z$ has changed since the
previous check, or after `intMaxIter` iterations. Then `compute()` returns
`kOK` if that test has been met or if
$$
\frac{|\underline z - \bar z|}{\max\{1, \underline z\}} \le \epsilon ,
$$
`kCurveCross` if the curves have crossed and this second measure is above
$\epsilon$, and `kStopIter` if the iterations are exhausted. Note that the
second measure is absolute when $\underline z < 1$, and therefore a
problem whose optimal value is small or negative is solved to an absolute
gap of $\epsilon$. Also, with the default `intNbSimulCheckForConv` of 1 the
forward value is a single sample of the cost of the policy. This is the
statistical upper bound of [Shapiro
2011](Z-bibliography.md#ref-shapiro2011), and a sound test requires
enough scenarios that its confidence interval is small with respect to
the gap. With all the scenarios in both passes, and finitely many
scenarios per stage, the method converges in finitely many iterations
([Philpott and Guan 2008](Z-bibliography.md#ref-philpott2008)).

Four parameters belong to StOpt: the mesh and the names of three work
files. A nonempty mesh `vintMeshDiscretization` (empty by default) gives cuts
conditional to the random data, which are meant for random data with
memory between the stages. StOpt partitions the simulated random data of
each stage into the cells of a mesh, with `vintMeshDiscretization[i]`
intervals in the $i$-th direction and roughly the same number of particles
in each cell, and computes the cuts of each cell by a local linear
regression. With the mesh empty the cuts are averages over the scenarios,
and they accumulate in the `PolyhedralFunction`s. With a mesh, instead,
the cuts of the current cell replace, in each forward pass, those that
StOpt has added. The parameters `strRegressorsFilename`, `strCutsFilename`
and `strVisitedStatesFilename` (`regressors.sddp`, `cuts.sddp` and
`visited_states.sddp` by default) name the binary files in which StOpt
keeps the meshes, the cuts and the visited states during `compute()`.
These files are not outputs, since the cuts for the user are written to
`strOutputFile` every `intOutputFrequency` iterations and at the end (in
netCDF if its name ends by `.nc4` or `.nc`). The string `strDirOUT` is
put as it is, with no separator, in front of all of them, of the outputs
and of the logs of the sub-`Solver`s, and therefore a directory is given
with its final `/`. Note that the subproblems of the backward and of the
forward passes may be solved by different `Solver`s of the inner `Block`s
(`intBackwardSolverIndex` and `intForwardSolverIndex`), e.g., a continuous
relaxation in the backward pass and the integer problem in the forward
one. In this case the cuts are valid for the relaxation, and they are not
the Lagrangian cuts of SDDiP ([Zou, Ahmed and Sun
2019](Z-bibliography.md#ref-zou2019)), which `SDDPSolver` does not
compute. The state that a forward pass hands to the next stage has each
integer state `Variable` within 1e-5 of an integer at that integer (since
SMS++ 0.9.0; before, it kept the value of the `Solver`, integer up to its
tolerance, and a binary state $10^{-6}$ away from 0 or 1 gave the next
stage a Lagrangian dual of the copy that ended with no finite value and
with steep cuts, which kept the forward value of SDDiP above the backward
one). A subproblem whose
`Solver` does not end with `kOK` or `kLowPrecision` ends `compute()` with
an exception, unless
`intAcceptStop` is 1 (since SMS++ 0.9.0): then a backward pass takes the
cut of a `Solver` stopped at its limit on the iterations or on the time,
if the `BendersBFunction` has a linearization and the bound its constant
is made of is finite, and `get_number_accepted_stops()` counts these
cuts. The cut is valid, if weaker, since a `CDASolver` gives its bound
and its dual solution at the same dual point after such a stop (e.g.,
the Lagrangian dual function at any multipliers, with the duals of the
components solved there, which `LagrangianDualSolver` ensures by solving
again the components last solved at another point), while the forward
passes still need `kOK` or `kLowPrecision`. `SDDPGreedySolver` solves in sequence the stages of one
scenario (`intScenarioId`, 0 by default) on the cuts read from
`strLoadCuts`, and writes the values, the subgradients and the states of
the simulation to `strSimulationData`. Its first stage takes the data of
`intFirstStageScenarioId`, which is -1 by default and then means the
scenario of `intScenarioId` (unlike the 0 of `SDDPSolver`). Finally, the
threads of `ParallelSDDPSolver` and of `SDDPSimulationSolver` are those
of the OpenMP loops (of StOpt for the former); hence, their number is set
by `OMP_NUM_THREADS` instead of an `intMaxThread`. Those of
`ParallelSDDPSolver` work in parallel only if `NumSubBlocksPerStage` (the
`-n` of the tool) is larger than 1, a thread that finds all the sub-Blocks
taken sleeping until another one gives its sub-Block back (since SMS++
0.9.0, before which it polled them), while under MPI StOpt splits the
simulations of a pass among the ranks. The `compute()` of all these Solver
holds the mutex of the Solver, which the threads of the passes never take,
so that two calls from different threads run one after the other.

*`StochasticBlock` and `ScenarioReductionSolver`.* The
`DiscreteScenarioSet` of `StochasticBlock` holds $N$ scenarios $\xi_i$
with probabilities $p_i$, out of which it gives a pool. The method
`init_random_pool(K)` draws $K$ distinct scenarios with probability
proportional to their weights, in one pass, by the keys $\ln u_i / p_i$
of [Efraimidis and Spirakis 2006](Z-bibliography.md#ref-efraimidis2006).
Instead, `init_representative_pool(K)` restricts the set to $K$
representatives, chosen by the `Solver` of a `ScenarioReductionBlock` if
a `BlockSolverConfig` has been given (by `set_solver_config()` or by the
`SimpleConfiguration<pair<int,Configuration*>>` of `set_config()`), and
otherwise as the $K$ scenarios of largest probability. The `Solver` chooses
them among all the scenarios, with their probabilities, and reads $K$ from
`ScenarioReductionBlock::get_nb_reduced()`; each representative gets the
sum of the probabilities of the scenarios assigned to it, the `Solver` is
unregistered and deleted at the end, and the reduction is given back by a
later call with the same $K$ until the data or the configuration change
(since SMS++ 0.9.0; before, the call threw, since the pool was emptied
before the `Solver` read it and the `Solver` was not told $K$). The
`ScenarioReductionSolver` chooses the set $R$ of the representatives so
as to make small
$$
D(R) = \sum_{i=1}^N p_i \min_{j \in R} \| \xi_i - \xi_j \|_2^\ell ,
$$
the $\ell$-th power of the $\ell$-Wasserstein distance between the
distribution of the scenarios and the best one supported on $R$ (which
gives each representative the probabilities of the scenarios nearest to
it), where $\ell > 0$ is the exponent of `DiscreteScenarioSet::set_ell()`;
with its default 1, $D$ is the Kantorovich distance of [Dupačová,
Gröwe-Kuska and Römisch 2003](Z-bibliography.md#ref-dupacova2003). The
exponent enters $D$ since SMS++ 0.9.0, when its default also changed from 2
to 1; before, $D$ was always the Kantorovich distance, and $\ell$ was only
recorded with the results of the tool. A scenario with a component that is
not finite, whose distance to the others would be infinite or NaN, makes
`DiscreteScenarioSet`, the `set_Block()` of the two `Solver`s and the
distance computed by `run_scenario_reduction_test()` throw
`std::invalid_argument` (since SMS++ 0.9.0; before, the distances were NaN,
which every comparison of the methods takes as false).
`ScenarioReductionSolver` has four methods. Baseline takes the $K$ scenarios of largest
probability, and Dupacova (the default) is the forward selection of
[Dupačová et al. 2003](Z-bibliography.md#ref-dupacova2003) and [Heitsch
and Römisch 2003](Z-bibliography.md#ref-heitsch2003), which adds $K$ times
the scenario that most decreases $D$. BestFit and FirstFit are our local
search from a random set, which swaps a representative with another
scenario as long as $D$ decreases (taking the best swap, resp. the first
one). The method is the `int` parameter `intAlgorithm` (0 Baseline, 1
Dupacova, the default, 2 BestFit, 3 FirstFit), with `intSeed` (12345) and
`intShuffle` (0; with 1, FirstFit shuffles the representatives at each
pass), which `set_algorithm()`, `set_seed()` and `set_shuffle()` also set;
these are parameters since SMS++ 0.9.0, before which the method could not
be chosen in the `ComputeConfig` of a `BlockSolverConfig`, e.g., of the one
that `init_representative_pool()` applies. $K$ is that of
`set_nb_reduced()` or, if this is not called,
`ScenarioReductionBlock::get_nb_reduced()`. The `CSSCScenarioReductionSolver`
clusters
instead the scenarios in the space of the costs, as in [Keutchayan,
Ortmann and Rei 2023](Z-bibliography.md#ref-keutchayan2023). It solves
each scenario and evaluates the here-and-now decision of each on all the
others (an $N \times N$ matrix $V$ of solves). Then it partitions the
scenarios into $K$ clusters by a MILP whose objective is
$\sum_j |\sum_{i} p_i (V_{ji} - V_{jj}) x_{ij}|$ (the sum running
over the candidate representatives $j$), which with uniform probabilities is
the $\frac{1}{N} \sum_j |\sum_{i} (V_{ji} - V_{jj}) x_{ij}|$ of the
reference; the MILP is solved by the `Solver` of
`set_milp_config()` within `set_milp_time_limit()` (120 s by default).
It can be attached by a `BlockSolverConfig`, e.g., the one that
`init_representative_pool()` applies once `DiscreteScenarioSet::set_Block()`
has given it the `TwoStageStochasticBlock`: the `BlockSolverConfig` of the
MILPs is the "extra" `Configuration` of its `ComputeConfig`, the time limit
and the way the data of a scenario reach the `Solver` of the inner `Block`
are its parameters `dblMILPTimeLim` and `intFixWithMod` (0 for a file,
since without the callable of `set_data_injector()` that `Solver` is told
nothing in the default 1), and the data are written by its own copy, with
no father, of the `StochasticBlock` of the `TwoStageStochasticBlock`, unless
`ScenarioReductionBlock::set_scenario_applicator()` gives one (since SMS++
0.9.0; before, only code could give the MILPs and the applicator, without
which `set_Block()` threw).
Its `get_var_value()` is $D(R)$, for comparison with the other methods,
instead of the value of the MILP, and each representative gets the
probability of its cluster (since SMS++ 0.9.0; before, the probabilities of
the pool were ignored, the MILP and $D(R)$ were those of the uniform ones,
and the representatives had uniform probabilities). While it solves the
scenarios, it `lock()`s the scenario applicator, i.e., the
`StochasticBlock` that writes each of them into one inner `Block`, and
lends its identity to the `Solver` of that `Block`
([section 17.1](17-parallel.md#sec-17-1)); it returns `kBlockLocked` if
the applicator cannot be locked (since SMS++ 0.9.0; before, it wrote the
applicator with no lock).

*`SingleFlowDCRBlock`.* This `Block` represents the delay-constrained
routing of a single flow
([`SingleFlowDCRBlock.h`](https://gitlab.com/smspp/singleflowdcrblock/-/blob/develop/include/SingleFlowDCRBlock.h)).
A path from the source to the sink of the flow is chosen in a directed
graph, and a rate $r_{ij}$ is reserved on each arc of the path, at a
cost $c_{ij}$ per unit. These rates must be such that the worst-case
end-to-end delay given by network calculus does not exceed the deadline
of the flow. This delay
comes from the Strictly-Rate-Proportional formula: the sum over the arcs
of the path of $\mathrm{MTU}/r_{ij}$, of $\mathrm{MTU}/U_{ij}$ and of the
fixed delays of arcs and nodes, plus the term $\sigma / r_{\min}$ of the
burst $\sigma$ of the flow over the smallest rate $r_{\min}$ of the
path. The abstract representation is the mixed-integer second-order cone
program of [Frangioni et al. 2015](Z-bibliography.md#ref-frangioni2015),
in which, with the binary routing variables $x_{ij}$, the hyperbolic
terms become the rotated cones $\theta_{ij} r_{ij} \ge \mathrm{MTU}\,
x_{ij}^2$ and $\theta_{\min} r_{\min} \ge \sigma$. A `BlockConfig` may
select instead an outer approximation of the cones by linear cuts
separated dynamically, which any `:MILPSolver` can solve. This formulation
is then a relaxation until all the violated cuts are there. The
`SingleFlowDCRBendersSolver` works on the data of the flow, not on the
abstract representation
([`SingleFlowDCRBendersSolver.h`](https://gitlab.com/smspp/singleflowdcrblock/-/blob/develop/include/SingleFlowDCRBendersSolver.h),
[`BenBound.h`](https://gitlab.com/smspp/singleflowdcrblock/-/blob/develop/include/BenBound.h)).
For a fixed $r_{\min}$, the Lagrangian relaxation of the delay constraint
is solved by a sequence of shortest path problems. Its value
$d(r_{\min})$, with one or two supporting lines of $d$, feeds a
one-dimensional cutting-plane master problem over $r_{\min}$, solved in
closed form on a partition of the feasible range of $r_{\min}$, until its
value (a lower bound) meets the best value found (an upper bound). Four
integer parameters, all 0 by default, make the solver reoptimize from a
`compute()` to the next. With `intReuseCuts`, the cuts of an earlier call
start the next one if the network and the flow are the same and no arc
has a larger capacity or a smaller cost. In this case $d$ is nowhere
smaller, and therefore the old cuts stay below it (as it happens across
the iterations of a Lagrangian dual whose multipliers raise the costs).
With `intWarmLambda`, the search for the multiplier of the delay
constraint starts where the lines of the two critical paths kept for the
nearest $r_{\min}$ solved before cross, which changes only its first
trial, and hence not the bounds. With `intSkipSame`, a `Modification`
that leaves the data as they were is answered with the last result,
without solving again. Finally, with `intRminStart` the first subproblem is
solved at the last optimal $r_{\min}$. `MultiFlowDCRBlock` has one
`SingleFlowDCRBlock` per flow, tied by the rows $\sum_k r^k_{ij} \le \bar
U_{ij}$ of the capacity of the arcs they share. Its Lagrangian
decomposition over these rows gives one single-flow problem per flow,
whose costs are raised by the multipliers, and it is there that
`intReuseCuts` and `intWarmLambda` are expected to pay off. The module
has no external dependency, and its suite `tests/SingleFlowDCRBlock`
compares
the `SingleFlowDCRBendersSolver` with a `:MILPSolver` on both
formulations, on random instances and on the instances of the module. It
also compares them on `MultiFlowDCRBlock` with the reuse of the cuts and
the warm start of the multiplier (`DCRBSCfg-reuse.txt`,
`DCRBSCfg-warm.txt`).

*`SatellitesBlock`.* Its `Block`s represent the Satellite Constellation
Design Problem
([`ConstellationBlock.h`](https://gitlab.com/smspp/satellitesblock/-/blob/develop/include/ConstellationBlock.h)),
i.e., the choice of the orbits of a constellation of at most $s$
satellites among a finite set of candidate ones. In the first problem,
each target has to be observed at least once in each of its revisit
windows with the fewest active satellites. In the second, the average
over the targets of the maximum revisit time has to be the smallest (the
problem, and mixed-integer models of it, are in [Mencarelli et al.
2023](Z-bibliography.md#ref-mencarelli2023)). For the first problem,
`ConstellationBlock` has one `SatelliteBlock` per satellite, whose binary
variables choose its orbit, whether it is active and the targets it
observes at each time stamp (those whose latitude and longitude
distances from its ground track are within its observability threshold
$\theta$, by big-M rows). The rows of the father require each target to
be observed in each window, no two satellites to observe the same target
at the same time, and the average threshold of the active satellites to
stay below 0.9 times a reference one. In turn, the
`DiscreteConstellationBlock` is
the same problem with $\theta$ restricted to 3 levels, its
`DiscreteSatelliteBlock`s choosing a pair (orbit, level) or none. For the
second problem, `MultiTargetBlock` has one `SingleTargetBlock` per target,
each with its copy of the orbits and thresholds of all the satellites,
tied by rows that make the copies equal. `MultiTargetBlockv2` is the same
model as a single `Block` for a `:MILPSolver`. A `LagrangianDualSolver`
relaxes the rows of the father. `DiscreteSatelliteSolver`
solves the subproblem of a `DiscreteSatelliteBlock` exactly by a scan of
the coefficients of its pairs. `SatelliteSolver` solves instead that of a
`SatelliteBlock` exactly, by enumerating its orbits and, for each orbit, the
thresholds $\theta \in [ \theta^{\max} / 20 , \theta^{\max} ]$ at which the
set of the targets it can observe changes, since the cost of $\theta$ is
linear (in $O( n t \log( n t ) )$ time per orbit, $n$ targets and $t$ time
stamps). Hence, the Lagrangian value it gives is a lower bound (since
SMS++ 0.9.0; before, $\theta$ was fixed to $\theta^{\max}$, the solution
was optimal only among those with that threshold, and the value was not
necessarily a lower bound). The module has no external dependency. Its suite
`tests/SatellitesBlock` compares a `:MILPSolver` with the
`LagrangianDualSolver` over a `BundleSolver`, whose subproblems are
solved by the `DiscreteSatelliteSolver` or by a `:MILPSolver`
(`SubBSPar.txt`), while the `SatelliteSolver` is not used there.

*`LukFiBlock`.* This `Block` is the unconstrained minimization of one of
26 test functions of nonsmooth optimization
([`LukFiBlock.h`](https://gitlab.com/smspp/lukfiblock/-/blob/develop/include/LukFiBlock.h)),
chosen by its number. The first 22 (Rosenbrock, Crescent, CB2, CB3, DEM,
QL, LQ, Mifflin1 and Mifflin2, Wolfe, Rosen-Suzuki, Shor, Maxquad, Maxq,
Maxl, TR48, Colville1, HS78, Gill, Goffin, MXHILB and L1HILB) are among
those of [Lukšan and Vlček 2000](Z-bibliography.md#ref-luksan2000), with
2 to 50 variables fixed by the function. The other four are
$\frac{1}{2}\|x\|_2^2$, $\|x\|_1$, the maximum $\max_{j=1}^m a_j + b_j
\|x - c^j\|_2$ of $m$ random cones (MaxQR) and the function of Lewis,
which is unbounded below. The first three take any number of variables,
the last one 2. This set is described in [Astorino et al.
2011](Z-bibliography.md#ref-astorino2011). Its abstract representation
is one `ColVariable` per variable and an `FRealObjective` whose
`C05Function`, a `LukFiFunction`, gives the value and a subgradient. In turn,
the integer parameters of the latter, `intNrCmp` (default 1) and `intseed`
(default 0), are the number $m$ of the cones of MaxQR and the seed of the
generator that draws their data at each `compute()`; `intGPMaxSz` of
`C05Function` is kept and given back, since `BundleSolver` asks for a global
pool of at least its size, but the pool stores nothing. Seven of the
functions are nonconvex (Rosenbrock, Crescent, Mifflin2, Colville1, HS78,
Gill and Lewis), and `is_convex()` returns false for them (since SMS++
0.9.0; before, it returned true for all the functions); the header lists
them, with the optimal value of each function
(but for MaxQR, whose data are random). The module has no `:Solver` and
no external dependency; the battery of the suite `tests/LukFiBlock` solves
with a `BundleSolver` the 18 convex functions whose optimal value is known
and checks the value found against it (since SMS++ 0.9.0), the nonconvex
ones being refused by the `BundleSolver`.

*`GeneralizedAssignmentBlock` and `MultiKnapsackAssignBlock`.* The first
(since SMS++ 0.9.0) represents the Generalized Assignment Problem
$$
\min \Bigl\{ \sum_{i = 1}^M \sum_{j = 1}^N C_{ij} x_{ij} \;:\;
\sum_{i = 1}^M x_{ij} = 1 \;\; j = 1, \ldots, N ,\;
\sum_{j = 1}^N A_{ij} x_{ij} \le B_i \;\; i = 1, \ldots, M ,\;
x \in \{0, 1\}^{M \times N} \Bigr\}
$$
of [Cattrysse and Van Wassenhove 1992](Z-bibliography.md#ref-cattrysse1992)
([`GeneralizedAssignmentBlock.h`](https://gitlab.com/smspp/generalizedassignmentblock/-/blob/develop/include/GeneralizedAssignmentBlock.h))
by one minimization `BinaryKnapsackBlock` per agent $i$, whose items are the
jobs with weights $A_{ij}$ and profits $C_{ij}$; hence, the father holds
only the $N$ assignment rows. Its `chg_costs()` and `chg_capacity()`
(since SMS++ 0.9.0) change $C_{ij}$ and $B_i$ in the father and in the
sub-`Block` of $i$; a change of the profits of the sub-`Block` alone (as
the Lagrangian costs that a `LagrangianDualSolver` writes there) is not one
of $C$, which `get_Costs()` keeps. The `Modification`s they issue are those
of the `BinaryKnapsackBlock`, which say the direction of the change when it
is known (since SMS++ 0.9.0). The second represents the Multiple Knapsack
Assignment Problem of [Kataoka and Yamada
2014](Z-bibliography.md#ref-kataoka2014), in which each of $M$ knapsacks is
given at most one of $R$ classes of items and holds items of that class only
([`MultiKnapsackAssignBlock.h`](https://gitlab.com/smspp/multiknapsackassignblock/-/blob/develop/include/MultiKnapsackAssignBlock.h)).
It does so by one `BinaryKnapsackBlock` per pair of a knapsack $i$ and a class $k$, whose
capacity is 0 and whose first item is the binary $y_{ik}$, with weight $-C_i$
and profit 0, while the father holds the assignment rows and the rows $\sum_k
y_{ik} \le 1$. The structure `Configuration` of the `BlockConfig` of
`MultiKnapsackAssignBlock`, a `SimpleConfiguration< int >`, selects this
formulation with the value 0 (the default) and with 1 (since SMS++ 0.9.0) the
surrogate formulation of [Lalonde, Côté and Gendron
2022](Z-bibliography.md#ref-lalonde2022). In the latter, the profits go on the
binaries $t_j$ of one more `BinaryKnapsackBlock`, with all the items and
capacity $\sum_i C_i$, linked to the $x$ by the rows $t_j \le \sum_i x_{ij}$
of the father. Relaxing these together with the others gives a Lagrangian
dual that is not weaker than the original one (nor than the surrogate
knapsack alone). A `:MILPSolver` solves either problem out of the abstract
representation, while a `LagrangianDualSolver` relaxes the rows of the father
and leaves independent knapsacks to the `:Solver`s of `BinaryKnapsackBlock`.
For the Generalized Assignment Problem its bound is that of the Dantzig-Wolfe
reformulation ([Dantzig and Wolfe 1960](Z-bibliography.md#ref-dantzig1960)),
as [Proposition D.2](D-concept-block-map.md#prop-D-2) states. Both
implement `is_feasible()` (since SMS++ 0.9.0), which checks the rows of the
father, out of the values of the `Variable`s or of the abstract
representation, and then each sub-`Block`; the base `Block` only checks the
latter, and a branch-and-bound that keeps its incumbent across a change of
the problem asks the `Block` whether it is still feasible
([§16](16-change.md#ch-16)).

The first module also has a heuristic `:Solver`,
`RepairGeneralizedAssignmentSolver`
([`RepairGeneralizedAssignmentSolver.h`](https://gitlab.com/smspp/generalizedassignmentblock/-/blob/develop/include/RepairGeneralizedAssignmentSolver.h)),
which turns the point that the `Variable`s hold (say, the Lagrangian
solution) into a feasible assignment by a greedy construction guided by it,
followed by a local search with shift and swap moves that first reduces the
excess over the capacities. Hence, it may be the primal recovery
of a `PrimalProximalHeur` ([Recipe R4](R4-cfl-lagrangian.md#rec-R4)). With
`intStart` = 1 it improves instead the assignment given by `set_start()`, or
held by the `Variable`s. After the repair, `intNRounds` (10) rounds of the
same local search minimize the penalized cost
$$
\sum_j C_{\sigma(j) j} + \sum_i \alpha_i \max \Bigl\{ 0 ,
\sum_{j : \sigma(j) = i} A_{ij} - B_i \Bigr\}
$$
of an assignment $\sigma$, which allows the search to cross the infeasible
assignments. The weights $\alpha_i$ start at $\sum | C_{ij} | / \sum | A_{ij}
|$, and after each round those of the agents over their capacity are
multiplied by `dblPenaltyIncr` (1.3) if the assignment is infeasible, while
all of them are multiplied by `dblPenaltyDecr` (0.8) if it is feasible.
These are the adaptive weights of [Yagiura et al.
2004](Z-bibliography.md#ref-yagiura2004), here with two constant factors.
With a positive `intChainLength` (0 by default), `intChainRounds` (100) more
rounds on the same penalized cost move along the ejection chains of [Yagiura
et al. 2004](Z-bibliography.md#ref-yagiura2004), of at most `intChainLength`
jobs, in which each job goes only to the `intCandAgents` (10) agents of
smallest reduced cost $r_{ij} = L_{ij} + v_i A_{ij}$. Here $L_{ij}$ is the
cost of the job $j$ in the `Objective` of the sub-`Block` of $i$ (i.e., the
Lagrangian cost $C_{ij} - u_j$, where a `LagrangianDualSolver` has written
it), or $C_{ij} + y_j$, with $y_j$ the dual value of the $j$-th assignment
row, if `intPrices` = 1 and some $y_j$ is nonzero. In turn, $v_i \ge 0$ is the
price of the capacity of the agent $i$. If some $L_{ij}$ differs from
$C_{ij}$, $v_i$ is the dual value of the capacity in the continuous
relaxation of the knapsack of $i$ with the costs $L_{ij}$. Otherwise, $v$
is the best point of `intLagIter` (100) iterations of the subgradient method
on the Lagrangian relaxation of the capacity rows, $\max_{v \ge 0} \sum_j
\min_i \{ C_{ij} + v_i A_{ij} \} - \sum_i v_i B_i$, with the step of [Polyak
1969](Z-bibliography.md#ref-polyak1969) toward the cost of the best assignment
found. Finally, with a positive `intPathRelink` (0 by default), the
`intElite` (10) best feasible assignments met so far form a pool, from which
an assignment walks `intPathRelink` times toward the best one. The best
point of each walk then starts `intChainRounds` more rounds of the ejection
chains, as in the path relinking of [Yagiura et al.
2006](Z-bibliography.md#ref-yagiura2006), and with `intKeepElite` = 1 the pool
survives from a `compute()` to the next, priced again with the current costs
(since SMS++ 0.9.0).

The batteries of both modules compare the two approaches
([`BSPar.txt`](https://gitlab.com/smspp/tests/-/blob/develop/GeneralizedAssignmentBlock/BSPar.txt):
a `GRBMILPSolver` and two `LagrangianDualSolver`s, over a `BundleSolver` and
over a `SubGradSolver`). That of `GeneralizedAssignmentBlock` also runs, as
heuristics, three `RepairGeneralizedAssignmentSolver`s (the local search only,
with the ejection chains, and with the ejection chains, the prices and the
path relinking from the given start) and a `PrimalProximalHeur` whose primal
recovery is a `RepairGeneralizedAssignmentSolver`. It also runs five
`BranchAndXSolver`s, stopped after 10 nodes, whose nodes are solved by the
`LagrangianDualRelaxationSolver`: the serial best-first exploration, the same
with `intReoptimize` 1, and a parallel branch-and-bound scheme on 4 workers,
with and without `intBnXIncremental`, and a fifth like the first, whose
heuristic starts the primal recovery from the best assignment and prices it by
the multipliers (`intRecoveryStart` and `intRecoveryPrices` of
`PrimalProximalHeur`, `intStart` and `intPrices` of the repair heuristic,
since SMS++ 0.9.0). That of `MultiKnapsackAssignBlock` has
instead two `BranchAndXSolver`s (since SMS++ 0.9.0), held to the interval of
the `GRBMILPSolver`, which solve the problem themselves by a depth-first
exploration whose nodes are solved by the `LagrangianDualRelaxationSolver` (in
the second, with `intDeltaCutOff` 1). It also has an
`R3BSolver` (since SMS++ 0.9.0), declared a relaxation, that solves the
Lagrangian dual of a copy of the `Block` in the surrogate formulation.

These two decompositions rest on
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1), stated for a
maximization with equality rows, in the form for inequality rows and for a
minimization given in the remark that follows it. In the first statement,
$v_R$ and $v_D$ denote the bounds of the Lagrangian duals of the rows of the
father under the structures `kRelaxation` and `kDecomposition`.

<span id="prop-D-1"></span>**Proposition D.1.** *Let the variables of
a `SATBlock` be dealt out to groups, and let its hard clauses be
satisfiable. Then $v_D \ge v_R$.*

*Proof.* For each group $g$, let $X_g$ be the set of the binary points $(x_g,
r_g)$ that satisfy the clauses of $g$, i.e., those whose variables are all in
$g$, and $r_g$ the $r_c$ of these clauses. Also, let $L$ be the set of the
linking clauses. With `kRelaxation`, the sub-`Block` of $g$ holds $X_g$ and the $r_c$
of the soft linking clauses whose first literal is in $g$, which appear in no
clause of it, while the father holds the rows of the clauses of $L$. We apply
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1) (in the form for
inequalities) to the product of the sets of the sub-`Block`s, whose convex
hull is the product of their convex hulls. Then $v_R$ is the minimum of the
objective over the set $R$ of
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

This inequality may be strict, since `kDecomposition` convexifies each
linking clause together with the clauses of the group it is assigned
to, while `kRelaxation` imposes it only as a row on the convex hulls of
the groups. The price is a different set of multipliers, one per copy of
a variable in a group other than that of the variable rather than one per
linking clause (which may be more or fewer, according to the instance).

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
reformulation is never written out: the points of the $K_i$ enter the
computation only as the solutions of the Lagrangian knapsacks, which the
specialized `:Solver`s of `BinaryKnapsackBlock` compute.
