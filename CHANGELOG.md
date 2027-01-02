# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `ThermalUnitExtDPSolver` of UCBlock has `intWCtgIntervals`,
  `intBoundLag` and `intBoundLagSteps` with the names and the values of
  those of `ThermalUnitDPSolver`, and `intCBRoles`, the bound of the
  completion by the roles of the instants; section 6.4 and appendix D of
  the manual say so, and the batteries of `tests/UCBlock` attach them

- `InvestmentBlock` gives a feasibility cut also where a unit is replicated:
  the coefficient of its copies is read by
  `"UCBlock::get_replicate_feasibility_cut"`, which solves one copy of the
  unit by the `Solver` that `"UnitBlockConfig"` of the `InvestmentFunction`
  gives; sections 15.3 and 15.5 and appendix D of the manual say so

- `--modules=<Module>,...|all` of `INSTALL.sh` (`-modules` of
  `INSTALL.ps1`), the modules whose dependencies are installed, with the
  modules they need as `SMSPP_MODULE_DEPENDENCIES` says, SMS++ being
  configured with them on and the others off; without it, the modules that
  the `CMakeCache.txt` of the build of the clone turns on (e.g., by
  `ccmake`), and else all of them. The new column `users` of `packages.tsv`
  says which modules use each dependency; `ci/installers-plan` has the
  cases `gcc-modules`, `msvc-modules` and `gcc-cache`

- the column `license` of `packages.tsv`, `yes` for a dependency whose
  installation accepts a license for the user (Gurobi, MOSEK), which the
  resolver of SMS++ leaves to the user; the manual (chapter 18 and
  appendix D) describes the externals that the resolver installs by the
  installers of the modules, the trust in the owners of the tree (which
  the loader asks of the directories of the tables as well, neither asking
  the group of a directory above with the sticky bit, as `/tmp`, and both
  trusting a group whose members may already become the superuser, as
  `admin` of macOS in the prefix of Homebrew), the journal of the resolver
  and `SMSpp_first_available()`

- the job `interface` of the workflow `Tables` and `module-interface` of
  GitLab, which write again the interface of the C++20 module of the core,
  `SMS++/src/SMSpp.cppm`, from its headers with the flags of a
  configuration of `SMS++` alone (`smspp_module_exports.py --beside`),
  which builds nothing, and fail on a difference, at each push, while those
  of the other modules stay with `nightly:modules`

- The manual (chapter 18) describes `SMSppRunner`, the runner of the
  external commands of the core, and the resolver, off by default, which
  with `SMSpp_RESOLVE` on builds the module of a missing class in the
  build tree of the umbrella or in the installation of `INSTALL.sh`

- `packaging/tarball.sh` writes at the root of the tarball, which has no
  `.git`, the pins of the submodules, `smspp-pins.tsv`, by
  `SMS++/cmake/SMSppPins.cmake`, which the core then installs next to the
  map of the classes; it needs `cmake`, which the jobs `packaging:tarball`
  and `release_job` install

- the workflow `Module all`, which builds and installs SMS++ alone in a
  prefix, checks that the pins it installs are those of the gitlinks and
  that a tree with no `.git` copies the same from the file of
  `tarball.sh`, then builds `BinaryKnapsackBlock` out of the umbrella
  against the installed core by its target `BinaryKnapsackBlock_all` alone,
  without its tests, and installs it with `cmake --install`, with the
  static and with the shared libraries; it runs when `SMS++`,
  `BinaryKnapsackBlock`, `tarball.sh` or the workflow change

- `packaging/gen_class_map.py`, which writes `SMS++/lib/smspp-classes.tsv`,
  the map of the classes of the modules by which the core says, when a
  program asks for a class of a module that is not there, which module has
  it and how to get it [see `SMSpp_resolve_class()` in `SMSFactory.h`], and
  copies there `deps.tsv`, `packages.tsv` and `toolchains.tsv`, which the
  core installs next to the map for the installers of the modules; its
  `--check <build>` fails if the map in SMS++, or a copy, is not the one
  that the sources give, with the command to run, or if a table of the
  plugins of the build (its `SMSpp_PLUGIN_DIR`, which holds no plugin of a
  test) has a class that the map has not, and is run by the job
  `linux-plugins` of the workflow `Platforms`, which also checks the line
  on a back-end of `MILPSolver` that is not built, and by `nightly:build`;
  `ClassMap_test` is among the unit tests of `Platforms`; a class whose
  registration an `#ifdef` of a macro that the module does not define
  skips is not in the map, and one registered by hand (`PrimalDual` of
  `SubGradSolver`, in two factories) is there by its
  `SMSpp_record_class()`; `--tables --check` checks the copies alone, on
  every push by the workflow `Tables` and by the job `class-map-tables`,
  and `Deps bump` brings the copy in SMS++ up to date on a branch and a
  merge request of SMS++ that the one of the umbrella pins; an external
  that a class needs at run time only is written `<name>:run`, i.e., one
  that a branch of the `CMakeLists.txt` of the module builds the target
  without, under an option `*_RUNTIME`, which the record names
  (`cplex:run=MILPSolver_CPLEX_RUNTIME` of `CPXMILPSolver` and
  `gurobi:run=MILPSolver_GUROBI_RUNTIME` of `GRBMILPSolver`, which open the
  library when they are used, while `MOSEKMILPSolver`, which links MOSEK, keeps `mosek`), and a
  record of `packages.tsv` that the installer of the module installs and
  its `CMakeLists.txt` does not name, given to the class whose name begins
  with it (`flatzinc:run` of `FlatZincCSPSolver`, the bundle of MiniZinc,
  and `fastdownward:run` of `FastDownwardSolver`, Fast Downward or
  Scorpion); the externals named by the condition of the `if()` that adds
  a source are those of its classes, whence `record` of
  `RECORDBinaryKnapsackSolver`

- the workflow `Class map` (`class-map.yml`), which on every push to
  `develop` writes the map of the classes out of the modules pinned, on
  the `develop` of SMS++, and, when a module has added or removed a class,
  proposes it by a merge request of SMS++ and one of the umbrella that pins
  it, an open one with the same map being left alone and one with another
  map closed (`ci/class-map`), by `ci/gitlab-mr`, which also makes the
  merge requests of `Deps bump`; the job `class-map` of GitLab does the
  same when GitLab runs the pipeline and has the variable `GITLAB_TOKEN`;
  meanwhile `--check <build>` checks the tables of the build against the
  map written from the sources, and a map of SMS++ that lags behind it is
  a warning, so that `linux-plugins` and `nightly:build` do not go red
  between the pin of a module with a new class and the merge

- `channels.tsv`, the channels of the core and what gets a module in each,
  out of which `SMSpp_resolve_class()` writes its line, rather than out of
  a table in its code; `packaging/gen_class_map.py` copies it in
  `SMS++/lib` with the other tables and checks the copy, and a new channel
  is a new record of it

- the variable `CI_ON_GITHUB` of the group: set to 1, no pipeline of GitLab
  is created, in the umbrella and in every module (`ci/workflow.yml`,
  included by `ci/changelog.yml`), and the CI runs on the mirrors of
  GitHub, whose jobs post their state on the commit of GitLab as running
  at their start and with their outcome at their end, linked to the run
  (`.github/actions/gitlab-status`, called by `platforms.yml`,
  `batteries.yml`, `docker-image.yml` and the `ci.yml` of the modules,
  with the access token of GitLab in the secret `GITLAB_STATUS_TOKEN` of
  the organization `SMSpp-Project`, which every mirror inherits)

- the workflow `ci-quota-switch.yml`, which every quarter of an hour, and
  at each push on develop of the umbrella, sets
  `CI_ON_GITHUB` to 1 in the umbrella and in every module when a job of
  GitLab fails because the minutes of CI of the group are spent, runs again
  on GitHub the commits that their failure left red and those whose push
  started no run on the mirror (develop and master always, every branch
  while the switch is on), and deletes the
  variables when a job of one second on the branch `ci-quota-probe` runs
  again, or in the next month (the job may fail, so that the probe that
  finds the minutes still spent is no failed pipeline, mailed by GitLab);
  a `CI_ON_GITHUB` set by hand is left alone

- `ci/gitlab-on-github` and the reusable workflow `gitlab-ci.yml`, which
  the workflow `CI` of the umbrella and of every module calls: the pipeline
  of GitLab of the project, read from its `.gitlab-ci.yml` (includes,
  extends, `!reference`, rules, `only`/`except`, variables, caches and
  artifacts), run on GitHub job by job in the image of each, the stages one
  after the other, every job posting its state on the commit of GitLab
  under its own name. It runs on develop and master, and on any push when
  `CI_ON_GITHUB` is 1 or the pipeline of GitLab of the commit failed for
  the minutes, which also turns the switch on; a branch with an open merge
  request runs the pipeline of the merge request, and the schedules of the
  umbrella, the nightly and the CHANGELOG of every module, run with
  `CI_ON_GITHUB` on; as the runners of the organization are shared, a
  stage of develop, of master or of a tag runs up to 8 jobs at once, one of
  another branch up to 2

- `docs/wiki`, the pages of the wiki of the project that do not change
  with the version (the conventions of the development, the process of the
  merge requests and of the releases, and the new pages Releases, Roadmap
  and Installing SMS++, the channels with the guide of each version),
  moved there from its wiki repository, which the job `wiki` of the CI
  makes their copy on each push to `develop` that changes them
  (`wiki-publish`, which stops if the wiki holds a change that `docs/wiki`
  has not), so that a page is changed by a merge request with the code it
  describes

- the documentation of each version on GitLab Pages, at
  `https://smspp.gitlab.io/smspp-project/<version>/` from the tag and at
  `/latest/` from `develop`, kept in the generic package `smspp-docs` so
  that a version is built once (`ci/docs-versions`), the old addresses
  without the version going to `/latest/`; the pages of the wiki that
  change with the version are pages of the web site of the manual
  (`manual/guides`: getting started, Python, the configuration, vcpkg,
  troubleshooting)

- appendix E of the manual, the installation guide, one section per
  channel (the source tree by CMake and by the makefiles, `INSTALL.sh`,
  `INSTALL.ps1`, the PPA, conda-forge, Homebrew, vcpkg, Conan, Spack, Nix,
  the AUR, MSYS2 and xmake), followed by the tools and the dependencies one
  by one, which the build takes from `manual/install` (`include.lua` for
  the PDF, `hooks.py` for the site)

- `ci/guide-check`, which keeps the installation guide true: the options
  of `INSTALL.sh` and `INSTALL.ps1` against its table and `packages.tsv`,
  the files and the syntax of its command blocks and the links between the
  pages of the wiki and of the manual (job `wiki-check`, and `guide-check` of the workflow
  Platforms of the GitHub mirror), while the commands of the guide are run
  by the jobs that install by them (`packaging:spack` and `packaging:conan`,
  `INSTALL.sh` and `INSTALL.ps1` in Platforms, and the new `guide-packages`
  of Platforms, which installs from the PPA, conda-forge and Homebrew as a
  user does)

- the CMake build stops when `BranchAndXSolver`, `PlanningBlock` and
  `UCBlock` pin different commits of PBeFS in their `cmake/PBeFS.cmake`,
  since they share the copy of the first one added and the pins of the
  others would be ignored, unless `FETCHCONTENT_SOURCE_DIR_PBEFS` is given

