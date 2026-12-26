#!/bin/bash

# -----------------------------------------------------------------------------
# SYNOPSIS
#     INSTALL.sh [--toolchain=<toolchain>] [--method=build|package]
#                [--install-root=<dir>] [--jobs=<n>] [--cplex-installer=<file>]
#                [--without-<dependency>]... [--with-<dependency>]...
#                [--without-smspp] [--with-experiments] [--dry-run] [--help]
#
#     Installs SMS++ and all its dependencies on Linux (Debian, Ubuntu and
#     their derivatives), macOS and Windows, in a shell of MSYS2 (UCRT64 or
#     CLANG64): it clones the smspp-project repositories, if they are not
#     there, and builds and installs them.
#
# OPTIONS
#     --toolchain=<toolchain>  the toolchain, a record of toolchains.tsv for
#                              this system (gcc or clang on Linux,
#                              appleclang on macOS, the first being the
#                              default, and in MSYS2 that of the shell,
#                              ucrt64 or clang64); without it,
#                              SMSPP_TOOLCHAIN in the environment, else,
#                              on a terminal, the one chosen from a menu of
#                              those of the system, else the first of them
#     --method=build|package   build (the default) builds the dependencies
#                              and SMS++; package installs the binary
#                              package of SMS++ of the channel of the
#                              toolchain (the PPA on Ubuntu, the tap of
#                              Homebrew on macOS), and builds nothing
#     --install-root=<dir>     where the dependencies and SMS++ (in
#                              <dir>/smspp-project) are installed; by default
#                              /opt (run by sudo) or $HOME on Linux,
#                              /Library (with sudo) or $HOME on macOS
#     --jobs=<n>               the parallel jobs of the builds, by default
#                              MAX_JOBS in the environment, else the
#                              processors, as many as the memory allows
#     --cplex-installer=<file> the installer of IBM ILOG CPLEX Optimization
#                              Studio, which is never downloaded
#     --without-<dependency>   skips a dependency, one of those that --help
#                              lists after this text
#     --with-<dependency>      installs a dependency that is not installed
#                              otherwise, i.e., PERMON (and PETSc, which is
#                              large and is built from its sources)
#     --without-smspp          installs the dependencies only
#     --with-experiments       also fetches and builds the private submodule
#                              experiments, which needs access to its
#                              repository; without it the script never
#                              touches that submodule
#     --dry-run                prints what the script would install and how
#                              it would configure SMS++, and stops
#     --help                   prints this text and stops
#
#     The options of INSTALL.ps1 that only Windows has (--vcpkg-baseline,
#     --latest-build-tools, --without-defender-exclusions) are refused, as
#     is an option that has no meaning for the toolchain or the method
#     chosen (e.g., --without-<dependency> with --method=package), or an
#     argument that is none of these. --without-lemon (the old name of
#     --without-ablemon), --with-quadprog (quadprog is installed by default)
#     and --without-coinor (nothing needs COIN-OR) are accepted for the
#     scripts that pass them.
#
# DESCRIPTION
#     The toolchain (the compilers, the generator of CMake, and the package
#     manager of the libraries) is a record of toolchains.tsv, and how each
#     dependency is installed with that manager is a record of packages.tsv,
#     both next to this script: only the programs and the libraries of the
#     toolchain chosen are installed, by its manager those it has, and by
#     the installers in the tools of the modules (CSPBlock, PlanningBlock,
#     MILPSolver, SATBlock, BinaryKnapsackBlock, SDDPBlock, MCFLemonSolver)
#     the others [see run_module_installer], taken from the clone of SMS++,
#     which is made before them, or from the develop of the modules with
#     --without-smspp; CPLEX and Torch are installed by this script. With
#     clang, SMS++ and the dependencies that the installers build are built
#     by Ninja with Clang, on the libstdc++ of GCC, and the C++20 modules of
#     SMS++ are built where the check of SMS++/cmake/CheckModule.cmake says
#     they can be. In a shell of MSYS2 (which INSTALL.ps1 -toolchain ucrt64
#     or clang64 opens, after installing MSYS2 if it is not there) the
#     toolchain is that of the environment of the shell, its packages are
#     installed by pacman with no sudo, the dependencies go under /opt of
#     MSYS2 by default, and those that have only a build of Windows
#     (Gurobi, MOSEK, SCIP, the MiniZinc bundle) are installed by the
#     installers in PowerShell of their modules, which those in bash run.
#
#     Skipping a dependency that an SMS++ module needs disables that module,
#     as packages.tsv says, so that its configuration does not fail looking
#     for a missing library (e.g., --without-stopt disables SDDPBlock,
#     --without-ablemon MCFLemonSolver), while a module that uses one only
#     if it finds it does without it: the back-ends of MILPSolver, CaDiCaL
#     and MiniSat of SATBlock, RECORD of BinaryKnapsackBlock, the MiniZinc
#     bundle of the FlatZincCSPSolver of CSPBlock, and Fast Downward of the
#     FastDownwardSolver of PlanningBlock. quadprog is under the GPL, so that
#     a MILPSolver built with it is too. COMBO, which BinaryKnapsackBlock can
#     also use, is for academic or non-commercial use only and is not
#     installed: whoever has its combo.c and combo.h gives their directory as
#     COMBO_ROOT.
#
#     The script is made of the sections of INSTALL.ps1, in the same order:
#     (1) the options, (2) the helpers of the installations, (3) those of
#     deps.tsv and (4) those of the tables, (5) the system and the
#     toolchain, (6) the bootstrap of the toolchain, (7) the packages of its
#     manager, (8) CPLEX and Torch, (9) the clone of SMS++, (10) the
#     dependencies that the modules install, (11) SMS++, (12) the
#     environment.
#
# AUTHOR
#     Donato Meoli
#
# EXAMPLES
#     Inside the cloned repository:
#
#         sudo ./INSTALL.sh --install-root=<dir> --without-<dependency>
#
#     Without a clone of the SMS++ repository, by curl or by wget:
#
#         curl -s https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh |
#             sudo bash -s -- --install-root=<dir> --without-<dependency>
#         wget -qO- https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh |
#             sudo bash -s -- --install-root=<dir> --without-<dependency>
#
#     On macOS all of them run **without** sudo.
#
# -----------------------------------------------------------------------------

# ----- 1. the options --------------------------------------------------------

# The defaults; install_<name> in the environment (e.g., install_gurobi=0)
# skips a dependency as its option does [see the dependencies, section 5]
toolchain=""
method="build"
install_root=""
jobs="${MAX_JOBS:-}"
cplex_installer=""
install_smspp=${install_smspp:-1}
install_experiments=${install_experiments:-0}
dry_run=0
skipped=()     # the dependencies of --without-<name>
asked=()       # those of --with-<name>
refused=()     # the options of INSTALL.ps1 that only Windows has
given=()       # the options given, by name
unknown=()     # the arguments that are no option

# Parse command line arguments: an argument that is none of the options
# stops the script, as does a dependency that packages.tsv does not have,
# once the table is read [see check_options]
for arg in "$@"
do
  case $arg in
    --help | -h) given+=( help ) ;;
    --dry-run) dry_run=1 ;;
    --toolchain=*) toolchain="${arg#*=}" ;;
    --method=*) method="${arg#*=}" ; given+=( method ) ;;
    --install-root=*) install_root="${arg#*=}" ; given+=( install-root ) ;;
    --jobs=*) jobs="${arg#*=}" ; given+=( jobs ) ;;
    --cplex-installer=*)
      cplex_installer="${arg#*=}"
      given+=( cplex-installer )
      ;;
    --without-smspp) install_smspp=0 ; given+=( without-smspp ) ;;
    --with-experiments)
      install_experiments=1
      given+=( with-experiments )
      ;;
    --with-quadprog) ;;  # the default now, kept for the scripts that pass it
    --without-coinor) ;; # accepted for compatibility: nothing needs COIN-OR
    --without-lemon) skipped+=( ablemon ) ;;  # the old --without-ablemon
    --vcpkg-baseline=* | --latest-build-tools | --without-defender-exclusions)
      refused+=( "${arg%%=*}" )
      ;;
    --without-?*) skipped+=( "${arg#--without-}" ) ;;
    --with-?*) asked+=( "${arg#--with-}" ) ;;
    *) unknown+=( "$arg" ) ;;
  esac
done

# Remove trailing slash from install_root if present
install_root="${install_root%/}"

# ----- 2. the helpers of the installations -----------------------------------

# Stops the script with the exit code $1 (2, a wrong option; 1, a failure)
# and the message made of the words after it, prefixed by the name of the
# script
stop_with() {
  local code=$1
  shift
  echo "INSTALL.sh: $*" >&2
  exit "$code"
}

cleanup_on_error() {
  if [ -n "$CURRENT_INSTALL_FOLDER" ]; then
    rm -Rf "$CURRENT_INSTALL_FOLDER"
  fi
  # an installation set aside to be replaced is put back [see set_aside]
  if [ -n "${OLD_INSTALL_FOLDER:-}" ] && [ -d "${OLD_INSTALL_FOLDER}.old" ]; then
    $AS_ROOT rm -rf "$OLD_INSTALL_FOLDER"
    $AS_ROOT mv "${OLD_INSTALL_FOLDER}.old" "$OLD_INSTALL_FOLDER"
  fi
  exit 1
}

