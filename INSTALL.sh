#!/bin/bash

# ------------------------------------------------------------------------------
# SYNOPSIS
#     INSTALL.sh [--install-root=<dir>] [--cplex-installer=<file>]
#                [--without-<dependency>]... [--with-<dependency>]...
#                [--without-smspp] [--with-experiments] [--dry-run] [--help]
#
#     Installs SMS++ and all its dependencies on Linux (Debian, Ubuntu and
#     their derivatives) and macOS: it clones the smspp-project repositories,
#     if they are not there, and builds and installs them.
#
# OPTIONS
#     --install-root=<dir>     where the dependencies and SMS++ (in
#                              <dir>/smspp-project) are installed; by default
#                              /opt (with sudo) or $HOME on Linux, /Library
#                              (with sudo) or $HOME on macOS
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
#     --without-lemon (the old name of --without-ablemon), --with-quadprog
#     (quadprog is installed by default) and --without-coinor (nothing
#     needs COIN-OR) are accepted for the scripts that pass them. An
#     argument that is none of these stops the script. MAX_JOBS in the
#     environment is the number of parallel jobs of the builds (by default
#     the processors, as many as the memory allows).
#
# DESCRIPTION
#     The toolchain (the compilers, the generator of CMake, and the package
#     manager of the libraries) is a record of toolchains.tsv, and how each
#     dependency is installed with that manager is a record of packages.tsv,
#     both next to this script: the manager installs those it has, and the
#     installers in the tools of the modules (CSPBlock, PlanningBlock,
#     MILPSolver, SATBlock, BinaryKnapsackBlock, SDDPBlock, MCFLemonSolver)
#     install the others [see run_module_installer], taken from the clone of
#     SMS++, which is made before them, or from the develop of the modules
#     with --without-smspp; CPLEX and Torch are installed by this script.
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
# AUTHOR
#     Donato Meoli
#
# EXAMPLES
#     If you are inside the cloned repository:
#
#         sudo ./INSTALL.sh --install-root=<your-custom-path> --without-<some-dependency>
#
#     If you have not yet cloned the SMS++ repository, you can run the script directly:
#
#     Using `curl`:
#
#             curl -s https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | sudo bash -s -- --install-root=<your-custom-path> --without-<some-dependency>
#
#     Using `wget`:
#
#             wget -qO- https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | sudo bash -s -- --install-root=<your-custom-path> --without-<some-dependency>
#
#     Notice that on macOS all the previous commands should be run **without** the `sudo`.
#
# ------------------------------------------------------------------------------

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

# The dependencies of the role $1 (tool, core, dep or opt, or some of them
# separated by "|") of packages.tsv, in the order of its records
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
# the environment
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
        p="${MINGW_PACKAGE_PREFIX:-}-${p}"
      fi
      echo "$p"
    done
  done
}

# Installs by the manager $1 the packages of the dependencies $2, $3, ...
# [see pkg_list], as root by sudo where the manager is that of the system
# and this script does not run as root
pkg_install() {
  local m=$1 p pkgs=() sudo=""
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
    brew) brew install "${pkgs[@]}" ;;
    *)
      echo "pkg_install: $m is not a manager that installs packages" >&2
      return 1
      ;;
  esac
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

