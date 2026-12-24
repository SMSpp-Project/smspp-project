If you are new to SMS++ and you are looking for a zero-waste way to install
all dependencies in the default locations, we suggest using the ad-hoc
[INSTALL](#one-shot-install-scripts) files (Bash for Linux/macOS, PowerShell
for Windows).

If you instead want to install SMS++ manually, step by step (e.g. to use
existing pre-installed dependencies, customise paths, or just understand
what the scripts do), follow this guide.

[[_TOC_]]

## Installing a package instead of building

SMS++ is also distributed as ready-made packages, which is the quickest way
to *use* it, as opposed to developing it:

| Where | What it gives | How |
|-------|---------------|-----|
| [PPA of the project](https://launchpad.net/~smspp-project/+archive/ubuntu/smspp) | one package per module and per tool, on Ubuntu | `sudo add-apt-repository ppa:smspp-project/smspp` and then `sudo apt install smspp-project` |
| [conda-forge](https://anaconda.org/conda-forge/smspp-project) | the libraries and the command-line tools, on Linux, macOS and Windows | `conda install -c conda-forge smspp-project` |
| [tap of the project](https://github.com/SMSpp-Project/homebrew-smspp) | the whole framework in one keg, on macOS and on Linux | `brew tap SMSpp-Project/smspp` and then `brew install smspp` |
| [SMS++ vcpkg registry](Using-SMS++-with-vcpkg) | the libraries as a vcpkg port, one feature per module, for a project that consumes them | `vcpkg install "smspp[core,ucblock,milp]"` |

In one glance:

```sh
sudo add-apt-repository ppa:smspp-project/smspp   # Ubuntu
sudo apt install smspp-project                    # or smspp-ucblock, libsmspp-mcf-dev, ...

conda install -c conda-forge smspp-project        # Linux, macOS, Windows

brew tap SMSpp-Project/smspp                      # macOS, Linux
brew install smspp

vcpkg install "smspp[core,ucblock,milp]"          # from the sources, one feature per module
```

Every package carries the version of its module, which is the git tag of its
repository: a release of the umbrella tags every module, publishes the source
tarball and updates the vcpkg port by itself. The vcpkg port is not in the
default registry of vcpkg but in the
[SMS++ vcpkg registry](https://gitlab.com/smspp/vcpkg-registry), whose README
shows how a project routes `smspp` (and its dependencies `stopt`, `ablemon`,
`cadical`, `daqp`, `piqp`, `qpmad` and `quadprog`) to it.

### Other channels

The umbrella also holds, in
[`packaging/`](https://gitlab.com/smspp/smspp-project/-/tree/develop/packaging),
the recipes of six more channels, written out of the same table of the
modules and of their dependencies as the four packages above:

| Channel | Package | Install | One module |
|---------|---------|---------|------------|
| [AUR](https://aur.archlinux.org) | `libsmspp-<acronym>`, `smspp-<tool>`, `smspp-project` | `yay -S smspp-project` | `yay -S libsmspp-ucblock` |
| Conan remote of the project | `smspp/<version>@smspp/stable` | `conan remote add smspp https://gitlab.com/api/v4/projects/15006687/packages/conan` and then `conan install --requires=smspp/<version>@smspp/stable --build=missing -s compiler.cppstd=20` | an option, e.g., `-o "smspp/*:sddp=False"` |
| Spack | `smspp` | `spack repo add <smspp-project>/packaging/spack/spack_repo/smspp` and then `spack install smspp` | a variant, e.g., `spack install smspp ~sddp` |
| Nix | `smspp` | `nix build "gitlab:smspp/smspp-project?dir=packaging/nix"` | `smspp.override { modules = [ "ucblock" ]; }` |
| MSYS2 | `mingw-w64-<arch>-smspp` | `pacman -S mingw-w64-ucrt-x86_64-smspp` | none |
| xmake | `smspp` | `xrepo add-repo smspp <smspp-project>/packaging/xmake` and then `xrepo install smspp` | a config, e.g., `{configs = {sddp = false}}` |

where `<smspp-project>` is a checkout of the umbrella. A recipe builds the
source tarball of a release, and none of these six is published yet: the AUR
and the Conan remote of the project hold no package, MSYS2 has no package of
SMS++ in its repository, and the recipes of Spack, Nix and xmake are not yet
written for a released tarball. What each channel carries (the modules, and
the open-source backends of MILPSolver, which differ somewhat from channel to
channel) is in
[`packaging/README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packaging/README.md).

### One package per module

On the PPA, and on conda-forge once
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
so `ucblock_solver` and its fellows work out of the box, with no `-S` or `-B`:

```sh
ucblock_solver /usr/share/SMS++_tools/ucblock_solver/examples/Bus_Test.nc4
```

> **Note:** CPLEX, Gurobi and MOSEK are not redistributable, and SCIP is not
> in every channel, so in these packages the MILP Solvers carry the HiGHS,
> DAQP and qpOASES backends (the vcpkg port also ProxQP, PIQP, OSQP and
> qpmad); a build against the others is still the one of the sources, which
> the rest of this guide is about. Similarly, the Solvers of SATBlock carry
> CaDiCaL alone, and none on Windows, where CaDiCaL does not build: MiniSat,
> whose stp/minisat code no package manager but Homebrew distributes (Debian
> and Ubuntu carry the older one of minisat.se, and vcpkg the fork
> master-keying/minisat, which `INSTALL.ps1` uses), comes with a build from
> the sources. BinaryKnapsackBlock is packaged without the Solvers that hand
> its core to RECORD and to COMBO, which are built from the sources when
> these are found (RECORD, which `INSTALL.sh` checks out, in `RECORD_ROOT`,
> and COMBO, which is for academic or non-commercial use only and comes with
> no installer, in `COMBO_ROOT`) [see [BinaryKnapsackBlock](#requirements)].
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
> `install_fast_downward.ps1` on Windows). The installation scripts below call
> these installers of the modules, and those of MILPSolver, SATBlock,
> BinaryKnapsackBlock, SDDPBlock and MCFLemonSolver [see [the one-shot
> scripts](#one-shot-install-scripts)], taking them from the clone of SMS++ at
> the commits it pins, or, with `--without-smspp` and no clone, from the
> `develop` of the module; every one of them takes the same arguments
> (`--prefix`, `--version`, `--jobs`, `--system`, `--env-file`, `--backend`).

If you want to build SMS++ yourself, keep reading.

## One-shot install scripts

On Linux, `INSTALL.sh` supports Debian, Ubuntu and their derivatives (Linux
Mint, Pop!_OS, ...), which it recognizes by the `ID_LIKE` of
`/etc/os-release`; on other distributions it stops before installing anything.
`INSTALL.ps1` does the same on Windows. The two scripts have the same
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
| `appleclang` | macOS | the Clang of Xcode | Homebrew | the tap of the project |
| `msvc` | Windows | MSVC of Visual Studio 2022 or later | vcpkg, Chocolatey | none |

The toolchain is the one of `--toolchain=<toolchain>` (`-toolchain
<toolchain>`), else the one of `SMSPP_TOOLCHAIN` in the environment, else,
on a terminal and out of a CI, the one chosen from a menu of those of the
system, else the first of them. Each toolchain is a record of
[`toolchains.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/toolchains.tsv),
and how each package manager gives each dependency (its packages, the
installer of the module that installs it, or none, and then the modules that
are turned off) is a record of
[`packages.tsv`](https://gitlab.com/smspp/smspp-project/-/blob/develop/packages.tsv),
which both scripts read.

`--method=build` (the default) builds the dependencies and SMS++, as the rest
of this page says; `--method=package` installs the binary package of SMS++
of the channel of the toolchain [see
[Installing a package instead of building](#installing-a-package-instead-of-building)]
and builds nothing. `--dry-run` (`-dryRun`) prints what a run would install
and how it would configure SMS++, installing nothing, and `--help` (`-help`)
prints the options. An argument that is none of the options stops the
scripts, as does an option that has no meaning for the toolchain or for the
method (e.g., `--latest-build-tools` with `INSTALL.sh`, or a
`--without-<dependency>` with `--method=package`).

### Without cloning the repository

```powershell
# Windows (from a PowerShell as administrator)
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
& ([scriptblock]::Create((New-Object System.Net.WebClient).DownloadString('https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.ps1'))) -installRoot <your-custom-path>
```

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
On Linux each dependency already present under `/opt` is still reused in
place, and only the missing ones are installed under `$HOME`. Passing an
explicit `--install-root=<path>` installs everything there directly, without
probing the default location.

### Skipping individual dependencies

To exclude one or more dependencies, append the matching flags from the
table below. A dependency that the manager of the toolchain does not have
(e.g., PIPS-IPM++, HPIPM, PERMON, CaDiCaL and RECORD with `msvc`) is not
installed, and its switch is implied; one that a module needs turns that
module off (StOpt `SDDPBlock`, abLEMON `MCFLemonSolver`).

| Unix               | Windows           | Description                              |
|--------------------|-------------------|------------------------------------------|
| `--toolchain=<t>`  | `-toolchain <t>`  | the toolchain [see above]                |
| `--method=build\|package` | `-method build\|package` | build, or install the package of SMS++ |
| `--install-root=<d>` | `-installRoot <d>` | the root of the installation          |
| `--jobs=<n>`       | `-jobs <n>`       | the parallel jobs of the builds (`MAX_JOBS` by default) |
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

The back-ends of MILPSolver but CPLEX (Gurobi, MOSEK, SCIP, HiGHS,
PIPS-IPM++, DAQP, qpOASES, ProxSuite, PIQP, OSQP, qpmad, HPIPM, PERMON,
quadprog and Clarabel) are installed by the installer of MILPSolver,
`MILPSolver/tools/install_milp_backends.sh`, which `INSTALL.sh` calls once
per back-end not skipped by the options above, with the directory under the
installation root as its prefix; on Windows, `install_milp_backends.ps1`
installs Gurobi, MOSEK, SCIP and Clarabel in the same way for
`INSTALL.ps1`. It can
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
`-cplexInstaller <path>` on Windows. If no installer is provided, CPLEX is
skipped and the build proceeds with the other solvers.

MOSEK is not redistributable either, but its archives can be downloaded
freely: the scripts install its latest release within the major version
of its record in `deps.tsv` (except on macOS x86_64, for which MOSEK 12
has no build), and using it requires a license of your own,
free for academic use, put in `~/mosek/mosek.lic`
(`%USERPROFILE%\mosek\mosek.lic` on Windows) or pointed to by the
`MOSEKLM_LICENSE_FILE` environment variable.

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
> cargo, Rust being installed if needed) are instead installed by
> `INSTALL.ps1` outside of vcpkg (Gurobi, MOSEK, SCIP and Clarabel by the
> installer of MILPSolver).
> quadprog is under the GPL, so that a MILPSolver built with it is too.
>
> `INSTALL.ps1` rewrites the `"builtin-baseline"` field of `vcpkg.json`
> to the commit of `C:\vcpkg`, which it pulls first, so that the ports are
> the latest; `-vcpkgBaseline <commit>` writes that commit instead, and the
> field is put back before the next pull of the clone of SMS++.

Example:

```sh
sudo ./INSTALL.sh --install-root=<path> --without-cplex --without-gurobi
```

```powershell
.\INSTALL.ps1 -installRoot <path> -withoutCplex -withoutGurobi
```

### Inside an existing clone

```powershell
# Windows (PowerShell as administrator)
.\INSTALL.ps1
```

```sh
# Linux
sudo ./INSTALL.sh

# macOS
./INSTALL.sh
```

If you need more detail on what those scripts do — or you want to install
SMS++ manually, hand-picking the requirements — keep reading.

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
to run `ccmake` interactively. If you prefer [Clang]:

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
   then follow the *Debian/Ubuntu* part of this guide.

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
   [MSYS2](https://www.msys2.org), install the compiler and the dependencies
   from its packages:
    ```sh
    pacman -S make git mingw-w64-ucrt-x86_64-{gcc,cmake,ninja,pkgconf} \
        mingw-w64-ucrt-x86_64-{boost,eigen3,netcdf,netcdf-cxx,highs}
    ```
   (`clang` and the prefix `mingw-w64-clang-x86_64-` in CLANG64), then build
   with CMake and Ninja or with the makefiles, in the latter case setting
   each `<lib>_ROOT` of `extlib/makefile-paths` to the output of
   `cygpath -m "$MINGW_PREFIX"`.
   SDDPBlock and MCFLemonSolver are left out, since StOpt and LEMON have no
   package in MSYS2.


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
    - [SCIP] (minimum 7.0.0, at most 9.x)
      together with [PaPILO](https://github.com/scipopt/papilo) and TBB
    - [HiGHS] (minimum 1.8.0, or **1.14** for the HiPO interior-point
      solver, the only HiGHS solver able to handle convex QPs reliably;
      INSTALL scripts build it with `FAST_BUILD=ON` and `HIPO=ON`)
    - [MOSEK](https://www.mosek.com) (minimum 11.0.1), with a license of
      its own
      [see [the options of the scripts](#skipping-individual-dependencies)].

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
  Clarabel, ProxQP (ProxSuite), PIQP, OSQP, qpmad, quadprog and HPIPM (with
  BLASFEO). The [README of MILPSolver](https://gitlab.com/smspp/milpsolver)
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
> message (or let `INSTALL.ps1` handle MS-MPI version pinning, see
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

Install CPLEX using IBM's installer, which you provide yourself. The INSTALL
scripts can run it for you when pointed at it with `--cplex-installer=<path>`
(`-cplexInstaller <path>` on Windows). Recommended default paths:
- macOS: `/Applications/CPLEX_Studio<ver>` (the script moves it under
  `${INSTALL_ROOT}/CPLEX_Studio`);
- Linux: `/opt/ibm/ILOG/CPLEX_Studio<ver>`;
- Windows: `C:\IBM\ILOG\CPLEX_Studio<ver>` (space-free path **strongly
  recommended**).

> **Windows note:** the IBM installer defaults to
> `C:\Program Files\IBM\...`. `INSTALL.ps1` moves the install under
> `C:\IBM\ILOG\CPLEX_Studio` (space-free) and then walks every system
> environment variable rewriting any reference to the old path via
> `Update-EnvironmentVariables`. When installing manually, do the same
> rename + update `PATH` so that SMS++ at
> runtime can locate `cplex<ver>.dll`.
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
> **Windows note:** as `INSTALL.ps1` does for CPLEX,
> `install_milp_backends.ps1` of MILPSolver renames the installed folder to
> a version-less path (`C:\gurobi`) and patches every system environment
> variable that referenced the old version-suffixed one
> (`Update-EnvironmentVariables`). When installing manually, do the same.
>
> **macOS note:** if you install GUROBI somewhere other than
> `/Library/gurobi<ver>`, the dylib's install name and signature must be
> patched, as the installer of MILPSolver does:
> ```sh
> GUROBI_HOME=<gurobi-dir>
> GUROBI_LIB_DIR=$(ls -bd1 $GUROBI_HOME/lib | tail -n1)
> GUROBI_VERSION=$(ls $GUROBI_LIB_DIR | grep -E '^libgurobi[0-9]+\.dylib$' \
>                  | sed -E 's/^libgurobi([0-9]+)\.dylib$/\1/' | head -n1)
> install_name_tool -id "$GUROBI_LIB_DIR/libgurobi$GUROBI_VERSION.dylib" \
>                       "$GUROBI_LIB_DIR/libgurobi$GUROBI_VERSION.dylib"
> codesign -s - -f "$GUROBI_LIB_DIR/libgurobi$GUROBI_VERSION.dylib"
> ```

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

# then SCIP with TBB + OpenMP enabled, pointing at PaPILO
cmake -S scip-<ver> -B scip-<ver>/build \
      -DCMAKE_INSTALL_PREFIX=/opt/scip \
      -DAUTOBUILD=ON -DZIMPL=OFF \
      -DPAPILO_DIR=/opt/scip/papilo \
      -DTBB=ON -DOPENMP=ON -Wno-dev
cmake --build scip-<ver>/build -j$(nproc)
sudo cmake --install scip-<ver>/build
```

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
does.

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
which a private copy widens to a 128-bit integer (not available with MSVC).

### Torch

[Torch] (the PyTorch C++ API) is required by (and only by)
BundleSolverML, which BundleSolver builds automatically when Torch is
found. The INSTALL scripts take its latest CPU distribution [see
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
`INSTALL.ps1` installs the version of the port `msmpi` of vcpkg and
uninstalls any other version automatically (see `Ensure-MsMpiVersion`).

Manually:

```powershell
# pick up the installer that vcpkg/boost-mpi already downloaded
$installer = (Get-ChildItem "C:\vcpkg\downloads\msmpisetup-*.exe")[0].FullName
Start-Process -FilePath $installer -ArgumentList "-unattend","-force" -Wait
```

## SMS++

Two paths, depending on how many modules you need:

- use the **umbrella** to fetch multiple modules at once;
- fetch, build and install modules **individually**.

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

3. *Optional, makefile-based builds:* if you installed the requirements
   to non-default paths, override them in `extlib/makefile-paths` (this
   file is `.gitignore`-d). Same for
   `MCFClassSolver/MCFClass/extlib/makefile-paths`. `INSTALL.sh` generates
   these automatically when `--install-root` is non-default. Example:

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

4. Configure with CMake:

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

5. If you want to enable/disable individual `BUILD_*` flags interactively,
   run `ccmake` (Linux/macOS) or `cmake-gui` (Windows) on the build dir:

   ```sh
   cd build
   ccmake ..        # Linux/macOS
   cmake-gui .      # Windows
   ```

   `INSTALL.sh`/`INSTALL.ps1` do this automatically if a TTY is attached
   and `cmake-gui` is available.

6. Build and install:

   ```sh
   # Linux / macOS
   cmake --build build -j$(nproc)
   sudo cmake --install build         # optional

   # Windows
   cmake --build build --config Release -j $env:NUMBER_OF_PROCESSORS
   cmake --install build --config Release
   ```

Alternatively, the modules can be built by their makefiles, as described in
[Build with the makefiles](#build-with-the-makefiles).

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

### Build with the makefiles

All the modules, starting with the core, also come with hand-written
makefiles. These compile in the source tree, rather than in a build directory
as CMake does, and are therefore perhaps better suited to developing and
testing new code, whereby CMake is better suited to compile-and-forget
installations. The makefiles find the external libraries through the same
`*_ROOT` values as CMake, i.e., those of `extlib/makefile-default-paths-*` for
the OS at hand, which `extlib/makefile-paths` (if present) overrides [see
[Location of external libraries](Customize-the-Configuration#location-of-external-libraries)].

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

### Build modules individually

Repeat the following for each module (example: the [SMS++ core library]):

```sh
git clone -b develop https://gitlab.com/smspp/smspp.git
cd smspp
cmake -S . -B build
cmake --build build -j$(nproc)
sudo cmake --install build           # required for other modules to find it
```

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
> On Windows, `$env:NUMBER_OF_PROCESSORS` plays the same role.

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
installed programs do not need [see [Build with the
makefiles](#build-with-the-makefiles)]. The script also wipes any older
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

`INSTALL.ps1` uses two helpers:

- `Add-ToSystemPath` adds `$SMSPP_ROOT\bin` and the vcpkg `bin` folder
  (`$SMSPP_ROOT\build\vcpkg_installed\$TRIPLET\bin`) to the system `PATH`
  (HKLM), idempotently;
- `Update-EnvironmentVariables` walks every machine-scope env var and
  rewrites any reference to the original installer path
  (`C:\Program Files\IBM\...`) with the version-less destination path
  (`C:\IBM\...`); `install_milp_backends.ps1` of MILPSolver does the same
  for `C:\gurobi<ver>` and `C:\Program Files\SCIPOptSuite <ver>`
  (`C:\gurobi`, `C:\Program Files\SCIPOptSuite`).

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

The [Troubleshooting](Troubleshooting) page collects solutions to the most
common build and configuration problems; for build options (build type, module
flags, library paths) see [Customize the configuration](Customize-the-Configuration).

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