# The command that moves and removes the installations of the dependencies
# from an archive, which on macOS (where INSTALL.sh runs without sudo) the
# installers of some leave to root
if [ "$(uname)" == "Darwin" ] && [ "$(id -u)" -ne 0 ]; then
  AS_ROOT="sudo"
else
  AS_ROOT=""
fi

# Whether the installation in $1 is one that this run cannot change, e.g.,
# one under /opt made by root, when the script runs without sudo: it is then
# used as it is, neither updated nor installed again
read_only() {
  if [ -d "$1" ] && [ ! -w "$1" ]; then
    echo "$1 is not writable, so it is used as it is."
    return 0
  fi
  return 1
}

# Whether the dependency installed from an archive in $1 is not at the
# version $2, i.e., whether to install it (again): the version that an
# installation is at is kept in its file .smspp-version, and an installation
# made before that file existed is taken to be at the version asked for
version_differs() {
  [ -d "$1" ] || return 0
  read_only "$1" && return 1
  if [ ! -f "$1/.smspp-version" ]; then
    echo "$2" | $AS_ROOT tee "$1/.smspp-version" > /dev/null
    return 1
  fi
  [ "$(cat "$1/.smspp-version")" != "$2" ]
}

# Before a dependency is installed again, its installation is moved aside:
# it is removed once the new one is in place [see mark_version], and put
# back if the installation fails [see cleanup_on_error]
set_aside() {
  CURRENT_INSTALL_FOLDER=$1
  if [ -d "$1" ]; then
    $AS_ROOT rm -rf "$1.old"
    $AS_ROOT mv "$1" "$1.old"
    OLD_INSTALL_FOLDER=$1
  fi
}

# The version $2 of the dependency just installed in $1, if it was (on some
# systems a dependency is skipped), and the installation it replaced removed
mark_version() {
  [ -n "$1" ] || return 0
  if [ -d "$1" ]; then
    echo "$2" | $AS_ROOT tee "$1/.smspp-version" > /dev/null
  fi
  $AS_ROOT rm -rf "$1.old"
  OLD_INSTALL_FOLDER=""
}

# Resolve where a dependency lives: reuse an existing install under the
# default system root (DEFAULT_ROOT, set on Linux only) if present, otherwise
# install it under the writable INSTALL_ROOT. With an explicit --install-root
# the two roots coincide, so no default-location probing happens and it is
# placed there.
resolve_dep_root() {
  if [ -n "${DEFAULT_ROOT:-}" ] && [ -d "${DEFAULT_ROOT}/$1" ]; then
    echo "${DEFAULT_ROOT}/$1"
  else
    echo "${INSTALL_ROOT}/$1"
  fi
}

# Extract a .zip archive ($1) into a destination directory ($2). unzip is not
# installed on every system (and cannot be apt-installed without sudo) and GNU
# tar cannot read zip, so fall back to python3, which is always available.
extract_zip() {
  if command -v unzip >/dev/null 2>&1; then
    unzip -q "$1" -d "$2"
  else
    python3 -m zipfile -e "$1" "$2"
  fi
}

# ----- 3. the helpers of deps.tsv --------------------------------------------

# ----- BEGIN smspp deps helpers -------------------------------------------- #
# The same in INSTALL.sh and in every tools/install_*.sh of the modules of    #
# SMS++, as the CI of the umbrella checks: the version and the file of a      #
# dependency, read from deps.tsv of the umbrella [see its head].              #
# --------------------------------------------------------------------------- #

# deps.tsv: $SMSPP_DEPS, the one of the checkout that this script is in, or
# the one of the develop of the umbrella, downloaded
if [ -z "${SMSPP_DEPS:-}" ] || [ ! -f "${SMSPP_DEPS:-}" ]; then
  SMSPP_DEPS=""
  smspp_here=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2> /dev/null && pwd)
  for smspp_f in "${smspp_here}/deps.tsv" "${smspp_here}/../../deps.tsv"; do
    if [ -f "$smspp_f" ]; then
      SMSPP_DEPS="$(cd "$(dirname "$smspp_f")" && pwd)/deps.tsv"
      break
    fi
  done
  if [ -z "$SMSPP_DEPS" ]; then
    SMSPP_DEPS=$(mktemp)
    curl -fsL -o "$SMSPP_DEPS" \
         https://gitlab.com/smspp/smspp-project/-/raw/develop/deps.tsv ||
      { rm -f "$SMSPP_DEPS"; SMSPP_DEPS=""; }
  fi
  export SMSPP_DEPS
fi

# The field $2 (name, kind, source, tag, cap, fallback, linux, macos or
# windows) of the record $1 of deps.tsv, nothing if it is "-"
dep_field() {
  local n
  case "$2" in
    name) n=1 ;; kind) n=2 ;; source) n=3 ;; tag) n=4 ;; cap) n=5 ;;
    fallback) n=6 ;; linux) n=7 ;; macos) n=8 ;; windows) n=9 ;;
    *) return 1 ;;
  esac
  [ -n "${SMSPP_DEPS:-}" ] || return 0
  awk -v d="$1" -v n="$n" '
    sub( /\\$/ , "" ) { line = line $0 " " ; next }
    { $0 = line $0 ; line = "" }
    $1 == d { if( $n != "-" ) print $n ; exit }' "$SMSPP_DEPS"
}

# The system: linux, macos or windows
dep_os() {
  case "$(uname -s)" in
    Darwin) echo macos ;;
    MINGW* | MSYS* | CYGWIN*) echo windows ;;
    *) echo linux ;;
  esac
}

# The template $2 of the record $1 for the version $3, with the other
# {<key>} given as key=value by the arguments after it [see deps.tsv]
dep_expand() {
  local d=$1 s=$2 v=${3:-} re cap tag kv key
  shift 2
  [ $# -gt 0 ] && shift
  re=$(dep_field "$d" tag)
  cap=$(dep_field "$d" cap)
  tag=$v
  if [ -n "$re" ] && [ -n "$v" ]; then
    tag=${re#^}
    tag=${tag%\$}
    tag="${tag%%(*}${v}${tag#*)}"
    tag=${tag//\\/}
  fi
  s=${s//\{v\}/$v}
  s=${s//\{tag\}/$tag}
  s=${s//\{cap\}/$cap}
  s=${s//\{vnodot\}/${v//./}}
  for kv in "$@"; do
    s=${s//\{${kv%%=*}\}/${kv#*=}}
  done
  re='\{([a-z0-9-]+)\}'
  while [[ $s =~ $re ]]; do
    key=${BASH_REMATCH[1]}
    s=${s//\{$key\}/$(dep_field "$key" source)}
  done
  echo "$s"
}

# The repository or the address of the record $1
dep_source() {
  dep_expand "$1" "$(dep_field "$1" source)" ""
}

# The address of the file of the record $1 at the version $2 for this
# system, with the {<key>} given as key=value by the arguments after it
dep_url() {
  local d=$1 v=$2 t
  shift 2
  t=$(dep_field "$d" "$(dep_os)")
  [ -n "$t" ] || return 0
  dep_expand "$d" "$t" "$v" "$@"
}

# Whether the address $1 answers
dep_answers() {
  curl -fsIL --max-time 60 -o /dev/null "$1" 2> /dev/null
}

# The version of the record $1 to install: the latest [see deps.tsv], or
# its fallback if the latest cannot be read or has no file for this system;
# the arguments after $1 are the {<key>} of its file, as key=value, and
# $DEP_CAP, if set, is the cap in place of that of the record
dep_version() {
  local d=$1 kind src re cap fb v="" t n
  shift
  kind=$(dep_field "$d" kind)
  src=$(dep_source "$d")
  re=$(dep_field "$d" tag)
  cap=${DEP_CAP:-$(dep_field "$d" cap)}
  fb=$(dep_field "$d" fallback)
  case "$kind" in
    release)
      t=$(curl -fsSIL --max-time 60 -o /dev/null -w '%{url_effective}' \
               "https://github.com/${src}/releases/latest" 2> /dev/null ||
          true)
      t=${t##*/tag/}
      if [[ $t =~ $re ]]; then
        v=${BASH_REMATCH[1]:-$t}
      fi
      ;;
    tag)
      for t in $(git ls-remote --tags --refs --sort=-v:refname "$src" \
                   2> /dev/null | sed 's|^.*refs/tags/||' |
                   grep -E "$re" || true); do
        [[ $t =~ $re ]] || continue
        t=${BASH_REMATCH[1]:-$t}
        if [ -z "$cap" ] || [ "${t#"$cap".}" != "$t" ]; then
          v=$t
          break
        fi
      done
      ;;
    probe)
      v=$fb
      n=0
      if [ "${fb%.*}" = "$cap" ]; then
        n=${fb##*.}
      fi
      while dep_answers "$(dep_url "$d" "${cap}.$((n + 1))" "$@")"; do
        n=$((n + 1))
        v="${cap}.${n}"
      done
      ;;
    text)
      t=$(curl -fsSL --max-time 60 "$src" 2> /dev/null | tr -d '[:space:]' ||
          true)
      if [ "${t%.*}" = "$cap" ]; then
        v=$t
      fi
      ;;
    commit) v=$fb ;;
  esac
  # a version whose file for this system is not there is not taken
  if [ -n "$v" ] && [ "$v" != "$fb" ] && [ "$kind" != probe ]; then
    t=$(dep_url "$d" "$v" "$@")
    if [ -n "$t" ] && ! dep_answers "$t"; then
      v=""
    fi
  fi
  echo "${v:-$fb}"
}
# ----- END smspp deps helpers ---------------------------------------------- #

# ----- 4. the helpers of the tables ------------------------------------------

# ----- BEGIN smspp toolchain helpers --------------------------------------- #
# The same in INSTALL.sh and in every tools/install_*.sh of the modules of    #
# SMS++, as the CI of the umbrella checks: the fields of a toolchain, and the #
# packages that give a dependency with a package manager, read from           #
# toolchains.tsv and packages.tsv of the umbrella [see their heads].          #
# --------------------------------------------------------------------------- #

# toolchains.tsv and packages.tsv: $SMSPP_TOOLCHAINS and $SMSPP_PACKAGES,
# those of the checkout that this script is in, or those of the develop of
# the umbrella, downloaded
for smspp_t in TOOLCHAINS PACKAGES; do
  smspp_v="SMSPP_${smspp_t}"
  smspp_n="$(echo "$smspp_t" | tr '[:upper:]' '[:lower:]').tsv"
  if [ -z "${!smspp_v:-}" ] || [ ! -f "${!smspp_v:-}" ]; then
    printf -v "$smspp_v" '%s' ""
    smspp_here=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2> /dev/null && pwd)
    for smspp_f in "${smspp_here}/${smspp_n}" "${smspp_here}/../../${smspp_n}"
    do
      if [ -f "$smspp_f" ]; then
        printf -v "$smspp_v" '%s' \
               "$(cd "$(dirname "$smspp_f")" && pwd)/${smspp_n}"
        break
      fi
    done
    if [ -z "${!smspp_v}" ]; then
      smspp_f=$(mktemp)
      if curl -fsL -o "$smspp_f" \
              "https://gitlab.com/smspp/smspp-project/-/raw/develop/${smspp_n}"
      then
        printf -v "$smspp_v" '%s' "$smspp_f"
      else
        rm -f "$smspp_f"
      fi
    fi
    export "${smspp_v?}"
  fi
done

# The field $3 (a number) of the record $2 of the table $1, nothing if it is
# "-"; with $2 empty, the field $3 of every record whose field $4 is one of
# the words $5 separated by "|"
tc_record() {
  [ -n "$1" ] && [ -f "$1" ] || return 0
  awk -v d="$2" -v n="$3" -v k="${4:-0}" -v w="${5:-}" '
    sub( /\\$/ , "" ) { line = line $0 " " ; next }
    { $0 = line $0 ; line = "" }
    /^[[:space:]]*(#|$)/ { next }
    d == "" { if( $k ~ "^(" w ")$" ) print $n ; next }
    $1 == d { if( $n != "-" ) print $n ; exit }' "$1"
}

# The field $2 (key, os, manager, cc, cxx, generator, modules, bootstrap or
# tools) of the toolchain $1 of toolchains.tsv, nothing if it is "-"
tc_field() {
  local n
  case "$2" in
    key) n=1 ;; os) n=2 ;; manager) n=3 ;; cc) n=4 ;; cxx) n=5 ;;
    generator) n=6 ;; modules) n=7 ;; bootstrap) n=8 ;; tools) n=9 ;;
    *) return 1 ;;
  esac
  tc_record "${SMSPP_TOOLCHAINS:-}" "$1" "$n"
}