# Clone SMS++ into $SMSPP_ROOT with its submodules, or bring the clone up to
# date, at most once per run: it is done before the dependencies that the
# modules install themselves, so that their installers are taken from the
# submodules, at the commits that the umbrella pins [see run_module_installer]
fetch_smspp() {
  [ -z "${smspp_fetched:-}" ] || return 0
  smspp_fetched=1
  local here=$PWD
  # Check if the SMSpp repository already exists
  if [ -d "$SMSPP_ROOT" ]; then
    cd "$SMSPP_ROOT"
    echo "SMSpp already exists. Pulling latest changes..."
  else
    echo "Repository not found locally. Cloning SMSpp..."
    smspp_cloned=1
    # the submodules are fetched below, the private experiments left out
    git clone --branch develop https://gitlab.com/smspp/smspp-project.git "$SMSPP_ROOT"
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

# Run the installer $2 of the module $1 with the arguments that follow: the
# copy in the submodule of the checkout of SMS++ (at the commit it pins) if
# there is one, that of $SMSPP_INSTALLERS_REF (develop by default) of the
# repository of the module otherwise, downloaded into a file and run from
# there. Every installer takes the same arguments [see its header]: --jobs,
# --env-file, --prefix (given here), and --system where this
# script runs as root on Linux (where the installer may use apt); it exits
# with 3 where its dependency cannot be installed, which is not an error.
# The env-file it writes says where the dependency is (<NAME>_ROOT, which is
# set here), its libraries and its programs, which go on the paths of this
# run.
# clang builds against the libstdc++ of the newest GCC it finds, which a
# package that an installer of a module installs (gfortran, say) may bring
# without its libstdc++, and then nothing built with clang links: its
# libstdc++ is installed too, before and after each installer of a module
ensure_libstdcxx() {
  local gcc_dir v
  if [ "$OS" != "Linux" ] || [ "$HAS_SUDO" -ne 1 ] ||
     ! command -v apt-get > /dev/null || ! command -v gcc > /dev/null; then
    return 0
  fi
  gcc_dir="/usr/lib/gcc/$(gcc -dumpmachine)"
  v=$(ls "$gcc_dir" 2> /dev/null | grep -E '^[0-9]+$' | sort -n | tail -1)
  if [ -n "$v" ] && [ ! -e "${gcc_dir}/${v}/libstdc++.so" ]; then
    apt-get install -y -q "libstdc++-${v}-dev" || true
  fi
}

run_module_installer() {
  local module=$1 script=$2 repo installer env rc key value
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
  bash "$installer" --jobs="${MAX_JOBS}" --env-file="$env" "${sys[@]}" "$@" ||
    rc=$?
  if [ "$rc" -eq 0 ]; then
    while IFS='=' read -r key value; do
      case "$key" in
        *_ROOT) printf -v "$key" '%s' "$value" ;;
        LIBDIR)
          if [ "$OS" = "Darwin" ]; then
            export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH:-}:${value}"
          else
            export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}:${value}"
          fi
          ;;
        BINDIR) export PATH="${PATH}:${value}" ;;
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
# dependency that the manager $MANAGER does not give but that an installer
# of a module installs, as its record says (@<Module>/<what>[:<backend>]),
# and that is not skipped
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

# Whether the dependency $1 is to be installed, i.e., it is not skipped by
# its option [see the options], its variable install_<name> being 1
is_installed() {
  local v="install_$1"
  [ "${!v:-0}" -eq 1 ]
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
    run_module_installer "$module" "$script" "${args[@]}"
  done 3< <(module_installers)
}

# The dependencies whose packages the manager of the toolchain installs
# [see pkg_list]: the programs of the toolchain (its tools), those of the
# core, and those of the others that are not skipped
system_deps() {
  local d
  tc_field "$TOOLCHAIN" tools | tr ',' ' '
  echo
  pkg_names core
  for d in $(pkg_names "dep|opt"); do
    if is_installed "$d"; then
      echo "$d"
    fi
  done
}