- `.github/workflows/translate.yml`, the translation of a suite of
  downward-benchmarks into the tasks of the package `planning-sas` of
  `PlanningBlock` on GitHub Actions, as its job `translate` of GitLab does,
  the manifests (with the axioms and the conditional effects of each task)
  as the artifacts of the run with the logs of the tasks not translated;
  its inputs `domains` and `label` translate only some domains into files
  of their own name

- `--toolchain` (`-toolchain`), the toolchain of `toolchains.tsv` with
  which `INSTALL.sh` and `INSTALL.ps1` build (by default the first of the
  system, or the one of `SMSPP_TOOLCHAIN`, or the one chosen from a menu on
  a terminal), `--method=package` (`-method package`), which installs the
  package of SMS++ of the channel of the toolchain (the PPA on Ubuntu, the
  tap of Homebrew on macOS) and builds nothing, and `--jobs` (`-jobs`), in
  place of `MAX_JOBS`, which is still read; `INSTALL.ps1` has all the
  `-without<Dependency>` of `INSTALL.sh` (`-withoutHighs`, `-withoutStopt`,
  `-withoutAblemon` and so on, and `-withPermon`), since the ports of
  vcpkg that a dependency needs are a feature of `vcpkg.json`, all on by
  default, and a module that needs a dependency that is skipped is turned
  off on Windows too; the job `windows-vs2022` of `platforms.yml` builds
  without quadprog

- `toolchains.tsv`, the toolchains with which the scripts build (the
  compilers, the generator of CMake, whether the C++20 modules are built,
  the package manager of the libraries and the programs installed first),
  and `packages.tsv`, how each package manager gives each dependency (its
  packages, the installer of the module that installs it, or none, and
  then the modules that are turned off), which `INSTALL.sh`, `INSTALL.ps1`
  and `packaging/gen_recipes.py` (for the AUR and MSYS2) read in place of
  their own lists, by helpers that `./installers check` keeps the same in
  the two scripts and checks against `vcpkg.json` and
  `packaging/modules.py`; `--dry-run` (`-dryRun`) prints what a run would
  install and how it would configure SMS++, `--help` (`-help`) the options,
  and the job `installers-plan` compares the dry runs of every toolchain
  with the plans of `ci/plans`

- the toolchain `clang-cl` of `INSTALL.ps1`, the Clang of Visual Studio by
  its toolset `ClangCL`, which `INSTALL.ps1` adds to the Visual Studio it
  finds where it is not there, on the ports of vcpkg; in `platforms.yml`,
  `windows-msvc` runs with both `msvc` and `clang-cl`, `windows-wsl` runs
  the command that `INSTALL.ps1 -toolchain wsl` prints in the Ubuntu of WSL
  and the tests there, `ubuntu-lts` with
  `gcc` also on the arm64 runner of Ubuntu (where the tests of CSPBlock
  with MiniZinc may fail, as MiniZinc has no bundle for Linux on arm64),
  `macos` runs the tests of MILPSolver and those of CSPBlock with MiniZinc
  as on Linux, and `windows-plugins` builds `GRBMILPSolver` and `CPXMILPSolver` again to
  open Gurobi and CPLEX at run time, and checks that they say so when they
  find none and that Gurobi is opened once it is there

- `./installers check` compares `INSTALL.sh` and `INSTALL.ps1` side by
  side (their sections, their helpers pair by pair, their options with
  their defaults, the columns of the tables they read and their exit
  codes), and the options of the `.sh` and of the `.ps1` of each installer
  of a module, what only one of them has being listed in it with its
  reason, so that the job `installers` of the CI stops on any other
  difference

- `INSTALL.ps1 -toolchain wsl`, which builds nothing: it says whether WSL
  is there, and prints the command of `INSTALL.sh`, with the options given,
  that installs SMS++ in the distribution of WSL

- the toolchains `ucrt64` and `clang64` of MSYS2 (the GCC of UCRT64 and the
  Clang of CLANG64, by Ninja, on the packages of MSYS2): `INSTALL.ps1
  -toolchain ucrt64` installs MSYS2 where it is not there, brings its
  packages up to date and hands over to `INSTALL.sh`, which it runs in a
  shell of the environment with the same options, and which also runs by
  itself in such a shell, with no Visual Studio, Chocolatey, vcpkg or
  MS-MPI; the installers of the modules build the open-source QP solvers,
  Clarabel, abLEMON and RECORD there, and run their installers in
  PowerShell for Gurobi, MOSEK, SCIP and the MiniZinc bundle;
  `extlib/makefile-default-paths-mingw`, which CMake and the makefiles take
  in a shell of MSYS2 in place of `makefile-default-paths-win`; the jobs
  `windows-msys2` of `platforms.yml` run `INSTALL.ps1` with both, then the
  unit tests, the tests of MILPSolver, those of CSPBlock with MiniZinc and
  the makefiles, as on Linux, with SDDPBlock left out (StOpt has no build
  in MSYS2); `ci/installers-plan` has their plans, and the record `msys2`
  of `deps.tsv` gives the archive of MSYS2 that `INSTALL.ps1` unpacks

- the toolchain `clang` of `INSTALL.sh` on Debian, Ubuntu and their
  derivatives: Clang on the libstdc++ of GCC, by Ninja, with its
  `clang-scan-deps` and the OpenMP of LLVM, so that the C++20 modules of
  SMS++ are built where the check of the core says they can be; the job
  `ubuntu-lts` of `platforms.yml` runs `INSTALL.sh` with `gcc` and with
  `clang`, the image of the CI is made by `INSTALL.sh` with both, and
  `nightly:modules` takes Clang and Ninja from it, and a build tree of
  SMS++ made by another generator than that of the toolchain is
  configured afresh

- `deps.tsv`, the third-party sources of SMS++, one record each with its
  repository, its files, how its latest version is found, the cap of its
  version where a newer major one breaks SMS++ and a fallback: `INSTALL.sh`,
  `INSTALL.ps1` and the installers of the modules read it by helpers that
  all of them share (`dep_version`, `dep_url` and `dep_source`, in
  PowerShell `Get-DepVersion`, `Get-DepUrl` and `Get-DepSource`, which
  `./installers check` checks to be the same everywhere), and take each
  dependency at its latest release at run time, at the fallback when the
  latest cannot be read, and at a fixed commit where there is no release
  (RECORD, Scorpion), so that no version is written in a script

- `deps`, whose `bump` brings the fallbacks of `deps.tsv` (by
  `packaging/third_party.py bump`, for a source whose places are all in
  the umbrella; one pinned also in a submodule is listed with the command
  that moves it) and the builtin-baseline of `vcpkg.json` up to date (with
  `--caps`, the caps), and `.github/workflows/deps-bump.yml`, which runs it
  every week and opens a merge request on GitLab for each of the two,
  which the CI tries; the job `deps` of `platforms.yml` runs it with
  `--dry-run`

- `FASTQPAMILPSolver` of `MILPSolver`, the branch-and-bound of Buchheim
  et al. (2016) for the strictly convex MIQPs with few rows, which needs no
  library: it is in the list of the `:MILPSolver` of `README.md`, and the
  manual gives it in the introduction (chapter 1), in the installation
  (chapter 2), in Table 6.2 with its duals and its Hessian, among the
  `:MILPSolver` that do not solve a min-cost flow (R1), in the map of the
  concepts (appendix D), and its paper in the bibliography

- `MILPRelaxationSolver` of `MILPSolver`, the base between `MILPSolver`
  and every `:MILPSolver`, which makes each of them a `RelaxationSolver`
  of `BranchAndXSolver` (a branch being a change of the bounds of an
  integer variable, written in the engine only by `GRBMILPSolver`,
  `CPXMILPSolver`, `HiGHSMILPSolver` and `SCIPMILPSolver`), and the cones
  of `ConeConstraint` taken by `MOSEKMILPSolver` and `ClarabelMILPSolver`
  and refused by the other classes; the manual says so in chapters 6
  and 16 and in appendix D

- the submodule `PlanningBlock`, with the option `BUILD_PlanningBlock`
  (which needs `MCFBlock`), for the classical planning tasks in the
  finite-domain representation, read from the file `output.sas` of Fast
  Downward, with one `MCFBlock` per state variable linked by the operators;
  the user manual has it in the introduction and in Appendix D, and the
  README among the modules, and `packaging/modules.py` with the recipes
  written again, so that the packages have it from the next release;
  its `PlanningRelaxationSolver` lets `BranchAndXSolver` enumerate the plans
  by their prefixes, with the cost of the prefix plus the bound of an inner
  `:Solver` from the state it reaches, which section 16.12 and Table 16.4 of
  the manual describe, and its `FastDownwardSolver` runs the planner Fast
  Downward (or Scorpion) on the task as a separate process: `INSTALL.sh`
  and `INSTALL.ps1` build the planner from its release unless given
  `--without-fastdownward` (`-withoutFastdownward`), and chapter 2 and
  Appendix D of the manual and the installation page of the wiki say so;
  its `PlanningSearchSolver` finds an optimal plan by A* over the states of
  the task (HDA* on several workers) with the searches of PBeFS, the bound
  of an inner `:Solver` from a state being its heuristic, as Appendix D
  and chapter 2 say;
  Appendix D also describes its structures over groups of variables and of
  the star topology (the latter for `BendersDecompositionSolver`) and how
  its initial state, goal, costs and operators are changed in place, and
  the suite `tests/PlanningBlock` cross-checks a `:MILPSolver` and a
  `LagrangianDualSolver` on its structures; Appendix D also says how it is
  the scenario of a `TwoStageStochasticBlock` or of a
  `MultiStageStochasticBlock`, with the design costs of its operators, and
  the stage of an `SDDPBlock`, with a future cost on its final state, which
  `sddp_solver` solves, also as SDDiP with the copy of the state and a soft
  goal, and its groups of the systematic generator of Fast Downward and
  the combination of the labels

- the nested Benders form of a `MultiStageStochasticBlock`
  (`get_Benders_form()`, at any depth and in both formats), whose
  subproblems a `BendersDecompositionSolver` solves by another one, the
  MILP regime giving the dual solution of a continuous master in the scale
  of the value; Chapter 14 of the user manual describes it, and Appendix D
  says so of `MultiStageStochasticBlock`

- the job `ubuntu-lts` of `.github/workflows/platforms.yml` runs `INSTALL.sh`
  on the Ubuntu 24.04 of the runner, with the packages of the distribution,
  older than those of the image of the nightly pipeline (e.g., Boost 1.83,
  for which `CSPBlock` writes the shim of Boost.Process v1), then the unit
  tests and the makefiles of every module, as on macOS

- `CSPBlock`, the module of the `Block` of the constraint satisfaction
  problems of constraint programming (CP): the submodule, `BUILD_CSPBlock`,
  the feature `csp` of the smspp port of the vcpkg registry, the module in
  `packaging/modules.py`, with the recipes written again, its headers in
  the `INPUT` of `doxygen/Doxyfile`, and the MiniZinc bundle that its
  `FlatZincCSPSolver` runs, installed as a dependency by `INSTALL.sh` (with
  `minizinc` on the `PATH` and the libraries of the graphical interface its
  Gecode is linked with) and by `INSTALL.ps1`, unless `--without-flatzinc`
  (`-withoutFlatzinc`); its tool `cspblock_solver` is the package
  `smspp-csp` of the recipes

