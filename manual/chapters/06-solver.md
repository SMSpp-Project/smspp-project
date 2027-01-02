# 6. Solver {#ch-6}

[Source: [`SMS++/include/Solver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h), [`CDASolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/CDASolver.h),
[`ThinComputeInterface.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h),
[`MILPSolver/include/MILPSolver.h`](https://gitlab.com/smspp/milpsolver/-/blob/develop/include/MILPSolver.h)]

We are concerned in this chapter with the `Solver`, i.e., the algorithm that
is attached to a `Block` and solves it (or, more generally, "computes" on it),
and with the uniform interface through which a program drives any `:Solver`,
whatever the problem and the method. We first describe what a `Solver` is and
how it interacts with its `Block` ([§6.1](06-solver.md#sec-6-1)), and the
distinction between specialized and general-purpose `:Solver`s
([§6.2](06-solver.md#sec-6-2)); then the return codes of `compute()`
([§6.3](06-solver.md#sec-6-3)), the parameters
([§6.4](06-solver.md#sec-6-4)), the asynchronous computation
([§6.5](06-solver.md#sec-6-5)) and the checks of feasibility and optimality
([§6.6](06-solver.md#sec-6-6)). An example on `MCFBlock`
([§6.7](06-solver.md#sec-6-7)), the outline of the interface
([§6.8](06-solver.md#sec-6-8)) and the idioms
([§6.9](06-solver.md#sec-6-9)) follow. The chapter ends with the back-ends
of `MILPSolver`, the general-purpose `:Solver` of the running examples, and
with the class of problems that each of them accepts
([§6.10](06-solver.md#sec-6-10)).

## 6.1 Concept {#sec-6-1}

A
[`Solver`](https://smspp.gitlab.io/smspp-project/df/d44/class_s_m_spp__di__unipi__it_1_1_solver.html)
is the abstract base class of any algorithm that can "compute" on a
`Block`: typically, produce one or more (approximately feasible,
approximately optimal) solutions, or prove that no solution exists, or
that the model is unbounded. This class derives from
[`ThinComputeInterface`](https://smspp.gitlab.io/smspp-project/d9/d1b/class_s_m_spp__di__unipi__it_1_1_thin_compute_interface.html),
the abstraction of SMS++ for "anything that has a `compute()` method
whose call is expected to be costly".

A `Solver` is *attached* to one `Block`, its target, and it is
responsible for solving the target together with its sub-`Block`s
(recursively). The part of the tree of `Block`s that lies *above* the
target (the father, the other descendants of the ancestors, and the
`Variable`s and `Constraint`s of the ancestors) is unknown to it, save
for the `Variable`s of the ancestors discussed below; if the target is
a root, the `Solver` sees the complete model. Interactions between a
`Block` and a `Solver` are of four kinds.

Registration. The `Block` calls `Solver::set_Block( Block * )`
(typically inside `Block::register_Solver( Solver * )`) to attach the
`Solver`, and unregistering it calls `set_Block( nullptr )`; any
number of `:Solver`s can be attached to the same `Block`.

Notification of the changes. Every change of the target, or of any of
its sub-`Block`s, that happens after the `Solver` has been attached
reaches it as a `Modification`, which the `Solver` puts in its list of
pending `Modification`s (cf. [Chapter 8](08-modification-janus.md#ch-8))
and processes the next time it is invoked.

Computation. The user calls

```cpp
int compute( bool changedvars = true ) override = 0;
```

to have the `Solver` solve (again) its `Block`; the returned value is one of
the codes of the enum `sol_type`, which summarizes the outcome (cf.
[§6.3](06-solver.md#sec-6-3)). The parameter `changedvars` indicates whether the
*values* of the `Variable`s on which the computation depends may have changed
since the previous call, the changes of the target itself being conveyed by
the pending `Modification`s. These are the `Variable`s of
the abstract representation of the target and of its sub-`Block`s, plus those
of the ancestors that appear in a `Constraint` of the target, which the target
treats as constants whose current value matters. With `changedvars == true`
(the default) the `Solver` has to assume that these values may have changed,
and therefore read them again; with `changedvars == false` the caller
*guarantees* that they have not changed since the last call, and the `Solver`
can resume the previous computation from where it stopped, if it has kept the
state of its search. This guarantee is the responsibility of the caller, and
the `Solver` is not required to check it.

Retrieval of the solutions. After `compute()` returns, the user calls
`new_var_solution()` and `get_var_solution()` to go through the primal
solutions found by the `Solver`, which `get_var_solution()` writes
into the `Variable`s of the `Block`, or `get_Solution()` to have the
current one as a `Solution` object ([§3.3](03-mental-model.md#sec-3-3)
and [Chapter 9](09-solution.md#ch-9)). Similarly, a
[`CDASolver`](https://smspp.gitlab.io/smspp-project/d7/d8b/class_s_m_spp__di__unipi__it_1_1_c_d_a_solver.html)
("Convex Duality Aware") provides `new_dual_solution()` and
`get_dual_solution()` for one or more dual solutions.

Some `:Solver`s are *exact*, in the sense that, given unbounded
computational resources and no error, they always eventually return
one among `kOK`, `kUnbounded` and `kInfeasible` (although "eventually"
may well be after the thermal death of the universe). An exact
`:Solver` is not required to do so within a *bounded* budget: when
forced to stop early it may return `kStopTime`, `kStopIter` or
`kCutOff`, as a heuristic one would. A *heuristic* `:Solver` differs
in that it cannot guarantee optimality even with unbounded resources,
and it may therefore return `kLowPrecision` when no limit on the
resources has been reached.

## 6.2 Specialized and general-purpose Solvers {#sec-6-2}

A *specialized* `:Solver` is written for a specific `:Block` class, and it
reads the *physical* representation directly, i.e., the data of the problem in
the form in which the `:Block` stores them (a graph for `MCFBlock`, the
weights, profits and capacity for `BinaryKnapsackBlock`). It is typically
fast, since it knows the structure and can exploit it, and the price of the
speed is that it works only for that `:Block`. The running examples comprise
[`MCFSolver< MCFC >`](https://smspp.gitlab.io/smspp-project/d2/dd2/class_s_m_spp__di__unipi__it_1_1_m_c_f_solver.html)
(a wrapper of an algorithm of `MCFClass`) for `MCFBlock` and
[`DPBinaryKnapsackSolver`](https://smspp.gitlab.io/smspp-project/d5/d6a/class_s_m_spp__di__unipi__it_1_1_d_p_binary_knapsack_solver.html)
(a dynamic program native to SMS++) for `BinaryKnapsackBlock`.

A *general-purpose* `:Solver` does not know the specific class of
problems: it reads the *abstract* representation, i.e., the
`Variable`s, `Constraint`s and `Objective` of [Chapter
5](05-variable-constraint-objective.md#ch-5), and applies a general
algorithm to it. Our running example is the
[`MILPSolver`](https://smspp.gitlab.io/smspp-project/d7/d97/class_s_m_spp__di__unipi__it_1_1_m_i_l_p_solver.html)
family, which reads an abstract representation that is a Mixed-Integer
Quadratically-Constrained Quadratic Program (MI-QCQP), i.e., one whose
`Objective` and rows have a linear or a (possibly non-convex) quadratic
`Function`. It builds the matrix form of the problem and hands it, through a
derived class, to one of the MIP solvers (CPLEX, Gurobi, SCIP, HiGHS, MOSEK)
or of the convex QP solvers, each of which accepts only a subset of the class
([§6.10](06-solver.md#sec-6-10)). A general-purpose `:Solver` is
typically (and sometimes considerably) slower than a specialized one on the
same problem, but it works on any `:Block` that can expose a suitable abstract
representation.

Switching between the two is typically a change of one line in the
`BlockSolverConfig` (cf. [Chapter 11](11-configuration.md#ch-11)), and
code that only depends on the interface of `Solver` (that calls
`compute()` and reads the solutions) does not change.

## 6.3 The return codes {#sec-6-3}

`Solver::compute()` returns a value of the enum `Solver::sol_type`,
which extends `ThinComputeInterface::compute_type` with values
specific to optimization. The three values `kUnEval` (3), `kOK` (10)
and `kError` (18) of `compute_type` divide the codes into four
ranges, and the meaning of a code is mainly given by its range, the
specific value only refining it within the range:

- a code $\le$ `kUnEval` means that the computation has not finished.
  Here `kUnEval` means that `compute()` has not been called (or that
  what it computed has been lost since, say because the `Block` has
  changed), and `kStillRunning` (2) that `compute()` is still running,
  say when it is called again from an event handler before the
  previous call has returned. These values are not normally returned
  *by* `compute()`, which by definition has finished when it returns.
  They are the values that the state of a running `compute()` can
  take, as seen by the event handlers;
- a code in (`kUnEval`, `kOK`], i.e., `kUnEval` excluded and `kOK`
  included, means that the computation succeeded. `kOK` (an optimal
  solution within the required accuracy) is the prototypical success,
  and the other values of the range are other kinds of success, such
  as `kUnbounded` (the model is provably unbounded) and `kInfeasible`
  (the model is provably infeasible). In all of these cases the
  `Solver` has a *certificate* of its claim, whose form depends on
  the class of problems and is not exposed by a uniform interface. The
  claim refers to the problem that the `:Solver` solves: one that solves a
  relaxation exactly (say, `LagrangianDualSolver` on the Lagrangian dual)
  returns `kOK`, even if a gap with the original problem remains.
  After `kUnbounded` and `kInfeasible`, furthermore, `get_lb()` and
  `get_ub()` both give the infinity that the status proves, i.e., for a
  minimization $-\infty$ after `kUnbounded` and $+\infty$ after
  `kInfeasible`, and the converse for a maximization
  ([`Solver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h),
  `get_lb()` and `get_ub()`), as `BundleSolver`, `LagrangianDualSolver`
  and `PrimalProximalHeur` do since SMS++ 0.9.0 (before, they gave the
  bounds they had computed, e.g., the opposite infinity when nothing had
  been evaluated);
- a code in (`kOK`, `kError`), both excluded, means that the
  computation stopped early in a recoverable state. The main codes are
  `kStopTime` (the time limit has been reached), `kStopIter` (the
  iteration limit has been reached) and `kCutOff` (one of the cutoffs
  `dblUpCutOff` and `dblLwCutOff` has been reached, as requested,
  which is not a certificate of optimality). After `kStopTime` or
  `kStopIter`, calling `compute()` again with a fresh budget lets the
  search proceed from where it stopped. A `CDASolver` that has a dual
  solution after `kStopTime` or `kStopIter` gives it at the dual point of
  its bound (`get_lb()` for a minimization), as after `kOK`, and otherwise
  says false in `has_dual_solution()` (since SMS++ 0.9.0), so that a
  linearization made of the two is valid, if weaker than at the optimum;