# Function to install dependencies on Linux
install_on_linux() {
  set -e  # Exit immediately if a command exits with a non-zero status
  trap 'cleanup_on_error' ERR

  echo "Starting the installation process on Linux..."

  # The programs of the toolchain, the dependencies of the core and those
  # that the manager gives [see system_deps]
  if [ "$HAS_SUDO" -eq 1 ]; then
    echo "Installing the packages of ${MANAGER}..."
    pkg_install "$MANAGER" $(system_deps)
  fi

  # Install CPLEX
  if [ "$install_cplex" -eq 1 ]; then
    echo "Installing CPLEX..."
    CPLEX_ROOT="$(resolve_dep_root ibm/ILOG/CPLEX_Studio)"
    CURRENT_INSTALL_FOLDER="${INSTALL_ROOT}/ibm"
    if [ ! -d "$CPLEX_ROOT" ]; then
      cd "$INSTALL_ROOT"
      if [ -z "$cplex_installer" ] || [ ! -f "$cplex_installer" ]; then
        echo "CPLEX installer not provided. Download IBM ILOG CPLEX Optimization"
        echo "Studio yourself (e.g. through the IBM Academic Initiative) and either"
        echo "install it manually or re-run with --cplex-installer=<path-to-installer>."
        echo "Skipping CPLEX."
        install_cplex=0
      else
        CPLEX_INSTALLER="$cplex_installer"
        chmod u+x "$CPLEX_INSTALLER"
        cat <<EOL > installer.properties
INSTALLER_UI=silent
LICENSE_ACCEPTED=TRUE
USER_INSTALL_DIR=$CPLEX_ROOT
EOL
        "$CPLEX_INSTALLER" -f ./installer.properties &
        wait $! # wait for CPLEX installer to finish
        INSTALLER_EXIT_CODE=$?
        if [ $INSTALLER_EXIT_CODE -eq 0 ]; then
          rm installer.properties
          export CPLEX_HOME="${CPLEX_ROOT}/cplex"
          export PATH="${PATH}:${CPLEX_HOME}/bin/x86-64_linux"
          export LD_LIBRARY_PATH="${LD_LIBRARY_PATH}:${CPLEX_HOME}/lib/x86-64_linux/static_pic"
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
      fi
    else
      echo "CPLEX already installed."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Gurobi and the other backends of MILPSolver (but CPLEX), CaDiCaL,
  # MiniSat, RECORD, StOpt and abLEMON are installed by their modules [see
  # install_module_deps]

  # Install Torch
  if [ "$install_torch" -eq 1 ]; then
    echo "Installing or updating Torch..."
    Torch_ROOT="$(resolve_dep_root torch)"
    TORCH_VERSION=$(dep_version torch)
    if version_differs "$Torch_ROOT" "$TORCH_VERSION"; then
      set_aside "$Torch_ROOT"
      cd "$INSTALL_ROOT"
      TORCH_URL=$(dep_url torch "$TORCH_VERSION")
      TORCH_INSTALLER=libtorch.zip
      # -f fails on HTTP errors (no error page saved as a fake zip),
      # -L follows download.pytorch.org's redirect
      curl -fL -o "$TORCH_INSTALLER" "$TORCH_URL"
      extract_zip "$TORCH_INSTALLER" .
      rm "$TORCH_INSTALLER"
      # the archive unpacks as libtorch, rename to the version-less torch
      mv ./libtorch "$Torch_ROOT"
      export LD_LIBRARY_PATH="${LD_LIBRARY_PATH}:${Torch_ROOT}/lib"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${Torch_ROOT}/lib' > /etc/ld.so.conf.d/torch.conf"
        ldconfig
      fi
      mark_version "$Torch_ROOT" "$TORCH_VERSION"
    else
      echo "Torch already at its version."
    fi
    # the libgfortran.so.5 that libtorch ships, of an old GCC, is needed by
    # none of its libraries, and on the paths of the loader above it hides
    # that of the system from what needs a newer one (MUMPS, for PIPS-IPM++)
    if [ -e "${Torch_ROOT}/lib/libgfortran.so.5" ]; then
      rm -f "${Torch_ROOT}/lib/libgfortran.so.5" || true
      if [ "$HAS_SUDO" -eq 1 ]; then
        ldconfig
      fi
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # The dependencies that a module installs itself [see install_module_deps]
  install_module_deps

  echo "Installation completed successfully on Linux."
}

