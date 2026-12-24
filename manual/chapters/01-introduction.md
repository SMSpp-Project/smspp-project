# 1. Introduction {#ch-1}

We are concerned in this chapter with what SMS++ is, for whom this
manual is written and how it is organized. We first describe the
abstractions on which the framework rests and the catalog of its
`:Block`s and `:Solver`s ([§1.1](01-introduction.md#sec-1-1)), and then
the uses for which it is not meant ([§1.2](01-introduction.md#sec-1-2)).
Next, we state the audiences and the prerequisites
([§1.3](01-introduction.md#sec-1-3)), give the rationale of the four
parts of the manual ([§1.4](01-introduction.md#sec-1-4)), relate the
manual to the Doxygen reference and to the SMS++ Wiki
([§1.5](01-introduction.md#sec-1-5)), and close with the conventions of
style that recur throughout ([§1.6](01-introduction.md#sec-1-6)).

## 1.1 What SMS++ is {#sec-1-1}

SMS++ is a C++20 software framework for *structured* mathematical
optimization, meant for researchers and practitioners who have to
build, combine and solve models whose structure is exploited by the
algorithms. This manual covers version
0.8.0, released in November 2026 under the GNU Lesser General Public
License v3.0, together with the features that have entered its
development branch since then. Each of the latter is marked "(since
SMS++ 0.9.0)" where it is first mentioned in each chapter.

SMS++ rests on a small number of abstractions, none of which is
original in isolation: nested decomposition of a model, separation of
the semantics of a problem from its syntax, lazy propagation of
changes, and algorithmic reformulation. Less common (arguably) is that
SMS++ pursues all of them at the same time, in a single class
hierarchy, and at a level of generality that does not assume a
specific class of problems.

The central abstraction is the class
[`Block`](https://smspp.gitlab.io/smspp-project/d2/dbd/class_s_m_spp__di__unipi__it_1_1_block.html),
which represents "a part of a mathematical model with a
well-understood identity". A concrete `:Block` derived from it encodes
a class of problems with a specific structure (a min-cost flow
problem, a knapsack problem, a Unit Commitment problem, a stochastic
multi-stage program, an investment problem, and so on). A `Block` can
contain any number of `Variable`s and `Constraint`s and (at most) one
`Objective`, organized in *groups* (single objects, vectors,
multi-dimensional arrays, or lists for the dynamic case). It can also
contain any number of sub-`Block`s, recursively, and it can in turn be
a sub-`Block` of a father `Block`. Each `Block` admits two
representations of its model. The *physical* one is made of the data of
the problem in their natural form (a graph, a table of weights and
profits, a network of generating units), while the *abstract* one is
made of the explicit `Variable`s, `Constraint`s and `Objective` that a
general-purpose solver expects. The latter coexists with the former,
and it is built, for the most part, only on demand (cf.
[§3.3](03-mental-model.md#sec-3-3)).

A
[`Solver`](https://smspp.gitlab.io/smspp-project/df/d44/class_s_m_spp__di__unipi__it_1_1_solver.html)
is, in SMS++, anything that can compute on a `Block`, and any number
of them can be attached to the same `Block`. A specialized `:Solver`,
written for a specific `:Block`, reads the physical representation
directly, while a general-purpose one reads the abstract
representation. Since the two representations coexist, both kinds can
be attached at the same time to the same `Block`. Their interface is
uniform: a `Solver` can report
optimality, infeasibility, unboundedness, or a stop due to a limit on
time or iterations, and it can deliver on demand any number of
(possibly approximately optimal and approximately feasible) solutions.
Also, it can be invoked either synchronously or asynchronously (through
`compute_async()`).

Changes to a `Block` reach the `Solver`s listening to it (or to one of
its ancestors) through the
[`Modification`](https://smspp.gitlab.io/smspp-project/d1/d3c/class_s_m_spp__di__unipi__it_1_1_modification.html)
mechanism. Each `Solver` keeps a list of the `Modification`s that it
has not processed yet, and it reacts to them the next time it is
invoked (reoptimizing, if it can). A change made through either
representation also produces the `Modification`s that concern the
other one, which we call the *Janus discipline* (cf. [Chapter
8](08-modification-janus.md#ch-8)). A newer and complementary concept,
`Change`, adds to the notification the data needed to *apply* the
change to a different copy of the `Block` and, if requested, to *undo*
it (cf. [Chapter 16](16-change.md#ch-16)). The `:Change` classes of the
core and of the modules are listed in [Table 16.1](16-change.md#tab-16-1).

SMS++ also supports the *algorithmic reformulation* of a `Block` through the
R3 Block mechanism, by which a `Block` produces another `Block` that
represents a reformulation, a relaxation or a restriction of the original one,
together with the means to move solutions and `Modification`s between the two
(cf. [Chapter 10](10-r3block.md#ch-10)). It supports *configuration* through
the recursive `BlockConfig` and `BlockSolverConfig` classes (cf. [Chapter
11](11-configuration.md#ch-11)), and *coarse-grained parallel computation*
through recursive locks, asynchronous computation and the checkpointing of
`Solver`s (cf. [Chapter 17](17-parallel.md#ch-17)). Finally, it serializes
`Block`s, `Solution`s, `Configuration`s, `State`s and `Change`s to netCDF, a
binary hierarchical file format whose groups map naturally onto the nested
structure of a tree of `Block`s (cf. [Chapter
18](18-factories-netcdf.md#ch-18)).

The concrete `:Block` classes of the public modules cover, among
others, min-cost flow (`MCFBlock`), multicommodity flow and network
design (`MMCFBlock`), capacitated facility location
(`CapacitatedFacilityLocationBlock`), and the knapsack problem with
binary and continuous items
([`BinaryKnapsackBlock`](https://smspp.gitlab.io/smspp-project/dc/d2f/class_s_m_spp__di__unipi__it_1_1_binary_knapsack_block.html)).
Unit Commitment is covered by `UCBlock` together with the units and
the networks that it may contain (e.g., `ThermalUnitBlock`,
`BatteryUnitBlock`, `IntermittentUnitBlock`, `SlackUnitBlock` and
`DCNetworkBlock`), and so are two-stage and multi-stage stochastic
programs (`StochasticBlock`, `TwoStageStochasticBlock`,
`MultiStageStochasticBlock` and `SDDPBlock`) and strategic investment
(`InvestmentBlock`). Among the others are Support Vector Machines
(`SVMBlock`), SAT and weighted MaxSAT (`SATBlock`), hierarchical
quadratic programs (`HQPBlock`), the multiple knapsack assignment
problem (`MultiKnapsackAssignBlock`) and the generalized assignment
problem (`GeneralizedAssignmentBlock`, since SMS++ 0.9.0), the last two
as a set of `BinaryKnapsackBlock`s linked by assignment constraints.
Since SMS++ 0.9.0 the catalog also comprises the constraint
satisfaction problems of constraint programming (`CSPBlock`) and the
classical planning tasks (`PlanningBlock`), the latter as a set of
`MCFBlock`s linked by the operators.

As for the `:Solver` classes, a first group wraps external libraries:
`MCFSolver` wraps `MCFClass` and `MCFLemonSolver` abLEMON, the
`MILPSolver` family wraps CPLEX, Gurobi, MOSEK, HiGHS, SCIP, the
parallel interior-point solver PIPS-IPM++ and a number of convex QP
solvers, and `SDDPSolver` wraps StOpt. In the same way,
`LIBSVMSolver` and `LIBLINEARSolver` (for `SVMBlock`),
`CaDiCaLSATSolver` and `MiniSATSolver` (for `SATBlock`), and
`RECORDBinaryKnapsackSolver` and `COMBOBinaryKnapsackSolver` (for
`BinaryKnapsackBlock`) hand the problem to the codes of the same name,
while `FlatZincCSPSolver` (for `CSPBlock`, since SMS++ 0.9.0) runs an
external FlatZinc solver. A second group comprises specialized solvers
native to SMS++, among which are `DPBinaryKnapsackSolver`,
`ThermalUnitDPSolver`, `SDDPGreedySolver`, `SMOSolver` for `SVMBlock`,
`HQPSolver` and `HQPStageSolver` for `HQPBlock` (with `HQPDAQPSolver`,
since SMS++ 0.9.0, where DAQP is available), and
`ScenarioReductionSolver` and `CSSCScenarioReductionSolver` for the
scenario reduction problem. To these one has to add `BDMinQuadSolver`
for the master problems of the bundle methods and, since SMS++ 0.9.0,
`TableCSPSolver` for `CSPBlock` and `FASTQPAMILPSolver` for the convex
MIQPs with few rows. A third group
comprises generic native solvers that exploit the structure of the
model (`LagrangianDualSolver` and its derived class
`PrimalProximalHeur`, `BundleSolver` and its parallel variant
`ParallelBundleSolver`, `SubGradSolver`, `FrankWolfeSolver`,
`BendersDecompositionSolver`, `BranchAndXSolver`). To these,
`R3BSolver` (since SMS++ 0.9.0) adds the solution of a `Block` by a
`:Solver` of one of its reformulations, relaxations or restrictions,
and it is configured from file only.

This manual describes the framework, and it uses three `:Block`s of
the catalog throughout as worked examples (`MCFBlock`,
`BinaryKnapsackBlock` and `CapacitatedFacilityLocationBlock`), since
together they exercise the major concepts of SMS++ while remaining
small enough to be described in full.

## 1.2 What SMS++ is not {#sec-1-2}

We state here a few things that SMS++ is *not*, so that the reader can
decide quickly whether the framework fits the task at hand.

SMS++ is not an algebraic modeling language, since a `:Block` is C++
code written explicitly by its author. The framework does provide some
conveniences in the style of a modeling language, the main one being
the class
[`AbstractBlock`](https://smspp.gitlab.io/smspp-project/d3/dbd/class_s_m_spp__di__unipi__it_1_1_abstract_block.html),
which reads `.mps` files (and, not yet completely, `.lp` ones) and
exposes them as a `Block` with a single ("syntactic") abstract
representation. This class is, however, only a convenient entry point,
since the intended use of the framework is to write once, in C++, a
`:Block` that captures the *structure* of a class of problems, and then
to reuse it across applications.

SMS++ is not meant for the casual user, since it is written primarily
for experts in algorithms. Hence, its primary audience is not that of
an algebraic modeling language (practitioners who write a model in the
form $\min \{\, c x : A x \le b \,\}$ and hand it to a solver).
End users may nonetheless profit from the catalog of existing
`:Block`s and `:Solver`s, since, e.g., one who has to solve a Unit
Commitment problem can load an instance into a
[`UCBlock`](https://smspp.gitlab.io/smspp-project/df/d40/class_s_m_spp__di__unipi__it_1_1_u_c_block.html)
and attach a `:MILPSolver` to it without ever writing a `:Block`. Even
in this case, however, the idioms of the framework and the role of the
configuration are not always intuitive, and we recommend
reading at least Part I of this manual.

Furthermore, the interface of SMS++ is not yet stable, since the
framework is under active development and further changes, possibly
not backward compatible, are to be expected after the current public
release 0.8.0. Its concrete `:Block`s and `:Solver`s are tested by the
test suites of the project (the `tests/` repository and the `test/`
directory of each module); yet, their public interfaces may still
evolve, and the manual marks the features whose interface is not yet
settled (cf. [§1.6](01-introduction.md#sec-1-6)).

Finally, SMS++ is not tied to one solver, since besides its native
specialized solvers it relies on wrappers of a range of external
libraries: CPLEX, Gurobi, MOSEK, HiGHS, SCIP, PIPS-IPM++ and several
convex QP solvers (through the
[`MILPSolver`](https://smspp.gitlab.io/smspp-project/d7/d97/class_s_m_spp__di__unipi__it_1_1_m_i_l_p_solver.html)
family), `MCFClass` and abLEMON for min-cost flow, and StOpt for
Stochastic Dual Dynamic Programming (SDDP) of [Pereira and Pinto
1991](Z-bibliography.md#ref-pereira1991). Which of these external
dependencies to install is a choice of the user (cf. [Chapter
2](02-installation.md#ch-2)).

## 1.3 Audience and prerequisites {#sec-1-3}

We address three audiences, listed in decreasing order of
specificity.

The primary audience consists of *developers of algorithms*:
researchers, PhD students and practitioners who want to implement a
solution method that exploits the structure of an existing `Block`, or
to extend the framework with a new `:Block`, `:Solver`,
`:Modification` or `:Change`. For them, the manual is meant to fill
the gap between the slide decks that accompany the project and the
method-by-method Doxygen reference, by explaining the idioms and the
conventions that make SMS++ coherent.

A secondary audience consists of *authors of `Block`s*: researchers
who have to express a new class of structured problems as a `:Block`
and to expose it to the existing `:Solver`s. They have to understand
the framework well enough to take the decisions that come with a new
`:Block` (what is "physical" and what is "abstract", which
`:Modification`s to issue, what form of `:Solution` to produce). They
are best served by reading the complete manual, with particular
attention to Part II (the concepts) and to [Appendix
A](A-writing-block.md#app-A) (writing a new `:Block`).

A third audience consists of *sophisticated end users*, who have a
problem in hand, find an existing `:Block` that fits it, and want to
solve it with one of the existing `:Solver`s. They can read
selectively: Part I, the relevant recipe of Part III, and the Doxygen
pages of the `:Block` and of the `:Solver` of interest.

The technical prerequisites are a working knowledge of C++20
(concepts, ranges, smart pointers, lambdas, range-based `for`), some
familiarity with CMake and, for the development loop, with classical
Make, and a working C++20 compiler (a recent `gcc`, `clang` or MSVC).
Beyond these, one needs at least an operational understanding of the
optimization paradigms that the `:Block` of interest involves, and
Recipes [R4](R4-cfl-lagrangian.md#rec-R4) and
[R5](R5-cfl-benders.md#rec-R5) of Part III assume some familiarity
with Lagrangian and Benders decomposition.

## 1.4 How to read this manual {#sec-1-4}

This manual is organized in four parts, plus front and back matter,
whose rationale we give here in order to help the reader plan the
reading sequence that best suits the purpose at hand.

Part I (Chapters [1](01-introduction.md#ch-1) to
[3](03-mental-model.md#ch-3)) gives what is needed before the
concepts: besides this introduction, it comprises [Chapter
2](02-installation.md#ch-2), which covers the installation and the
first build only briefly, since the installation guide is
[Appendix E](E-installing.md#app-E) (cf. [§1.5](01-introduction.md#sec-1-5)). [Chapter
3](03-mental-model.md#ch-3) then gives the *mental model* of the
framework, i.e., `Block` and `Solver`, the two representations, the
lifecycle of a `Block` and the three running examples. A reader of
Part I only should have a coherent picture of what SMS++ is, if not
yet the means to write code against it.

Part II (Chapters [4](04-block.md#ch-4) to
[19](19-nondifferentiable.md#ch-19)) is the core of the manual, and
its chapters are ordered in such a way that each concept is introduced
before it is used. As a rule, a chapter introduces one concept, defines
it and locates it in the source tree and in the Doxygen reference. It
then states (and proves) the properties of the mechanism on which a
user can rely, and it usually illustrates the concept on one of the
three running examples.

Part III (recipes R1 to R5) collects five complete programs that
combine the concepts of Part II to solve recognizable tasks. They solve
an instance of min-cost flow (R1), reoptimize a knapsack (R2), and solve
a capacitated facility location (CFL) problem in three different ways
(R3), i.e., by its linear relaxation strengthened by separated cuts, by
its relaxation to min-cost flow and by Lagrangian relaxation. The last two
recipes solve the CFL again, with `LagrangianDualSolver` and
`PrimalProximalHeur` (R4) and with Benders cuts that the CFL `Block`
generates on the request of the MILP solver of the master (R5).
Each recipe lists the concepts it uses, gives the configuration files
and the algorithm (as code or as pseudocode), comments on them and
reports the expected output.

Part IV (Appendices [A](A-writing-block.md#app-A) to
[D](D-concept-block-map.md#app-D)) is the guide to *extending* the
framework with a new `:Block`, `:Solver`, `:Modification` or
`:Change`. [Appendix A](A-writing-block.md#app-A) develops from
scratch a minimum-viable `BinPackingBlock`, and Appendices
[B](B-writing-solver.md#app-B) and [C](C-writing-modification.md#app-C)
a `:Solver` and a `:Modification` / `:Change` for it. [Appendix
D](D-concept-block-map.md#app-D), instead, maps each concept of the manual to the
running example and to the section that exercises it, lists the
`:Block`s and the `:Solver`s that each module registers, and describes
the modules that no chapter develops.

A reader who already knows the concepts and wants a working program
may read Part I and then jump to the relevant recipe of Part III,
which names the concepts it uses, going back to Part II only as
needed. Conversely, a reader who wants the complete picture should
read in order, and use the recipes as the runnable counterparts of the
concepts.

## 1.5 Relation to the Doxygen reference and to the SMS++ Wiki {#sec-1-5}

This manual is one of three sources of documentation of SMS++, each
with a different role.

The Doxygen reference, at <https://smspp.gitlab.io/smspp-project/>,
documents the interface: the public classes, methods and fields
are given there with their signature, parameters, return value,
preconditions, postconditions and exceptions (and, for the better
documented classes, with the mathematics of what they compute). Its
pages are generated from the comments in the source files, which are
meant to be kept in step with the code, and they are the place where
one looks up a specific method. The manual does not duplicate them,
and it gives the Doxygen page of each class where the class is
introduced.

The SMS++ Wiki, at
<https://gitlab.com/smspp/smspp-project/-/wikis/home>, holds what does
not change from one version to the next, i.e., the conventions of the
development, the process of the merge requests and of the releases, and
the list of the releases. The instructions to install, build, customize
and troubleshoot the framework change with it, and are published with
the documentation of each release at
`https://smspp.gitlab.io/smspp-project/<version>/` (since SMS++ 0.9.0):
the installation guide, one section per channel, with the details of
each dependency for a build by hand, is
[Appendix E](E-installing.md#app-E) of this manual, while the guides to
customize the configuration, to troubleshoot the build and to use SMS++
from Python and with vcpkg are pages of the web site of the manual [see
[Customize the configuration](../guides/Customize-the-Configuration.md)
and [Troubleshooting](../guides/Troubleshooting.md)].
[Chapter 2](02-installation.md#ch-2) gives an overview of the build
system, and refers to them for the details.

This manual covers the concepts and the idioms of SMS++, i.e., why the
framework is made the way it is, how the abstractions fit together and
which properties of each mechanism one can rely upon (and under which
hypotheses). The recipes of Part III complement them with a few
representative complete uses of the framework.

The three are kept consistent with the development branch covered
(cf. [§1.1](01-introduction.md#sec-1-1)), although discrepancies may of
course survive. When they do, the source code is the ultimate
authority, the Doxygen reference comes second and this manual third,
and the reader is invited to report the discrepancy as an
issue of the umbrella project.

## 1.6 A note on style {#sec-1-6}

A few stylistic choices recur throughout the manual. Where the
interface of a feature is still under development, the section that
describes it opens with a *Status* note (e.g.,
[§9.7](09-solution.md#sec-9-7)). Where SMS++ does not support a use
that one might reasonably expect, this is stated explicitly. We do not compare
SMS++ with other modeling systems, on which a comparative literature
exists, since the manual is concerned with SMS++ only.

Code appears in two forms only: the declarations of the methods that a
user calls, and short examples of use (how to load a `Block`, attach a
`Solver`, issue a `Modification`, write a configuration file). Both are
written against the headers of the development branch covered (cf.
[§1.1](01-introduction.md#sec-1-1)). How a method is implemented is
given, where it matters, as pseudocode or in prose, and the main
properties on which a user can rely are stated as lemmas (or
propositions) with their proofs.

Claims about the behavior of a class point either to its Doxygen page
or to the file (and, where useful, the line) of the source where the
behavior is implemented or documented, and one can check each of them
by following the pointer.

[Chapter 2](02-installation.md#ch-2) turns next to the practical
question of how to fetch SMS++ and build it.