# The toolchains of the system $1 (linux, macos or windows), its default
# first
tc_keys() {
  tc_record "${SMSPP_TOOLCHAINS:-}" "" 1 2 "$1"
}

# The toolchain $1, or else SMSPP_TOOLCHAIN in the environment, or else the
# first toolchain of the system [see dep_os], its default
tc_default() {
  local t=${1:-${SMSPP_TOOLCHAIN:-}}
  if [ -z "$t" ]; then
    t=$(tc_keys "$(dep_os)")
    t=${t%%$'\n'*}
  fi
  echo "$t"
}

# The package manager of the libraries of the toolchain $1: its field
# manager, or on Linux that of the distribution, apt on Debian, Ubuntu and
# their derivatives (as SMSPP_DISTRO, or else the ID and ID_LIKE of
# /etc/os-release, say), and nothing on another one
tc_manager() {
  local m id="" like=""
  m=$(tc_field "$1" manager)
  if [ -z "$m" ] && [ "$(tc_field "$1" os)" = linux ]; then
    if [ -n "${SMSPP_DISTRO:-}" ]; then
      id=$SMSPP_DISTRO
    elif [ -f /etc/os-release ]; then
      id=$(. /etc/os-release && echo "${ID:-}")
      like=$(. /etc/os-release && echo "${ID_LIKE:-}")
    fi
    case " ${id} ${like} " in
      *" debian "* | *" ubuntu "*) m=apt ;;
    esac
  fi
  echo "$m"
}

# The field $2 (name, role, modules, dir, windir, or a manager: apt, aur,
# msys2, brew, choco, vcpkg) of the dependency $1 of packages.tsv, nothing
# if it is "-"
pkg_field() {
  local n
  case "$2" in
    name) n=1 ;; role) n=2 ;; apt) n=3 ;; aur) n=4 ;; msys2) n=5 ;;
    brew) n=6 ;; choco) n=7 ;; vcpkg) n=8 ;; modules) n=9 ;; dir) n=10 ;;
    windir) n=11 ;;
    *) return 1 ;;
  esac
  tc_record "${SMSPP_PACKAGES:-}" "$1" "$n"
}

# The dependencies of the role $1 (tool, core, dep, opt, build or package,
# or some of them separated by "|") of packages.tsv, in the order of its
# records
pkg_names() {
  tc_record "${SMSPP_PACKAGES:-}" "" 1 2 "$1"
}

# What the manager $2 gives of the dependency $1: the names of its packages
# separated by ",", + if nothing is to be installed, @<Module>/<what>
# [:<backend>] if an installer installs it, @cplex or @torch, and nothing if
# it is not available [see packages.tsv]
pkg_name() {
  pkg_field "$1" "$2"
}

# The packages that the manager $1 installs for the dependencies $2, $3,
# ..., one per line: those that an installer installs, and those that the
# manager does not have, are left out, and on msys2 each has the prefix of
# the environment, but a package msys:<name> of the environment MSYS (e.g.,
# make), which is <name>
pkg_list() {
  local m=$1 d p
  shift
  for d in "$@"; do
    p=$(pkg_name "$d" "$m")
    case "$p" in
      "" | + | @*) continue ;;
    esac
    for p in ${p//,/ }; do
      if [ "$m" = msys2 ]; then
        case "$p" in
          msys:*) p=${p#msys:} ;;
          *) p="${MINGW_PACKAGE_PREFIX:-}-${p}" ;;
        esac
      fi
      echo "$p"
    done
  done
}

# Installs by the manager $1 the packages of the dependencies $2, $3, ...
# [see pkg_list], as root by sudo where the manager is that of the system
# and this script does not run as root; a package cask:<name> of Homebrew
# is the cask <name>
pkg_install() {
  local m=$1 p pkgs=() sudo="" formulae=() casks=()
  shift
  while IFS= read -r p; do
    pkgs+=( "$p" )
  done < <(pkg_list "$m" "$@")
  [ "${#pkgs[@]}" -gt 0 ] || return 0
  if [ "$m" = apt ] && [ "$(id -u)" -ne 0 ]; then
    sudo="sudo"
  fi
  case "$m" in
    apt)
      if [ -z "${smspp_apt_updated:-}" ]; then
        $sudo apt-get update -q
        smspp_apt_updated=1
      fi
      $sudo apt-get install -y -q "${pkgs[@]}"
      ;;
    msys2) pacman -S --needed --noconfirm "${pkgs[@]}" ;;
    brew)
      for p in "${pkgs[@]}"; do
        case "$p" in
          cask:*) casks+=( "${p#cask:}" ) ;;
          *) formulae+=( "$p" ) ;;
        esac
      done
      if [ "${#formulae[@]}" -gt 0 ]; then
        brew install "${formulae[@]}"
      fi
      if [ "${#casks[@]}" -gt 0 ]; then
        brew install --cask "${casks[@]}"
      fi
      ;;
    *)
      echo "pkg_install: $m is not a manager that installs packages" >&2
      return 1
      ;;
  esac
}

# The path $1 as the programs of the toolchain take it: on MSYS2, whose
# compilers and CMake are programs of Windows, in the mixed form of cygpath
# (e.g., C:/msys64/opt), which its shell takes too, elsewhere as it is
tc_path() {
  if [ -n "$1" ] && command -v cygpath > /dev/null 2>&1; then
    cygpath -m "$1"
  else
    echo "$1"
  fi
}

# The arguments of CMake, one per line, that make it build with the
# toolchain $1: its generator and its compilers [see toolchains.tsv]
tc_cmake_args() {
  local g c
  g=$(tc_field "$1" generator)
  case "$g" in
    "" | vs*) ;;
    *) printf '%s\n' -G "$g" ;;
  esac
  c=$(tc_field "$1" cc)
  [ -z "$c" ] || echo "-DCMAKE_C_COMPILER=$c"
  c=$(tc_field "$1" cxx)
  [ -z "$c" ] || echo "-DCMAKE_CXX_COMPILER=$c"
}
# ----- END smspp toolchain helpers ----------------------------------------- #