# Function to install dependencies on macOS
install_on_macos() {
  set -e  # Exit immediately if a command exits with a non-zero status
  trap 'cleanup_on_error' ERR

  echo "Starting the installation process on macOS..."

  # Store arch details
  if [ "$(uname -m)" == "x86_64" ]; then # Intel arch
    OSX_ARCH="x86-64_osx"
  else # Apple Silicon MX arch
    OSX_ARCH="arm64_osx"
  fi

  # Install Homebrew
  if command -v brew >/dev/null 2>&1; then
    echo "Homebrew already installed."
  else
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi

  # Install Xcode Command Line Tools (includes build-essential and clang)
  if xcode-select -p >/dev/null 2>&1; then
    echo "Xcode Command Line Tools already installed."
  else
    echo "Installing Xcode Command Line Tools..."
    xcode-select --install
  fi

  # The programs of the toolchain, the dependencies of the core and those
  # that the manager gives [see system_deps]
  echo "Installing the packages of ${MANAGER}..."
  pkg_install "$MANAGER" $(system_deps)

  # Install CPLEX
  if [ "$install_cplex" -eq 1 ]; then
    echo "Installing CPLEX..."
    CPLEX_ROOT="${INSTALL_ROOT}/CPLEX_Studio"
    CURRENT_INSTALL_FOLDER=${CPLEX_ROOT}
    if [ ! -d "$CPLEX_ROOT" ]; then
      cd "$INSTALL_ROOT"
      if [ -z "$cplex_installer" ] || [ ! -f "$cplex_installer" ]; then
        echo "CPLEX installer not provided. Download IBM ILOG CPLEX Optimization"
        echo "Studio yourself (e.g. through the IBM Academic Initiative) and either"
        echo "install it manually or re-run with --cplex-installer=<path-to-installer>."
        echo "Skipping CPLEX."
        install_cplex=0
      else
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
          export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${CPLEX_HOME}/lib/${OSX_ARCH}/static_pic"
        else
          echo "CPLEX installation failed with exit code $INSTALLER_EXIT_CODE."
          exit 1
        fi
      fi
    else
      echo "CPLEX already installed."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Gurobi and the other backends of MILPSolver (but CPLEX), CaDiCaL,
  # MiniSat, RECORD, StOpt and abLEMON are installed by their modules [see
  # install_module_deps]

  # Install Torch
  if [ "$install_torch" -eq 1 ]; then
    echo "Installing or updating Torch..."
    Torch_ROOT="${INSTALL_ROOT}/torch"
    TORCH_VERSION=$(dep_version torch)
    if version_differs "$Torch_ROOT" "$TORCH_VERSION"; then
      set_aside "$Torch_ROOT"
      cd "$INSTALL_ROOT"
      if [ "$(uname -m)" == "x86_64" ]; then # Intel arch
        # no prebuilt libtorch for macOS x86_64 past 2.2.2; Torch is optional
        echo "No prebuilt libtorch for macOS x86_64; skipping Torch."
      else # Apple Silicon arch
        TORCH_INSTALLER=libtorch.zip
        # -f fails on HTTP errors (no error page saved as a fake zip),
        # -L follows download.pytorch.org's redirect
        curl -fL -o "$TORCH_INSTALLER" "$(dep_url torch "$TORCH_VERSION")"
        extract_zip "$TORCH_INSTALLER" .
        rm "$TORCH_INSTALLER"
        # the archive unpacks as libtorch, rename to the version-less torch
        mv ./libtorch "$Torch_ROOT"
        export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${Torch_ROOT}/lib"
      fi
      mark_version "$Torch_ROOT" "$TORCH_VERSION"
    else
      echo "Torch already at its version."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # The dependencies that a module installs itself [see install_module_deps]
  install_module_deps

  echo "Installation completed successfully on macOS."
}

if [ -z "${SMSPP_TOOLCHAINS:-}" ] || [ -z "${SMSPP_PACKAGES:-}" ]; then
  echo "INSTALL.sh: toolchains.tsv and packages.tsv cannot be read." >&2
  exit 1
fi

# Whether each dependency of packages.tsv is installed: install_<name> is 1
# for those of role dep and 0 for those of role opt, unless the environment
# sets it (e.g., install_gurobi=0), and the options below change it
for smspp_d in $(pkg_names dep); do
  smspp_v="install_${smspp_d}"
  printf -v "$smspp_v" '%s' "${!smspp_v:-1}"
done
for smspp_d in $(pkg_names opt); do
  smspp_v="install_${smspp_d}"
  printf -v "$smspp_v" '%s' "${!smspp_v:-0}"
done
# abLEMON, whose option was --without-lemon, by the old name too
install_ablemon=${install_lemon:-$install_ablemon}
install_smspp=${install_smspp:-1}
install_experiments=${install_experiments:-0}
dry_run=0

# Default value for installation root
install_root=""

# Default value for the path to a user-provided CPLEX installer
cplex_installer=""

# Default value for the maximum number of jobs
if [ -z "${MAX_JOBS:-}" ]; then
  if command -v nproc >/dev/null 2>&1; then
    MAX_JOBS=$(nproc)
  elif [ "$(uname)" = "Darwin" ]; then
    MAX_JOBS=$(sysctl -n hw.ncpu)
  else
    MAX_JOBS=1
  fi
  # each compiler process may take up to about 1.5 GB on the heaviest SMS++
  # sources, so the jobs are also bounded by the available memory, lest the
  # kernel kills the compiler (c++: fatal error: Killed signal terminated
  # program cc1plus); an explicit MAX_JOBS in the environment is left alone
  MEM_PER_JOB_MB=1536
  if [ -r /proc/meminfo ]; then
    MEM_MB=$(awk '/^MemAvailable:/ { print int($2 / 1024) }' /proc/meminfo)
  elif [ "$(uname)" = "Darwin" ]; then
    MEM_MB=$(( $(sysctl -n hw.memsize) / 1048576 ))
  fi
  if [ -n "${MEM_MB:-}" ]; then
    MEM_JOBS=$(( MEM_MB / MEM_PER_JOB_MB ))
    [ "$MEM_JOBS" -lt 1 ] && MEM_JOBS=1
    [ "$MEM_JOBS" -lt "$MAX_JOBS" ] && MAX_JOBS=$MEM_JOBS
  fi
