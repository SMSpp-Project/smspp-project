#!/bin/bash

# ------------------------------------------------------------------------------
# SYNOPSIS
#     This script installs SMS++ and all its dependencies on Unix-based systems.
#
# DESCRIPTION
#     This script performs the installation of SMS++ and all its dependencies
#     on Unix-based systems. If not already present, it clones the smspp-project
#     repositories, then builds and installs them.
#
#     You can use the `--install-root=<your-custom-path>` option to specify your custom installation root.
#     You can use the `--cplex-installer=<path-to-installer>` option to point to your own CPLEX installer.
#     You can use the `--without-cplex` option to skip the installation of CPLEX.
#     You can use the `--without-gurobi` option to skip the installation of Gurobi.
#     You can use the `--without-mosek` option to skip the installation of MOSEK.
#     You can use the `--without-scip` option to skip the installation of SCIP.
#     You can use the `--without-highs` option to skip the installation of HiGHS.
#     You can use the `--without-pips` option to skip the installation of PIPS-IPM++.
#     You can use the `--without-daqp` option to skip the installation of DAQP.
#     You can use the `--without-qpoases` option to skip the installation of qpOASES.
#     You can use the `--without-proxsuite` option to skip the installation of ProxSuite.
#     You can use the `--without-piqp` option to skip the installation of PIQP.
#     You can use the `--without-osqp` option to skip the installation of OSQP.
#     You can use the `--without-qpmad` option to skip the installation of qpmad.
#     You can use the `--without-hpipm` option to skip the installation of HPIPM.
#     You can use the `--with-permon` option to install PERMON (and PETSc,
#     which is large and is built from its sources), which is not installed
#     otherwise.
#     You can use the `--without-quadprog` option to skip the installation of
#     quadprog, which is under the GPL, so that a MILPSolver built with it is
#     too.
#     You can use the `--without-clarabel` option to skip the installation of
#     Clarabel, whose C interface is built with the Rust toolchain (cargo).
#     You can use the `--without-stopt` option to skip the installation of StOpt.
#     You can use the `--without-torch` option to skip the installation of Torch.
#     You can use the `--without-lemon` option to skip the installation of
#     abLEMON, the maintained fork of LEMON.
#     You can use the `--without-libsvm` option to skip the installation of LIBSVM.
#     You can use the `--without-liblinear` option to skip the installation of LIBLINEAR.
#     You can use the `--without-cadical` option to skip the installation of CaDiCaL.
#     You can use the `--without-minisat` option to skip the installation of MiniSat.
#     You can use the `--without-record` option to skip the installation of RECORD.
#     You can use the `--without-flatzinc` option to skip the installation of
#     the FlatZinc backend (the MiniZinc bundle) used by FlatZincCSPSolver.
#     You can use the `--without-fastdownward` option to skip the installation
#     of the planner Fast Downward used by FastDownwardSolver.
#     You can use the `--without-smspp` option to skip the installation of SMS++.
#     You can use the `--with-experiments` option to also fetch and build the
#     private experiments submodule, which needs access to its repository;
#     without it the script never touches that submodule.
#
#     Skipping a dependency that an SMS++ module hard-requires automatically
#     disables that module when building SMS++, so configuration does not fail
#     looking for a missing library: --without-stopt disables SDDPBlock
#     (and the tools that solve one), --without-lemon disables
#     MCFLemonSolver, and --without-pips disables PIPSMILPSolver. CaDiCaL
#     and MiniSat are optional for SATBlock, which builds the SAT solvers it finds, and RECORD is
#     optional for BinaryKnapsackBlock, which builds RECORDBinaryKnapsackSolver
#     if it finds it. COMBO, which BinaryKnapsackBlock can also use, is for
#     academic or non-commercial use only and is not installed: whoever has
#     its combo.c and combo.h gives their directory as COMBO_ROOT. CSPBlock
#     still builds without the FlatZinc backend: only solving a CSPBlock through
#     an external solver (FlatZincCSPSolver) needs it, so --without-flatzinc
#     skips it without disabling CSPBlock; the same holds for PlanningBlock
#     and Fast Downward, which only FastDownwardSolver runs, so that
#     --without-fastdownward does not disable PlanningBlock.
#     These two dependencies, the backends of MILPSolver but CPLEX (Gurobi
#     among them), CaDiCaL and MiniSat, RECORD, StOpt and abLEMON are
#     installed by their modules, by the installers in the tools of CSPBlock,
#     PlanningBlock, MILPSolver, SATBlock, BinaryKnapsackBlock, SDDPBlock
#     and MCFLemonSolver [see run_module_installer], taken from the clone of
#     SMS++, which is made before them, or from the develop of the modules
#     with --without-smspp.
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
#         If you want to install SMS++ with all dependencies:
#
#             curl -s https://gitlab.com/smspp/smspp-project/-/raw/develop/INSTALL.sh | sudo bash -s -- --install-root=<your-custom-path> --without-<some-dependency>
#
#     Using `wget`:
#
#         If you want to install SMS++ with all dependencies:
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