# ----- 5. the system and the toolchain ---------------------------------------

# The system: OS (Linux or Darwin, as uname says, or MSYS2) and SYSTEM
# (linux, macos or windows, as toolchains.tsv says), on Linux the ID and the
# ID_LIKE of the distribution, and whether the packages of the system can be
# installed (HAS_SUDO: as root, or by sudo); SMSPP_OS (linux, macos or
# windows, i.e., MSYS2) and, on Linux, SMSPP_DISTRO (the ID of
# /etc/os-release) stand for those of the machine, which --dry-run then
# plans for
detect_os() {
  case "${SMSPP_OS:-}" in
    linux) OS="Linux" ;;
    macos) OS="Darwin" ;;
    windows) OS="MSYS2" ;;
    "") OS="$(uname)" ;;
    *)
      stop_with 2 "SMSPP_OS=${SMSPP_OS}: none of linux, macos and windows."
      ;;
  esac
  if [ "$(id -u)" -eq 0 ] || sudo -n true 2> /dev/null; then
    HAS_SUDO=1
  else
    HAS_SUDO=0
  fi
  case "$OS" in
    Linux)
      SYSTEM=linux
      if [ -n "${SMSPP_DISTRO:-}" ]; then
        ID=$SMSPP_DISTRO
        ID_LIKE=""
      elif [ -f /etc/os-release ]; then
        . /etc/os-release
      fi
      ;;
    Darwin)
      SYSTEM=macos
      # sudo is used only on a terminal, not on a server without display
      if [ "$HAS_SUDO" -eq 1 ] && { [ ! -t 1 ] || [ -n "${CI:-}" ]; }; then
        HAS_SUDO=0
      fi
      ;;
    # a shell of MSYS2, whose environment (MSYSTEM) is the toolchain [see
    # choose_toolchain], and whose pacman needs no sudo
    MINGW* | MSYS*)
      OS=MSYS2
      SYSTEM=windows
      ;;
    CYGWIN*)
      echo "INSTALL.sh does not support Cygwin: on Windows, run INSTALL.ps1," \
           "or INSTALL.sh in a UCRT64 or CLANG64 shell of MSYS2."
      exit 1
      ;;
    *)
      echo "This script does not support the detected operating system."
      exit 1
      ;;
  esac
}

# The toolchains of the system $1 that this script builds with, one per
# line, its default first: on Windows those of MSYS2, whose manager is
# msys2, the others being those of INSTALL.ps1
sh_keys() {
  local k
  for k in $(tc_keys "$1"); do
    if [ "$1" != windows ] || [ "$(tc_field "$k" manager)" = msys2 ]; then
      echo "$k"
    fi
  done
}

# The toolchain (TOOLCHAIN) and the manager of its libraries (MANAGER), in
# this order: --toolchain, SMSPP_TOOLCHAIN in the environment, the choice
# from a menu of the toolchains of the system, on a terminal (also when the
# script is read from a pipe, as by curl, since the menu reads /dev/tty) and
# out of a CI, if there are more than one, and the first of them. In MSYS2
# the toolchain is that of the environment of the shell (MSYSTEM, e.g.,
# UCRT64 for ucrt64), and no other is taken
choose_toolchain() {
  local keys k i=0 choice shell=""
  keys=( $(sh_keys "$SYSTEM") )
  if [ "$SYSTEM" = windows ]; then
    shell=$(echo "${MSYSTEM:-}" | tr '[:upper:]' '[:lower:]')
    if [ "$(tc_field "$shell" manager)" != msys2 ]; then
      stop_with 2 "the environment ${MSYSTEM:-(none)} of MSYS2 has no" \
                  "toolchain: run INSTALL.sh in a shell of" \
                  "$(echo "${keys[*]}" | tr '[:lower:]' '[:upper:]' |
                     sed 's/ / or /g') [see toolchains.tsv]."
    fi
    keys=( "$shell" )
  fi
  if [ -z "$toolchain" ]; then
    toolchain=${SMSPP_TOOLCHAIN:-}
  fi
  if [ -z "$toolchain" ] && [ "${#keys[@]}" -gt 1 ] && [ -t 1 ] &&
     [ -z "${CI:-}" ] && ( exec < /dev/tty ) 2> /dev/null; then
    echo "The toolchains of ${SYSTEM} [see toolchains.tsv]:"
    for k in "${keys[@]}"; do
      i=$((i + 1))
      echo "  ${i}) ${k}$( [ "$i" -gt 1 ] || echo " (the default)" )"
    done
    printf 'The toolchain [1]: '
    read -r choice < /dev/tty
    case "${choice:-1}" in
      *[!0-9]* | 0) ;;
      *) toolchain=${keys[$(( ${choice:-1} - 1 ))]:-} ;;
    esac
    if [ -z "$toolchain" ]; then
      stop_with 2 "${choice}: no such toolchain in the menu."
    fi
  fi
  if [ -z "$toolchain" ]; then
    toolchain=${keys[0]}
  fi
  case "$(tc_field "$toolchain" os)" in
    "$SYSTEM") ;;
    windows)
      stop_with 2 "${toolchain} is a toolchain of Windows: run" \
                  "INSTALL.ps1 -toolchain ${toolchain}."
      ;;
    *)
      stop_with 2 "${toolchain}: no such toolchain of ${SYSTEM}; there" \
                  "are ${keys[*]} [see toolchains.tsv]."
      ;;
  esac
  if [ "$SYSTEM" = windows ] && [ "$toolchain" != "$shell" ]; then
    if [ "$(tc_field "$toolchain" manager)" = msys2 ]; then
      stop_with 2 "${toolchain} builds in a" \
                  "$(echo "$toolchain" | tr '[:lower:]' '[:upper:]') shell" \
                  "of MSYS2, not in this ${MSYSTEM} one (INSTALL.ps1" \
                  "-toolchain ${toolchain} opens it)."
    fi
    stop_with 2 "${toolchain} is a toolchain of INSTALL.ps1: run" \
                "INSTALL.ps1 -toolchain ${toolchain}."
  fi
  TOOLCHAIN=$toolchain
  # on Linux, the manager of the distribution [see tc_manager]: Debian,
  # Ubuntu and their derivatives (Linux Mint, Pop!_OS, ...), which name them
  # in ID_LIKE
  MANAGER=$(tc_manager "$TOOLCHAIN")
  if [ -z "$MANAGER" ]; then
    echo "This script supports Debian-based Linux distros only."
    exit 1
  fi
}

# Whether the option $1 was given
given() {
  local g
  for g in "${given[@]}"; do
    [ "$g" = "$1" ] && return 0
  done
  return 1
}

# The options checked against the toolchain, the method and packages.tsv,
# and the variable install_<name> of each dependency set: 1 for those of role
# dep and 0 for those of role opt, unless the environment sets it, then 0 for
# those that --without-<name> skips and those that the manager does not
# have, and 1 for those that --with-<name> asks for. An option that has no
# meaning for the toolchain or for the method is refused, as is a
# dependency that packages.tsv does not have.
check_options() {
  local d v o
  if [ "${#refused[@]}" -gt 0 ]; then
    stop_with 2 "${refused[0]}: an option of INSTALL.ps1, for the" \
                "toolchains of Windows."
  fi
  for d in "${skipped[@]}"; do
    if [ "$(pkg_field "$d" role)" != dep ]; then
      stop_with 2 "--without-${d}: no such dependency [see --help]."
    fi
  done
  for d in "${asked[@]}"; do
    if [ "$(pkg_field "$d" role)" != opt ]; then
      stop_with 2 "--with-${d}: no such dependency [see --help]."
    elif [ -z "$(pkg_name "$d" "$MANAGER")" ]; then
      stop_with 2 "--with-${d}: ${d} is not available with the" \
                  "toolchain ${TOOLCHAIN}."
    fi
  done
  case "$method" in
    build) ;;
    package)
      for o in install-root jobs cplex-installer without-smspp \
               with-experiments; do
        if given "$o"; then
          stop_with 2 "--${o}: no option of --method=package, which" \
                      "installs the package of SMS++ as it is."
        fi
      done
      if [ -z "$(pkg_name smspp "$MANAGER")" ]; then
        stop_with 2 "--method=package: no package of SMS++ for" \
                    "${MANAGER}."
      elif [ "$MANAGER" = apt ] && [ "${ID:-}" != "ubuntu" ] &&
           [[ " ${ID_LIKE:-} " != *[[:space:]]ubuntu[[:space:]]* ]]; then
        stop_with 2 "--method=package: the PPA of SMS++ is for" \
                    "Ubuntu, not for ${ID:-this distribution}."
      fi
      if [ "$(( ${#skipped[@]} + ${#asked[@]} ))" -gt 0 ]; then
        stop_with 2 "--without-<name> and --with-<name>: no options" \
                    "of --method=package, which installs the package of" \
                    "SMS++ as it is."
      fi
      ;;
    *)
      stop_with 2 "--method=${method}: neither build nor package."
      ;;
  esac
  if given with-experiments && [ "$install_smspp" -eq 0 ]; then
    stop_with 2 "--with-experiments: the experiments are built with" \
                "SMS++, which --without-smspp skips."
  fi
  if [ -n "$jobs" ] && [[ ! $jobs =~ ^[1-9][0-9]*$ ]]; then
    stop_with 2 "--jobs=${jobs}: not a positive number."
  fi
  for d in $(pkg_names dep); do
    v="install_${d}"
    printf -v "$v" '%s' "${!v:-1}"
  done
  for d in $(pkg_names opt); do
    v="install_${d}"
    printf -v "$v" '%s' "${!v:-0}"
  done
  # abLEMON, whose variable was install_lemon, by the old name too
  install_ablemon=${install_lemon:-$install_ablemon}
  for d in "${skipped[@]}"; do
    printf -v "install_${d}" '%s' 0
  done
  for d in "${asked[@]}"; do
    printf -v "install_${d}" '%s' 1
  done
  for d in $(pkg_names "dep|opt"); do
    if [ -z "$(pkg_name "$d" "$MANAGER")" ]; then
      printf -v "install_${d}" '%s' 0
    fi
  done
  if [ -n "$cplex_installer" ] && ! is_installed cplex; then
    stop_with 2 "--cplex-installer: CPLEX is skipped."
  fi
}