- a code $\ge$ `kError` means that the computation hit an error for
  which no recourse is readily available, and that calling `compute()`
  again is not expected to solve it. Such an error may be numerical (a
  linear system that cannot be factorized, iterates that diverge) or
  structural, such as `kBlockLocked` (the `Block` could not be locked,
  see [Chapter 17](17-parallel.md#ch-17)). This range also holds
  `kLowPrecision`, which means that an intrinsically heuristic `:Solver`
  has found at least one feasible solution but could not reach the
  required accuracy, because of its nature rather than of a limit on the
  resources. `kError` is the smallest value of the range, and
  each concrete `:Solver` may extend the range from `kLastSolverError`
  onwards with specific codes, which describe what went wrong (say,
  that the memory was exhausted, or that a callback raised an
  exception). Code that uses a `Solver` should therefore treat *any*
  value $\ge$ `kError` as an error, and consult the documentation of
  the specific `:Solver` only when the different errors have to be told
  apart.

[Table 6.1](06-solver.md#tab-6-1) lists the values defined by
`ThinComputeInterface::compute_type`, `Solver::sol_type` and `CDASolver`.

<span id="tab-6-1"></span>**Table 6.1.** The return codes of `compute()`.

| Value | Range | Meaning |
|---|---|---|
| `kStillRunning` | $<$ `kUnEval` | `compute()` is still running (seen by the event handlers). |
| `kUnEval` | sentinel | `compute()` has not been called yet. |
| `kUnbounded` | $\le$ `kOK` | The model is provably unbounded: the `Solver` can produce feasible solutions of arbitrarily large (or small) value. |
| `kInfeasible` | $\le$ `kOK` | The model is provably infeasible. |
| `kBothInfeasible` | $\le$ `kOK` | Both the primal and the dual are infeasible (defined by `CDASolver`). |
| `kOK` | sentinel | An optimal solution within the required accuracy has been found. |
| `kStopTime` | $<$ `kError` | Stopped because `dblMaxTime` was reached; calling `compute()` again resets the timer. |
| `kStopIter` | $<$ `kError` | Stopped because `intMaxIter` was reached; calling `compute()` again resets the count of the iterations. |
| `kCutOff` | $<$ `kError` | Stopped because a cutoff was reached; which one, and by how much, can be read from `get_lb()` and `get_ub()`. |
| `kError` | sentinel | Generic unrecoverable error; a concrete `:Solver` typically extends the range with more specific codes. |
| `kBlockLocked` | $>$ `kError` | The lock of the `Block` could not be acquired. |
| `kLowPrecision` | $>$ `kError` | A feasible solution was found, but its optimality could not be certified, because the `:Solver` is intrinsically heuristic (not because of a limit on the resources). |

## 6.4 Parameters {#sec-6-4}

A `Solver` has a uniform interface for its parameters, inherited from
`ThinComputeInterface` and extended for optimization. Each parameter
is identified by the value of an enum, and it is of one of six types:
`int`, `double`, `std::string`, and the vectors of each of them. The
main predefined parameters are the following:

- of type `int`: `intMaxIter` (the maximum number of iterations of
  the next call to `compute()`, after which `kStopIter` is returned;
  what an iteration is depends on the `:Solver`), `intMaxThread` (the
  maximum number of threads that `compute()` can use, the calling one
  included) and `intEverykIt` (how often, in iterations, the events of
  type `eEverykIteration` are called, 0 meaning never), all three from
  `ThinComputeInterface`, plus `intMaxSol` (the maximum number of
  different solutions to keep and report on demand) and `intLogVerb`
  (the verbosity of the log, 0 meaning silent) from `Solver`, and
  `intMaxDSol` (the same as `intMaxSol` for the dual solutions) from
  `CDASolver`;
- of type `double`: `dblMaxTime` (the maximum time, in seconds, of the
  next call, wall-clock or CPU as the `:Solver` decides, after which
  `kStopTime` is returned) and `dblEveryTTm` (how often, in time, the
  events of type `eEveryTTime` are called, 0 meaning never), from
  `ThinComputeInterface`, plus, from `Solver`, `dblRelAcc` and
  `dblAbsAcc` (the relative and absolute accuracies required to
  declare a solution optimal) and `dblUpCutOff` and `dblLwCutOff` (the
  upper and lower cutoffs). Also, `dblRAccSol`, `dblAAccSol` and
  `dblFAccSol` of `Solver` are the relative error, the absolute error and
  the violation of the constraints allowed in any reported primal
  solution, to which `CDASolver` adds `dblRAccDSol`, `dblAAccDSol` and
  `dblFAccDSol` for the dual solutions;
- of type `std::string`: `strLogFileName` (the name of the file of
  the log), from `Solver`.

The defaults are `intMaxIter` $= \infty$, `intMaxThread` $= 1$,
`intEverykIt` $= 0$, `intMaxSol` $= 1$, `intLogVerb` $= 0$, `intMaxDSol`
$= 1$, `dblMaxTime` $= \infty$, `dblEveryTTm` $= 0$, `dblRelAcc`
$= 10^{-6}$, `dblAbsAcc` $= \infty$, `dblUpCutOff` $= +\infty$,
`dblLwCutOff` $= -\infty$, `dblRAccSol` $=$ `dblAAccSol` $= \infty$ and
`dblFAccSol` $= 0$, and the same for the dual counterparts. The value 1 of
`intMaxThread` means that `compute()` only uses the thread that calls it,
while 0 lets it use as many as it sees fit, up to all the cores, as the
solvers of MILP do (since SMS++ 0.9.0; before, 0 was the default and meant
the calling thread only). A `:Solver` without a more specific rule then
takes the number of cores given by the static
`ThinComputeInterface::max_thread()`. A few `:Solver`s change some of the defaults; for instance, the
`MCFSolver` of
[§6.7](06-solver.md#sec-6-7) reads `dblRelAcc` (default 0) and `dblFAccSol`
(default $10^{-12}$) as tolerances relative to the largest cost and to the
largest capacity or deficit of the instance (cf. the paragraph on
`MCFClassSolver` in [§D.2](D-concept-block-map.md#sec-D-2)). The base
classes only give these defaults, while whether a parameter is handled is
up to the concrete `:Solver`. In particular, a `:MILPSolver` that wraps
CPLEX, Gurobi, SCIP, HiGHS or MOSEK maps most of these parameters onto
those of its engine ([Table 6.3](06-solver.md#tab-6-3)), whose defaults
then replace the ones above. For instance, CPLEX, Gurobi, HiGHS and MOSEK
stop by default at a relative gap of $10^{-4}$ and SCIP at 0, while SCIP
ignores `intMaxThread`. Besides the events of the two periodic types above,
the events of type `eEverySolution` are called each time the `:Solver` writes
in the `Block` one of several successive solutions out of which its result is
made ([§9.7](09-solution.md#sec-9-7)).

The accuracies and the cutoffs have a precise meaning, which we give for a
minimization (for a maximization the roles of the two bounds are exchanged;
cf.
[`Solver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h),
`dbl_par_type_S`). Let $ub$ be the value of a solution feasible to within the
tolerances of each `Block`, and $lb$ a lower bound on the optimal value (cf.
`get_ub()` and `get_lb()`). Then, `compute()` can declare the solution
optimal when

$$
ub - lb \le \epsilon_r \max \{ |lb| , 1 \} \quad \text{or} \quad
ub - lb \le \epsilon_a ,
$$

where $\epsilon_r$ is `dblRelAcc` and $\epsilon_a$ is `dblAbsAcc`. The
absolute test is only active for a finite $\epsilon_a$ (read literally, it
would accept any finite gap when $\epsilon_a = \infty$), and therefore its
default $\infty$ leaves the relative test as the only working one, as the
`:Solver`s that combine the two read it (e.g., `BranchAndXSolver`). A
`:MILPSolver` that wraps an engine, instead, takes the defaults of the engine
(see below). Also, `compute()` can stop as soon as $lb \ge$ `dblUpCutOff`, which certifies
that the optimal value is at least the cutoff (for a minimization, that no
solution as good as the one sought exists), or as soon as $ub \le$
`dblLwCutOff`, which certifies that it is at most the cutoff (i.e., that such
a solution has been found). Note that, unlike the accuracies, neither test
requires the other bound. These quantities also decide which of the (at most
`intMaxSol`) reported solutions are kept. With $ub$ now the value of the
solution, this is acceptable if
$ub - lb \le$ `dblRAccSol` $\cdot \max \{ |ub| , |lb| , 1 \}$ and
$ub - lb \le$ `dblAAccSol`, where the value of the best solution found so
far replaces $lb$ when no lower bound is available. Furthermore,
`dblFAccSol` bounds the relative violation of the constraints of a reported solution,
whose measure is left to the `:Solver`. Mutatis mutandis, the three
parameters of the dual solutions of `CDASolver` are defined in the same way
(cf.
[`CDASolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/CDASolver.h),
`dbl_par_type_CDAS`). Since the dual of a minimization is a maximization,
$lb$ is there the value of the dual solution and $ub$ an upper bound on the
optimal dual value.

Unlike the cutoffs, which say what the caller is interested in, remain until
changed and may change the answer (`kCutOff`), the estimate given by
`set_value_estimate( lo , up )` of `ThinComputeInterface` (since SMS++ 0.9.0)
is information on the answer: the caller states that the optimal value $v$ of
the next `compute()` satisfies $lo \le v \le up$, and the estimate serves
that `compute()` only, $[ -\infty , +\infty ]$ meaning nothing known. For a
minimization, $up$ says that solutions worse than it can be discarded (a
cutoff that keeps the optimum), and $lo$ that a solution that reaches it is
optimal (a global lower bound, the level of a level method); for a
maximization the roles are exchanged. A `:Solver` may use it, or ignore it
as the base class does: `Solver` keeps nothing, and only a `:Solver` that
uses the estimate redefines `set_value_estimate()`, keeping only the end it
uses until its next `compute()`, which forgets it (`MILPSolver` the end that
the optimum is not worse than, `BundleSolver` the one below the function it
minimizes). The caller is responsible for its validity, as for the bounds of a `Block` (`get_valid_lower_bound()`); a
`:Solver` that uses it in a way that a wrong estimate would leave with no
answer (a cutoff that leaves no solution) solves again without it, as
`MILPSolver` does ([§6.10](06-solver.md#sec-6-10)) and so do the dynamic
programs of the thermal units of UCBlock
([§D.2](D-concept-block-map.md#sec-D-2)); each of them counts the
`compute()` that the estimate has limited and those that have solved again
without it (`get_num_estimate_limits()` and `get_num_estimate_retries()`
of `MILPSolver` and of `ThermalUnitDPSolverBase`). The concept is somewhat
slanted towards a `:ThinComputeInterface` whose `compute()` is expected to
produce a single real-valued outcome, such as a real-valued function or a
single-objective optimization problem; although a `:ThinComputeInterface`
can be more general than that, these are important enough as to warrant this
special treatment.

A specific `:Solver` typically extends the enums with further parameters (for
instance, `DPBinaryKnapsackSolver` adds `dblReopt`, `LagrangianDualSolver` a
number of parameters that control the inner method, and `MILPSolver` those of
[§6.10](06-solver.md#sec-6-10)). Two `:Solver`s of the same `Block`
give the same name and values to a parameter with the same meaning, so
that one `ComputeConfig` does the same in both, as `intWCtgIntervals`,
`intBoundLag` and `intBoundLagSteps` of the two dynamic programs of a
`ThermalUnitBlock` do (since SMS++ 0.9.0,
[§D.2](D-concept-block-map.md#sec-D-2)); when the meaning differs, the
documentation of each says so, as for their `intBoundPrune`. All the
parameters are set by
`set_par( idx , value )`, overloaded on the type of the value, and read by
`get_int_par( idx )`, `get_dbl_par( idx )`, `get_str_par( idx )`,
`get_vint_par( idx )` and so on (each also by the name of the parameter). They
can also be collected in a
[`ComputeConfig`](https://smspp.gitlab.io/smspp-project/da/daf/class_s_m_spp__di__unipi__it_1_1_compute_config.html)
object, which is loaded from a text file or from netCDF (cf. [Chapter
11](11-configuration.md#ch-11)) and applied with `set_ComputeConfig()`.

## 6.5 Asynchronous computation {#sec-6-5}

The method `compute_async( bool changedvars = true )`, inherited from
`ThinComputeInterface`, runs `compute()` as a separate task and
returns a `std::future< int >`, from which the caller later retrieves
the return code. This presumes that `compute()` can run concurrently
with whatever else is done on the `Block`, and the framework provides
recursive locks on the `Block` to make this manageable
(cf. [Chapter 17](17-parallel.md#ch-17)).

## 6.6 Checks of feasibility and optimality {#sec-6-6}

Two methods of the `Block` check the *result* of a computation:
`is_feasible()` and `is_optimal()` (the latter, for a convex problem, may
amount to checking that the dual solution is feasible and satisfies the
complementary slackness with the primal one). Both take a boolean
`useabstract`: with `useabstract == false` (the default) the `Block` checks
the current solution against its *physical* representation, which is
typically much cheaper, while with `useabstract == true` it uses its
*abstract* representation if it has been built (cf. [Chapter
7](07-physical-abstract.md#ch-7)), the flag being a hint that the `Block`
may ignore if it must. The two answers should agree up to the numerical
tolerance, and they legitimately differ when some dynamic `Constraint`s or
`Variable`s have not been generated in the abstract representation. The
testers typically call `is_feasible()` on the solution that a `:Solver` has
written into the `Block`, as a final check (see, e.g., `UCBlock/test`).
[Chapter 7](07-physical-abstract.md#ch-7) discusses why both checks exist,
and [§9.7](09-solution.md#sec-9-7) how they are affected by the abstract
`Variable`s, which the `:Block`s of the running examples always construct.

## 6.7 Example: attaching an `MCFSolver` to an `MCFBlock` {#sec-6-7}

The example below continues the `MCFBlock` of
[§4.5](04-block.md#sec-4-5): given the instance loaded there in `mcf`, it
attaches to it a specialized `MCFSolver` whose template parameter is
`MCFSimplex`, the network simplex of the `MCFClass` library, solves it and
reads the result.

```cpp
// mcf is the MCFBlock of §4.5, already load()-ed
Solver * solver = Solver::new_Solver( "MCFSolver<MCFSimplex>" );
mcf.register_Solver( solver );

const int code = solver->compute( /* changedvars = */ true );
if( code == Solver::kOK ) {
 // the value from the Solver, the flows from the MCFSolution that it
 // fills out of its own data, without writing in the MCFBlock
 std::cout << "objective = " << solver->get_var_value() << '\n';
 std::unique_ptr< MCFSolution > sol(
   static_cast< MCFSolution * >( solver->get_Solution() ) );
 for( auto xa : sol->get_x() )
  std::cout << "  flow = " << xa << '\n';
 }
else  // kInfeasible, kUnbounded, a stop or an error (cf. §6.3)
 std::cout << "solver returned " << code << '\n';

mcf.unregister_Solver( solver , /* deleteold = */ true );
```

Four remarks are in order. First, `MCFSolver` is a template on the algorithm
of `MCFClass`, of which `MCFSimplex` is one choice, the others being
`RelaxIV`, `CS2`, `SPTree` (only for the instances with the structure of a
shortest path tree), `MCFZIB` and `MCFCplex`, each in a separate header.
The template argument is chosen at compile time, and the factory registers
each instance under its name (e.g., `"MCFSolver<RelaxIV>"`), provided
that `MCFClass` has been built with that algorithm. Second,
`register_Solver()` does *not* take ownership of the `Solver *`, which is
only put in the list of the registered `Solver`s; ownership remains with the
caller, while the flag `deleteold == true` of `unregister_Solver()` (whose
default is `false`) has the `Block` delete the `Solver` once detached. Third,
the primal solution is not written into the `ColVariable`s of the `Block`,
since `MCFSolver` is a "physical" `:Solver` (`is_get_Solution_physical()`
returns `true`), whose `get_Solution()` fills an `MCFSolution` out of the
data of the `MCFClass` object, the caller owning the result
(cf. [§9.7](09-solution.md#sec-9-7)). The methods `get_x( ... )` and
`get_objective_value()` of the `MCFBlock`, instead, read its `ColVariable`s,
and they become meaningful only after a call to `solver->get_var_solution()`,
which writes the flows there; the `ColVariable`s exist, since `load()`
constructs them, while the `Objective` requires `generate_objective()`.
Fourth, replacing `"MCFSolver<MCFSimplex>"` by the name of a general-purpose
`:MILPSolver` that accepts a Linear Program (say, `"HiGHSMILPSolver"`, cf.
[§6.10](06-solver.md#sec-6-10)) requires no change to the code around it.
However, `MILPSolver` *needs* the abstract representation, which it generates
(`generate_abstract_variables()`, `generate_abstract_constraints()`,
`generate_objective()`) when it is registered, and its `get_Solution()` goes
through the `ColVariable`s of the `Block` (it calls `get_var_solution()` and
then `MCFBlock::get_Solution()`); this is the trade-off that
[Chapter 7](07-physical-abstract.md#ch-7) makes precise. The potentials that
`get_pi()` of the `MCFBlock` gives after `get_dual_solution()`, instead, are
the same whichever of the two `:Solver`s wrote them, according to the
conventions on the signs of the dual values of
[Chapter 9](09-solution.md#ch-9).

## 6.8 Outline of the interface {#sec-6-8}

The main public methods of `Solver`, grouped by purpose, are the
following:

- *attachment*: `set_Block( Block * )`, `get_Block()`, and
  `set_excluded_blocks( ... )` and `set_excluded_objectives( ... )`, which
  leave parts of the target out of the computation;
- *computation*: `compute( bool changedvars )`,
  `compute_async( bool changedvars )`;
- *parameters*: `set_par( idx , value )` (for `int`, `double`,
  `std::string` and their vectors), `get_int_par( idx )`,
  `get_dbl_par( idx )`, `get_str_par( idx )` and so on, plus
  `set_ComputeConfig( const ComputeConfig * )` for the bulk
  configuration;
- *primal solutions*: `has_var_solution()`, `new_var_solution()`,
  `get_var_solution( Configuration * )`, `is_var_feasible()`,
  `get_var_value()`, `get_Solution( Configuration * )`,
  `is_get_Solution_physical()`, and `has_var_direction()` and
  `get_var_direction( ... )` for the directions of unboundedness;
- *dual solutions* (of a `CDASolver` only): `has_dual_solution()`,
  `new_dual_solution()`, `get_dual_solution( Configuration * )`,
  `is_dual_feasible()`, and the corresponding methods for the dual
  directions;
- *bounds*: `get_lb()`, `get_ub()`;
- *events*: `set_event_handler( type , handler )` and
  `reset_event_handler( type , id )`, for the callbacks of the user
  that `compute()` invokes at the given kind of event;
- *`Modification`s*: `concerned_by()`, the kinds of `Modification`
  that the `:Solver` reads ([§4.6](04-block.md#sec-4-6) and
  [Appendix B](B-writing-solver.md#sec-B-4)), and
  `inhibit_Modification()`;
- *log*: `set_log( std::ostream * )` and `set_par( intLogVerb , level )`.

The methods that give information on a solution or on its value (the
primal ones above, the dual ones of a `CDASolver`, and the linearizations
of a `C05Function`, [§13.2](13-function-family.md#sec-13-2)) follow a rule
that `ThinComputeInterface` states for all of them, since the events are
defined there (since SMS++ 0.9.0): called inside `compute()`, i.e., by an
event handler that `compute()` runs in its own thread, they give the
information of the current iteration, whatever an iteration is for the
`compute()` at hand, if they have it, and otherwise they say that there is
none (`false` for the `has_*()` methods, $+\infty$ for the value of a
minimization and $-\infty$ for that of a maximization). Outside `compute()`
they give the final information, as usual. For a monotone method, whose
final iteration is the best one, the two coincide and nothing has to be
done; otherwise, each `:Solver` that calls event handlers is responsible
for the rule, while one that calls none has nothing to do. The bounds
(`get_lb()`, `get_ub()`) are not concerned, since a bound found at some
iteration stays valid, and neither are the handlers called by threads
other than that of `compute()`, as those of `eProgress` below. The base
classes follow the rule by having `has_var_solution()` and
`has_dual_solution()` return `false`, and `get_var_value()` the infinite
value of the sense, while `in_event_handler()` is true, i.e., while
`compute()` runs a handler through `call_event_handler()`
([Appendix B](B-writing-solver.md#sec-B-2)); a `:Solver` that gives its
current iterate redefines them. Thus, `SubGradSolver` gives, inside
`compute()`, its current iterate (the last point evaluated in full) and its
value, rather than the best point, and `FrankWolfeSolver` its iterate,
whose value (and the dual solutions of its oracles) it gives only once the
oracle has been called at it, i.e., in `eBeforeTermination`, since its
periodic events come before the iterate is evaluated; after a stop on a
limit that comes after a step, it computes the value of the new iterate
before `compute()` returns. `LagrangianDualSolver`, which passes the
handlers to its inner `Solver`, wraps them so that they run through
`call_event_handler()`, and gives there the current iteration of the inner
`Solver` without solving any component again: the multipliers are its
iterate, a component has the solution (and the duals) of its own `Solver`
only if its `LagBFunction` has been evaluated last at them
([§14.2](14-lag-benders-bfunction.md#sec-14-2)), and an easy component
what the inner `Solver` gives.

A `:Solver` may also define specific events, whose types are numbered
from `e_last_event_type` of `ThinComputeInterface` on and are counted by
`max_event_number()`, so that `set_event_handler()` accepts them as it
does the others. Three of them (since SMS++ 0.9.0) follow the search step by
step. The first is `eSATSearch` of the `SATSolver`s of `SATBlock`, called
(with `intTrace` set) at each decision, propagation, conflict, backtrack and
restart, as `get_search_step()` describes; only `CaDiCaLSATSolver` calls it,
since `MiniSATSolver` ignores `intTrace`. The second is `eProgress` of
`MILPSolver`, called by `HiGHSMILPSolver` and `SCIPMILPSolver` each time the
incumbent or the bound of a MIP search moves, and the third is `eEveryNode` of
`BranchAndXSolver`, called by the serial exploration (not by the parallel one)
each time a node is evaluated, branched upon or closed, which
`get_node_step()` describes (hence, possibly more than once on a node).
Furthermore, the tool `smspp_trace` (`tools/trace/`, since SMS++ 0.9.0) reads a DIMACS
CNF or WCNF file into a `SATBlock`, or an MPS or LP file into an
`AbstractBlock`, solves it with each `:Solver` of a `BlockSolverConfig` in
turn, and writes what these events report as JSON lines, one file per
`:Solver`. Similarly, the tool `smspp_dual_trace` (`tools/dual_trace/`, since SMS++
0.9.0) does the same with `eEverykIteration` for the Lagrangian dual of a
problem with two multipliers, solved by each `:Solver` of a
`BlockSolverConfig` (say, `BundleSolver` and `SubGradSolver`). At each
iteration it writes the multipliers, the value, the subgradient, the column
and, for `BundleSolver`, whether the step is serious and the stability
center.

The specification of each method, including the contract of each
parameter and the signature of each callback, is in [Doxy:
`Solver`](https://smspp.gitlab.io/smspp-project/df/d44/class_s_m_spp__di__unipi__it_1_1_solver.html)
and [Doxy:
`CDASolver`](https://smspp.gitlab.io/smspp-project/d7/d8b/class_s_m_spp__di__unipi__it_1_1_c_d_a_solver.html).

## 6.9 Idioms {#sec-6-9}

Once `compute()` has returned `kOK`, the convention of the framework
is that the primal solution is read through the `Block` (from its
`Variable`s, through its methods, or from the `Solution` objects
produced by its `get_Solution()`). The `Solver` has only put it there,
and therefore specialized and general-purpose `:Solver`s are
interchangeable for whoever reads the solution out of the `Block`. An
exception is a
"physical" `:Solver`, whose `Solver::get_Solution()` returns the
`:Solution` without writing into the `Block`
([§6.7](06-solver.md#sec-6-7) and [§9.7](09-solution.md#sec-9-7));
the object is still the `:Solution` defined by the `:Block`, and the
interchangeability is preserved for whoever reads it through
`get_Solution()`.

When the choice of the `:Solver` is a parameter read at run time (say,
from a configuration file), the intended idiom is the factory of
`Solver`s:

```cpp
Solver * s = Solver::new_Solver( "MCFSolver<MCFSimplex>" );
mcf.register_Solver( s );
```

Here `new_Solver()` normalizes the name it is given (spaces in the
template arguments do not matter) and looks it up in the factory, in which
each concrete `:Solver` registers by a macro at namespace scope in its `.cpp`
file (cf. [Chapter 18](18-factories-netcdf.md#ch-18)). If the factory does
not hold the name, the plugin that registers it, if any, is loaded and the
name is looked up again (since SMS++ 0.9.0,
[§18.8](18-factories-netcdf.md#sec-18-8)), and `std::invalid_argument` is
thrown if it is still unknown.

## 6.10 The back-ends of `MILPSolver` {#sec-6-10}

`MILPSolver` reads an abstract representation in which every `Variable` is a
`ColVariable`, the `Objective` is an `FRealObjective`, each `Constraint` is
either a `OneVarConstraint` or an `FRowConstraint`, and the `Function` of the
`Objective` and of each `FRowConstraint` is a `LinearFunction`, a
`DQuadFunction` (diagonal quadratic) or a `QuadFunction` (general quadratic,
not necessarily convex). It distinguishes the three by `memo_cast()`
(since SMS++ 0.9.0, [§8.3](08-modification-janus.md#sec-8-3)), and out
of them it builds the problem

$$
\min \{\, f(x) \,:\, l \le A x \le u \,,\;
          \underline{x} \le x \le \overline{x} \,,\; x_j \in \mathbb{Z}
          \text{ for } j \in J \,\}
$$

where $f$ is linear or quadratic, the rows of $A$ may have a quadratic part
and $J$ is the set of the integer `ColVariable`s (the sense of the
`Objective` is passed to the engine, while the check of the optimality
conditions below treats a maximization as the minimization of $-f$). The
base class only builds and updates these data, while each derived class
passes them to an engine, processes the `Modification`s that change them and
reads back the solution. Each derived class is in the factory under its
class name, and which of them are compiled is decided by the options
`MILPSolver_USE_<X>` of CMake, which are ON by default but effective only if
the engine is found, with the minimum versions of
[Table 6.2](06-solver.md#tab-6-2) (`FASTQPAMILPSolver`, which needs no
engine, is always compiled). Yet, each engine accepts only a part of the
class above, as summarized in the table out of the documentation of each
header; in particular, the convex QP solvers take no quadratic row, and they
take integer `ColVariable`s only if these are relaxed by `intRelaxIntVars`
(see below). A problem that the engine does not take is refused when it is
loaded, by a `std::invalid_argument`, and the next `compute()` loads it
again, instead of solving what had been loaded of it; hence, it refuses it
again unless a `Modification`, or a parameter such as `intRelaxIntVars`, has
made it acceptable in the meantime (since SMS++ 0.9.0). Before, that
`compute()` solved the problem without its quadratic rows, or the continuous
relaxation, with status `kOK`, and `HPIPMMILPSolver`, `QPMADMILPSolver`,
`QuadProgMILPSolver` and `PIPSMILPSolver` crashed.

A `ColVariable` that appears in a row or in the `Objective` without being
a column of the problem, i.e., one of a `Block` out of the tree of the
`Solver` or of a sub-`Block` given to `set_excluded_blocks()`, is a
constant at its current value, as `Solver::compute()` prescribes
([§6.1](06-solver.md#sec-6-1)): its terms go in the constant of the
objective and shift both sides of the rows, `compute( true )` loads the
problem again if its value has changed since the load, and so does a
`Modification` of such a row or `Objective`, or one bringing such a
`Variable` into a row or into the `Objective`; it is refused, by a
`std::invalid_argument`, in a quadratic row, in the off-diagonal part of a
quadratic `Objective` and in a `ConeConstraint` (since SMS++ 0.9.0;
before, its coefficient in the `Objective` was written out of the vector
of the costs, and in the rows of an LP it counted as 0).

Likewise, a `OneVarConstraint` of such a `Block` on a column of the
problem is not a bound of it, as an `FRowConstraint` of it is not a row of
it: it is not in the bounds of the column, hence neither in the check of
the optimality conditions nor in the safe bound, it does not count for
`intSingleBound`, the branching of `MILPRelaxationSolver` neither reads
it nor brings it into the column ([§16.12](16-change.md#sec-16-12)), and
`get_dual_solution()` leaves its dual as it is (since SMS++ 0.9.0;
before, it entered the bounds at the load and stayed there whatever its
changes, whose `Modification`s are dropped, and its dual was written).

<span id="tab-6-2"></span>**Table 6.2.** The derived classes of
`MILPSolver`. "Relaxed" means that the integer `ColVariable`s are accepted
only with `intRelaxIntVars` nonzero; "rays" and "Farkas" indicate whether the
class can give, respectively, a direction of unboundedness of the primal
(`get_var_direction()`) and a certificate of its infeasibility
(`get_dual_direction()`); "cones" says whether it takes the
`ConeConstraint`s of the four cones of
[§5.3](05-variable-constraint-objective.md#sec-5-3), i.e., whether
`supports_cone()` is `true` for them (since SMS++ 0.9.0).

| Class | Engine (minimum version) | Problem class | Integers | Rays | Farkas | Cones |
|---------------------|------------------|-------------------------------|----------|----------|----------|----------|
| `CPXMILPSolver` | CPLEX (12.8) | MI-QCQP, within the convexity requirements of CPLEX | yes | yes | yes | no |
| `GRBMILPSolver` | Gurobi (11.0), [reference manual](Z-bibliography.md#ref-gurobi) | MI-QCQP | yes | yes | yes | no |
| `SCIPMILPSolver` | SCIP (7.0), [Achterberg 2007](Z-bibliography.md#ref-achterberg2007), [Bolusani et al. 2024](Z-bibliography.md#ref-bolusani2024) | MI-QCQP, also with non-convex quadratic rows | yes | yes | yes | no |
| `HiGHSMILPSolver` | HiGHS (1.8), [Huangfu and Hall 2018](Z-bibliography.md#ref-huangfu2018) | LP, MILP, convex QP; no quadratic row, no MIQP | yes | yes | yes | no |
| `MOSEKMILPSolver` | MOSEK (12.0), [reference manual](Z-bibliography.md#ref-mosek) | LP, convex QP and QCQP, and their mixed-integer versions | yes | yes | yes | yes |
| `PIPSMILPSolver` | PIPS-IPM++, [Rehfeldt et al. 2022](Z-bibliography.md#ref-rehfeldt2022) | LP, convex QP with a Hessian separable by sub-`Block`; at least one sub-`Block` | relaxed | no | no | no |
| `DAQPMILPSolver` | DAQP (0.8.2), [Arnström et al. 2022](Z-bibliography.md#ref-arnstrom2022) | convex QP, dense | relaxed | no | no | no |
| `QPOASESMILPSolver` | qpOASES (3.2), [Ferreau et al. 2014](Z-bibliography.md#ref-ferreau2014) | convex QP, dense | relaxed | no | no | no |
| `ClarabelMILPSolver` | Clarabel.cpp (0.11.1), [Goulart and Chen 2026](Z-bibliography.md#ref-goulart2026) | convex QP, sparse | relaxed | yes | yes | yes |
| `ProxQPMILPSolver` | ProxQP of proxsuite (0.4), [Bambade et al. 2022](Z-bibliography.md#ref-bambade2022) | convex QP, dense or sparse | relaxed | yes | no | no |
| `PIQPMILPSolver` | PIQP (0.6), [Schwan et al. 2023](Z-bibliography.md#ref-schwan2023) | convex QP, dense or sparse | relaxed | after PIQP 0.6.4 | after PIQP 0.6.4 | no |
| `OSQPMILPSolver` | OSQP (1.0), [Stellato et al. 2020](Z-bibliography.md#ref-stellato2020) | convex QP, sparse | relaxed | yes | yes | no |
| `QPMADMILPSolver` | qpmad (1.5), the dual method of [Goldfarb and Idnani 1983](Z-bibliography.md#ref-goldfarb1983) | strictly convex QP, dense | relaxed | no | no | no |
| `QuadProgMILPSolver` | quadprog, the dual method of [Goldfarb and Idnani 1983](Z-bibliography.md#ref-goldfarb1983) | strictly convex QP, dense | relaxed | no | no | no |
| `HPIPMMILPSolver` | HPIPM (0.1.2), [Frison and Diehl 2020](Z-bibliography.md#ref-frison2020) | convex QP, dense | relaxed | no | no | no |
| `PERMONMILPSolver` | PermonQP on PETSc (3.22), [Hapla et al. 2016](Z-bibliography.md#ref-hapla2016) | convex QP, large and sparse, Hessian positive definite on the null space of the equalities | relaxed | no | no | no |
| `PDHCGMILPSolver` (since SMS++ 0.9.0) | PDHCG (0.4.1), the first-order method of [Huang et al. 2025](Z-bibliography.md#ref-huang2025) and [Li et al. 2026](Z-bibliography.md#ref-li2026), on the CPU or on a GPU | convex QP, large and sparse, low accuracy | relaxed | no | no | yes, the power cone of dimension 3 only |
| `FASTQPAMILPSolver` (since SMS++ 0.9.0) | none, the branch-and-bound of [Buchheim et al. 2016](Z-bibliography.md#ref-buchheim2016) | convex MIQP, linear rows, few of them; a singular Hessian by a shift on the bounded integer variables and proximal-point iterations on the continuous ones | yes | no | no | no |

A class that does not take a cone refuses the `Block` holding it, or the cone
when it is added to a dynamic group, with `std::invalid_argument` naming the
cone, as every class does with a cone of a dimension not valid for it or with a
constraints weight other than 1 (cf. [§12.2](12-sub-block.md#sec-12-2)), which
has no meaning in a cone; the three that take the cones write the dual of each
one in it, by `get_dual_solution()` and, but for `PDHCGMILPSolver`, which gives
no certificate, `get_dual_direction()` (since SMS++ 0.9.0). Since MOSEK takes
no quadratic part of the objective together with cones, `MOSEKMILPSolver`
writes a separable one as one more column $\tau$, with
$\tau \ge \sum_j q_j x_j^2$ as one more rotated cone, and refuses a
non-separable one, as it does the quadratic rows together with cones. The cone
is written as $(\tau / r, r / 2, \sqrt{q_j} x_j)$, with $r$ an estimate of
$\sqrt{2 \sum_j q_j x_j^2}$ from the current values of the variables, so that
its two first entries have the same scale (otherwise the interior point of
MOSEK may stall when $\tau$ is large); $r$ is changed only when the estimate
moves by more than a factor 4.
When the interior point of MOSEK stops on a continuous problem without
reaching its tolerances (on a stall, numerical problems or too many
setbacks) and gives a solution of unknown status, `MOSEKMILPSolver`
returns `kLowPrecision` with the primal solution if its largest violation
is within the primal tolerance of MOSEK, relaxed by its factor `NEAR_REL`
and relative to the largest side and bound, and `kError` otherwise; the
dual solution is not given (since SMS++ 0.9.0).
`PERMONMILPSolver` gives PermonQP neither a column whose two bounds
coincide, which MPGP cannot take in its bounds, nor a row left with no
other column: the value of the fixed columns goes to the sides of the rows
and to the linear term, and the problem is `kInfeasible` if they violate
such a row by more than `dblFAccSol` (relative to the largest of 1 and the
side), the only case in which it returns `kInfeasible`, as PermonQP has no
detection of infeasibility (since SMS++ 0.9.0).

Columns and rows that a back-end needs for itself, and that the `Block`
does not see, are numbered by `MILPSolver` together with those of the
`Block` (since SMS++ 0.9.0): those asked by `reserved_slots()` when the
problem is loaded form a block right after the static entries and before
the dynamic ones, and those asked later by `add_fake_cols()` and
`add_fake_rows()` are numbered as dynamic entries, and given back by
`remove_fake_cols()` and `remove_fake_rows()`, the indices that follow
shifting as when dynamic entries are removed. Neither kind has a
`Variable` or a `Constraint` (`variable_with_index()` and
`constraint_with_index()` give `nullptr`, `get_col_solution()` gives 0 on
them, and the solutions, the duals and the KKT check skip them), and
`get_numcols()` and `get_numrows()` count them, `get_num_reserved_cols()`
and `get_num_fake_cols()` (and those of the rows) saying how many there
are; hence the index of a column is the same for the base and for the
back-end. The reserved block grows along the hierarchy of the classes, as
the parameters do: each class that redefines `reserved_slots()` calls the
one of its base class, takes its own range right after the columns and
rows returned there (counted from `first_reserved_col()` and
`first_reserved_row()`) and returns the total, so that a class derived
from it adds its own after them without either knowing the other; the
whole block is counted by `get_num_reserved_cols()` and
`get_num_reserved_rows()`, and `is_reserved_col( j , c , n )` tells
whether $j$ is in the range of one class. `MOSEKMILPSolver` keeps $\tau$
in a reserved column, so that
adding and removing dynamic columns does not load the problem again (a
column entering the quadratic part takes a free position of the cone of
$\tau$, or makes the cone one row larger, and a removed one leaves its
position free), and `CPXMILPSolver` keeps there the auxiliary column of
each quadratic row. A dynamic quadratic row, and a dynamic row or column
of a problem with quadratic rows, is added and removed without loading
the problem again by every back-end that takes quadratic rows
(`CPXMILPSolver`,
`GRBMILPSolver`, `MOSEKMILPSolver` and `SCIPMILPSolver`, those for which
`takes_quad_rows()` is `true`; since SMS++ 0.9.0, before which all but
`CPXMILPSolver` loaded the problem again): in `CPXMILPSolver` the
auxiliary column of the row is a reserved one left free by a removed row,
or a fake dynamic one, `GRBMILPSolver` gives each quadratic row to Gurobi
as one quadratic constraint with its linear part (a ranged one as two, one
per side, whose dual is the sum of theirs), and when the last quadratic
row is gone the problem is again an LP (or a QP, or their mixed-integer
versions), as the load would make it. A back-end that does not take
quadratic rows refuses one added by a `Modification` as its load would,
and so does `MOSEKMILPSolver` with a quadratic row added while there are
cones, or a ranged one. A refused row (also one that the solver refuses,
e.g., a nonconvex one) makes the load or the `Modification` throw
`std::invalid_argument`, and every later `compute()` refuses the problem
until the row is removed.

HiGHS solves a continuous QP adding to every diagonal entry of the Hessian
its parameter `qp_regularization_value` (by default $10^{-7}$), so that the
Cholesky factor of the reduced Hessian exists also when the Hessian is
singular; the value is absolute, hence on a QP whose Hessian is not much
larger than $10^{-7}$ (e.g., the dual master problem of a bundle method with
a proximal parameter $t = 10^{-6}$, whose Hessian is $-t I$ on the
aggregated subgradient) the problem that HiGHS solves is a different one,
and its "optimal" solution is not that of the given QP. Such a QP needs
`qp_regularization_value` 0 in the configuration of `HiGHSMILPSolver`. When
HiGHS does not solve a QP, `HiGHSMILPSolver` solves it again (while its
compile-time constant `QPWorkaround` is `true`) with the regularizations
`QPRegularization` and `QPRetryRegularization` multiplied by the smallest nonzero diagonal entry
of the Hessian in absolute value when this is below 1, preceded by the
default of HiGHS scaled in the same way when the configuration sets a
smaller value (since SMS++ 0.9.0).

The estimate of the optimal value of `set_value_estimate()`
([§6.4](06-solver.md#sec-6-4)) is used by `MILPSolver::compute()` for a MIP
(since SMS++ 0.9.0): its end that the optimum is not worse than (the upper one
when minimizing, the lower one when maximizing), the only one that
`MILPSolver::set_value_estimate()` keeps (the other is neither read nor
kept), made weaker by the largest
of $10^{-6}$ and `dblRelAcc` relative to $\max \{ 1 , |v| \}$ and of
`dblAbsAcc`, if finite, is given to the back-end by the virtual
`set_objective_limit()`, which `CPXMILPSolver` makes the cutoff of the search
(UpperCutoff or LowerCutoff), `GRBMILPSolver` its Cutoff, `SCIPMILPSolver` its
objective limit and `HiGHSMILPSolver` its `objective_bound` (only when
minimizing); the other back-ends do not use it. If the solve then finds no
solution, or its presolve says that the problem is infeasible or unbounded
(`kUnbounded`, which the limit may cause while it cuts no ray), the estimate
was wrong, or right but for the accuracy, and the problem is solved again
without it;
`get_num_estimate_limits()` and `get_num_estimate_retries()` count the two
cases.

All of them give dual solutions of a continuous problem, and
`FASTQPAMILPSolver` those of the continuous relaxation at the node of its
best solution. `SCIPMILPSolver` gives them only with its parameter
`intComputeDuals` nonzero, which switches off in SCIP the presolve, the
propagation, the primal heuristics, the dual reductions and the solutions
kept from the previous solve (`limits/maxorigsol`), since otherwise the LP
that SCIP solves is not the one whose duals are required; setting it back to
0, its default, gives all of them their defaults in SCIP (since SMS++ 0.9.0;
before, setting it to any value, 0 included, switched them off). Without
it, `has_dual_solution()` and (since SMS++ 0.9.0) `get_dual_solution()`
throw `std::runtime_error`, save that after a mixed-integer problem solved
as such, which has no dual solution, `has_dual_solution()` returns false
(since SMS++ 0.9.0; before, it threw, and so did `get_Solution()`).
Since SMS++ 0.9.0, a back-end that has no dual solution to give
(`SCIPMILPSolver` when SCIP says so, `HiGHSMILPSolver` after a MIP) throws
`std::logic_error` in `get_dual_solution()` rather than writing in the
`Block` duals that mean nothing, and `HiGHSMILPSolver` does
the same in `get_var_solution()` when it has no solution. Note that "convex QP"
includes the Linear Programs, since the
Hessian is only required to be positive semidefinite, save for three
classes: `QPMADMILPSolver` and `QuadProgMILPSolver` need it positive
definite, and on a Linear Program they end with `kError` unless it is
regularized, while the methods of `PERMONMILPSolver` may not converge on it.
`FASTQPAMILPSolver` makes a singular Hessian positive definite by a term
that is not larger than the objective within the bounds, so that the
bounds of its nodes stay valid. On the bounded integer variables, which are
fixed first, this term is a constant once they are fixed, while the
continuous problems are solved exactly by proximal-point iterations, which
also detect an unbounded one; hence, a singular Hessian makes it end with
`kError` only if it is singular on unbounded integer variables, or on
unbounded continuous ones when there are integer variables. Furthermore,
being meant for few rows, it may not solve within `intFQMaxQPIter`
iterations a problem whose nodes have a degenerate dual with many rows, such
as the dual master problem of a bundle method with hundreds of cuts, whose
bounds are rows, and it then returns `kError` (`kLowPrecision` if it has an
incumbent), while it solves the primal master problems and, in general, the
problems with few rows. Also, the term on the integer variables weakens the
bounds of the nodes where many of them are free, so that a Hessian singular
on tens of binary variables may take thousands of nodes. The same tree can be
explored by `BranchAndXSolver`, whose relaxation is then the
`FASTQPARelaxationSolver` (since SMS++ 0.9.0,
[§16.12](16-change.md#sec-16-12)), which evaluates one node of
`FASTQPAMILPSolver` at a time. Finally, `PIPSMILPSolver`
needs a `Block` with at least one sub-`Block`; hence, not every `:MILPSolver` solves
an arbitrary Linear Program. Its `intMaxThread` is a budget of OpenMP threads shared by
the MPI processes, which it sets in the calling thread only for the load and
the solve, putting back the number that the thread had (since SMS++ 0.9.0),
and MPI, when the application has not initialized it, is initialized once by
the first `set_Block()`, also when more threads call it. It also ignores `dblRelAcc`, since the tolerances
at which the interior point method of PIPS stops are no options of PIPS (since
SMS++ 0.9.0; before, `dblRelAcc` was mapped onto `OUTER_BICG_TOL`, the
tolerance of the BiCGStab that solves its linear systems, which is not a gap
and is set by its own name). A row whose left-hand side is above its right-hand
side makes `compute()` of every `:MILPSolver` return `kInfeasible` without
calling the engine, and with no solution (since SMS++ 0.9.0), since in the
format of sense, right-hand side and range of the engines it would read as the
row with its two sides swapped. Each header lists the other limitations of its
engine (e.g., whether it has a time limit, a warm start, a detection of
infeasibility) and its specific parameters, while `CPXMILPSolver`,
`GRBMILPSolver`, `SCIPMILPSolver`, `HiGHSMILPSolver`, `MOSEKMILPSolver` and
`PIPSMILPSolver` also accept in the `ComputeConfig` the parameters of their
engine, under the names that the engine gives them. For instance, a
`ComputeConfig` for `GRBMILPSolver` may contain, among its integer
parameters,

    intMaxThread    1      # a parameter of Solver, mapped onto Threads
    Method          1      # a parameter of Gurobi: the dual simplex

and `BarConvTol 1e-12` among its double ones. The names of CPLEX are those
that `CPXgetparamnum()` knows (e.g., `CPXPARAM_Preprocessing_Presolve`),
those of SCIP its paths (e.g., `limits/time`), those of HiGHS its options
(e.g., `solver`) and those of MOSEK its symbolic names (e.g.,
`MSK_IPAR_OPTIMIZER`). An integer parameter of MOSEK can also be given as a
string one, whose value is then the symbolic constant. In any case, the parameters are
set in the order in which the `ComputeConfig` lists them, the integer ones
before the double ones. Hence, when a parameter of `Solver` and one
of the engine are the same (say, `intMaxThread` and `Threads`), the one
listed last prevails. A name that belongs neither to SMS++ nor to the engine
makes `set_ComputeConfig()` throw `std::invalid_argument`, unless the
`ComputeConfig` is relaxed ([§11.5](11-configuration.md#sec-11-5)).
[Table 6.3](06-solver.md#tab-6-3) gives the parameters of the engine onto
which those of `Solver` are mapped. For the other back-ends, the header of
each class lists the few parameters that its engine has (e.g., `intMaxIter`
is there the limit on the iterations of an interior-point or active-set
method).

<span id="tab-6-3"></span>**Table 6.3.** The parameters of `Solver` and of
`MILPSolver` mapped onto those of the general-purpose engines; "--" means
that the parameter is ignored. Since `intMaxIter` counts branch-and-bound
nodes, it has no effect on a continuous problem. With Gurobi, SCIP, HiGHS
and MOSEK, `intMaxSol` stops the search once that many (improving)
solutions have been found, while for CPLEX it is the size of the pool of
solutions, through which, after a MIP solve, `new_var_solution()` goes, the
incumbent excluded and the better solutions first, until the next
`compute()` starts again from the incumbent (since SMS++ 0.9.0; before, the
pool was not read back, and only the best solution was written in the
`Block`).

| Parameter | CPLEX | Gurobi | SCIP | HiGHS | MOSEK |
|---|---|---|---|---|---|
| `intMaxIter` | `MIP_Limits_Nodes` | `NodeLimit` | `limits/nodes` | `mip_max_nodes` | `MIO_MAX_NUM_BRANCHES` |
| `intMaxSol` | `MIP_Pool_Capacity` | `SolutionLimit` | `limits/solutions` | `mip_max_improving_sols` | `MIO_MAX_NUM_SOLUTIONS` |
| `intMaxThread` | `Threads` | `Threads` | -- | `threads` | `NUM_THREADS` |
| `intLogVerb` | `ScreenOutput` | `LogToConsole` | `display/verblevel` | `output_flag` | `LOG` |
| `dblMaxTime` | `TimeLimit` | `TimeLimit` | `limits/time` | `time_limit` | `OPTIMIZER_MAX_TIME` |
| `dblRelAcc` | `MIP_Tolerances_MIPGap` | `MIPGap` | `limits/gap` | `mip_rel_gap` | `MIO_TOL_REL_GAP` |
| `dblAbsAcc` | `MIP_Tolerances_AbsMIPGap` | `MIPGapAbs` | `limits/absgap` | `mip_abs_gap` | `MIO_TOL_ABS_GAP` |
| `dblRAccSol` | `MIP_Pool_RelGap` | `PoolGap` | -- | -- | -- |
| `dblAAccSol` | `MIP_Pool_AbsGap` | `PoolGapAbs` | -- | -- | -- |
| `dblFAccSol` | `Simplex_Tolerances_Feasibility` | `FeasibilityTol` | `numerics/feastol` | `primal_feasibility_tolerance` | the four primal feasibility tolerances |
| `dblIntFeasTol` | `MIP_Tolerances_Integrality` | `IntFeasTol` | -- | `mip_feasibility_tolerance` | `MIO_TOL_ABS_RELAX_INT` |
| `intReoptimize` | -- | -- | `reoptimization/enable` | -- | -- |

`BranchAndXSolver`, which is not a back-end of `MILPSolver`, reads
`intMaxSol`, `dblRAccSol` and `dblAAccSol` in the same way as
`CPXMILPSolver` (since SMS++ 0.9.0): besides the incumbent it keeps up to
`intMaxSol` - 1 solutions within the two gaps, through which
`new_var_solution()` goes from the best one until the next `compute()`
starts again from the incumbent ([§16.8](16-change.md#sec-16-8)).

In the table, the names of CPLEX are written without the prefix
`CPXPARAM_`, and those of MOSEK without `MSK_IPAR_` or `MSK_DPAR_`. A value
of `dblMaxTime`, `dblRelAcc`, `dblAbsAcc` or `dblFAccSol` that is out of the
range of the parameter of SCIP onto which it is mapped (say, an infinite
`dblAbsAcc`) is taken by `SCIPMILPSolver` as the nearest end of the range,
while the integer parameters are passed to SCIP as they are. Note that before SMS++ 0.9.0 `SCIPMILPSolver` mapped
`dblRelAcc` onto the feasibility tolerances of SCIP (`numerics/feastol` and
`numerics/dualfeastol`), `dblAbsAcc` onto its zero tolerance
(`numerics/epsilon`), and `dblRAccSol` and `dblAAccSol` onto its gaps.
When CPLEX cannot create the threads that `Threads` asks for (the process
or its user being at its limit of threads or of address space, as it
happens on a machine under heavy load), `CPXMILPSolver` solves the problem
again on one thread and then restores `Threads` (since SMS++ 0.9.0; before,
`compute()` returned an error at every solve for as long as the limit
held).
In the same way, when the scheduler of HiGHS cannot create its threads
(which `HiGHSMILPSolver` tries before HiGHS does, since HiGHS ends the
process if only some of them can be created), `HiGHSMILPSolver` runs HiGHS
on one thread and then gives `threads` back, and a back-end whose solve
throws `std::system_error` makes `compute()` return `kError`, with the
reason on `std::cerr` (both since
SMS++ 0.9.0; before, the exception left `compute()` with the Solver and the
Block locked). The pool of threads of MOSEK (that of its TBB, one for the
process) ends the process when it cannot create a thread, either from a
worker of its own or by `exit()`, which no `catch` can prevent: hence
`MOSEKMILPSolver` creates the threads that `NUM_THREADS` asks for before
MOSEK does, unless the pool is known to have as many already, and if they
cannot be created it runs MOSEK on one thread and then gives `NUM_THREADS`
back (since SMS++ 0.9.0). The check that both `HiGHSMILPSolver` and
`MOSEKMILPSolver` make is the protected `MILPSolver::can_create_threads()`,
which creates the threads and keeps them alive together, as in a pool; once
a number of threads has failed, that number or more are taken to fail for
the rest of the process with no thread created (since SMS++ 0.9.0; before,
they were created and joined again at every solve, which could take most of
the time of a run).

`dblMaxTime` bounds the whole `compute()` of a `:MILPSolver`, not each
solve of the back-end in it: the time counts from the start of
`compute()`, so that the load of the problem and the processing of the
`Modification` are in it, and each solve that `compute()` runs (the one
again without the estimate of the optimal value, a pass of the cut
separation, and those that a back-end runs within one call, as the solve
of Gurobi with `DualReductions` 0 that tells an infeasible model from an
unbounded one, the solve from scratch after numerical troubles, or the
barrier after the simplex of `intIPMFallback`) is given what is left of it
by the protected `MILPSolver::time_left()` (since SMS++ 0.9.0; before, each
of them was given the whole `dblMaxTime`, and a `compute()` could last
several times it). The same holds for the `compute()` of a
`MILPRelaxationSolver` that runs the feasibility pump, all of whose solves
count from its start ([§16.12](16-change.md#sec-16-12)).

A continuous QP that the solve of `GRBMILPSolver` calls infeasible, or
infeasible or unbounded, is solved again from scratch by the primal simplex,
whose phase 1 finds a solution if there is one, and the first answer stands
only if the primal simplex does not overturn it (since SMS++ 0.9.0): the
proof of the dual simplex is a ray of the dual, which the round-off of data
spanning many orders of magnitude can fake, as on the master problem of a
`BundleSolver` whose subgradients have components from $10^{-11}$ to
$10^{2}$, which the dual simplex of Gurobi 13.0 calls infeasible or
unbounded after 24787 iterations, from the previous basis and from scratch
alike, while the primal simplex solves it in 964. An LP is not solved again, so that an
infeasible subproblem of a decomposition is not solved twice.

The certificate of a continuous problem that `GRBMILPSolver` finds
infeasible or unbounded comes from a solve of its own, with `InfUnbdInfo`
on, which may take as long as the one that has found the status: it is run
by the first of `has_dual_direction()`, `get_dual_direction()`,
`has_var_direction()` and `get_var_direction()` that is called after
`compute()`, unless the problem has changed since, and it is given what
that `compute()` had left of `dblMaxTime` (since SMS++ 0.9.0; before,
`compute()` ran it whether or not anyone asked for the certificate, and the
master problem of a `BundleSolver` above, which only reads the status,
gave to it the rest of its `dblMaxTime`).
PETSc is not thread-safe: hence `PERMONMILPSolver` initializes it once in
the process, and the calls to PETSc of all the `PERMONMILPSolver`
(the initialization, the solve and the destruction of the objects of
PETSc) are serialized by one lock, so that two of them whose `compute()`
runs at the same time solve one after the other (since SMS++ 0.9.0).
With the defaults of `Method` and `Threads`, Gurobi usually solves a Linear
Program by its concurrent method, which is not deterministic: when the
optimum is not unique, the optimal solution that `GRBMILPSolver` returns
(hence, say, the subgradient of a Lagrangian dual) may change from run to
run with the load of the machine, while `intMaxThread` $= 1$ or `Method`
$= 4$ (the deterministic concurrent method) makes it reproducible.
With all five engines, `dblUpCutOff` and `dblLwCutOff` stop a
mixed-integer solve from a callback of the engine (an event handler, for
SCIP) as soon as the bound or the incumbent of the search reaches them. On a Linear Program, instead,
`CPXMILPSolver`, `GRBMILPSolver` and `HiGHSMILPSolver` (the latter only on
a minimization) give the engine the cutoff that the dual simplex certifies
(cf. [Algorithm 6.1](06-solver.md#alg-6-1)).

A few other parameters of `MILPSolver` concern the model more than the
solve. With `intUseCustomNames` (1 by default) the rows and the columns are
named after the groups of `Constraint`s and `Variable`s they come from,
which makes the file of `strOutputFile` readable. If this name is not
empty, the problem is written there before each solve, in the format that
the engine infers from the extension, and hence the file holds the last
one. With `intSingleBound` (0 by default) `load_problem()` throws
`std::logic_error` on a column with more than one active
`OneVarConstraint`, whose intersection otherwise gives its bound; a
relaxed `OneVarConstraint` is out of it, i.e., it counts as
$-\infty \le x_j \le +\infty$, as a relaxed `FRowConstraint` is a row with
both sides infinite, and enforcing it brings it back in (since SMS++ 0.9.0;
before, every engine kept enforcing the relaxed bound). Then,
`dblIntFeasTol` is the integrality tolerance of the engine, with its
default. The parameter `dblObjRemovalTol` ($10^{-12}$ by default) rounds to
zero a cost coefficient that the removal of a `Variable` from a
`LinearFunction` leaves at most
`dblObjRemovalTol` $\cdot \max\{ 1 , |c| , |\delta| \}$, where $c$ is the
old coefficient and $\delta$ the change.
Finally, with `intFreeWorkspace` (since SMS++ 0.9.0; 0 by default)
`GRBMILPSolver`, `CPXMILPSolver` and `SCIPMILPSolver` free, after each
Linear Program that ends optimal (or stopped by the cutoff), the memory that
the engine keeps for the next solve (the presolved problem, the
factorization), and retain only the solution, the dual values and the basis.
This lowers the memory taken by many subproblems kept at once (as in a
decomposition), at the price of a longer next solve. Conversely, with
`intCertifyBasis` $k > 0$ (since SMS++ 0.9.0; 0 by default)
`HiGHSMILPSolver`, `GRBMILPSolver` and `CPXMILPSolver` may answer up to $k$
calls to `compute()` in a row on a Linear Program without running the
engine, provided that the last solve has ended optimal and that the
`Modification`s since have only changed the sides of the rows and the
bounds of the columns. In fact, the optimal basis of that solve then stays
dual feasible, and one solve with the factorization at hand
(`Highs_getBasisSolve()`, `GRBFSolve()`, `CPXftran()`) gives the new values
of its basic variables. If these are within their bounds (up to the primal
feasibility tolerance of the engine) `compute()` returns `kOK`, with the
dual solution of the last solve; otherwise, it returns `kCutOff` if the
value of the basic solution, which is a valid bound, reaches the cutoff,
and else the engine solves the problem from that basis (the other back-ends
ignore the parameter, and `GRBMILPSolver` and `CPXMILPSolver` answer
nothing after `intFreeWorkspace` has freed the factorization). In the same spirit, with `intReoptimize`
(since SMS++ 0.9.0; 1 by default) `SCIPMILPSolver` keeps the search of a
mixed-integer problem from one call to `compute()` to the next, by the
reoptimization of SCIP ([Gamrath, Hiller and Witzig
2015](Z-bibliography.md#ref-gamrath2015)), for as long as the
`Modification`s since have only changed the `Objective` or restricted the
feasible region (bounds and sides tightened, `Variable`s fixed, rows
added; `MILPSolver::restricts_only()` says which): the next solve then
starts from the leaves of the tree of the previous one, those pruned by
bound included, under the new costs, and SCIP needs not presolve the
problem again. A tighter bound of a column, which SCIP would undo at the
next run, is given to SCIP as a row of a single column, and tighter sides
as a copy of the row; any other `Modification` (a bound or a side relaxed,
a change of a coefficient of a row or of the integrality of a column, a
`Variable` added or removed) makes the problem be loaded again, and the
search start from scratch. The parameter is in force only on a problem
that is solved as a mixed-integer one (`intRelaxIntVars` 0) with a linear
`Objective`, linear rows and no lazy constraints; note that it switches off
in SCIP the dual reductions, the restarts and the multi-aggregation of
variables, the first solve included, so that a single solve may be slower
than without it, and that setting it to 0 gives SCIP a problem solved from
scratch at each call. The parameter `reoptimization/enable` of SCIP is the
same as `intReoptimize` (before SMS++ 0.9.0, setting it to 1 made SCIP read
data that it had freed at the first `Modification`). The other back-ends
ignore the parameter. The time of a `:MILPSolver` is split by
`get_phase_time()` (since SMS++ 0.9.0) into the wall-clock seconds spent in
all of `compute()` (`ePhaseCompute`), in loading the problem and processing
the `Modification`s (`ePhaseModel`), in `guts_of_compute()` (`ePhaseGuts`),
in the calls of the library of the engine that set it up and factorize its
data (`ePhaseSetup`, e.g., `osqp_setup()`) and that solve (`ePhaseSolve`,
e.g., `GRBoptimize()`), and in reading the primal and dual solutions
(`ePhaseSolution`); the time of the interface between the `Block` and the
engine is then that of `ePhaseCompute` and `ePhaseSolution` less that of
`ePhaseSetup` and `ePhaseSolve`. A starting solution
of a mixed-integer problem is given by `add_mip_starts()`, with the indices
of the columns (`HiGHSMILPSolver` and `MOSEKMILPSolver` take only the first
one). The parameters `intConsModification`, `intHomogeneousDirection`,
`strWarmStartSolution` and `strWarmStartVariables`, instead, are accepted
only in order for the configurations that set them not to be refused, and
have no effect.

On a continuous QP that the active-set method of HiGHS fails to solve,
`HiGHSMILPSolver` tries again from scratch, then with larger regularizations
of the Hessian, and throws `std::runtime_error` if none of these attempts
solves it. On a Linear Program that HiGHS leaves with an unknown status, with
no status at all (a run that ends in error, since SMS++ 0.9.0) or with a
solve error it tries again from scratch, and then with the other algorithm
(the interior point after the simplex, and vice versa). Since SMS++ 0.9.0,
the last attempt is the primal simplex from scratch and without the
presolve, whose phase 1 proves infeasible a badly scaled LP on which the
dual simplex fails.
Only then does it answer `kError`, while a limit set in the `ComputeConfig`
still gives `kStopTime` or `kStopIter`. An LP that HiGHS declares optimal
while its primal solution is not feasible goes through the same attempts. If
none of them gives a feasible solution, `compute()` returns `kLowPrecision`
(since SMS++ 0.9.0) with no bound on either side and no primal solution,
although the dual solution is still available (e.g., for the cut of a
Benders subproblem). However,
before the last attempt and after it, an LP that HiGHS leaves with an unknown
status, or declares optimal without a feasible primal solution, is taken as
solved, with `kOK`, its bounds and its primal solution (since SMS++ 0.9.0),
if its dual solution is feasible and its primal solution violates no row and
no bound by more than the `primal_feasibility_tolerance` of HiGHS plus
`RoundoffTol` (1e-12) times the magnitude of that row or bound. This is
needed since the absolute tolerance of HiGHS is below the rounding error of
rows whose sides are, say, 1e+10, as in a Benders master problem with the
costs of a power system; on such a problem HiGHS may refuse an optimal
solution, and the primal simplex from scratch may even declare the LP
unbounded.

The main parameters that `MILPSolver` adds to those of
[§6.4](06-solver.md#sec-6-4) decide how the integrality and the dynamic
`Constraint`s are treated. With `intRelaxIntVars` 0 (the default) the
problem is solved as it is; with 1 its continuous relaxation is solved (the
integer `ColVariable`s are passed to the engine as continuous ones) and no
`Constraint` is separated; with 2 the continuous relaxation is solved as
well, within a separation loop driven by the base class. In a mixed-integer
problem, a nonzero `intCutSepPar` has the back-ends that support it
(`CPXMILPSolver`, `GRBMILPSolver` and `SCIPMILPSolver`) call
`generate_dynamic_constraints()` of the `Block` from a callback of the
branch-and-bound, at the points of the search selected by the bits of its
value (as each header specifies). These `Constraint`s are then given to the
engine as user cuts or lazy constraints. An exception of the separation does
not cross the code of the engine, in which it is thrown: the back-end keeps
the first one, stops the engine, and `compute()` throws it once the engine
has returned (since SMS++ 0.9.0). `HiGHSMILPSolver` uses its callback only to check
the cutoffs: it throws `std::runtime_error` when user cuts are asked for,
and the lazy constraints it separates are not passed to the engine, whose
public interface cannot take them from a callback. `MOSEKMILPSolver`, whose
engine has a callback (used for the cutoffs) through which no cut can be
added, throws `std::invalid_argument` on a
mixed-integer problem with an `intCutSepPar` that requires separation (any
of its three lowest bits set).
The loop of `intRelaxIntVars` 2, instead, only needs the solution of
continuous problems, and therefore it works with any back-end. It is the
one used to compute the bound of a continuous relaxation strengthened by
separated `Constraint`s, as in [Recipe R3](R3-cfl-three-ways.md#rec-R3),
and it is in fact the cutting-plane method of
[Kelley 1960](Z-bibliography.md#ref-kelley1960) applied to the
`Constraint`s that the `Block` separates. The bits of `intCutSepPar` have
the same meaning in `CPXMILPSolver`, `GRBMILPSolver` and `SCIPMILPSolver`:
bit 0 (+1) separates user cuts at the root node, bit 1 (+2) at the other
nodes and bit 2 (+4) lazy constraints at each feasible solution.
`CPXMILPSolver` also reads two more bits (+8, +16), on how CPLEX filters
the user cuts. The separation `Configuration`s given to
`generate_dynamic_constraints()` in the three cases are chosen by the
parameters `vintCutSepCfgInd` and `vstrConfigDBFName` of each of them.

<span id="alg-6-1"></span>**Algorithm 6.1** (`compute()` of `MILPSolver`).

```text
 1  procedure COMPUTE()
 2     process the pending Modifications, changing the problem of the engine
 3     σ ← the status of the solution of the problem by the engine
 4     if the engine stopped at dblUpCutOff or dblLwCutOff then σ ← kCutOff
 5     if intRelaxIntVars = 2 then
 6        for k = 1, …, intMaxCutPasses − 1 while σ ∈ { kOK , kLowPrecision } do
 7           write the solution x̄ in the ColVariables of the Block
 8           have the Block generate its dynamic Constraints violated by x̄
 9           if no Constraint has been generated then break
10           process the new Modifications (the new rows go to the engine)
11           σ ← the status of the solution of the new problem
12     if σ = kOK and the check of the optimality conditions is on then
13        if a residual of the solution exceeds its tolerance then σ ← kError
14     return σ
```

[Algorithm 6.1](06-solver.md#alg-6-1) is implemented by
`MILPSolver::compute()` in
[`MILPSolver.cpp`](https://gitlab.com/smspp/milpsolver/-/blob/develop/src/MILPSolver.cpp),
while the solution of the problem at lines 3 and 11 is the task of each
derived class. Note that the engine solves at most `intMaxCutPasses` problems
(1000 by default), and that the dynamic `Constraint`s of line 8 are those that
`generate_dynamic_constraints()` of the `Block` produces; what and how much to
separate is decided by the `Block`, typically according to the `Configuration`
of its dynamic `Constraint`s (cf. [Chapter 11](11-configuration.md#ch-11)).
A solve that gives a solution without a proof of optimality (`kLowPrecision`,
as the barrier of Gurobi may on an ill-conditioned problem) goes on with the
loop as an optimal one does, since its solution is still the point to separate
(since SMS++ 0.9.0; before, the loop stopped there with the violated
`Constraint`s still out of the problem).
At line 4, a mixed-integer solve is stopped by the callback of the engine
as soon as its bound or its incumbent reaches a cutoff. On a Linear Program
(also within the loop of `intRelaxIntVars` 2), instead, `CPXMILPSolver`,
`GRBMILPSolver` and `HiGHSMILPSolver` give the engine the cutoff that the
dual simplex certifies (`dblUpCutOff` for a minimization and `dblLwCutOff`
for a maximization, only the former for HiGHS). Hence, a solve whose dual
objective passes it stops with `kCutOff` and with its current dual
solution, which is feasible and gives, say, a valid Benders cut. Since
$\sigma$ is then neither `kOK` nor `kLowPrecision`, the loop stops as well.
No other back-end checks the cutoffs on a continuous problem. At line
10,
`DAQPMILPSolver` (since SMS++ 0.9.0, with `intDAQPWarmStart` 1, the default)
gives the new problem to the workspace of DAQP already set up, instead of
setting DAQP up again, whenever its columns, its Hessian and its sense are
those of the previous one. Then, if the working set of the last solve is made
of the same constraints, with the same coefficients, its factorization is kept,
and each new row (e.g., a cut) costs a product with the factor of the Hessian.
Otherwise, the working set is factorized again, while the factor of the Hessian
is still kept.

At lines 12-13, the optimality conditions are checked when `dblKKTTol` is positive (it is 0 by
default, save for `PERMONMILPSolver`, where it is $10^{-6}$; besides, some
back-ends check by themselves the solutions that their engine may have got
wrong). The solution is then written in the `Block`, and three residuals are
measured on it. Hence, `compute()` keeps the `Block` `lock()`-ed for the
whole solve whenever the check may happen, i.e., with `dblKKTTol` positive,
with `intSafeBound`, or with a back-end that may check by itself (say,
`HiGHSMILPSolver` on a continuous QP), and otherwise only `read_lock()`s it
while it loads the changes (since SMS++ 0.9.0). Let $\pi = -y$ be the multipliers of the rows, $y$ being the
dual values that their `get_dual()` gives, and $z = \nabla f(x) - A^\top
\pi$ those of the bounds. The primal residual is the largest violation of a
row, of a bound or (in a mixed-integer problem) of the integrality, each
divided by $\max\{ 1 , |\text{side}| \}$. The dual residual is the largest
part of a $\pi_i$ or of a $z_j$ whose sign points to an infinite side or
bound, divided by $\max\{ 1 , \| \nabla f(x) \|_\infty \}$. The gap is

$$
\Big( \sum_i | \pi_i ( A_i x - b_i ) | + \sum_j | z_j ( x_j - \beta_j ) |
\Big) \Big/ \max\{ 1 , | f(x) | \}
$$

where $b_i$ and $\beta_j$ are the side and the bound to which the sign of
the multiplier points; for a convex QP, it is the difference between the
primal and the dual value. The dual residual and the gap are only measured
on a continuous (or relaxed) problem with linear rows, an `Objective` whose
`Function` is a `C05Function`, and an engine that gives the dual solution.
If a residual exceeds the tolerance, `compute()` returns `kError`, while the
solution can still be read and `get_kkt_residuals()` gives the three values.
A relaxed `FRowConstraint` has $l_i = -\infty$ and $u_i = +\infty$ in the
check, as it is free in the engine (since SMS++ 0.9.0; before, a solution
violating it failed the check).

With `intSafeBound` nonzero (since SMS++ 0.9.0; it is 0 by default) the
same multipliers give, on a convex problem, a bound that does not depend on
the tolerances of the engine: each $\pi_i$ whose sign points to an infinite
side is set to 0, $z = \nabla f(\hat{x}) - A^\top \pi$, and the convexity
of $f$ gives, for every feasible $x$,

$$
f(x) \geq f(\hat{x}) - \nabla f(\hat{x})^\top \hat{x} + \sum_i \min\{
\pi_i l_i , \pi_i u_i \} + \sum_j \min\{ z_j \underline{x}_j , z_j
\overline{x}_j \} ,
$$

whatever $\hat{x}$ and $\pi$ are, which `get_safe_bound()` gives (with the
sign of the sense). The bounds $\underline{x}$ and $\overline{x}$ are those of
the `Block` intersected with the ones written in the engine only by
`write_col_bounds()` (e.g., by a branching), and $z$ is computed out of $\pi$,
not read from the reduced costs of the engine: the bound is there also when
these do not fit the `OneVarConstraint`s of the `Block`, e.g., a reduced cost
that points to such a bound. Of course, it is $-\infty$ as soon as a
$z_j \neq 0$ points to an infinite bound, i.e., on any variable unbounded on
one side whose reduced cost is not exactly 0. A finite safe bound replaces the
`get_lb()` of a minimization (the `get_ub()` of a maximization) of
`GRBMILPSolver`, `CPXMILPSolver`, `HiGHSMILPSolver`, `SCIPMILPSolver` and
`DAQPMILPSolver`, which is how `BranchAndXSolver` bounds a node with it.

A `:MILPSolver` may also give the basis of its last solve as a `State`
(`MILPSolverState`, since SMS++ 0.9.0), the status of each column and
row together with the bounds written in the engine only by
`write_col_bounds()`, and start its next solve from one given by
`put_State()`:
`GRBMILPSolver` and `CPXMILPSolver` give their basis, `DAQPMILPSolver` its
working set, and `HiGHSMILPSolver` its basis for a Linear Program only, since
HiGHS starts a QP from a basis only together with a primal point feasible for
the new bounds; the others give none. GUROBI and CPLEX start a QP from a
basis only with the simplex method, which has to be asked for (`Method` 1
and `CPXPARAM_QPMethod` 2, the dual simplex), since their default method for
a QP does not use it. `get_col_solution()` gives the primal solution by
column, which these five engines read without writing it in the `Block`;
the others write it in the `Variable`s of the `Block` and read it back, with
the `Block` locked with the identity of the `:Solver` unless it owns it
already (since SMS++ 0.9.0; before, with no lock).
The costs of the columns may be written in the engine only as well, with no
`Modification`, by `write_obj_coefs()` (since SMS++ 0.9.0), which
`GRBMILPSolver`, `CPXMILPSolver`, `HiGHSMILPSolver` and `SCIPMILPSolver` do
in place (`can_write_obj_coefs()`); the costs of the `Block` come back by
`give_back_obj_coefs()`. In between, `compute()` leaves the `Modification`s
in the queue, since one that gives a difference (a `C05FunctionModLin` of the
`Objective`, which every engine adds to its coefficients) would be added to
costs that are not those of the `Block`; the first `compute()` after
`give_back_obj_coefs()` applies them to the costs of the `Block`. Meanwhile
`compute()` does no separation either, and its check of `dblKKTTol` is that
of the primal residual only, the duals being those of other costs.
The entries, right-hand sides and column bounds of the reserved rows and
columns, inert at the load ($[0,0]$ columns with no cost, rows $a^\top x
\leq +\infty$ with no entry), are written in the engine only by
`write_reserved_coefs()`, `write_reserved_rhs()` and
`write_reserved_col_bounds()` (since SMS++ 0.9.0), each class in its own
range, in an engine for which `can_write_reserved_slots()` is `true`:
`CPXMILPSolver`,
`GRBMILPSolver`, `SCIPMILPSolver`, and `HiGHSMILPSolver` as long as its
interior point cannot run (no `intIPMFallback`, no interior point on an
LP). Like `write_obj_coefs()`, they do not touch the `Block`.
Both serve the use of every `:MILPSolver` as the `:RelaxationSolver` of the
nodes of `BranchAndXSolver`, which all the engines have from their common
base `MILPRelaxationSolver` ([§16.12](16-change.md#sec-16-12)), whose
feasibility pump changes the costs so, and puts in its reserved columns and
rows, the first range of the block, the distance of the general integer
variables and its cutoff.

With `intIPMFallback` $k > 0$ (since SMS++ 0.9.0; it is 0 by default) the
simplex of a continuous problem is stopped after $k$ iterations, and the
problem is solved again by the barrier (with the crossover that the engine
does by default, and therefore the next solve starts from a basis); nothing
changes if the method is already the barrier. `GRBMILPSolver` and
`CPXMILPSolver` implement it, and `HiGHSMILPSolver` and `MOSEKMILPSolver`
do so on a Linear Program only, since their continuous QPs are not solved
by the simplex. `MOSEKMILPSolver`, furthermore, does so only if
`MSK_IPAR_OPTIMIZER` selects a simplex, since otherwise MOSEK solves a
Linear Program by its interior point. Any other back-end ignores it.
This is meant for a problem that is re-solved many times from the
previous basis, like the master problem of a bundle method, on which the
simplex of a QP may stall for millions of iterations that the barrier does in
a few dozen. Of course, the barrier gives its multipliers only to the
precision of its stopping test, which has to be tightened where the
multipliers matter; for instance, the master problems of the tests use
`BarConvTol` $10^{-12}$ with Gurobi (cf. [§19.8](19-nondifferentiable.md#sec-19-8)).
On such a problem, `GRBMILPSolver` also defers the update of the Gurobi
model that follows the deletion of dynamic columns to the next solve or read
(since SMS++ 0.9.0), instead of updating it at each deletion. Yet, it makes
the pending deletions effective before adding a column, since Gurobi, given
columns deleted and added in the same update, loses the basis and solves the
next problem from scratch.

The dual values that the engines return are written in the `RowConstraint`s
with the sign changed, so that they follow the convention of
`RowConstraint`. Similarly, the multipliers of the columns of a certificate
of infeasibility are $-A^\top y$, rather than the reduced costs
$c - A^\top y$ of a dual point. Both conventions, and how they relate to
those of the specialized `:Solver`s of `MCFBlock`, are stated in
[Chapter 9](09-solution.md#ch-9). Note also that
`get_dual_direction_value()` gives the value of the certificate as the
engine reports it (CPLEX and Gurobi) or as the back-end computes it out of
the certificate (MOSEK, Clarabel, PIQP and OSQP), the other back-ends not
having it (`has_dual_direction_value()` is then `false`). This value is in
general different from the constant of the cut that the certificate defines,
i.e., the sum, over the rows and the bounds, of $-\pi_i b_i$ with $b_i$ the
side to which the multiplier points.
