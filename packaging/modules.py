"""The modules of SMS++ and their tools, as the packages see them.

This is the one table out of which gen_recipes.py writes the recipes of the
channels in this directory (Conan, Spack, Nix, AUR, MSYS2, xmake): a new
module of the umbrella is one row of MODULES, a new tool one row of TOOLS,
and then `./gen_recipes.py` rewrites every recipe. The acronym of a module
is the one of the other channels too: the vcpkg feature smspp[<acr>], the
Debian package libsmspp-<acr>, the conda package libsmspp-<acr>.

An external dependency is named here by an abstract name, which every recipe
maps to the package of its own channel; a module whose `required` externals
a channel does not have is left out of that channel, while an `optional`
one is used where the channel has it, the CMake of the module finding it or
doing without.
"""

# (directory, acronym, modules it needs, required externals, optional
#  externals, description); the core SMS++ is the acronym "core"; a private
#  submodule (e.g., BDMinQuadSolver), which the release tarball leaves
#  empty, enters only when its repository is public
MODULES = [
    ("SMS++", "core", [], ["boost", "eigen", "netcdf-cxx4"], [],
     "Core library of the SMS++ modelling framework"),
    ("BinaryKnapsackBlock", "bkb", ["core"], [], ["openmp"],
     "Binary knapsack Block and its dynamic programming Solver"),
    ("MCFBlock", "mcf", ["core"], [], [],
     "Min-cost flow Block"),
    ("CapacitatedFacilityLocationBlock", "cflb", ["bkb", "mcf"], [], [],
     "Capacitated facility location Block"),
    ("MMCFBlock", "mmcf", ["bkb", "mcf"], [], [],
     "Multicommodity min-cost flow Block"),
    ("LukFiBlock", "lukfi", ["core"], [], [],
     "Test functions for nonsmooth optimization"),
    ("UCBlock", "ucblock", ["core"], [], [],
     "Unit Commitment Block, its units and networks"),
    ("StochasticBlock", "stochastic", ["core"], [], [],
     "Stochastic Block and scenario sets"),
    ("TwoStageStochasticBlock", "tssb", ["stochastic"], [], [],
     "Two-stage stochastic Block"),
    ("MultiStageStochasticBlock", "mssb", ["tssb"], [], [],
     "Multi-stage stochastic Block"),
    ("SDDPBlock", "sddp", ["stochastic"], ["stopt"], ["openmp"],
     "Stochastic Dual Dynamic Programming Block"),
    ("InvestmentBlock", "investment", ["core"], [], [],
     "Investment (capacity expansion) Block"),
    ("SVMBlock", "svm", ["core"], [], ["libsvm", "liblinear"],
     "Support Vector Machine Block"),
    ("SingleFlowDCRBlock", "sfdcr", ["core"], [], [],
     "Single-flow delay-constrained routing Block"),
    ("SATBlock", "sat", ["core"], [], ["cadical", "minisat"],
     "SAT and weighted MaxSAT Block"),
    ("SatellitesBlock", "satellites", ["core"], [], [],
     "Satellite Constellation Design Problem Block"),
    ("MultiKnapsackAssignBlock", "mkab", ["bkb"], [], [],
     "Multiple knapsack assignment Block"),
    ("GeneralizedAssignmentBlock", "gab", ["bkb"], [], [],
     "Generalized assignment Block"),
    ("HQPBlock", "hqp", ["core"], [], [],
     "SMS++ Block and Solver for hierarchical (lexicographic) quadratic programs"),
    ("CSPBlock", "csp", ["core"], [], [],
     "SMS++ Block for constraint programming (CP) problems"),
    ("PlanningBlock", "planning", ["mcf"], [], [],
     "Classical planning Block, with flow structures for decomposition"),
    ("MILPSolver", "milp", ["core"], [],
     ["highs", "scip", "daqp", "qpoases", "proxsuite", "piqp", "osqp",
      "qpmad"],
     "MILP Solvers, on the open-source solvers of the channel"),
    ("BundleSolver", "bundle", ["milp"], [], [],
     "Bundle methods for nondifferentiable optimization"),
    ("SubGradSolver", "subgrad", ["core"], [], [],
     "Subgradient methods for nondifferentiable optimization"),
    ("LagrangianDualSolver", "lds", ["milp"], [], [],
     "Lagrangian dual Solver"),
    ("FrankWolfeSolver", "frankwolfe", ["core"], [], [],
     "Frank-Wolfe and Dantzig-Wolfe decomposition Solver"),
    ("BranchAndXSolver", "bnx", ["core"], [], [],
     "Relaxation-agnostic Branch-and-X Solver"),
    ("BendersDecompositionSolver", "bds", ["core"], [], [],
     "Generic Benders decomposition Solver"),
    ("MCFClassSolver", "mcfclass", ["mcf"], [], [],
     "Min-cost flow Solvers of MCFClass"),
    ("MCFLemonSolver", "mcflemon", ["mcf"], ["ablemon"], [],
     "Min-cost flow Solvers of abLEMON"),
    ("ScenarioReductionSolver", "srs", ["tssb"], [], [],
     "Scenario reduction Solvers"),
]