# Whether the dependency $1 is to be installed, i.e., its variable
# install_<name> is 1 [see check_options]
is_installed() {
  local v="install_$1"
  [ "${!v:-0}" -eq 1 ]
}

# Where to install: INSTALL_ROOT, where the dependencies that are not
# already there go, and DEFAULT_ROOT, where they may already be (on Linux):
# an explicit --install-root wins (and disables default-location probing,
# placing everything there directly); otherwise the system default with
# sudo (on Linux only when the script runs as root, as the builds and the
# installers of the modules write there as the user that runs them), or the
# user's home without it (on Linux each dependency still reused from the
# default location if found there)
choose_root() {
  if [ "$OS" = "Linux" ]; then
    DEFAULT_ROOT="/opt"
    if [ -n "$install_root" ]; then
      INSTALL_ROOT="$install_root"
      DEFAULT_ROOT="$install_root"
    elif [ "$(id -u)" -eq 0 ]; then
      INSTALL_ROOT="$DEFAULT_ROOT"
    else
      INSTALL_ROOT="$HOME"
    fi
  elif [ "$OS" = "MSYS2" ]; then
    # /opt of MSYS2, which needs no sudo, in the form that the compilers
    # take [see tc_path], also when it is given
    DEFAULT_ROOT=$(tc_path /opt)
    INSTALL_ROOT=$(tc_path "${install_root:-/opt}")
    if [ -n "$install_root" ]; then
      DEFAULT_ROOT=$INSTALL_ROOT
    fi
  elif [ "$HAS_SUDO" -eq 1 ]; then
    INSTALL_ROOT="${install_root:-/Library}"
  else
    INSTALL_ROOT="${install_root:-$HOME}"
  fi
  SMSPP_ROOT="${INSTALL_ROOT}/smspp-project"
}

# The directory $1 made, if it is not there, and left writable by the user
# that runs the script: where the user cannot write its parent (e.g.,
# /Library on macOS, where the script runs as the user and AS_ROOT is sudo),
# it is made by AS_ROOT and given to the user, so that the clone and the
# build in it need no sudo
user_dir() {
  [ -d "$1" ] || mkdir -p "$1" 2> /dev/null || $AS_ROOT mkdir -p "$1"
  if [ ! -w "$1" ]; then
    $AS_ROOT chown "$(id -u):$(id -g)" "$1"
  fi
}

# The parallel jobs of the builds, MAX_JOBS, if --jobs and MAX_JOBS in the
# environment do not say: each compiler process may take up to about 1.5 GB
# on the heaviest SMS++ sources, so the jobs are the processors, bounded by
# the available memory, lest the kernel kills the compiler (c++: fatal
# error: Killed signal terminated program cc1plus)
choose_jobs() {
  local mem_mb="" mem_jobs
  if [ -n "$jobs" ]; then
    MAX_JOBS=$jobs
    return 0
  fi
  if command -v nproc >/dev/null 2>&1; then
    MAX_JOBS=$(nproc)
  elif [ "$OS" = "Darwin" ]; then
    MAX_JOBS=$(sysctl -n hw.ncpu)
  else
    MAX_JOBS=1
  fi
  if [ -r /proc/meminfo ]; then
    mem_mb=$(awk '/^MemAvailable:/ { print int($2 / 1024) }' /proc/meminfo)
  elif [ "$OS" = "Darwin" ]; then
    mem_mb=$(( $(sysctl -n hw.memsize) / 1048576 ))
  fi
  if [ -n "$mem_mb" ]; then
    mem_jobs=$(( mem_mb / 1536 ))
    [ "$mem_jobs" -lt 1 ] && mem_jobs=1
    [ "$mem_jobs" -lt "$MAX_JOBS" ] && MAX_JOBS=$mem_jobs
  fi
  return 0
}

# ----- 6. the bootstrap of the toolchain -------------------------------------

# The package manager, the steps of the bootstrap of the toolchain [see
# toolchains.tsv] and its programs (its tools), by the manager: on Linux only
# with sudo, or as root
bootstrap_toolchain() {
  local step
  if [ "$MANAGER" = brew ]; then
    if command -v brew >/dev/null 2>&1; then
      echo "Homebrew already installed."
    else
      echo "Installing Homebrew..."
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
  fi
  for step in $(tc_field "$TOOLCHAIN" bootstrap | tr ',' ' '); do
    case "$step" in
      msys2)
        # the packages of MSYS2 brought up to date, as MSYS2 asks before
        # any is installed (INSTALL.ps1 does it before it hands over)
        echo "Updating the packages of MSYS2..."
        pacman -Syu --noconfirm
        ;;
      xcode)
        if xcode-select -p >/dev/null 2>&1; then
          echo "Xcode Command Line Tools already installed."
        else
          echo "Installing Xcode Command Line Tools..."
          xcode-select --install
        fi
        ;;
      *)
        stop_with 1 "no bootstrap step ${step} [see toolchains.tsv]."
        ;;
    esac
  done
  if can_install_packages; then
    echo "Installing the programs of the toolchain ${TOOLCHAIN}..."
    pkg_install "$MANAGER" $(tc_field "$TOOLCHAIN" tools | tr ',' ' ')
  fi
}

# Whether the packages of the manager can be installed: those of Homebrew
# and of MSYS2 always, those of the system with sudo, or as root
can_install_packages() {
  [ "$MANAGER" = brew ] || [ "$MANAGER" = msys2 ] || [ "$HAS_SUDO" -eq 1 ]
}

# ----- 7. the packages of the manager ----------------------------------------

# The dependencies whose packages the manager of the toolchain installs
# [see pkg_list]: those of the core, and those of the others that are not
# skipped
system_deps() {
  local d
  pkg_names core
  for d in $(pkg_names "dep|opt"); do
    if is_installed "$d"; then
      echo "$d"
    fi
  done
}

install_packages() {
  if can_install_packages; then
    echo "Installing the packages of ${MANAGER}..."
    pkg_install "$MANAGER" $(system_deps)
  fi
}

# The binary package of SMS++ of the channel of the toolchain, with
# --method=package: the metapackage smspp-project of the PPA of the project
# on Ubuntu, the formula smspp of its tap of Homebrew
install_package() {
  case "$MANAGER" in
    apt)
      pkg_install apt ppa
      $( [ "$(id -u)" -eq 0 ] || echo sudo ) \
        add-apt-repository -y ppa:smspp-project/smspp
      smspp_apt_updated=""
      pkg_install apt smspp
      ;;
    brew)
      # Homebrew loads no formula of a tap that is not trusted: that of
      # SMS++ and that of abLEMON, which the formula depends on (a Homebrew
      # with no trust trusts every tap)
      local f
      for f in $(pkg_field smspp brew) $(pkg_field ablemon-tap brew); do
        brew tap "${f%/*}"
        if brew help trust > /dev/null 2>&1; then
          brew trust "${f%/*}"
        fi
      done
      pkg_install brew smspp
      ;;
    *)
      stop_with 2 "--method=package: no package of SMS++ for" \
                  "${MANAGER}."
      ;;
  esac
}

# ----- 8. CPLEX and Torch ----------------------------------------------------

