SMS++ can be installed from its source tree, by the two installation
scripts of the umbrella, or from the packages of eleven channels; each has a
section of this page, and the table below says what each gives. If you are
new to SMS++ and want everything in the default locations, the
[installation scripts](#installsh) are the quickest way to build it; if you
only want to *use* it, a package is quicker still. The dependencies one by
one, for a build by hand, are in
[Building the dependencies](Building-the-dependencies.md).

| Channel | Platforms | What it gives |
|---------|-----------|---------------|
| [CMake](#from-the-source-tree-with-cmake) | Linux, macOS, Windows | the modules you choose, built from a clone of the umbrella or from a release tarball |
| [makefiles](#from-the-source-tree-with-the-makefiles) | Linux, macOS, MSYS2 | the same, built in the source tree, for developing a module |
| [`INSTALL.sh`](#installsh) | Debian, Ubuntu and their derivatives, macOS | the dependencies and SMS++, built and installed in one run |
| [`INSTALL.ps1`](#installps1) | Windows | the same, with MSVC and vcpkg |
| [the PPA](#the-ppa) | Ubuntu | one package per module and per tool |
| [conda-forge](#conda-forge) | Linux, macOS, Windows | the libraries and the command-line tools |
| [Homebrew](#homebrew) | macOS, Linux | the whole framework in one keg |
| [vcpkg](#vcpkg) | Linux, macOS, Windows | the libraries as a port, one feature per module |
| [Conan](#conan) | Linux, macOS, Windows | a recipe, one option per module |
| [Spack](#spack) | Linux, macOS | a package, one variant per module |
| [Nix](#nix) | Linux, macOS | a flake, with a list of modules |
| [the AUR](#the-aur) | Arch Linux | one package per module and per tool |
| [MSYS2](#msys2) | Windows | a package, and the packages of the dependencies to build on |
| [xmake](#xmake) | Linux, macOS, Windows | a package, one config per module |

The packages of the PPA, conda-forge, Homebrew and vcpkg are published; the
other six channels have their recipes in
[`packaging/`](https://gitlab.com/smspp/smspp-project/-/tree/develop/packaging)
and build the source tarball of a release [see
[What the packages carry](#what-the-packages-carry)].


## From the source tree with CMake

Install first the tools and the dependencies of the modules you need [see
[Building the dependencies](Building-the-dependencies.md)], or let
[`INSTALL.sh`](#installsh) and [`INSTALL.ps1`](#installps1) install them.
Then either use the **umbrella**, which fetches several modules at once, or
build the modules **individually**.

### Using the umbrella

1. Clone the umbrella and (optionally) its submodules:

   ```sh
   # everything in one go
   git clone -b develop --recurse-submodules https://gitlab.com/smspp/smspp-project.git
   cd smspp-project
   git submodule sync --recursive
   git submodule update --init --recursive

   # or pick the modules you need
   git clone -b develop https://gitlab.com/smspp/smspp-project.git
   cd smspp-project
   git submodule update --init SMS++ UCBlock tools   # etc.
   ```

   If the umbrella is already on disk, refresh it with:

   ```sh
   git pull --recurse-submodules
   git submodule sync --recursive
   git submodule update --init --recursive
   ```

   > **Note:** SMS++ is developed rapidly, the `develop` branch is the
   > canonical entry point. The `master` branch lags significantly behind.
   > `git submodule sync --recursive` is recommended after every pull
   > because submodule URLs may have moved.

2. *Optional:* edit the top-level `CMakeLists.txt` and comment out
   modules you don't need (e.g. `BUILD_SDDPBlock`, `BUILD_BundleSolver`,
   ...).

3. Configure with CMake:

   ```sh
   # Linux / macOS
   cmake -S . -B build -DCMAKE_INSTALL_PREFIX="$SMSPP_ROOT" -Wno-dev

   # Windows (manifest-mode vcpkg)
   # with the generator of your Visual Studio, e.g., "Visual Studio 18
   # 2026" ("Visual Studio 17 2022" for Visual Studio 2022; cmake --help
   # lists them)
   cmake -S . -B build -G "Visual Studio 18 2026" `
         -DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake `
         -DCMAKE_INSTALL_PREFIX=C:\smspp-project -Wno-dev
   ```

   `$SMSPP_ROOT` is the directory you want SMS++ installed to
   (e.g. `/opt/smspp-project` on Linux, `/Library/smspp-project` or
   `$HOME/smspp-project` on macOS). `-Wno-dev` silences CMake warnings
   that are meant for project developers, not users.

4. If you want to enable/disable individual `BUILD_*` flags interactively,
   run `ccmake` (Linux/macOS) or `cmake-gui` (Windows) on the build dir:

   ```sh
   cd build
   ccmake ..        # Linux/macOS
   cmake-gui .      # Windows
   ```

   `INSTALL.sh`/`INSTALL.ps1` do this automatically if a TTY is attached
   and `cmake-gui` is available.

5. Build and install:

   ```sh
   # Linux / macOS
   cmake --build build -j$(nproc)
   sudo cmake --install build         # optional

   # Windows
   cmake --build build --config Release -j $env:NUMBER_OF_PROCESSORS
   cmake --install build --config Release
   ```

Alternatively, the modules can be built by their makefiles, as described in
[From the source tree with the makefiles](#from-the-source-tree-with-the-makefiles).

### Build inside a CMake project

A CMake project can also build SMS++ along with itself, out of the tarball of
a release (which carries every submodule), by FetchContent or by
[CPM.cmake](https://github.com/cpm-cmake/CPM.cmake); the modules are then
targets of the project, e.g., `SMS++::UCBlock`, and `BUILD_<module>` turns off
those that are not wanted or whose dependencies are not installed (here
SDDPBlock and InvestmentBlock, which need StOpt, and MCFLemonSolver, which
needs abLEMON):

```cmake
set(SMSPP_VERSION 0.7.1)
string(CONCAT SMSPP_URL
    "https://gitlab.com/api/v4/projects/smspp%2Fsmspp-project/packages/"
    "generic/smspp-project/${SMSPP_VERSION}/"
    "smspp-project-${SMSPP_VERSION}.tar.gz")

include(FetchContent)
set(BUILD_TESTING OFF CACHE BOOL "")
set(BUILD_tests OFF CACHE BOOL "")
set(BUILD_tools OFF CACHE BOOL "")
set(BUILD_SDDPBlock OFF CACHE BOOL "")
set(BUILD_InvestmentBlock OFF CACHE BOOL "")
set(BUILD_MCFLemonSolver OFF CACHE BOOL "")
FetchContent_Declare(smspp URL ${SMSPP_URL})
FetchContent_MakeAvailable(smspp)

add_executable(app app.cpp)
target_link_libraries(app PRIVATE SMS++::UCBlock SMS++::MILPSolver)
```

or, with CPM.cmake,

```cmake
CPMAddPackage(
    NAME smspp
    URL ${SMSPP_URL}
    OPTIONS "BUILD_TESTING OFF" "BUILD_tests OFF" "BUILD_tools OFF"
            "BUILD_SDDPBlock OFF" "BUILD_InvestmentBlock OFF"
            "BUILD_MCFLemonSolver OFF")
```

`URL_HASH SHA256=<hash>` pins the tarball, whose SHA-256 is the one of the
release. The core fetches FastFlow at configure time, hence the build needs
the network unless `FETCHCONTENT_SOURCE_DIR_FASTFLOW` points to a copy;
PBeFS and ADS, which BranchAndXSolver and PlanningBlock would fetch in the
same way, come in the `third-party/` directory of the tarball, which the
build uses in their place.

### Build modules individually

Repeat the following for each module (example: the [SMS++ core library]):

```sh
git clone -b develop https://gitlab.com/smspp/smspp.git
cd smspp
cmake -S . -B build
cmake --build build -j$(nproc)
sudo cmake --install build           # required for other modules to find it
```

For a module other than the core, `cmake --build build --target
<module>_all` builds what `cmake --install build` installs, i.e., its library,
its plugins, its tools and its C++20 module units, and not its tests (since
SMS++ 0.9.0); in a build tree of the umbrella the same target, followed by
`cmake --install build/<module>`, installs that module alone.

> **Note:** the install step is required so other modules can locate the
> library through `find_package`. The alternative is CMake's
> [User Package Registry](https://cmake.org/cmake/help/latest/manual/cmake-packages.7.html#user-package-registry).

> **Parallel jobs:** the snippets above use `-j$(nproc)`, which only works
> on Linux. `INSTALL.sh` autodetects the number of jobs across platforms:
> ```sh
> if command -v nproc >/dev/null 2>&1; then       # Linux
>   MAX_JOBS=$(nproc)
> elif [ "$(uname)" = "Darwin" ]; then            # macOS
>   MAX_JOBS=$(sysctl -n hw.ncpu)
> else
>   MAX_JOBS=1
> fi
> cmake --build build -j "$MAX_JOBS"
> ```
> On Windows, `$env:NUMBER_OF_PROCESSORS` plays the same role. Both
> `INSTALL.sh` and `INSTALL.ps1` also bound the jobs by the free memory, 1.5
> GB each, which the heaviest sources may take per compiler process.

## From the source tree with the makefiles

The makefiles take the dependencies from the same places as CMake. If you
installed them in places other than the default ones, override those in
`extlib/makefile-paths` (this file is `.gitignore`-d), and the same for
`MCFClassSolver/MCFClass/extlib/makefile-paths`; `INSTALL.sh` writes them
when `--install-root` is not the default one. Example:

```make
CPLEX_ROOT     = /opt/ibm/ILOG/CPLEX_Studio
GUROBI_ROOT    = /opt/gurobi
SCIP_ROOT      = /opt/scip
HiGHS_ROOT     = /opt/HiGHS
PIPSIPMPP_ROOT = /opt/pips-ipmpp
StOpt_ROOT     = /opt/StOpt
Torch_ROOT     = /opt/torch
CADICAL_ROOT   = /usr
MINISAT_ROOT   = /opt/minisat
```

All the modules, starting with the core, also come with hand-written
makefiles. These compile in the source tree, rather than in a build directory
as CMake does, and are therefore perhaps better suited to developing and
testing new code, whereby CMake is better suited to compile-and-forget
installations. The makefiles find the external libraries through the same
`*_ROOT` values as CMake, i.e., those of `extlib/makefile-default-paths-*` for
the OS at hand, which `extlib/makefile-paths` (if present) overrides [see
[Location of external libraries](../guides/Customize-the-Configuration.md#location-of-external-libraries)].

The core has a makefile for building its library in `SMS++/lib/makefile-lib`,
which builds the archive `lib/libSMS++.a`, and `SMS++/lib/makefile-inc`, which
an external makefile includes so as to keep the library up to date (useful
when the core is being developed). Each module has a "main makefile",
`makefile-c`, which includes all the libraries it needs, the core among them,
and `makefile-s`, which includes all but the core (for the common case in
which the module is used together with others that already include it); an
executable using the module includes one of the two, and the makefiles of the
testers (e.g., those in `MILPSolver/test` and in `tests/UCBlock`) show how. The makefiles "listen"
to the macros `CC` and `SW`, the C++ compiler and its main options, which the
main makefile sets for the whole compilation. A few testers need further
settings (see, for instance, the comments about `--force_link` in the
makefile of `tests/SMS++/BoxSolver`).

By default the makefiles put the objects of each module in a shared library
of its own, as CMake does: `obj/libSMS++.so` for the core (`.dylib` on macOS,
`.dll` on Windows) and `<module>/obj/lib<module>.so` for the others, each
linked against those of the modules it depends on. An executable linked by
the `*OBJ` and the `*LIB` of the makefiles finds them at run time by their
`-rpath`, and on Windows, which has none, if their directories are on the
`PATH`. A `LD_LIBRARY_PATH` (`DYLD_LIBRARY_PATH` on macOS) that holds the
libraries of an installed SMS++ is searched before the `-rpath`, and the
executable then loads those in place of its own. With

```sh
make SMSppSTATIC=1
```

the objects are linked as they are, as a static build of CMake does; the
kind of build is recorded in `SMS++/obj`, and switching from one to the other
compiles the objects again (those of a shared library are compiled by
`-fPIC`, but on Windows) [see `SMS++/lib/makefile-shared`]. An executable
keeps the library of a module also if it makes its classes by their name
only, i.e., by the factory.

The makefiles are used with g++ or clang++ (`CC=clang++`) on Linux, with the
clang++ of Xcode (`CC=clang++`) on macOS, on the dependencies that
`INSTALL.sh` installs (Homebrew and MacPorts), and with the g++ of the UCRT64
and the clang++ of the CLANG64 environment of MSYS2 on its packages, each
`*_ROOT` of `extlib/makefile-paths` being the prefix of the environment as a
path of Windows (`cygpath -m "$MINGW_PREFIX"`).

With MSVC the modules are built by CMake alone.

The two build systems take the same choices, each in its own form, and
`INSTALL.sh` (`INSTALL.ps1`) makes some of them for CMake and prints the
command of the makefiles at the end:

| Choice | CMake | makefiles | `INSTALL.sh` / `INSTALL.ps1` |
|--------|-------|-----------|------------------------------|
| optimization | `CMAKE_BUILD_TYPE` (`Release`, `Debug`, `RelWithDebInfo`) | the targets `release`, `debug` and `debug_asan` of the testers, `SW` | `Release` |
| shared or static | `BUILD_SHARED_LIBS` (`ON`) | shared by default, `SMSppSTATIC=1` | shared |
| parallel jobs | `cmake --build -j <n>` | `make -j<n>` (`ci/makefiles` takes `MAX_JOBS`) | `--jobs` (`-jobs`), else the processors bounded by the memory, 1.5 GB a job; the command of the makefiles that it prints has it |
| compilers | the toolchain, `CMAKE_CXX_COMPILER` | `CC` | `--toolchain` (`-toolchain`) |
| C++20 modules | on where the toolchain has them (`SMSpp_BUILD_MODULE`) | `SMSppMOD=1` | by the `modules` column of `toolchains.tsv` |
| the modules | `BUILD_<Module>` | the makefile of each directory | the modules whose dependencies are installed |
| external libraries | `*_ROOT`, from `extlib/makefile-paths` and the defaults | `*_ROOT` of `extlib/makefile-paths` and the defaults | `--install-root`, `--without-<dependency>`; it writes `extlib/makefile-paths` |
| tests, tools, experiments | `BUILD_tests`, `BUILD_tools`, `BUILD_experiments` | the makefiles of their directories | `--with-experiments` |
| plugins | a library per module, a plugin per optional back-end | the same, by `SMSppSOplugin` [see `SMS++/lib/makefile-shared`] | as CMake |
| installation | `cmake --install`, `CMAKE_INSTALL_PREFIX` | none: they build in the source tree | `<root>/smspp-project` |

## INSTALL.sh

On Linux, `INSTALL.sh` supports Debian, Ubuntu and their derivatives (Linux
Mint, Pop!_OS, ...), which it recognizes by the `ID_LIKE` of
`/etc/os-release`; on other distributions it stops before installing anything.
`INSTALL.ps1` does the same on Windows [see [INSTALL.ps1](#installps1)]. The two scripts have the same
options, one to one, in the GNU form (`--without-scip`) in the first and in
the PowerShell form (`-withoutSCIP`) in the second, and both are made of the
same sections in the same order.

### Toolchains and methods

A *toolchain* is the compilers, the generator of CMake and the package
manager of the libraries, and the scripts install only the programs and the
libraries of the one chosen:

| Toolchain | System | Compilers | Libraries | `--method=package` |
|-----------|--------|-----------|-----------|--------------------|
| `gcc` | Debian, Ubuntu | `gcc`, `g++` | apt | the PPA of the project (Ubuntu) |
| `clang` | Debian, Ubuntu | `clang`, `clang++` on the libstdc++ of GCC, by Ninja | apt | the PPA of the project (Ubuntu) |
| `appleclang` | macOS | the Clang of Xcode | Homebrew | the tap of the project |
| `msvc` | Windows | MSVC of Visual Studio 2022 or later | vcpkg, Chocolatey | none |
| `clang-cl` | Windows | the Clang of that Visual Studio (`-T ClangCL`), which `INSTALL.ps1` adds to it | vcpkg, Chocolatey | none |
| `ucrt64` | Windows, MSYS2 | the GCC of UCRT64, by Ninja | pacman of MSYS2 | none |
| `clang64` | Windows, MSYS2 | the Clang of CLANG64 (libc++), by Ninja | pacman of MSYS2 | none |
| `wsl` | Windows, WSL | those of Linux, in WSL: `INSTALL.ps1` prints the command to run there | apt | the PPA of the project (Ubuntu) |

The toolchain is the one of `--toolchain=<toolchain>` (`-toolchain
<toolchain>`), else the one of `SMSPP_TOOLCHAIN` in the environment, else,
on a terminal and out of a CI, the one chosen from a menu of those of the
system, else the first of them. Each toolchain is a record of
[`toolchains.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/toolchains.tsv),
and how each package manager gives each dependency (its packages, the
installer of the module that installs it, or none, and then the modules that
are turned off) is a record of
[`packages.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packages.tsv),
which both scripts read. With `clang`, SMS++ and the dependencies that the
installers of the modules build are built by Ninja, and the C++20 modules of
SMS++ are built wherever the check of the core
(`SMS++/cmake/CheckModule.cmake`) says they can be, i.e., with Clang 16 or later
and its `clang-scan-deps`, which the toolchain installs (package
`clang-tools`) with the OpenMP of LLVM (`libomp-dev`).

`--method=build` (the default) builds the dependencies and SMS++, as the rest
of this page says; `--method=package` installs the binary package of SMS++
of the channel of the toolchain [see
[the PPA](#the-ppa) and [Homebrew](#homebrew), whose taps it trusts as
that section says] and builds nothing. `--dry-run` (`-dryRun`) prints what a run would install
and how it would configure SMS++, installing nothing, and `--help` (`-help`)
prints the options. An argument that is none of the options stops the
scripts, as does an option that has no meaning for the toolchain or for the
method (e.g., `--latest-build-tools` with `INSTALL.sh`, or a
`--without-<dependency>` with `--method=package`).

### Inside an existing clone

On Linux

<!-- check: install-sh-linux -->
```sh
sudo bash INSTALL.sh
```

and on macOS

<!-- check: install-sh-macos -->
```sh
bash INSTALL.sh
```

### Without cloning the repository

```sh
# Linux (curl)
curl -s https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | sudo bash -s -- --install-root=<your-custom-path>

# Linux (wget)
wget -qO- https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | sudo bash -s -- --install-root=<your-custom-path>

# macOS (curl, no sudo)
curl -s https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | bash -s -- --install-root=<your-custom-path>

# macOS (wget, no sudo)
wget -qO- https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | bash -s -- --install-root=<your-custom-path>
```

If `<your-custom-path>` is not specified, the default installation root is
`/opt` on Linux, `/Library` on macOS, and `C:\` on Windows. Both the Linux
and macOS scripts fall back to `$HOME` when sudo is **not** available (on
macOS also when the standard output is not a TTY, or the environment variable
`CI` is set, e.g. when running in CI runners): in those cases an interactive
sudo prompt would block, so the script picks a user-writable location instead.
On Linux `/opt` is taken only when the script runs as root (by `sudo bash
INSTALL.sh`), as the builds write there as the user that runs them: run as a
user who may use sudo, it installs the packages of the system by sudo and the
rest under `$HOME`. On macOS the script runs as the user, and makes by sudo
only the directories under `/Library` that need root, giving
`/Library/smspp-project` to the user, who clones and builds SMS++ there
without sudo.
On Linux each dependency already present under `/opt` is still reused in
place, and only the missing ones are installed under `$HOME`. Passing an
explicit `--install-root=<path>` installs everything there directly, without
probing the default location.

### Choosing the modules

Since SMS++ 0.9.0 the two scripts install nothing themselves: each
dependency is installed by an installer of the module that uses it, i.e.,
`<Module>/tools/install_<what>.sh` (`.ps1` on Windows), which the record of
the dependency in
[`packages.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packages.tsv)
names for the manager of the toolchain (e.g., `@MILPSolver/milp_backends:scip`),
the dependencies of the core (Boost, Eigen, netCDF-C++4, OpenMP) by
`SMS++/tools/install_core_deps.sh`, which runs first. The scripts only
choose the toolchain, the method and the root, and call the installers in
the order of the records, then build SMS++. Which installers run follows
the modules of the build: those of `--modules=<Module>,...`
(`-modules <Module>,...`), else those that the `CMakeCache.txt` of the
`build` directory of the clone turns on (as one chooses them by `ccmake`
or `cmake-gui`), else all of them; each with the modules that it needs, as
`SMSPP_MODULE_DEPENDENCIES` of the `CMakeLists.txt` of the umbrella says.
A dependency is installed when one of the modules of its column `users` in
`packages.tsv` is among them, and with `--modules` SMS++ is configured with
those modules on and the others off. For example,

```sh
sudo bash INSTALL.sh --modules=SDDPBlock,MCFLemonSolver
```

builds `SDDPBlock` and `MCFLemonSolver` with `StochasticBlock` and
`MCFBlock`, which they need, and installs the dependencies of the core,
StOpt and abLEMON only. A new module that needs a library adds its
installer to its `tools/` and the record of the library to `packages.tsv`,
and the scripts call it without any change.

### Modules on demand

A module need not be chosen before it is needed (since SMS++ 0.9.0). A
program that asks for a class of a module that is not there writes one line
before the error, with the module and the command that gets it: in the
build tree of the umbrella, `cmake -DBUILD_<module>=ON` and the build of
its target; in the installation of `INSTALL.sh`, the same followed by
`cmake --install`, or the script run again without the `--without-<name>`
that left out its library; with a package, the package of the module. With
the environment variable `SMSpp_RESOLVE=on`, in the build tree and in the
installation of `INSTALL.sh`, the core runs these commands itself and then
constructs the class. In the build tree it also installs the libraries that
the class needs, by the installers of the modules at the fallback version
of `deps.tsv`, in `~/.local/share/smspp/externals`, except those whose
record of `packages.tsv` has `yes` in its column `license` (CPLEX, Gurobi
and MOSEK); its log is `~/.local/state/smspp/smspp-resolve.log`. It builds
on Linux and macOS only, never in a package nor under MPI, and only where
the tree, its sources and the directories above them belong to the user or
to root and no untrusted group may write in them [see
[section 18.8](../chapters/18-factories-netcdf.md#sec-18-8) of the User
Manual].

### Skipping individual dependencies

To exclude one or more dependencies, append the matching flags from the
table below. A dependency that the manager of the toolchain does not have
(e.g., PIPS-IPM++, HPIPM, PERMON, PDHCG, CaDiCaL and RECORD with `msvc`) is
not installed, and its switch is implied; one that a module needs turns that
module off (StOpt `SDDPBlock`, abLEMON `MCFLemonSolver`).

| Unix               | Windows           | Description                              |
|--------------------|-------------------|------------------------------------------|
| `--toolchain=<t>`  | `-toolchain <t>`  | the toolchain [see above]                |
| `--method=build\|package` | `-method build\|package` | build, or install the package of SMS++ |
| `--install-root=<d>` | `-installRoot <d>` | the root of the installation          |
| `--jobs=<n>`       | `-jobs <n>`       | the parallel jobs of the builds (`MAX_JOBS` by default) |
| `--modules=<M>,...\|all` | `-modules <M>,...\|all` | the modules whose dependencies to install, with those they need (since SMS++ 0.9.0) [see above] |
| `--cplex-installer=<f>` | `-cplexInstaller <f>` | the installer of CPLEX      |
| `--without-cplex`  | `-withoutCplex`   | skip CPLEX installation                  |
| `--without-torch`  | `-withoutTorch`   | skip Torch installation                  |
| `--without-gurobi` | `-withoutGurobi`  | skip Gurobi installation                 |
| `--without-mosek`  | `-withoutMosek`   | skip MOSEK installation                  |
| `--without-scip`   | `-withoutSCIP`    | skip SCIP installation                   |
| `--without-highs`  | `-withoutHighs`   | skip HiGHS installation                  |
| `--without-daqp`   | `-withoutDaqp`    | skip DAQP installation                   |
| `--without-qpoases` | `-withoutQpoases` | skip qpOASES installation               |
| `--without-proxsuite` | `-withoutProxsuite` | skip ProxSuite installation         |
| `--without-piqp`   | `-withoutPiqp`    | skip PIQP installation                   |
| `--without-osqp`   | `-withoutOsqp`    | skip OSQP installation                   |
| `--without-qpmad`  | `-withoutQpmad`   | skip qpmad installation                  |
| `--without-hpipm`  | `-withoutHpipm`   | skip HPIPM (and BLASFEO) installation    |
| `--with-permon`    | `-withPermon`     | install PERMON (and PETSc, large)        |
| `--without-quadprog` | `-withoutQuadprog` | skip quadprog (GPL) installation      |
| `--without-clarabel` | `-withoutClarabel` | skip Clarabel installation (needs cargo) |
| `--without-pdhcg`  | `-withoutPdhcg`   | skip PDHCG installation (since SMS++ 0.9.0) |
| `--without-pips`   | `-withoutPips`    | skip PIPS-IPM++ installation             |
| `--without-cadical` | `-withoutCadical` | skip CaDiCaL installation               |
| `--without-minisat` | `-withoutMinisat` | skip MiniSat installation               |
| `--without-record` | `-withoutRecord`  | skip RECORD installation                 |
| `--without-stopt`  | `-withoutStopt`   | skip StOpt installation                  |
| `--without-ablemon` | `-withoutAblemon` | skip abLEMON installation (`--without-lemon`, `-withoutLemon` too) |
| `--without-libsvm` | `-withoutLibsvm`  | skip LIBSVM installation                 |
| `--without-liblinear` | `-withoutLiblinear` | skip LIBLINEAR installation         |
| `--without-flatzinc` | `-withoutFlatzinc` | skip the MiniZinc bundle (FlatZincCSPSolver) |
| `--without-fastdownward` | `-withoutFastdownward` | skip Fast Downward (FastDownwardSolver) |
| `--without-smspp`  | `-withoutSMSpp`   | skip SMS++ build and installation        |
| `--with-experiments` | `-withExperiments` | also fetch and build the private `experiments` submodule |
| `--dry-run`        | `-dryRun`         | print the plan of the run, install nothing |
| `--help`           | `-help`           | print the options                        |
| *(refused)*        | `-vcpkgBaseline <commit>` | take the ports of vcpkg at that commit, not at the latest |
| *(refused)*        | `-latestBuildTools` | install (or update) the Build Tools of the latest Visual Studio and build with them |
| *(refused)*        | `-withoutDefenderExclusions` | do not exclude the build directories from Windows Defender |

Which version a script installs is never written in it: the repositories,
the files and the versions of what the scripts download are the records of
[`deps.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/deps.tsv),
and each is taken at its latest release at run time, within the *cap* of its
record where a newer major version would break SMS++ (an API, or a license
that holds for one major version, as for Gurobi and MOSEK), at the fallback
of its record when the latest cannot be read, and at the commit of its
record when it has no release (RECORD, Scorpion); `--version` (`-Version`)
of an installer still asks for another one. The fallbacks are also the
versions at which the recipes and the vcpkg registry pin the sources, and
`packaging/third_party.py bump` moves them all at once; a weekly job of the
CI proposes, by a merge request that the CI tries, the new fallbacks and
the new caps.

Run again, the scripts bring up to date what they installed: a dependency
built from its repository is built again only if its version changed, and
one installed from an archive or an installer (Gurobi, MOSEK, SCIP, Torch)
is installed again when the version the script asks for changes, the old
installation being kept until the new one is in place; on Windows, what
comes from vcpkg follows the commit of vcpkg at hand, which `INSTALL.ps1`
writes as the builtin-baseline of `vcpkg.json`, and its overrides. CPLEX,
whose installer comes with its license, is left as it is.

The back-ends of MILPSolver (Gurobi, MOSEK, SCIP, HiGHS, PIPS-IPM++, DAQP,
qpOASES, ProxSuite, PIQP, OSQP, qpmad, HPIPM, PERMON, quadprog, Clarabel
and, since SMS++ 0.9.0, PDHCG and CPLEX) are installed by the installer of
MILPSolver, `MILPSolver/tools/install_milp_backends.sh`, which `INSTALL.sh`
calls once
per back-end not skipped by the options above, with the directory under the
installation root as its prefix; on Windows, `install_milp_backends.ps1`
installs Gurobi, MOSEK, SCIP, Clarabel and CPLEX in the same way for
`INSTALL.ps1`. In the same way (since SMS++ 0.9.0) Torch is installed by
`BundleSolver/tools/install_torch.sh`, LIBSVM and LIBLINEAR by
`SVMBlock/tools/install_svm_libs.sh`, and on Windows the runtime of
MS-MPI by `SDDPBlock/tools/install_stopt.ps1`. It can
also be run alone, e.g., to install or update HiGHS under your home, by
`bash MILPSolver/tools/install_milp_backends.sh --backend=highs` (its header
lists the back-ends, their default directories and its arguments). Every
installer of a module also takes `--toolchain=<toolchain>` (`-Toolchain`),
which the scripts give it: it builds with the compilers of the toolchain
and installs the packages that it needs by the manager of the toolchain,
as the records of role `build` of
[`packages.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packages.tsv)
say (e.g., OpenBLAS for HiGHS).

CPLEX is not redistributable, so the scripts do not download it. To install it,
point the script to your own installer via `--cplex-installer=<path>` on Unix or
`-cplexInstaller <path>` on Windows, which the scripts hand to the installer
of MILPSolver; it installs CPLEX in `ibm/ILOG/CPLEX_Studio` under the
installation root (`C:\IBM\ILOG\CPLEX_Studio` on Windows; on macOS, since
SMS++ 0.9.0, no more in `CPLEX_Studio`). If no installer is provided, an
installation already there is used, and else CPLEX is skipped and the build
proceeds with the other solvers.

MOSEK is not redistributable either, but its archives can be downloaded
freely: the scripts install its latest release within the major version
of its record in `deps.tsv` (except on macOS x86_64, for which MOSEK 12
has no build), and using it requires a license of your own,
free for academic use, put in `~/mosek/mosek.lic`
(`%USERPROFILE%\mosek\mosek.lic` on Windows) or pointed to by the
`MOSEKLM_LICENSE_FILE` environment variable.
On macOS the library of MOSEK 12.0 has a bare install name
(`libmosek64.12.0.dylib`, not under `@rpath/`), with which a program links
but does not start; the scripts fix that in the MOSEK they install (since
SMS++ 0.9.0), while a MOSEK installed by hand is fixed once as
[Troubleshooting](../guides/Troubleshooting.md#build-errors) says.

Example:

```sh
sudo bash INSTALL.sh --install-root=<path> --without-cplex --without-gurobi
```

Besides installing, the script makes what it installed found by the shell
and by the loader [see
[Post-install actions](Building-the-dependencies.md#post-install-actions)].

## INSTALL.ps1

`INSTALL.ps1` takes the options of `INSTALL.sh` in the PowerShell form [see
[Skipping individual dependencies](#skipping-individual-dependencies)], and
is run from a PowerShell as administrator.

### Inside an existing clone

<!-- check: install-ps1 -->
```powershell
.\INSTALL.ps1
```

### Without cloning the repository

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& ([scriptblock]::Create((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.ps1'))) -installRoot <your-custom-path>
```

On Windows the compiler is that of Visual Studio 2022 or later, or of its
Build Tools, with the C++ tools: `INSTALL.ps1` uses the installation it
finds (the latest, if there are more) and, when there is none, installs
the Build Tools of the latest Visual Studio, unattended, from the
bootstrapper of its Stable channel
(<https://aka.ms/vs/stable/vs_buildtools.exe>), which always installs the
latest release; with `-latestBuildTools` it installs them, or brings them
up to date, and builds with them even when another Visual Studio is there.
SMS++ is configured by the generator of CMake for that Visual Studio,
whatever its version, and vcpkg builds its ports with the same one.

> On Windows, HiGHS, DAQP, qpOASES, ProxSuite, PIQP, OSQP, qpmad,
> quadprog, StOpt, abLEMON (the port ablemon), MiniSat (as the fork
> master-keying/minisat), LIBSVM and LIBLINEAR are built by vcpkg from the
> `vcpkg.json` manifest at configure time, each as a *feature* of the
> manifest, all on by default: a `-without<Dependency>` turns its feature
> off (by `VCPKG_MANIFEST_NO_DEFAULT_FEATURES` and `VCPKG_MANIFEST_FEATURES`);
> DAQP, PIQP, qpmad, quadprog and ablemon, which the default registry of
> vcpkg does not carry, come from the
> [SMS++ vcpkg registry](https://gitlab.com/smspp/vcpkg-registry). CPLEX,
> Gurobi, MOSEK, SCIP, Torch and Clarabel (whose C interface is built with
> cargo, Rust being installed if needed) are instead installed outside of
> vcpkg by the installers of the modules that `INSTALL.ps1` calls (Torch by
> that of BundleSolver, the others by that of MILPSolver), and the runtime
> of MS-MPI, which the feature `stopt` needs, by that of SDDPBlock.
> quadprog is under the GPL, so that a MILPSolver built with it is too.
>
> `INSTALL.ps1` rewrites the `"builtin-baseline"` field of `vcpkg.json`
> to the commit of `C:\vcpkg`, which it pulls first, so that the ports are
> the latest; `-vcpkgBaseline <commit>` writes that commit instead, and the
> field is put back before the next pull of the clone of SMS++.

Example:

```powershell
.\INSTALL.ps1 -installRoot <path> -withoutCplex -withoutGurobi
```

## The PPA

The [PPA of the project](https://launchpad.net/~smspp-project/+archive/ubuntu/smspp)
has one package per module and per tool, on Ubuntu:

<!-- check: ppa -->
```sh
sudo add-apt-repository ppa:smspp-project/smspp
sudo apt install smspp-project
smspp_ucblock_solver /usr/share/SMS++_tools/ucblock_solver/examples/Bus_Test.nc4
```

On the PPA, and on [conda-forge](#conda-forge) once
[smspp-project-feedstock#26](https://github.com/conda-forge/smspp-project-feedstock/pull/26)
lands, the framework is not one package but one per module and one per tool,
so that a project installs only what it uses:

```sh
sudo apt install smspp-project      # everything, libraries, headers and tools
sudo apt install smspp-ucblock      # the Unit Commitment tool alone
sudo apt install libsmspp-mcf-dev   # the headers of MCFBlock and its CMake
```

`libsmspp` and `libsmspp-<acronym>` hold the shared library of the core and of
each module, with its SONAME in the name of the package;
`libsmspp-<acronym>-dev` the headers and the CMake configuration that
`find_package()` finds; `smspp-<acronym>` each command with its configuration
files, its examples and its man page; and `smspp-project` installs them all.
The acronyms are the short names of the modules: `ucblock`, `mcf`, `milp`,
`bundle`, `sddp`, `svm`, and so on.

A tool of a package finds its configuration files next to its own executable,
so `smspp_ucblock_solver` (also installed as `ucblock_solver`) and its fellows work out of the box, with no `-S` or `-B`, as in the last line above.

## conda-forge

The package [`smspp-project`](https://anaconda.org/conda-forge/smspp-project)
gives the libraries and the command-line tools, on Linux, macOS and Windows:

<!-- check: conda-forge -->
```sh
conda install -c conda-forge smspp-project
```

## Homebrew

The [tap of the project](https://github.com/SMSpp-Project/homebrew-smspp)
gives the whole framework in one keg, on macOS and on Linux, with abLEMON
from its own tap; Homebrew loads the formulae of a tap other than its own
only once the tap is trusted:

<!-- check: homebrew -->
```sh
brew tap dmeoli/ablemon
brew trust dmeoli/ablemon
brew tap SMSpp-Project/smspp
brew trust SMSpp-Project/smspp
brew install smspp
```

## vcpkg

The port `smspp` gives the libraries to a project that consumes them, with
one feature per module:

<!-- check: vcpkg -->
```sh
vcpkg install "smspp[core,ucblock,milp]"
```

It is not in the default registry of vcpkg but in the
[SMS++ vcpkg registry](https://gitlab.com/smspp/vcpkg-registry), whose README
shows how a project routes `smspp` (and its dependencies `stopt`, `ablemon`,
`cadical`, `daqp`, `piqp`, `qpmad` and `quadprog`) to it; a consumer project
in five steps is in [Using SMS++ with vcpkg](../guides/Using-SMS++-with-vcpkg.md).

## Conan

The recipe `smspp/<version>@smspp/stable`, from the Conan remote of the
project, takes one option per module, e.g., `-o "smspp/*:sddp=False"`:

<!-- check: conan -->
```sh
conan remote add smspp https://gitlab.com/api/v4/projects/15006687/packages/conan
conan install --requires=smspp/<version>@smspp/stable --build=missing -s compiler.cppstd=20
```

## Spack

The package `smspp`, from the repository of Spack in a checkout
`<smspp-project>` of the umbrella, takes one variant per module, e.g.,
`spack install smspp ~sddp`:

<!-- check: spack -->
```sh
spack repo add <smspp-project>/packaging/spack/spack_repo/smspp
spack install smspp
```

## Nix

The package `smspp` of the flake in `packaging/nix` takes the list of the
modules, e.g., `smspp.override { modules = [ "ucblock" ]; }`:

<!-- check: nix -->
```sh
nix build "gitlab:smspp/smspp-project?dir=packaging/nix"
```

## The AUR

As on the PPA, the [AUR](https://aur.archlinux.org) has one package per module
(`libsmspp-<acronym>`) and per tool (`smspp-<tool>`), and `smspp-project`
installs them all:

<!-- check: aur -->
```sh
yay -S smspp-project
yay -S libsmspp-ucblock
```

## MSYS2

The package `mingw-w64-<arch>-smspp` installs SMS++ in an environment of
[MSYS2](https://www.msys2.org), e.g., in UCRT64:

<!-- check: msys2 -->
```sh
pacman -S mingw-w64-ucrt-x86_64-smspp
```

In a UCRT64 shell (GCC) or a CLANG64 shell (Clang), you can also build SMS++
from its source tree on the compiler and the dependencies of the packages of
MSYS2:

```sh
pacman -S make git mingw-w64-ucrt-x86_64-{gcc,cmake,ninja,pkgconf} \
    mingw-w64-ucrt-x86_64-{boost,eigen3,netcdf,netcdf-cxx,highs}
```

(`clang`, `clang-tools-extra`, `llvm-openmp` and the prefix
`mingw-w64-clang-x86_64-` in CLANG64), then build with CMake and Ninja or
with the makefiles, which take the paths of
`extlib/makefile-default-paths-mingw` (the prefix of the environment for
the packages of MSYS2, `/opt` of MSYS2 for the rest, both in the form
`C:/msys64/...`). `INSTALL.ps1 -toolchain ucrt64` (or `clang64`) does all
this: it installs MSYS2 in `C:\msys64` if it is not there, brings its
packages up to date and runs `INSTALL.sh` in a shell of the environment,
with the same options; `INSTALL.sh` also runs by itself in such a shell,
where its toolchain is that of the shell. Besides the packages above,
the installers of the modules build the open-source QP solvers, Clarabel
(by the `rust` of MSYS2), abLEMON and RECORD under `/opt`, and install
the builds of Windows of Gurobi, MOSEK, SCIP and the MiniZinc bundle by
their installers in PowerShell. CPLEX, Torch, PIPS-IPM++, HPIPM, PERMON,
PDHCG, StOpt, Fast Downward, CaDiCaL, MiniSat, LIBSVM and LIBLINEAR are not
installed in MSYS2, so that SDDPBlock is left out and the Solvers that
wrap the others are not built. Clone with the ends of line of Unix (by
the `git` of MSYS2, or with `git config --global core.autocrlf false`),
as the streams of MinGW miscount the positions in the configuration
files with those of Windows.

## xmake

The package `smspp`, from the repository of xmake in a checkout
`<smspp-project>` of the umbrella, takes one config per module, e.g.,
`{configs = {sddp = false}}`:

<!-- check: xmake -->
```sh
xrepo add-repo smspp <smspp-project>/packaging/xmake
xrepo install smspp
```

## What the packages carry

Every package carries the version of its module, which is the git tag of its
repository: a release of the umbrella tags every module, publishes the source
tarball and updates the vcpkg port by itself.

A recipe of the last six channels builds the
source tarball of a release, and none of them is published yet: the AUR
and the Conan remote of the project hold no package, MSYS2 has no package of
SMS++ in its repository, and the recipes of Spack, Nix and xmake are not yet
written for a released tarball. What each channel carries (the modules, and
the open-source backends of MILPSolver, which differ somewhat from channel to
channel) is in
[`packaging/README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packaging/README.md).

> **Note:** CPLEX, Gurobi and MOSEK are not redistributable, and SCIP is not
> in every channel, so in these packages the MILP Solvers carry the HiGHS,
> DAQP and qpOASES backends (the vcpkg port also ProxQP, PIQP, OSQP and
> qpmad); a build against the others is still the one of the sources [see
> [From the source tree with CMake](#from-the-source-tree-with-cmake)]. Similarly, the Solvers of SATBlock carry
> CaDiCaL alone, and none on Windows, where CaDiCaL does not build: MiniSat,
> whose stp/minisat code no package manager but Homebrew distributes (Debian
> and Ubuntu carry the older one of minisat.se, and vcpkg the fork
> master-keying/minisat, which `INSTALL.ps1` uses), comes with a build from
> the sources. BinaryKnapsackBlock is packaged without the Solvers that hand
> its core to RECORD and to COMBO, which are built from the sources when
> these are found (RECORD, which `INSTALL.sh` checks out, in `RECORD_ROOT`,
> and COMBO, which is for academic or non-commercial use only and comes with
> no installer, in `COMBO_ROOT`) [see [BinaryKnapsackBlock](Building-the-dependencies.md#requirements)].
> FlatZincCSPSolver, which solves a CSPBlock by running an external FlatZinc
> solver as a separate process, carries no such backend in its package, the
> backend being a runtime dependency and not one of the library: the MiniZinc
> bundle, with the OR-Tools CP-SAT, Gecode and Chuffed backends, is installed
> by `CSPBlock/tools/install_flatzinc_backends.sh` under a chosen prefix on
> Linux, as the cask `minizincide` of Homebrew on macOS (the formula `minizinc`
> has no CP-SAT and no Chuffed), and by `install_flatzinc_backends.ps1` on
> Windows. In the same way, FastDownwardSolver, which
> solves a PlanningBlock by running the planner Fast Downward (or one built on
> it, such as Scorpion) as a separate process, needs the planner only at run
> time: `PlanningBlock/tools/install_fast_downward.sh` builds it from its
> release, and Scorpion with `--with-scorpion`, under a chosen prefix (and
> `install_fast_downward.ps1` on Windows). The installation scripts call
> these installers of the modules, and those of the core, MILPSolver,
> BundleSolver, SATBlock, SVMBlock, BinaryKnapsackBlock, SDDPBlock and
> MCFLemonSolver [see [Choosing the modules](#choosing-the-modules)], taking them from the clone of SMS++ at
> the commits it pins, or, with `--without-smspp` and no clone, from the
> `develop` of the module; every one of them takes the same arguments
> (`--prefix`, `--version`, `--jobs`, `--system`, `--env-file`, `--backend`,
> `--toolchain`).

## Issues and troubleshooting

The [Troubleshooting](../guides/Troubleshooting.md) page collects solutions to the most
common build and configuration problems; for build options (build type, module
flags, library paths) see [Customize the configuration](../guides/Customize-the-Configuration.md).

For support on a single module, see the *Getting help* section of its
`README`.

For project-level installation issues, or to propose a new module,
[open a new issue](https://gitlab.com/smspp/smspp-project/-/issues/new).


[SMS++ project]:       https://gitlab.com/smspp/smspp-project
[SMS++ core library]:  https://gitlab.com/smspp/smspp
[BinaryKnapsackBlock]: https://gitlab.com/smspp/binaryknapsackblock
[BranchAndXSolver]:    https://gitlab.com/smspp/branchandxsolver
[BundleSolver]:        https://gitlab.com/smspp/bundlesolver
[MCFBlock]:            https://gitlab.com/smspp/mcfblock
[MCFClassSolver]:      https://gitlab.com/smspp/mcfclasssolver
[MCFLemonSolver]:      https://gitlab.com/smspp/mcflemonsolver
[SDDPBlock]:           https://gitlab.com/smspp/sddpblock
[SVMBlock]:            https://gitlab.com/smspp/svmblock
[SATBlock]:            https://gitlab.com/smspp/satblock
[CSPBlock]:            https://gitlab.com/smspp/cspblock
[MiniZinc]:            https://www.minizinc.org
[PlanningBlock]:       https://gitlab.com/smspp/planningblock
[Fast Downward]:       https://www.fast-downward.org
[MILPSolver]:          https://gitlab.com/smspp/milpsolver
[Test Environment]:    https://gitlab.com/smspp/test-env
[MCFClass]:            https://github.com/frangio68/Min-Cost-Flow-Class

[StOpt]:               https://gitlab.com/stochastic-control/StOpt
[abLEMON]:             https://github.com/dmeoli/abLEMON
[MCFLemonSolver]:      https://gitlab.com/smspp/mcflemonsolver

[Boost]:               https://www.boost.org/
[Boost.system]:        https://www.boost.org/doc/libs/release/libs/system/
[Boost.timer]:         https://www.boost.org/doc/libs/release/libs/timer/
[Boost.random]:        https://www.boost.org/doc/libs/release/libs/random/
[Boost.mpi]:           https://www.boost.org/doc/libs/release/libs/mpi/
[MPI]:                 https://www.mpi-forum.org/
[NetCDF-C++]:          https://www.unidata.ucar.edu/software/netcdf
[Eigen]:               http://eigen.tuxfamily.org
[CPLEX]:               https://www.ibm.com/products/ilog-cplex-optimization-studio
[GUROBI]:              https://www.gurobi.com/
[SCIP]:                https://scipopt.org/index.php
[HiGHS]:               https://highs.dev/
[PIPS-IPM++]:          https://gitlab.com/pips-ipmpp/pips-ipmpp
[DAQP]:                https://github.com/darnstrom/daqp
[Torch]:               https://pytorch.org/get-started/locally/
[LIBSVM]:              https://www.csie.ntu.edu.tw/~cjlin/libsvm/
[LIBLINEAR]:           https://www.csie.ntu.edu.tw/~cjlin/liblinear/
[CaDiCaL]:             https://github.com/arminbiere/cadical
[MiniSat]:             https://github.com/stp/minisat
[RECORD]:              https://gitlab.com/renanfernandofranco/record
[COMBO]:               https://hjemmesider.diku.dk/~pisinger/codes.html

[GCC]:                 https://gcc.gnu.org/
[Clang]:               https://clang.llvm.org/
[CMake]:               https://cmake.org/
[Git]:                 https://git-scm.com/
[XCode]:               https://apps.apple.com/it/app/xcode/id497799835