# (acronym of the command package, tool directories under tools/, modules it
#  needs, description); the package is smspp-<acronym>, the commands are
#  smspp_<tool directory>
TOOLS = [
    ("ucblock", ["ucblock_solver"], ["ucblock", "milp"],
     "Unit Commitment solver"),
    ("tssb", ["tssb_solver"], ["ucblock", "tssb", "milp"],
     "two-stage stochastic solver"),
    ("mssb", ["mssb_solver"], ["ucblock", "mssb", "milp"],
     "multi-stage stochastic solver"),
    ("sddp", ["sddp_solver"], ["ucblock", "sddp", "milp"],
     "SDDP solver"),
    ("investment", ["investmentblock_solver", "design_converter"],
     ["investment", "ucblock", "sddp", "mssb", "milp"],
     "capacity expansion solver and design converter"),
    ("svm", ["svm_solver"], ["svm", "milp"],
     "support vector machine trainer"),
    ("mcf", ["mcfblock_solver"], ["mcf", "mcfclass"],
     "min-cost flow solver"),
    ("bkb", ["bkblock_solver"], ["bkb"],
     "binary knapsack solver"),
    ("cflb", ["cflblock_solver"], ["cflb", "milp"],
     "capacitated facility location solver"),
    ("mmcf", ["mmcfblock_solver"], ["mmcf", "milp"],
     "multicommodity min-cost flow solver"),
    ("sfdcr", ["sfdcrblock_solver"], ["sfdcr", "milp"],
     "delay-constrained routing solver"),
    ("csp", ["cspblock_solver"], ["csp"],
     "constraint programming solver"),
    ("trace", ["trace"], ["sat", "milp", "bnx"],
     "trace of the search of the Solvers"),
    ("tools", ["block_solver", "chgcfg"], ["core"],
     "generic solver and configuration editor"),
]

# the modules that a tool links only when the build has them: its package
# needs those of the channel, and the tool is there without the others
TOOL_LINKS = {
    "ucblock": ["lds", "bundle"],
    "mmcf": ["lds", "bundle"],
}

# the name by which the CMake of the modules finds an optional external, so
# that a recipe can turn off the search of one its channel does not carry
# (or carries in a form that cannot be used)
CMAKE_NAME = {
    "highs": "HiGHS", "scip": "SCIP", "daqp": "DAQP", "qpoases": "qpOASES",
    "proxsuite": "proxsuite", "piqp": "piqp", "osqp": "osqp",
    "qpmad": "qpmad", "cadical": "CaDiCaL", "minisat": "MiniSat",
    "libsvm": "LIBSVM", "liblinear": "LIBLINEAR",
}

# the variable that tells the CMake of the modules where an external is: the
# umbrella reads defaults for them from extlib/, several under /opt, which a
# recipe overrides with the prefix of its channel, so that nothing outside
# the channel can be picked up on the machine that builds the package
ROOT_VAR = {
    "highs": "HiGHS_ROOT", "scip": "SCIP_ROOT", "daqp": "DAQP_ROOT",
    "qpoases": "qpOASES_ROOT", "proxsuite": "proxsuite_ROOT",
    "piqp": "piqp_ROOT", "osqp": "osqp_ROOT", "qpmad": "qpmad_ROOT",
    "cadical": "CADICAL_ROOT", "minisat": "MINISAT_ROOT",
    "libsvm": "LIBSVM_ROOT", "liblinear": "LIBLINEAR_ROOT",
    "stopt": "StOpt_ROOT", "ablemon": "LEMON_ROOT",
}

# the solvers that are never packaged: PIPS-IPM++, the C interface of
# Clarabel, HPIPM, PERMON and PDHCG are in no package, quadprog is under the
# GPL and Torch is not wanted in a package
NEVER = ["PIPS", "Clarabel", "quadprog", "HPIPM", "PERMON", "PDHCG", "Torch"]

# the solvers that are not redistributable, which a package never carries
# but which the recipes of Conan, Spack and Nix can build against a local
# installation, on request: (CMake name, variable of its installation)
LOCAL = {
    "cplex": ("CPLEX", "CPLEX_ROOT"),
    "gurobi": ("GUROBI", "GUROBI_ROOT"),
    "mosek": ("MOSEK", "MOSEK_ROOT"),
}

# the sources that BinaryKnapsackBlock compiles in when it finds them, under
# /opt by default: COMBO is for non-commercial use only, and neither is in a
# package, so every recipe turns their search off
NO_SOURCES = ["COMBO_ROOT", "RECORD_ROOT"]

# the executables that the install of a module carries besides its library,
# which go to the command package of the module where a channel splits
HELPERS = [
    ("bkb", "bkbench", "bkb"),
    ("cflb", "cfl2nc4", "cflb"),
    ("mcf", "dmx2nc4", "mcf"),
    ("ucblock", "nc4generator", "ucblock"),
]