# CPLEX, from the installer that --cplex-installer gives, under the root
install_cplex() {
  local properties
  is_installed cplex || return 0
  echo "Installing CPLEX..."
  if [ "$OS" = "Linux" ]; then
    CPLEX_ROOT="$(resolve_dep_root ibm/ILOG/CPLEX_Studio)"
    CURRENT_INSTALL_FOLDER="${INSTALL_ROOT}/ibm"
  else
    CPLEX_ROOT="${INSTALL_ROOT}/CPLEX_Studio"
    CURRENT_INSTALL_FOLDER=${CPLEX_ROOT}
  fi
  if [ -d "$CPLEX_ROOT" ]; then
    echo "CPLEX already installed."
    CURRENT_INSTALL_FOLDER=""
    return 0
  fi
  cd "$INSTALL_ROOT"
  if [ -z "$cplex_installer" ] || [ ! -f "$cplex_installer" ]; then
    echo "CPLEX installer not provided. Download IBM ILOG CPLEX Optimization"
    echo "Studio yourself (e.g. through the IBM Academic Initiative) and either"
    echo "install it manually or re-run with --cplex-installer=<path-to-installer>."
    echo "Skipping CPLEX."
    install_cplex=0
    CURRENT_INSTALL_FOLDER=""
    return 0
  fi
  if [ "$OS" = "Linux" ]; then
    chmod u+x "$cplex_installer"
    cat <<EOL > installer.properties
INSTALLER_UI=silent
LICENSE_ACCEPTED=TRUE
USER_INSTALL_DIR=$CPLEX_ROOT
EOL
    "$cplex_installer" -f ./installer.properties &
    wait $! # wait for CPLEX installer to finish
    INSTALLER_EXIT_CODE=$?
    if [ $INSTALLER_EXIT_CODE -eq 0 ]; then
      rm installer.properties
      export CPLEX_HOME="${CPLEX_ROOT}/cplex"
      export PATH="${PATH}:${CPLEX_HOME}/bin/x86-64_linux"
      export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${CPLEX_HOME}/lib/x86-64_linux/static_pic"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${CPLEX_HOME}/lib/x86-64_linux/static_pic' > /etc/ld.so.conf.d/cplex.conf"
        ldconfig
      else
        rm -R javasharedresources
      fi
    else
      echo "CPLEX installation failed with exit code $INSTALLER_EXIT_CODE."
      exit 1
    fi
  else
    # the directory of the binaries of CPLEX for the architecture
    if [ "$(uname -m)" == "x86_64" ]; then
      OSX_ARCH="x86-64_osx"
    else
      OSX_ARCH="arm64_osx"
    fi
    # Create a temporary directory to extract the files
    TEMP_DIR="/tmp/cplex_install"
    mkdir -p "$TEMP_DIR"
    # Extract directly into the temporary directory
    sudo unzip "$cplex_installer" -d "$TEMP_DIR"
    # Locate the extracted installer app, whose name embeds the CPLEX version
    CPLEX_APP=$(find "$TEMP_DIR" -maxdepth 1 -name '*.app' | head -n 1)
    CPLEX_NAME=$(basename "${CPLEX_APP%.app}")
    # Remove macOS quarantine attribute to allow execution of unsigned app
    sudo xattr -r -d com.apple.quarantine "$CPLEX_APP"
    # Launch the installer
    sudo "${CPLEX_APP}/Contents/MacOS/${CPLEX_NAME}" &
    wait $! # wait for the installer to finish
    INSTALLER_EXIT_CODE=$?
    if [ $INSTALLER_EXIT_CODE -eq 0 ]; then
      sudo rm -Rf "$TEMP_DIR"
      # the installer creates /Applications/CPLEX_Studio<ver>
      CPLEX_INSTALL_DIR=$(find /Applications -maxdepth 1 -type d -name 'CPLEX_Studio*' | head -n 1)
      sudo mv "$CPLEX_INSTALL_DIR" "$CPLEX_ROOT"
      export CPLEX_HOME="${CPLEX_ROOT}/cplex"
      export PATH="${PATH}:${CPLEX_HOME}/bin/${OSX_ARCH}"
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}:${CPLEX_HOME}/lib/${OSX_ARCH}/static_pic"
    else
      echo "CPLEX installation failed with exit code $INSTALLER_EXIT_CODE."
      exit 1
    fi
  fi
  CURRENT_INSTALL_FOLDER=""
}

# Torch (libtorch), at the version of deps.tsv, under the root; there is no
# prebuilt libtorch for macOS x86_64 past 2.2.2, and Torch is optional
install_torch() {
  is_installed torch || return 0
  echo "Installing or updating Torch..."
  Torch_ROOT="$(resolve_dep_root torch)"
  TORCH_VERSION=$(dep_version torch)
  if version_differs "$Torch_ROOT" "$TORCH_VERSION"; then
    set_aside "$Torch_ROOT"
    cd "$INSTALL_ROOT"
    if [ "$OS" = "Darwin" ] && [ "$(uname -m)" == "x86_64" ]; then
      echo "No prebuilt libtorch for macOS x86_64; skipping Torch."
    else
      # -f fails on HTTP errors (no error page saved as a fake zip),
      # -L follows download.pytorch.org's redirect
      curl -fL -o libtorch.zip "$(dep_url torch "$TORCH_VERSION")"
      extract_zip libtorch.zip .
      rm libtorch.zip
      # the archive unpacks as libtorch, rename to the version-less torch
      mv ./libtorch "$Torch_ROOT"
      if [ "$OS" = "Darwin" ]; then
        export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}:${Torch_ROOT}/lib"
      else
        export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${Torch_ROOT}/lib"
        if [ "$HAS_SUDO" -eq 1 ]; then
          sh -c "echo '${Torch_ROOT}/lib' > /etc/ld.so.conf.d/torch.conf"
          ldconfig
        fi
      fi
    fi
    mark_version "$Torch_ROOT" "$TORCH_VERSION"
  else
    echo "Torch already at its version."
  fi
  # the libgfortran.so.5 that libtorch ships, of an old GCC, is needed by
  # none of its libraries, and on the paths of the loader above it hides
  # that of the system from what needs a newer one (MUMPS, for PIPS-IPM++)
  if [ "$OS" = "Linux" ] && [ -e "${Torch_ROOT}/lib/libgfortran.so.5" ]; then
    rm -f "${Torch_ROOT}/lib/libgfortran.so.5" || true
    if [ "$HAS_SUDO" -eq 1 ]; then
      ldconfig
    fi
  fi
  CURRENT_INSTALL_FOLDER=""
}

# ----- 9. the clone of SMS++ -------------------------------------------------

# Whether others may write in $1, i.e., anyone, by the permissions of POSIX,
# as for the loader of the plugins of SMS++, which does not read a table
# where they may write [see SMSFactoryDir.h in SMS++]
other_writers() {
  [ -n "$(find "$1" -maxdepth 0 -perm -0002 2> /dev/null)" ]
}

# Closes $1 to the others [see other_writers], what is in it included, so
# that the loader of the plugins reads the tables of the build tree and of
# the installation, and no one else puts a library where a program opens it
# at run time: made so when it is not there, closed again when it is open
protect_dir() {
  if [ ! -d "$1" ]; then
    mkdir -p "$1" || stop_with 1 "cannot make $1."
  elif ! other_writers "$1"; then
    return 0
  else
    echo "Others may write in $1: it is closed to them."
  fi
  if ! chmod -R o-w "$1" || other_writers "$1"; then
    stop_with 1 "chmod could not close $1 to the others."
  fi
}

# Runs the command after $1, which installs in the directory $1, and closes
# it to the others afterwards [see protect_dir] if the command makes it or if
# it was closed before (say, by an earlier run), so that a directory of the
# user that is open stays as it is
install_into() {
  local dir=$1 closed=0
  shift
  if [ ! -d "$dir" ] || ! other_writers "$dir"; then
    closed=1
  fi
  "$@"
  if [ "$closed" -eq 1 ] && [ -d "$dir" ]; then
    protect_dir "$dir"
  fi
}

# Clone SMS++ into $SMSPP_ROOT with its submodules, or bring the clone up to
# date, at most once per run: it is done before the dependencies that the
# modules install themselves, so that their installers are taken from the
# submodules, at the commits that the umbrella pins [see run_module_installer]
fetch_smspp() {
  [ -z "${smspp_fetched:-}" ] || return 0
  smspp_fetched=1
  local here=$PWD
  # Check if the SMSpp repository already exists
  local exists=0
  if [ -d "$SMSPP_ROOT" ]; then
    exists=1
  fi
  protect_dir "$SMSPP_ROOT"
  if [ "$exists" -eq 1 ]; then
    cd "$SMSPP_ROOT"
    echo "SMSpp already exists. Pulling latest changes..."
  else
    echo "Repository not found locally. Cloning SMSpp..."
    smspp_cloned=1
    user_dir "$SMSPP_ROOT"
    # the submodules are fetched below, the private experiments left out
    git clone --branch develop https://gitlab.com/smspp/smspp-project.git \
        "$SMSPP_ROOT"
    cd "$SMSPP_ROOT"
  fi

  # experiments is private: unless asked for, it is neither fetched nor
  # updated, whatever the local configuration says, so that git never stops
  # to ask for credentials
  if [ "$install_experiments" -eq 1 ]; then
    git config submodule.experiments.update checkout
    skip_experiments=()
  else
    skip_experiments=(-c submodule.experiments.update=none
                      -c submodule.experiments.fetchRecurseSubmodules=false)
  fi
  # a checkout that is on no branch, or on one with no upstream (say, the
  # one of a CI), is left at its commit
  if [ -z "${smspp_cloned:-}" ]; then
    if git rev-parse --abbrev-ref --symbolic-full-name '@{u}' > /dev/null 2>&1
    then
      # the submodules are updated below, to the commits pinned
      git "${skip_experiments[@]}" -c fetch.recurseSubmodules=false pull
    else
      echo "SMSpp is on no branch with an upstream: left at its commit."
    fi
  fi
  git submodule sync --recursive
  git "${skip_experiments[@]}" submodule update --init --recursive
  cd "$here"
}

# ----- 10. the dependencies that the modules install -------------------------

