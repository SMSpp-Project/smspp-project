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

# Clone the repository $1 into the directory $2, or bring an existing clone
# up to date, and say whether there is something new to build (exit status
# 0) or not (1): with a pattern $3 (an extended regular expression) the
# clone goes to the latest tag that matches it, e.g., the latest release,
# otherwise it follows its branch, pulling what is new, as HiGHS does. Only a
# new clone is marked as the folder that an error removes, so that a failed
# update leaves the installation that was there.
git_latest() {
  local url=$1 dir=$2 pattern=${3:-} fresh=0 before after tag
  read_only "$dir" && return 1
  if [ ! -d "$dir/.git" ]; then
    CURRENT_INSTALL_FOLDER=$dir
    git clone -q "$url" "$dir"
    fresh=1
  fi
  before=$(git -C "$dir" rev-parse HEAD)
  if [ -n "$pattern" ]; then
    git -C "$dir" fetch -q --tags --force origin
    tag=$(git -C "$dir" tag --sort=-v:refname | grep -E "$pattern" | head -1)
    [ -n "$tag" ] && git -C "$dir" checkout -q "$tag"
  elif [ "$fresh" -eq 0 ]; then
    git -C "$dir" pull -q --ff-only
  fi
  git -C "$dir" submodule update -q --init --recursive
  after=$(git -C "$dir" rev-parse HEAD)
  [ "$fresh" -eq 1 ] || [ "$before" != "$after" ]
}

# Build PERMON, whose clone is in $1/permon-src, and PETSc, which it is built
# on, into $1: PETSc of the version that the release of PERMON follows (the
# major and minor numbers of its tag), from the latest tarball of that
# version, sequential (without MPI and Fortran, with the BLAS and LAPACK that
# PETSc downloads, so that no system library is needed), built again only
# when that version changes; PERMON has no install target, hence its headers
# and its library are copied next to those of PETSc
build_permon() {
  local root=$1 tag minor petsc
  tag=$(git -C "$root/permon-src" describe --tags --exact-match)
  minor=$(echo "$tag" | sed -E 's/^v([0-9]+\.[0-9]+)\..*/\1/')
  petsc=$(git ls-remote --tags --refs https://gitlab.com/petsc/petsc.git "v${minor}.*" |
            sed 's|.*/v||' | sort -V | tail -1)
  [ -n "$petsc" ] || { echo "No PETSc ${minor} for PERMON ${tag}"; return 1; }
  if [ "$(cat "$root/.smspp-petsc-version" 2>/dev/null)" != "$petsc" ]; then
    cd "$root"
    curl -fsSL -o "petsc-${petsc}.tar.gz" \
      "https://web.cels.anl.gov/projects/petsc/download/release-snapshots/petsc-${petsc}.tar.gz"
    rm -rf "petsc-${petsc}"
    tar xzf "petsc-${petsc}.tar.gz"
    cd "petsc-${petsc}"
    ./configure --prefix="$root" PETSC_ARCH=arch-smspp --with-mpi=0 --with-fc=0 \
      --with-debugging=0 --with-shared-libraries=1 --with-x=0 \
      --download-f2cblaslapack COPTFLAGS=-O2 CXXOPTFLAGS=-O2
    make PETSC_DIR="$PWD" PETSC_ARCH=arch-smspp MAKE_NP="${MAX_JOBS}" all
    make PETSC_DIR="$PWD" PETSC_ARCH=arch-smspp install
    cd "$root"
    rm -rf "petsc-${petsc}" "petsc-${petsc}.tar.gz"
    echo "$petsc" > "$root/.smspp-petsc-version"
  fi
  cd "$root/permon-src"
  make PETSC_DIR="$root" PETSC_ARCH= PERMON_DIR="$PWD" -j "${MAX_JOBS}"
  cp -a include/. "$root/include/"
  cp -a lib/libpermon.* "$root/lib/"
}

