# 2. Installation and first build {#ch-2}

[Source: [`README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/README.md), [`CMakeLists.txt`](https://gitlab.com/smspp/smspp-project/-/blob/develop/CMakeLists.txt), [`CMakeSettings.txt`](https://gitlab.com/smspp/smspp-project/-/blob/develop/CMakeSettings.txt) and [`INSTALL.sh`](https://gitlab.com/smspp/smspp-project/-/blob/develop/INSTALL.sh) of the umbrella;
[`SMS++/cmake/SMSppModule.cmake`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/SMSppModule.cmake), [`CheckModule.cmake`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/CheckModule.cmake),
[`SMS++/lib/makefile-c`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-c), [`makefile-shared`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-shared), [`makefile-mod`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-mod)]

We are concerned in this chapter with how one obtains SMS++ and builds
it for the first time, and we keep it deliberately short, since the
detailed installation steps are those of the installation guide, i.e.,
[Appendix E](E-installing.md#app-E). We give here an orientation,
together with the one idea that a newcomer most needs before consulting
the guide, i.e., that two build systems coexist,
each made for a different use. We list the dependencies and the binary
distributions ([§2.1](02-installation.md#sec-2-1)), and describe the
umbrella project
([§2.2](02-installation.md#sec-2-2)) and the two build systems
([§2.3](02-installation.md#sec-2-3)). We then point to the testers
that are the natural first targets
([§2.4](02-installation.md#sec-2-4)), and close with the two failures
that are common enough to be discussed here
([§2.5](02-installation.md#sec-2-5)).

## 2.1 Dependencies {#sec-2-1}

The core library of SMS++ requires a C++20 compiler (a recent `g++`,
`clang++` or MSVC), [Boost](https://www.boost.org) (version 1.72 or
later, headers only), the C++ interface
to [netCDF](https://www.unidata.ucar.edu/software/netcdf/)
(`netCDF-cxx4`) and [Eigen](https://eigen.tuxfamily.org). Furthermore,
the CMake build fetches the header-only
[FastFlow](https://github.com/fastflow/fastflow) library at
configuration time, at a fixed commit (the same that a release tarball
carries), and therefore needs the network, unless a local
copy is given by `FETCHCONTENT_SOURCE_DIR_FASTFLOW`. A release
tarball, instead, carries FastFlow in its `third-party/` directory,
together with the RECORD code of `BinaryKnapsackBlock` and with the
PBeFS and ADS described below, and hence its build fetches nothing.
Each of these sources, as every other that SMS++ downloads, has a record
in [`deps.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/deps.tsv)
of the umbrella (since SMS++ 0.9.0), whose fallback is the commit, or the
release, at which all the places that name it (the `cmake/` of the
modules, the recipes of `packaging/`, the vcpkg registry) pin it:
`packaging/third_party.py check` checks that they agree with `deps.tsv`,
and `packaging/third_party.py bump` moves them together with it (see
`packaging/README.md`).

Beyond the core, the individual modules require optional
dependencies, each of which can be omitted if the corresponding
functionality is not needed:

- the `MILPSolver` family wraps the MIP solvers CPLEX, Gurobi,
  MOSEK, [SCIP](https://scipopt.org/) and [HiGHS](https://highs.dev)
  (the last two open source), the interior-point solver PIPS-IPM++
  for LPs and for convex QPs whose Hessian is separable by sub-`Block`,
  and the open-source convex QP solvers DAQP, qpOASES, ProxQP, PIQP,
  OSQP, qpmad, HPIPM, quadprog, Clarabel, PermonQP and PDHCG (since
  SMS++ 0.9.0), the last a first-order method on the CPU or on a GPU.
  Each back-end is built if its library is found and the CMake option
  `MILPSolver_USE_<X>` (e.g., `MILPSolver_USE_OSQP`) is on, as it is by
  default, while `FASTQPAMILPSolver` (since SMS++ 0.9.0), a
  native branch-and-bound for convex MIQPs, needs no library and is
  always built. An option stays on when the library is not found, so
  that a later run of CMake builds the back-end once the library is
  installed, and the back-ends built are listed by the property
  `MILPSolver_BACKENDS` of the target `SMS++::MILPSolver` (since SMS++
  0.9.0), which a module or a test reads with a generator expression,
  e.g.,
  `$<IN_LIST:GUROBI,$<TARGET_PROPERTY:SMS++::MILPSolver,MILPSolver_BACKENDS>>`.
  With `MILPSolver_GUROBI_RUNTIME` (off by default, since SMS++ 0.9.0)
  `GRBMILPSolver` is built also where Gurobi is not there,
  since it does not link Gurobi but opens the library of Gurobi 11 to 14
  when the first one is constructed (as the packages that cannot depend
  on Gurobi do), looking for it in the file of `SMSpp_GUROBI_LIBRARY`, in
  `GUROBI_HOME` (the directory of the platform, e.g.,
  `/opt/gurobi1400/linux64`, as Gurobi says), in `GUROBI_ROOT` (the one
  that holds it, e.g., `/opt/gurobi`, as the find module of Gurobi and
  the installer of MILPSolver say), in `CONDA_PREFIX` (where the package
  `gurobi` of the channel of Gurobi puts it), in the directories of the
  installers of Gurobi, in the `gurobi*` of the home directory (where the
  installer of MILPSolver puts it when it cannot write in the system) and
  in those of the system; where it is not found,
  `Solver::has_Solver()` answers false for `GRBMILPSolver`, and
  constructing one throws `std::runtime_error` with the files tried.
  `MILPSolver_CPLEX_RUNTIME` does the same for `CPXMILPSolver` and CPLEX
  12.10 to 22.2, whose library is also looked for in
  `CPLEX_STUDIO_DIR<version>` and `CPLEX_ROOT` (and in `SMSpp_CPLEX_LIBRARY`
  and `CONDA_PREFIX`, where the package `cplex` of the channel of IBM puts
  it). Where the library is there but its license is not,
  `Solver::has_Solver()` also answers false for `GRBMILPSolver`,
  `CPXMILPSolver` and `MOSEKMILPSolver` (since SMS++ 0.9.0), which are
  constructed all the same but cannot solve, so that the tests and whoever
  picks the first usable `:Solver` of a configuration pass over them;
- `HQPDAQPSolver` of `HQPBlock` wraps DAQP (a version with
  `daqp_set_soft_weights()`), and it is built if DAQP is found and the
  CMake option `HQPBlock_USE_DAQP` is on, as it is by default; as with
  `MILPSolver`, the option stays on when DAQP is not found, and the
  property `HQPBlock_BACKENDS` of the target `SMS++::HQPBlock` (since
  SMS++ 0.9.0) is `DAQP` if `HQPDAQPSolver` is built and empty
  otherwise;
- `MCFSolver` wraps the algorithms of the
  [MCFClass](https://github.com/frangio68/Min-Cost-Flow-Class)
  library, and `MCFLemonSolver` those of
  [abLEMON](https://github.com/dmeoli/abLEMON), the maintained fork
  of [LEMON](https://lemon.cs.elte.hu);
- `SDDPSolver` wraps the SDDP engine of the
  [StOpt](https://gitlab.com/stochastic-control/StOpt) project;
- the `:Solver`s of `SATBlock` wrap CaDiCaL and MiniSat, those of
  `SVMBlock` LIBSVM and LIBLINEAR, and two of those of
  `BinaryKnapsackBlock` the RECORD and COMBO codes;
- `BundleSolverML` and `LagrangianDualRelaxationSolverML` use Torch;
  each of them is in a separate library (`SMS++::BundleSolverML` and
  `SMS++::LagrangianDualSolverML`, respectively), built only if Torch is
  found, and hence a program that does not use
  them does not load Torch (with the makefiles too, since SMS++ 0.9.0,
  where `BundleSolverML` and `LagrangianDualRelaxationSolverML` are the
  plugins `libBundleSolverML` and `libLagrangianDualSolverML` of their
  modules);
- the SDDP battery of the tests of `InvestmentBlock` writes its
  instances by a Python script through `ncgen`, the tool of netCDF
  (`netcdf-bin` on Debian and Ubuntu, which the installation script
  below installs), and it is left out where either is not found;
- `FlatZincCSPSolver` of `CSPBlock` (since SMS++ 0.9.0) runs an external
  FlatZinc solver as a separate process, typically the CP-SAT, Gecode or
  Chuffed of the [MiniZinc](https://www.minizinc.org) bundle, which is
  needed only at run time and which the installation scripts below
  install unless they are given `--without-flatzinc`
  (`-withoutFlatzinc`). The process is run by `SMSppRunner`, the runner
  of external programs of the core (cf.
  [Section 18.8](18-factories-netcdf.md#sec-18-8)), so that the module
  needs nothing beyond the core at build time;
- `FastDownwardSolver` of `PlanningBlock` (since SMS++ 0.9.0) runs the
  planner [Fast Downward](https://www.fast-downward.org) (or one built
  on it, such as Scorpion) as a separate process, which is needed only
  at run time, and which the installation scripts below build from its
  release unless they are given `--without-fastdownward`
  (`-withoutFastdownward`); `PlanningBlock/tools/install_fast_downward.sh`
  builds it, and Scorpion with `--with-scorpion`, under a chosen prefix.
  As in `CSPBlock`, the process is run by `SMSppRunner`, with its
  arguments one by one and no shell in between (each word of
  `strFDOptions` one argument), and the module needs nothing beyond the
  core at build time;
- `BranchAndXSolver`, `PlanningBlock` and `UCBlock` use (since SMS++
  0.9.0) the headers of two libraries: `BranchAndXSolver` may explore its
  tree by the parallel branch-and-bound of
  [PBeFS](https://github.com/dmeoli/PBeFS),
  the `PlanningSearchSolver` of `PlanningBlock` searches the states of a
  task by its A* and HDA*, and the `ThermalUnitDPSolver` of `UCBlock`
  searches its graph by its A* and its parallel best-first searches and
  solves its economic dispatches in parallel on a pool of threads of
  [ADS](https://github.com/dmeoli/ADS), on which the parallel searches of
  PBeFS run. The three modules take the headers of both, PBeFS at the
  commit that all three pin in their `cmake/PBeFS.cmake` and ADS at the
  commit that this PBeFS pins in turn, and, as for
  FastFlow, the CMake build downloads them at configuration time when no
  local copy is given, and links neither; since the three share one copy,
  the CMake build of the umbrella stops if their pins differ, unless
  `FETCHCONTENT_SOURCE_DIR_PBEFS` gives the source tree.

For a first installation, the project provides two scripts that install
the dependencies in default locations and then build and install SMS++:
[`INSTALL.sh`](https://gitlab.com/smspp/smspp-project/-/blob/develop/INSTALL.sh)
on Debian, Ubuntu and their derivatives, on macOS and in a shell of MSYS2,
and `INSTALL.ps1` on Windows (which hands over to `INSTALL.sh` in MSYS2,
and prints its command for WSL). Each installs only the programs and the
libraries of the *toolchain* chosen, i.e., the compilers, the generator of
CMake and the package manager of the libraries (a record of
`toolchains.tsv` of the umbrella), or, with `--method=package`, the binary
package of SMS++ of the channel of that toolchain. Since SMS++ 0.9.0 the
two scripts have the same options, one to one, the same sections and
helpers, and read the same tables, which `./installers check` compares in
the CI (what only one of them has, such as the Visual Studio and vcpkg of
Windows, sits in helpers of its own, listed there with the reason), install
the Build Tools of the latest Visual Studio when Windows has none, and
write no version of what they download, which is taken at run time within
the caps of `deps.tsv`. They install no dependency themselves: each is
installed by an installer in the `tools/` of the module that uses it (the
dependencies of the core by `SMS++/tools/install_core_deps.sh`, the
back-ends of `MILPSolver` and CPLEX by `install_milp_backends.sh`, Torch by
that of `BundleSolver`, the solvers of `SATBlock`, the MiniZinc bundle of
`CSPBlock`, Fast Downward of `PlanningBlock`, and so on), as the record of
the dependency in `packages.tsv` says, and since SMS++ 0.9.0 only for the
modules of the build: those of `--modules`, or else those that the
`CMakeCache.txt` of a build of the clone turns on (e.g., by `ccmake`), or
else all of them, each with the modules that it needs. Hence a new module
adds its installer and its records, and the two scripts do not change.

A module left out of the build need not be installed in advance (since
SMS++ 0.9.0). The core installs with it the map of the classes of all the
modules, so that a program that asks for a class of a module that is not
there is told, in one line before the error, which module has it and how
to get it where the core runs (the package of the module, the commands of
CMake that build it in the tree, or `INSTALL.sh` run again). With the
environment variable `SMSpp_RESOLVE` set to `on`, in the build tree of the
umbrella and in the installation of `INSTALL.sh` (never in a package, nor
on Windows or under MPI), the core builds the module itself at run time
and then constructs the class; in the build tree it first installs, by the
installers of the modules, the external libraries that the class needs,
except CPLEX, Gurobi and MOSEK, whose license only the user may accept.
[§18.8](18-factories-netcdf.md#sec-18-8) gives the details, among which
the owners and the groups of the directories that the resolver trusts.

SMS++ is also distributed in binary form, by the PPA
`ppa:smspp-project/smspp` (one package per module and per tool), by
conda-forge, by the Homebrew tap `SMSpp-Project/smspp` and by the
[SMS++ vcpkg registry](https://gitlab.com/smspp/vcpkg-registry), while
the `packaging/` directory of the umbrella has the recipes of Conan,
Spack, Nix, the AUR, MSYS2 and xmake; the back-ends of `MILPSolver` that
each channel carries are listed in
[`packaging/README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packaging/README.md).
The build from the source tree, the two scripts with all their options
and each of these channels are the sections of the installation guide,
i.e., [Appendix E](E-installing.md#app-E) (since SMS++ 0.9.0), which
ends with the details of each dependency, for a build by hand [see
[Building the dependencies](../install/Building-the-dependencies.md)].
No package carries CPLEX, Gurobi or MOSEK, which cannot be
redistributed. Yet, the recipes of Conan, Spack and Nix can build the
back-ends against a local installation of each, while any other
build against them is a build from the sources.

## 2.2 The umbrella project and its modules {#sec-2-2}

SMS++ is distributed as an *umbrella* project,
[`smspp-project`](https://gitlab.com/smspp/smspp-project), whose role is to
provide a single way to download and build all the related modules together
(as well as to produce a unified Doxygen reference and to track the issues
that span several modules). On its branch `master` it points to the latest
releases of the core library ([`smspp`](https://gitlab.com/smspp/smspp)), of
the modules of the leaf and composite `:Block`s (`MCFBlock`,
`BinaryKnapsackBlock`, `CapacitatedFacilityLocationBlock`, `MMCFBlock`,
`UCBlock`, `SDDPBlock`, `StochasticBlock`, `TwoStageStochasticBlock`,
`InvestmentBlock`, and so on) and of those of the `:Solver`s (`MILPSolver`,
`LagrangianDualSolver`, `BundleSolver`, and so on). The shared `tests` and
`tools` repositories are submodules as well, and on the branch `develop`
all of them point to their development versions. The umbrella also carries,
as submodules, the Python packages `pySMSpp` and `pypsa2smspp`, which CMake
neither initializes nor builds, and which are installed with `pip`. The former
is the Python interface of SMS++, which builds the netCDF files of SMS++
models, runs the SMS++ tools on them and reads their results back; the latter
translates a PyPSA energy-system network into the corresponding SMS++ model.
Cloning the umbrella with its submodules is the recommended way to obtain a
consistent set of modules.

## 2.3 Two build systems, two uses {#sec-2-3}

One can build SMS++ either with [CMake](https://cmake.org) or with
plain makefiles, and the choice is not entirely arbitrary, since the
two suit rather different workflows.

CMake (version 3.24 or later, since SMS++ 0.9.0; 3.21 for version
0.8.0) builds *out of source*, i.e., the
products of the build go to a separate tree. This makes it the better
choice for a one-off installation, since one who only wants SMS++ to
link against from another project configures, builds and installs it
once. A CMake project then
finds it by `find_package(SMS++)`, and links the target
`SMS++::SMS++` (or the target of any other module). Its standard
interactive front-end
[`ccmake`](https://cmake.org/cmake/help/latest/manual/ccmake.1.html)
presents the options of the configuration (which optional interfaces
to external solvers to enable, where the dependencies are, a debug or
a release build) as a menu, without editing any file. Each module is
switched on and off by its `BUILD_<module>` option (e.g.,
`BUILD_UCBlock` or `BUILD_MILPSolver`), which is on by default for the
submodules that are checked out, and which also switches on the
modules it requires, as well as those that these require in turn
(e.g., `BUILD_ScenarioReductionSolver` switches on
`BUILD_TwoStageStochasticBlock`, and this one `BUILD_StochasticBlock`).
A module that is not checked out is fetched when
its option is turned on, while the core `SMS++` is always built (also
in a clone with no other submodule checked out). Unless one is given, the build type is
`Release`. Several options of the configuration are
described in the guide
[Customize the configuration](../guides/Customize-the-Configuration.md),
and we describe two of them here.

- The umbrella builds each module as a shared library, as set in its
  `CMakeSettings.txt`; a build with static libraries, obtained with
  `-DBUILD_SHARED_LIBS=OFF` (which wins over that file, as any other `-D`
  does) or by changing that setting, needs (since SMS++ 0.9.0) CMake 3.30,
  which links each archive whole. With shared libraries, the library of each module is also a *plugin*
  (since SMS++ 0.9.0), i.e., a program linked only to the core can construct,
  through the factories, any `:Block` and any `:Solver` of the modules that
  are built or installed. In fact, the library that registers a class is
  loaded when the class is first requested. Plugins are the subject of
  [§18.8](18-factories-netcdf.md#sec-18-8), while
  [§18.7](18-factories-netcdf.md#sec-18-7) explains why all the shared
  libraries of a program reach the same factories.
- With CMake 3.28 or later, the option `SMSpp_BUILD_MODULE` builds the C++20
  module of the core, `smspp`, and that of each other module
  (`smspp.mcfblock`, `smspp.ucblock` and so on, as the target
  `SMS++::<module>_module`). A source file can then write `import smspp;`
  in place of the `#include` of the headers, although a file that registers
  a class in a factory still includes `SMSFactory.h`, since a module exports
  no macro.
  Unless it is given, the option is on wherever the generator and the
  compiler build a small module and a unit that imports it, as tried at
  configuration time, and off elsewhere. This is typically the case of Ninja
  with Clang 16 or later and its `clang-scan-deps` (the toolchains `clang`
  and `clang64` of `INSTALL.sh`, since SMS++ 0.9.0), but not of GCC, up to
  version 15 at least. MSVC 19.34 or later passes the check too, hence the
  option is on by default with it since SMS++ 0.9.0 (only with Clang in
  version 0.8.0), but MSVC then stops with an internal error (C1001) on the
  interfaces of the modules of SMS++, so that `INSTALL.ps1` configures with
  `-DSMSpp_BUILD_MODULE=OFF`, and so has to whoever configures with MSVC by
  hand. Where the modules cannot be built, the build goes on with the
  headers. With the modules on, the
  option `SMSpp_TESTS_IMPORT` of the tests (since SMS++ 0.9.0, off by
  default) builds the testers whose sources
  provide for it importing the modules in place of the headers, and the
  suite runs on them as on the others. These are most of the testers,
  but not those of `CSPBlock`, `GeneralizedAssignmentBlock`, `HQPBlock`,
  `MultiKnapsackAssignBlock`, `PlanningBlock` and `SatellitesBlock`,
  whose sources do not provide for it, nor that of `InvestmentBlock`,
  which is built with OpenMP as its library, whereas a module can only be
  imported with the flags it was built with.

The makefiles, instead, build *in source*, i.e., the products of the
build sit next to the sources; each module, starting from the core,
ships its makefiles. This is better suited to the short "edit,
compile, test" loop of one who develops SMS++ components, since the
products are where the sources are. As with CMake, the objects of each
module go by default into a shared library (a DLL on Windows), against
which an executable is linked
([`SMS++/lib/makefile-shared`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-shared),
since SMS++ 0.9.0; in version 0.8.0 the makefiles linked the objects
directly). At run time the executable finds the library by its
run-time path (on Windows, on the `PATH`). With `SMSppSTATIC` set (e.g.,
`make SMSppSTATIC=1`) the objects are linked as they are; the core
library can also be archived by
[`SMS++/lib/makefile-lib`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-lib),
run as `make -f makefile-lib` in `SMS++/lib/`, into `SMS++/lib/libSMS++.a`.
With `SMSppMOD` set (e.g., `make SMSppMOD=1`), `clang++` 16 or
later builds the C++20 modules as well
([`SMS++/lib/makefile-mod`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-mod)),
and, since SMS++ 0.9.0, the library of each module other than the core is
a plugin as with CMake, its table being in `SMS++/obj/`, as are the
classes that wrap an optional external library (e.g., the back-ends of
`MILPSolver`) wherever the objects of their module go in its shared
library (see [§18.8](18-factories-netcdf.md#sec-18-8)), while a program
that calls `SMSppSOload` after `SMSppSOlib` links only the core and the
modules whose classes it names, the others being loaded by the factory.
The loader calls `dlopen()`, which a C library older than glibc 2.34 (e.g.,
that of RHEL 8) keeps in `libdl`: `extlib/makefile-libBoost` adds `-ldl`
to the libraries of Boost wherever the compiler links it (since SMS++
0.9.0), as CMake does with `CMAKE_DL_LIBS`.

The dependencies between modules rest on three include files that the
modules other than the core provide in their root directory. Of these, the
plain `makefile` brings in the headers and the compilation rules of the
module only, assuming that those of the modules it depends on are
already in. The "complete" one, `makefile-c`, brings in also those of
all the modules it depends on (comprising the core, whose
[`makefile-c`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-c)
is in `SMS++/lib/`) and all the external libraries, while the "sub"
one, `makefile-s`, does the same but without the core, which therefore
is not brought in more than once. Therefore, the makefile of an
executable includes one `makefile-c`, that of the module through which
the core comes in, and the other modules (if any) through their
`makefile-s`; that of `MCFClassSolver/test`, for instance, includes
only the `makefile-c` of `MCFClassSolver`, which in turn brings in the
core and `MCFBlock`. Alternatively, it brings in the core
through
[`SMS++/lib/makefile-inc`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-inc),
which also keeps the library of the core up to date, and every other
module through its `makefile-s` (or through its plain `makefile`, when
the modules it depends on are already in), as
`tests/CapacitatedFacilityLocationBlock` does. Either way the headers
and the objects of the core are in the build once, while an executable
can compose any set of modules.

In both build systems, the external dependencies are found
automatically if they are installed in the default locations of the
operating system. Otherwise, one points to them by a
`-D<Lib>_ROOT=<path>` on the command line of CMake or, for both build
systems, by the `*_ROOT` values set in `extlib/makefile-paths`, which
both CMake and the makefiles read. This file is made as a copy of
`extlib/makefile-default-paths-<os>`, and git ignores it, so that the
local settings do not end up in the repository.

## 2.4 First tests {#sec-2-4}

The organization of the tests follows from the independence of
`:Block`s and `:Solver`s. A `:Block` by itself is, in general, hardly
testable, since without a `:Solver` one cannot even `compute()`
anything on it; yet a `:Solver` must not be a prerequisite of a
`:Block`, and hence `tests/` is a separate repository, where the
testers that need a `:Block` and a `:Solver` of different modules live
instead of in either of the two modules.
Among the testers of the running examples, that of
`tests/CapacitatedFacilityLocationBlock` is the one used by recipes
[R3](R3-cfl-three-ways.md#rec-R3) to [R5](R5-cfl-benders.md#rec-R5).

Most modules, however, also carry a tester in their `test/` directory,
and in particular those that come with a `:Solver` and are therefore
self-contained: `MCFClassSolver` (whose `MCFSolver` solves an
`MCFBlock`) and `BinaryKnapsackBlock` (with `DPBinaryKnapsackSolver`),
while the tester of `CapacitatedFacilityLocationBlock` tests its
feasibility checks with no `:Solver` attached. Building and running one
of these is the quickest way to check that the toolchain, the
dependencies and the paths are in order. A good first target is the
tester in `MCFClassSolver/test`, the runnable counterpart of [Recipe
R1](R1-mcf.md#rec-R1). Its build comprises the core, the `MCFBlock`
module and `MCFSolver`, and the tester loads small flow instances and
solves them repeatedly while changing costs, capacities, deficits and
arcs, comparing each result with that of the same `:MCFClass` used
directly.

## 2.5 Troubleshooting {#sec-2-5}

Two failures are common enough to be mentioned here, both covered in
detail elsewhere in this manual or in the guide
[Troubleshooting](../guides/Troubleshooting.md). First, an error at run
time of the form "XXXX not present in YYYY factory", although the
class is in the source tree, means that no library of the program
has registered the class. With static libraries this is usually due to
the linker having discarded a translation unit whose only purpose was
to register a class in a factory, and
[§18.2](18-factories-netcdf.md#sec-18-2) explains the cause and the
remedies. With shared libraries built by CMake (or, for a class that
wraps an optional external library, by the makefiles), instead, it
means that no plugin table names the class: either the module was not
built or installed, or its directory is neither one of those searched
by default nor in the environment variable `SMSpp_PLUGIN_PATH` (cf.
[§18.8](18-factories-netcdf.md#sec-18-8)); when the class is in a module
of SMS++, the line that precedes the error (since SMS++ 0.9.0) names the
module and the external libraries that the class needs, saying which of
them it needs at run time only (e.g., the bundle of MiniZinc of
`FlatZincCSPSolver`, which the module is built without), and says how to
build or install it (with `SMSpp_RESOLVE=on` the core builds it, as
[§2.1](02-installation.md#sec-2-1) says), and an error saying that the class is only in tables
that are not read means that others may write in their directory, which
the command given in the error closes (on Windows, running `INSTALL.ps1`
again closes its root). Second, a dependency that
the build cannot find is usually due to a wrong `*_ROOT` path, to be
corrected as described in [§2.3](02-installation.md#sec-2-3).

For anything else, see the guide
[Troubleshooting](../guides/Troubleshooting.md).
