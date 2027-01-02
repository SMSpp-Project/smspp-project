# --------------------------------------------------------------------------- #
#    Main CMake file for SMS++ umbrella project                               #
#                                                                             #
#    The goal of this list file is to provide a quick way to configure        #
#    and build all the SMS++ projects together. It doesn't do much besides    #
#    calling the list files of the subprojects.                               #
#                                                                             #
#                                Donato Meoli                                 #
#                         Dipartimento di Informatica                         #
#                             Universita' di Pisa                             #
# --------------------------------------------------------------------------- #
cmake_minimum_required(VERSION 3.24)
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/DeriveVersion.cmake)
smspp_derive_version(SMSPP_MODULE_VERSION)

# ----- Project definition and configuration -------------------------------- #
project(SMS++_project
        VERSION ${SMSPP_MODULE_VERSION}
        DESCRIPTION "The SMS++ Project"
        HOMEPAGE_URL https://gitlab.com/smspp-project
        LANGUAGES C CXX)

# This file can contain custom settings.
# Use it as an alternative to specify CMake variables manually with -D.
include(CMakeSettings.txt OPTIONAL)

option(BUILD_SHARED_LIBS "Build libraries as shared" ON)

# ----- Third-party sources of a release tarball ---------------------------- #
# The release tarball carries FastFlow, RECORD, PBeFS and ADS in
# third-party/, at the commits of packaging/modules.py [see
# packaging/third_party.py]: they are used in place of the FastFlow that
# SMS++ fetches, of a RECORD checkout and of the PBeFS and ADS that
# BranchAndXSolver, PlanningBlock and UCBlock fetch, so that a build of the
# tarball fetches nothing, unless something else is given on the command
# line.
set(_smspp_third_party "${CMAKE_CURRENT_SOURCE_DIR}/third-party")
if (EXISTS "${_smspp_third_party}/fastflow/ff" AND
    NOT FETCHCONTENT_SOURCE_DIR_FASTFLOW)
    set(FETCHCONTENT_SOURCE_DIR_FASTFLOW "${_smspp_third_party}/fastflow"
        CACHE PATH "The source tree of FastFlow, not fetched")
endif ()
if (EXISTS "${_smspp_third_party}/record/source/RECORD.cpp" AND
    NOT RECORD_ROOT)
    set(RECORD_ROOT "${_smspp_third_party}/record"
        CACHE PATH "The directory of RECORD, with source/RECORD.cpp")
endif ()
if (EXISTS "${_smspp_third_party}/pbefs/include/PBeFS" AND
    NOT FETCHCONTENT_SOURCE_DIR_PBEFS)
    set(FETCHCONTENT_SOURCE_DIR_PBEFS "${_smspp_third_party}/pbefs"
        CACHE PATH "The source tree of PBeFS, not fetched")
endif ()
if (EXISTS "${_smspp_third_party}/ads/include/ADS" AND
    NOT FETCHCONTENT_SOURCE_DIR_ADS)
    set(FETCHCONTENT_SOURCE_DIR_ADS "${_smspp_third_party}/ads"
        CACHE PATH "The source tree of ADS, not fetched")
endif ()

# A DLL exports all its symbols, as a shared library does elsewhere, where
# the variable is ignored
set(CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS ON CACHE BOOL
        "Force export of all symbols of a DLL")
# The linker of MinGW, which the variable does not concern, exports all the
# symbols of a DLL only where no object it links marks some for export
# (e.g., those of Boost in the static StOpt that SDDPBlock links)
if (MINGW)
    string(APPEND CMAKE_SHARED_LINKER_FLAGS " -Wl,--export-all-symbols")
endif ()

# Define options for modules in the order of the blocks and solvers