# clang builds against the libstdc++ of the newest GCC it finds, which a
# package that an installer of a module installs (gfortran, say) may bring
# without its libstdc++, and then nothing built with clang links: its
# libstdc++ is installed too, before and after each installer of a module
ensure_libstdcxx() {
  local gcc_dir v
  if [ "$MANAGER" != "apt" ] || [ "$HAS_SUDO" -ne 1 ] ||
     ! command -v apt-get > /dev/null || ! command -v gcc > /dev/null; then
    return 0
  fi
  gcc_dir="/usr/lib/gcc/$(gcc -dumpmachine)"
  v=$(ls "$gcc_dir" 2> /dev/null | grep -E '^[0-9]+$' | sort -n | tail -1)
  if [ -n "$v" ] && [ ! -e "${gcc_dir}/${v}/libstdc++.so" ]; then
    apt-get install -y -q "libstdc++-${v}-dev" || true
  fi
}

# Run the installer $2 of the module $1 with the arguments that follow: the
# copy in the submodule of the checkout of SMS++ (at the commit it pins) if
# there is one, that of $SMSPP_INSTALLERS_REF (develop by default) of the
# repository of the module otherwise, downloaded into a file and run from
# there. Every installer takes the same arguments [see its header]:
# --toolchain, --jobs, --env-file, --prefix (given here), and --system where
# this script may install the packages of the system (where the installer may
# use its manager); it exits with 3 where its dependency cannot be installed, which is
# not an error. The env-file it writes says where the dependency is
# (<NAME>_ROOT, which is set here and kept in ROOT_VARS), its libraries and its
# programs, which go on the paths of this run.
run_module_installer() {
  local module=$1 script=$2 repo installer env rc key value dir
  shift 2
  ensure_libstdcxx
  installer="${SMSPP_ROOT}/${module}/tools/${script}"
  if [ ! -f "$installer" ]; then
    repo=$(echo "$module" | tr '[:upper:]' '[:lower:]')
    installer=$(mktemp)
    curl -fsSL -o "$installer" \
      "https://gitlab.com/smspp/${repo}/-/raw/${SMSPP_INSTALLERS_REF:-develop}/tools/${script}"
  fi
  local sys=()
  if [ "$OS" = "Linux" ] && [ "$HAS_SUDO" -eq 1 ]; then
    sys=( --system )
  fi
  env=$(mktemp)
  rc=0
  bash "$installer" --toolchain="$TOOLCHAIN" --jobs="${MAX_JOBS}" \
       --env-file="$env" "${sys[@]}" "$@" || rc=$?
  if [ "$rc" -eq 0 ]; then
    while IFS='=' read -r key value; do
      case "$key" in
        *_ROOT)
          printf -v "$key" '%s' "$value"
          ROOT_VARS+=( "$key" )
          ;;
        LIBDIR)
          if [ "$OS" = "Darwin" ]; then
            export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}:${value}"
          elif [ "$OS" = "MSYS2" ]; then
            # Windows finds the DLLs on the PATH, also after this run
            # [see export_env], and CMake installs them in the bin next
            # to the lib of their import libraries
            value=$(cygpath -u "$value")
            for dir in "$value" "${value%/*}/bin"; do
              [ -d "$dir" ] || continue
              RUN_PATHS+=( "$dir" )
              export PATH="${PATH}:${dir}"
            done
          else
            export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${value}"
          fi
          ;;
        BINDIR)
          if [ "$OS" = "MSYS2" ]; then
            value=$(cygpath -u "$value")
            RUN_PATHS+=( "$value" )
          fi
          export PATH="${PATH}:${value}"
          ;;
      esac
    done < "$env"
  elif [ "$rc" -eq 3 ]; then
    rc=0
  fi
  rm -f "$env"
  ensure_libstdcxx
  return "$rc"
}

# The installers of the modules that this run calls, one per line, in the
# order of packages.tsv: the dependency, the module, the installer
# (install_<what>.sh), the backend (or -) and the prefix, for each
# dependency that the manager does not give but that an installer of a
# module installs, as its record says (@<Module>/<what>[:<backend>]), and
# that is not skipped
module_installers() {
  local d e what backend
  for d in $(pkg_names "dep|opt"); do
    e=$(pkg_name "$d" "$MANAGER")
    case "$e" in
      @cplex | @torch) continue ;;
      @*/*) ;;
      *) continue ;;
    esac
    is_installed "$d" || continue
    e=${e#@}
    what=${e#*/}
    backend=-
    case "$what" in
      *:*) backend=${what#*:} ; what=${what%%:*} ;;
    esac
    echo "$d ${e%%/*} install_${what}.sh $backend" \
         "$(resolve_dep_root "$(pkg_field "$d" dir)")"
  done
}

# Install the dependencies that a module installs itself, by the installer in
# its tools [see module_installers]: the backends of MILPSolver but CPLEX,
# the SAT solvers of SATBlock (CaDiCaL, MiniSat), RECORD of
# BinaryKnapsackBlock, StOpt of SDDPBlock and abLEMON of MCFLemonSolver (the
# variable of the prefix of each, e.g., HiGHS_ROOT, is set from its
# env-file, for the makefile-paths and the flags of CMake below), the
# MiniZinc bundle that the FlatZincCSPSolver of CSPBlock runs, and the
# planner Fast Downward that the FastDownwardSolver of PlanningBlock runs,
# which builds its LP heuristics if it finds CPLEX (installed before). They
# are installed last, since their installers are taken from the clone of
# SMS++ that fetch_smspp makes first, and no dependency installed before
# them needs them.
install_module_deps() {
  local d module script backend prefix args
  if [ "$install_smspp" -eq 1 ]; then
    fetch_smspp
  fi
  if [ -n "${CPLEX_ROOT:-}" ] && [ -d "${CPLEX_ROOT}/cplex" ]; then
    export cplex_DIR="${CPLEX_ROOT}/cplex"
  fi
  # the installers read from the standard input of this script, not from the
  # list
  while read -r d module script backend prefix <&3; do
    echo "Installing ${d} by the installer of ${module}..."
    args=( --prefix="$prefix" )
    if [ "$backend" != - ]; then
      args+=( --backend="$backend" )
    fi
    install_into "$prefix" run_module_installer "$module" "$script" \
      "${args[@]}"
  done 3< <(module_installers)
}

# ----- 11. SMS++ -------------------------------------------------------------

# The flags of CMake for SMS++, in smspp_cmake_flags: those of the
# toolchain, the C++20 modules off where the toolchain does not build them
# [see toolchains.tsv], the experiments, and each module that needs a
# dependency that is not installed (whose record of packages.tsv names it)
# turned off, so that configuration does not fail looking for a library
# the user asked not to install; a module that uses a dependency optionally
# (e.g., Torch in BundleSolverML, the back-ends of MILPSolver, LIBSVM and
# LIBLINEAR in SVMBlock) does without it by itself. Each prefix that an
# installer of a module wrote (e.g., LEMON_ROOT, when abLEMON is not where
# extlib says) is given too.
smspp_cmake_args() {
  local a d m
  smspp_cmake_flags=( -DCMAKE_BUILD_TYPE=Release
                      "-DCMAKE_INSTALL_PREFIX=${SMSPP_ROOT}" -Wno-dev )
  while IFS= read -r a; do
    smspp_cmake_flags+=( "$a" )
  done < <(tc_cmake_args "$TOOLCHAIN")
  if [ "$(tc_field "$TOOLCHAIN" modules)" = off ]; then
    smspp_cmake_flags+=( -DSMSpp_BUILD_MODULE=OFF )
  fi
  if [ "$install_experiments" -eq 1 ]; then
    smspp_cmake_flags+=( -DBUILD_experiments=ON )
  else
    smspp_cmake_flags+=( -DBUILD_experiments=OFF )
  fi
  for d in $(pkg_names "dep|opt"); do
    if ! is_installed "$d"; then
      for m in $(pkg_field "$d" modules | tr ',' ' '); do
        smspp_cmake_flags+=( "-DBUILD_${m}=OFF" )
      done
    fi
  done
  for a in "${ROOT_VARS[@]}"; do
    smspp_cmake_flags+=( "-D${a}=${!a}" )
  done
}