# Resolve where a dependency lives (Linux only): reuse an existing install under
# the default system root (DEFAULT_ROOT) if present, otherwise install it under
# the writable INSTALL_ROOT. With an explicit --install-root the two roots
# coincide, so no default-location probing happens and it is placed there.
resolve_dep_root() {
  if [ -d "${DEFAULT_ROOT}/$1" ]; then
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

# Function to install dependencies on Linux
install_on_linux() {
  set -e  # Exit immediately if a command exits with a non-zero status
  trap 'cleanup_on_error' ERR

  echo "Starting the installation process on Linux..."

  # CaDiCaL is built from its source unless its package is installed below
  cadical_from_source=1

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

    # Install CaDiCaL: the package is there from Debian 12 and Ubuntu 24.04 on,
    # otherwise it is built from its source below
    if [ "$install_cadical" -eq 1 ]; then
      echo "Installing CaDiCaL..."
      if apt-get install -y -q libcadical-dev; then
        cadical_from_source=0
      fi
    fi

    # The libraries of the graphical interface that the Gecode of the MiniZinc
    # bundle is linked with, which a system with no graphics does not have
    if [ "$install_flatzinc" -eq 1 ]; then
      echo "Installing the libraries of the Gecode of the MiniZinc bundle..."
      apt-get install -y -q --no-install-recommends libgl1 libegl1 \
        libxkbcommon0 libfontconfig1 libx11-6 libglib2.0-0 libdbus-1-3
    fi
  elif [ -f /usr/include/cadical.hpp ]; then
    # without sudo, the package installed by the administrator is used
    cadical_from_source=0
  fi

  # Install the FlatZinc backend that the FlatZincCSPSolver of CSPBlock runs as
  # an external process: the MiniZinc bundle, with the minizinc driver and the
  # OR-Tools CP-SAT, Gecode and Chuffed backends, by the installer that ships
  # with CSPBlock, taken from its repository so that it is there also when
  # SMS++ itself is not installed
  if [ "$install_flatzinc" -eq 1 ]; then
    echo "Installing the FlatZinc backend (the MiniZinc bundle)..."
    MINIZINC_ROOT="$(resolve_dep_root minizinc)"
    cspblock_raw="https://gitlab.com/smspp/cspblock/-/raw/develop"
    curl -fsSL "${cspblock_raw}/tools/install_flatzinc_backends.sh" |
      bash -s -- --prefix="$MINIZINC_ROOT"
    # FlatZincCSPSolver looks for the minizinc driver on the PATH
    if [ "$HAS_SUDO" -eq 1 ]; then
      ln -sf "${MINIZINC_ROOT}/bin/minizinc" /usr/local/bin/minizinc
    fi
  fi

  # Install the planner that the FastDownwardSolver of PlanningBlock runs as an
  # external process: Fast Downward, built from its release by the installer
  # that ships with PlanningBlock, taken from its repository so that it is
  # there also when SMS++ itself is not installed
  if [ "$install_fastdownward" -eq 1 ]; then
    echo "Installing the planner Fast Downward..."
    FASTDOWNWARD_ROOT="$(resolve_dep_root fast-downward)"
    planningblock_raw="https://gitlab.com/smspp/planningblock/-/raw/develop"
    curl -fsSL "${planningblock_raw}/tools/install_fast_downward.sh" |
      bash -s -- --prefix="$FASTDOWNWARD_ROOT" --jobs="${MAX_JOBS}"
    # FastDownwardSolver looks for the driver fast-downward.py on the PATH
    if [ "$HAS_SUDO" -eq 1 ]; then
      ln -sf "${FASTDOWNWARD_ROOT}/bin/fast-downward.py" \
             /usr/local/bin/fast-downward.py
    fi
  fi

  # Install CaDiCaL from its latest release, where there is no package: its
  # own configure script builds it in place (src/cadical.hpp and
  # build/libcadical.a), which is what SATBlock looks for in CADICAL_ROOT;
  # -fPIC lets the library be linked into a shared SATBlock
  if [ "$install_cadical" -eq 1 ] && [ "$cadical_from_source" -eq 1 ]; then
    echo "Installing or updating CaDiCaL from its source..."
    CADICAL_ROOT="$(resolve_dep_root cadical)"
    if git_latest https://github.com/arminbiere/cadical.git "$CADICAL_ROOT" '^rel-[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$CADICAL_ROOT"
      ./configure -fPIC
      make -j "${MAX_JOBS}"
    else
      echo "CaDiCaL already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install MiniSat from its source: the minisat package of Debian and Ubuntu
  # carries the 2010 code of minisat.se, older than the stp/minisat fork,
  # the one Homebrew packages, which compiles with the recent compilers as it
  # is; its CMakeLists.txt asks for CMake 2.6, which CMake 4 refuses unless
  # told the policies it may assume. Its sources are kept in src/ of its
  # directory, so that a run brings them up to date
  if [ "$install_minisat" -eq 1 ]; then
    echo "Installing or updating MiniSat..."
    MINISAT_ROOT="$(resolve_dep_root minisat)"
    if git_latest https://github.com/stp/minisat.git "$MINISAT_ROOT/src" '^releases/[0-9]+(\.[0-9]+)+$'; then
      cd "$MINISAT_ROOT/src"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX="$MINISAT_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      cd "$INSTALL_ROOT"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${MINISAT_ROOT}/lib' > /etc/ld.so.conf.d/minisat.conf"
        ldconfig
      fi
    else
      echo "MiniSat already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install RECORD: a single source file, which BinaryKnapsackBlock compiles
  # itself, so there is nothing to build here; its repository also holds a
  # large set of benchmark data, hence only source/ is checked out
  if [ "$install_record" -eq 1 ]; then
    echo "Installing or updating RECORD..."
    RECORD_ROOT="$(resolve_dep_root record)"
    if read_only "$RECORD_ROOT"; then
      :
    elif [ ! -d "$RECORD_ROOT/.git" ]; then
      CURRENT_INSTALL_FOLDER=${RECORD_ROOT}
      git clone --depth 1 --filter=blob:none --sparse https://gitlab.com/renanfernandofranco/record.git "$RECORD_ROOT"
      git -C "$RECORD_ROOT" sparse-checkout set source
    else
      git -C "$RECORD_ROOT" pull -q --ff-only
      echo "RECORD brought up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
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

  # Install Gurobi
  if [ "$install_gurobi" -eq 1 ]; then
    echo "Installing or updating Gurobi..."
    GUROBI_ROOT="$(resolve_dep_root gurobi)"
    GUROBI_INSTALLER="gurobi13.0.1_linux64.tar.gz"
    if version_differs "$GUROBI_ROOT" "$GUROBI_INSTALLER"; then
      set_aside "$GUROBI_ROOT"
      cd "$INSTALL_ROOT"
      curl -O "https://packages.gurobi.com/13.0/$GUROBI_INSTALLER"
      tar -xzf "$GUROBI_INSTALLER"
      rm "$GUROBI_INSTALLER"
      mv ./gurobi1301 "$GUROBI_ROOT"
      export GUROBI_HOME="${GUROBI_ROOT}/linux64"
      export PATH="${PATH}:${GUROBI_HOME}/bin"
      export LD_LIBRARY_PATH="${LD_LIBRARY_PATH}:${GUROBI_HOME}/lib"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${GUROBI_HOME}/lib' > /etc/ld.so.conf.d/gurobi.conf"
        ldconfig
      fi
      mark_version "$GUROBI_ROOT" "$GUROBI_INSTALLER"
    else
      echo "Gurobi already at its version."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install MOSEK: the tools archive of the latest 12.0.x version, whose
  # number is published next to it (a fixed one if it cannot be read); the
  # archive unpacks as mosek/<major.minor>/tools/platform/<platform>, and
  # MOSEK_ROOT is the mosek directory, which holds one directory per version
  if [ "$install_mosek" -eq 1 ]; then
    echo "Installing or updating MOSEK..."
    MOSEK_ROOT="$(resolve_dep_root mosek)"
    MOSEK_URL="https://download.mosek.com/stable"
    MOSEK_VERSION=$(curl -fsSL "${MOSEK_URL}/12.0/version" || true)
    if ! [[ "$MOSEK_VERSION" =~ ^12\.0\.[0-9]+$ ]]; then
      MOSEK_VERSION="12.0.0"
    fi
    if version_differs "$MOSEK_ROOT" "$MOSEK_VERSION"; then
      set_aside "$MOSEK_ROOT"
      if [ "$HAS_SUDO" -eq 1 ]; then
        apt-get install -y -q bzip2
      fi
      cd "$INSTALL_ROOT"
      if [ "$(uname -m)" == "aarch64" ]; then
        MOSEK_PLATFORM="linuxaarch64"
      else
        MOSEK_PLATFORM="linux64x86"
      fi
      MOSEK_INSTALLER="mosektools${MOSEK_PLATFORM}.tar.bz2"
      curl -fL -O "${MOSEK_URL}/${MOSEK_VERSION}/$MOSEK_INSTALLER"
      mkdir -p mosek-src
      tar -xjf "$MOSEK_INSTALLER" -C mosek-src
      rm "$MOSEK_INSTALLER"
      mv mosek-src/mosek "$MOSEK_ROOT"
      rm -rf mosek-src
      MOSEK_HOME="${MOSEK_ROOT}/${MOSEK_VERSION%.*}"
      MOSEK_HOME="${MOSEK_HOME}/tools/platform/${MOSEK_PLATFORM}"
      export PATH="${PATH}:${MOSEK_HOME}/bin"
      export LD_LIBRARY_PATH="${LD_LIBRARY_PATH}:${MOSEK_HOME}/bin"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${MOSEK_HOME}/bin' > /etc/ld.so.conf.d/mosek.conf"
        ldconfig
      fi
      mark_version "$MOSEK_ROOT" "$MOSEK_VERSION"
    else
      echo "MOSEK already at its version."
    fi
    echo "MOSEK needs a license (free for academic use, see"
    echo "https://www.mosek.com/products/academic-licenses/): put it in"
    echo "~/mosek/mosek.lic or point MOSEKLM_LICENSE_FILE to it."
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install SCIP
  if [ "$install_scip" -eq 1 ]; then
    echo "Installing or updating SCIP..."
    SCIP_ROOT="$(resolve_dep_root scip)"
    SCIP_INSTALLER="scip-9.2.1"
    if version_differs "$SCIP_ROOT" "$SCIP_INSTALLER"; then
      set_aside "$SCIP_ROOT"
      if [ "$HAS_SUDO" -eq 1 ]; then
        apt-get install -y -q gfortran libtbb-dev
      fi
      cd "$INSTALL_ROOT"
      curl -O "https://www.scipopt.org/download/release/$SCIP_INSTALLER.tgz"
      tar -xzf "$SCIP_INSTALLER.tgz"
      rm "$SCIP_INSTALLER.tgz"
      mv ./"$SCIP_INSTALLER" "$SCIP_ROOT"
      cd "$SCIP_ROOT"
      # Install PaPILO
      git clone https://github.com/scipopt/papilo.git
      cd papilo
      cmake -S . -B build -DCMAKE_INSTALL_PREFIX="${SCIP_ROOT}/papilo"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      cd "$SCIP_ROOT"
      scip_build_flags=(
        "-DCMAKE_INSTALL_PREFIX=${SCIP_ROOT}"
        "-DAUTOBUILD=ON"
        "-DZIMPL=OFF"
        "-DPAPILO_DIR=${SCIP_ROOT}/papilo"
        "-DTBB=ON"
        "-DOPENMP=ON"
        "-Wno-dev"
      )
      cmake -S . -B build "${scip_build_flags[@]}"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      cd "$INSTALL_ROOT"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${SCIP_ROOT}/lib' > /etc/ld.so.conf.d/scip.conf"
        ldconfig
      fi
      mark_version "$SCIP_ROOT" "$SCIP_INSTALLER"
    else
      echo "SCIP already at its version."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install HiGHS
  # HIPO=ON builds the HiPO interior point solver (HiGHS >= 1.14), which is
  # the only HiGHS solver able to handle convex QPs reliably; it needs a
  # system BLAS. HiGHS follows its branch: a run pulls what is new and builds
  # it again.
  if [ "$install_highs" -eq 1 ]; then
    echo "Installing or updating HiGHS..."
    HiGHS_ROOT="$(resolve_dep_root HiGHS)"
    if [ "$HAS_SUDO" -eq 1 ]; then
      apt-get install -y -q libopenblas-dev
    fi
    if git_latest https://github.com/ERGO-Code/HiGHS.git "$HiGHS_ROOT"; then
      cd "$HiGHS_ROOT"
      # BLA_VENDOR routes CMake to the system libopenblas: Ubuntu's
      # OpenBLASConfig.cmake advertises a lib/libopenblas.so path that
      # does not exist
      cmake -S . -B build -DFAST_BUILD=ON -DHIPO=ON -DBLA_VENDOR=OpenBLAS -DCMAKE_INSTALL_PREFIX="$HiGHS_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${HiGHS_ROOT}/lib' > /etc/ld.so.conf.d/highs.conf"
        ldconfig
      fi
    else
      echo "HiGHS already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install abLEMON
  # abLEMON, the maintained fork of LEMON that MCFLemonSolver needs, has no
  # Debian package: it is built from its latest release, i.e., the latest tag
  # of its repository.
  if [ "$install_lemon" -eq 1 ]; then
    echo "Installing or updating abLEMON..."
    LEMON_ROOT="$(resolve_dep_root abLEMON)"
    if git_latest https://github.com/dmeoli/abLEMON.git "$LEMON_ROOT" '^[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$LEMON_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON \
        -DCMAKE_INSTALL_PREFIX="$LEMON_ROOT" -DLEMON_BUILD_TESTS=NO \
        -DLEMON_BUILD_DEMOS=NO -DLEMON_BUILD_TOOLS=NO -DLEMON_BUILD_DOC=NO
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${LEMON_ROOT}/lib' > /etc/ld.so.conf.d/ablemon.conf"
        ldconfig
      fi
    else
      echo "abLEMON already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install DAQP
  # DAQP is built from its latest release, i.e., the latest tag of its
  # repository, rather than from its development branch.
  if [ "$install_daqp" -eq 1 ]; then
    echo "Installing or updating DAQP..."
    DAQP_ROOT="$(resolve_dep_root daqp)"
    if git_latest https://github.com/darnstrom/daqp.git "$DAQP_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$DAQP_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$DAQP_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${DAQP_ROOT}/lib' > /etc/ld.so.conf.d/daqp.conf"
        ldconfig
      fi
    else
      echo "DAQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install qpOASES
  # qpOASES is built from its latest release, i.e., the latest tag of its
  # repository, as a shared library whose replacements of the BLAS and LAPACK
  # routines it uses are renamed (QPOASES_AVOID_LA_NAMING_CONFLICTS), so that
  # they do not take the place of the BLAS and LAPACK of the other libraries;
  # its CMakeLists.txt asks for a CMake older than 3.5, which CMake 4 refuses
  # unless told otherwise.
  if [ "$install_qpoases" -eq 1 ]; then
    echo "Installing or updating qpOASES..."
    qpOASES_ROOT="$(resolve_dep_root qpOASES)"
    if git_latest https://github.com/coin-or/qpOASES.git "$qpOASES_ROOT" '^releases/[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$qpOASES_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON \
        -DQPOASES_BUILD_EXAMPLES=OFF -DQPOASES_AVOID_LA_NAMING_CONFLICTS=ON \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DCMAKE_INSTALL_PREFIX="$qpOASES_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${qpOASES_ROOT}/lib' > /etc/ld.so.conf.d/qpoases.conf"
        ldconfig
      fi
    else
      echo "qpOASES already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install ProxSuite
  # ProxSuite (ProxQP) is header-only: it is configured from its latest
  # release, without the SIMD vectorization that would need Simde and the
  # serialization that would need cereal, and only its headers and its CMake
  # configuration are installed.
  if [ "$install_proxsuite" -eq 1 ]; then
    echo "Installing or updating ProxSuite..."
    proxsuite_ROOT="$(resolve_dep_root proxsuite)"
    if git_latest https://github.com/Simple-Robotics/proxsuite.git "$proxsuite_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$proxsuite_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$proxsuite_ROOT" \
        -DBUILD_WITH_VECTORIZATION_SUPPORT=OFF -DBUILD_TESTING=OFF \
        -DBUILD_PYTHON_INTERFACE=OFF -DBUILD_DOCUMENTATION=OFF \
        -DPROXSUITE_BUILD_WITH_SERIALIZATION=OFF
      cmake --install build
    else
      echo "ProxSuite already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install PIQP
  # PIQP is built from its latest release, with its C++ interface alone (the
  # compiled library of its common templates and its headers), without the
  # C, Python and Matlab interfaces, the tests and the benchmarks.
  if [ "$install_piqp" -eq 1 ]; then
    echo "Installing or updating PIQP..."
    piqp_ROOT="$(resolve_dep_root piqp)"
    if git_latest https://github.com/PREDICT-EPFL/piqp.git "$piqp_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$piqp_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$piqp_ROOT" \
        -DBUILD_C_INTERFACE=OFF -DBUILD_PYTHON_INTERFACE=OFF -DBUILD_MATLAB_INTERFACE=OFF \
        -DBUILD_TESTS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_BENCHMARKS=OFF
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${piqp_ROOT}/lib' > /etc/ld.so.conf.d/piqp.conf"
        ldconfig
      fi
    else
      echo "PIQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install OSQP
  # OSQP is built from its latest release, with its builtin linear algebra
  # and in double precision, without the demo and the unit tests; the
  # version is given to its CMake, which otherwise writes 0.0.0 in it.
  if [ "$install_osqp" -eq 1 ]; then
    echo "Installing or updating OSQP..."
    osqp_ROOT="$(resolve_dep_root osqp)"
    if git_latest https://github.com/osqp/osqp.git "$osqp_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$osqp_ROOT"
      osqp_tag="$(git describe --tags --exact-match)"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$osqp_ROOT" \
        -DOSQP_VERSION="${osqp_tag#v}" -DOSQP_ALGEBRA_BACKEND=builtin \
        -DOSQP_BUILD_DEMO_EXE=OFF -DOSQP_BUILD_UNITTESTS=OFF
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${osqp_ROOT}/lib' > /etc/ld.so.conf.d/osqp.conf"
        ldconfig
      fi
    else
      echo "OSQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install qpmad
  # qpmad is header-only: it is configured from its latest release, and only
  # its headers and its CMake configuration are installed.
  if [ "$install_qpmad" -eq 1 ]; then
    echo "Installing or updating qpmad..."
    qpmad_ROOT="$(resolve_dep_root qpmad)"
    if git_latest https://github.com/asherikov/qpmad.git "$qpmad_ROOT" '^[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$qpmad_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$qpmad_ROOT"
      cmake --install build
    else
      echo "qpmad already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install HPIPM
  # HPIPM and BLASFEO, the linear algebra it is built on, are built from
  # their latest releases and installed in the same directory; BLASFEO is
  # built for a generic processor, so that the installation (e.g., the image
  # of the CI) also runs on a processor other than the one it was built on,
  # and the library of HPIPM finds that of BLASFEO next to it.
  if [ "$install_hpipm" -eq 1 ]; then
    echo "Installing or updating HPIPM..."
    HPIPM_ROOT="$(resolve_dep_root hpipm)"
    hpipm_blasfeo_new=0
    if git_latest https://github.com/giaf/blasfeo.git "${HPIPM_ROOT}/blasfeo-src" '^[0-9]+(\.[0-9]+)+$'; then
      cd "${HPIPM_ROOT}/blasfeo-src"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HPIPM_ROOT" \
        -DTARGET=GENERIC -DBLASFEO_EXAMPLES=OFF -DBUILD_SHARED_LIBS=ON
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      hpipm_blasfeo_new=1
    fi
    # HPIPM is built again also when BLASFEO, which it is built on, changed
    if git_latest https://github.com/giaf/hpipm.git "${HPIPM_ROOT}/hpipm-src" '^[0-9]+(\.[0-9]+)+$' ||
       [ "$hpipm_blasfeo_new" -eq 1 ]; then
      cd "${HPIPM_ROOT}/hpipm-src"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HPIPM_ROOT" \
        -DTARGET=GENERIC -DBLASFEO_PATH="$HPIPM_ROOT" -DHPIPM_TESTING=OFF \
        -DBUILD_SHARED_LIBS=ON -DCMAKE_INSTALL_RPATH='$ORIGIN'
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${HPIPM_ROOT}/lib' > /etc/ld.so.conf.d/hpipm.conf"
        ldconfig
      fi
    else
      echo "HPIPM already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install PERMON
  # PERMON, whose QP solvers PERMONMILPSolver uses, is built from its latest
  # release together with PETSc [see build_permon]; the library of PERMON
  # finds that of PETSc in the same directory.
  if [ "$install_permon" -eq 1 ]; then
    echo "Installing or updating PERMON..."
    PERMON_ROOT="$(resolve_dep_root permon)"
    mkdir -p "$PERMON_ROOT"
    if git_latest https://github.com/permon/permon.git "${PERMON_ROOT}/permon-src" '^v[0-9]+\.[0-9]+\.[0-9]+$' ||
       [ ! -f "${PERMON_ROOT}/lib/libpermon.so" ]; then
      build_permon "$PERMON_ROOT"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${PERMON_ROOT}/lib' > /etc/ld.so.conf.d/permon.conf"
        ldconfig
      fi
    else
      echo "PERMON already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install quadprog
  # quadprog has no library of its own: its C sources are compiled from its
  # latest release into one, which exports only the function that is called,
  # since the others have names (dot, axpy, ...) that other libraries export.
  # It is under the GPL, hence a MILPSolver built with it is too.
  if [ "$install_quadprog" -eq 1 ]; then
    echo "Installing or updating quadprog..."
    quadprog_ROOT="$(resolve_dep_root quadprog)"
    if git_latest https://github.com/quadprog/quadprog.git "$quadprog_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$quadprog_ROOT"
      mkdir -p lib
      echo "{ global: qpgen2_; local: *; };" > lib/quadprog.map
      cc -O2 -fPIC -shared -Wl,--version-script=lib/quadprog.map \
        -o lib/libquadprog.so quadprog/solve.QP.c \
        quadprog/linear-algebra.c quadprog/qr-update.c -lm
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${quadprog_ROOT}/lib' > /etc/ld.so.conf.d/quadprog.conf"
        ldconfig
      fi
    else
      echo "quadprog already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install Clarabel
  # The C interface of Clarabel (Clarabel.cpp) at its latest release, whose
  # library is built by cargo from the Rust solver it carries as a submodule;
  # its CMake installs nothing, hence the headers are taken from its include
  # directory and the library is copied into its lib directory.
  if [ "$install_clarabel" -eq 1 ]; then
    echo "Installing or updating Clarabel..."
    Clarabel_ROOT="$(resolve_dep_root clarabel)"
    if ! command -v cargo > /dev/null 2>&1 && [ "$HAS_SUDO" -eq 1 ]; then
      apt-get install -y -q cargo
    fi
    if git_latest https://github.com/oxfordcontrol/Clarabel.cpp.git "$Clarabel_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$Clarabel_ROOT/rust_wrapper"
      cargo build --release
      mkdir -p "$Clarabel_ROOT/lib"
      cp target/release/libclarabel_c.so "$Clarabel_ROOT/lib/"
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${Clarabel_ROOT}/lib' > /etc/ld.so.conf.d/clarabel.conf"
        ldconfig
      fi
    else
      echo "Clarabel already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install PIPS-IPM++
  # PIPS-IPM++ is consumed from its build tree (no install step); the fully
  # open-source build uses MUMPS as inner linear solver.
  if [ "$install_pips" -eq 1 ]; then
    echo "Installing or updating PIPS-IPM++..."
    PIPS_ROOT_DIR="$(resolve_dep_root pips-ipmpp)"
    if [ "$HAS_SUDO" -eq 1 ]; then
      apt-get install -y -q libopenmpi-dev gfortran liblapack-dev libmetis-dev libmumps-dev
    fi
    if git_latest https://gitlab.com/pips-ipmpp/pips-ipmpp.git "$PIPS_ROOT_DIR"; then
      cmake -S "$PIPS_ROOT_DIR" -B "$PIPS_ROOT_DIR/build" -DCMAKE_BUILD_TYPE=Release
      cmake --build "$PIPS_ROOT_DIR/build" -j "${MAX_JOBS}"
    else
      echo "PIPS-IPM++ already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install StOpt
  # StOpt follows its branch: a run pulls what is new and builds it again.
  if [ "$install_stopt" -eq 1 ]; then
    echo "Installing or updating StOpt..."
    StOpt_ROOT="$(resolve_dep_root StOpt)"
    if [ "$HAS_SUDO" -eq 1 ]; then
      # StOpt looks for BZip2 too, which the COIN-OR packages used to bring
      apt-get install -y -q zlib1g-dev libbz2-dev libboost-timer-dev libboost-random-dev libboost-mpi-dev
    fi
    if git_latest https://gitlab.com/stochastic-control/StOpt.git "$StOpt_ROOT"; then
      cd "$StOpt_ROOT"
      cmake -S . -B build \
            -DBUILD_PYTHON=OFF \
            -DBUILD_TEST=OFF \
            -DCMAKE_INSTALL_PREFIX="$StOpt_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      if [ "$HAS_SUDO" -eq 1 ]; then
        sh -c "echo '${StOpt_ROOT}/lib' > /etc/ld.so.conf.d/stopt.conf"
        ldconfig
      fi
    else
      echo "StOpt already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install Torch
  if [ "$install_torch" -eq 1 ]; then
    echo "Installing or updating Torch..."
    Torch_ROOT="$(resolve_dep_root torch)"
    TORCH_VERSION="2.12.0"
    if version_differs "$Torch_ROOT" "$TORCH_VERSION"; then
      set_aside "$Torch_ROOT"
      cd "$INSTALL_ROOT"
      TORCH_INSTALLER="libtorch-shared-with-deps-${TORCH_VERSION}%2Bcpu.zip"
      # -f fails on HTTP errors (no error page saved as a fake zip),
      # -L follows download.pytorch.org's redirect
      curl -fL -O "https://download.pytorch.org/libtorch/cpu/$TORCH_INSTALLER"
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
    CURRENT_INSTALL_FOLDER=""
  fi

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

  # Install abLEMON, the maintained fork of LEMON that MCFLemonSolver needs,
  # from its Homebrew tap
  if [ "$install_lemon" -eq 1 ]; then
    echo "Installing or updating abLEMON..."
    brew install dmeoli/ablemon/ablemon
    brew upgrade dmeoli/ablemon/ablemon
    LEMON_ROOT="$(brew --prefix ablemon)"
  fi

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

  # Install the FlatZinc backend that the FlatZincCSPSolver of CSPBlock runs as
  # an external process: the MiniZinc bundle, with the CP-SAT, Gecode and
  # Chuffed backends, is the cask minizincide, which links its minizinc into
  # the bin of Homebrew; the formula minizinc, which has no CP-SAT and no
  # Chuffed, would take the same link, and it is removed
  if [ "$install_flatzinc" -eq 1 ]; then
    echo "Installing the FlatZinc backend (the MiniZinc bundle)..."
    if brew list --formula minizinc >/dev/null 2>&1; then
      brew uninstall --formula minizinc
    fi
    brew install --cask minizincide
  fi

  # Install the planner that the FastDownwardSolver of PlanningBlock runs as an
  # external process: Fast Downward, built from its release by the installer
  # that ships with PlanningBlock, taken from its repository so that it is
  # there also when SMS++ itself is not installed
  if [ "$install_fastdownward" -eq 1 ]; then
    echo "Installing the planner Fast Downward..."
    FASTDOWNWARD_ROOT="$(resolve_dep_root fast-downward)"
    planningblock_raw="https://gitlab.com/smspp/planningblock/-/raw/develop"
    curl -fsSL "${planningblock_raw}/tools/install_fast_downward.sh" |
      bash -s -- --prefix="$FASTDOWNWARD_ROOT" --jobs="${MAX_JOBS}"
    # FastDownwardSolver looks for the driver fast-downward.py on the PATH,
    # where the bin of Homebrew is
    ln -sf "${FASTDOWNWARD_ROOT}/bin/fast-downward.py" \
           "$(brew --prefix)/bin/fast-downward.py"
  fi

  # Install CaDiCaL
  if [ "$install_cadical" -eq 1 ]; then
    echo "Installing CaDiCaL..."
    brew install cadical
  fi

  # Install MiniSat
  if [ "$install_minisat" -eq 1 ]; then
    echo "Installing MiniSat..."
    brew install minisat
  fi

  # Install RECORD: a single source file, which BinaryKnapsackBlock compiles
  # itself; only source/ of its repository is checked out
  if [ "$install_record" -eq 1 ]; then
    echo "Installing or updating RECORD..."
    RECORD_ROOT="${INSTALL_ROOT}/record"
    if read_only "$RECORD_ROOT"; then
      :
    elif [ ! -d "$RECORD_ROOT/.git" ]; then
      CURRENT_INSTALL_FOLDER=${RECORD_ROOT}
      git clone --depth 1 --filter=blob:none --sparse https://gitlab.com/renanfernandofranco/record.git "$RECORD_ROOT"
      git -C "$RECORD_ROOT" sparse-checkout set source
    else
      git -C "$RECORD_ROOT" pull -q --ff-only
      echo "RECORD brought up to date."
    fi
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

  # Install Gurobi
  if [ "$install_gurobi" -eq 1 ]; then
    echo "Installing or updating Gurobi..."
    GUROBI_ROOT="${INSTALL_ROOT}/gurobi"
    GUROBI_INSTALLER="gurobi13.0.1_macos_universal2.pkg"
    if version_differs "$GUROBI_ROOT" "$GUROBI_INSTALLER"; then
      set_aside "$GUROBI_ROOT"
      cd "$INSTALL_ROOT"
      curl -O "https://packages.gurobi.com/13.0/$GUROBI_INSTALLER"
      sudo installer -pkg "$GUROBI_INSTALLER" -target /
      rm "$GUROBI_INSTALLER"
      sudo mv /Library/gurobi1301 "$GUROBI_ROOT"
      export GUROBI_HOME="${GUROBI_ROOT}/macos_universal2"
      export PATH="${PATH}:${GUROBI_HOME}/bin"
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${GUROBI_HOME}/lib"
      # Fix non-default installation
      if [ "$INSTALL_ROOT" != "/Library" ]; then
        GUROBI_VERSION=$(ls "${GUROBI_HOME}/lib" | grep -E '^libgurobi[0-9]+\.dylib$' | sed -E 's/^libgurobi([0-9]+)\.dylib$/\1/' | head -n1)
        install_name_tool -id "${GUROBI_HOME}/lib/libgurobi${GUROBI_VERSION}.dylib" "${GUROBI_HOME}/lib/libgurobi${GUROBI_VERSION}.dylib"
        codesign -s - -f "${GUROBI_HOME}/lib/libgurobi${GUROBI_VERSION}.dylib" "${GUROBI_HOME}/lib/libgurobi${GUROBI_VERSION}.dylib"
      fi
      mark_version "$GUROBI_ROOT" "$GUROBI_INSTALLER"
    else
      echo "Gurobi already at its version."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install MOSEK: the tools archive of the latest 12.0.x version, as on
  # Linux; MOSEK 12 is built for Apple Silicon only
  if [ "$install_mosek" -eq 1 ]; then
    echo "Installing or updating MOSEK..."
    MOSEK_ROOT="${INSTALL_ROOT}/mosek"
    MOSEK_URL="https://download.mosek.com/stable"
    MOSEK_VERSION=$(curl -fsSL "${MOSEK_URL}/12.0/version" || true)
    if ! [[ "$MOSEK_VERSION" =~ ^12\.0\.[0-9]+$ ]]; then
      MOSEK_VERSION="12.0.0"
    fi
    if version_differs "$MOSEK_ROOT" "$MOSEK_VERSION"; then
      set_aside "$MOSEK_ROOT"
      cd "$INSTALL_ROOT"
      if [ "$(uname -m)" == "x86_64" ]; then # Intel arch
        echo "No MOSEK 12 for macOS x86_64; skipping MOSEK."
        install_mosek=0
        MOSEK_ROOT=""
      else # Apple Silicon arch
        MOSEK_INSTALLER="mosektoolsosxaarch64.tar.bz2"
        curl -fL -O "${MOSEK_URL}/${MOSEK_VERSION}/$MOSEK_INSTALLER"
        mkdir -p mosek-src
        tar -xjf "$MOSEK_INSTALLER" -C mosek-src
        rm "$MOSEK_INSTALLER"
        sudo mv mosek-src/mosek "$MOSEK_ROOT"
        rm -rf mosek-src
        MOSEK_HOME="${MOSEK_ROOT}/${MOSEK_VERSION%.*}"
        MOSEK_HOME="${MOSEK_HOME}/tools/platform/osxaarch64"
        export PATH="${PATH}:${MOSEK_HOME}/bin"
        export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${MOSEK_HOME}/bin"
      fi
      mark_version "$MOSEK_ROOT" "$MOSEK_VERSION"
    else
      echo "MOSEK already at its version."
    fi
    if [ "$install_mosek" -eq 1 ]; then
      echo "MOSEK needs a license (free for academic use, see"
      echo "https://www.mosek.com/products/academic-licenses/): put it in"
      echo "~/mosek/mosek.lic or point MOSEKLM_LICENSE_FILE to it."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install SCIP
  if [ "$install_scip" -eq 1 ]; then
    echo "Installing or updating SCIP..."
    SCIP_ROOT="${INSTALL_ROOT}/scip"
    SCIP_INSTALLER="scip-9.2.1"
    if version_differs "$SCIP_ROOT" "$SCIP_INSTALLER"; then
      set_aside "$SCIP_ROOT"
      brew install gcc tbb
      cd "$INSTALL_ROOT"
      curl -O "https://www.scipopt.org/download/release/$SCIP_INSTALLER.tgz"
      tar -xzf "$SCIP_INSTALLER.tgz"
      rm "$SCIP_INSTALLER.tgz"
      sudo mv ./"$SCIP_INSTALLER" "$SCIP_ROOT"
      cd "$SCIP_ROOT"
      # Install PaPILO
      git clone https://github.com/scipopt/papilo.git
      cd papilo
      cmake -S . -B build -DCMAKE_INSTALL_PREFIX="${SCIP_ROOT}/papilo"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      cd "$SCIP_ROOT"
      scip_build_flags=(
        "-DCMAKE_INSTALL_PREFIX=${SCIP_ROOT}"
        "-DAUTOBUILD=ON"
        "-DZIMPL=OFF"
        "-DPAPILO_DIR=${SCIP_ROOT}/papilo"
        "-DTBB=ON"
        "-DOPENMP=ON"
        "-Wno-dev"
      )
      cmake -S . -B build "${scip_build_flags[@]}"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      cd "$INSTALL_ROOT"
      export PATH="${PATH}:${SCIP_ROOT}/bin"
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${SCIP_ROOT}/lib"
      mark_version "$SCIP_ROOT" "$SCIP_INSTALLER"
    else
      echo "SCIP already at its version."
    fi
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install HiGHS
  # HIPO=ON builds the HiPO interior point solver (HiGHS >= 1.14), which is
  # the only HiGHS solver able to handle convex QPs reliably; on macOS the
  # BLAS is the Accelerate framework, so no extra dependency is needed.
  # HiGHS follows its branch: a run pulls what is new and builds it again.
  if [ "$install_highs" -eq 1 ]; then
    echo "Installing or updating HiGHS..."
    HiGHS_ROOT="${INSTALL_ROOT}/HiGHS"
    if git_latest https://github.com/ERGO-Code/HiGHS.git "$HiGHS_ROOT"; then
      cd "$HiGHS_ROOT"
      cmake -S . -B build -DFAST_BUILD=ON -DHIPO=ON -DCMAKE_INSTALL_PREFIX="$HiGHS_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
    else
      echo "HiGHS already up to date."
    fi
    export PATH="${PATH}:${HiGHS_ROOT}/bin"
    export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${HiGHS_ROOT}/lib"
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install DAQP
  # DAQP is built from its latest release, i.e., the latest tag of its
  # repository, rather than from its development branch.
  if [ "$install_daqp" -eq 1 ]; then
    echo "Installing or updating DAQP..."
    DAQP_ROOT="${INSTALL_ROOT}/daqp"
    if git_latest https://github.com/darnstrom/daqp.git "$DAQP_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$DAQP_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$DAQP_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${DAQP_ROOT}/lib"
    else
      echo "DAQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install qpOASES
  # qpOASES is built from its latest release, i.e., the latest tag of its
  # repository, as a shared library whose replacements of the BLAS and LAPACK
  # routines it uses are renamed (QPOASES_AVOID_LA_NAMING_CONFLICTS), so that
  # they do not take the place of the BLAS and LAPACK of the other libraries;
  # its CMakeLists.txt asks for a CMake older than 3.5, which CMake 4 refuses
  # unless told otherwise.
  if [ "$install_qpoases" -eq 1 ]; then
    echo "Installing or updating qpOASES..."
    qpOASES_ROOT="${INSTALL_ROOT}/qpOASES"
    if git_latest https://github.com/coin-or/qpOASES.git "$qpOASES_ROOT" '^releases/[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$qpOASES_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON \
        -DQPOASES_BUILD_EXAMPLES=OFF -DQPOASES_AVOID_LA_NAMING_CONFLICTS=ON \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DCMAKE_INSTALL_PREFIX="$qpOASES_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${qpOASES_ROOT}/lib"
    else
      echo "qpOASES already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install ProxSuite
  # ProxSuite (ProxQP) is header-only: it is configured from its latest
  # release, without the SIMD vectorization that would need Simde and the
  # serialization that would need cereal, and only its headers and its CMake
  # configuration are installed.
  if [ "$install_proxsuite" -eq 1 ]; then
    echo "Installing or updating ProxSuite..."
    proxsuite_ROOT="${INSTALL_ROOT}/proxsuite"
    if git_latest https://github.com/Simple-Robotics/proxsuite.git "$proxsuite_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$proxsuite_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$proxsuite_ROOT" \
        -DBUILD_WITH_VECTORIZATION_SUPPORT=OFF -DBUILD_TESTING=OFF \
        -DBUILD_PYTHON_INTERFACE=OFF -DBUILD_DOCUMENTATION=OFF \
        -DPROXSUITE_BUILD_WITH_SERIALIZATION=OFF
      cmake --install build
    else
      echo "ProxSuite already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install PIQP
  # PIQP is built from its latest release, with its C++ interface alone (the
  # compiled library of its common templates and its headers), without the
  # C, Python and Matlab interfaces, the tests and the benchmarks.
  if [ "$install_piqp" -eq 1 ]; then
    echo "Installing or updating PIQP..."
    piqp_ROOT="${INSTALL_ROOT}/piqp"
    if git_latest https://github.com/PREDICT-EPFL/piqp.git "$piqp_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$piqp_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$piqp_ROOT" \
        -DBUILD_C_INTERFACE=OFF -DBUILD_PYTHON_INTERFACE=OFF -DBUILD_MATLAB_INTERFACE=OFF \
        -DBUILD_TESTS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_BENCHMARKS=OFF
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${piqp_ROOT}/lib"
    else
      echo "PIQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install OSQP
  # OSQP is built from its latest release, with its builtin linear algebra
  # and in double precision, without the demo and the unit tests; the
  # version is given to its CMake, which otherwise writes 0.0.0 in it.
  if [ "$install_osqp" -eq 1 ]; then
    echo "Installing or updating OSQP..."
    osqp_ROOT="${INSTALL_ROOT}/osqp"
    if git_latest https://github.com/osqp/osqp.git "$osqp_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$osqp_ROOT"
      osqp_tag="$(git describe --tags --exact-match)"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$osqp_ROOT" \
        -DOSQP_VERSION="${osqp_tag#v}" -DOSQP_ALGEBRA_BACKEND=builtin \
        -DOSQP_BUILD_DEMO_EXE=OFF -DOSQP_BUILD_UNITTESTS=OFF
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${osqp_ROOT}/lib"
    else
      echo "OSQP already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install qpmad
  # qpmad is header-only: it is configured from its latest release, and only
  # its headers and its CMake configuration are installed.
  if [ "$install_qpmad" -eq 1 ]; then
    echo "Installing or updating qpmad..."
    qpmad_ROOT="${INSTALL_ROOT}/qpmad"
    if git_latest https://github.com/asherikov/qpmad.git "$qpmad_ROOT" '^[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$qpmad_ROOT"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$qpmad_ROOT"
      cmake --install build
    else
      echo "qpmad already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install HPIPM
  # HPIPM and BLASFEO, the linear algebra it is built on, are built from
  # their latest releases and installed in the same directory; BLASFEO is
  # built for a generic processor, so that the installation (e.g., the image
  # of the CI) also runs on a processor other than the one it was built on,
  # and the library of HPIPM finds that of BLASFEO next to it.
  if [ "$install_hpipm" -eq 1 ]; then
    echo "Installing or updating HPIPM..."
    HPIPM_ROOT="${INSTALL_ROOT}/hpipm"
    hpipm_blasfeo_new=0
    if git_latest https://github.com/giaf/blasfeo.git "${HPIPM_ROOT}/blasfeo-src" '^[0-9]+(\.[0-9]+)+$'; then
      cd "${HPIPM_ROOT}/blasfeo-src"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HPIPM_ROOT" \
        -DTARGET=GENERIC -DBLASFEO_EXAMPLES=OFF -DBUILD_SHARED_LIBS=ON
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      hpipm_blasfeo_new=1
    fi
    # HPIPM is built again also when BLASFEO, which it is built on, changed
    if git_latest https://github.com/giaf/hpipm.git "${HPIPM_ROOT}/hpipm-src" '^[0-9]+(\.[0-9]+)+$' ||
       [ "$hpipm_blasfeo_new" -eq 1 ]; then
      cd "${HPIPM_ROOT}/hpipm-src"
      cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HPIPM_ROOT" \
        -DTARGET=GENERIC -DBLASFEO_PATH="$HPIPM_ROOT" -DHPIPM_TESTING=OFF \
        -DBUILD_SHARED_LIBS=ON -DCMAKE_INSTALL_RPATH=@loader_path
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
      export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${HPIPM_ROOT}/lib"
    else
      echo "HPIPM already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install PERMON
  # PERMON, whose QP solvers PERMONMILPSolver uses, is built from its latest
  # release together with PETSc [see build_permon].
  if [ "$install_permon" -eq 1 ]; then
    echo "Installing or updating PERMON..."
    PERMON_ROOT="${INSTALL_ROOT}/permon"
    mkdir -p "$PERMON_ROOT"
    if git_latest https://github.com/permon/permon.git "${PERMON_ROOT}/permon-src" '^v[0-9]+\.[0-9]+\.[0-9]+$' ||
       [ ! -f "${PERMON_ROOT}/lib/libpermon.dylib" ]; then
      build_permon "$PERMON_ROOT"
    else
      echo "PERMON already up to date."
    fi
    export DYLD_LIBRARY_PATH="${DYLD_LIBRARY_PATH}:${PERMON_ROOT}/lib"
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install quadprog
  # quadprog has no library of its own: its C sources are compiled from its
  # latest release into one, which exports only the function that is called,
  # since the others have names (dot, axpy, ...) that other libraries export.
  # It is under the GPL, hence a MILPSolver built with it is too.
  if [ "$install_quadprog" -eq 1 ]; then
    echo "Installing or updating quadprog..."
    quadprog_ROOT="${INSTALL_ROOT}/quadprog"
    if git_latest https://github.com/quadprog/quadprog.git "$quadprog_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$quadprog_ROOT"
      mkdir -p lib
      cc -O2 -fPIC -dynamiclib -Wl,-exported_symbol,_qpgen2_ \
        -install_name "${quadprog_ROOT}/lib/libquadprog.dylib" \
        -o lib/libquadprog.dylib quadprog/solve.QP.c \
        quadprog/linear-algebra.c quadprog/qr-update.c
    else
      echo "quadprog already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install Clarabel
  # The C interface of Clarabel (Clarabel.cpp) at its latest release, whose
  # library is built by cargo from the Rust solver it carries as a submodule,
  # with the Rust of Homebrew; its CMake installs nothing, hence the headers
  # are taken from its include directory and the library is copied into its
  # lib directory, with its own path as its install name.
  if [ "$install_clarabel" -eq 1 ]; then
    echo "Installing or updating Clarabel..."
    Clarabel_ROOT="${INSTALL_ROOT}/clarabel"
    if ! command -v cargo > /dev/null 2>&1; then
      brew install rust
    fi
    if git_latest https://github.com/oxfordcontrol/Clarabel.cpp.git "$Clarabel_ROOT" '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
      cd "$Clarabel_ROOT/rust_wrapper"
      cargo build --release
      mkdir -p "$Clarabel_ROOT/lib"
      cp target/release/libclarabel_c.dylib "$Clarabel_ROOT/lib/"
      install_name_tool -id "${Clarabel_ROOT}/lib/libclarabel_c.dylib" \
        "$Clarabel_ROOT/lib/libclarabel_c.dylib"
    else
      echo "Clarabel already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # PIPS-IPM++ is not supported on macOS
  if [ "$install_pips" -eq 1 ]; then
    echo "Skipping PIPS-IPM++ (Linux only)."
    install_pips=0
  fi

  # Install StOpt
  # StOpt follows its branch: a run pulls what is new and builds it again.
  if [ "$install_stopt" -eq 1 ]; then
    echo "Installing or updating StOpt..."
    StOpt_ROOT="${INSTALL_ROOT}/StOpt"
    brew install zlib boost-mpi
    if git_latest https://gitlab.com/stochastic-control/StOpt.git "$StOpt_ROOT"; then
      cd "$StOpt_ROOT"
      cmake -S . -B build \
            -DBUILD_PYTHON=OFF \
            -DBUILD_TEST=OFF \
            -DCMAKE_INSTALL_PREFIX="$StOpt_ROOT"
      cmake --build build -j "${MAX_JOBS}"
      cmake --install build
    else
      echo "StOpt already up to date."
    fi
    cd "$INSTALL_ROOT"
    CURRENT_INSTALL_FOLDER=""
  fi

  # Install Torch
  if [ "$install_torch" -eq 1 ]; then
    echo "Installing or updating Torch..."
    Torch_ROOT="${INSTALL_ROOT}/torch"
    TORCH_VERSION="2.12.0"
    if version_differs "$Torch_ROOT" "$TORCH_VERSION"; then
      set_aside "$Torch_ROOT"
      cd "$INSTALL_ROOT"
      if [ "$(uname -m)" == "x86_64" ]; then # Intel arch
        # no prebuilt libtorch for macOS x86_64 past 2.2.2; Torch is optional
        echo "No prebuilt libtorch for macOS x86_64; skipping Torch."
      else # Apple Silicon arch
        TORCH_INSTALLER="libtorch-macos-arm64-${TORCH_VERSION}.zip"
        # -f fails on HTTP errors (no error page saved as a fake zip),
        # -L follows download.pytorch.org's redirect
        curl -fL -O "https://download.pytorch.org/libtorch/cpu/$TORCH_INSTALLER"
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
  # a CaDiCaL built from its source is not where extlib says (the package)
  if [ "${cadical_from_source:-0}" -eq 1 ] && [ -n "${CADICAL_ROOT:-}" ]; then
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