macro(smspp_option option_name option_description)
    string(REPLACE "BUILD_" "" dir ${option_name})
    # if the submodule is already initialized...
    if (EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${dir}/CMakeLists.txt")
        # ... then set the default option to ON...
        option(${option_name} "${option_description}" ON)
    else ()
        # ... otherwise set the default option to OFF
        option(${option_name} "${option_description}" OFF)
    endif ()
endmacro()

# Blocks
smspp_option(BUILD_BinaryKnapsackBlock "Build BinaryKnapsackBlock")
smspp_option(BUILD_UCBlock "Build UCBlock")
smspp_option(BUILD_MCFBlock "Build MCFBlock")
smspp_option(BUILD_MMCFBlock "Build MMCFBlock")
smspp_option(BUILD_LukFiBlock "Build LukFiBlock")
smspp_option(BUILD_StochasticBlock "Build StochasticBlock")
smspp_option(BUILD_SDDPBlock "Build SDDPBlock")
smspp_option(BUILD_CapacitatedFacilityLocationBlock "Build CapacitatedFacilityLocationBlock")
smspp_option(BUILD_InvestmentBlock "Build InvestmentBlock")
smspp_option(BUILD_TwoStageStochasticBlock "Build TwoStageStochasticBlock")
smspp_option(BUILD_MultiStageStochasticBlock "Build MultiStageStochasticBlock")
smspp_option(BUILD_SVMBlock "Build SVMBlock")
smspp_option(BUILD_SingleFlowDCRBlock "Build SingleFlowDCRBlock")
smspp_option(BUILD_SATBlock "Build SATBlock")
smspp_option(BUILD_SatellitesBlock "Build SatellitesBlock")
smspp_option(BUILD_MultiKnapsackAssignBlock "Build MultiKnapsackAssignBlock")
smspp_option(BUILD_GeneralizedAssignmentBlock "Build GeneralizedAssignmentBlock")
smspp_option(BUILD_HQPBlock "Build HQPBlock")
smspp_option(BUILD_CSPBlock "Build CSPBlock")
smspp_option(BUILD_PlanningBlock "Build PlanningBlock")

# Solvers
smspp_option(BUILD_MILPSolver "Build MILPSolver")
smspp_option(BUILD_BendersDecompositionSolver "Build BendersDecompositionSolver")
smspp_option(BUILD_BranchAndXSolver "Build BranchAndXSolver")
smspp_option(BUILD_FrankWolfeSolver "Build FrankWolfeSolver")
smspp_option(BUILD_BundleSolver "Build BundleSolver")
smspp_option(BUILD_SubGradSolver "Build SubGradSolver")
smspp_option(BUILD_LagrangianDualSolver "Build LagrangianDualSolver")
smspp_option(BUILD_MCFClassSolver "Build MCFClassSolver")
smspp_option(BUILD_MCFLemonSolver "Build MCFLemonSolver")
smspp_option(BUILD_ScenarioReductionSolver "Build ScenarioReductionSolver")
smspp_option(BUILD_BDMinQuadSolver "Build BDMinQuadSolver")

smspp_option(BUILD_tools "Build tools")
smspp_option(BUILD_tests "Build system tests")
smspp_option(BUILD_experiments "Build the computational studies of the papers")

# Read the dependencies default location from a file written in a
# bash-style syntax since it is shared with the other hand-written Makefiles,
# so we define a function to convert these macros written as `lhs = rhs` into
# their equivalent cmake variants, i.e., `set(lhs rhs)`, avoiding comments.
macro(makefile_macros_to_cmake file)
    FILE(STRINGS ${file} paths)
    foreach (path IN LISTS paths)
        if (path) # ignore empty lines, i.e., \n
            # makes empty the comment lines, i.e., those start with #, and
            # those that define a macro of make by :=, which only make reads
            # [see makefile-default-paths-mingw]...
            string(REGEX REPLACE "^[ \t]*[#].*" "" path ${path})
            string(REGEX REPLACE ".*:=.*" "" path "${path}")
            if (path) # ... and then ignore them

                string(REGEX MATCH ".*[=]" lhs "${path}") # retrieve the lhs
                string(REGEX REPLACE "=" "" lhs ${lhs}) # remove =
                # remove tab or white spaces from head
                string(STRIP "${lhs}" lhs)

                # if it's not already defined before in custom makefile-paths...
                if (NOT DEFINED ${lhs})
                    # then read its rhs...
                    string(REGEX MATCH "[=].*" rhs "${path}") # retrieve the rhs
                    # remove comments starting with # from tails, if any
                    string(REGEX REPLACE "[#].*" "" rhs ${rhs})
                    string(REGEX REPLACE "=" "" rhs ${rhs}) # remove =
                    string(REGEX REPLACE "\"" "" rhs ${rhs}) # remove ", if any
                    # remove tab or white space from head or tail
                    string(STRIP "${rhs}" rhs)
                    # the root of MSYS2 and the prefix of its environment
                    if (DEFINED SMSppMSYS)
                        string(REPLACE "$(SMSppMINGW)" "${SMSppMINGW}" rhs
                               "${rhs}")
                        string(REPLACE "$(SMSppMSYS)" "${SMSppMSYS}" rhs
                               "${rhs}")
                    endif ()

                    # ... and if it is not a default path in Unix...
                    if (NOT (rhs STREQUAL /usr OR
                            rhs STREQUAL /usr/local))
                        # ... then set the one defined in makefile-default-paths-*
                        set("${lhs}" ${rhs})
                        #message(STATUS "Specify ${lhs}: " ${rhs})
                    endif ()
                endif ()

                unset(lhs)
                unset(rhs)
            endif ()
        endif ()
    endforeach ()

    unset(path)
    unset(paths)
endmacro()

# firstly, set the custom makefile-paths, if any...
if (EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/extlib/makefile-paths")
    makefile_macros_to_cmake(extlib/makefile-paths)
endif ()
# ... then set the default other ones ignoring those already previously set,
# according to the specific OS. A package turns them off, so that what a
# machine has under the default locations (e.g., /opt) is not built into it
option(SMSPP_EXTLIB_DEFAULTS
        "Look for the dependencies in the default locations of extlib/" ON)
if (SMSPP_EXTLIB_DEFAULTS)
    if (UNIX)
        if (APPLE)
            makefile_macros_to_cmake(extlib/makefile-default-paths-macos)
        else ()
            makefile_macros_to_cmake(extlib/makefile-default-paths-linux)
        endif ()
    elseif (MINGW)
        # in a shell of MSYS2: its root, e.g., C:/msys64, and the prefix of
        # its environment, e.g., C:/msys64/ucrt64, which the file names as
        # $(SMSppMSYS) and $(SMSppMINGW)
        execute_process(COMMAND cygpath -m /
                        OUTPUT_VARIABLE SMSppMSYS
                        OUTPUT_STRIP_TRAILING_WHITESPACE)
        string(REGEX REPLACE "/$" "" SMSppMSYS "${SMSppMSYS}")
        set(SMSppMINGW "${SMSppMSYS}$ENV{MINGW_PREFIX}")
        makefile_macros_to_cmake(extlib/makefile-default-paths-mingw)
    elseif (WIN32)
        makefile_macros_to_cmake(extlib/makefile-default-paths-win)
    endif ()
endif ()

# ----- Handle dependencies ------------------------------------------------- #
# Resolve dependencies before adding subdirectories: each line is a module
# followed by the modules it needs directly, which its option switches on;
# the pass is repeated until nothing changes, so that a module also switches
# on what its dependencies need (e.g., ScenarioReductionSolver turns on
# TwoStageStochasticBlock, and this one StochasticBlock), whatever the order
# of the lines
set(SMSPP_MODULE_DEPENDENCIES
        # Blocks
        "MMCFBlock MCFBlock BinaryKnapsackBlock"
        "TwoStageStochasticBlock StochasticBlock"
        "MultiStageStochasticBlock TwoStageStochasticBlock"
        "SDDPBlock StochasticBlock"
        "CapacitatedFacilityLocationBlock MCFBlock BinaryKnapsackBlock"
        "MultiKnapsackAssignBlock BinaryKnapsackBlock"
        "GeneralizedAssignmentBlock BinaryKnapsackBlock"
        "PlanningBlock MCFBlock"
        # Solvers
        "BundleSolver MILPSolver"
        "LagrangianDualSolver MILPSolver"
        "MCFClassSolver MCFBlock"
        "MCFLemonSolver MCFBlock"
        "ScenarioReductionSolver TwoStageStochasticBlock")

set(_smspp_changed ON)
while (_smspp_changed)
    set(_smspp_changed OFF)
    foreach (_smspp_line IN LISTS SMSPP_MODULE_DEPENDENCIES)
        string(REPLACE " " ";" _smspp_needs "${_smspp_line}")
        list(POP_FRONT _smspp_needs _smspp_module)
        if (BUILD_${_smspp_module})
            foreach (_smspp_dep IN LISTS _smspp_needs)
                if (NOT BUILD_${_smspp_dep})
                    set(BUILD_${_smspp_dep} ON)
                    set(_smspp_changed ON)
                endif ()
            endforeach ()
        endif ()
    endforeach ()
endwhile ()

# ----- Initialize submodules ----------------------------------------------- #
macro(init_submodule name)
    # if the submodule is not initialized...
    if (NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${name}/CMakeLists.txt")
        execute_process(
                COMMAND git submodule update --init --recursive ${name}
                WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR})
    endif ()
endmacro()

# smspp_check_module() and the functions of the modules, which the modules
# call before SMS++ is added below [see SMS++/cmake/CheckModule.cmake and
# SMS++/cmake/SMSppModule.cmake]: the core, which every module needs, is
# initialized here, since a build of a single module (e.g., in its CI) may
# start with no submodule checked out
init_submodule(SMS++)
include(${CMAKE_CURRENT_SOURCE_DIR}/SMS++/cmake/CheckModule.cmake OPTIONAL)
include(${CMAKE_CURRENT_SOURCE_DIR}/SMS++/cmake/SMSppModule.cmake OPTIONAL)

# ----- Testing ------------------------------------------------------------- #
# Enable testing at the top level, so that the per-module tests are
# reachable by ctest from the build root even when the system tests
# (BUILD_tests) are not built; CTest defines BUILD_TESTING (default ON).
# CTest also gives each test a default timeout of 1500 s, which the
# batteries of the bundle and of the decompositions exceed: 0 leaves the
# tests with no timeout, unless they have one of their own.
set(DART_TESTING_TIMEOUT 0 CACHE STRING "Default timeout of a test (s)")
include(CTest)

# ----- Subprojects --------------------------------------------------------- #
# The core library, required by all other SMS++ modules, is always built
# (last, below), also when no other module is checked out.
# Requires Boost (headers only), netCDF-C++ and Eigen3.

# Blocks
if (BUILD_BinaryKnapsackBlock)
    init_submodule(BinaryKnapsackBlock)
    add_subdirectory(BinaryKnapsackBlock)
endif ()

if (BUILD_UCBlock)
    init_submodule(UCBlock)
    add_subdirectory(UCBlock)
endif ()

if (BUILD_MCFBlock)
    init_submodule(MCFBlock)
    add_subdirectory(MCFBlock)
endif ()

if (BUILD_MMCFBlock)
    init_submodule(MMCFBlock)
    add_subdirectory(MMCFBlock)
endif ()

if (BUILD_LukFiBlock)
    init_submodule(LukFiBlock)
    add_subdirectory(LukFiBlock)
endif ()

if (BUILD_StochasticBlock)
    init_submodule(StochasticBlock)
    add_subdirectory(StochasticBlock)
endif ()

if (BUILD_SDDPBlock)
    init_submodule(SDDPBlock)
    add_subdirectory(SDDPBlock)
endif ()

if (BUILD_CapacitatedFacilityLocationBlock)
    init_submodule(CapacitatedFacilityLocationBlock)
    add_subdirectory(CapacitatedFacilityLocationBlock)
endif ()

if (BUILD_TwoStageStochasticBlock)
    init_submodule(TwoStageStochasticBlock)
    add_subdirectory(TwoStageStochasticBlock)
endif ()

if (BUILD_InvestmentBlock)
    init_submodule(InvestmentBlock)
    add_subdirectory(InvestmentBlock)
endif ()

if (BUILD_MultiStageStochasticBlock)
    init_submodule(MultiStageStochasticBlock)
    add_subdirectory(MultiStageStochasticBlock)
endif ()

if (BUILD_SVMBlock)
    init_submodule(SVMBlock)
    add_subdirectory(SVMBlock)
endif ()

if (BUILD_SingleFlowDCRBlock)
    init_submodule(SingleFlowDCRBlock)
    add_subdirectory(SingleFlowDCRBlock)
endif ()

if (BUILD_SATBlock)
    init_submodule(SATBlock)
    add_subdirectory(SATBlock)
endif ()

if (BUILD_SatellitesBlock)
    init_submodule(SatellitesBlock)
    add_subdirectory(SatellitesBlock)
endif ()

if (BUILD_MultiKnapsackAssignBlock)
    init_submodule(MultiKnapsackAssignBlock)
    add_subdirectory(MultiKnapsackAssignBlock)
endif ()

if (BUILD_GeneralizedAssignmentBlock)
    init_submodule(GeneralizedAssignmentBlock)
    add_subdirectory(GeneralizedAssignmentBlock)
endif ()

if (BUILD_HQPBlock)
    init_submodule(HQPBlock)
    add_subdirectory(HQPBlock)
endif ()

if (BUILD_CSPBlock)
    init_submodule(CSPBlock)
    add_subdirectory(CSPBlock)
endif ()

if (BUILD_PlanningBlock)
    init_submodule(PlanningBlock)
    add_subdirectory(PlanningBlock)
endif ()

# Solvers
if (BUILD_MILPSolver)
    init_submodule(MILPSolver)
    add_subdirectory(MILPSolver)
endif ()

if (BUILD_BendersDecompositionSolver)
    init_submodule(BendersDecompositionSolver)
    add_subdirectory(BendersDecompositionSolver)
endif ()

if (BUILD_BranchAndXSolver)
    init_submodule(BranchAndXSolver)
    add_subdirectory(BranchAndXSolver)
endif ()

if (BUILD_FrankWolfeSolver)
    init_submodule(FrankWolfeSolver)
    add_subdirectory(FrankWolfeSolver)
endif ()

if (BUILD_BundleSolver)
    init_submodule(BundleSolver)
    add_subdirectory(BundleSolver)
endif ()

if (BUILD_SubGradSolver)
    init_submodule(SubGradSolver)
    add_subdirectory(SubGradSolver)
endif ()

if (BUILD_LagrangianDualSolver)
    init_submodule(LagrangianDualSolver)
    add_subdirectory(LagrangianDualSolver)
endif ()

if (BUILD_MCFClassSolver)
    init_submodule(MCFClassSolver)
    add_subdirectory(MCFClassSolver)
endif ()

if (BUILD_MCFLemonSolver)
    init_submodule(MCFLemonSolver)
    add_subdirectory(MCFLemonSolver)
endif ()

if (BUILD_ScenarioReductionSolver)
    init_submodule(ScenarioReductionSolver)
    add_subdirectory(ScenarioReductionSolver)
endif ()

if (BUILD_BDMinQuadSolver)
    init_submodule(BDMinQuadSolver)
    add_subdirectory(BDMinQuadSolver)
endif ()

# The modules that fetch PBeFS (BranchAndXSolver, PlanningBlock, UCBlock)
# share one copy of it, the one of the first that is added, so that the
# commit that each of the others pins in its cmake/PBeFS.cmake would be
# ignored: they have to pin the same one, unless a source tree is given
if (NOT FETCHCONTENT_SOURCE_DIR_PBEFS)
    set(_smspp_pbefs_pins "")
    foreach (_m BranchAndXSolver PlanningBlock UCBlock)
        set(_f "${CMAKE_CURRENT_SOURCE_DIR}/${_m}/cmake/PBeFS.cmake")
        if (BUILD_${_m} AND EXISTS "${_f}")
            file(STRINGS "${_f}" _pin REGEX "^set\\([A-Z]+_PBEFS_COMMIT ")
            string(REGEX MATCH "[0-9a-f]+$" _pin "${_pin}")
            list(APPEND _smspp_pbefs_pins "${_m} ${_pin}")
            list(APPEND _smspp_pbefs_commits "${_pin}")
        endif ()
    endforeach ()
    list(REMOVE_DUPLICATES _smspp_pbefs_commits)
    list(LENGTH _smspp_pbefs_commits _n)
    if (_n GREATER 1)
        string(REPLACE ";" ", " _smspp_pbefs_pins "${_smspp_pbefs_pins}")
        message(FATAL_ERROR "the modules pin different commits of PBeFS "
                "(${_smspp_pbefs_pins}), of which only the first would be "
                "used: pin the same one, or give "
                "FETCHCONTENT_SOURCE_DIR_PBEFS")
    endif ()
    unset(_smspp_pbefs_pins)
    unset(_smspp_pbefs_commits)
    unset(_n)
    unset(_pin)
    unset(_f)
endif ()

# ----- Tools --------------------------------------------------------------- #
if (BUILD_tools)
    init_submodule(tools)
    add_subdirectory(tools)
endif ()

# ----- System tests -------------------------------------------------------- #
if (BUILD_tests)
    init_submodule(tests)
    add_subdirectory(tests)
    enable_testing()
endif ()

# ----- Experiments --------------------------------------------------------- #
# The computational studies of the papers are a private submodule, which
# .gitmodules marks "update = none" so that a recursive clone or update skips
# it: it is built only when whoever has access has initialized it.
if (BUILD_experiments AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/experiments/CMakeLists.txt")
    add_subdirectory(experiments)
endif ()

# ----- SMS++ --------------------------------------------------------------- #
add_subdirectory(SMS++)

# ----- Binary packages ----------------------------------------------------- #
# cpack packs what the build installs, i.e. the libraries, the headers and the
# tools of the enabled modules, in the archives the release pipeline publishes
set(CPACK_PACKAGE_NAME ${PROJECT_NAME})
set(CPACK_PACKAGE_VENDOR "SMS++ Project")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY ${PROJECT_DESCRIPTION})
set(CPACK_PACKAGE_HOMEPAGE_URL ${PROJECT_HOMEPAGE_URL})
set(CPACK_PACKAGE_VERSION ${PROJECT_VERSION})
set(CPACK_PACKAGE_FILE_NAME
        "${PROJECT_NAME}-${PROJECT_VERSION}-${CMAKE_SYSTEM_NAME}")
set(CPACK_RESOURCE_FILE_LICENSE ${CMAKE_CURRENT_SOURCE_DIR}/LICENSE)
set(CPACK_SOURCE_GENERATOR "")
include(CPack)

# --------------------------------------------------------------------------- #