fi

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
  echo "    The dependencies (--without-<name>):"
  echo "        $(pkg_names dep | tr '\n' ' ')"
  echo "    The dependencies installed only if asked for (--with-<name>):"
  echo "        $(pkg_names opt | tr '\n' ' ')"
}

# Parse command line arguments: an argument that is none of the options
# stops the script, as does a dependency that packages.tsv does not have
for arg in "$@"
do
  case $arg in
    --help | -h)
      print_help
      exit 0
      ;;
    --dry-run)
      dry_run=1
      ;;
    --with-quadprog)  # the default now, kept for the scripts that pass it
      install_quadprog=1
      ;;
    --without-coinor)
      # accepted for compatibility: nothing in SMS++ depends on COIN-OR
      ;;
    --without-lemon)  # the old name of --without-ablemon
      install_ablemon=0
      ;;
    --without-smspp)
      install_smspp=0
      ;;
    --with-experiments)
      install_experiments=1
      ;;
    --install-root=*)
      install_root="${arg#*=}"
      ;;
    --cplex-installer=*)
      cplex_installer="${arg#*=}"
      ;;
    --without-*)
      if [ "$(pkg_field "${arg#--without-}" role)" != dep ]; then
        echo "INSTALL.sh: ${arg}: no such dependency [see --help]." >&2
        exit 2
      fi
      printf -v "install_${arg#--without-}" '%s' 0
      ;;
    --with-*)
      if [ "$(pkg_field "${arg#--with-}" role)" != opt ]; then
        echo "INSTALL.sh: ${arg}: no such dependency [see --help]." >&2
        exit 2
      fi
      printf -v "install_${arg#--with-}" '%s' 1
      ;;
    *)
      echo "INSTALL.sh: ${arg}: no such option [see --help]." >&2
      exit 2
      ;;
  esac
done
echo "Building with ${MAX_JOBS} parallel jobs (set MAX_JOBS to change it)"

# Remove trailing slash from install_root if present
install_root="${install_root%/}"

# Detect the operating system, the package manager and the toolchain [see
# toolchains.tsv], where to install, and whether the packages of the system
# can be installed (as root, or by sudo); SMSPP_OS (linux or macos) and, on
# Linux, SMSPP_DISTRO (the ID of /etc/os-release) stand for those of the
# machine, which --dry-run then plans for
case "${SMSPP_OS:-}" in
  linux) OS="Linux" ;;
  macos) OS="Darwin" ;;
  "") OS="$(uname)" ;;
  *)
    echo "INSTALL.sh: SMSPP_OS=${SMSPP_OS}: neither linux nor macos." >&2
    exit 2
    ;;
esac
if [ "$(id -u)" -eq 0 ] || sudo -n true 2> /dev/null; then
  HAS_SUDO=1
else
  HAS_SUDO=0
fi
case "$OS" in
"Linux")
  if [ -n "${SMSPP_DISTRO:-}" ]; then
    ID=$SMSPP_DISTRO
    ID_LIKE=""
  elif [ -f /etc/os-release ]; then
    . /etc/os-release
  fi
  # Debian, Ubuntu and their derivatives (Linux Mint, Pop!_OS, ...), which
  # name them in ID_LIKE
  if [ "${ID:-}" = "ubuntu" ] || [ "${ID:-}" = "debian" ] ||
     [[ " ${ID_LIKE:-} " == *[[:space:]]ubuntu[[:space:]]* ]] ||
     [[ " ${ID_LIKE:-} " == *[[:space:]]debian[[:space:]]* ]]; then
    MANAGER="apt"
  else
    echo "This script supports Debian-based Linux distros only."
    exit 1
  fi
  TOOLCHAIN=$(tc_keys linux | head -n 1)
  # Default system location where dependencies may already be installed
  DEFAULT_ROOT="/opt"
  # Where to install dependencies that are not already present: an explicit
  # --install-root wins (and disables default-location probing, placing
  # everything there directly); otherwise the system default with sudo, or
  # the user's home without it (each dependency still reused from the
  # default location if found there)
  if [ -n "$install_root" ]; then
    INSTALL_ROOT="$install_root"
    DEFAULT_ROOT="$install_root"
  elif [ "$HAS_SUDO" -eq 1 ]; then
    INSTALL_ROOT="$DEFAULT_ROOT"
  else
    INSTALL_ROOT="$HOME"
  fi
  ;;