# Configure, build and install SMS++ in $SMSPP_ROOT, from its clone: where
# the root is not the default one, extlib/makefile-paths says where the
# dependencies are, for the makefiles; on a terminal, ccmake lets one choose
# the modules before the build
build_smspp() {
  local a
  echo "Compiling SMSpp..."
  fetch_smspp
  cd "$SMSPP_ROOT"

  # If the installation root is not the default one, update the makefile-paths
  if [[ ("$OS" == "Linux" && "$INSTALL_ROOT" != "/opt") ||
        ("$OS" == "Darwin" && "$INSTALL_ROOT" != "/Library") ||
        ("$OS" == "MSYS2" && "$INSTALL_ROOT" != "$(tc_path /opt)") ]]; then
    umbrella_extlib_file="$SMSPP_ROOT/extlib/makefile-paths"
    # the prefixes that this run set: those of CPLEX and Torch, and those
    # that the installers of the modules wrote
    {
      for a in CPLEX_ROOT Torch_ROOT "${ROOT_VARS[@]}"; do
        if [ -n "${!a:-}" ]; then
          echo "${a} = ${!a}"
        fi
      done
    } > "$umbrella_extlib_file"
    echo "Created $umbrella_extlib_file file."

    # If the nested submodule MCFClassSolver/MCFClass is initialized, i.e., its
    # extlib folder exists
    if [ -d "$SMSPP_ROOT/MCFClassSolver/MCFClass/extlib" ] &&
       [ -n "${CPLEX_ROOT:-}" ]; then
      mcf_extlib_file="$SMSPP_ROOT/MCFClassSolver/MCFClass/extlib/makefile-paths"
      echo "CPLEX_ROOT = ${CPLEX_ROOT}" > "$mcf_extlib_file"
      echo "Created $mcf_extlib_file file."
    fi
  fi

  smspp_cmake_args

  # a build tree made by another generator than that of the toolchain
  # (e.g., by the default of CMake, with gcc, before a run with clang, whose
  # generator is Ninja), which CMake refuses to configure again, is
  # configured afresh
  local gen fresh=()
  gen=$(tc_field "$TOOLCHAIN" generator)
  if [ -n "$gen" ] && [ -f build/CMakeCache.txt ] &&
     ! grep -qx "CMAKE_GENERATOR:INTERNAL=${gen}" build/CMakeCache.txt; then
    fresh=( --fresh )
  fi

  # Build SMSpp, optimized: a build with no CMAKE_BUILD_TYPE, or a Debug one,
  # has no optimization at all, and building the Blocks of a large instance
  # becomes several times slower than solving it
  cmake -S . -B build "${fresh[@]}" "${smspp_cmake_flags[@]}"
  # Check if the script is not being executed on a server without display or interactive terminal
  if [ -t 1 ] && [ -z "${CI:-}" ] && command -v ccmake > /dev/null; then
    cd build
    # Ensure TERM is set to something ncurses can handle
    if [ -z "${TERM:-}" ] || [ "$TERM" = "dumb" ]; then
      export TERM=xterm
    fi
    # Run ccmake attached to the real terminal (so keyboard input works)
    ccmake .. < /dev/tty > /dev/tty 2>&1
    CCMAKE_EXIT_CODE=$?
    cd ..
    if [ $CCMAKE_EXIT_CODE -ne 0 ]; then
      echo "ccmake fails with exit code $CCMAKE_EXIT_CODE."
      exit 1
    fi
  fi
  cmake --build build -j "${MAX_JOBS}"
  cmake --install build

  # Export SMSpp lib path
  if [ "$OS" == "Linux" ]; then
    export LD_LIBRARY_PATH="${SMSPP_ROOT}/lib:${LD_LIBRARY_PATH:-}"
    if [ "$HAS_SUDO" -eq 1 ]; then
      sh -c "echo '${SMSPP_ROOT}/lib' > /etc/ld.so.conf.d/smspp.conf"
      ldconfig
    fi
  elif [ "$OS" == "Darwin" ]; then
    export DYLD_LIBRARY_PATH="${SMSPP_ROOT}/lib:${DYLD_LIBRARY_PATH:-}"
  fi
}

# ----- 12. the environment ---------------------------------------------------

# The programs of SMS++ on the PATH, in the rc file of the shell and in this
# session; no library path: the installed programs and libraries find the
# libraries of SMS++ by their run-time path, and a library path would be
# searched before the run-time path of a program built in a source tree,
# which would then load the installed libraries in place of its own
export_env() {
  local cxx p
  cxx=$(tc_field "$TOOLCHAIN" cxx)
  SMSPP_BIN="$SMSPP_ROOT/bin"
  if [ "$OS" = "MSYS2" ]; then
    SMSPP_BIN=$(cygpath -u "$SMSPP_BIN")
  fi
  SMSPP_LIB="$SMSPP_ROOT/lib"
  CURRENT_SHELL=$(basename "${SHELL:-bash}")
  if [ "$CURRENT_SHELL" = "zsh" ]; then
    RC_FILE="$HOME/.zshrc"
  else # default is bash
    RC_FILE="$HOME/.bashrc"
  fi

  # Eventually remove old SMSPP_BIN / SMSPP_LIB paths
  if [ -f "$RC_FILE" ]; then
    sed -i.bak "\|$SMSPP_BIN|d" "$RC_FILE"
    sed -i.bak "\|$SMSPP_LIB|d" "$RC_FILE"
  fi

  # Add the new SMSpp bin path
  echo "export PATH=\"$SMSPP_BIN:\$PATH\"" >> "$RC_FILE"
  echo ">> Added SMSpp bin path in $RC_FILE."
  # in MSYS2, the directories of the DLLs of the dependencies that the
  # installers of the modules wrote, which Windows finds on the PATH
  for p in "${RUN_PATHS[@]}"; do
    sed -i.bak "\|$p|d" "$RC_FILE"
    echo "export PATH=\"\$PATH:$p\"" >> "$RC_FILE"
  done

  # Apply to current session as well
  export PATH="$SMSPP_BIN:$PATH"
  echo ">> Environment updated for current session."

  echo ">> To apply in current terminal run:"
  echo "   source $RC_FILE"
  echo ">> The makefiles of SMS++ build with:" \
       "make -j${MAX_JOBS} CC=${cxx:-c++}"
}

# ----- the run ---------------------------------------------------------------

# The text of --help: the head of this script, and the dependencies of
# packages.tsv that the options name
print_help() {
  if [ -f "${BASH_SOURCE[0]:-}" ]; then
    sed -n '3,/^# -----/{ /^# -----/d; s/^# \{0,1\}//; p; }' \
        "${BASH_SOURCE[0]}"
  else
    echo "[see the head of INSTALL.sh in" \
         "https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh]"
  fi
  echo "    The toolchains (--toolchain=<toolchain>), by system:"
  echo "        linux: $(sh_keys linux | tr '\n' ' ')"
  echo "        macos: $(sh_keys macos | tr '\n' ' ')"
  echo "        windows (MSYS2): $(sh_keys windows | tr '\n' ' ')"
  echo "    The dependencies (--without-<name>):"
  echo "        $(pkg_names dep | tr '\n' ' ')"
  echo "    The dependencies installed only if asked for (--with-<name>):"
  echo "        $(pkg_names opt | tr '\n' ' ')"
}

# With --dry-run, the plan of the run, and nothing else: the toolchain, the
# packages of the manager, the dependencies that the script and the
# installers of the modules install and where, and how SMS++ is configured
print_plan() {
  local d module script backend prefix
  echo "INSTALL.sh --dry-run: nothing is installed"
  echo "system:     ${SYSTEM} (${MANAGER})"
  echo "toolchain:  ${TOOLCHAIN}"
  echo "method:     ${method}"
  if [ "$method" = package ]; then
    echo "package:    $(pkg_list "$MANAGER" smspp | tr '\n' ' ')"
    return 0
  fi
  echo "root:       ${INSTALL_ROOT}"
  echo "jobs:       ${MAX_JOBS}"
  if can_install_packages; then
    echo "programs:   $(pkg_list "$MANAGER" $(tc_field "$TOOLCHAIN" tools |
                                            tr ',' ' ') | tr '\n' ' ')"
    echo "packages:   $(pkg_list "$MANAGER" $(system_deps) | tr '\n' ' ')"
  else
    echo "packages:   none, without sudo"
  fi
  for d in cplex torch; do
    if is_installed "$d"; then
      echo "${d}:$(printf '%*s' $((11 - ${#d})) '')by INSTALL.sh"
    fi
  done
  while read -r d module script backend prefix <&3; do
    if [ "$backend" = - ]; then
      backend=""
    else
      backend=" --backend=${backend}"
    fi
    echo "installer:  ${d} by ${module}/tools/${script}${backend}" \
         "--prefix=${prefix}"
  done 3< <(module_installers)
  if [ "$install_smspp" -eq 1 ]; then
    smspp_cmake_args
    echo "SMS++:      ${SMSPP_ROOT}, by" \
         "cmake -S . -B build ${smspp_cmake_flags[*]}"
  fi
}

if [ -z "${SMSPP_TOOLCHAINS:-}" ] || [ -z "${SMSPP_PACKAGES:-}" ]; then
  stop_with 1 "toolchains.tsv and packages.tsv cannot be read."
fi
if [ "${#unknown[@]}" -gt 0 ]; then
  stop_with 2 "${unknown[0]}: no such option [see --help]."
fi
if given help; then
  print_help
  exit 0
fi
ROOT_VARS=()
RUN_PATHS=()
detect_os
choose_toolchain
check_options
choose_root
choose_jobs
if [ "$method" = build ]; then
  echo "Building with ${MAX_JOBS} parallel jobs (--jobs=<n> to change it)"
fi
if [ "$dry_run" -eq 1 ]; then
  print_plan
  exit 0
fi

set -e  # Exit immediately if a command exits with a non-zero status
trap 'cleanup_on_error' ERR
echo "Starting the installation process with the toolchain ${TOOLCHAIN}..."
if [ "$method" = package ]; then
  bootstrap_toolchain
  install_package
  echo "Installation completed successfully."
  exit 0
fi
[ -d "$INSTALL_ROOT" ] || mkdir -p "$INSTALL_ROOT" 2> /dev/null ||
  $AS_ROOT mkdir -p "$INSTALL_ROOT"
bootstrap_toolchain
install_packages
if [ "$OS" = "Linux" ]; then
  install_into "${INSTALL_ROOT}/ibm" install_cplex
else
  install_into "${INSTALL_ROOT}/CPLEX_Studio" install_cplex
fi
install_into "$(resolve_dep_root torch)" install_torch
install_module_deps
echo "Installation of the dependencies completed successfully."
if [ "$install_smspp" -eq 1 ]; then
  build_smspp
  export_env
fi