# The backends of MILPSolver that its installer installs, in the order in
# which they are installed: the variable of the option that skips one, the
# name of the backend, and the directory under the installation root
milp_backends=(
  "install_gurobi     gurobi     gurobi"
  "install_mosek      mosek      mosek"
  "install_scip       scip       scip"
  "install_highs      highs      HiGHS"
  "install_daqp       daqp       daqp"
  "install_qpoases    qpoases    qpOASES"
  "install_proxsuite  proxsuite  proxsuite"
  "install_piqp       piqp       piqp"
  "install_osqp       osqp       osqp"
  "install_qpmad      qpmad      qpmad"
  "install_hpipm      hpipm      hpipm"
  "install_permon     permon     permon"
  "install_quadprog   quadprog   quadprog"
  "install_clarabel   clarabel   clarabel"
  "install_pips       pips       pips-ipmpp"
)

# Install the dependencies that a module installs itself, by the installer in
# its tools: the backends of MILPSolver but CPLEX, the SAT solvers of
# SATBlock (CaDiCaL, MiniSat), RECORD of BinaryKnapsackBlock, StOpt of
# SDDPBlock and abLEMON of MCFLemonSolver (the variable of the prefix of
# each, e.g., HiGHS_ROOT, is set from its env-file, for the makefile-paths
# and the flags of CMake below), the MiniZinc bundle that the
# FlatZincCSPSolver of CSPBlock runs, and the planner Fast Downward that the
# FastDownwardSolver of PlanningBlock runs, which builds its LP heuristics if
# it finds CPLEX (installed before). They are installed last, since their
# installers are taken from the clone of SMS++ that fetch_smspp makes first,
# and no dependency installed before them needs them.
install_module_deps() {
  local row flag backend dir
  if [ "$install_smspp" -eq 1 ]; then
    fetch_smspp
  fi
  for row in "${milp_backends[@]}"; do
    read -r flag backend dir <<< "$row"
    if [ "${!flag}" -eq 1 ]; then
      run_module_installer MILPSolver install_milp_backends.sh \
                           --backend="$backend" \
                           --prefix="$(resolve_dep_root "$dir")"
    fi
  done
  if [ "$install_cadical" -eq 1 ]; then
    run_module_installer SATBlock install_sat_solvers.sh --backend=cadical \
                         --prefix="$(resolve_dep_root cadical)"
  fi
  if [ "$install_minisat" -eq 1 ]; then
    run_module_installer SATBlock install_sat_solvers.sh --backend=minisat \
                         --prefix="$(resolve_dep_root minisat)"
  fi
  if [ "$install_record" -eq 1 ]; then
    run_module_installer BinaryKnapsackBlock install_record.sh \
                         --prefix="$(resolve_dep_root record)"
  fi
  if [ "$install_stopt" -eq 1 ]; then
    run_module_installer SDDPBlock install_stopt.sh \
                         --prefix="$(resolve_dep_root StOpt)"
  fi
  if [ "$install_lemon" -eq 1 ]; then
    run_module_installer MCFLemonSolver install_ablemon.sh \
                         --prefix="$(resolve_dep_root abLEMON)"
  fi
  if [ "$install_flatzinc" -eq 1 ]; then
    echo "Installing the FlatZinc backend (the MiniZinc bundle)..."
    run_module_installer CSPBlock install_flatzinc_backends.sh \
                         --prefix="$(resolve_dep_root minizinc)"
  fi
  if [ "$install_fastdownward" -eq 1 ]; then
    echo "Installing the planner Fast Downward..."
    if [ -n "${CPLEX_ROOT:-}" ] && [ -d "${CPLEX_ROOT}/cplex" ]; then
      export cplex_DIR="${CPLEX_ROOT}/cplex"
    fi
    run_module_installer PlanningBlock install_fast_downward.sh \
                         --prefix="$(resolve_dep_root fast-downward)"
  fi
}

