# Recipes of SMS++ for Conan, Spack, Nix, the AUR, MSYS2 and xmake

This directory holds the recipes of the channels that distribute SMS++
besides the four with a repository of their own (the PPA, whose packaging is
[smspp/ppa](https://gitlab.com/smspp/ppa), the
[vcpkg registry](https://gitlab.com/smspp/vcpkg-registry), the Homebrew tap
and the conda-forge feedstock). They follow the design of those four: a
recipe builds the tarball of a release of the umbrella, which carries the
submodules with the version of each, and a module is named by the acronym of
its vcpkg feature and of its Debian package (`ucblock`, `milp`, `sddp`, and
so on). The packages carry the solvers that can be redistributed (HiGHS, SCIP
where the channel has it, and the QP solvers that the channel carries), and
never CPLEX, Gurobi or MOSEK.

    modules.py        the table of the modules, of the tools and of the
                      external dependencies, out of which every recipe is
                      written
    gen_recipes.py    the generator of the recipes from modules.py
    gen_class_map.py  the generator of SMS++/lib/smspp-classes.tsv, the map
                      of the classes of the modules out of their sources,
                      by which the core says how to get a module that is
                      not there, with copies of deps.tsv, packages.tsv
                      and toolchains.tsv; --check <build> checks them in
                      the CI, --tables --check the copies alone
    release.json      the version and the SHA-256 of the tarball that the
                      recipes build
    third_party.py    the sources of third parties that the build fetches
                      (FastFlow, RECORD, PBeFS, ADS), which the tarball
                      carries, and the check and the move of their pins
    tarball.sh        the tarball of a release, made out of a checkout of
                      the umbrella, which the release job publishes, with
                      the pins of the submodules in smspp-pins.tsv
    consumer/         a program that finds UCBlock and MILPSolver by CMake
                      and makes a UCBlock and a HiGHSMILPSolver by the
                      factories, built against each channel by the CI
    conan/            smspp, with netcdf-cxx4, stopt and ablemon, which
                      Conan Center does not carry
    spack/            a Spack repository (namespace smspp) with smspp, stopt,
                      ablemon and highs, which the builtin one does not carry
    nix/              package.nix, stopt.nix and ablemon.nix in the style of
                      nixpkgs, and a flake that builds them
    aur/              the split PKGBUILD of smspp-project and those of stopt
                      and ablemon, with their .SRCINFO
    msys2/            the PKGBUILD of mingw-w64-smspp
    xmake/            an xmake repository with smspp, netcdf-cxx4, stopt
                      and ablemon

## How a module is packaged in each channel

The split is the one of the PPA where the channel splits packages, and
elsewhere the one of vcpkg, i.e., one package with a switch per module, which
brings in the modules it needs:

| Channel | Package | One module | Module switch |
|---|---|---|---|
| Conan | `smspp/<v>` | `-o "smspp/*:sddp=False"` | option `<acr>` |
| Spack | `smspp` | `spack install smspp ~sddp` | variant `<acr>` |
| Nix | `smspp` | `smspp.override { modules = [ "ucblock" ]; }` | `modules` |
| AUR | `libsmspp-<acr>`, `smspp-<tool>`, `smspp-project` | `libsmspp-ucblock` | package |
| MSYS2 | `mingw-w64-<arch>-smspp` | none | none |
| xmake | `smspp` | `{configs = {sddp = false}}` | config `<acr>` |

The AUR package is split as the PPA is (one library package per module, one
command package per tool and the metapackage `smspp-project`), except that,
as usual on Arch, the headers and the CMake configuration of a module are in
its library package. MSYS2 has one package, as most of its C++ libraries do.
Each recipe configures the core with `-DSMSpp_CHANNEL=<channel>`, so that a
program that asks for a class of a module that the package lacks is told the
package of the module, as the record of the channel in `channels.tsv` of the
umbrella says; the core never builds a module inside a package, even with
`SMSpp_RESOLVE=on` [see section 18.8 of the User Manual].
The libraries are shared in all the channels: the classes of a module
register themselves in the factories from static objects, which a static
library loses unless the program takes it with `--whole-archive`. A consumer
finds a module by the CMake configuration that SMS++ installs, e.g.,
`find_package(UCBlock)` and the target `SMS++::UCBlock`, which also keeps the
library at link time, by a source that calls the function of the module (in
xmake, the package lists the libraries in a link group without `--as-needed`
instead).

The externals that a channel carries, and hence the modules and the
backends of its packages, differ somewhat from channel to channel:

| | Conan | Spack | Nix | AUR | MSYS2 | xmake |
|---|---|---|---|---|---|---|
| HiGHS | yes | ours | yes | yes | yes | yes |
| SCIP | option | no | yes | yes | no | no |
| qpOASES | yes | no | yes | no | no | yes |
| ProxQP, OSQP | no | no | yes | no | no | no |
| StOpt (SDDPBlock) | ours | ours | ours | ours | no | ours |
| abLEMON (MCFLemonSolver) | ours | ours | ours | ours | no | ours |
| CaDiCaL, MiniSat (SATBlock) | no | no | yes | yes | no | no |
| libsvm, liblinear (SVMBlock) | libsvm | no | yes | yes | no | libsvm |

where "ours" is a recipe of this directory; that of abLEMON is at least at the
version that has what MCFLemonSolver asks of it (`ABLEMON` in `modules.py`),
and so is the dependency of smspp on it where the channel can say so. A module
whose required dependency is missing is left out of the channel (SDDPBlock and
MCFLemonSolver in MSYS2), while a missing optional one only takes away the
Solvers that wrap it (e.g., SATBlock and SVMBlock are built without their
solvers). OSQP is left out of the AUR package, since the static library of the
Arch package, which MILPSolver prefers, is made of slim LTO objects that a
build without LTO cannot link. SCIP is an option, off by default, in Conan,
whose recipe of SCIP builds the suite from the sources (shared, since the Find
module of MILPSolver links the library of SCIP alone). A recipe turns off the
search of what it does not carry, and points the CMake of the modules to the
externals of its channel (the `<package>_ROOT` variables): the umbrella reads
defaults for them from `extlib/`, several under `/opt`, which might otherwise
be picked up on the machine that builds the package. For the same reason it
turns off the RECORD and COMBO sources of BinaryKnapsackBlock (COMBO is for
non-commercial use only).

## CPLEX, Gurobi and MOSEK

The three solvers are never in a package, since none of them can be
redistributed; the recipes of Conan, Spack and Nix can however build the
backends of MILPSolver against a local installation of each, on request,
for the machine that has it (the libraries then need the solver, and its
licence, at run time):

    conan create packaging/conan/smspp --version X.Y.Z ... \
        -o "smspp/*:with_gurobi=True" -c user.smspp:gurobi_root=/opt/gurobi
    spack install smspp+cplex+gurobi+mosek     # with the externals below
    nix build --impure --expr '... smspp.override { withGurobi = true; }'

Conan has the options `with_cplex`, `with_gurobi` and `with_mosek`, and the
directory of each installation is the configuration
`user.smspp:<solver>_root` (that of `CPLEX_ROOT`, `GUROBI_ROOT` and
`MOSEK_ROOT` in the CMake of the umbrella, e.g., `/opt/ibm/ILOG/CPLEX_Studio`,
`/opt/gurobi` and `/opt/mosek`). Spack has the variants `cplex`, `gurobi` and
`mosek`, on the `cplex` and `gurobi` packages of its builtin repository,
which download nothing, and on the `mosek` package of this repository, which
stands for the installation alone: each is declared as an external in
`packages.yaml`, e.g.,

    packages:
      gurobi:
        buildable: false
        externals:
        - spec: gurobi@13.0.1
          prefix: /opt/gurobi/linux64
      cplex:
        buildable: false
        externals:
        - spec: cplex@22.1.1
          prefix: /opt/ibm/ILOG/CPLEX_Studio
      mosek:
        buildable: false
        externals:
        - spec: mosek@12.0
          prefix: /opt/mosek/12.0

Nix has the arguments `withCplex`, `withGurobi` and `withMosek`: CPLEX and
Gurobi come from the unfree packages of nixpkgs (with `allowUnfree`, and
CPLEX with its installer given as `cplex.releasePath`), unless `localRoots`
gives the directory of a local installation, which MOSEK, not in nixpkgs,
always needs (e.g., `localRoots = { mosek = "/opt/mosek/12.0"; }`, with that
directory among the `extra-sandbox-paths` of Nix). A solver asked for and not
given stops the build with a message that says what is missing, and so does
a solver given where MILPSolver does not find it, instead of a package
without its backend.

## A release

The recipes are written for the release in `release.json`. After the tag of
the umbrella has published the tarball, in a checkout of `develop`

    packaging/gen_recipes.py --release X.Y.Z
    git diff packaging/
    git commit -m "recipes of the release X.Y.Z" packaging/

downloads the tarball, writes its SHA-256 into `release.json` and rewrites
the recipes. Then the channels take the new recipes as follows (the steps
need an account on the channel, and none of them is automated here).

### Conan

Conan Center carries neither netCDF-C++, which the core needs, nor StOpt and
abLEMON.
Its rules also want the libraries of a recipe described as components, while
this one uses the CMake configuration that SMS++ installs. Hence, the recipes
are meant for a remote of the project, the Conan registry of the GitLab
project, out of which the users install SMS++ with the dependencies of Conan
Center. According to the documentation of GitLab
(https://docs.gitlab.com/user/packages/conan_2_repository/), this registry
serves Conan 2 clients on gitlab.com since GitLab 18.3, as a beta "not ready
for production use due to limited functionality"; a remote is per project,
addressed by the numeric ID of the project (15006687 for smspp-project),
package names are lowercase, and every reference carries a user and a
channel (`name/version@user/channel`), which here are `smspp/stable`, also in
the references of `conan/smspp/conanfile.py` to netcdf-cxx4, stopt and
ablemon. I have
not tried an upload, which needs an account; the steps are

    conan remote add smspp \
        https://gitlab.com/api/v4/projects/15006687/packages/conan
    conan remote login smspp <user> -p <token with api scope>
    U="--user smspp --channel stable"
    conan create packaging/conan/netcdf-cxx4 --version 4.3.2 $U --build=missing
    conan create packaging/conan/stopt --version 7.1 $U --build=missing
    conan create packaging/conan/ablemon --version 1.10.0 $U --build=missing
    conan create packaging/conan/smspp --version X.Y.Z $U --build=missing \
        -s compiler.cppstd=20
    conan upload "netcdf-cxx4/*@smspp/stable" "stopt/*@smspp/stable" \
        "ablemon/*@smspp/stable" "smspp/*@smspp/stable" -r smspp -c

The first three are uploaded once, and again only when their versions
change; a user then writes

    conan remote add smspp \
        https://gitlab.com/api/v4/projects/15006687/packages/conan
    conan install --requires=smspp/X.Y.Z@smspp/stable --build=missing \
        -s compiler.cppstd=20

and `find_package(UCBlock)` in the consumer, whose `CMAKE_PREFIX_PATH` is
set by the toolchain of Conan (cf. `conan/smspp/test_package`).

### Spack

The repository can be used as it is from a checkout of the umbrella,

    spack repo add packaging/spack/spack_repo/smspp
    spack install smspp
    spack test run smspp

For the builtin repository of Spack, the four packages go to a fork of
[spack/spack-packages](https://github.com/spack/spack-packages) under
`repos/spack_repo/builtin/packages/` (as `smspp`, `stopt`, `ablemon` and
`highs`), with the maintainer added by `maintainers("<github user>")`; then
`spack style` and `spack audit packages smspp stopt ablemon highs` check
them, and one pull request
proposes them.

### Nix

The flake builds the release with nothing else installed,

    nix build "gitlab:smspp/smspp-project?dir=packaging/nix"
    nix flake check "gitlab:smspp/smspp-project?dir=packaging/nix"

and `nix flake update` in `packaging/nix` moves `flake.lock` to a newer
nixpkgs. For nixpkgs, `stopt.nix`, `ablemon.nix` and `package.nix` go to a
fork of [NixOS/nixpkgs](https://github.com/NixOS/nixpkgs) as
`pkgs/by-name/st/stopt/package.nix`, `pkgs/by-name/ab/ablemon/package.nix`
and `pkgs/by-name/sm/smspp/package.nix`,
with the maintainer added to `maintainers/maintainer-list.nix` and to their
`meta.maintainers`; they are formatted by `nixfmt` and built by `nix-build -A
smspp` before the pull request.

### AUR

The three packages are git repositories of the AUR, pushed from an account
with an SSH key, `stopt` and `ablemon` first, since `smspp-project` builds on
them:

    git clone ssh://aur@aur.archlinux.org/stopt.git
    cp packaging/aur/stopt/{PKGBUILD,.SRCINFO} stopt/
    (cd stopt && git add PKGBUILD .SRCINFO && git commit -m "X.Y" && git push)

and the same with `ablemon` and then `smspp-project`. The `.SRCINFO` is
written by the generator, the same file that `makepkg --printsrcinfo` writes
on Arch.
`liblinear` is in the AUR too, and an AUR helper usually builds it first.

### MSYS2

The PKGBUILD goes to a fork of
[msys2/MINGW-packages](https://github.com/msys2/MINGW-packages) as
`mingw-w64-smspp/PKGBUILD`, in a pull request, whose CI builds it for the
environments of `mingw_arch`. The sources build with MinGW: the core includes
`<atomic>` where it uses `std::atomic_flag` (`Observer.h`, `Solver.h`), which
the libc++ of the `clang64` and `clangarm64` environments does not include on
its behalf, and `SMS++/cmake/FastFlow.cmake` patches the Windows layer of
FastFlow, which ThermalUnitDPSolver of UCBlock and SVMBlock include and which
is written for MSVC (`ff/platforms/liblfds.h` has no branch for MinGW, and
`platform.h` redefines what MinGW already has), so that under MinGW it takes
the branch of Linux (`FF_SMSPP_MINGW`). The jobs `windows-msys2` of
`.github/workflows/platforms.yml` run `INSTALL.ps1 -toolchain ucrt64` and
`clang64`, which hand over to `INSTALL.sh` in a shell of MSYS2, and then
build the tests by CMake and every module by the makefiles, on the packages
of MSYS2 and on what the installers of the modules build (the open-source QP
solvers, Clarabel, abLEMON, RECORD); the `msys2` column of `packages.tsv`,
which names those installers too, gives the dependencies of the PKGBUILD. The
Find module of the core looks for the library of netCDF-C++ of MSYS2 by both
its names, `netcdf_c++4` and `netcdf-cxx4`.

### xmake

From a checkout of the umbrella the repository can be used as it is,

    xrepo add-repo smspp <checkout>/packaging/xmake
    xrepo install smspp

or with `add_repositories("smspp <checkout>/packaging/xmake")` in the
`xmake.lua` of a project. For
[xmake-repo](https://github.com/xmake-io/xmake-repo) the four directories of
`xmake/packages` go to a fork, on the branch `dev`, in a pull request whose CI
builds them on its platforms; `netcdf-cxx4`, `stopt` and `ablemon` can also
be proposed first, by themselves.

## A new module

`init.sh --umbrella` of the ModuleTemplate adds the row of a new module to
`MODULES` in `modules.py` and runs `gen_recipes.py`; a new tool is one row of
`TOOLS`, written by hand, with in `TOOL_LINKS` the modules that it links only
when the build has them. The external dependencies of the module are also
left to the hand. An external is named in `modules.py` by an abstract name
(e.g., `highs` or `stopt`), which goes into the required or the optional
list of the row; a new one is mapped to its package in each channel, i.e.,
in its record of `packages.tsv` of the umbrella, whose columns `aur` and
`msys2` `gen_recipes.py` reads, and in the table of the externals
of `conan/smspp/conanfile.py`, `spack/.../smspp/package.py`,
`nix/package.nix` and `xmake/packages/s/smspp/xmake.lua` (and in
`CMAKE_NAME` and `ROOT_VAR` of `modules.py` when a Find module of SMS++ looks
for it). A module, or a class, that is new is also put in the map of the
classes by `gen_class_map.py`, whose output the workflow `Class map`
proposes to SMS++ by a merge request once the module is pinned
[see `ci/class-map`].

## The third parties and their pins

Every source that the build, a recipe or an installer fetches has a record
in `deps.tsv` of the umbrella, whose fallback is the release (or, for a
source with no release, the commit) at which the other places pin it:
`modules.py`, the `cmake/` of the modules that fetch it, the ports of the
vcpkg registry and `vcpkg.json`. `third_party.py` reads the sources from
`deps.tsv` and knows their places, and

    third_party.py check
    third_party.py bump <source> [<ref>] [--dry-run]
    third_party.py places

the first checks, with no network, that the places of each source agree
with its record of `deps.tsv`, and exits with 1 if they do not (the job
`third_party` runs it); the second moves the record and all the places of
one source to `<ref>`, by default to the head of its branch
or to its latest release (an archive with no repository, as those of SCIP,
MOSEK and Gurobi, only to the `<ref>` given), with the hashes of the new
archives, the new version of a vcpkg port in the versions of the registry,
and the recipes written again. It commits nothing and says which
repositories (the umbrella, the submodules) have to; `--dry-run` reads
only the refs and says what it would write. The commit of ADS is the one
that PBeFS pins, which `check` reads from a clone of PBeFS (`--pbefs`, by
default `../PBeFS` next to the umbrella) and which `bump pbefs` follows.
`places` lists the places of each source, for the weekly `deps bump`,
which moves by `bump` the sources whose places are all in the umbrella.

## How the recipes are tested

The pipeline of the umbrella builds the recipes from the tarball of the
commit, before a release names them. The job `packaging:tarball` makes the
tarball by `tarball.sh`, as the release job does, with the version of
`release.json`, and keeps it as `dist/X.Y.Z/smspp-project-X.Y.Z.tar.gz`;
then it writes the recipes for it by

    gen_recipes.py --tarball dist/X.Y.Z/smspp-project-X.Y.Z.tar.gz \
        --modules ucblock,milp,mcfclass

i.e., with its SHA-256 and the address `file://` of its directory (which is
the same in all the jobs of the pipeline), and with the PKGBUILDs restricted
to those modules and to the ones they need. Each of the jobs below takes the
tarball and the recipes and builds the package of one channel with the
modules of the variable `SMSPP_PKG_MODULES` (the three above, which bring in
the core and MCFBlock, and the tools). It then builds `consumer` against the
package and runs it, and solves the example of the Unit Commitment tool with
HiGHS, whose upper bound has to be the known one:

- `packaging:spack`, on Ubuntu 24.04: `spack install smspp ~<the others>`,
  with the compiler, CMake, Boost, Eigen and netCDF of Ubuntu as externals,
  then `spack test run smspp`;
- `packaging:conan`, on Ubuntu 24.04: `conan create` of netcdf-cxx4 and of
  smspp with `-o "smspp/*:<the others>=False"`, which runs `test_package`;
- `packaging:nix`, on nixos/nix: `nix-build nix/ci.nix`, i.e., the package
  on the nixpkgs of `flake.lock` and the consumer;
- `packaging:aur`, on archlinux:base-devel: `makepkg` of the split package
  as a user, `namcap` and `pacman -U`;
- `packaging:xmake`, on Ubuntu 24.04: a project with `add_repositories` of
  `xmake/` and `add_requires("smspp")`;
- `packaging:vcpkg`, on Ubuntu 24.04: `vcpkg install smspp[core,tools,...]`
  on the triplet `x64-linux-dynamic` (the libraries being shared, as in
  the other channels), with the ports of `vcpkg-registry` as overlays and
  the tarball in the downloads of vcpkg;
- `packaging:homebrew`, on macOS 15: the formula of the tap with the
  tarball as its source, `brew install --build-from-source` and `brew test`
  (with every module, since the formula has no option).

The dependencies come from the binaries of the channel where it has them (Nix,
Arch, Homebrew); Conan, xmake and vcpkg build the others, which the cache of
the job keeps for the next pipelines. The jobs run when a push or a merge
request touches `packaging/`, the `CMakeLists.txt` of the umbrella or the
gitlink of `vcpkg-registry`, and in any pipeline with the variable `PACKAGING`
set to `1`. Hence, they are run by hand from Build > Pipelines > Run pipeline,
on the branch to check, with `PACKAGING` and the value `1` (and periodically
by a schedule with that variable); a branch with an open merge request is
checked by the pipeline of the latter. MSYS2 is not built here, since its
PKGBUILD is built by the CI of MINGW-packages, while the sources are built
with MinGW by `platforms.yml` [see the section MSYS2]. Neither are the PPA and
the conda-forge feedstock: the pipeline of the PPA makes the signed source
package, which Launchpad then builds, and the feedstock is built by the CI of
conda-forge.

## How the recipes were tried

I have built the recipes, the MSYS2 one excepted, on Linux x86_64, out of a
tarball made from `develop` as the release job makes it (hence the version
0.7.99 in `release.json`), with `gen_recipes.py --url-base` pointing to a local
copy of it. Conan was tried by `conan create` and its test package, Spack by
`spack install` and `spack test run`, Nix by `nix build` of the package and of
the check of the flake, and xmake by `xmake require` and a consumer project.
The AUR packages were built by `makepkg` in an Arch container, then installed,
and their tools solved the examples installed with them. A consumer that finds
UCBlock and MILPSolver by CMake and makes a `UCBlock` and a `HiGHSMILPSolver`
by the factories (`consumer`) was built against each channel. The options
of the solvers that are not redistributable were tried with the local
installations of CPLEX 22.1.1, Gurobi 13.0.1 and MOSEK 11.0 (in Conan and Spack
all three, in Nix Gurobi from nixpkgs and MOSEK from its directory), and
without them, where the build stops with the messages above. Of the MSYS2
recipe, `makepkg --printsrcinfo` reads the PKGBUILD, and a cross build on Linux
with its options (llvm-mingw, the `clang64` packages of MSYS2 as the sysroot,
and wine to run the generators and the tools) stopped on the `<atomic>`
and on the layer of FastFlow of the section MSYS2, since corrected; with
them worked around, the core and 21 of the 23 modules of the recipe built
(all but UCBlock and SVMBlock), and the min-cost flow tool solved its example
under wine.