- the tool `trace` of `tools`, which writes as JSON lines the search of
  each `Solver` of a `BlockSolverConfig` on a DIMACS, MPS or LP file, by the
  new events of `SATBlock`, `MILPSolver` and `BranchAndXSolver`: the package
  `smspp-trace` of the recipes, and section 6.8 of the user manual

- `GeneralizedAssignmentBlock`, the module of the `Block` of the Generalized
  Assignment Problem, one `BinaryKnapsackBlock` per agent linked by the
  assignment constraints: the submodule, `BUILD_GeneralizedAssignmentBlock`,
  which turns on `BUILD_BinaryKnapsackBlock`, the feature `gab` of the smspp
  port of the vcpkg registry, the module in `packaging/modules.py`, with the
  recipes written again, and its headers in the `INPUT` of
  `doxygen/Doxyfile`

- the headers of PBeFS and ADS, which `BranchAndXSolver` uses for the
  branch-and-bound of PBeFS: `extlib/makefile-libPBeFS` and
  `extlib/makefile-libADS`, with `PBeFS_ROOT` and `ADS_ROOT` in the default
  paths; the release tarball carries their sources in `third-party/`, at
  the commits of `packaging/modules.py`, which `packaging/third_party.py`
  checks against those that `BranchAndXSolver` and PBeFS pin, and the
  `CMakeLists.txt` of the umbrella gives them to `BranchAndXSolver` in place
  of the download, so that the recipes build it without fetching anything;
  the makefiles of the nightly take them from there too

- `packaging/third_party.py check` and `bump <source> [<ref>]`: the first
  compares, with no network, the pins of the sources of third parties that
  the build, the recipes, the vcpkg registry and the installers of the
  modules fetch (FastFlow, RECORD, PBeFS, ADS, StOpt, abLEMON, netCDF-C++,
  the ports of the registry, MiniZinc, Fast Downward, and the releases and
  the commit that the installers of `BinaryKnapsackBlock`, `SDDPBlock`,
  `MCFLemonSolver`, `SATBlock` and `MILPSolver` take, which pin them in
  place of the head of a branch or of the latest tag at installation time,
  HiGHS at the 1.16.0 of the overrides of `vcpkg.json`) in all their places,
  and the job `third_party` runs it; the second moves all the places of one
  source to a ref or to its latest release (or the head of its branch; an
  archive with no repository, as SCIP, MOSEK and Gurobi, only to the version
  given), with the new hashes, and says which repositories have to commit;
  the makefiles of the nightly take FastFlow from `third-party/` too, at the
  commit of `packaging/modules.py`, instead of the head of its master;
  `packaging/README.md` and chapter 2 of the manual say so

### Changed

- the nightly and the integration pipelines check out, besides the public
  submodules, the private ones, i.e., those that `.gitmodules` marks
  `update = none` for the public clones, with the job token where their
  project lets the umbrella use it, skipping with a line in the log those
  it cannot read, and the build turns them on as it does the others, so
  that the tests of `BDMinQuadSolver` and those that use it as the master
  `Solver` of the bundle, as `tests/BundleSolver` and rows of `batch-mmf`,
  run there too, and a new private module needs no change of the CI

- the `ThermalUnitDPSolver` of `UCBlock` computes the bound h( v ) of its
  search on a `ThermalUnitBlock` in O( T log T ) rather than O( T^2 ),
  with the same value bit for bit, and recovers the schedule by one sweep
  of each run on of the optimal path rather than two; appendix D of the
  manual says so

- the Benders forms of `TwoStageStochasticBlock` and
  `MultiStageStochasticBlock` couple the copy of a here-and-now `Variable`
  to its master by u - z = 0, which makes them the problem whatever the
  recourse, and by u - z <= 0 only when bit 1 of the
  `f_static_constraints_Configuration` declares the recourse monotone, bit 0
  alone choosing the form of the non-anticipativity; sections 14.6 and D.2
  of the manual say so

- the README and the manual ask for MOSEK 12.0 or later, the minimum
  version of `MOSEKMILPSolver`, whose configurations use the parameter
  names of MOSEK 12, and the examples of `packaging/` (Spack, Nix) give
  the directory of MOSEK 12.0

- `deps.tsv` has the record `soplex`, the release of SoPlex that
  `install_milp_backends.sh` of `MILPSolver` builds for SCIP 10 and later
  (8.1.x, the one of the SCIP Optimization Suite 10.1), and its comment on
  the cap of SCIP no longer says that SCIP 10 changes the API that
  `SCIPMILPSolver` uses, which builds with it unchanged; the manual tells
  how to build SoPlex before SCIP 10 from the sources

- `INSTALL.sh` and `INSTALL.ps1` install no dependency themselves: each is
  installed by the installer of the module that uses it, which its record
  of `packages.tsv` names, those of the core by the new record `core-deps`
  (`SMS++/tools/install_core_deps.sh`), CPLEX by the backend `cplex` of
  `MILPSolver/tools/install_milp_backends.sh` (to which
  `--cplex-installer` is handed), Torch by
  `BundleSolver/tools/install_torch.sh`, LIBSVM and LIBLINEAR by `SVMBlock/tools/install_svm_libs.sh`, MS-MPI by
  `SDDPBlock/tools/install_stopt.ps1`, Python for Fast Downward by
  `PlanningBlock/tools/install_fast_downward.ps1` and the package of HiGHS
  in MSYS2 by `install_milp_backends.sh`; the scripts keep the choice of
  the toolchain, of the method and of the root, the options and the build
  of SMS++, so that a new module adds its installer and its records and
  the scripts do not change. On macOS CPLEX is installed in
  `ibm/ILOG/CPLEX_Studio` under the root, as on Linux

- `FlatZincCSPSolver` of `CSPBlock` and `FastDownwardSolver` of
  `PlanningBlock` run their programs by `SMSppRunner`, the runner of the
  core, in place of their two copies on Boost.Process 1, so that neither
  module needs Boost.Process, nor the compiled Boost.Filesystem below Boost
  1.80: `packages.tsv` (and its copy in `SMS++/lib`) no longer installs
  `libboost-filesystem-dev`, `vcpkg.json` no longer takes `boost-process`,
  and the plans of `ci/plans` and the manual say so

- the port `smspp` of the registry of vcpkg (0.8.0#6, which the gitlink
  `vcpkg-registry` pins), the packaging of the PPA (`debian/rules` of
  `smspp/ppa`) and the formula of the tap of Homebrew set `SMSpp_CHANNEL`
  to `vcpkg`, `apt` and `brew`, so that the core of each says how to get a
  module that its package lacks in its own channel

- `channels.tsv` has the rows of Homebrew, MSYS2, Conan, Nix and xmake, and
  `install+externals`, the row of a target that needs external libraries at
  build time in the installation of `INSTALL.sh`; the recipes of the AUR,
  MSYS2, Conan, Nix, Spack and xmake in `packaging/` (and `gen_recipes.py`,
  which writes the two PKGBUILDs) set `SMSpp_CHANNEL`, by which the core
  says how to get a module that its package lacks in its own channel

- `packaging/gen_class_map.py --check <build>` passes over the first line
  of each table of the plugins, `@core` followed by the version and the
  build identifier of the core that has written it, which names no class
  [see `SMSpp_core_identity()` in `SMS++/include/SMSFactory.h`]; the
  manual says how the loader reads a table only with its core

- `INSTALL.ps1` closes the root of SMS++ (`C:\smspp-project` by default)
  to the others when it makes it, and again when it finds it open: by
  `icacls` it takes away the entries inherited from `C:\` (which let every
  authenticated user change what is in it) and those of the others, and
  grants the full control to the user, the administrators and the system
  and the right to read to the Users; a root owned by someone else stops
  it, telling to run `takeown` first; `INSTALL.sh` does the same by
  `chmod o-w`, so that the loader of the plugins of SMS++ reads the tables
  there [see `SMSpp_dir_open_to_others()` in `SMS++/include/SMSFactoryDir.h`];
  the Platforms workflow of GitHub runs `PluginDirPerms_test` with the unit
  tests, in `windows-plugins` too, and `PluginBuildDir_test` in
  `windows-msvc`

- the installers of the modules (the `tools/install_*.sh` and `.ps1` of
  `MILPSolver`, `SATBlock`, `CSPBlock`, `MCFLemonSolver`, `PlanningBlock`,
  `SDDPBlock` and `BinaryKnapsackBlock`) take `--toolchain`
  (`-Toolchain`), which `INSTALL.sh` and `INSTALL.ps1` give them: they
  build with the compilers of the toolchain and install the packages they
  need by its manager, as the records of role build of `packages.tsv` say,
  through the toolchain helpers that they share with the two scripts, and
  `./installers check` checks the helpers in all of them and that every
  package they install is a record of `packages.tsv`

- `INSTALL.sh` and `INSTALL.ps1` are made of the same sections in the
  same order (the options, the helpers, the system and the toolchain, its
  bootstrap, the packages of its manager, CPLEX and Torch, the clone of
  SMS++, the dependencies that the modules install, SMS++, the
  environment), with helpers paired by name and role; they install only the
  programs and the libraries of the toolchain chosen, so that the toolchain
  `gcc` no longer installs clang and the OpenMP of LLVM (the `Dockerfile`
  installs them for the jobs that build with clang++); they refuse an
  option that has no meaning for the toolchain or the method, as the
  options of Windows in `INSTALL.sh`; `extlib/makefile-paths` holds the
  prefixes that the run set, and every prefix that an installer of a module
  writes is given to CMake; `INSTALL.sh` says at its end with which
  compiler the makefiles build (`make CC=<compiler>`), and `INSTALL.ps1`
  gives `-Jobs` to the installers of the modules

- `INSTALL.sh` refuses an argument that is none of its options, and a
  `--without-<name>` whose dependency `packages.tsv` does not have, which
  it ignored; the option of abLEMON is `--without-ablemon`, its abstract
  name, `--without-lemon` being still accepted; the comment-based help of
  `INSTALL.ps1`, whose keywords `Get-Help` did not take, is read by it

- the job `nightly:modules` builds with `-Werror=overloaded-virtual`, so
  that it fails on a class that redefines some of the overloads of a virtual
  method of its base, and hides the others, as the `set_par()` and the
  `get_*_par()` of many `:Solver` did; §B.3 of the manual says that such a
  class keeps them in view with a `using` of its direct base

- `INSTALL.ps1` has vcpkg remove the build tree and the package of each
  port once it is installed (`--clean-after-build`), so that the build of
  the ports takes on the disk little more than the ports installed; the job
  `windows-buildtools` of `platforms.yml`, whose runner has also the Build
  Tools it installs, removes first the Android SDK and CodeQL of the runner

- `packaging/third_party.py` holds no table of its own: it reads the
  sources and their versions from `deps.tsv`, its `check` verifies that
  every other place (the FetchContent of FastFlow and PBeFS, the commit of
  ADS that PBeFS pins, the ports of the vcpkg registry, `vcpkg.json`,
  `packaging/modules.py`) agrees with the fallback of the record, its
  `bump` moves the record together with them, and `places` lists them; the
  installers of the modules take the latest release in place of the
  version that was written in each of them, as `INSTALL.sh` and
  `INSTALL.ps1` do for LibTorch

- `INSTALL.ps1` writes the commit of the vcpkg it pulls as the
  builtin-baseline of `vcpkg.json` at every run (`-vcpkgBaseline` for
  another one; `-updatevcpkg` did it on demand) and installs the MS-MPI of
  the port `msmpi` of that vcpkg; the image of the CI is built again every
  week (`.github/workflows/docker-image.yml`), so that the nightly pipeline
  meets the latest dependencies

- the recipes of `packaging/`, the vcpkg registry and `install_ablemon.sh` of
  `MCFLemonSolver` take abLEMON 1.10.0, its new release, which `MCFLemonSolver`
  still needs at least at 1.9.0; `third_party.py bump` keeps the table of the
  README of the registry aligned

- breaking: the weight of the Variable of a `Block` is renamed its
  constraints weight, `Block::set_constraints_weight()` and the netCDF
  attribute `ConstraintsWeight`, with no alias for the old names: one
  weight that multiplies the term of the `Block` in every Constraint
  outside of it that is separable by `Block`; the manual says so in
  chapters 4, 5, 9, 10, 12 and 18 and in the glossary, and the SMS++ File
  Format Manual describes `ConstraintsWeight`

- `INSTALL.ps1` uses Visual Studio 2022 or later, or its Build Tools, with
  the C++ tools, the latest if there are more (the Build Tools were not
  looked for, and any older Visual Studio was taken), and, with none,
  installs the Build Tools of the latest Visual Studio from the
  bootstrapper of its Stable channel
  (`https://aka.ms/vs/stable/vs_buildtools.exe`), unattended, with the
  workload `Microsoft.VisualStudio.Workload.VCTools` and its recommended
  components, in place of the installer of Visual Studio Community 2022,
  which waited for the user; `-latestBuildTools` installs them, or brings
  them up to date, and builds with them even when another Visual Studio is
  there. The generator of CMake is read from those that CMake lists for
  the major version found, with `CMAKE_GENERATOR_INSTANCE` set to that
  installation, vcpkg builds its ports with the same one
  (`VCPKG_VISUAL_STUDIO_PATH`) from the clone `C:\vcpkg` (the environment
  of Visual Studio pointed `VCPKG_ROOT` to the vcpkg of Visual Studio), and
  Python 3 is installed by Chocolatey where there is none, since Fast
  Downward is built and run by it