# Function to install dependencies on Linux
install_on_linux() {
  set -e  # Exit immediately if a command exits with a non-zero status
  trap 'cleanup_on_error' ERR

  echo "Starting the installation process on Linux..."

  if [ "$HAS_SUDO" -eq 1 ]; then
    # Update packages and install basic requirements
    echo "Updating system and installing basic requirements..."
    apt-get update -q
    apt-get install -y -q build-essential clang cmake cmake-curses-gui git curl

    # Install Boost libraries
    echo "Installing Boost libraries..."
    apt-get install -y -q libboost-dev

    # Install OpenMP
    echo "Installing OpenMP..."
    apt-get install -y -q libomp-dev

    # Install Eigen
    echo "Installing Eigen..."
    apt-get install -y -q libeigen3-dev

    # Install NetCDF-C++, and the tools of NetCDF (ncgen, ncdump), with which
    # some tests write their instances
    echo "Installing NetCDF-C++..."
    apt-get install -y -q libnetcdf-c++4-dev netcdf-bin

    # Install LIBSVM
    if [ "$install_libsvm" -eq 1 ]; then
      echo "Installing LIBSVM..."
      apt-get install -y -q libsvm-dev
    fi

    # Install LIBLINEAR
    if [ "$install_liblinear" -eq 1 ]; then
      echo "Installing LIBLINEAR..."
      apt-get install -y -q liblinear-dev
    fi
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

  # Install basic requirements
  echo "Installing basic requirements..."
  brew install bash cmake git

  # Install OpenMP
  echo "Installing OpenMP..."
  brew install libomp

  # Install Boost libraries
  echo "Installing Boost libraries..."
  brew install boost

  # Install Eigen
  echo "Installing Eigen..."
  brew install eigen

  # Install NetCDF
  echo "Installing NetCDF..."
  brew install hdf5 netcdf netcdf-cxx

  # Install LIBSVM
  if [ "$install_libsvm" -eq 1 ]; then
    echo "Installing LIBSVM..."
    brew install libsvm
  fi

  # Install LIBLINEAR
  if [ "$install_liblinear" -eq 1 ]; then
    echo "Installing LIBLINEAR..."
    brew install liblinear
  fi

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

# Default values indicating if dependencies should be installed
# it works even if you use `install_*=0`
install_cplex=${install_cplex:-1}
install_gurobi=${install_gurobi:-1}
install_mosek=${install_mosek:-1}
install_scip=${install_scip:-1}
install_highs=${install_highs:-1}
install_pips=${install_pips:-1}
install_daqp=${install_daqp:-1}
install_qpoases=${install_qpoases:-1}
install_proxsuite=${install_proxsuite:-1}
install_piqp=${install_piqp:-1}
install_osqp=${install_osqp:-1}
install_qpmad=${install_qpmad:-1}
install_hpipm=${install_hpipm:-1}
install_permon=${install_permon:-0}
install_quadprog=${install_quadprog:-1}
install_clarabel=${install_clarabel:-1}
install_stopt=${install_stopt:-1}
install_torch=${install_torch:-1}
install_lemon=${install_lemon:-1}
install_libsvm=${install_libsvm:-1}
install_liblinear=${install_liblinear:-1}
install_cadical=${install_cadical:-1}
install_minisat=${install_minisat:-1}
install_record=${install_record:-1}
install_flatzinc=${install_flatzinc:-1}
install_fastdownward=${install_fastdownward:-1}
install_smspp=${install_smspp:-1}
install_experiments=${install_experiments:-0}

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
echo "Building with ${MAX_JOBS} parallel jobs (set MAX_JOBS to change it)"

# Parse command line arguments
for arg in "$@"
do
  case $arg in
    --without-cplex)
    install_cplex=0
    shift
    ;;
    --without-gurobi)
    install_gurobi=0
    shift
    ;;
    --without-mosek)
    install_mosek=0
    shift
    ;;
    --without-scip)
    install_scip=0
    shift
    ;;
    --without-highs)
    install_highs=0
    shift
    ;;
    --without-pips)
    install_pips=0
    shift
    ;;
    --without-daqp)
    install_daqp=0
    shift
    ;;
    --without-qpoases)
    install_qpoases=0
    shift
    ;;
    --without-proxsuite)
    install_proxsuite=0
    shift
    ;;
    --without-piqp)
    install_piqp=0
    shift
    ;;
    --without-osqp)
    install_osqp=0
    shift
    ;;
    --without-qpmad)
    install_qpmad=0
    shift
    ;;
    --without-hpipm)
    install_hpipm=0
    shift
    ;;
    --with-permon)
    install_permon=1
    shift
    ;;
    --without-quadprog)
    install_quadprog=0
    shift
    ;;
    --without-clarabel)
    install_clarabel=0
    shift
    ;;
    --with-quadprog)  # the default now, kept for the scripts that pass it
    install_quadprog=1
    shift
    ;;
    --without-stopt)
    install_stopt=0
    shift
    ;;
    --without-torch)
    install_torch=0
    shift
    ;;
    --without-lemon)
    install_lemon=0
    shift
    ;;
    --without-libsvm)
    install_libsvm=0
    shift
    ;;
    --without-liblinear)
    install_liblinear=0
    shift
    ;;
    --without-cadical)
    install_cadical=0
    shift
    ;;
    --without-minisat)
    install_minisat=0
    shift
    ;;
    --without-record)
    install_record=0
    shift
    ;;
    --without-flatzinc)
    install_flatzinc=0
    shift
    ;;
    --without-fastdownward)
    install_fastdownward=0
    shift
    ;;
    --without-coinor)
    # accepted for compatibility: nothing in SMS++ depends on COIN-OR
    shift
    ;;
    --without-smspp)
    install_smspp=0
    shift
    ;;
    --with-experiments)
    install_experiments=1
    shift
    ;;
    --install-root=*)
    install_root="${arg#*=}"
    shift
    ;;
    --cplex-installer=*)
    cplex_installer="${arg#*=}"
    shift
    ;;
    *)
    ;;
  esac