"Darwin")
  TOOLCHAIN=$(tc_keys macos | head -n 1)
  MANAGER=$(tc_field "$TOOLCHAIN" manager)
  # Check if the user has sudo access and the script is not being executed
  # on a server without display or interactive terminal
  if sudo -n true 2>/dev/null && [ -t 1 ] && [ -z "${CI:-}" ]; then
    HAS_SUDO=1
    INSTALL_ROOT="${install_root:-/Library}"
  else
    HAS_SUDO=0
    INSTALL_ROOT="${install_root:-$HOME}"
  fi
  ;;
*)
  echo "This script does not support the detected operating system."
  exit 1
  ;;
esac
SMSPP_ROOT="${INSTALL_ROOT}/smspp-project"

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
    if ! is_installed "$d" || [ -z "$(pkg_name "$d" "$MANAGER")" ]; then
      for m in $(pkg_field "$d" modules | tr ',' ' '); do
        smspp_cmake_flags+=( "-DBUILD_${m}=OFF" )
      done
    fi
  done
  for a in LEMON_ROOT CADICAL_ROOT RECORD_ROOT; do
    if [ -n "${!a:-}" ]; then
      smspp_cmake_flags+=( "-D${a}=${!a}" )
    fi
  done
}

# With --dry-run, the plan of the run, and nothing else: the toolchain, the
# packages of the manager, the dependencies that the script and the
# installers of the modules install and where, and how SMS++ is configured
print_plan() {
  local d module script backend prefix
  echo "INSTALL.sh --dry-run: nothing is installed"
  echo "system:     ${OS} (${MANAGER})"
  echo "toolchain:  ${TOOLCHAIN}"
  echo "root:       ${INSTALL_ROOT}"
  echo "jobs:       ${MAX_JOBS}"
  if [ "$OS" = "Darwin" ] || [ "$HAS_SUDO" -eq 1 ]; then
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

if [ "$dry_run" -eq 1 ]; then
  print_plan
  exit 0
fi

mkdir -p "$INSTALL_ROOT"
case "$OS" in
  "Linux") install_on_linux ;;
  "Darwin") install_on_macos ;;
esac