- `INSTALL.sh` and `INSTALL.ps1` install LibTorch 2.16.0, in place of
  2.12.0, with which `BundleSolverML_test` passes with the same output;
  `vcpkg.json` asks for HiGHS 1.16.1, the version that the installer of
  `MILPSolver` builds elsewhere

- the CP-SAT of `FlatZincCSPSolver` is asked for as `cp-sat`, its name in
  the bundle of MiniZinc from 2.8.6 on, in `tests/CSPBlock` and in the
  configuration of `cspblock_solver`, and the installer of `CSPBlock` pins
  MiniZinc 2.11.1

- `.github/workflows/platforms.yml`: `windows-plugins` and `linux-plugins`
  install SMS++ with Gurobi, then run `smspp_block_solver` with Gurobi out
  of reach (its directory renamed and off the `PATH`, or out of the cache
  of `ldconfig`), which starts and solves an MCF with HiGHS, and with
  Gurobi back check that asking for `GRBMILPSolver` loads its plugin;
  `windows-buildtools` installs the latest Build Tools next to the Visual
  Studio of the runner and builds with them, `windows-vs2022` builds with
  the Visual Studio 2022 of Windows Server 2022, `windows-msvc` checks that
  the Visual Studio of the runner is used, Ubuntu and Windows run the tests
  of `MILPSolver` and of `CSPBlock` (with the MiniZinc installed on the
  `PATH`), and `cspblock-old-minizinc` runs those of `CSPBlock` with the
  MiniZinc 2.8.5 of the image of the CI

- every directory with a `CMakeLists.txt` has its makefile too: the tools
  `bkblock_solver`, `cflblock_solver`, `cspblock_solver`, `dual_trace`,
  `mcfblock_solver`, `mmcfblock_solver`, `planningblock_solver`,
  `sfdcrblock_solver` and `trace`, three suites of `tests`, the tools of
  `SATBlock` and of `SingleFlowDCRBlock`, the tests of `InvestmentBlock`,
  of `LagrangianDualSolver` and of `BundleSolver/test/osbdo`, and three
  studies of `experiments`, all built by `ci/makefiles`

- a dependency that only one module needs is installed by that module, by
  an installer in its `tools/` that `INSTALL.sh` and `INSTALL.ps1` call
  (`run_module_installer` and `Invoke-ModuleInstaller`), from the submodule
  at the commit pinned or, with no checkout, from the `develop` of the
  module (`SMSPP_INSTALLERS_REF`), downloaded into a file and not piped
  into a shell; every installer takes `--prefix`, `--version`, `--jobs`,
  `--system`, `--env-file` and `--backend`, and carries the same block of
  helpers, which the new job `installers` (`./installers check`) checks:
  so far the MiniZinc bundle of `CSPBlock` (also on Windows and macOS,
  whose code leaves the scripts), Fast Downward of `PlanningBlock`, which
  is installed after CPLEX so as to build its LP heuristics, and the
  back-ends of `MILPSolver` but CPLEX, by its `install_milp_backends.sh`
  (one `--backend` per call, from a table of `INSTALL.sh` with the same
  `--without-*` options, versions and directories, Gurobi on macOS from
  the payload of its package, with no `sudo`) and, for Gurobi, SCIP, MOSEK
  and Clarabel on Windows, by its
  `install_milp_backends.ps1`, whose code leaves the scripts with
  `build_permon` and `Update-GitLatest`, and CaDiCaL and MiniSat of
  `SATBlock` (`install_sat_solvers.sh`, one `--backend` per call), RECORD
  of `BinaryKnapsackBlock` (`install_record.sh`), StOpt of `SDDPBlock`
  (`install_stopt.sh`) and abLEMON of `MCFLemonSolver`
  (`install_ablemon.sh`), with the same `--without-*` options, versions
  and directories, whose code leaves `INSTALL.sh` with its `git_latest`
  (on Windows they come from vcpkg, or are not installed, as before, and
  the `.ps1` of these modules exit with 3); SMS++ is cloned before these
  dependencies, so that their installers come from it, and chapter 2 of
  the manual, the installation page of the wiki and CLAUDE.md say so
- `INSTALL.ps1` installs Gurobi 13.0.1 and SCIP 9.2.1, the versions of
  `INSTALL.sh`, in place of 12.0.1 and 9.0.0
- the workflow Platforms runs `NetCDF_test` of SMS++ besides the unit tests,
  since it is the only test that meets on every compiler how the `State` and
  the `Solution` are moved, which MSVC got wrong in `LagBFunction`

- the nightly job `nightly:modules` builds the testers of the tests too,
  which import the C++20 modules there (`SMSpp_TESTS_IMPORT` of the tests),
  within 2 hours; section 2 of the user manual describes the option

- `vcpkg.json` takes the port `boost-process`, by whose header-only library
  `FlatZincCSPSolver` of `CSPBlock` runs its backend on every system, MSVC
  included; section 2.1 of the manual says that `CSPBlock` needs Boost 1.80
  or later

- `vcpkg.json` takes HiGHS 1.16.0 by an override, rather than the 1.13.1 of
  its `builtin-baseline`, so that `INSTALL.ps1` installs on Windows a HiGHS
  as recent as the head of the branch of HiGHS that `INSTALL.sh` builds

- `vcpkg.json` takes HiGHS with its feature `extras`, i.e., with the HiPO
  interior point solver on OpenBLAS, which `INSTALL.sh` builds too, so that
  `HiGHSMILPSolver` has HiPO on Windows as well; section 2 of the manual
  says it

- the functions of the modules are included before the modules [see
  `SMS++/cmake/SMSppModule.cmake`], the symbols of a DLL are all exported on
  every system, and the architecture is no longer computed, since no find
  module needs it; CMake 3.24 or later is needed

- the makefiles of `extlib/` find the libraries in every layout that is there
  and use the options that every system takes (`-Wl,-rpath`, `-lpthread`),
  with no test on the system or on the architecture; OpenMP and the local
  symbols of the static OSQP are used as the compiler and the linker can

- `CMakeSettings.txt` gives each option of the compiler and of the linker
  (the warnings silenced, `/MP`, `/Zc:__cplusplus`, `/MANIFEST:NO`, ...)
  where the check that it is taken succeeds, rather than by the name of the
  compiler; `NOMINMAX` and the macros of CPLEX are defined for every
  compiler, as the makefiles do for CPLEX

### Removed

- `wiki-push`, which pushed a clone of the wiki: the wiki is published from
  `docs/wiki` by the CI

### Fixed

- The jobs of the umbrella and of every module give the sticky bit to the
  directory of the builds (`$CI_BUILDS_DIR`), which the docker executor of
  GitLab leaves writable by anyone with none, so that anyone could replace
  the checkout and SMS++ read no plugin table in it (the integration
  pipelines, `integration:core` and `integration:rest` among them, failed
  on every class of a plugin, and the tests of the modules found none in
  the factories), by the new `ci/runner.yml`, which has also the umask of
  the image [`FF_DISABLE_UMASK_FOR_DOCKER_EXECUTOR`] and which the umbrella
  and `ci/changelog.yml`, included by every module, include

- The jobs of `.gitlab-ci.yml` run with the umask of their image, by
  `FF_DISABLE_UMASK_FOR_DOCKER_EXECUTOR`, and not with the umask 0000 of
  the docker executor of GitLab, under which the checkout, the home of
  Conan of `packaging:conan` and that of xmake of `packaging:xmake` were
  writable by anyone, so that SMS++ read no plugin table there and the
  tools of the packages stopped at start (also the batteries of
  `nightly:tudps`); the two jobs close a cache saved by such a job, and
  `manual/guides/Troubleshooting.md` says the same for a user's CI