done

# Remove trailing slash from install_root if present
install_root="${install_root%/}"

# Detect operating system and execute the appropriate installation function
OS="$(uname)"
case "$OS" in
"Linux")
  if [ -f /etc/os-release ]; then
    . /etc/os-release
    # Debian, Ubuntu and their derivatives (Linux Mint, Pop!_OS, ...), which
    # name them in ID_LIKE
    if [ "$ID" = "ubuntu" ] || [ "$ID" = "debian" ] ||
       [[ " ${ID_LIKE:-} " == *[[:space:]]ubuntu[[:space:]]* ]] ||
       [[ " ${ID_LIKE:-} " == *[[:space:]]debian[[:space:]]* ]]; then
      # Default system location where dependencies may already be installed
      DEFAULT_ROOT="/opt"
      # Check if the user has sudo access
      if sudo -n true 2>/dev/null; then
        HAS_SUDO=1
      else
        HAS_SUDO=0
      fi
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
      mkdir -p "$INSTALL_ROOT"
      SMSPP_ROOT="${INSTALL_ROOT}/smspp-project"
      install_on_linux
    else
      echo "This script supports Debian-based Linux distros only."
      exit 1
    fi
  else
    echo "This script supports Debian-based Linux distros only."
    exit 1
  fi
  ;;
