# Building the dependencies

This page gives, for a build of SMS++ by hand from its source tree [see
[Installing SMS++](Installing-SMS++.md#from-the-source-tree-with-cmake)], the
tools it needs on each platform and each dependency with its commands; the
installation scripts `INSTALL.sh` and `INSTALL.ps1` do all of it by the
installers of the modules, which they call (`SMS++/tools/install_core_deps.sh`
for the dependencies of the core) [see
[Installing SMS++](Installing-SMS++.md#installsh)].


## Required tools

Building SMS++ requires:

- A C++20-compliant C++ compiler ([GCC], [Clang] or MSVC);
- [CMake] (suggested for SMS++, required by several requirements);
- [Git] and `make`.

Tools and requirements can be installed via common package managers:
[`apt`](https://wiki.debian.org/Apt) on Debian-based distributions,
[`vcpkg`](https://vcpkg.io/en/) on Windows,
[`homebrew`](https://brew.sh/) on macOS.

### macOS

Building on *macOS* requires Apple's Command Line Tools. Install them via
[XCode] (launch it once after install) or via terminal:

```sh
xcode-select --install
```

CLT ships [Clang], [Git], and `make`.

We suggest `homebrew` for everything else:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install bash cmake git
```

> `INSTALL.sh` installs `bash` and `git` from homebrew even though they
> ship with the OS / CLT — newer versions are more predictable for the
> rest of the script (e.g. `bash` 4+ syntax, `git` with the latest
> protocol defaults).

> **Apple Silicon vs Intel:** SMS++ supports both. The CPLEX installer is
> different per arch (`x86-64_osx` vs `arm64_osx`); homebrew, NetCDF, Boost,
> Eigen handle the arch transparently. `INSTALL.sh` autodetects via
> `uname -m`.

### Debian / Ubuntu

Refresh the apt index first, then install the tools:

```sh
sudo apt-get update
sudo apt install build-essential clang cmake cmake-curses-gui git curl
```

`build-essential` includes [GCC] and `make`; `cmake-curses-gui` is needed
to run `ccmake` interactively. If you prefer [Clang], `INSTALL.sh
--toolchain=clang` installs `clang`, `clang-tools` (for `clang-scan-deps`),
`libomp-dev` and `ninja-build` too, and configures with `-G Ninja
-DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++`; by hand, the same
flags do, or

```sh
sudo update-alternatives --set cc /usr/bin/clang
sudo update-alternatives --set c++ /usr/bin/clang++
```

### Other UNIX/Linux systems

We don't actively support other distros, but you can usually adapt the
Debian/Ubuntu instructions with little effort; those instructions, like
`INSTALL.sh`, also hold on the derivatives of Debian and Ubuntu.

### Windows

Three options:

1. **WSL** — install [WSL](https://learn.microsoft.com/en-us/windows/wsl/install)
   then follow the *Debian/Ubuntu* part of this guide; `INSTALL.ps1
   -toolchain wsl` says whether WSL is there and prints the command of
   `INSTALL.sh`, with the options given, to run in its distribution.

2. **Native MSVC + vcpkg + Chocolatey** — the path used by `INSTALL.ps1`:
    - install the
      [MSVC](https://visualstudio.microsoft.com/downloads/) toolchain with
      the *Desktop Development with C++* workload (must include
      `Microsoft.VisualStudio.Component.VC.Tools.x86.x64`);
    - install [Chocolatey](https://chocolatey.org/install) and then:
      ```powershell
      choco install git wget cmake -y
      ```
      (`INSTALL.ps1` does this automatically; check `ADD_CMAKE_TO_PATH=System`);
    - clone [vcpkg](https://vcpkg.io/en/getting-started.html) under `C:\vcpkg`
      and bootstrap it:
      ```powershell
      git clone https://github.com/microsoft/vcpkg.git C:\vcpkg
      C:\vcpkg\bootstrap-vcpkg.bat
      ```
    - SMS++ uses vcpkg in **manifest mode**, so individual packages are not
      pulled by hand — they are listed in `vcpkg.json` and pulled at
      configure time. Set:
      ```powershell
      $env:VCPKG_FEATURE_FLAGS = 'manifests,registries'
      $env:VCPKG_ROOT          = 'C:\vcpkg'
      ```

3. **MSYS2** — in a UCRT64 shell (GCC) or a CLANG64 shell (Clang) of
   [MSYS2](https://www.msys2.org), as the section
   [MSYS2](Installing-SMS++.md#msys2) of the installation guide says.

## Getting started

Before installing the dependencies, decide which SMS++ modules you actually
need: different modules have different requirements, so excluding modules
you don't need can save a lot of setup time.

You can proceed in two ways:

- Use the [SMS++ project] *umbrella* and comment out the modules you don't
  need from its top-level `CMakeLists.txt`. Best if you want most modules.
- Fetch, build and install modules individually starting from the
  [SMS++ core library]. Best if you only need a few modules.

## Requirements

> **Note:** requirements are also listed in each module's `README`.
> The umbrella `CMakeLists.txt` sums them up briefly.

The [SMS++ core library] requires:

- [Boost] (headers only, minimum version 1.72)
- [NetCDF-C++]
- [Eigen]
- OpenMP (optional, but used by many submodules)

Submodules add the following (nested) requirements:

- [BinaryKnapsackBlock]
    - [RECORD] — optional, and only needed by its RECORDBinaryKnapsackSolver,
      which is built when the source of RECORD is found.
    - [COMBO] — optional, and only needed by its COMBOBinaryKnapsackSolver,
      which is built when the source of COMBO is found; it is for academic or
      non-commercial use only, and no script installs it.

  Everything else in the module, CoreDPBinaryKnapsackSolver included, needs
  nothing beyond the core.

- [BranchAndXSolver]
    - [PBeFS](https://github.com/dmeoli/PBeFS) and
      [ADS](https://github.com/dmeoli/ADS), headers only, for the parallel
      branch-and-bound of PBeFS that may explore the tree: like FastFlow,
      the CMake build downloads them at configure time unless
      `FETCHCONTENT_SOURCE_DIR_PBEFS` and `FETCHCONTENT_SOURCE_DIR_ADS` point
      to a copy, and the makefiles take them from `PBeFS_ROOT` and
      `ADS_ROOT`.

- [BundleSolver]
    - [Torch] (the PyTorch C++ API) — optional, required by (and only
      by) BundleSolverML, which is built automatically when Torch is found.

- [MCFBlock]

- [MCFClassSolver]
    - [MCFClass] — sub-project of MCFClassSolver, built with the umbrella by
      default. Optionally requires [CPLEX].

- [MCFLemonSolver]
    - [abLEMON] (minimum 1.9.0), the maintained fork of LEMON; the LEMON of
      a distribution (e.g., `liblemon-dev`) is not enough.

- [MILPSolver] — needs at least one of:
    - [CPLEX] (minimum 12.8.0; user-provided installer)
    - [GUROBI] (minimum 11.0.0)
    - [SCIP] (minimum 7.0.0, at most 10.x)
      together with [PaPILO](https://github.com/scipopt/papilo) and TBB
    - [HiGHS] (minimum 1.8.0, or **1.14** for the HiPO interior-point
      solver, the only HiGHS solver able to handle convex QPs reliably;
      INSTALL scripts build it with `FAST_BUILD=ON` and `HIPO=ON`)
    - [MOSEK](https://www.mosek.com) (minimum 12.0), with a license of
      its own
      [see [the options of the scripts](Installing-SMS++.md#skipping-individual-dependencies)].

  Optionally, [PIPS-IPM++] provides the additional `PIPSMILPSolver`
  back-end (LP problems only, Linux only): an MPI-parallel interior-point
  solver for block-structured LPs, fully open-source when built with
  MUMPS as inner linear solver.

  Optionally, [DAQP] provides the additional `DAQPMILPSolver` back-end
  (convex QP and LP problems with linear constraints, dense, no integer
  variables): a dual active-set solver, which restarts each solve from the
  working set of the previous one; INSTALL.sh builds its latest release.

  `FASTQPAMILPSolver`, a branch-and-bound native to SMS++ for convex MIQPs
  with few rows, a singular Hessian included, needs no library and is
  always built.

  The other QP solvers are optional backends in the same way: qpOASES,
  Clarabel, ProxQP (ProxSuite), PIQP, OSQP, qpmad, quadprog, HPIPM (with
  BLASFEO) and, since SMS++ 0.9.0, PDHCG (not on Windows). The
  [README of MILPSolver](https://gitlab.com/smspp/milpsolver)
  gives the minimum version of each and the `*_ROOT` it is looked for in, and
  `INSTALL.sh` installs them all but PERMON, which is installed only with
  `--with-permon` (PETSc being large); quadprog is under the GPL, so that a
  MILPSolver built with it is too.

- [MCFLemonSolver]
    - [LEMON](https://lemon.cs.elte.hu/trac/lemon) 1.3.1, whose headers the
      build rewrites in a private copy for C++20 (a shim, see the
      [README of MCFLemonSolver](https://gitlab.com/smspp/mcflemonsolver)), or
      [lemon-ng](https://github.com/dmeoli/lemon-ng), the maintained fork of
      LEMON, whose headers are used as they are; on Windows vcpkg takes
      lemon-ng from the SMS++ vcpkg registry.

- [SVMBlock]
    - [LIBSVM] — optional, and only needed by its LIBSVMSolver, which is
      built when LIBSVM is found; everything else in the module, the SMO
      Solver included, needs nothing beyond the core.
    - [LIBLINEAR] — optional, and only needed by its LIBLINEARSolver, which
      is built when LIBLINEAR is found.

- [SATBlock]
    - [CaDiCaL] — optional, and only needed by its CaDiCaLSATSolver, which is
      built when CaDiCaL is found.
    - [MiniSat] — optional, and only needed by its MiniSATSolver, which is
      built when MiniSat is found.

  Everything else in the module, SATSolver and the weighted MaxSAT by OLL
  included, needs nothing beyond the core, but it has nothing to solve with
  unless at least one of the two is there.

- [CSPBlock]
    - a FlatZinc solver, e.g., the [MiniZinc] bundle with CP-SAT, Gecode and
      Chuffed — optional and only needed at run time, by its
      FlatZincCSPSolver, which runs it as a separate process; the module
      builds without it.

- [PlanningBlock]
    - [PBeFS](https://github.com/dmeoli/PBeFS) and
      [ADS](https://github.com/dmeoli/ADS), headers only, for the A* and
      HDA* of its PlanningSearchSolver, fetched as for BranchAndXSolver.
    - [Fast Downward] — optional and only needed at run time, by its
      FastDownwardSolver, which runs it (or a planner built on it, such as
      Scorpion) as a separate process; the module builds without it.

- [SDDPBlock]
    - [StOpt] which in turn requires
      [Boost.system], [Boost.timer], [Boost.random], [Boost.mpi] and [Eigen]
    - the [MPI] runtime corresponding to Boost.mpi (Open MPI on Linux/macOS,
      Microsoft MPI 10.1.x on Windows).

> **Note on MPI:** several SMS++ binaries (e.g. `InvestmentBlock_test`,
> `investmentblock_solver`, `sddp_solver`) transitively link
> `libboost_mpi`/`libmpi` through SDDPBlock. On systems where Open MPI / UCX
> are installed but no transport is actually usable (no IB, missing UCX
> vfs.sock, ...) `MPI_Init` may hang spinning on a futex/X11 socket.
> SMS++ ships a tiny static initialiser in `tests/common_utils.cpp` and
> `tools/common_utils.cpp` that pre-seeds `UCX_TLS=tcp,self`,
> `OMPI_MCA_btl=tcp,self`, `OMPI_MCA_pml=ob1` via `setenv(..., 0)` (no
> overwrite), so the binaries start cleanly out-of-the-box and HPC users
> who already export their own values keep full control.

The dedicated sections below cover each requirement.

### Boost

*macOS*:

```sh
brew install boost
```

*Debian/Ubuntu*:

```sh
# core library only:
sudo apt install libboost-dev

# for StOpt (SDDPBlock) also:
sudo apt install libboost-timer-dev libboost-random-dev libboost-mpi-dev
```

*Windows* (manifest mode reads `vcpkg.json`; for manual install):

```sh
vcpkg install boost --triplet x64-windows
# for StOpt:
vcpkg install boost-mpi --triplet x64-windows
```

> **Note:** if the second `vcpkg` command fails, run
> `vcpkg\downloads\msmpisetup-<x.y.z>.exe` as suggested by the error
> message (or let `SDDPBlock/tools/install_stopt.ps1` handle MS-MPI
> version pinning, see
> [MS-MPI](#ms-mpi-windows-only)).

### NetCDF-C++

NetCDF-C++ wraps NetCDF-C, so both are needed.

*macOS*:

```sh
brew install hdf5 netcdf netcdf-cxx
```

*Debian/Ubuntu* (`netcdf-bin` gives the tools `ncgen` and `ncdump`, with
which some tests write their instances; the `netcdf` of Homebrew has them):

```sh
sudo apt install libnetcdf-c++4-dev netcdf-bin
```

*Windows*:

```sh
vcpkg install netcdf-cxx4 --triplet x64-windows
```

### Eigen

```sh
# macOS
brew install eigen

# Debian/Ubuntu
sudo apt install libeigen3-dev

# Windows
vcpkg install eigen3 --triplet x64-windows
```

### OpenMP

OpenMP is used by several solvers (SCIP via TBB+OpenMP, BundleSolver
internals, ...). Install it on Linux/macOS:

```sh
# Debian/Ubuntu
sudo apt install libomp-dev

# macOS
brew install libomp
```

On Windows the MSVC toolchain provides OpenMP natively.

### CPLEX

Install CPLEX using IBM's installer, which you provide yourself. The
installer of MILPSolver (`MILPSolver/tools/install_milp_backends.sh
--backend=cplex`, which the INSTALL scripts call) can run it for you when
pointed at it with `--cplex-installer=<path>` (`-cplexInstaller <path>` of
the INSTALL scripts on Windows, `-CplexInstaller` of
`install_milp_backends.ps1`). Recommended default paths:

- macOS: `/Applications/CPLEX_Studio<ver>` (the script moves it under
  `${INSTALL_ROOT}/ibm/ILOG/CPLEX_Studio`, since SMS++ 0.9.0);
- Linux: `/opt/ibm/ILOG/CPLEX_Studio<ver>`;
- Windows: `C:\IBM\ILOG\CPLEX_Studio<ver>` (space-free path **strongly
  recommended**).

> **Windows note:** the IBM installer defaults to
> `C:\Program Files\IBM\...`. `install_milp_backends.ps1` moves the
> install under `C:\IBM\ILOG\CPLEX_Studio` (space-free) and then walks
> every system environment variable rewriting any reference to the old
> path via `Update-EnvironmentVariables`. When installing manually, do the
> same rename + update `PATH` so that SMS++ at runtime can locate
> `cplex<ver>.dll`.
>
> **macOS note:** the CPLEX `.app` shipped inside the official zip is not
> notarized for Gatekeeper, so on Apple-silicon machines it gets a
> `com.apple.quarantine` extended attribute on download. Strip it before
> launching the installer:
> ```sh
> sudo xattr -r -d com.apple.quarantine "/path/to/cplex_studio<ver>-osx.app"
> ```
>
> **Linux note:** if CPLEX is not found at runtime, register its lib
> directory:
> ```sh
> sudo sh -c "echo '/opt/ibm/ILOG/CPLEX_Studio/cplex/lib/x86-64_linux/static_pic' > /etc/ld.so.conf.d/cplex.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.

### GUROBI

Install GUROBI from <https://www.gurobi.com/downloads/gurobi-software/>,
or by `MILPSolver/tools/install_milp_backends.sh --backend=gurobi` (which
`INSTALL.sh` calls, and which on macOS takes the payload of the package by
`pkgutil --expand-full`, with no `sudo`); its license, free for academic
use, is yours to put in `~/gurobi.lic` or wherever `GRB_LICENSE_FILE`
says. Recommended default paths:

- macOS: `/Library/gurobi<ver>` (`${INSTALL_ROOT}/gurobi` by the script);
- Linux: `/opt/gurobi<ver>` (renamed to `/opt/gurobi`);
- Windows: `C:\gurobi<ver>` (renamed to `C:\gurobi`).

> **Linux note:** if GUROBI is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/gurobi/linux64/lib' > /etc/ld.so.conf.d/gurobi.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.
>
> **Windows note:** as it does for CPLEX,
> `install_milp_backends.ps1` of MILPSolver renames the installed folder to
> a version-less path (`C:\gurobi`) and patches every system environment
> variable that referenced the old version-suffixed one
> (`Update-EnvironmentVariables`). When installing manually, do the same.
>
> **macOS note:** the library of GUROBI has its path under
> `/Library/gurobi<ver>` as its install name, with which a program does not
> start once GUROBI is elsewhere. The installer of MILPSolver gives it its
> new path, also in a GUROBI it installed before, and `FindGUROBI` warns of
> it with the commands to run (since SMS++ 0.9.0); for a GUROBI moved by
> hand, run once, in its `macos_universal2/lib`,
> ```sh
> install_name_tool -id "$PWD/libgurobi<ver>.dylib" libgurobi<ver>.dylib
> codesign --force --sign - libgurobi<ver>.dylib
> ```
> (the second command signs the library again, as the first invalidates
> its signature), where `<ver>` is the major and minor version (e.g., 120).

### SCIP (and PaPILO)

Install the SCIP Optimization Suite from <https://www.scipopt.org/index.php#download>.
Recommended default paths:

- macOS: `/Library/scip`;
- Linux: `/opt/scip`;
- Windows: `C:\Program Files\SCIPOptSuite <ver>` (renamed to
  `C:\Program Files\SCIPOptSuite` by `INSTALL.ps1`).

SCIP requires the TBB threading runtime and (used internally for
presolving) [PaPILO](https://github.com/scipopt/papilo):

```sh
# Debian/Ubuntu
sudo apt install gfortran libtbb-dev

# macOS
brew install gcc tbb
```

Then either launch the official installer:

```sh
chmod u+x SCIPOptSuite-<ver>-<OS>.sh
./SCIPOptSuite-<ver>-<OS>.sh --prefix=/opt/scip --exclude-subdir --skip-license
```

or build SCIP from source with PaPILO (this is what
`MILPSolver/tools/install_milp_backends.sh --backend=scip` does, which
`INSTALL.sh` calls):

```sh
# build PaPILO first
git clone https://github.com/scipopt/papilo.git
cmake -S papilo -B papilo/build -DCMAKE_INSTALL_PREFIX=/opt/scip/papilo
cmake --build papilo/build -j$(nproc)
sudo cmake --install papilo/build

# from SCIP 10 on, SoPlex too (SCIP 9 fetches it by itself), at the
# version of the SCIP Optimization Suite of SCIP (e.g., v8.1.1 for 10.1)
git clone --branch v<soplex-ver> https://github.com/scipopt/soplex.git
cmake -S soplex -B soplex/build -DCMAKE_INSTALL_PREFIX=/opt/scip/soplex \
      -DPAPILO=OFF
cmake --build soplex/build -j$(nproc)
sudo cmake --install soplex/build

# then SCIP with TBB + OpenMP enabled, pointing at PaPILO (and, from
# SCIP 10 on, at SoPlex)
cmake -S scip-<ver> -B scip-<ver>/build \
      -DCMAKE_INSTALL_PREFIX=/opt/scip \
      -DAUTOBUILD=ON -DZIMPL=OFF \
      -DPAPILO_DIR=/opt/scip/papilo \
      -DSOPLEX_DIR=/opt/scip/soplex/lib/cmake/soplex \
      -DTBB=ON -DOPENMP=ON -Wno-dev
cmake --build scip-<ver>/build -j$(nproc)
sudo cmake --install scip-<ver>/build
```

Since SMS++ 0.9.0, `install_milp_backends.sh` builds SoPlex as above,
from the record `soplex` of `deps.tsv`, when the version of SCIP is 10
or later.

> **Linux note:** if SCIP is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/scip/lib' > /etc/ld.so.conf.d/scip.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.
>
> **Windows note:** `install_milp_backends.ps1` of MILPSolver, which
> `INSTALL.ps1` calls, renames `C:\Program Files\SCIPOptSuite <ver>`
> to `C:\Program Files\SCIPOptSuite` (no version suffix) and rewrites any
> environment variable that referred to the old path.

### HiGHS

Build from source. Recommended default paths:

- macOS: `/Library/HiGHS`;
- Linux: `/opt/HiGHS`;
- Windows: `C:\HiGHS`.

`HIPO=ON` builds the HiPO interior-point solver (HiGHS >= **1.14**), which
is the only HiGHS solver able to handle convex QPs reliably. It needs a
system BLAS: on Debian/Ubuntu install `libopenblas-dev`, on macOS the
Accelerate framework is used, so no extra dependency is needed.

```sh
git clone https://github.com/ERGO-Code/HiGHS.git
cd HiGHS

# Linux / macOS
sudo apt install libopenblas-dev   # Linux only, needed by HiPO
cmake -S . -B build -DFAST_BUILD=ON -DHIPO=ON -DCMAKE_INSTALL_PREFIX=/opt/HiGHS
cmake --build build -j$(nproc)
sudo cmake --install build

# Windows
cmake -S . -B build -DFAST_BUILD=ON -DCMAKE_INSTALL_PREFIX=C:/HiGHS
cmake --build build --config Release
cmake --install build
```

> **Linux note:** if HiGHS is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/HiGHS/lib' > /etc/ld.so.conf.d/highs.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.

### DAQP

Build from source, from its latest release, as the installer of
MILPSolver does. Recommended default paths:

- macOS: `/Library/daqp`;
- Linux: `/opt/daqp`;
- Windows: `C:\vcpkg\installed\x64-windows` (from vcpkg, see below).

```sh
git clone https://github.com/darnstrom/daqp.git /opt/daqp
cd /opt/daqp
git checkout v<version>   # its latest release
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/daqp
cmake --build build -j$(nproc)
sudo cmake --install build
```

DAQP puts its headers in `include/daqp` and its library in `lib` under the
install prefix, where `DAQP_ROOT` has to point. On Windows `INSTALL.ps1`
takes it from the [SMS++ vcpkg registry](https://gitlab.com/smspp/vcpkg-registry)
through `vcpkg.json`, as it does with HiGHS.

> **Linux note:** if DAQP is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/daqp/lib' > /etc/ld.so.conf.d/daqp.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.

### PIPS-IPM++

Build from source: <https://gitlab.com/pips-ipmpp/pips-ipmpp>.
Recommended default paths:

- Linux: `/opt/pips-ipmpp` (Linux only, not available on macOS/Windows).

PIPS-IPM++ is the optional back-end of `PIPSMILPSolver` (LP problems
only) and is consumed from its build tree, so there is no install step.
The fully open-source build uses MUMPS as inner linear solver (other
backends, PanuaPardiso and MA57, are subject to licensing) and requires
MPI, a Fortran compiler, LAPACK and METIS:

```sh
# Debian/Ubuntu
sudo apt install libopenmpi-dev gfortran liblapack-dev libmetis-dev libmumps-dev
```

Then build from source (this is what
`MILPSolver/tools/install_milp_backends.sh --backend=pips` does, which
`INSTALL.sh` calls; skip with `--without-pips`):

```sh
git clone --recurse-submodules https://gitlab.com/pips-ipmpp/pips-ipmpp.git /opt/pips-ipmpp
cmake -S /opt/pips-ipmpp -B /opt/pips-ipmpp/build -DCMAKE_BUILD_TYPE=Release
cmake --build /opt/pips-ipmpp/build -j$(nproc)
```

If the checkout lives elsewhere, point the build at it with
`PIPSIPMPP_ROOT` (CMake cache or environment variable, and
`extlib/makefile-paths` for the makefile-based builds).

### StOpt

The Stochastic Control library is built from source by the installer of
SDDPBlock, `SDDPBlock/tools/install_stopt.sh`, which `INSTALL.sh` calls (and
which can be run alone, under your home or the `--prefix` given), at its
latest release:

```sh
# 1) prerequisites
# Debian/Ubuntu
sudo apt install zlib1g-dev libbz2-dev libboost-timer-dev libboost-random-dev libboost-mpi-dev
# macOS
brew install zlib boost-mpi
# Windows
vcpkg install zlib bzip2 --triplet x64-windows

# 2) build
git clone --branch v7.1 https://gitlab.com/stochastic-control/StOpt
cd StOpt
cmake -S . -B build -DBUILD_PYTHON=OFF -DBUILD_TEST=OFF \
      -DCMAKE_INSTALL_PREFIX=/opt/StOpt
cmake --build build -j$(nproc)
sudo cmake --install build
```

> **Linux note:** if StOpt is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/StOpt/lib' > /etc/ld.so.conf.d/stopt.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.

On *Windows*, StOpt is not on the public Microsoft vcpkg repository: add
the upstream vcpkg registry as an overlay-port:

```sh
git clone https://gitlab.com/stochastic-control/vcpkg-registry C:\vcpkg-registry
cd C:\vcpkg
vcpkg install stopt --overlay-ports=C:\vcpkg-registry\ports\stopt --triplet x64-windows
```

### abLEMON

The maintained fork of LEMON that MCFLemonSolver needs, version 1.9.0 or
later. The installer of MCFLemonSolver,
`MCFLemonSolver/tools/install_ablemon.sh`, which `INSTALL.sh` calls, builds
its latest release into `/opt/abLEMON` on Linux and installs it from
its Homebrew tap on macOS; vcpkg takes the port `ablemon` of the SMS++
registry. By hand:

```sh
# Linux
git clone --branch <version> https://github.com/dmeoli/abLEMON.git
cmake -S abLEMON -B abLEMON/build -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=ON -DCMAKE_INSTALL_PREFIX=/opt/abLEMON \
      -DLEMON_BUILD_TESTS=NO -DLEMON_BUILD_DEMOS=NO -DLEMON_BUILD_TOOLS=NO \
      -DLEMON_BUILD_DOC=NO
cmake --build abLEMON/build -j$(nproc)
sudo cmake --install abLEMON/build
sudo sh -c "echo '/opt/abLEMON/lib' > /etc/ld.so.conf.d/ablemon.conf"
sudo ldconfig
# macOS
brew install dmeoli/ablemon/ablemon
```

CMake finds it in `/opt/abLEMON` or in the Homebrew prefix even when the
LEMON of the distribution is installed too; elsewhere, pass
`-DLEMON_ROOT=<prefix>`.

### LIBSVM

[LIBSVM] is required by (and only by) the `LIBSVMSolver` of SVMBlock, which
hands the training problem over to it; the module is built anyway when LIBSVM
is not found, only without that Solver. Any version from **3.0** on does.
`SVMBlock/tools/install_svm_libs.sh --backend=libsvm` (since SMS++ 0.9.0),
which `INSTALL.sh` calls, installs the package below.

*macOS*:

```sh
brew install libsvm
```

*Debian/Ubuntu*:

```sh
sudo apt install libsvm-dev
```

*Windows* (manifest mode reads `vcpkg.json`; for manual install):

```sh
vcpkg install libsvm --triplet x64-windows
```

> `svm.h` is included as `<libsvm/svm.h>`, which is where all of the three
> put it. If yours is elsewhere, point `LIBSVM_ROOT` at the prefix, i.e., at
> the directory whose `include` holds the `libsvm` one.

### LIBLINEAR

[LIBLINEAR] is required by (and only by) the `LIBLINEARSolver` of SVMBlock,
which hands the training problem over to it; the module is built anyway when
LIBLINEAR is not found, only without that Solver. Any version from **2.0** on
does. `SVMBlock/tools/install_svm_libs.sh --backend=liblinear` (since SMS++
0.9.0), which `INSTALL.sh` calls, installs the package below.

*macOS*:

```sh
brew install liblinear
```

*Debian/Ubuntu*:

```sh
sudo apt install liblinear-dev
```

*Windows* (manifest mode reads `vcpkg.json`; for manual install):

```sh
vcpkg install liblinear --triplet x64-windows
```

> `linear.h` is included as `<linear.h>`: the Debian package puts it straight
> into `/usr/include`, the others into a directory of their own, and both are
> searched. If yours is elsewhere, point `LIBLINEAR_ROOT` at the prefix.

### CaDiCaL

[CaDiCaL] is required by (and only by) the `CaDiCaLSATSolver` of SATBlock;
the module is built anyway when CaDiCaL is not found, only without that
Solver. The installer of SATBlock, `SATBlock/tools/install_sat_solvers.sh
--backend=cadical`, which `INSTALL.sh` calls, takes it from the package
manager where there is a package, and otherwise builds its latest release
from its source.

*macOS*:

```sh
brew install cadical
```

*Debian/Ubuntu* (the package is there from Debian 13 and Ubuntu 25.04 on):

```sh
sudo apt install libcadical-dev
```

*From its source*, anywhere else (Windows excepted, where CaDiCaL does not
build):

```sh
git clone --branch rel-<version> https://github.com/arminbiere/cadical.git
cd cadical
./configure -fPIC
make -j
```

> CaDiCaL installs nothing: its source tree, with `src/cadical.hpp` and
> `build/libcadical.a`, is found as it is, as an installed CaDiCaL
> (`include/cadical.hpp` and `lib/libcadical`) is. Point `CADICAL_ROOT` at the
> one you have. `-fPIC` lets the library be linked into a shared SATBlock.

### MiniSat

[MiniSat] is required by (and only by) the `MiniSATSolver` of SATBlock; the
module is built anyway when MiniSat is not found, only without that Solver.
No distribution packages its library but Homebrew, hence the installer of
SATBlock, `SATBlock/tools/install_sat_solvers.sh --backend=minisat`, which
`INSTALL.sh` calls, builds the latest release of stp/minisat from its source
on Linux.

*macOS*:

```sh
brew install minisat
```

*From its source*, anywhere else:

```sh
git clone --branch releases/<version> https://github.com/stp/minisat.git
cd minisat
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
      -DCMAKE_INSTALL_PREFIX=/opt/minisat
cmake --build build -j
sudo cmake --install build
```

> The `stp/minisat` fork, the one Homebrew packages, compiles with the recent
> compilers as it is; `CMAKE_POLICY_VERSION_MINIMUM` lets CMake 4 accept the
> 2.6 its `CMakeLists.txt` asks for. A MiniSat of the original repository is
> found too: its `minisat/core/SolverTypes.h`, which the recent compilers
> reject, is corrected by SATBlock in a private copy. Point `MINISAT_ROOT` at
> the prefix if it is not `/opt/minisat`.

*On Windows*, vcpkg carries the fork master-keying/minisat, which
`INSTALL.ps1` takes from the manifest:

```powershell
vcpkg install minisat-master-keying:x64-windows
```

### RECORD

[RECORD] is required by (and only by) the `RECORDBinaryKnapsackSolver` of
BinaryKnapsackBlock; the module is built anyway when RECORD is not found, only
without that Solver. RECORD is a single source file, which BinaryKnapsackBlock
compiles itself: nothing has to be built or installed, and only the `source/`
directory of its repository is needed (the repository also holds a large set
of benchmark data). The installer of BinaryKnapsackBlock,
`BinaryKnapsackBlock/tools/install_record.sh`, which `INSTALL.sh` calls,
checks it out, at the commit that the release tarball of SMS++ carries, in
`/opt/record` on Linux and in `/Library/record` on macOS; anywhere else:

```sh
git clone --filter=blob:none --sparse https://gitlab.com/renanfernandofranco/record.git /opt/record
git -C /opt/record sparse-checkout set source
git -C /opt/record checkout --detach 8cfbb6fd2084e1aac4857069a10c565b7b927cd7
```

> RECORD is found in `RECORD_ROOT`, in the environment variable of the same
> name, or in the default path above. It uses POSIX clocks, hence it is not
> available with MSVC.

### COMBO

[COMBO] is required by (and only by) the `COMBOBinaryKnapsackSolver` of
BinaryKnapsackBlock. Its authors distribute it as `combo.c` and `combo.h` for
academic or non-commercial use only, hence no script installs it: whoever may
use it downloads the two files into a directory and points `COMBO_ROOT` at it
(or puts them in `/opt/combo`, or `/Library/combo` on macOS). The module uses
them as they are, but for the type of the products of profits and weights,
which a private copy widens to a 128-bit integer (not available with MSVC),
and for the variables of `combo.c` outside its functions and static in them,
which the copy makes one per thread, so that COMBO runs in several threads
at once.

### Torch

[Torch] (the PyTorch C++ API) is required by (and only by)
BundleSolverML, which BundleSolver builds automatically when Torch is
found. `BundleSolver/tools/install_torch.sh` (`.ps1`, since SMS++ 0.9.0),
which the INSTALL scripts call, takes its latest CPU distribution [see
`deps.tsv`]; `<version>` below is the one you want.
Recommended default paths (the archive unpacks as `libtorch`, renamed
to the version-less `torch` by the scripts):

- macOS: `/Library/torch` (Apple Silicon only, see below);
- Linux: `/opt/torch`;
- Windows: `C:\torch`.

```sh
# Linux
curl -L -O https://download.pytorch.org/libtorch/cpu/libtorch-shared-with-deps-<version>%2Bcpu.zip
sudo unzip -q libtorch-shared-with-deps-<version>%2Bcpu.zip -d /opt
sudo mv /opt/libtorch /opt/torch

# macOS (Apple Silicon)
curl -L -O https://download.pytorch.org/libtorch/cpu/libtorch-macos-arm64-<version>.zip
sudo unzip -q libtorch-macos-arm64-<version>.zip -d /Library
sudo mv /Library/libtorch /Library/torch
```

> **macOS Intel (x86_64):** PyTorch stopped publishing prebuilt libtorch
> for macOS x86_64 after **2.2.2**, so there is no `libtorch-macos-x86_64`
> archive for recent versions. On Intel Macs either skip BSML (Torch is
> optional) or build libtorch from source.

```powershell
# Windows
Invoke-WebRequest -Uri "https://download.pytorch.org/libtorch/cpu/libtorch-win-shared-with-deps-<version>%2Bcpu.zip" -OutFile "C:\torch.zip"
Expand-Archive -Path "C:\torch.zip" -DestinationPath "C:\" -Force
Remove-Item "C:\torch.zip"
Move-Item -Path "C:\libtorch" -Destination "C:\torch"
```

> **Linux note:** if Torch is not found at runtime:
> ```sh
> sudo sh -c "echo '/opt/torch/lib' > /etc/ld.so.conf.d/torch.conf"
> sudo ldconfig
> ```
> `INSTALL.sh` writes this file automatically when run with sudo.
>
> **Windows note:** `INSTALL.ps1` adds `C:\torch\lib` to the system
> `PATH` so that the SMS++ executables can locate the `torch*.dll` files.
> When installing manually, do the same.

### MS-MPI (Windows only)

SDDPBlock+StOpt require an MPI runtime. On Windows that's
[Microsoft MPI](https://www.microsoft.com/en-us/download/details.aspx?id=100593).
`SDDPBlock/tools/install_stopt.ps1`, which `INSTALL.ps1` calls (since
SMS++ 0.9.0), installs the version of the port `msmpi` of vcpkg and
uninstalls any other version automatically, unless `-withoutStopt` leaves
StOpt out: the ports that only SDDPBlock uses
(Boost.MPI, MS-MPI and the libraries of Boost that StOpt needs) are in the
feature `stopt` of `vcpkg.json`.

Manually:

```powershell
# pick up the installer that vcpkg/boost-mpi already downloaded
$installer = (Get-ChildItem "C:\vcpkg\downloads\msmpisetup-*.exe")[0].FullName
Start-Process -FilePath $installer -ArgumentList "-unattend","-force" -Wait
```

## Post-install actions

Once SMS++ and its requirements are in place, the installer scripts also
take care of a few "make it work everywhere" steps. If you installed
things manually, replicate them or your shell / runtime loader will not
find the binaries and shared libraries.

### Updating the dynamic linker (Linux only)

When run as root, `INSTALL.sh` registers each requirement's lib directory
under `/etc/ld.so.conf.d/<name>.conf` and reloads the cache:

```sh
sudo sh -c "echo '${CPLEX_HOME}/lib/x86-64_linux/static_pic' > /etc/ld.so.conf.d/cplex.conf"
sudo sh -c "echo '${GUROBI_ROOT}/linux64/lib'                > /etc/ld.so.conf.d/gurobi.conf"
sudo sh -c "echo '${SCIP_ROOT}/lib'                          > /etc/ld.so.conf.d/scip.conf"
sudo sh -c "echo '${HiGHS_ROOT}/lib'                         > /etc/ld.so.conf.d/highs.conf"
sudo sh -c "echo '${StOpt_ROOT}/lib'                         > /etc/ld.so.conf.d/stopt.conf"
sudo sh -c "echo '${Torch_ROOT}/lib'                         > /etc/ld.so.conf.d/torch.conf"
sudo sh -c "echo '${MINISAT_ROOT}/lib'                       > /etc/ld.so.conf.d/minisat.conf"
sudo sh -c "echo '${SMSPP_ROOT}/lib'                         > /etc/ld.so.conf.d/smspp.conf"
sudo ldconfig
```

Without sudo (e.g. `INSTALL_ROOT=$HOME`) this step is skipped: the installed
programs and libraries of SMS++ find the libraries they link by their
run-time path, which CMake writes at install time.

### Per-shell PATH (Linux / macOS)

`INSTALL.sh` appends one line to the *current user's* shell rc file
(`~/.zshrc` if `$SHELL` ends in `zsh`, `~/.bashrc` otherwise) so that
new shells pick up the SMS++ executables:

```sh
echo "export PATH=\"\$SMSPP_ROOT/bin:\$PATH\"" >> ~/.bashrc   # or ~/.zshrc
```

It writes no `LD_LIBRARY_PATH` (`DYLD_LIBRARY_PATH` on macOS), which the
installed programs do not need [see [the makefiles](Installing-SMS++.md#from-the-source-tree-with-the-makefiles)]. The script also wipes any older
`SMSPP_BIN` / `SMSPP_LIB` line in the same file before appending the new one,
so re-running the installer cleans up the library path that older versions
of it wrote, and against a different `--install-root` cleanly updates the
environment.

To activate the change in the **current** shell, either re-`source` the
rc file or open a new shell:

```sh
source ~/.bashrc   # or ~/.zshrc
```

### System PATH and env vars (Windows)

`INSTALL.ps1` adds by `Add-ToSystemPath` `$SMSPP_ROOT\bin`, the vcpkg
`bin` folder (`$SMSPP_ROOT\build\vcpkg_installed\$TRIPLET\bin`) and the
directories of the DLLs that the installers of the modules write to the
system `PATH` (HKLM), idempotently. `install_milp_backends.ps1` of
MILPSolver walks by `Update-EnvironmentVariables` every machine-scope env
var and rewrites any reference to the original installer path
(`C:\Program Files\IBM\...`, `C:\gurobi<ver>`, `C:\Program
Files\SCIPOptSuite <ver>`) with the version-less destination path
(`C:\IBM\...`, `C:\gurobi`, `C:\Program Files\SCIPOptSuite`).

To refresh the current PowerShell session without logging out, the
script calls `refreshenv` (provided by Chocolatey). When installing
manually:

```powershell
refreshenv          # or: open a new PowerShell
```

### MPI / UCX safe defaults

Several SMS++ binaries (anything that pulls in `SDDPBlock` transitively:
`InvestmentBlock_test`, `investmentblock_solver`, `sddp_solver`, ...) link
`libboost_mpi`/`libmpi` even when they don't actually call `MPI_Init`.
On a fresh Linux/macOS install where Open MPI / UCX are present but no
real transport is available, that can cause the binary to hang at
startup spinning on futex / X11 sockets.

SMS++ ships a static initializer (in `tests/common_utils.cpp` and
`tools/common_utils.cpp`) that pre-seeds three safe defaults before
`main()`:

```sh
UCX_TLS=tcp,self
OMPI_MCA_btl=tcp,self
OMPI_MCA_pml=ob1
```

They use `setenv(name, value, 0)`, i.e. the third argument is "do not
overwrite": HPC users who already export their own `UCX_TLS=mlx5_0:1` or
similar keep full control. **You don't need to do anything**, but if a
binary should ever still hang on startup, exporting the three variables
manually is a safe override:

```sh
export UCX_TLS=tcp,self OMPI_MCA_btl=tcp,self OMPI_MCA_pml=ob1
```

## The test environment

A reference setup of SMS++ and all its requirements is provided in our
[Test Environment]. You can either use it as-is or read its scripts for
inspiration — `smsbuild` can drive either the umbrella or the individual
modules and offers several knobs.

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