- The comments of `extlib/makefile-libMOSEK` and the manual (the section
  on MOSEK of `manual/install/Installing-SMS++.md` and
  `manual/guides/Troubleshooting.md`) say how to fix once, on macOS, the
  bare install name of the library of MOSEK 12.0 (`libmosek64.12.0.dylib`,
  not under `@rpath/`), with which programs link but do not start ("dyld:
  Library not loaded"), and how to take the libraries of an archive
  downloaded by a browser out of quarantine; `FindMOSEK` of `MILPSolver`
  warns of it, and `install_milp_backends.sh` of `MILPSolver` fixes it in
  the MOSEK it installs

- `INSTALL.ps1` stops at the first native command that fails (git, choco,
  the bootstrap of vcpkg, the configuration, build and installation of
  SMS++ by CMake, an installer of a module, the installer of MS-MPI) with
  its exit code and what failed, as `INSTALL.sh` does by `set -e`: it went
  on, so that a build that did not link was reported by the installation
  after it as a missing file

- `extlib/makefile-libBoost` takes the directory of Boost from
  `Boost_ROOT`, which the `extlib/makefile-default-paths-*` set, and from
  `BOOST_ROOT` only where that is not set: it read only `BOOST_ROOT`, so
  that the makefiles of `CSPBlock` and `PlanningBlock` did not find the
  headers of Boost of MSYS2, took it for one older than 1.80 and linked a
  `boost_filesystem` that is not there

- `CSPBlock` and `PlanningBlock` build again with any Boost that the core
  takes, and not only with Boost 1.80 or later: below 1.80 they link the
  compiled Filesystem library of Boost, on which Boost.Process then works,
  and `packages.tsv` installs it on Debian and Ubuntu
  (`libboost-filesystem-dev`, needed by Boost 1.74 of Debian 12 and Ubuntu
  22.04); chapter 2 of the manual says so

- `extlib/makefile-libBoost` adds `-ldl` to `libBoostLIB` wherever the
  compiler links it (Linux and macOS, not MinGW), as the CMake build of
  the core links `CMAKE_DL_LIBS`: with a C library older than glibc 2.34
  (e.g., RHEL 8), where `dlopen()` and `dlsym()` are in `libdl`, a program
  built by the makefiles failed to link the loader of the plugins

- the package `smspp-ucblock`, and `smspp-mmcf`, is written also when the
  modules of the recipe have neither `LagrangianDualSolver` nor
  `BundleSolver`, which its tool links only when the build has them
  (`TOOL_LINKS` of `packaging/modules.py`), so that the PKGBUILD of the
  job `packaging:aur` installs `smspp_ucblock_solver` again; the check of
  the packaging jobs stops with a message when the tool or its example is
  not in the installation

- `ci/docs-versions` is a POSIX `sh` script, as the image `alpine` of the
  job `pages` has no `bash`, with which the job stopped at its last line

- on `develop` and `master` of the mirror on GitHub, the workflows `Class
  map`, `Module all`, `Platforms` and `Tables`, as `CI` already did, never
  cancel a run that has started: the next push waits for it, and of the
  runs waiting only the last is kept, while a branch still runs its last
  commit only; `Docker image` and `Mirror reconcile` run one at a time,
  so that an older image never overwrites a newer one and two runs never
  push and delete the same branches

- the packages `smspp-ucblock` and `smspp-mmcf` of `packaging/modules.py`
  need `libsmspp-lds` and `libsmspp-bundle`, which `ucblock_solver` and
  `mmcfblock_solver` link, and the recipes are written again

- `ci/gitlab-on-github` expands the variables of a job as GitLab does,
  whatever their order, so that a value may name a variable defined after
  it; the job `style` of every module, whose `STYLE_SETUP` (first, from the
  template of code-style) names `SMSPP_RAW` (added after it by
  `ci/style.yml`), fetched `/scripts/cfgformat.py` on GitHub, failed on
  every branch other than `develop`, and skipped the build and the tests

- `scripts/cfgformat.py` reads the body of an override `*file.txt +` of a
  `BlockConfig` (also `OBlockConfig`, `CBlockConfig`, `RBlockConfig` and
  their combinations) as `BlockConfig::merge_overrides()` does, i.e., the
  number of the slots that change and then the name of each slot and its
  `Configuration`, instead of as the positional body of `load()`, by which
  it took the number for the differential flag and the name of a slot for
  the version: it wanted the name and the `Configuration` of a slot on two
  lines, or gave up on the second slot; a slot, or a pair of a map of
  `Configuration`, whose `Configuration` is on its line stays a row as
  written, and `test_cfgformat.py` checks these cases

- `scripts/cfgformat.py` takes the extra slot of an override of a
  `ComputeConfig` only if the next token is a `*` or the name of a
  `Configuration` of the factory, as `ComputeConfig::merge_overrides()`
  does: before, the next key of the map that held the override was read as
  the extra slot, and the file was left as it was

- `ci/makefiles` runs make with `$MAX_JOBS` jobs, by default the processors
  bounded by the memory, 1.5 GB a job, as `INSTALL.sh` chooses them for
  CMake, and the command of the makefiles that `INSTALL.sh` prints has the
  jobs it chose; the installation guide has a table of the choices of CMake,
  of the makefiles and of the two scripts

- `vcpkg.json` builds Boost.MPI, MS-MPI, Boost.IOStreams,
  Boost.Serialization, Boost.Timer, BZip2 and zlib in the feature `stopt`,
  as only SDDPBlock and StOpt use them, instead of in every build;
  `INSTALL.ps1 -withoutStopt` installs no MS-MPI, and `Select-Jobs` bounds
  the jobs by the free memory, 1.5 GB each, as `INSTALL.sh` does

- `INSTALL.sh` on Linux takes `/opt` as the root only when it runs as
  root, and `$HOME` when a user who may use sudo runs it, as the builds and
  the installers of the modules write in the root as that user, where the
  clone in `/opt` failed

- `INSTALL.sh` on macOS with sudo makes `/Library/smspp-project` by sudo
  and gives it to the user, who clones SMS++ there, as `/Library` is
  written by root only, where the clone failed; the job `macos` of
  `platforms.yml` checks the helper on a directory of `/Library`

- `INSTALL.sh --method=package` on macOS trusts the taps of Homebrew of
  SMS++ and of abLEMON before `brew install`, since Homebrew loads no
  formula of a tap that is not trusted; `guide-packages` of `platforms.yml`
  runs `INSTALL.sh --method=package` on the PPA and on Homebrew

- the installation guide runs `INSTALL.sh` by `bash`, since the script is
  not executable in a clone, and two links of the page Using SMS++ with
  vcpkg have the anchor that GitLab gives to their section

- a value given with `-D` (e.g., `-DBUILD_SHARED_LIBS=OFF`, which built
  shared libraries all the same) wins over the one of `CMakeSettings.txt`,
  whose settings (`BUILD_SHARED_LIBS`, `CMAKE_EXPORT_PACKAGE_REGISTRY`,
  `Boost_NO_WARN_NEW_VERSIONS` and the output directories commented out)
  are cache entries, written only when they are not there yet, instead of
  plain variables, which hid the cache; the option `BUILD_SHARED_LIBS` of
  the umbrella is on by default, as the file sets it, and the libraries are
  still shared unless static ones are asked for; section 2.3 of the manual
  and the page Customize the Configuration of the wiki say so

- the umbrella always builds the core `SMS++`, also in a clone with no
  other submodule checked out, where every option of a module is off and
  the core was built by none of them (nor by `-DSMSPP_REQUIRED=ON`, which
  the plain variable of the same name hid): such a tree configured and
  built nothing; section 2.3 of the manual says so

- the option of a module switches on the modules its dependencies need too,
  since the umbrella repeats the pass over the dependencies until nothing
  changes instead of making it once in a fixed order: with only `SMS++`
  checked out, `-DBUILD_ScenarioReductionSolver=ON` switched on
  `TwoStageStochasticBlock` but not `StochasticBlock`, which the former
  did not then find; section 2.3 of the manual and the page Customize the
  Configuration of the wiki say so, and the latter has the dependencies of
  today (no more those of `InvestmentBlock` and `StochasticBlock`)

- `ci/makefiles` leaves out a submodule that is not checked out, as the
  private `BDMinQuadSolver` where the checkout has no access to it, and
  every makefile that uses it, as that of `tests/CSPBlock`, which stopped
  the makefiles of the platforms with no rule for the makefile-s of
  `BDMinQuadSolver`

- `INSTALL.ps1` refuses an argument that is none of its options, which
  it took by position as the value of `-vcpkgBaseline` and then of
  `-installRoot` and `-cplexInstaller`: `--without-scip` and
  `--without-cplex`, the options of `INSTALL.sh`, made the commit
  `--without-scip` the baseline of vcpkg and `--without-cplex` the
  installation root

- `INSTALL.sh` removes the `libgfortran.so.5` that libtorch ships, of an
  old GCC and needed by none of its libraries, which from the paths of the
  loader where `INSTALL.sh` puts Torch hid that of the system: on Ubuntu
  26.04 PIPS-IPM++ did not link, since MUMPS 5.8 needs the newer one; the
  `Dockerfile` installs curl before running `INSTALL.sh`, which needs it
  to download `deps.tsv`

- the image of the CI has the drivers of MiniZinc and Fast Downward on the
  `PATH`, so that the batteries of `tests/CSPBlock` and the tests of
  `FastDownwardSolver` run in the nightly and in the integration pipelines
  instead of being skipped

- `INSTALL.sh` installs the libstdc++ of the newest GCC before and after each
  installer of a module, since clang builds against it and a package that an
  installer installs (gfortran, say) may bring a newer GCC without it: the
  image of the CI failed to build HiGHS so after the dependencies of StOpt

- `INSTALL.sh` with an `--install-root` other than the default writes in
  `extlib/makefile-paths` the `LEMON_ROOT` of the abLEMON it has installed,
  without which the makefiles of `MCFLemonSolver` looked for it in
  `/opt/abLEMON`

- `INSTALL.sh` installs on macOS the MiniZinc bundle that `FlatZincCSPSolver`
  of `CSPBlock` runs as the cask `minizincide`, with CP-SAT, Gecode and
  Chuffed, instead of the formula `minizinc`, which has no CP-SAT and no
  Chuffed and which it removes

- `INSTALL.sh` also installs on the derivatives of Debian and Ubuntu
  (Linux Mint, Pop!_OS, ...), which it recognizes by the `ID_LIKE` of
  `/etc/os-release`, rather than on Debian and Ubuntu only

- `INSTALL.sh` installs on Debian and Ubuntu the tools of NetCDF too
  (`netcdf-bin`, as the `netcdf` of Homebrew on macOS has them), so that the
  image of the CI has `ncgen` and runs the battery `batches-sddp` of
  `InvestmentBlock` in the tests, which is defined only where `ncgen` is

- `INSTALL.sh` no longer writes `LD_LIBRARY_PATH` (`DYLD_LIBRARY_PATH` on
  macOS) in the startup file of the shell, the installed programs finding the
  libraries of SMS++ by their run-time path: searched before the run-time
  path, it made a program built by the makefiles in a source tree load the
  installed libraries in place of its own
- BDMinQuadSolver out of the packages of every channel again: its repository
  is private, and the release tarball leaves its directory empty, so that a
  recipe that builds the module failed; it enters when the repository is
  public
- the makefiles of `extlib` pass the include directories of the external
  libraries by `-isystem` [see `extlib/makefile-sysinc`], so that their
  warnings are not shown, but those of CPLEX, which MCFClass looks for among
  the `-I`, and `makefile-libStOpt` silences the deprecation of
  `std::is_pod` in geners, which a system header does not hide

### Security

- on Windows any local user could make the programs of SMS++ of the others
  load a library of his, through a table of the plugins put in the root of
  `INSTALL.ps1`, which inherited from `C:\` the right of every
  authenticated user to change what is in it, and which the loader read as
  it looked only at the permissions of POSIX: `INSTALL.ps1` closes the
  root, and the loader of SMS++ reads the access list of each directory
  [see Changed]

- on Windows any local user could put a DLL where `CPXMILPSolver`,
  `GRBMILPSolver` and the other back-ends open their libraries at run time,
  in `C:\IBM`, `C:\gurobi` and the other directories of `C:\` where
  `INSTALL.ps1` installs a dependency, which inherited from `C:\` the same
  right: `INSTALL.ps1` closes as the root (`Protect-Dir`) each directory
  that it installs in (`C:\vcpkg`, `C:\IBM`, `C:\torch` and the prefixes of
  the installers of the modules) when it makes it or finds it closed
  (`Install-Into`), leaving as it is one of the user that is open, and
  `INSTALL.sh` takes the right to write from the others (`chmod -R o-w`)
  in the directories that it installs in, for an umask that gives it; the
  job `windows-msvc` of the Platforms workflow checks the prefixes made

## [0.8.0] - 2026-11-16

### Added

- `.github/workflows/platforms.yml`, run every night on the mirror of
  GitHub, by hand and on the branches `ci/*`: SMS++ on macOS by `INSTALL.sh`
  and on Windows by `INSTALL.ps1` (MSVC and vcpkg) and by the compilers of
  MSYS2 (UCRT64 and CLANG64) on its packages, each built by CMake, with the
  unit tests, and by the makefiles of every module; `ci/makefiles`, the
  makefiles of every module and then those of the tests, of the tools and
  of the experiments, which the nightly pipeline of GitLab runs as well

- BDMinQuadSolver in the packages of every channel (AUR, Conan, Nix, Spack
  and xmake, as libsmspp-bdmq or the option bdmq), in the README and in the
  pages of Doxygen

- `scripts/format.py` spaces the arguments of a template in the code within
  the prose of the comments of Doxygen and of its pages, as in the code
  (e.g., `GR::EdgeMap< bool >` in the text of `\ref`, after `\c` or `\p`, in
  `<tt>`, `<code>` and backticks), so that the check of the style of a merge
  request holds the documentation to the convention of the code

### Changed

- `INSTALL.ps1` configures with the generator of the Visual Studio that it has
  found (e.g., `Visual Studio 17 2022`, out of its version and its year), by
  the CMake of that Visual Studio when the one in the `PATH` does not know
  it, instead of the default of CMake, which took Ninja and the first
  compiler in the `PATH`, e.g., the g++ of a MinGW-w64, when it did not know
  the generator of a Visual Studio newer than itself (e.g., 18, the 2026)

- `INSTALL.ps1`, as `INSTALL.sh`, leaves a checkout that is on no branch
  with an upstream at its commit, and initializes the submodules (the private
  `experiments` left out) of a clone, which it did not with `cmake-gui`;
  both pull the umbrella without fetching into the submodules, which are
  then updated to the commits it pins, and `INSTALL.ps1` configures on the
  newest Visual Studio CMake finds instead of asking for the 2022 one

- `INSTALL.sh` leaves a checkout that is on no branch with an upstream (the
  one of a CI) at its commit instead of failing on `git pull`, clones the
  umbrella without the private `experiments`, which the update of the
  submodules then skips, and with `--without-stopt` turns off SDDPBlock
  alone, InvestmentBlock no longer needing it

- the README leaves the installation to the installation guide of the wiki
  (Installing-SMS++), which now holds what the README said and the rest: the
  recipes of the AUR, Conan, Spack, Nix, MSYS2 and xmake, the options of the
  scripts, MOSEK and its license, the build inside a CMake project and the
  makefiles

- the user manual is for SMS++ 0.8.0, every chapter checked against the
  code: its code snippets compile and give what they say, the recipes use
  the present tests and configuration files, and it describes the weights of
  a Block, `ModConcern`, the `ChangeSolver` and Branch-and-X, the other
  parallel Solvers, the stacked netCDF groups, the meta-configurations and
  the text format of the configuration files, the channels of installation
  and the modules of the distribution; the File Format Manual describes the
  Solution and State files, the weights, the image in memory, the
  meta-configurations, the vector parameters and the stacked groups; the
  links to ModuleTemplate point to the wiki page on creating a module;
  each property the manual claims (the delivery of the Modifications, the
  consistency of the two faces of a Block, the Lagrangian dual against the
  convexified relaxation, the validity of the Benders cuts, the undo of the
  Changes, the locking, the bounds of the recipes) is stated as a lemma or
  a theorem with its proof, and every example compiles against the headers

- the C++ within the prose of the user manual is spaced as in the code
  (e.g., `std::vector< Variable >`, `register_Solver( S )`) and its blocks
  of code are formatted by `code-format`; the web site of the manual, the
  Doxygen site and the Sphinx site look as the PDF of the manual: the Latin
  Modern fonts of TeX for the text and the code (in `manual/build/fonts`,
  under the GUST Font License), the size of a book, justified text, a white
  header, the code within the prose without a box, plain tables, and the
  purple 7030A0 only for the links

- each source, test or configuration file that the user manual names, in
  the text, the tables and the `[Source: ...]` lines, is a link to the file
  in its repository on the branch `develop` (with the lines, for the
  references of the form `file:line`), in the PDF and in the web site

- in the web site of the user manual a displayed formula within a paragraph
  is rendered by KaTeX as in the PDF, the number of an equation stays off
  its formula, and the wide formulas of chapters 7, 10 and 13 are set over
  several lines; a file or folder named as code and not yet within a link is
  linked to its repository by `manual/build/hooks.py` on the web site and by
  `manual/build/source-links.lua` in the PDF

- `PIQPMILPSolver` passes `test_farkas` with PIQP 0.7.0 or later, which
  gives a certificate of infeasibility: `vcpkg.json` asks for the port `piqp`
  of the registry with `version>=` 0.7.0, and `INSTALL.sh` already builds
  the latest release of PIQP

- `MCFLemonSolver` needs [abLEMON](https://github.com/dmeoli/abLEMON) 1.9.0
  or later, the maintained fork of LEMON, in place of LEMON: `vcpkg.json` asks
  for the port `ablemon` of the registry with `version>=` 1.9.0, `INSTALL.sh`
  builds abLEMON from its latest release on Linux and installs or upgrades it
  from its Homebrew tap on macOS, and the makefiles link its `libemon` from
  `/opt/abLEMON` or the Homebrew prefix; the README and the manual say so;
  in `packaging/`, the AUR, Conan, Nix, Spack and xmake have a recipe
  `ablemon`, written by `gen_recipes.py` from `ABLEMON` of `modules.py`, and
  smspp depends on it with that least version

## [0.7.1] - 2026-11-04

### Added

- PERMON and PETSc, the QP solvers of `PERMONMILPSolver` and the library
  they are built on: `INSTALL.sh` builds PERMON from its latest release and
  PETSc of the version it follows, sequential, into the same directory, only
  if asked (`--with-permon`), since PETSc is large, INSTALL.ps1 says that
  they are not installed on Windows, `extlib` has `makefile-libPERMON` and
  the default paths of `PERMON_ROOT`, and the packages never take them,
  being in no channel

- `scripts/format.py` formats also the C++ of the `\code` blocks of the
  comments of Doxygen and of its pages (`.dox`), within the columns that the
  prefix of the comment leaves, and breaks after a semicolon of a `for` a
  line past 79 columns; restricted to the lines changed, it takes a change
  only if the change keeps the tokens of the lines it replaces, so that a
  file far from the style loses or repeats no code, and it leaves alone a
  file with no `.clang-format` in its directory or above it

- the check of the style of a merge request helps to meet it: its job keeps
  the changes that put the files in the style as the artifact `style.patch`,
  and `scripts/style_review.py` posts them on the merge request as
  suggestions on its lines, when the variable `SMSPP_STYLE_TOKEN` of the
  pipeline holds a project access token; `scripts/pre-commit`, which
  `scripts/install-hooks` installs in the umbrella and in every submodule,
  stops a commit whose files are not in the style

- the style of the code and of the configurations of SMS++, checked on every
  merge request: `.clang-format` at the root, `scripts/format.py` (clang-format
  and what it has no option for, e.g., `return( x );` and a space before the
  commas), `scripts/cfgformat.py` (the configurations read with the grammar of
  the core and written again in their layout), `scripts/smspp-format`, which
  runs the one or the other on the files given, their tests, and
  `ci/style.yml`, the job that a module includes and that fails until the
  lines changed by the merge request are in the style; `CONTRIBUTING.md` and
  the page Code style of the wiki say how to use them, from the command line
  and from the IDE

- `BDMinQuadSolver`, the module of the `Solver` of the primal
  `MasterProblemBlock` based on BDMinQuad, the active-set method for the
  disaggregated master problem of the bundle methods: the submodule, still
  private and therefore with `update = none`, and `BUILD_BDMinQuadSolver`,
  which is `OFF` until the submodule is initialized by hand

- `HQPBlock`, the module of the `Block` and the `Solver` of hierarchical
  (lexicographic) quadratic programs: the submodule, `BUILD_HQPBlock`, the
  feature `hqp` of the smspp port of the vcpkg registry, the module in
  `packaging/modules.py`, with the recipes written again, and its headers
  in the `INPUT` of `doxygen/Doxyfile`

- the nightly job `nightly:makefiles`, which builds all the modules with
  their makefiles, with g++ and then with clang++ and the C++20 modules,
  and runs `Module_test`

- `ci/makefile`, which builds a module and its dependencies with their
  makefiles (`make -f ci/makefile MODULE=<module>`), reading the prefix of
  the macros of the module from its makefile, so that the pipeline of every
  module builds it also with the makefiles after CMake

- the nightly job `nightly:modules`, which builds all the C++20 modules
  with Clang and Ninja, checks that none was turned off, and runs the test
  that imports the module of the core

- HPIPM and BLASFEO, the QP solver of `HPIPMMILPSolver` and the linear
  algebra it is built on: `INSTALL.sh` builds them from their latest tags
  into the same directory, BLASFEO for a generic processor
  (`--without-hpipm`), INSTALL.ps1 says that they are not installed on
  Windows, `extlib` has `makefile-libHPIPM` and the default paths of
  `HPIPM_ROOT`, and the packages never take them, being in no channel

- `packaging/`, the recipes of SMS++ for Conan (with netcdf-cxx4 and stopt,
  for a remote of the project), Spack (a repository with smspp, stopt and
  highs), Nix (package.nix, stopt.nix and a flake), the AUR (the split
  package smspp-project, one package per module and per tool as in the PPA,
  and stopt), MSYS2 and xmake (a repository with smspp, netcdf-cxx4 and
  stopt), all written by `packaging/gen_recipes.py` from the table of the
  modules of `packaging/modules.py`, with the steps of a release for each
  channel in `packaging/README.md`

- The packaging jobs of the pipeline, which build the recipes before a
  release names them: `packaging:tarball` makes the tarball of the commit
  as the release job does and writes the recipes for it
  (`gen_recipes.py --tarball`, and `--modules` for the PKGBUILDs), then
  Spack, Conan, Nix, the AUR, xmake, vcpkg (the port of the registry) on
  Linux and Homebrew (the formula of the tap) on macOS each build the
  package with UCBlock, MILPSolver and MCFClassSolver, a consumer
  (`packaging/consumer`) that makes a `UCBlock` and a `HiGHSMILPSolver` by
  the factories, and the Unit Commitment tool, which solves its example
  with HiGHS. They run when a push or a merge request touches
  `packaging/`, the `CMakeLists.txt` of the umbrella or the gitlink of
  `vcpkg-registry`, and in a pipeline with `PACKAGING=1`

- The section "Build inside a CMake project" of the README, on building
  SMS++ along with a project by FetchContent or CPM.cmake

- `SMSPP_EXTLIB_DEFAULTS`, ON by default, which with OFF leaves out the
  default paths of `extlib/makefile-default-paths-*`, several under `/opt`,
  so that a package is not built against what its building machine has
  there; with the default nothing changes, `extlib/makefile-paths` is read
  either way

- A second site of the documentation, built by Sphinx with the theme of
  Read the Docs from `sphinx/` and served at `/smspp-project/sphinx/` next
  to the Doxygen site and the user manual: its pages come from the
  README.md, the general description of `doxygen/mainpage.md`,
  CONTRIBUTING.md and this CHANGELOG, and its API reference, rendered by
  Breathe from the XML that `doxygen/Doxyfile` now writes into `doc/xml`
  along with the HTML, is a tree that `sphinx/apiref.py` writes from that
  XML: the modules, in each module its headers gathered by what they
  define (its Blocks, its Functions, its Solvers, ...), then the headers
  and, below each, its classes, each with the diagram of its hierarchy
  from the Doxygen site; a fixed sidebar with the branch of the page, an
  index of the classes and members, content wide enough for the formulae
  (which scroll in their box when wider), copy buttons and a dark theme.
  The Doxyfile now also reads BendersDecompositionSolver and
  BranchAndXSolver, and expands `SMSpp_insert_in_factory_h` to nothing,
  which it took for a member of every class that uses it

- SubGradSolver, the deflected and projected subgradient methods for the
  same problems as BundleSolver (`BUILD_SubGradSolver`), and its feature
  `subgrad` in the smspp port of the vcpkg registry; the battery of
  MultiKnapsackAssignBlock cross-checks it as the inner `Solver` of
  `LagrangianDualSolver`

- `--with-experiments` in INSTALL.sh and `-withExperiments` in INSTALL.ps1,
  which fetch and build the private `experiments` submodule

- DAQP, the QP solver of `DAQPMILPSolver`: `INSTALL.sh` builds it from its
  latest tag (`--without-daqp`), INSTALL.ps1 takes it from the SMS++ vcpkg
  registry through `vcpkg.json`, and `extlib` has `makefile-libDAQP` and the
  default paths of `DAQP_ROOT`

- qpOASES, the QP solver of `QPOASESMILPSolver`: `INSTALL.sh` builds it
  from its latest tag as a shared library whose BLAS and LAPACK
  replacements are renamed (`--without-qpoases`), INSTALL.ps1 takes it from
  the default vcpkg registry through `vcpkg.json`, and `extlib` has
  `makefile-libqpOASES` and the default paths of `qpOASES_ROOT`

- Clarabel, the solver of `ClarabelMILPSolver`, whose C interface no
  package manager carries: `INSTALL.sh` (`--without-clarabel`) and
  `INSTALL.ps1` (`-withoutClarabel`) build the one of its latest release
  with cargo, installing Rust if it is missing, and `extlib` has
  `makefile-libClarabel` and the default paths of `Clarabel_ROOT`

- MOSEK 11, the commercial solver of `MOSEKMILPSolver`, which needs a
  license of its own (free for academic use): `INSTALL.sh` downloads the
  tools archive of the latest 11.0.x version on Linux and on Apple Silicon
  macOS (`--without-mosek`), `INSTALL.ps1` its installer on Windows
  (`-withoutMosek`), both say where the license goes, and `extlib` has
  `makefile-libMOSEK` and the default paths of `MOSEK_ROOT`; the CI image
  has it, its license coming from the file CI/CD variable
  `MOSEKLM_LICENSE_FILE` of each project

- ProxSuite, PIQP and OSQP, the QP solvers of `ProxQPMILPSolver`,
  `PIQPMILPSolver` and `OSQPMILPSolver`: `INSTALL.sh` builds them from
  their latest tag on Linux and macOS (`--without-proxsuite`,
  `--without-piqp`, `--without-osqp`), INSTALL.ps1 takes them from vcpkg
  through `vcpkg.json` (PIQP from the SMS++ vcpkg registry), and `extlib` has
  `makefile-libProxSuite`, `makefile-libPIQP`, `makefile-libOSQP` and the
  default paths of `proxsuite_ROOT`, `piqp_ROOT` and `osqp_ROOT`

- qpmad, the QP solver of `QPMADMILPSolver`: `INSTALL.sh` installs its
  headers from its latest tag on Linux and macOS (`--without-qpmad`),
  INSTALL.ps1 takes it from the SMS++ vcpkg registry through `vcpkg.json`,
  and `extlib` has `makefile-libqpmad` and the default paths of `qpmad_ROOT`

- quadprog, the QP solver of `QuadProgMILPSolver`, under the GPL, so that a
  MILPSolver built with it is too: `INSTALL.sh` compiles its C sources from
  its latest tag into `libquadprog`, which exports only `qpgen2_`, on Linux
  and macOS (`--without-quadprog`), `INSTALL.ps1` takes it from the SMS++
  vcpkg registry through `vcpkg.json`, and `extlib` has
  `makefile-libquadprog` and the default paths of `quadprog_ROOT`

### Changed

- the formatters of the code are those of the repository code-style,
  which the umbrella holds as the submodule `scripts/code-style` at a tag,
  in place of its copies of `format.py`, its tests, `style_review.py`, the
  hook of git and `.clang-format`: `scripts/smspp-format` runs its
  `code-format`, which hands the configurations to `scripts/cfgformat.py`
  as the `.code-format` at the root says, and `ci/style.yml` includes its
  template of GitLab, fetching `cfgformat.py` before the check; the token
  that posts the suggestions on a merge request is `STYLE_TOKEN`

- `INSTALL.sh` and `INSTALL.ps1` bring up to date what they installed when
  they run again: every dependency built from its repository goes to its
  latest release (or to the head of its branch, for HiGHS, StOpt and
  PIPS-IPM++) and is built again only when something changed, CaDiCaL and
  MiniSat being no longer pinned to an old release, and Gurobi, MOSEK, SCIP
  and Torch are installed again when the version asked for changes, the
  version of an installation being kept in its `.smspp-version`; an error
  during an update puts back the installation that was there, HiGHS is built
  again with the same BLAS as when it was installed, and StOpt, which never
  pulled, now does

- the vcpkg manifest takes LEMON as lemon-ng from the vcpkg registry of
  SMS++, and MiniSat as the port minisat-master-keying of the default
  registry, so that SATBlock has `MiniSATSolver` on Windows too

- the chapter of the manual on the methods factory gives the families of a
  setter with its data in a span, `MS_sp_dbl_rngd` and the like, the
  iterator ones being gone, and its example takes the method with
  `get_method_fs()` and passes it a span

- the nightly job of the C++20 modules builds them with the default of
  `SMSpp_BUILD_MODULE`, which turns them on with Clang [see
  `SMS++/cmake/CheckModule.cmake`], and then checks that the interface of
  every module is the one that `SMS++/cmake/smspp_module_exports.py` writes
  from its headers, so that a name added to a header and not exported makes
  it fail

- the recipe of MSYS2 builds with `-DSMSpp_BUILD_MODULE=OFF`, since the CMake
  of clang64 would otherwise build the C++20 modules, which no pipeline
  builds on Windows

- the Doxygen site has the navigation tree on the side, with the Topics
  first after the main page, holding the same tree as the API reference of
  the Sphinx site (module, group of headers, header, class), and the theme
  doxygen-awesome-css 2.5.0 (MIT, in `doxygen/awesome`), with the content
  1300 px wide and the dark theme of the system: `sphinx/apiref.py` writes
  the groups into `doxygen/modules.dox`, external documentation blocks that
  change no header, and the pages job runs Doxygen twice, first for the XML
  and then, with those groups, for the HTML; the groups that the headers
  define themselves go under their header, and the `Doxyfile` no longer
  sets the tags that Doxygen 1.17 calls obsolete

- the release job makes its tarball by `packaging/tarball.sh`, which the
  packaging jobs run too, so that they check the tarball the release
  publishes

- `extlib/makefile-libCPLEX`, `-libGUROBI`, `-libSCIP` and `-libHiGHS` give
  `CPLEX_PRESENT`, `GUROBI_PRESENT`, `SCIP_PRESENT` and `HiGHS_PRESENT`,
  non-empty if and only if the solver is installed, as
  `makefile-libMOSEK` gives `MOSEK_PRESENT`, so that the makefiles build
  what needs a solver only where it is there

- the umbrella includes `SMS++/cmake/CheckModule.cmake` before the
  modules, which call it to turn `SMSpp_BUILD_MODULE` off, with a warning,
  where the C++20 modules cannot be built

- the README asks for MOSEK 11.0.1 or later, the first version whose
  error codes MOSEKMILPSolver builds with

- the release tarball carries FastFlow and RECORD, with their licenses, in
  `third-party/`, at the commits of `packaging/modules.py`
  (`packaging/third_party.py`), and the `CMakeLists.txt` of the umbrella
  uses them in place of the FastFlow that SMS++ fetches and of a RECORD
  checkout, so that a build of the tarball fetches nothing

- `INSTALL.sh` and `INSTALL.ps1` install the latest MOSEK 12.0.x in place
  of 11.0.x (12.0.0 if its number cannot be read), so does the image of
  the CI that is built by `INSTALL.sh`; MOSEKMILPSolver still builds with
  MOSEK 10 or later, and a license of MOSEK 12 serves the earlier versions

### Fixed

- `INSTALL.sh` run without sudo uses as they are the installations it
  cannot write, e.g., those of root under `/opt`, instead of trying to update
  them and stopping, and takes CaDiCaL from its system package when there is
  one, so that it puts nothing but SMS++ in the home

- the vcpkg manifest takes lemon-ng 1.4.1#1 from the vcpkg registry of
  SMS++, whose port downloads the sources from `dmeoli/abLEMON`, the new
  name of the repository, whose tag archive has another SHA512, so that
  the download of 1.4.1#0 failed its check

- `scripts/format.py`, `scripts/cfgformat.py` and `scripts/smspp-format`
  print how to run them on `-h` and `--help`, and stop on an option they do
  not know, which they took as the name of a file

- `extlib/makefile-libOpenMP` gives the options of OpenMP to the makefiles,
  `-Xpreprocessor -fopenmp` and libomp (`OpenMP_ROOT`, by default the one
  of Homebrew) on macOS, whose clang++ of Xcode takes no `-fopenmp`, and
  `-fopenmp` elsewhere

- `extlib/makefile-libPIPS` restores the `--as-needed` state it found
  around the MPI libraries (`--push-state` / `--pop-state`) instead of
  turning `--as-needed` on, which dropped from the link the libraries of the
  modules that follow and that the program does not call directly

- the Doxygen site: the outline of a page no longer shows "&#x2F;" for
  "/" (the pages job takes out of `navtree.js` the escape that Doxygen
  1.17 makes before setting the names as text), the types of the members
  go on more lines in a quarter of the table, where the longest of them
  pushed the names of all the others out of the page, and the titles of
  the groups of members take the colours of the light and the dark theme

- the Sphinx site: the signatures of the members on the dark theme, which
  kept the light grey of the light one under names coloured for the dark,
  and the cells of the tables on more lines, where the descriptions of the
  modules, the headers and the classes ran out of the page

- the Sphinx site: the content in the middle of the room the menu leaves on
  a wide screen, instead of against the menu, and the tables of the API
  reference as wide as the content, so that those of a page line up

- the titles of the Sphinx site in sentence case, as most of them were:
  the captions of the menu, "API reference", "Release notes" and two
  sections of the main page

- the tree of the Doxygen site: the pages of a module (the unit commitment
  model of UCBlock) go in its group Documentation instead of at the top of
  the tree, by `doxygen/page_ingroup.py`, an input filter that
  `sphinx/apiref.py` sets on their headers in `doxygen/pages.cfg`; the
  README, CONTRIBUTING and LICENSE of the umbrella, which are the pages of
  the project on the Sphinx site, are no longer pages of the reference;
  the forward declarations of ProxSuite are no longer classes of it; and a
  family of Blocks that holds all the Blocks of its module (SVMBlock) is
  the group Blocks, as in the other modules, and not "SVM Blocks"

- the outline of a page of the Doxygen site gives the overloads of a
  method with the types of their parameters (`doxygen/outline-overloads.js`,
  appended to `navtree.js` by the pages job), e.g., `mirror_of(ColVariable
  *)` and `mirror_of(RowConstraint *)`, and its entries go on more lines
  where they are wider than the panel

- `extlib/makefile-libGUROBI` stops only if the header of Gurobi is there
  and its library is not: it stopped whenever Gurobi was not installed, so
  that nothing including the makefiles of MILPSolver built without it

- INSTALL.sh builds ProxSuite 0.8.0, its latest release, which has no
  `cmake-module` submodule any more and needs cereal unless its
  serialization is turned off

- the tests of the modules are reachable by ctest from the build root in
  a fresh build too, where `BUILD_TESTING` was not yet defined when it was
  checked and the build root had no test

- the tests run from the build root have no timeout, as before the
  umbrella included CTest, whose default of 1500 s stopped the batteries
  of LagBFunction and PolyhedralFunctionBlock in the CI of BundleSolver

- INSTALL.sh and INSTALL.ps1 no longer touch the private `experiments`
  submodule unless asked to, whatever the local git configuration says, so
  that an installation never stops to ask for GitLab credentials

## [0.7.0] - 2026-10-09

### Added

- MultiKnapsackAssignBlock, the `Block` of the Multiple Knapsack Assignment
  Problem, whose sub-`Block` are `BinaryKnapsackBlock`
  (`BUILD_MultiKnapsackAssignBlock`, which turns on
  `BUILD_BinaryKnapsackBlock`), and its feature `mkab` in the smspp port of
  the vcpkg registry

- SatellitesBlock, the `Block` of the Satellite Constellation Design
  Problem, in its continuous and discrete versions, with the `Solver` of
  their sub-problems (`BUILD_SatellitesBlock`), and its feature
  `satellites` in the smspp port of the vcpkg registry

- SATBlock, the `Block` of the satisfiability problems and of the weighted
  partial MaxSAT, with the `SATSolver` that hand them to CaDiCaL and to
  MiniSat (`BUILD_SATBlock`); `INSTALL.sh` installs CaDiCaL from its package
  where there is one and from its source otherwise, and MiniSat from its
  source, whose library no distribution packages (`--without-cadical`,
  `--without-minisat`), Homebrew both on macOS; `extlib` has
  `makefile-libCaDiCaL` and `makefile-libMiniSat` and their default paths

- `INSTALL.sh` checks out the source of RECORD (`--without-record`), which
  BinaryKnapsackBlock compiles into `RECORDBinaryKnapsackSolver` when it finds
  it, and `extlib` has the default paths of RECORD and COMBO (`RECORD_ROOT`,
  `COMBO_ROOT`); COMBO, for academic or non-commercial use only, is not
  installed and is built only from a directory with its sources

- a commit says what it changes with the `Changelog:` and `Changelog-entry:`
  trailers of its message, or that it changes nothing worth telling with
  `[skip changelog]`; `changelog coverage` reads them, so that a commit is
  covered because it says so and not because an entry happens to share its
  words, and `changelog draft` collects them into the draft of a release
  [see CONTRIBUTING.md]

- `changelog`, which reads the CHANGELOG of the project and of every module:
  `check` says what does not hold in them, from a date that is not ISO to a
  link reference that names another release; `coverage` says which commits
  since the last tag no entry covers, so that what is missing is seen before
  the release and not after it; `links` writes the link references from the
  releases, each comparing against the release below it that has a tag; and
  `draft` writes the draft of a release, module by module, to be pruned. With
  `--repo` it works on one repository alone, which is what a module runs in
  its own pipeline

- the pipeline holds the CHANGELOG of the umbrella to the format at every
  push, reports on the whole project on a schedule, and writes the draft of
  the changelog among the artifacts of a release

- `ci/changelog.yml`, which every module includes to get the same job on its
  own CHANGELOG: the format at every push, and, on a merge request, an entry
  of [Unreleased] for every commit of the branch, unless its message carries
  [skip changelog]

### Changed

- every module is compiled as C++20, which the core already required, by
  CMake and by the makefiles alike, and so is a module generated from the
  ModuleTemplate; ACNetworkBlock and IntegralityBarrierFunction take pi from
  `std::numbers` rather than from the non-standard `M_PI` or a macro of their
  own

- upload-to-package-registry takes the version to publish, which the
  data/upload-* script of a module reads from its CMakeLists.txt: it refuses
  a version that is already there, a published version being never
  replaced, and writes `latest` too, for the trees that do not name a
  version yet

- `mirror-to-github` skips `moduletemplate`, which has moved to the private
  `smspp-develop` group and is not mirrored

- `INSTALL.sh` and `CMakeSettings.txt` build in Release when no build type is
  given, a build with no type carrying no optimization at all, which made
  everything built by hand one or two orders of magnitude slower than it had
  to be

- `INSTALL.sh` bounds the parallel jobs by the memory of the machine as well
  as by the cores, a compilation of the heavier headers taking more than a
  gigabyte per job and a machine with many cores and little memory going to
  the swap or being killed

### Removed

- COIN-OR (CoinUtils, Osi, Clp) and NDOSolver/FiOracle, which the
  BundleSolver no longer uses since its version 2.0: `INSTALL.sh` and
  `INSTALL.ps1` no longer build or look for them (`--without-coinor` is
  still accepted, and does nothing), and they are gone from `vcpkg.json`,
  from the `extlib` makefile paths, from the inputs of Doxygen and from the
  installation pages of the README and of the manual

### Fixed

- `CMakeSettings.txt` gives `-Wno-undefined-internal` to clang alone: it
  gave it to gcc too, which answered that it does not know the option and
  stopped there

- `changelog` takes the last release of a repository from its version tags
  alone: a tag that names something else, e.g., `archive/<branch>`, sorted
  above them, so `check` compared the CHANGELOG of `tests` with it and
  `coverage` and `draft` started the range of commits from it

## [0.6.3] - 2026-09-14

### Fixed

- the makefiles of the modules declare the same dependencies as CMake does:
  LagrangianDualSolver brings in MILPSolver, which PrimalProximalHeur needs,
  StochasticBlock no longer brings in the facility location Block, and the
  complete makefile of InvestmentBlock does not list the core objects twice

- StochasticBlock no longer turns CapacitatedFacilityLocationBlock on, which
  it stopped using when `ScenarioReductor.cpp` went away: a build of
  SDDPBlock, or of any other stochastic module, no longer drags in the
  facility location Block and the two Blocks it needs

## [0.6.2] - 2026-09-14

### Fixed

- the link that carries the name a tool had before the prefix is made in the
  directory of the install and not in the one of the configure, so that
  `cmake --install --prefix` puts it next to the tool instead of failing on
  the directory of the machine

## [0.6.1] - 2026-09-13

### Added

- the operating rules of a nuclear unit in the `NuclearUnitBlock` of UCBlock,
  with the labelled dynamic programming that solves them, and the options
  that decide whether the optimal schedule uses them

- the samples of a sparse data set are read as the list of their nonzeroes in
  SVMBlock, which is how its kernel is computed there: on `w8a`, which is 3.9
  per cent full, a factor of 4.5 on the solve

### Changed

- the installed tools carry the name of the project, e.g.
  `smspp_ucblock_solver` and `smspp_chgcfg`, so that they are recognisable
  among all the others where they are installed; each of them is also
  installed under the name it had before, which is a link to it and which a
  later release will drop

- `intLogVerb` of the `PrimalProximalHeur` of LagrangianDualSolver is one
  composite value, v + 4 * w, carrying the verbosity of the heuristic and
  that of its inner Solver

- the start of the Gurobi environment is retried, with a growing wait, when
  the license service refuses it for a transient reason

- the project is packaged for Ubuntu in the PPA `ppa:smspp/ppa`, one package
  per module and one per tool, and for Homebrew in the tap
  `SMSpp-Project/smspp`; the README and the wiki tell the four ways of
  installing it ready-made

### Fixed

- a direction is checked against a quadratic row of a `Block` too, the sign
  of the quadratic form deciding whether the row bounds it

- `FindStOpt` looks for the library in lowercase too, as a distribution
  packaging StOpt names it

- the master of the Benders decomposition needs the least numerical care of
  GUROBI, not none of it, and the residual of a cut is declared

- `is_sol_feasible()` and `is_sol_optimal()` of MCFBlock and of
  SingleFlowDCRBlock read the Solution and leave the Variable alone

## [0.6.0] - 2026-09-12

### Added

- MultiStageStochasticBlock, SVMBlock, SingleFlowDCRBlock, BranchAndXSolver,
  BendersDecompositionSolver, ScenarioReductionSolver, FrankWolfeSolver,
  MCFClassSolver and MCFLemonSolver among the submodules, and pySMSpp, the
  Python interface

- PIPS-IPM++, Torch, LIBSVM and LIBLINEAR among the optional dependencies,
  in INSTALL.sh, extlib and the vcpkg manifest

- the release of a tag puts its tarball in the generic package registry of
  the project, with the version of every submodule written in its
  VERSION.txt, and updates the smspp port of vcpkg-registry to it; the
  release notes list the submodules that are not on a tag of their own

### Changed

- every module is on a release of its own, whose version its library
  carries:

    BendersDecompositionSolver        0.1.0
    BinaryKnapsackBlock               0.4.0
    BranchAndXSolver                  0.1.0
    BundleSolver                      0.5.0
    CapacitatedFacilityLocationBlock  0.3.0
    FrankWolfeSolver                  0.2.0
    InvestmentBlock                   0.2.0
    LagrangianDualSolver              0.3.0
    LukFiBlock                        0.4.0
    MCFBlock                          0.6.0
    MCFClassSolver                    0.2.0
    MCFLemonSolver                    0.2.0
    MILPSolver                        0.9.0
    MMCFBlock                         0.4.0
    MultiStageStochasticBlock         0.1.0
    ScenarioReductionSolver           0.2.0
    SDDPBlock                         0.6.0
    SingleFlowDCRBlock                0.1.0
    SMS++                             0.7.0
    StochasticBlock                   0.7.0
    SVMBlock                          0.1.0
    tools                             0.6.0
    TwoStageStochasticBlock           0.2.0
    UCBlock                           0.8.0

- the version of the project, as that of every module, is its git tag

- LEMONSolver is MCFLemonSolver, and BUILD_LagrangianDualSolver turns on
  BUILD_MILPSolver

## [0.5.0] - 2025-12-12

### Added

- TwoStageStochasticBlock

- CHANGELOG.md

### Changed

- moved to X.Y.Z release names and started overdue changelog

- significant changes in installation scripts and cmake / makefiles

[Unreleased]: https://gitlab.com/smspp/smspp-project/-/compare/0.8.0...develop
[0.8.0]: https://gitlab.com/smspp/smspp-project/-/compare/0.7.1...0.8.0
[0.7.1]: https://gitlab.com/smspp/smspp-project/-/compare/0.7.0...0.7.1
[0.7.0]: https://gitlab.com/smspp/smspp-project/-/compare/0.6.3...0.7.0
[0.6.3]: https://gitlab.com/smspp/smspp-project/-/compare/0.6.2...0.6.3
[0.6.2]: https://gitlab.com/smspp/smspp-project/-/compare/0.6.1...0.6.2
[0.6.1]: https://gitlab.com/smspp/smspp-project/-/compare/0.6.0...0.6.1
[0.6.0]: https://gitlab.com/smspp/smspp-project/-/compare/0.5.0...0.6.0
[0.5.0]: https://gitlab.com/smspp/smspp-project/-/compare/0.4.0...0.5.0