"Darwin")
  # Check if the user has sudo access and the script is not being executed
  # on a server without display or interactive terminal
  if sudo -n true 2>/dev/null && [ -t 1 ] && [ -z "${CI:-}" ]; then
    HAS_SUDO=1
    INSTALL_ROOT="${install_root:-/Library}"
  else
    HAS_SUDO=0
    INSTALL_ROOT="${install_root:-$HOME}"
  fi
  mkdir -p "$INSTALL_ROOT"
  SMSPP_ROOT="${INSTALL_ROOT}/smspp-project"
  install_on_macos
  ;;
*)
  echo "This script does not support the detected operating system."
  exit 1
  ;;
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

  # Map each skipped dependency to the SMS++ modules that hard-require it (i.e.,
  # whose CMakeLists has a `find_package(<lib> REQUIRED)`), and force those
  # modules OFF so that configuration does not fail looking for a library the
  # user asked not to install. Modules that consume a dependency optionally
  # (Torch in BundleSolverML, the CPLEX/Gurobi/MOSEK/SCIP/HiGHS/DAQP/qpOASES/
  # ProxQP/PIQP/OSQP/qpmad/quadprog/HPIPM/PERMON backends in MILPSolver,
  # LIBSVM and LIBLINEAR in SVMBlock) degrade gracefully on their own and
  # need no mapping here.
  smspp_cmake_flags=()
  if [ "$install_experiments" -eq 1 ]; then
    smspp_cmake_flags+=("-DBUILD_experiments=ON")
  else
    smspp_cmake_flags+=("-DBUILD_experiments=OFF")
  fi
  if [ "$install_stopt" -eq 0 ]; then
    # StOpt is required by SDDPBlock, and by the tools that solve one
    smspp_cmake_flags+=("-DBUILD_SDDPBlock=OFF")
  fi
  if [ "$install_lemon" -eq 0 ]; then
    # abLEMON is required by MCFLemonSolver.
    smspp_cmake_flags+=("-DBUILD_MCFLemonSolver=OFF")
  elif [ -n "${LEMON_ROOT:-}" ]; then
    # abLEMON is not where extlib says (the LEMON of the system)
    smspp_cmake_flags+=("-DLEMON_ROOT=${LEMON_ROOT}")
  fi
  # a CaDiCaL built from its source (whose installer then writes CADICAL_ROOT)
  # is not where extlib says (the package)
  if [ -n "${CADICAL_ROOT:-}" ]; then
    smspp_cmake_flags+=("-DCADICAL_ROOT=${CADICAL_ROOT}")
  fi
  # without it, BinaryKnapsackBlock finds RECORD only in its default location
  if [ -n "${RECORD_ROOT:-}" ]; then
    smspp_cmake_flags+=("-DRECORD_ROOT=${RECORD_ROOT}")
  fi

  # Build SMSpp, optimized: a build with no CMAKE_BUILD_TYPE, or a Debug one,
  # has no optimization at all, and building the Blocks of a large instance
  # becomes several times slower than solving it
  cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="${SMSPP_ROOT}" -Wno-dev "${smspp_cmake_flags[@]}"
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
