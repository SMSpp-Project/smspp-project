# The SMS++ Project

[![Pipeline](https://gitlab.com/smspp/smspp-project/badges/develop/pipeline.svg)](https://gitlab.com/smspp/smspp-project/-/pipelines?ref=develop)
[![Release](https://gitlab.com/smspp/smspp-project/-/badges/release.svg)](https://gitlab.com/smspp/smspp-project/-/releases)
[![Doxygen](https://img.shields.io/badge/docs-Doxygen-blue)](https://smspp.gitlab.io/smspp-project/)
[![Sphinx](https://img.shields.io/badge/docs-Sphinx-blue)](https://smspp.gitlab.io/smspp-project/sphinx/)
[![Manual](https://img.shields.io/badge/docs-Manual-blue)](https://smspp.gitlab.io/smspp-project/manual/)
[![C++ Standard](https://img.shields.io/badge/C%2B%2B-20-blue.svg)](https://en.cppreference.com/w/cpp/20)
[![License: LGPL v3](https://img.shields.io/badge/License-LGPL_v3-blue.svg)](https://www.gnu.org/licenses/lgpl-3.0)
[![Platforms](https://img.shields.io/badge/platform-Linux%20%7C%20macOS%20%7C%20Windows-lightgrey)](https://github.com/SMSpp-Project/smspp-project/actions/workflows/platforms.yml)

![To boldly model (and solve) what no one has modeled (and solved)
before](doxygen/SMSpp_logo_mid_noback.png)

This is the splash page of the `SMS++ Project`, an "umbrella project" meant to
provide a quick way to download and install all the projects related to the
`SMS++` framework. It also allows to produce a unified documentation and to
track issues that involve all the modules or the project in general.

`SMS++` is a set of `C++` classes intended to provide a system for modeling
complex, block-structured mathematical models (in particular, but not
exclusively, single-real-objective optimization problems), and solving them
via sophisticated, structure-exploiting algorithms (in particular, but not
exclusively, decomposition approaches and structured Interior-Point methods).

At any given time, this project will point to the latest releases of all the
submodules.

> **Note:**
> If you are looking for the *SMS++ core library*, you will find it
> [here](https://gitlab.com/smspp/smspp).


## Success stories

The `SMS++` framework is written in advanced `C++`, and its use entails climbing
a significant learning curve. Yet, mastering it may be worth especially for
the solution of very-large-scale, demanding optimization problems arising
in applications. Indeed, the `SMS++ Project` has already been instrumental in
several complex projects, such as:

- The[plan4res - Synergistic Approach of Multi-Energy Models for an European
  Optimal Energy System Management Tool - H2020 project](https://www.plan4res.eu)
  that funded the first major expansion of `SMS++` capabilities.

- The [openENTRANCE H2020 project](https://openentrance.eu), where `SMS++`
  contributed to [the open modelling platform developed by the
  project](https://openenergymodels.net/models/plan4res-modelling-suite).

- The [OpenMod4Africa project](https://openmod4africa.eu), in which `SMS++` has
  been one of the main modelling tools for solving complex electricity system
  optimization and simulation problems in Africa, training many researchers,
  modellers and stakeholders from both western and eastern Africa on how to use
  the tools to develop case studies at the level of the two regions.

- The [CET Partnership RESILIENT - Resilient Energy System Infrastructure
  Layouts for Industry, E-fuels and Network
  Transition](https://resilient-project.github.io), where `SMS++` is being
  interfaced with the open-source, widely-used, multi-vector energy planning
  tool [PyPSA-Eur](https://github.com/pypsa/pypsa-eur) to provide solution
  methods for the more demanding energy models.

- The [CET Partnership Man0EUvRE - Energy System Modelling for Transition to a
  net-Zero 2050 for EU via REPowerEU](https://man0euvre.eu) where a methodology
  has been developed for linking `SMS++` with the global energy model
  [GENeSYS-Mod](http://www.osemosys.org/genesys-mod.html) to conduct case
  studies: `SMS++` is ran on a technologies mix calculated by GENeSYS-Mod and
  will send back some indicators that will allow to refine the previous solution.

- The [PowerMax - Maximizing Cross-Grid Integration and Optimization of Long
  Duration Energy Storage to synergize Revenue Streams - HE
  project](https://powermax-project.eu) in which SMS++ and PyPSA provide the
  main backbone of the computational tests for the case studies.

Watch this space for more details and news as they become available.


## Documentation

- The [SMS++ API reference](https://smspp.gitlab.io/smspp-project)
  contains the documentation for the classes and methods of the SMS++ core
  library and all its modules.

- The [SMS++ Project Wiki](https://gitlab.com/smspp/smspp-project/-/wikis/home)
  contains detailed installation instructions, troubleshooting information
  and additional guides for developers and maintainers.

## User Manual

A complete user manual for SMS++ lives in
[`manual/`](https://gitlab.com/smspp/smspp-project/-/tree/develop/manual/),
in two forms:

- **PDF** - single, print-ready file: **[SMS++ - A User Manual (PDF)](manual/SMS++-manual.pdf)**

- **Web**: <https://smspp.gitlab.io/smspp-project/manual/>

Both forms are generated from the same Markdown sources in manual/chapters.


## Current projects

- [SMS++ core library](https://gitlab.com/smspp/smspp), the repository
  defining the general `SMS++` framework features.

- [BinaryKnapsackBlock](https://gitlab.com/smspp/binaryknapsackblock),
  a `Block` implementing the (Mixed) Binary Knapsack Problem, together with
  a family of `Solver` for it: the full-table Dynamic Programming one, an
  exact core one in the MINKNAP / COMBO / RECORD line that is orders of
  magnitude faster, those handing the core to the external COMBO and RECORD
  solvers, and the greedy one for the continuous relaxation; all of them can
  reuse the previous solution after a change of the data.

- [BendersDecompositionSolver](https://gitlab.com/smspp/bendersdecompositionsolver),
  a "generic" Benders-based `Solver` for `Block` with appropriate structure,
  that keeps the complicating (first-stage) `Variable` in a master problem and
  projects out each sub-`Block` into its value function, represented by a
  `BendersBFunction` producing the Benders cuts; the master can be solved either
  as a convex problem by a bundle-type `Solver` or as a MILP with the cuts added
  as lazy constraints.

- [BranchAndXSolver](https://gitlab.com/smspp/branchandxsolver), a `Solver`
  implementing a Relaxation-Agnostic Branch-and-X (RABaX) approach, i.e., a
  generic enumerative `Solver` where "X" stands for Bound / Cut / Price. It
  supports depth-first, breadth-first and best-first exploration, cut
  separation, reoptimization of the enumeration tree and parallel exploration,
  also by several parallel branch-and-bound schemes, building on the
  `ChangeSolver` and `RelaxationSolver` abstractions in the `SMS++` core. It
  takes only the headers of [PBeFS](https://github.com/dmeoli/PBeFS) and of
  [ADS](https://github.com/dmeoli/ADS), and CMake downloads them when they are
  not installed.

- [CapacitatedFacilityLocationBlock](https://gitlab.com/smspp/capacitatedfacilitylocationblock),
  an implementation of the `Block` concept for a "pretty basic version" the
  Capacitated Facility Location (CFL) problem, a.k.a. the Capacitated
  Warehouse Location (CWL) problem, primarily intended as a "didactic"
  implementation for showing some of the features of `SMS++`. However, it can
  also play, at run time, the role of the sub-problem of the scenario
  reduction techniques (see below), which build it through the `SMS++`
  factory and therefore do not require this module at build time.

- [BundleSolver](https://gitlab.com/smspp/bundlesolver), a `Solver` for the
  minimization of a sum of convex nondifferentiable functions known through
  an oracle (e.g., the Lagrangian dual of a `Block`, or the master of a
  Benders' decomposition) by the "generalized bundle" method. Its master
  problem is a `MasterProblemBlock`, solved by any `:MILPSolver`, with the
  proximal, level, doubly stabilized or trust-region stabilization; the
  components can enter it as cutting-plane models or, when they are "easy",
  with their exact description. `ParallelBundleSolver` evaluates the
  components in parallel, and `BundleSolverML` predicts the proximal
  parameter with a neural network.

- [BDMinQuadSolver](https://gitlab.com/smspp/bdminquadsolver), a `Solver`
  for the primal `MasterProblemBlock` of the bundle methods, which solves it
  with BDMinQuad, an active-set method for the disaggregated master problem
  with a box on the variables, a lower bound on each component and a level,
  which updates the factorization of the active set as the items enter and
  leave the bundle. It handles the proximal and the doubly stabilized
  master.

- [SubGradSolver](https://gitlab.com/smspp/subgradsolver), a `Solver` for the
  same problems as `BundleSolver` by the deflected and projected subgradient
  methods, whose stepsize and deflection rules (Polyak, ColorTV, FumeroTV,
  Volume and the primal-dual one) are chosen by name in its configuration;
  as the inner `Solver` of `LagrangianDualSolver`, it also recovers primal
  solutions from the convex combinations of the subgradients.

- [InvestmentBlock](https://gitlab.com/smspp/investmentblock), a `Block`
  designed to model the investment in different assets defined in
  [UCBlock](https://gitlab.com/smspp/ucblock). The corresponding problem
  can be either deterministic or stochastic, in which case the module also
  uses [SDDPBlock](https://gitlab.com/smspp/sddpblock) and therefore
  [StochasticBlock](https://gitlab.com/smspp/stochasticblock).
  
- [LagrangianDualSolver](https://gitlab.com/smspp/lagrangiandualsolver), a
  "generic" Lagrangian-based Solver for `Block` with appropriate structure,
  also used to provide an implementation of the Primal Proximal Heuristic
  Lagrangian-based math-heuristic.

- [FrankWolfeSolver](https://gitlab.com/smspp/frankwolfesolver), a `Solver`
  implementing Frank-Wolfe (conditional gradient) algorithms (ported from the
  Julia package FrankWolfe.jl) for problems whose feasible region is the product
  of the convex hulls of a number of sub-`Block`, each acting as a Linear
  Minimization Oracle; it can also solve the corresponding Dantzig-Wolfe
  relaxation.

- [LukFiBlock](https://gitlab.com/smspp/lukfiblock), a simple `Block` defining
  several test functions from the literature for NonDifferentiable
  Optimization solvers (such as `BundleSolver`).

- [MCFBlock](https://gitlab.com/smspp/mcfblock), defining the
  `MCFBlock` class for the (continuous, linear) Min-Cost Flow problem.

- [MCFClassSolver](https://gitlab.com/smspp/mcfclasssolver), defining
  `MCFSolver`, a `Solver` for `MCFBlock` that is basically a wrapper for
  solvers from the
  [MCFClass project](https://github.com/frangio68/Min-Cost-Flow-Class).

- [MCFLemonSolver](https://gitlab.com/smspp/mcflemonsolver), a `Solver` for
  `MCFBlock` based on interfacing the min-cost flow algorithms of
  [abLEMON](https://github.com/dmeoli/abLEMON) 1.9.0 or later, the
  maintained fork of the [LEMON project](https://lemon.cs.elte.hu/trac/lemon).
  It is not a single solver but a whole family of `Solver` variants,
  obtained by instantiating its `NetworkSimplex`, `CostScaling`,
  `CycleCanceling` and `CapacityScaling` algorithms on different graph types
  and on different (`int`, `long`, `double`) cost/capacity numeric types.

- [MILPSolver](https://gitlab.com/smspp/milpsolver), defining the
  general `MILPSolver` `Solver` that aims at being able to solve any `Block`
  whose abstract representation encodes for a Mixed-Integer
  Quadratically-Constrained Quadratic Program (`ColVariable`,
  `OneVarConstraint`, `FRowConstraint` and `FRealObjective` with
  `LinearFunction`, `DQuadFunction` or `QuadFunction` inside), together with
  derived classes that actually interface with existing solvers; not all of
  them handle all the quadratic cases, in particular the non-convex ones.
  Currently, available derived classes are:

  - `CPXMILPSolver`, providing the interface with the commercial
    [IBM ILOG CPLEX Studio](https://www.ibm.com/products/ilog-cplex-optimization-studio)

  - `SCIPMILPSolver`, providing the interface with the open-source
    [SCIP](https://www.scipopt.org) (note that since version 8.0.3 SCIP is
    "truly" FOSS by dint of being distributed under the Apache 2.0 License as
    opposed to the previous academic license preventing royalty-free commercial
    use)

  - `GRBMILPSolver`, providing the interface with the commercial
    [GUROBI Optimizer](https://www.gurobi.com/solutions/gurobi-optimizer)

  - `MOSEKMILPSolver`, providing the interface with the commercial
    [MOSEK Optimizer](https://www.mosek.com) (version 12.0 or later), which
    needs a license of its own, free for academic use
    ([academic licenses](https://www.mosek.com/products/academic-licenses/));
    it is built when CMake finds MOSEK (`MILPSolver_USE_MOSEK`, with
    `MOSEK_ROOT` as hint)

  - `HiGHSMILPSolver`, providing the interface with the open-source
    [HiGHS](https://highs.dev)

  - `PIPSMILPSolver`, providing the interface with the open-source parallel
    interior-point solver
    [PIPS-IPM++](https://gitlab.com/pips-ipmpp/pips-ipmpp) (LP problems
    only, currently supported on Linux only)

  - `FASTQPAMILPSolver`, a native branch-and-bound for strictly convex
    Mixed-Integer Quadratic Programs with linear constraints, i.e., whose
    quadratic objective is positive definite on all the variables, which
    bounds each node by the dual of its continuous relaxation solved by a
    feasible active-set method; it needs no external library, it is always
    built, and it is meant for problems with few rows

  - `DAQPMILPSolver`, providing the interface with the open-source dual
    active-set solver [DAQP](https://github.com/darnstrom/daqp) (convex QP
    and LP problems with linear constraints, dense, no integer variables)

  - `QPOASESMILPSolver`, providing the interface with the open-source online
    active-set solver [qpOASES](https://github.com/coin-or/qpOASES) (convex
    QP and LP problems with linear constraints, dense, no integer variables,
    the Hessian possibly singular, hot starts between similar problems)

  - `ClarabelMILPSolver`, providing the interface with the open-source
    interior-point solver [Clarabel](https://clarabel.org) (convex QP and LP
    problems with linear constraints, sparse, no integer variables), whose C
    interface `INSTALL.sh` builds with the Rust toolchain (cargo)

  - `ProxQPMILPSolver`, providing the interface with the open-source
    proximal augmented Lagrangian solver ProxQP of
    [ProxSuite](https://github.com/Simple-Robotics/proxsuite) (convex QP
    and LP problems with linear constraints, dense or sparse, no integer
    variables)

  - `PIQPMILPSolver`, providing the interface with the open-source
    proximal interior point solver [PIQP](https://github.com/PREDICT-EPFL/piqp)
    (convex QP and LP problems with linear constraints, dense or sparse,
    no integer variables)

  - `OSQPMILPSolver`, providing the interface with the open-source
    operator splitting solver [OSQP](https://osqp.org) (convex QP and LP
    problems with linear constraints, sparse, no integer variables)

  - `QPMADMILPSolver`, providing the interface with the open-source dual
    active-set solver [qpmad](https://github.com/asherikov/qpmad), of
    Goldfarb and Idnani (strictly convex QP problems with linear
    constraints, dense, the Hessian positive definite, no integer variables)

  - `QuadProgMILPSolver`, providing the interface with the open-source
    dual active-set solver [quadprog](https://github.com/quadprog/quadprog),
    the original implementation of the method of Goldfarb and Idnani (same
    problems as `QPMADMILPSolver`); quadprog is under the GPL, hence a
    MILPSolver built with it is too, and it is in no package

  - `HPIPMMILPSolver`, providing the interface with the open-source
    interior-point solver [HPIPM](https://github.com/giaf/hpipm), built on
    the linear algebra of [BLASFEO](https://github.com/giaf/blasfeo) for the
    small and dense problems of Model Predictive Control (convex QP and LP
    problems with linear constraints, dense, no integer variables); it is in
    no package

  - `PERMONMILPSolver`, providing the interface with PermonQP, the solvers
    of [PERMON](https://github.com/permon/permon) on
    [PETSc](https://petsc.org) for large sparse convex QPs, e.g., the duals
    of Support Vector Machines (convex QP problems with linear constraints
    whose Hessian is positive definite on the equalities, sparse, no
    integer variables); PETSc is large, hence `INSTALL.sh` installs them
    only if asked (`--with-permon`), and they are in no package

  - `PDHCGMILPSolver` (since SMS++ 0.9.0), providing the interface with
    the open-source first-order solver [PDHCG](https://github.com/pdhcg/PDHCG),
    a primal-dual hybrid conjugate gradient method, on the CPU or on a GPU,
    for large sparse problems that need no high accuracy (convex QP and LP
    problems with linear constraints and the second-order, exponential and
    power cones of `ConeConstraint`, no integer variables); it is not built
    on Windows, and it is in no package

- [MMCFBlock](https://gitlab.com/smspp/mmcfblock), defining the `MMCFBlock`
  for representing Multicommodity Min-Cost Flow problems (MMCF). The
  current version is rather crude and in desperate need of some love.

- [ScenarioReductionSolver](https://gitlab.com/smspp/scenarioreductionsolver),
  defining `Solver` classes for the discrete scenario reduction problem: given
  the finite set of scenarios carried by a `ScenarioReductionBlock` (through its
  `DiscreteScenarioSet`), they select a smaller representative subset that stays
  close to the full distribution in the (weighted) Wasserstein sense. It
  provides `ScenarioReductionSolver`, with four heuristics (Baseline, Dupacova
  forward selection, BestFit and FirstFit local searches), and
  `CSSCScenarioReductionSolver`, implementing Cost-Space Scenario Clustering.

- [SDDPBlock](https://gitlab.com/smspp/sddpblock), defining the `SDDPBlock` for
  multi-stage stochastic optimization problems solvable by the Stochastic
  Dual Dynamic Programming approach, the `SDDPSolver` that interfaces with
  the SDDP solver in the
  [StOpt project](https://gitlab.com/stochastic-control/StOpt), and the
  `SDDPGreedySolver` that solves the stages of one scenario one after the
  other, each with the approximation of the future cost the `SDDPBlock`
  holds, giving feasible solutions that evaluate (and bound from above) the
  decisions of `SDDPSolver`.

- [StochasticBlock](https://gitlab.com/smspp/stochasticblock), defining the
  `StochasticBlock` "meta-Block" that takes *any* "deterministic" `Block` and
  "makes it stochastic" by allowing to change some of its data in a very
  general and abstract way (using the `SMS++` "methods factory"). It also
  defines a `ScenarioGenerator` module that provides a general interface for
  generating scenario data (in the form that `StochasticBlock` uses) and its
  `DiscreteScenarioSet` implementation for the special case of discrete
  distributions (finite sets of scenarios). The latter also implements a
  general support for *scenario reduction* techniques, whose sub-problem is
  built through the `SMS++` factory, so that a
  `CapacitatedFacilityLocationBlock` (and the Solvers therein) can serve as
  such without the module being required to build this one.

- [tests](https://gitlab.com/smspp/tests), defining (complex) testers for
  several components of the project that require elements (`Block` and/or
  `Solver`) from different subprojects and that therefore are better not
  included in any specific subproject.

- [tools](https://gitlab.com/smspp/tools), defining some tools that can be
  useful for users (such as "main files" that take instances of problems
  and solve them) and that require elements (`Block` and/or `Solver`) from
  different subprojects so that they are better not included in any specific
  subproject.

- [TwoStageStochasticBlock](https://gitlab.com/smspp/twostagestochasticblock),
  a `:Block` that represents a two-stage stochastic programming problem
  contained in its inner `Block`. It currently supports the "Lagrangian
  version" of the formulation by building the explicit form of the two-stage
  stochastic problem by with N copies of the inner deterministic `Block` (one
  per scenario) and adding non-anticipativity constraints to ensure first-stage
  variables are the same across all scenarios, but it will eventually be
  extended to the "Benders' version".

- [MultiStageStochasticBlock](https://gitlab.com/smspp/multistagestochasticblock),
  a `:Block` that represents a multi-stage stochastic programming problem as an
  aggregation of `TwoStageStochasticBlock`, holding one of them per outer-stage
  scenario and tying the first-stage here-and-now variables across them with an
  outer layer of non-anticipativity constraints.

- [SVMBlock](https://gitlab.com/smspp/svmblock), defining the `Block` for the
  training problem of a *Support Vector Machine*, both the classifier and the
  regressor, together with the ad hoc `SMOSolver` and with `LIBSVMSolver` and
  `LIBLINEARSolver`, which hand the problem over to
  [LIBSVM](https://www.csie.ntu.edu.tw/~cjlin/libsvm/) and to
  [LIBLINEAR](https://www.csie.ntu.edu.tw/~cjlin/liblinear/). The abstract
  representation encodes either the training problem itself or its Wolfe
  dual, and the samples can be dealt out to chunks tied by consensus
  constraints, which is the structure a Lagrangian, or equivalently a
  Dantzig-Wolfe, decomposition attacks.

- [SATBlock](https://gitlab.com/smspp/satblock), defining the `Block` for the
  satisfiability problems of the propositional logic and for their weighted
  partial MaxSAT version, whose abstract representation is the MILP
  formulation, so that the `:MILPSolver` and the decompositions of SMS++ work
  on it as they are, together with `SATSolver`, the base of the `Solver` that
  hand the clauses to a SAT solver (`CaDiCaLSATSolver` for
  [CaDiCaL](https://github.com/arminbiere/cadical) and `MiniSATSolver` for
  [MiniSat](https://github.com/stp/minisat)), which also solves the weighted
  MaxSAT by the core-guided algorithm OLL.

- [CSPBlock](https://gitlab.com/smspp/cspblock), defining the `Block` for
  the constraint satisfaction problems of constraint programming (CP) and
  for their weighted version, whose physical representation is the
  universes and the current domains of the variables and a catalogue of
  constraints (tables, linear, alldifferent, element, cumulative), each hard
  or soft, read from a subset of FlatZinc.

- [PlanningBlock](https://gitlab.com/smspp/planningblock), defining the
  `Block` for the classical planning tasks in the finite-domain (SAS+)
  representation, read from the file `output.sas` of Fast Downward, with one
  `MCFBlock` per state variable on its domain transition graph, linked by the
  counts of the operators or, over a horizon, by the operators of each step,
  so that `LagrangianDualSolver` decomposes it.

- [SatellitesBlock](https://gitlab.com/smspp/satellitesblock), defining the
  `Block` for the Satellite Constellation Design Problem, i.e., choosing the
  orbits of a constellation of satellites so as to minimize either their
  number or the sum over the targets of the maximum revisit times:
  `SatelliteBlock`, `SingleTargetBlock`, `MultiTargetBlock` and the
  `ConstellationBlock` that aggregates them for the continuous version of the
  problem, `DiscreteSatelliteBlock` and `DiscreteConstellationBlock` for the
  version where the observability threshold of each satellite takes one of
  finitely many levels, together with the heuristics `SatelliteSolver` and
  `DiscreteSatelliteSolver`.

- [MultiKnapsackAssignBlock](https://gitlab.com/smspp/multiknapsackassignblock),
  defining the `Block` for the Multiple Knapsack Assignment Problem, i.e.,
  placing items partitioned into classes in knapsacks, each of which is given
  at most one class and holds items of that class within its capacity, so as
  to maximize the total profit: its sub-`Block` are the `BinaryKnapsackBlock`
  of the pairs of a knapsack and a class, linked by the constraints that
  assign each item to at most one knapsack and each knapsack at most one
  class.

- [GeneralizedAssignmentBlock](https://gitlab.com/smspp/generalizedassignmentblock),
  defining the `Block` for the Generalized Assignment Problem, i.e.,
  assigning each job to exactly one agent, within the capacity of the
  agent, at the minimum total cost: its sub-`Block` are the
  `BinaryKnapsackBlock` of the agents, linked by the assignment constraints.

- [HQPBlock](https://gitlab.com/smspp/hqpblock), defining the `Block` for
  hierarchical (lexicographic) quadratic programs, i.e., a sequence of
  levels each of which minimizes the violation of its tasks, equalities and
  inequalities, while keeping those of the levels above at their optimum, as
  in the hierarchical Model Predictive Control of robots: `HQPBlock` writes
  them as one model in the original variables, which goes from a level to
  the next one, and from a step of the control to the next one, by
  `Modification`, so that an active-set `:MILPSolver` restarts from the
  previous solution, and `HQPSolver` solves its levels one after the other
  with an inner `Solver` taken from a `BlockSolverConfig`.

- [SingleFlowDCRBlock](https://gitlab.com/smspp/singleflowdcrblock),
  defining the `Block` for Delay-Constrained Routing problems, i.e., routing
  flows on a network at minimum cost so that the worst-case end-to-end delay
  of each of them, as given by a network-calculus formula, meets its
  deadline: `SingleFlowDCRBlock` for one flow, `MultiFlowDCRBlock` for
  several of them sharing the arc capacities, together with the
  `SingleFlowDCRBendersSolver` that solves the single-flow problem by a
  Benders scheme with a nested Lagrangian relaxation.

- [UCBlock](https://gitlab.com/smspp/ucblock), defining several `Block` for
  Unit Commitment problems: the general `UCBlock` "root" class, several
  `Block` for specific generating units (`UnitBlock`) and interconnect
  networks (`NetworkBlock`), with some specialized `Solver`.

- [pySMSpp](https://github.com/SPSUnipi/pySMSpp), the Python interface of
  SMS++, which builds the netCDF files of SMS++ models, runs the SMS++ tools
  on them and reads their results back.

- [pypsa2smspp](https://github.com/SPSUnipi/pypsa2smspp), which translates
  a [PyPSA](https://pypsa.org) energy-system network into the corresponding
  SMS++ model (a `UCBlock`, possibly within an `InvestmentBlock` for capacity
  expansion, or within a `TwoStageStochasticBlock` or a
  `MultiStageStochasticBlock` for its stochastic versions), solves it
  through pySMSpp, which it requires, and maps the solution back onto the
  network.

  Both are Python packages (`pip install pysmspp pypsa2smspp`) that CMake
  does not build, and their submodules are only initialized on request,
  e.g., `git submodule update --init pySMSpp pypsa2smspp`.



## Getting started

The [installation guide](https://gitlab.com/smspp/smspp-project/-/wikis/Installing-SMS++)
of the wiki describes every way of installing SMS++: the ready-made packages
(the PPA of the project for Ubuntu, conda-forge, the Homebrew tap and the vcpkg
registry of SMS++, and the recipes of the AUR, Conan, Spack, Nix, MSYS2 and
xmake), the `INSTALL.sh` and `INSTALL.ps1` scripts, which install the
dependencies and build SMS++ in one go with the toolchain chosen (the records
of [`toolchains.tsv`](toolchains.tsv)), each dependency by the installer of
the module that uses it (the records of [`packages.tsv`](packages.tsv)) and
only for the modules of the build (`--modules`, or those turned on by
`ccmake`), and the build of the sources by CMake, inside a CMake
project and by the makefiles, on Linux, macOS and Windows. A module left out
of the build can be had later, when a program asks for one of its classes
(since SMS++ 0.9.0): the program says which module it is and how to get it,
and with `SMSpp_RESOLVE=on` it builds the module itself, in the build tree of
the umbrella or in the installation of `INSTALL.sh` (see section 18.8 of the
[User Manual](#user-manual)). The options of the
build, and the location of the external libraries, are in [Customize the
Configuration](https://gitlab.com/smspp/smspp-project/-/wikis/Customize-the-Configuration),
and the [`CMakeLists.txt`](CMakeLists.txt) of the umbrella is a quick reference
on the requirements of each module and on the dependencies among the modules.

## First steps

Besides the [User Manual](#user-manual), the
[tests](https://gitlab.com/smspp/tests) repository can be useful to get a
first look at possible ways of using `SMS++`. In particular the three
tests `LagrangianDualSolver_Box` (in `tests/SMS++/AbstractBlock`), `MMCFBlock` and
`UCBlock` all build, or load from file, a `:Block` amenable
to Lagrangian relaxation, register the `Solver` (such as a `:MILPSolver` and a
`LagrangianDualSolver`) to it, properly configure them if needed (mostly,
but not exclusively, using `Configuration` files) and run them
to verify that they give the same answer. The `LagrangianDualSolver_Box`
test also shows how one can use SMS++ to build "normal" models a-la
algebraic modelling language using `AbstractBlock`, as opposed to
programming a whole `Block` from scratch, more of which can be found, e.g.,
in `tests/SMS++/LagBFunction` and `tests/SMS++/PolyhedralFunction`. Furthermore,
provides an example on how to (randomly) modify the `:Block` and re-solve
it many times (still checking that the results agree), showcasing the
crucial `Modification` `SMS++` concept whereby changes in the `:Block` are
automatically forwarded to all concerned `Solver`. Other similar examples
can be found in basically all the other tests.

The `MMCFBlock` and `UCBlock` versions rather
provides examples about using full-featured "pre-built" `:Block`, each of
which is "structured" and therefore has sub-`Block` inside of possibly
different types that can possibly be solved by specialised `:Solver`; c.f.,
e.g., the [MMCFBlock](https://gitlab.com/smspp/mmcfblock),
[MCFBlock](https://gitlab.com/smspp/mcfblock) and the
[UCBlock](https://gitlab.com/smspp/ucblock) repo, respectively.


## Getting help

If you need support, you want to submit bugs or propose a new feature for an
individual module, see the *Getting help* section for that module.

If you need support on the project installation, you can check out the
[installation
guide](https://gitlab.com/smspp/smspp-project/-/wikis/Installing-SMS++)
or the [troubleshooting
page](https://gitlab.com/smspp/smspp-project/-/wikis/Troubleshooting)
in our Wiki.

If your issue is not covered by our guides, or you want to propose a new
module, you can [open a new
issue](https://gitlab.com/smspp/smspp-project/-/issues/new).


## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details on our code of
conduct, and the process for submitting merge requests to us. To contribute
to the individual projects, see the Contribute section for those. The code
and the configurations follow a style that the pipeline of every merge
request checks, and `scripts/smspp-format` applies with the formatters of
the submodule `scripts/code-style` (see CONTRIBUTING.md and the page
[Code style](https://gitlab.com/smspp/smspp-project/-/wikis/Code-style) of
the wiki, which also says how to install the hook of git that checks a
commit of SMS++ before it is made).

Contributing entirely new subprojects, i.e., either new `:Block` for your
favourite class of optimization models and/or new `:Solver` implementing your
favourite solution method (very general or specialised to a very narrow class,
everything is useful) is extremely welcome. The `SMS++ Project` maintainers
will bend backwards to help you develop them and will be happy to host them in
the umbrella repository and integrate them with the rest of the
`SMS++ Project`. This being open source, of course it is your choice whether
you do it, if you will release your code and which license will it be
released under. However, `SMS++` is a community project, and we humbly suggest
you to consider participating in it with the rules we have been setting.

The easiest way to start a new module is the
[ModuleTemplate](https://gitlab.com/smspp/smspp-project/-/wikis/Creating-a-new-module) repository (in
the private `smspp-develop` group of the SMS++ developers), a ready-to-use
skeleton of a `SMS++` module in the standard layout (CMake and
makefiles builds, GitLab and GitHub CI, a factory-registered stub class, a
smoke test wired into CTest, and all the standard boilerplate). Its `init.sh`
script renames everything after your module, wires the declared dependencies
and registers the module as a submodule of the umbrella project, so that you
only have to put your classes in `include/` and `src/`; see its README for
the details.

Constructive criticisms and proposals about changing these rules (the umbrella
repository organisation and whatnot) are very welcome. In fact, we believe that
the `SMS++ Project` underlines the need for a software distribution mechanism
for projects that are at the same time tightly-knit together and composed of
largely independent units that we don't seem to see around, but if we have
missed it we'd be happy for a tip.


## Authors

These authors are for the umbrella project alone. Check the individual
projects for their respective authors.

### Current Lead Authors

- **Antonio Frangioni**  
  Dipartimento di Informatica  
  Università di Pisa

- **Donato Meoli**  
  Dipartimento di Informatica  
  Università di Pisa

### Main past contributors

- **Rafael Durbano Lobato**  
  Dipartimento di Informatica  
  Università di Pisa

- **Niccolò Iardella**  
  Dipartimento di Informatica  
  Università di Pisa


## License

This code is provided free of charge under the [GNU Lesser General Public
License version 3.0](https://opensource.org/licenses/lgpl-3.0.html) -
see the [LICENSE](LICENSE) file for details.


## Disclaimer

The code is currently provided free of charge under an open-source license.
As such, it is provided "*as is*", without any explicit or implicit warranty
that it will properly behave, or it will suit your needs. The Authors of
the code cannot be considered liable, either directly or indirectly, for
any damage or loss that anybody could suffer for having used it. More
details about the non-warranty attached to this code are available in the
license description file.


## Acknowledgements

The development of `SMS++` has greatly benefited from the contributions
of the following projects:

- "Consistent Dual Signals and Optimal Primal Solutions", funded by the
  [Gaspard Monge program for Optimization and Operations Research](http://www.fondation-hadamard.fr/fr/PGMO).

- [plan4res](https://www.plan4res.eu), grant agreement No 773897 within
  European Union's Horizon 2020 research and innovation programme.

- "Multilevel Heterogeneous Distributed Decomposition for Energy Planning
  with SMS++", funded by the
  [Gaspard Monge program for Optimization and Operations Research](http://www.fondation-hadamard.fr/fr/PGMO).

- "Optimization under Uncertainty with SMS++", funded by the
  [Gaspard Monge program for Optimization and Operations Research](http://www.fondation-hadamard.fr/fr/PGMO).
