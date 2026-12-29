# Customize the configuration

This guide covers how to **customize the configuration** of SMS++ when building it with [CMake]. It applies both to the umbrella [SMS++ Project] — which fetches, configures and builds all the modules at once — and to the individual modules, which can be fetched, configured and built one by one. Some modules expose additional configuration options of their own, documented in their `README`.

If you just want to get SMS++ up and running with sane defaults, follow the [installation guide](../install/Installing-SMS++.md) and the [INSTALL scripts](../install/Installing-SMS++.md#installsh) instead — in most cases you don't need to touch any of the settings below.


## How to pass settings to CMake

You can add or change a setting by passing a custom variable to CMake on the command line with the `-D` option (note the `D`):

```sh
cmake <source-tree> -D<VAR_NAME>=<var-value>
```

For example:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
```

> **Note:** for a primer on how CMake works, see the [official CMake tutorial](https://cmake.org/cmake/help/latest/guide/tutorial/index.html).

If you are building through the umbrella [SMS++ Project], you can also set the same variables once and for all in the `CMakeSettings.txt` file at the root of the project, using the [`set`] command in its cache form:

```cmake
set(<VAR_NAME> <var-value> CACHE <type> "<description>")
```

`CMakeSettings.txt` is included at the very top of the umbrella `CMakeLists.txt`, so anything you set there is picked up automatically at configure time. A cache entry is written only when it is not there yet, so a value given with `-D` wins over the one of the file (a plain `set(<VAR_NAME> <var-value>)` would hide it). It ships with a few settings already active (`BUILD_SHARED_LIBS`, `CMAKE_EXPORT_PACKAGE_REGISTRY`, `Boost_NO_WARN_NEW_VERSIONS`) and many more commented out, ready to be uncommented.

Finally, if you prefer an interactive interface over the command line, configure once and then edit the cached variables with [`ccmake`] (Linux/macOS) or [`cmake-gui`] (Windows):

```sh
cd build
ccmake ..        # Linux/macOS, needs cmake-curses-gui
cmake-gui .      # Windows
```

This is handy to toggle the `BUILD_*` module flags (see below) and to point external libraries to custom locations without re-typing long command lines.

[`set`]:      https://cmake.org/cmake/help/latest/command/set.html
[`ccmake`]:   https://cmake.org/cmake/help/latest/manual/ccmake.1.html
[`cmake-gui`]: https://cmake.org/cmake/help/latest/manual/cmake-gui.1.html

## Build type

The build type controls the optimization/debug flags passed to the compiler. Set it with [`CMAKE_BUILD_TYPE`]:

```sh
cmake <source-tree> -DCMAKE_BUILD_TYPE=Debug
```

The available build types, and the flags CMake adds for each, are:

| Value            | Compiler flags    |
| ---------------- | ----------------- |
| `Debug`          | `-g`              |
| `MinSizeRel`     | `-Os -DNDEBUG`    |
| `Release`        | `-O3 -DNDEBUG`    |
| `RelWithDebInfo` | `-O2 -g -DNDEBUG` |

By default, [`CMAKE_BUILD_TYPE`] is empty, so none of these flags are applied. For day-to-day use we recommend `Release`; in `Debug` builds the umbrella also disables inlining (`-fno-inline`) to make stepping through the code easier.

[`CMAKE_BUILD_TYPE`]: https://cmake.org/cmake/help/latest/variable/CMAKE_BUILD_TYPE.html

## Enabling and disabling modules

The umbrella project is a collection of Blocks, Solvers, tools and tests, each guarded by its own `BUILD_<Module>` option. By default a module is built **only if its submodule has already been initialized** (i.e. its `CMakeLists.txt` is on disk); otherwise the option defaults to `OFF`. When a `BUILD_*` flag is turned `ON` but the submodule is missing, the umbrella initializes it for you with `git submodule update --init --recursive`.

The available flags are:

**Blocks**

| Flag                                       | Module |
| ------------------------------------------ | ------ |
| `BUILD_BinaryKnapsackBlock`                | DP-based binary knapsack |
| `BUILD_UCBlock`                            | Unit Commitment (power systems) |
| `BUILD_MCFBlock`                           | Min-Cost Flow Block |
| `BUILD_MMCFBlock`                          | Multicommodity MCF |
| `BUILD_LukFiBlock`                         | Test functions for nonsmooth optimization |
| `BUILD_StochasticBlock`                    | Stochastic wrapper |
| `BUILD_SDDPBlock`                          | SDDP algorithm |
| `BUILD_CapacitatedFacilityLocationBlock`   | Capacitated Facility Location |
| `BUILD_InvestmentBlock`                    | Investment problem |
| `BUILD_TwoStageStochasticBlock`            | Two-stage stochastic wrapper |
| `BUILD_MultiStageStochasticBlock`          | Multi-stage stochastic aggregation |
| `BUILD_SVMBlock`                           | Support Vector Machine training |
| `BUILD_SingleFlowDCRBlock`                 | Delay-Constrained Routing |
| `BUILD_SATBlock`                           | Satisfiability and weighted MaxSAT |
| `BUILD_SatellitesBlock`                    | Satellite Constellation Design |
| `BUILD_MultiKnapsackAssignBlock`           | Multiple Knapsack Assignment |
| `BUILD_GeneralizedAssignmentBlock`         | Generalized Assignment Problem |
| `BUILD_HQPBlock`                           | Hierarchical (lexicographic) QPs |
| `BUILD_CSPBlock`                           | Constraint satisfaction problems (CP) |

**Solvers**

| Flag                               | Module |
| ---------------------------------- | ------ |
| `BUILD_MILPSolver`                 | MILP/MIQP via HiGHS, SCIP, CPLEX, Gurobi, MOSEK, PIPS-IPM++, DAQP and the other QP solvers; FASTQPA, native |
| `BUILD_BranchAndXSolver`           | Branch-and-X solver |
| `BUILD_BendersDecompositionSolver` | Benders decomposition |
| `BUILD_BundleSolver`               | Bundle / nondifferentiable optimization |
| `BUILD_LagrangianDualSolver`       | Lagrangian dual |
| `BUILD_FrankWolfeSolver`           | Frank-Wolfe / Dantzig-Wolfe decomposition |
| `BUILD_MCFClassSolver`             | MCFSolver, wraps MCFClass |
| `BUILD_MCFLemonSolver`             | MCF via abLEMON |
| `BUILD_ScenarioReductionSolver`    | Scenario reduction |
| `BUILD_SubGradSolver`              | Deflected and projected subgradient methods |
| `BUILD_BDMinQuadSolver`            | Master QP of the bundle |

**Tools and tests**

| Flag          | What it builds |
| ------------- | -------------- |
| `BUILD_tools` | Command-line tools |
| `BUILD_tests` | System / integration test suites |

To build only a subset of modules, turn the others off explicitly, for example:

```sh
cmake -S . -B build -DBUILD_SDDPBlock=OFF -DBUILD_BundleSolver=OFF
```

or, the other way around, enable just what you need on top of a minimal configuration:

```sh
cmake -S . -B build -DBUILD_UCBlock=ON -DBUILD_MILPSolver=ON -DBUILD_tests=ON
```

> **Tip:** you can also simply comment out the modules you don't need directly in the umbrella `CMakeLists.txt`, or toggle the flags interactively with `ccmake` / `cmake-gui`.

### Automatic dependency resolution

Each module flag automatically pulls in the modules it depends on, so you never have to enable a dependency by hand. The umbrella resolves the following direct dependencies before adding any subdirectory, repeating the pass until nothing changes, so that the dependencies of a dependency are pulled in too (e.g., `BUILD_ScenarioReductionSolver` turns on `BUILD_TwoStageStochasticBlock`, and this one `BUILD_StochasticBlock`):

- `BUILD_MMCFBlock` → `BUILD_MCFBlock`, `BUILD_BinaryKnapsackBlock`
- `BUILD_TwoStageStochasticBlock` → `BUILD_StochasticBlock`
- `BUILD_MultiStageStochasticBlock` → `BUILD_TwoStageStochasticBlock`
- `BUILD_SDDPBlock` → `BUILD_StochasticBlock`
- `BUILD_CapacitatedFacilityLocationBlock` → `BUILD_MCFBlock`, `BUILD_BinaryKnapsackBlock`
- `BUILD_MultiKnapsackAssignBlock` → `BUILD_BinaryKnapsackBlock`
- `BUILD_GeneralizedAssignmentBlock` → `BUILD_BinaryKnapsackBlock`
- `BUILD_PlanningBlock` → `BUILD_MCFBlock`
- `BUILD_BundleSolver` → `BUILD_MILPSolver`
- `BUILD_LagrangianDualSolver` → `BUILD_MILPSolver`
- `BUILD_MCFClassSolver` → `BUILD_MCFBlock`
- `BUILD_MCFLemonSolver` → `BUILD_MCFBlock`
- `BUILD_ScenarioReductionSolver` → `BUILD_TwoStageStochasticBlock`

Whenever any module is enabled, the [SMS++ core library] is built as well, since every module depends on it.

> **MILP back-ends:** enabling `BUILD_MILPSolver` builds whichever of the interchangeable solver back-ends are found on your system — `HiGHSMILPSolver` ([HiGHS](https://highs.dev)), `SCIPMILPSolver` ([SCIP](https://scipopt.org)), `CPXMILPSolver` ([CPLEX](https://www.ibm.com/products/ilog-cplex-optimization-studio)), `GRBMILPSolver` ([Gurobi](https://www.gurobi.com)), `MOSEKMILPSolver` ([MOSEK](https://www.mosek.com)), `DAQPMILPSolver` ([DAQP](https://github.com/darnstrom/daqp), convex QP and LP problems with linear constraints, dense), the other convex QP solvers (qpOASES, Clarabel, ProxQP, PIQP, OSQP, qpmad, quadprog, HPIPM, PermonQP and, since SMS++ 0.9.0, PDHCG; see the [README of MILPSolver](https://gitlab.com/smspp/milpsolver)) and, on Linux only, `PIPSMILPSolver` ([PIPS-IPM++](https://gitlab.com/pips-ipmpp/pips-ipmpp), LP problems only). At least one of them must be installed, since `FASTQPAMILPSolver`, which needs no library and is always built, only solves convex MIQPs; see the [installation guide](../install/Building-the-dependencies.md#cplex) for how to install them.

## Build the system tests

Unlike the older `BUILD_TESTING` toggle, the integration/system test suites in the umbrella are controlled by the `BUILD_tests` flag described above. Enable them with:

```sh
cmake <source-tree> -DBUILD_tests=ON
```

and disable them (the default, unless the `tests` submodule is already initialized) with `-DBUILD_tests=OFF`. Once configured, run them with:

```sh
ctest -V -C Release            # run all tests
ctest -V -R <test-name>        # run a single test by name pattern
```

## Shared or static libraries

The vanilla CMake default is to build **static** libraries. The umbrella, however, sets `BUILD_SHARED_LIBS` to `ON` in `CMakeSettings.txt` (and that is also the default of its option), so by default it builds **shared** libraries. To override this, pass (static libraries need CMake 3.30):

```sh
cmake <source-tree> -DBUILD_SHARED_LIBS=OFF   # static
cmake <source-tree> -DBUILD_SHARED_LIBS=ON    # shared
```

On Windows, when building shared libraries the umbrella automatically sets `CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON` so that all symbols are exported from the DLLs.

The makefiles build shared libraries too, one for each module, and link the objects as they are with `make SMSppSTATIC=1` [see [the makefiles](../install/Installing-SMS++.md#from-the-source-tree-with-the-makefiles)].

## Location of external libraries

CMake automatically finds the required libraries when they are installed in standard system locations (e.g. via `apt` on Debian-based systems, `homebrew` on macOS, or `vcpkg` on Windows). If you installed them with our [installation guide](../install/Installing-SMS++.md) or the [INSTALL scripts](../install/Installing-SMS++.md#installsh), they should be picked up out of the box.

The default search locations are defined, per operating system, in:

- [`extlib/makefile-default-paths-linux`](https://gitlab.com/smspp/smspp-project/-/blob/develop/extlib/makefile-default-paths-linux)
- [`extlib/makefile-default-paths-macos`](https://gitlab.com/smspp/smspp-project/-/blob/develop/extlib/makefile-default-paths-macos)
- [`extlib/makefile-default-paths-win`](https://gitlab.com/smspp/smspp-project/-/blob/develop/extlib/makefile-default-paths-win)
- [`extlib/makefile-default-paths-mingw`](https://gitlab.com/smspp/smspp-project/-/blob/develop/extlib/makefile-default-paths-mingw), in a shell of MSYS2 (where `MSYSTEM` is set), with the packages of MSYS2 in the prefix of its environment and the rest in its `/opt`

These files are shared between the CMake build and the hand-written makefiles: the umbrella `CMakeLists.txt` parses the `<Lib>_ROOT = <path>` entries and turns them into the corresponding CMake variables (skipping the generic `/usr` and `/usr/local` defaults, which CMake already searches).

### Overriding paths individually

If a library is installed somewhere non-standard, point CMake at it with the matching `*_ROOT` variable:

| Variable         | Path                             |
|------------------|----------------------------------|
| `Boost_ROOT`     | Boost root directory             |
| `Eigen3_ROOT`    | Eigen3 root directory            |
| `netCDF_ROOT`    | netCDF-C root directory          |
| `netCDFCxx_ROOT` | netCDF-C++ root directory        |
| `LEMON_ROOT`     | abLEMON root directory           |
| `CPLEX_ROOT`     | CPLEX root directory             |
| `GUROBI_ROOT`    | Gurobi root directory            |
| `SCIP_ROOT`      | SCIP root directory              |
| `HiGHS_ROOT`     | HiGHS root directory             |
| `PIPSIPMPP_ROOT` | PIPS-IPM++ checkout root         |
| `DAQP_ROOT`      | DAQP root directory              |
| `MOSEK_ROOT`     | MOSEK root directory (of a version, e.g. `/opt/mosek/12.0`, or the one above it) |
| `qpOASES_ROOT`, `Clarabel_ROOT`, `proxsuite_ROOT`, `piqp_ROOT`, `osqp_ROOT`, `qpmad_ROOT`, `quadprog_ROOT`, `HPIPM_ROOT`, `PDHCG_ROOT` (since SMS++ 0.9.0) | root directories of the QP solvers of MILPSolver |
| `StOpt_ROOT`     | StOpt root directory             |
| `FastFlow_ROOT`  | FastFlow root directory          |
| `Torch_ROOT`     | Torch (PyTorch C++ API) root directory |
| `LIBSVM_ROOT`, `LIBLINEAR_ROOT` | LIBSVM and LIBLINEAR root directories (SVMBlock) |
| `CADICAL_ROOT`, `MINISAT_ROOT` | CaDiCaL and MiniSat root directories (SATBlock) |
| `RECORD_ROOT`, `COMBO_ROOT` | directories of the RECORD and COMBO sources (BinaryKnapsackBlock) |

For example, if you extracted Boost in `/my/custom/path`:

```sh
cmake <source-tree> -DBoost_ROOT="/my/custom/path"
```

### Overriding paths in bulk (`makefile-paths`)

If several libraries need to be relocated, editing the command line every time gets tedious. Instead, copy the default file for your OS into `extlib/makefile-paths` and edit the paths there:

```sh
cp extlib/makefile-default-paths-linux extlib/makefile-paths
# then edit extlib/makefile-paths
```

`extlib/makefile-paths`, if present, is read **first** by both the CMake build and the makefiles, and the values it defines take precedence over the OS defaults. Because this file is `.gitignore`-d, your local paths are never committed and survive a `git pull` without conflicts. A typical Linux override looks like:

```make
CPLEX_ROOT     = /opt/ibm/ILOG/CPLEX_Studio
GUROBI_ROOT    = /opt/gurobi
SCIP_ROOT      = /opt/scip
HiGHS_ROOT     = /opt/HiGHS
PIPSIPMPP_ROOT = /opt/pips-ipmpp
DAQP_ROOT      = /opt/daqp
StOpt_ROOT     = /opt/StOpt
Torch_ROOT     = /opt/torch
```

The same override mechanism applies to the makefile-only sub-projects shipped inside some modules, namely `MCFClassSolver/MCFClass/extlib/makefile-paths`. The [INSTALL scripts](../install/Installing-SMS++.md#installsh) generate all of these automatically when run with a non-default `--install-root`.

### Leaving the default paths out

With CMake, `-DSMSPP_EXTLIB_DEFAULTS=OFF` leaves the default paths of `extlib/makefile-default-paths-*` out (`extlib/makefile-paths` is still read), so that the `*_ROOT` variables are only those given on the command line: this is what a package is built with, lest it take in whatever the building machine has under, e.g., `/opt`. A few Find modules look in `/opt` by themselves (those of CPLEX, Gurobi, MOSEK and SCIP, and BinaryKnapsackBlock for the RECORD and COMBO sources), and a package turns them off one by one (`CMAKE_DISABLE_FIND_PACKAGE_<name>`, `RECORD_ROOT=OFF`, `COMBO_ROOT=OFF`).

> **Windows / vcpkg:** on Windows the dependencies listed in the `vcpkg.json` manifest (Boost, HiGHS, StOpt, abLEMON, netCDF-C++, MS-MPI, …) are resolved by vcpkg in *manifest mode* at configure time. Point CMake at the vcpkg toolchain with `-DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake`; the `*_ROOT` defaults in `makefile-default-paths-win` then point inside `C:/vcpkg/installed/x64-windows`. See the [installation guide](../install/Building-the-dependencies.md#windows) for the full Windows setup.

## Using the User Package Registry

When building modules individually, other modules locate the [SMS++ core library] (and each other) through CMake's `find_package`, which normally requires the library to be **installed**. You can skip the install step by exporting each build tree into CMake's [User Package Registry] with [`CMAKE_EXPORT_PACKAGE_REGISTRY`]:

```sh
cmake <source-tree> -DCMAKE_EXPORT_PACKAGE_REGISTRY=ON
```

Once a package is exported in the registry, CMake finds it even if it is not installed system-wide. This is particularly convenient when building SMS++ submodules without installing the core library first.

> **Note:** in the umbrella [SMS++ Project], `CMAKE_EXPORT_PACKAGE_REGISTRY` is set to `ON` by default (in `CMakeSettings.txt`), so all the modules build against one another out of the build tree, with no install required.

[`CMAKE_EXPORT_PACKAGE_REGISTRY`]: https://cmake.org/cmake/help/latest/variable/CMAKE_EXPORT_PACKAGE_REGISTRY.html

## Custom output directories

By default, CMake writes the build artifacts under the build directory. To collect all libraries and executables under predictable `lib/` and `bin/` folders, uncomment the corresponding lines in `CMakeSettings.txt` (or pass them with `-D`):

```cmake
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib CACHE PATH
    "Directory of the static libraries")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib CACHE PATH
    "Directory of the shared libraries")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin CACHE PATH
    "Directory of the executables")
```

## See also

- [Installation guide](../install/Installing-SMS++.md) — install SMS++ and its dependencies.
- [Getting started](Getting-Started-with-SMS++.md) — your first SMS++ program.
- [Troubleshooting](Troubleshooting.md) — solutions to common build and configuration problems.

[CMake]:               https://cmake.org/
[SMS++ Project]:       https://gitlab.com/smspp/smspp-project
[SMS++ core library]:  https://gitlab.com/smspp/smspp
[User Package Registry]: https://cmake.org/cmake/help/latest/manual/cmake-packages.7.html#user-package-registry
