# 2. Installation and first build {#ch-2}

[Source: [`README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/README.md), [`CMakeLists.txt`](https://gitlab.com/smspp/smspp-project/-/blob/develop/CMakeLists.txt), [`CMakeSettings.txt`](https://gitlab.com/smspp/smspp-project/-/blob/develop/CMakeSettings.txt) and [`INSTALL.sh`](https://gitlab.com/smspp/smspp-project/-/blob/develop/INSTALL.sh) of the umbrella;
[`SMS++/cmake/SMSppModule.cmake`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/SMSppModule.cmake), [`CheckModule.cmake`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/CheckModule.cmake),
[`SMS++/lib/makefile-c`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-c), [`makefile-shared`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-shared), [`makefile-mod`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-mod)]

We are concerned in this chapter with how one obtains SMS++ and builds
it for the first time, and we keep it deliberately short, since the
[SMS++ Wiki](https://gitlab.com/smspp/smspp-project/-/wikis/home) is
the authoritative source of the detailed installation steps. We give
here an orientation, together with the one idea that a newcomer most
needs before consulting the Wiki, i.e., that two build systems coexist,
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
  OSQP, qpmad, HPIPM, quadprog, Clarabel and PermonQP. Each back-end is
  built if its library is found and the CMake option
  `MILPSolver_USE_<X>` (e.g., `MILPSolver_USE_OSQP`) is on, as it is by
  default, while `FASTQPAMILPSolver` (since SMS++ 0.9.0), a
  native branch-and-bound for convex MIQPs, needs no library and is
  always built. With `MILPSolver_GUROBI_RUNTIME` (off by default, since
  SMS++ 0.9.0) `GRBMILPSolver` is built also where Gurobi is not there,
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
  it);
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
- `BundleSolverML`, `LagrangianDualRelaxationSolverML` and the
  branching rule `GQSATBranchRule` of `SATBlock` use Torch; each of them
  is in a separate library (`SMS++::BundleSolverML`,
  `SMS++::LagrangianDualSolverML` and `SMS++::SATBlockML`, respectively),
  built only if Torch is found, and hence a program that does not use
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
  (`-withoutFlatzinc`). Since the process is run by the header-only
  Process library of Boost, `CSPBlock` needs Boost 1.80 or later (with
  vcpkg, the port `boost-process`, which `vcpkg.json` lists);
- `FastDownwardSolver` of `PlanningBlock` (since SMS++ 0.9.0) runs the
  planner [Fast Downward](https://www.fast-downward.org) (or one built
  on it, such as Scorpion) as a separate process, which is needed only
  at run time, and which the installation scripts below build from its
  release unless they are given `--without-fastdownward`
  (`-withoutFastdownward`); `PlanningBlock/tools/install_fast_downward.sh`
  builds it, and Scorpion with `--with-scorpion`, under a chosen prefix;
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
  local copy is given, and links neither.

For a first installation, the project provides two scripts that fetch
and install the dependencies in default locations, and then build and
install SMS++:
[`INSTALL.sh`](https://gitlab.com/smspp/smspp-project/-/blob/develop/INSTALL.sh)
on Debian, Ubuntu and their derivatives, on macOS and in a shell of MSYS2,
and `INSTALL.ps1` on Windows. The two scripts have the same options, one
to one (since SMS++ 0.9.0), in the GNU form in the first and in the PowerShell form in the
second: the toolchain (`--toolchain`, `-toolchain`), the method
(`--method=build`, the default, which builds the dependencies and SMS++,
or `--method=package`, which installs the binary package of the channel of
the toolchain and builds nothing), the root of the installation
(`--install-root`, `-installRoot`), the parallel jobs of the builds
(`--jobs`, `-jobs`), and one `--without-<dependency>` (`-without<Dependency>`)
for each dependency that can be skipped (`--without-cplex`,
`--without-gurobi`, `--without-highs`, `--without-stopt`,
`--without-ablemon`, `--without-flatzinc`, `--without-fastdownward` and so
on, and `--without-smspp` for the dependencies alone). Both refuse an
argument that is none of their options, and an option that has no meaning
for the toolchain or the method chosen (e.g., `--latest-build-tools` in
`INSTALL.sh`, a `--without-<dependency>` with `--method=package`), print
the options with `--help` (`-help`), and with `--dry-run` (`-dryRun`)
print what they would install and how they would configure SMS++,
installing nothing. A toolchain is the compilers, the generator of CMake
and the package manager of the libraries, and only the programs and the
libraries of the one chosen are installed:

| toolchain | system | compilers | libraries | `--method=package` |
|---|---|---|---|---|
| `gcc` | Debian, Ubuntu | `gcc`, `g++` | apt | the PPA (Ubuntu) |
| `clang` | Debian, Ubuntu | `clang`, `clang++`, by Ninja | apt | the PPA (Ubuntu) |
| `appleclang` | macOS | the Clang of Xcode | Homebrew | the tap of Homebrew |
| `msvc` | Windows | MSVC of Visual Studio | vcpkg, Chocolatey | none |
| `ucrt64` | Windows (MSYS2) | the GCC of UCRT64, by Ninja | pacman | none |
| `clang64` | Windows (MSYS2) | the Clang of CLANG64, by Ninja | pacman | none |

(the first of a system is its default, and on a terminal, with no
`--toolchain`, the scripts offer those of the system in a menu).
What changes from a toolchain to another is a record of `toolchains.tsv`,
and how each manager gives each dependency (its packages, the installer of
the module that installs it, or none) is a record of `packages.tsv`, which
also names the modules that are turned off when the dependency is not
installed (e.g., `SDDPBlock` without StOpt), both in the umbrella. On
Windows, the open-source dependencies that vcpkg builds are the features
of `vcpkg.json`, one per dependency, all on by default, and a
`-without<Dependency>` turns its feature off; HiGHS among them is built
with its HiPO interior point solver (and hence with OpenBLAS), as the
installer of `MILPSolver` does on Linux and macOS. The compiler of `msvc`
is that of Visual Studio 2022 or later, or of its Build Tools, with the
C++ tools: `INSTALL.ps1` uses the installation it finds (the latest, if
there are more) and, when there is none, installs (since SMS++ 0.9.0)
the Build Tools of the latest Visual Studio from the bootstrapper of its
Stable channel, which always installs the latest release; with
`-latestBuildTools` it installs them, or brings them up to date, and
builds with them even when another Visual Studio is there. SMS++ is then
configured by the generator of CMake for that Visual Studio, whatever
its version, and vcpkg builds its ports with the same one.
With `ucrt64` and `clang64` (since SMS++ 0.9.0), `INSTALL.ps1` installs
MSYS2 in `C:\msys64` where it is not there, brings its packages up to
date, and hands over to `INSTALL.sh`, which it runs in a shell of the
environment of the toolchain with the same options (and which also runs by
itself in such a shell); nothing of Visual Studio, Chocolatey, vcpkg or
MS-MPI is installed. The compilers, Boost, Eigen, netCDF-C++ and HiGHS are
packages of MSYS2, the open-source QP solvers, Clarabel, abLEMON and RECORD
are built by the installers of their modules under `/opt` of MSYS2 by
default, Gurobi, MOSEK, SCIP and the MiniZinc bundle are their builds of
Windows, which the installers in PowerShell of their modules install, and
`extlib/makefile-default-paths-mingw` gives their places to CMake and to
the makefiles. CPLEX, Torch (whose library is built by MSVC), PIPS-IPM++,
HPIPM, PERMON, StOpt (hence `SDDPBlock`), Fast Downward, CaDiCaL, MiniSat,
LIBSVM and LIBLINEAR are not installed there. The sources are to be
checked out with the ends of line of Unix (as the git of MSYS2 does, or
the one of Windows with `core.autocrlf` at `false`), since the streams of
MinGW in text mode miscount the positions in the files of configuration
with those of Windows.
When run again, the scripts install anew a dependency whose installed
version differs from the one they require, and leave the others as they
are. No version is written in a script (since SMS++ 0.9.0): what the
scripts and the installers of the modules download, its repository, its
files and how its version is found are the records of `deps.tsv`, and
each dependency is taken at its latest release at run time, within the
cap of its record where a newer major version would break SMS++ (an API,
or a license that holds for one major version), at the fallback of its
record when the latest cannot be read, and at the commit of its record
when it has no release (RECORD, Scorpion); `--version` (`-Version`) of an
installer asks for another one. The minimum versions that SMS++ needs
are those given below for each dependency (e.g., Gurobi 11.0.0). On
Windows, the ports of vcpkg are those of the latest vcpkg, whose commit
`INSTALL.ps1` writes as the builtin-baseline of `vcpkg.json`
(`-vcpkgBaseline` names another one). A weekly job of the CI proposes
the new fallbacks, the new caps and the new baseline, each by a merge
request that the CI tries, so that no version is edited by hand (a
source that is pinned also in a submodule, as a port of the vcpkg
registry, is listed there with the command that moves it).

A dependency that only one module needs may be installed (since SMS++
0.9.0) by an installer in the `tools/` of that module
(`install_<what>.sh` and `install_<what>.ps1`), which the two scripts
call. This is the case of the MiniZinc bundle of `CSPBlock`, of Fast
Downward of `PlanningBlock`, and of the back-ends of `MILPSolver` other
than CPLEX, one per call of its `install_milp_backends.sh` (on Windows,
Gurobi, SCIP, MOSEK and Clarabel, which vcpkg does not provide, by its
`install_milp_backends.ps1`). It is also the case of CaDiCaL and MiniSat
of `SATBlock` (`install_sat_solvers.sh`), of RECORD of
`BinaryKnapsackBlock` (`install_record.sh`), of StOpt of `SDDPBlock`
(`install_stopt.sh`) and of abLEMON of `MCFLemonSolver`
(`install_ablemon.sh`), which on Windows come from vcpkg or are not
installed. The scripts take each installer from the submodule, at the
commit that the umbrella pins, or, with no checkout, from the `develop`
of the repository of the module. Every installer takes the same
arguments (`--prefix`, `--version`, `--jobs`, `--system`, `--env-file`,
`--backend`, which chooses one of the back-ends of `MILPSolver` or
of `SATBlock`, and `--toolchain`, whose compilers build the dependency
and whose package manager installs the packages that it needs, as
`packages.tsv` says), installs the version of `deps.tsv` said above,
unless
`--version` asks for another one, keeps the version it has
installed, and sets the old installation aside until the new one is in
place. Installing the
licenses of Gurobi and of MOSEK is left to the user, to whom the
installer of `MILPSolver` prints where they go. Both the exact invocations and the
full table of the options are in the [installation
guide](https://gitlab.com/smspp/smspp-project/-/wikis/Installing-SMS++#one-shot-install-scripts)
of the Wiki, whose [requirements
section](https://gitlab.com/smspp/smspp-project/-/wikis/Installing-SMS++#requirements)
has the details of each dependency.

SMS++ is also distributed in binary form: as Ubuntu packages from the
PPA `ppa:smspp-project/smspp` (one package per module and per tool,
plus the metapackage `smspp-project`), on conda-forge
(`smspp-project`), in the Homebrew tap `SMSpp-Project/smspp`, and as a
vcpkg port (with one feature per module) in the [SMS++ vcpkg
registry](https://gitlab.com/smspp/vcpkg-registry). For Conan, Spack,
Nix, the AUR, MSYS2 and xmake, the recipes are in the `packaging/`
directory of the umbrella. The PPA, Homebrew and vcpkg packages carry the
HiGHS, DAQP and qpOASES back-ends of `MILPSolver` (vcpkg also ProxQP, PIQP,
OSQP and qpmad), and the conda-forge one HiGHS, qpOASES, ProxQP and OSQP
(DAQP is not yet a conda-forge package). Each of the other channels
carries those that it has, i.e., HiGHS always, SCIP in Nix, in the AUR and as
an option in Conan, qpOASES in Conan, Nix and xmake, and ProxQP and OSQP
in Nix (cf. the
[`packaging/README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packaging/README.md)).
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
described in the [customization
page](https://gitlab.com/smspp/smspp-project/-/wikis/Customize-the-Configuration)
of the Wiki, and we describe two of them here.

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
  Unless it is given, the option is on wherever the generator and the compiler
  build a small module and a unit that imports it, as tried at configuration
  time, and off elsewhere. This is typically the case of Ninja with Clang 16
  or later and its `clang-scan-deps` (the toolchains `clang` and `clang64`
  of `INSTALL.sh`, since SMS++ 0.9.0), but not of GCC, up to version 15 at
  least. MSVC
  19.34 or later passes the check too, hence the option is on by default
  with it since
  SMS++ 0.9.0 (only with Clang in version 0.8.0), but MSVC then stops with
  an internal error (C1001) on the interfaces of the modules of SMS++, so
  that `INSTALL.ps1` configures with `-DSMSpp_BUILD_MODULE=OFF`, and so has
  to whoever configures with MSVC by hand. Where the modules cannot be
  built, the build goes on with the headers. With the modules on, the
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
detail elsewhere in this manual or in the Wiki. First, an error at run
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
[§18.8](18-factories-netcdf.md#sec-18-8)). Second, a dependency that
the build cannot find is usually due to a wrong `*_ROOT` path, to be
corrected as described in [§2.3](02-installation.md#sec-2-3).

For anything else, see the
[SMS++ Wiki](https://gitlab.com/smspp/smspp-project/-/wikis/home).