# FastFlow, which the core fetches at configure time and every recipe gives
# it instead, at the commit the vcpkg port, the PPA and the formula pin: a
# commit, the head of master when the pin was last moved, since the only
# release, 3.0.0, is of 2020. Every pin of this file is in the other places
# of its source too, which `third_party.py check` compares and
# `third_party.py bump` moves all together
FASTFLOW = {
    "commit": "d476f66ab924d8d122f54b4b90aee00ef979aea8",
    "url": "https://github.com/fastflow/fastflow/archive/"
           "d476f66ab924d8d122f54b4b90aee00ef979aea8.tar.gz",
    "sha256": "fca23ce672fe12fe7cdbfa6955a982d6"
              "eb75816a00d2d97a93deba9b351f9c53",
}

# RECORD, the solver of RECORDBinaryKnapsackSolver in BinaryKnapsackBlock,
# which is a single source file with no tag: the file and its LICENSE at a
# fixed commit, which the release tarball carries [see third_party.py]
RECORD = {
    "commit": "8cfbb6fd2084e1aac4857069a10c565b7b927cd7",
    "files": {
        "source/RECORD.cpp":
            "a62886ad586f0b64efbd5c7f20e7075dcb9c674735e033f1250eb575990e5c96",
        "LICENSE":
            "c07f6ec57d7e3f1b18e47cf9d6ebebec76c6b141f780ecfe4993056b20b7bc5d",
    },
    "url": "https://gitlab.com/renanfernandofranco/record/-/raw/"
           "8cfbb6fd2084e1aac4857069a10c565b7b927cd7/",
}

# PBeFS, whose searches BranchAndXSolver and PlanningBlock run, and ADS, on
# which its parallel searches run and on whose pool of threads
# ThermalUnitDPSolver of UCBlock runs: the three modules take only their
# headers and download their sources when they are not installed, at the
# commit of PBeFS that all three pin in their cmake/PBeFS.cmake and at the
# commit of ADS that PBeFS pins, which are these two (PBeFS has no release);
# the release tarball carries them, without what a build does not use [see
# third_party.py]
PBEFS = {
    "commit": "048542802ce55aa64dabcc6e9968dcdcbb6d7132",
    "url": "https://github.com/dmeoli/PBeFS/archive/"
           "048542802ce55aa64dabcc6e9968dcdcbb6d7132.tar.gz",
    "sha256": "2ddf1d48ae5a48d1d8abc53638f6aa55"
              "207e159dddeebe98932d392bf7fa7b35",
    "drop": ["data", "docs", "manual", "packaging", "test"],
}
ADS = {
    "commit": "f58eda3dc34365071257d35564eadcfae8a72039",
    "url": "https://github.com/dmeoli/ADS/archive/"
           "f58eda3dc34365071257d35564eadcfae8a72039.tar.gz",
    "sha256": "0f198174b01ccd1af8015cda7267de39"
              "ae9a42ff9839004fc99186ed5fbe8a8e",
    "drop": [".github", "bench", "docs", "manual", "packaging", "results",
             "test"],
}

# StOpt, which SDDPBlock needs and which most channels do not carry, so that
# the recipes of this directory carry it as the Homebrew tap does
STOPT = {
    "version": "7.1",
    "url": "https://gitlab.com/stochastic-control/StOpt/-/archive/v7.1/"
           "StOpt-v7.1.tar.gz",
    "sha256": "8bee8f2aab097c91a791729cde34f50b"
              "062208a1ab1af4d62ee41dba24a9e5e7",
}

# abLEMON, the fork of LEMON that MCFLemonSolver needs, at least at the
# version that has what MCFLemonSolver asks of it, which the recipes of
# this directory carry as the Homebrew tap of abLEMON does
ABLEMON = {
    "version": "1.10.0",
    "min": "1.9.0",
    "url": "https://github.com/dmeoli/abLEMON/archive/refs/tags/"
           "1.10.0.tar.gz",
    "sha256": "3cd8716e69fd3d652a625762176633f4"
              "3e0edd949c849bcb63002c2c0255cdeb",
}

# netCDF-C++, which the core needs and which Conan Center and xmake-repo do
# not carry
NETCDF_CXX4 = {
    "version": "4.3.1",
    "url": "https://github.com/Unidata/netcdf-cxx4/archive/refs/tags/"
           "v4.3.1.tar.gz",
    "sha256": "e3fe3d2ec06c1c2772555bf1208d220a"
              "ab5fee186d04bd265219b0bc7a978edc",
}

HOMEPAGE = "https://smspp.gitlab.io/"
LICENSE = "LGPL-3.0-only"
SUMMARY = "Framework to model and solve block-structured optimization problems"
MAINTAINER = "Donato Meoli <donato.meoli@outlook.com>"


def closure(acrs):
    """The modules in acrs and all those they need, in table order."""
    needs = {m[1]: m[2] for m in MODULES}
    out, todo = set(), list(acrs)
    while todo:
        a = todo.pop()
        if a not in out:
            out.add(a)
            todo += needs[a]
    return [m[1] for m in MODULES if m[1] in out]