# Skip installation of SMSpp if --without-smspp is specified
if [ "$install_smspp" -eq 1 ]; then
  echo "Compiling SMSpp..."

  fetch_smspp
  cd "$SMSPP_ROOT"

  # If the installation root is not the default one, update the makefile-paths
  if [[ ("$OS" == "Linux" && "$INSTALL_ROOT" != "/opt") ||
        ("$OS" == "Darwin" && "$INSTALL_ROOT" != "/Library") ]]; then

    umbrella_extlib_file="$SMSPP_ROOT/extlib/makefile-paths"
    # Create the file with the new paths of the resources for the umbrella
    {
      echo "CPLEX_ROOT = ${CPLEX_ROOT}"
      echo "SCIP_ROOT = ${SCIP_ROOT}"
      echo "GUROBI_ROOT = ${GUROBI_ROOT}"
      [ -n "${MOSEK_ROOT:-}" ] && echo "MOSEK_ROOT = ${MOSEK_ROOT}"
      echo "HiGHS_ROOT = ${HiGHS_ROOT}"
      [ -n "${DAQP_ROOT:-}" ] && echo "DAQP_ROOT = ${DAQP_ROOT}"
      [ -n "${qpOASES_ROOT:-}" ] && echo "qpOASES_ROOT = ${qpOASES_ROOT}"
      [ -n "${proxsuite_ROOT:-}" ] && echo "proxsuite_ROOT = ${proxsuite_ROOT}"
      [ -n "${piqp_ROOT:-}" ] && echo "piqp_ROOT = ${piqp_ROOT}"
      [ -n "${osqp_ROOT:-}" ] && echo "osqp_ROOT = ${osqp_ROOT}"
      [ -n "${qpmad_ROOT:-}" ] && echo "qpmad_ROOT = ${qpmad_ROOT}"
      [ -n "${HPIPM_ROOT:-}" ] && echo "HPIPM_ROOT = ${HPIPM_ROOT}"
      [ -n "${PERMON_ROOT:-}" ] && echo "PERMON_ROOT = ${PERMON_ROOT}"
      [ -n "${quadprog_ROOT:-}" ] && echo "quadprog_ROOT = ${quadprog_ROOT}"
      [ -n "${Clarabel_ROOT:-}" ] && echo "Clarabel_ROOT = ${Clarabel_ROOT}"
      [ -n "${LEMON_ROOT:-}" ] && echo "LEMON_ROOT = ${LEMON_ROOT}"
      echo "StOpt_ROOT = ${StOpt_ROOT}"
      echo "Torch_ROOT = ${Torch_ROOT}"
      [ -n "${CADICAL_ROOT:-}" ] && echo "CADICAL_ROOT = ${CADICAL_ROOT}"
      [ -n "${MINISAT_ROOT:-}" ] && echo "MINISAT_ROOT = ${MINISAT_ROOT}"
      [ -n "${RECORD_ROOT:-}" ] && echo "RECORD_ROOT = ${RECORD_ROOT}"
    } > "$umbrella_extlib_file"
    echo "Created $umbrella_extlib_file file."

    # If the nested submodule MCFClassSolver/MCFClass is initialized, i.e., its
    # extlib folder exists
    if [ -d "$SMSPP_ROOT/MCFClassSolver/MCFClass/extlib" ]; then
      mcf_extlib_file="$SMSPP_ROOT/MCFClassSolver/MCFClass/extlib/makefile-paths"
      # Create the file with the new paths of the resources for the MCFClassSolver/MCFClass
      {
        echo "CPLEX_ROOT = ${CPLEX_ROOT}"
      } > "$mcf_extlib_file"
      echo "Created $mcf_extlib_file file."
    fi
  fi

  smspp_cmake_args

  # Build SMSpp, optimized: a build with no CMAKE_BUILD_TYPE, or a Debug one,
  # has no optimization at all, and building the Blocks of a large instance
  # becomes several times slower than solving it
  cmake -S . -B build "${smspp_cmake_flags[@]}"
  # Check if the script is not being executed on a server without display or interactive terminal
  if [ -t 1 ] && [ -z "${CI:-}" ]; then
    cd build
    # Ensure TERM is set to something ncurses can handle
    if [ -z "${TERM:-}" ] || [ "$TERM" = "dumb" ]; then
      export TERM=xterm
    fi
    # Run ccmake attached to the real terminal (so keyboard input works)
    ccmake .. < /dev/tty > /dev/tty 2>&1
    CCMAKE_EXIT_CODE=$?
    cd ..
    if [ $CCMAKE_EXIT_CODE -eq 0 ]; then
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
    else
      echo "ccmake fails with exit code $CCMAKE_EXIT_CODE."
      exit 1
    fi
  else
    cmake --build build -j "${MAX_JOBS}"
    cmake --install build
  fi

  # Export SMSpp lib path
  if [ "$OS" == "Linux" ]; then
    export LD_LIBRARY_PATH="${SMSPP_ROOT}/lib:$LD_LIBRARY_PATH"
    if [ "$HAS_SUDO" -eq 1 ]; then
      sh -c "echo '${SMSPP_ROOT}/lib' > /etc/ld.so.conf.d/smspp.conf"
      ldconfig
    fi
  elif [ "$OS" == "Darwin" ]; then
    export DYLD_LIBRARY_PATH="${SMSPP_ROOT}/lib:$DYLD_LIBRARY_PATH"
  fi

  # Export SMSpp paths
  SMSPP_BIN="$SMSPP_ROOT/bin"
  SMSPP_LIB="$SMSPP_ROOT/lib"
  CURRENT_SHELL=$(basename "$SHELL")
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

  # no library path: the installed programs and libraries find the libraries
  # of SMS++ by their run-time path, and a library path would be searched
  # before the run-time path of a program built in a source tree, which
  # would then load the installed libraries in place of its own

  # Apply to current session as well
  export PATH="$SMSPP_BIN:$PATH"
  echo ">> Environment updated for current session."

  echo ">> To apply in current terminal run:"
  echo "   source $RC_FILE"
fi
