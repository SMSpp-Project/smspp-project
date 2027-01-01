# 14. LagBFunction and BendersBFunction {#ch-14}

[Source: [`SMS++/include/LagBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LagBFunction.h), [`BendersBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h),
[`LagrangianDualSolver/include/LagrangianDualSolver.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h),
[`BendersDecompositionSolver/include/BendersDecompositionSolver.h`](https://gitlab.com/smspp/bendersdecompositionsolver/-/blob/develop/include/BendersDecompositionSolver.h);
[`CapacitatedFacilityLocationBlock/include/CapacitatedFacilityLocationBlock.h`](https://gitlab.com/smspp/capacitatedfacilitylocationblock/-/blob/develop/include/CapacitatedFacilityLocationBlock.h);
the tests `test_bds.cpp` of
[`tests/CapacitatedFacilityLocationBlock`](https://gitlab.com/smspp/tests/-/tree/develop/CapacitatedFacilityLocationBlock)
(`CFL_BDS_test`) and of
[`tests/TwoStageStochasticBlock`](https://gitlab.com/smspp/tests/-/tree/develop/TwoStageStochasticBlock)]

We are concerned in this chapter with the two members of the `Function`
family that are at the same time a `Block` and a `C05Function`,
`LagBFunction` and `BendersBFunction`, and with the two `Solver`s that build
decompositions out of them, `LagrangianDualSolver` and
`BendersDecompositionSolver`. Each of the two functions wraps a single inner
`Block` and presents it, evaluated, as a first-order function of some outer
`Variable`s. This turns the idea "the value of a function is the optimum of
a subproblem" ([§13.2](13-function-family.md#sec-13-2)) into reusable
components, on which Lagrangian relaxation
([Recipe R4](R4-cfl-lagrangian.md#rec-R4)) and Benders decomposition
([Recipe R5](R5-cfl-benders.md#rec-R5)) are built.

We first describe the pattern that the two functions share
([§14.1](14-lag-benders-bfunction.md#sec-14-1)). Then we discuss the
Lagrangian function of a `Block`, with its pools, the translation of the
changes of the inner `Block`, the `LagrangianDualSolver` and the meaning of
the bound it computes ([§14.2](14-lag-benders-bfunction.md#sec-14-2)), and
the value function of a `Block`, with its optimality and feasibility cuts
and its phase one ([§14.3](14-lag-benders-bfunction.md#sec-14-3)). After a
remark on the generality of the two constructions
([§14.4](14-lag-benders-bfunction.md#sec-14-4)) and the idioms
([§14.5](14-lag-benders-bfunction.md#sec-14-5)), we describe the
`BendersDecompositionSolver`, which builds and solves the Benders
decomposition of a `Block` ([§14.6](14-lag-benders-bfunction.md#sec-14-6));
the notes and references close the chapter
([§14.7](14-lag-benders-bfunction.md#sec-14-7)).

## 14.1 Two hybrids, one pattern {#sec-14-1}

[`LagBFunction`](https://smspp.gitlab.io/smspp-project/d2/df7/class_s_m_spp__di__unipi__it_1_1_lag_b_function.html)
and
[`BendersBFunction`](https://smspp.gitlab.io/smspp-project/dd/d28/class_s_m_spp__di__unipi__it_1_1_benders_b_function.html)
both derive from `Block` and from `C05Function`. As a `Block`, each holds one
sub-`Block`, the "base" `Block` $(B)$ that represents the subproblem. As a
`C05Function`, each is a first-order function of a set of active `Variable`s,
which we call the *outer* `Variable`s, that are *not* `Variable`s of the
hybrid `Block` (they belong to whatever outer `Block` defines them). The
pattern that both follow has four parts:

- to *evaluate* the function at given values of the outer `Variable`s, the
  hybrid sets up $(B)$ accordingly and calls `compute()` of a generic
  `:Solver` registered to $(B)$ (in a `LagBFunction`, since SMS++ 0.9.0,
  the one that it registers itself, as described below; before, the first
  `:Solver` of $(B)$, unless the parameter `intInnrSlvr` named another, or
  was negative, in which case there was none and `compute()` threw);
- the *linearization* of the function at that point is read off the primal or
  the dual solution of $(B)$, as in [Lemma
  13.1](13-function-family.md#lem-13-1), and a `LagBFunction` takes it
  (since SMS++ 0.9.0) only from a primal solution that its `:Solver`
  reports as feasible (`is_var_feasible()`). In fact, $c(x^*)$ plus the
  Lagrangian term bounds the function only for a feasible $x^*$, which an
  inner `:Solver` stopped early may not have (say, a `LagrangianDualSolver`
  at a target, whose convexified solution violates the relaxed constraints);
- the hybrid keeps *pools of primal or dual `Solution`s* of $(B)$, one per
  linearization, so that the surrounding cutting-plane, bundle ([Chapter
  19](19-nondifferentiable.md#ch-19)) or Benders method can reoptimize;
- any *change of $(B)$* is translated into the corresponding change of the
  value and of the pools, and issued as a `C05FunctionMod` ([Chapter
  8](08-modification-janus.md#ch-8), [Chapter
  13](13-function-family.md#ch-13)) to whoever solves the outer problem.

A `LagBFunction` (since SMS++ 0.9.0) derives from
[`C05FunctionBlock`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05FunctionBlock.h),
the common base of the hybrids that owns the inner `:Solver` and always
registers it itself: a `:Solver` that someone else has registered to $(B)$
is never used. It is given in one of two ways, either a `BlockSolverConfig`,
of which it keeps a copy (`set_inner_BlockSolverConfig()`, which the
`BlockSolverConfig` in the `ComputeConfig` of the `LagBFunction` reaches),
or a `:Solver` already built (`set_inner_Solver()`, which is how a test
gives the `BoxSolver` of a small $(B)$); each returns a ticket, with which
`reset_inner_BlockSolverConfig()` takes the given one back only if it is
still the current one, so that whoever gave it (say, a `Solver` that has
borrowed the hybrid) does not remove one given since by somebody else. The
`:Solver` is registered at the first `compute()`, or before it by
`attach_inner_Solver()`, and `intInnrSlvr` is its index among the `Solver`s
of the `BlockSolverConfig` (0 for one already built; negative values are
refused, one too large throws at the attach). An attach that fails leaves
nothing registered, and `get_inner_Solver()` is `nullptr` until the attach
and after `detach_inner_Solver()`, which the next `compute()` undoes.
Finally, `suspend_inner_Solver()` un-registers the `:Solver`, without
deleting it, until `resume_inner_Solver()` registers it again, which is
what two `LagrangianDualSolver`s that share a component do
([§14.2](14-lag-benders-bfunction.md#sec-14-2)); with neither a `BlockSolverConfig` nor a `:Solver`,
or a suspended one, `compute()` throws.

Both hybrids also apply the weight of the `Objective` of their inner `Block`
([§12.2](12-sub-block.md#sec-12-2)), which the `:Solver` of $(B)$ does not
see. The value, the linearizations and the constant term of a
`BendersBFunction` are those of its inner `:Solver` multiplied by the weight
of $(B)$ and by that of the `BendersBFunction`, and so are (since SMS++
0.9.0) its lower and upper estimates. These come from the lower and the
upper bound of the `:Solver` (swapped if the product is negative), which
differ when it stops before optimality, say at a cutoff. Conversely, the
cutoffs that the `BendersBFunction` gives to the inner `:Solver` are divided
by the same product, and swapped if the product is negative, while the
absolute accuracy is divided by its absolute value; none of them is given
when the product is zero. A `LagBFunction` treats its value, its
estimates and the constants of its linearizations in the same way, with the
product $W$ of the weight of $(B)$ and its own, to which it adds the linear
term $y b$ of the dualized constraints: its value is $W v + y b$, with $v$
that of the inner `:Solver`. Hence, it gives the inner `:Solver` a cutoff $c$
as $( c - y b ) /
W$, anew at each `compute()` since $y b$ changes with $y$ (since SMS++ 0.9.0;
before, as $c / W$), and the absolute accuracy divided by $W$; the inner
`:Solver` gets none of them when $W$ is zero. A NaN cutoff or accuracy means
"not given", and given after a value it gives the inner `:Solver` back no
cutoff and no absolute accuracy (since SMS++ 0.9.0; before, the inner
`:Solver` kept the old ones). The estimate of the
value of `set_value_estimate()` ([§6.4](06-solver.md#sec-6-4)) goes the same
way to the inner `:Solver` of both, and of `InvestmentFunction`, at once and
for its next `compute()` only (since SMS++ 0.9.0): the `Function` keeps
nothing, drops the estimate when there is no inner `:Solver` yet (for a
`LagBFunction`, also when its inner `:Solver` is still to be attached),
and takes it
back from the inner `:Solver` when its `compute()` does not reach the one of
the `:Solver`. With no inner
`:Solver`, nothing being known of the value, the lower estimate of a
`LagBFunction` is $-\infty$ and the upper one $+\infty$ (the latter since
SMS++ 0.9.0; before, it was $-\infty$ as well). With the default
`intPushCostToOwner` 1, the Lagrangian cost of each `Variable` is written in
the `Objective` of the `Block` of $(B)$ that defines it, divided by the
weight with which that `Objective` enters the value, and hence the Lagrangian
term enters with no weight. With 0, all of it goes into the `Objective` of
$(B)$, and those of the sub-`Block`s, which are then left untouched, may be
of any kind. The parameter can be changed at any time: the `Objective`s of
$(B)$ are first given back their original costs, and the function, and with
it the global pool, stay the same (since SMS++ 0.9.0; before, a change after
a `compute()` took the Lagrangian costs as the original ones). A change of the weights inside $(B)$ reaches the hybrid as a
`BlockWeightMod`, which a `LagBFunction` turns into new Lagrangian costs and
an `AlphaChanged` `LagBFunctionMod`, the constants of its global pool
following the weights ([§14.2](14-lag-benders-bfunction.md#sec-14-2)); the
weight of a sub-`Block` multiplies that of the `Block` among whose sub-`Block`s
it is, also while a `Solver` of the latter has moved it under another father,
as a `LagrangianDualSolver` inside the one of the hybrid does with its
components and a `BendersDecompositionSolver` with its subproblems (since
SMS++ 0.9.0; before, such a change threw `std::out_of_range`).
The Lagrangian costs are written, and the original ones given back, with
$(B)$ owned by the `LagBFunction` for the whole sweep over its sub-`Block`s,
unless another entity of the calling thread owns it, so that a `Solver` of
one of them in another thread cannot change a cost halfway; the
`LagBFunction` ignores the `Modification`s of $(B)$ only while it writes
them, also when writing throws (since SMS++ 0.9.0; before, $(B)$ was not
owned for the whole sweep, and an exception while giving back the original
costs left every later change of $(B)$ ignored until the next
`compute()`).
With `intPushCostToOwner` 0, a change of the constant of the `Objective`
of a sub-`Block` that another `Solver` has moved under another father is an
unpredictable one, since its weight in the function is not known (since
SMS++ 0.9.0; before, it shifted the function by a wrong amount).

## 14.2 `LagBFunction`: the Lagrangian function of a `Block` {#sec-14-2}

`LagBFunction` represents the Lagrangian function of its inner `Block` $(B)$
with respect to a chosen set of terms
([`LagBFunction.h:77-156`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LagBFunction.h#L77-156)).
Given the inner problem

$$
(B) \quad \max \{\, c(x) : x \in X \,\}
$$

whose `Objective` is an `FRealObjective` with a `LinearFunction` or a
`DQuadFunction` inside, and a vector of pairs
$\langle y_i , g_i(x) \rangle$, $i \in I$, where each $g_i$ is a
`LinearFunction` in the same `Variable`s $x$ as $(B)$ and each $y_i$ is a
Lagrangian multiplier,
`LagBFunction` is the function

$$
\varphi(y) = \max \Big\{\, c(x) + \sum_{i \in I} y_i g_i(x) :
x \in X \,\Big\} .
\tag{14.1}
$$

The $g_i$ are meant to be (a part of) the complicating constraints of some
original problem $(O)$, relaxed in a Lagrangian fashion. The multipliers $y_i$
are the outer `Variable`s, i.e., `ColVariable`s that the `LagBFunction` does
not own (they are "conceptually fixed" while $(B)$ is solved), and the sign
constraints that the relaxed inequalities impose on them are a concern of the
outer `Block`. The pairs can be added and removed (`add_dual_pairs()`,
`remove_variable[s]()`), which is how dynamically generated constraints are
relaxed. With respect to
[§13.2](13-function-family.md#sec-13-2), the multipliers $y$ play the role of
the argument $x$ there, and the inner variables $x$ that of $u$; the
properties of (14.1) are therefore those of [Lemma
13.1](13-function-family.md#lem-13-1).

<span id="lem-14-1"></span>**Lemma 14.1.** *Assume that the maximum in (14.1)
is attained for every $y$. Then $\varphi$ is convex, and if $\bar x$ is
$\varepsilon$-optimal in (14.1) at $\bar y$, then $h = [ g_i(\bar x) ]_{i \in
I}$ satisfies $\varphi(y) \ge \varphi(\bar y) - \varepsilon + h (y - \bar y)$
for all $y$, i.e., it is an $\varepsilon$-subgradient of $\varphi$ at $\bar
y$. If $(B)$ is a minimization, $\varphi$ is concave and $h$ is an
$\varepsilon$-supergradient.*

*Proof.* [Lemma 13.1](13-function-family.md#lem-13-1) and the remark after it,
with $c(x)$ in place of $c u$ and $[ g_i(x) ]_{i \in I}$ in place of $b - A
u$: its proof uses them only as the values at $u$ of two functions, and
neither their linearity nor any property of $U$. The minimization case follows
by applying this to $-c$ and $-g$. $\square$

Hence `LagBFunction` is, in general, a nonsmooth `C05Function`: the
gradient exists at $y$ only if the optimal $x(y)$ gives a unique $h$,
which may well not happen; however, one can still use each $h$ as an
$\varepsilon$-subgradient. `LagBFunction` automates the apparatus, i.e.,
turning $(B)$ into $\varphi$, evaluating it by calling a `:Solver`
registered to $(B)$, maintaining the local and global pools, and keeping
$\varphi$ in sync as $(B)$ changes. It is not supposed to have any
`Variable` or `Constraint` beyond those of $(B)$.

When $X$ is unbounded, $\varphi(y)$ may be $+\infty$. The inner `:Solver`
then proves it by a direction $\chi$ of $X$ along which the objective of
(14.1) grows indefinitely, its `has_var_direction()` returns true, and
`LagBFunction` turns $\chi$ into a vertical linearization
([`LagBFunction.cpp:2159-2180`](https://gitlab.com/smspp/smspp/-/blob/develop/src/LagBFunction.cpp#L2159-2180)).
For a linear $c$ and $g(x) = b - A x$ (as in
[§13.2](13-function-family.md#sec-13-2)), $\varphi(y) = +\infty$ wherever
$c \chi > y (A \chi)$, hence $c \chi \le y (A \chi)$ holds on the domain of
$\varphi$: it is the feasibility cut of the Lagrangian dual
$\min \{ \varphi(y) \}$, which cuts off the current $y$.

### The global pool

An entry of the global pool is a solution $x^*$ of $(B)$, or a convex
combination $\sum_k \theta_k x^k$ of solutions (a *convexified* entry), whose
linearization has the coefficients $[ g_i(x^*) ]_{i \in I}$ and the constant
$c(x^*)$, or $\sum_k \theta_k c(x^k)$ for a convexified entry, the
Lagrangian term $\sum_{i \in I} y_i g_i(x^*)$ being all in the coefficients.
The parameter `intPoolExtMem` chooses how this constant is kept
([`LagBFunction.h:468-486`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LagBFunction.h#L468-486)).
With 0, the default, the constant is stored, and a change of the linear costs
of $(B)$ updates it in place by the scalar product of the change with the
stored point. With 1, only the difference between the constant and the value
of $c$ at the stored point is kept, and the constant is computed again from
that point when it is needed. This is correct only for an affine $c$, for
which the difference is zero, since $\sum_k \theta_k c(x^k)$ and
$c(\sum_k \theta_k x^k)$ differ in general when $c$ is not affine.

A change of the quadratic coefficients of the `DQuadFunction` in the
`Objective` of $(B)$ is a case in point, and the parameter `intPoolQuadMem`
(since SMS++ 0.9.0) decides what happens to the convexified entries. With 0,
the default, they are deleted. With 1, each entry keeps, for each `Variable`
$x_j$ of the `DQuadFunction`, the value $s_j = \sum_k \theta_k (x^k_j)^2$,
combined in the same way as the solutions when a convexified entry is formed,
and the constant is updated exactly, by the following elementary fact.

<span id="lem-14-2"></span>**Lemma 14.2.** *Let $c(x) = \sum_j ( q_j x_j^2 +
a_j x_j ) + c_0$, and let an entry of the global pool combine the solutions
$x^k$ with weights $\theta_k \ge 0$, $\sum_k \theta_k = 1$, with constant
$\alpha = \sum_k \theta_k c(x^k)$. If $q$ changes into $q + \Delta q$, the
constant of the same combination of the same solutions becomes $\alpha +
\sum_j \Delta q_j s_j$, with $s_j = \sum_k \theta_k (x^k_j)^2$, while
$s_j = (\sum_k \theta_k x^k_j)^2$ holds only if all the $x^k_j$ with
$\theta_k > 0$ coincide.*

*Proof.* The new constant is $\sum_k \theta_k ( c(x^k) + \sum_j \Delta q_j
(x^k_j)^2 ) = \alpha + \sum_j \Delta q_j \sum_k \theta_k (x^k_j)^2$. The last
claim is the case of equality of the strict convexity of the square.
$\square$

Hence, the combined point alone does not allow the update, and this is why the
convexified entries are deleted unless $s_j$ is kept. Even with 1, an entry
that has no $s_j$ (e.g., one restored from a `LagBFunctionState`, which does
not save them) is deleted, and so is a vertical entry when a changed $q_j$
multiplies a nonzero component of its direction. Note that the `Modification`s
that `DQuadFunction` issues when `Variable`s are removed from it,
`DQuadFunctionModVarsRngd` and `DQuadFunctionModVarsSbst` (since SMS++ 0.9.0),
carry the linear and the quadratic coefficients of the removed `Variable`s,
and `LagBFunction` uses them to update the constants of the global pool in the
same way.

The constant of an entry is $\sum_h w_h c_h(x^*)$, $c_h$ being the `Objective`
of the `Block` $h$ of $(B)$ and $w_h$ the weight with which it enters the
value, hence a change of the weights ([§12.2](12-sub-block.md#sec-12-2))
changes all the constants, which follow it with both values of `intPoolExtMem`
(since SMS++ 0.9.0; before, with 0 they kept the old weights, and a
`BundleSolver` that keeps its bundle from a call to the next one, as with its
default `intRstAlg`, ended with a wrong bound). When all the $w_h$ change by
the same ratio $r$, as when the weight of $(B)$ itself changes (e.g., a
`UnitBlock` replicated under a `LagrangianDualSolver`), every stored value is
multiplied by $r$; otherwise the constant of a solution is computed again at
it, that of a convexified entry changes by $\sum_h \Delta w_h c_h$ at the
combined point, with the $s_j$ of Lemma 14.2 for a quadratic $c_h$, and a
convexified entry for which this cannot be done is deleted.

A change of the sides of $(B)$, e.g., of the deficits of a `MCFBlock`, makes
infeasible most of the solutions in the pool, which are then deleted. Yet,
for $(B)$ of minimum, $\varphi(y) \le c x' + y g(x')$ holds for every $x'$
of the new feasible region and every $y$, hence any such point gives a valid
linearization. With the parameter `intPoolSides` 1 (since SMS++ 0.9.0; 0,
the default, keeps the behaviour described above) a `Modification` that
changes only the sides of some `Constraint` of $(B)$ asks the `Solution` of
each entry for the point that the same structure gives for the new sides
(`Solution::follow_sides()`, cf. [§9.3](09-solution.md#sec-9-3)). If the
moved point is feasible it replaces the entry, whose linearization is
computed again there (the dual values held by $(B)$ being kept, as
`global_pool_to_block()` does), and the entry stays; any other entry,
also one whose moved point cannot be written in $(B)$, a fixed `Variable`
having another value, is checked as it was before the move. The entries
moved are named by a `LagBFunctionMod` of type
`AllLinearizationChanged` with `shift()` NaN, so that a bundle method keeps
the other linearizations, all valid for the new function, and those deleted
by one of type `GlobalPoolRemoved`, the two in one `GroupModification`.
`get_pool_moved()` and `get_pool_purged()` count the entries moved and those
deleted by a change of the sides. Only the `Solution` of $(B)$ itself is
asked, so that with a nested `MCFBlock` no entry follows. This is the
counterpart of `BendersBFunction`, whose global pool of dual solutions stays
feasible when the sides of its sub-`Block` change
([§14.3](14-lag-benders-bfunction.md#sec-14-3)).

An entry deleted because infeasible can be taken, before it goes, by a
handler of the event `eColumnPurged` (`release_current_purged_solution()`)
and given back later with `restore_purged_solutions()`, as
`LagrangianDualRelaxationSolver` does for the fixings of a branching
([§16.12](16-change.md#sec-16-12)). Meanwhile $(B)$ may have changed, and the
entry has followed none of its `Modification`s, so that its linearization may
no longer be valid; hence (since SMS++ 0.9.0; before, all were put back as
they were) one that has missed an addition or removal of `Variable`s or
`Constraint`s is deleted, a point is written in $(B)$, and deleted if a fixed
`Variable` has another value, its linearization being computed again there,
and a convexified one, whose constant is not that of its point, is kept as it
is only if no constant of the pool has changed since its purge and its point
can be written. Feasibility is not checked otherwise, the region being
assumed to be the one of the purge once the later fixings are undone.

The other parameters of `LagBFunction`
([`LagBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LagBFunction.h),
`set_par()`) concern the solutions of $(B)$ and the Lagrangian costs, and
the parameters of the inner `:Solver` can be given to the `LagBFunction` as
well, by name or by index (shifted past its own, `int_par_is()` and the
like). These are kept and given to the inner `:Solver` by `compute()`: all
of them to a new one (another `intInnrSlvr`, a new `BlockSolverConfig` or
`:Solver`), and
only those that have changed to the same one, while `get_*_par()` read the
value given until it is passed (since SMS++ 0.9.0; before, a new inner
`:Solver` got only those given after it, and those given by index when
there was no inner `:Solver` were lost). A name that neither the
`LagBFunction` nor `C05Function` know, given by `set_ComputeConfig()` when
there is no inner `:Solver` yet, or before the first `compute()`, which
attaches it, is kept as well; if the inner `:Solver` does
not know it, it ignores it when the `ComputeConfig` is relaxed, while
`compute()` throws when it is not, as `set_ComputeConfig()` does when there
is an inner `:Solver` (since SMS++ 0.9.0; before, it was
dropped with no message, e.g., the names that `BundleSolver` gives to each
component with `vstr_C05_SPAR_Names` and `vstr_C05_EI_SPAR_Names`). One
given by index before that first `compute()` is kept by index, and the
inner `:Solver` that the attach installs gives it its name, the `:Solver`
that $(B)$ already has being asked neither for names nor for indices
meanwhile (since SMS++ 0.9.0; before, it gave the name, which may be that
of another parameter). In the same way,
`set_inner_log()` gives a log stream
([§6.8](06-solver.md#sec-6-8)) to the inner `:Solver`, now if it is
attached, and to each new one at the
first `compute()` that uses it, so that a caller can give the log to the
`:Solver` of $(B)$ that do not exist yet, as `LagrangianDualSolver` does
with its own log (since SMS++ 0.9.0). Whoever lends its identity to the
`LagBFunction` by `set_id()` has to call `attach_inner_Solver()` before
locking $(B)$ (since SMS++ 0.9.0): the identity goes only to the
`:Solver`s already
registered, and one registered later that locks $(B)$ to load it, as
`MILPSolver` does, fails. With
`intNoSol` 1 the solutions of $(B)$ are neither stored nor used, which is
meant for a `Block` that cannot produce them. However, since then no
linearization can be updated, almost any change of $(B)$ issues a
`C05FunctionMod` that invalidates all of them (since SMS++ 0.9.0 also a change
that may shrink the feasible region of $(B)$, which before emptied the global
pool with a `NothingChanged`, leaving the linearizations in the bundle of the
`Solver` above); hence, the default is 0. With
`intChkState` 1, `put_State()` checks that the solutions in the
`LagBFunctionState` are still feasible for $(B)$, which allows a `State` to be
reused (at the cost of the check) on a $(B)$ whose constraints may have
changed in the meantime. With 0, the default, the solutions are trusted, and
it is up to the user to keep $(B)$ as it was. Also, the string parameter
`strChkCfg` names the file of the `Configuration` (typically, a tolerance)
given to `is_sol_feasible()` of $(B)$ when an entry of the global pool is
checked; the empty default means that of the `BlockConfig` of $(B)$, or else
`Block::DefaultFeasTol`. Finally, the new Lagrangian cost $c^{new}_j$ of a
`Variable` replaces the one in the `Objective` of $(B)$, $c^{old}_j$, only if

$$
| c^{new}_j - c^{old}_j | > \tau \max \{ 1 , |c^{new}_j| \} ,
$$

where $\tau$ is `dblCostTol` ($10^{-12}$ by default); thus, numerical noise in
the multipliers does not cost a `Modification` of $(B)$. Note that the
comparison is with the cost that is currently loaded, and therefore changes
below $\tau$ add up until they cross it; for this reason, $\tau$ should
usually be well below the relative accuracy asked of the inner `:Solver`.
Before this comparison, a new cost within the rounding of its own terms is
taken as 0 (since SMS++ 0.9.0): if the `Variable` appears in $n$ rows of $A$,
then $c^{new}_j = c_j + \sum_k y_k a_{kj} / w$, with $w$ the weight of the
`Objective` of $(B)$, is written as 0 when

$$
| c^{new}_j | \le (n + 1) \, \epsilon \, \Big( |c_j| + \sum_k | y_k a_{kj} |
/ |w| \Big) ,
$$

where $\epsilon$ is the machine precision, and a cost that becomes 0 in this
way replaces a nonzero loaded one even if the difference is below $\tau$. Such
a value is what is left of a cancellation, e.g., $c_j = 1$ and
$y_k a_{kj} = - 1$ computed in floating point, and it is not a cost: written
as such, a coefficient of the order of $10^{-13}$ reached the `Objective` of
$(B)$, and
the master problem of a bundle method with easy components
([§19.2](19-nondifferentiable.md#sec-19-2)) took it as a cost of the inner
`Block`.

The solutions in the global pool are those of $(B)$ as it was when they were
stored, and therefore they follow every `Variable` and every `Constraint`
added to or removed from it: each of them is passed to `Solution::adapt()`
for every `Modification` that says so (`Modification::changes_structure()`),
abstract or physical, in the order in which they were issued, and only then
checked for feasibility, while one that cannot be adapted is deleted (since
SMS++ 0.9.0 this holds for a `Modification` nested at any depth in a
`GroupModification`, e.g., the removal of a dynamic `Variable` issued in a
channel, and for the physical ones, e.g., the arcs removed from a `MCFBlock`,
whose `MCFSolution` drops their flows; before, only the removal of dynamic
`ColVariable`s issued alone was, and after one in a channel the values of the
removed `Variable`s were written on those that had taken their place). The
removal of a `Constraint`, which can only grow the feasible region and hence
asks no check, adapts the global pool all the same, since a `Solution` that
holds values of the `Constraint`s has to lose those of the removed ones.

### Reoptimization: mapping inner `Modification`s to `FunctionMod*`

The vocabulary of [§13.3](13-function-family.md#sec-13-3) is put to work by
`LagBFunction`. When $(B)$ changes (a cost of its objective, a side of one of
its constraints, a `Variable` added or removed), it issues a `Modification`,
which `LagBFunction` translates into a `C05FunctionMod` for $\varphi$. The
`shift()` of this is finite only when the `Objective` of $(B)$ moves by a
constant, i.e., when its constant term
changes: then $\varphi$ moves by a constant, and the constants of the global
pool are shifted with it. A change of the constant term of one of the $g_i$
changes the $i$-th entry of all the linearizations by the same known amount,
and it is issued as a `C05FunctionModLinRngd`, whose `shift()` is NaN since
the change of the value depends on $y_i$. Any other change of $(B)$ is issued
with `shift()` NaN, whence a `:Solver` of the outer problem keeps no bound
([Lemma 13.2](13-function-family.md#lem-13-2) (iv)), unless the
`Modification` says that the region or the objective of $(B)$ move one way
only: the `shift()` is then $+\infty$ or $-\infty$, as
`FunctionMod::shift_of()` gives it out of the bits of the `Modification`
(since SMS++ 0.9.0; the same function serves `InvestmentFunction`). A
change that can only grow $X$, say, a `Variable` that is no longer fixed
(since SMS++ 0.9.0), cannot take away the feasibility of the solutions in
the global pool, which is therefore kept whole, while the value of
$\varphi$ can only decrease (increase if $(B)$ maximizes). A change that may
shrink $X$, instead, may make some of the stored solutions infeasible: each of
them is checked, those that are no longer feasible are deleted, and the
`C05FunctionMod` lists them. Since the value of $\varphi$ at the stability
centre is no longer known either, `BundleSolver` then restarts that
component from an empty model (since SMS++ 0.9.0).

A change $\Delta c$ of the linear costs of the `Objective` of $(B)$ still has
`shift()` NaN, but it also carries the interval of
[§13.3](13-function-family.md#sec-13-3) (since SMS++ 0.9.0): at every $y$ the
value of $\varphi$ changes by an amount between the minimum and the maximum
of $w \sum_j \Delta c_j x_j$ over the box of the $x$ in $(B)$, $w$ being the
weight of the `Objective`, and the box is read by `BoxSolver::get_box()` from
the bounds of each `ColVariable` and from the `OneVarConstraint`s on it that
are not relaxed, with its extremes not made integer, since the inner
`:Solver` may solve the continuous relaxation of $(B)$ (since SMS++ 0.9.0;
before, the box of an integer $x_j$ was made integer, and the interval
missed what such a `:Solver` gives). An end is infinite if some $x_j$ whose
cost changes is
unbounded on the side that matters, and both are if the quadratic
coefficients change too; a `:Solver` of the outer problem that reads the
interval may then keep its lower bound moved by the lower end, as
`BundleSolver` and `SubGradSolver` do by default
([§19](19-nondifferentiable.md#ch-19)).

The addition and removal of Lagrangian pairs, instead, change the outer
`Variable`s, and they are issued as `C05FunctionModVarsAddd`,
`C05FunctionModVarsRngd` and `C05FunctionModVarsSbst` with `shift()` 0. They
are strongly quasi-additive by [Lemma 13.4](13-function-family.md#lem-13-4),
and therefore all the global pool survives them. This translation lets a
`BundleSolver` driving the Lagrangian dual ([Chapter
19](19-nondifferentiable.md#ch-19)) react to a change of the inner problem by
keeping the parts of its bundle that remain valid ([Lemma
13.2](13-function-family.md#lem-13-2)), instead of rebuilding the dual from
scratch.

The translation rests on two general facts. First, the hybrid only reads
the kinds of `Modification` of $(B)$ that can affect it (its
`concerned_by()`), and a `Modification` it does not recognize is judged
by what that `Modification` declares to change (`Modification::changes()`,
[Chapter 8](08-modification-janus.md#ch-8)), instead of being taken as a
change of everything. Second, the primal `Solution`s stored in the global
pool are adapted to a change of $(B)$ (`Solution::adapt()`, which returns
whether a `Solution` is unchanged, adapted or invalid); for instance, the
global pool of a `LagBFunction` survives the removal of an inner `Variable`,
issued alone or in a channel.

### The `LagrangianDualSolver`

A `LagBFunction` is rarely constructed by hand: the usual route is the
[`LagrangianDualSolver`](https://smspp.gitlab.io/smspp-project/d4/dc3/class_s_m_spp__di__unipi__it_1_1_lagrangian_dual_solver.html),
a `CDASolver` that solves the Lagrangian dual of a "generic" `Block` $(B)$
with a precise structure
([`LagrangianDualSolver.h:69-104`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h#L69-104)).
It has no `Variable`, at least one sub-`Block`, no `Objective` or one with no
`Variable` (its constant term being part of the dual value), and no dependence
on `Variable`s outside of $(B)$. If there is more than one sub-`Block`, its
`Constraint`s are all and only the linking constraints between the
sub-`Block`s; in any case, all of them are `FRowConstraint`s with a
`LinearFunction` (with no constant term) inside, while `OneVarConstraint`s are
not supported. A `ConeConstraint` among them cannot be dualized, since its
multiplier would have to lie in the dual cone $K^*$ (cf.
[§5.3](05-variable-constraint-objective.md#sec-5-3)), which the Lagrangian
dual has no means to impose; `set_Block()` refuses it with
`std::invalid_argument`, naming the cone (since SMS++ 0.9.0). The cones
inside a sub-`Block`, instead, are a matter of the `:Solver` of its
`LagBFunction`. A relaxed row has one multiplier, and therefore a ranged row
($-\infty < l < u < +\infty$) is refused with `std::invalid_argument`, by
`set_Block()` or, for a dynamic row added later, by `compute()`, and so is a
row with $l > u$; a ranged row has to be written as two one-sided ones. For
the same reason, the type of a relaxed row (equality, $\le$, $\ge$ or free)
is fixed when its multiplier is created. A change of its sides that changes
the type makes each following `compute()` throw `std::logic_error`, until the
row gets its type back
([`LagrangianDualSolver.h:365-377`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h#L365-377)).
Any other change of the relaxed rows (of their sides or coefficients, or a
row added or removed) is translated for the Lagrangian dual at the next
`compute()`, by `PrimalProximalHeur` and `LagrangianDualRelaxationSolver`
as well (since SMS++ 0.9.0; before, these two lost it whenever the proximal
term had binary `Variable`s to work on, and solved the dual of the rows as
they had been built).
Finally, no sub-`Block` of $(B)$
may make any assumption on the type of $(B)$, or refer to its data, and this
allows the following arrangement.

Given such a $(B)$, the `LagrangianDualSolver` builds a hidden
`LagrangianDualBlock` $(LB)$ with one sub-`Block` $(LB_i)$ per sub-`Block`
$(B_i)$ of $(B)$ (with `intRecursive`, see below, per `Block` at which the
decomposition stops). Each $(LB_i)$ is empty, save for an `FRealObjective`
containing a `LagBFunction` whose inner `Block` is $(B_i)$, with the linking
constraints dualized, and the inner `:Solver` chosen by the user (typically a
`BundleSolver`) is registered to $(LB)$. While the `LagrangianDualSolver`
holds the components, i.e., within `compute()`, `get_var_solution()` and
`get_dual_solution()`, the father of $(B_i)$ is its `LagBFunction` (or the
`MasterProblemBlock` of the inner `:Solver`, if this handles the component
as an "easy" one), although $(B)$ still "believes" that $(B_i)$ is its
sub-`Block`. Also, $(B)$ is made the father of the `LagBFunction`, and hence
each `Modification` of $(B_i)$ reaches both $(LB)$, translated, and $(B)$
([`LagrangianDualSolver.h:106-137`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h#L106-137)).
The rest of the time $(B_i)$ is given back to $(B)$, which any other `Solver`
attached to it then sees as it was built, and a `Modification` that $(B_i)$
issues meanwhile reaches the `LagrangianDualSolver` through $(B)$; the
`LagrangianDualSolver` keeps it aside, and hands it to the `LagBFunction` when
it takes $(B_i)$ again
([`LagrangianDualSolver.h:1443-1458`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h#L1443-1458)).
All this is undone when the `LagrangianDualSolver` is unregistered. More than
one `LagrangianDualSolver` may share the same $(B_i)$ (say, a battery that
compares several configurations of the Lagrangian Dual on one `Block`): the
`Solver` that each `LagBFunction` registers on $(B_i)$ at its first
`compute()` stay there while the other `LagrangianDualSolver` compute, and
hence each of them, when it starts computing, suspends those of the others
that are idle, i.e., unregisters them without deleting them (by
`suspend_inner_Solver()` of their `LagBFunction`s, since SMS++ 0.9.0), so
that they do not queue the `Modification` of the Lagrangian costs it
writes; a suspended
`LagrangianDualSolver` registers its own again (and they reload $(B_i)$) at
its next `compute()`, or before it is unregistered, and with only one
`LagrangianDualSolver` on the `Block` nothing of this happens (since SMS++
0.9.0). Two of them never hold $(B_i)$ at the same time, also when they
compute in different threads: one that has to hold it while the other does
waits until it is given back, or throws `std::runtime_error` if waiting
could deadlock, i.e., if its caller owns $(B)$ or the other one runs in the
same thread (since SMS++ 0.9.0; before, the second took $(B_i)$ from the
`LagBFunction` of the first, which then recorded the wrong father when it
gave it back). The `LagrangianDualSolver` keeps $(B)$ locked for the whole
`compute()`, and only unlocks the $(B_i)$ while its inner `Solver` runs, for
their `LagBFunction`s to lock them, so that another `Solver` of $(B)$ in
another thread (say, another relaxation of a node of a `BranchAndXSolver`,
which computes them in parallel) waits for the end of the call, rather than
find the $(B_i)$ under the `LagBFunction`s and with the Lagrangian costs
(since SMS++ 0.9.0; before, $(B)$ was unlocked while the inner `Solver` ran).
When it cannot lock $(B)$, since another entity of the calling thread owns
$(B)$ or one of its sub-`Block`s, it owns the $(B_i)$ one at a time, in the
pre-order of the tree, and it may wait for one of them while holding those
before it; this cannot deadlock as long as the $(B_i)$ form a tree under
$(B)$ and no other father takes them in another order, since then every sweep
of `lock()` takes them in that same order
([Lemma 17.1](17-parallel.md#lem-17-1)). It is not so when a $(B_i)$ has
several fathers, i.e., when a `MasterProblemBlock` or a `LagBFunction` also
lists it in an order of its own, for then no order need be common to all the
sweeps; the exclusion above keeps two `LagrangianDualSolver`s off the same
$(B_i)$, but not off $(B_i)$ that overlap without being equal, and the general
case is part of the open question of the `Block`s with several fathers.
A $(B_i)$ that `lock()` refuses because the calling thread read-locks it is
not written, and `compute()` throws `std::logic_error`, since readers in
other threads may be there too; one owned for writing by another entity of
the calling thread is left to it, as that entity is not running (since
SMS++ 0.9.0). `PrimalProximalHeur` owns the $(B_i)$ in the same way while
it writes its proximal term and the true costs in them and moves their
`LagBFunction`s, and the `LagrangianDualSolver` locks the $(B_i)$ again
before their `LagBFunction`s give them back their original costs (since
SMS++ 0.9.0; before, both happened with the $(B_i)$ unlocked).
A `Solver` of $(B_i)$ may in turn hold it under a `Block` of
its own, as a `BendersDecompositionSolver` in the MILP regime does with its
master (see below), which is then where the `LagrangianDualSolver` puts
$(B_i)$ back when it holds it; if that `Solver` is unregistered while $(B_i)$
is given back (suspended by another `LagrangianDualSolver`, or unregistered by
whoever changes the `BlockSolverConfig` of $(B_i)$), its `Block` goes with
it, and $(B_i)$ is held by its `LagBFunction`, where the `Solver` finds it if
it is registered again (since SMS++ 0.9.0; before, $(B_i)$ was made the son of
the deleted `Block`). If
something requires the original father-son relation to be kept, the parameter
`int_LDSlv_iBCopy` makes the `LagBFunction` wrap a copy of $(B_i)$ instead,
kept in sync by an `UpdateSolver` ([§10.6](10-r3block.md#sec-10-6)), which
requires `get_R3_Block( nullptr )` and `map_back_solution()` to work for each
$(B_i)$; the copy is given the weights of $(B_i)$ and of its sub-`Block`s at
any depth, which `get_R3_Block()` does not carry, once its abstract
`Variable`s are generated, since some sub-`Block`s may only appear then
(since SMS++ 0.9.0; before, those of the sub-`Block`s were lost). A change of $(B_i)$ then reaches the
copy only if the
`map_forward_Modification()` of $(B_i)$ maps it. Those of `UCBlock`,
`UnitBlock` and `NetworkBlock` map the physical `Modification`
([§10.4](10-r3block.md#sec-10-4), since SMS++ 0.9.0), and no `:Block` maps
the abstract ones, the copy having its own abstract representation: a change
made to the abstract representation of $(B_i)$ alone (a `Variable` fixed, a
coefficient of a `Constraint` changed directly) is not seen by the copy, and
the Lagrangian Dual is then that of the unchanged $(B_i)$ (since SMS++
0.9.0, this is said in the comments of `LagrangianDualSolver`).

The output is a dual bound and a *convexified* primal solution, i.e.,
the convex combination of inner solutions given by the multipliers of
the important linearization ([§13.2](13-function-family.md#sec-13-2)).
Its meaning is the classical result on Lagrangian duality
([Geoffrion 1974](Z-bibliography.md#ref-geoffrion1974)), which we recall in
the form in which it applies here, i.e., for a set $X$ whose convex hull is
a polytope. This covers a finite $X$, and also the set of the mixed-integer
points of a bounded polyhedron, such as the knapsacks with binary and
continuous variables of the splittable CFL: the integer variables take
finitely many values, for each of which the continuous ones range over a
polytope, and the convex hull of a finite union of polytopes is a
polytope.

Writing the convexified solution into a component changes only the values
of its `Variable`s: the dual values of its `Constraint`s, which the
`LagBFunction` does not compute, are kept as `get_dual_solution()` has
written them, and these are the duals of the component at the returned
multipliers, where it is solved again if the inner `:Solver` has not
evaluated it there last (since SMS++ 0.9.0).

<span id="thm-14-1"></span>**Theorem 14.1.** *Let $(O)$ be $\max \{ c x : G
x = d ,\; x \in X \}$ with $X \subseteq \mathbb{R}^n$ nonempty and such that
$\mathrm{conv}(X)$ is a polytope, $c$ and $G$ linear, and let $\varphi(y) =
\max \{ c x + y (d - G x) : x \in X \}$. Then $\min_y \varphi(y) = \max \{ c
x : G x = d ,\; x \in \mathrm{conv}(X) \}$ whenever the latter is feasible.
Hence the Lagrangian dual bound is the value of the convexified relaxation,
which is never weaker than $v(O)$, and, if $X$ is the set of the
mixed-integer points of a bounded polyhedron $P$, at least as strong as the
value of the continuous relaxation over $P$.*

*Proof.* Let $x^1, \ldots, x^p$ be the vertices of $\mathrm{conv}(X)$; each
of them belongs to $X$, since an extreme point of the convex hull of a set
belongs to the set. For each $y$, the linear function $c x + y (d - G x)$
attains its maximum over the polytope $\mathrm{conv}(X)$ at a vertex, and
$\{ x^1, \ldots, x^p \} \subseteq X \subseteq \mathrm{conv}(X)$; hence,
$\varphi(y) = \max_k \{ c x^k + y (d - G x^k) \}$. Thus, $\min_y
\varphi(y)$ is the linear program $\min \{ \eta : \eta \ge c x^k + y (d - G
x^k),\; k = 1, \ldots, p \}$ in the variables $(\eta, y)$. Its dual has a
variable $\lambda_k \ge 0$ per constraint, and reads $\max \{ \sum_k
\lambda_k c x^k : \sum_k \lambda_k = 1 ,\; \sum_k \lambda_k (d - G x^k) = 0
,\; \lambda \ge 0 \}$, i.e., setting $x = \sum_k \lambda_k x^k$ and since
$\mathrm{conv}( \{ x^1, \ldots, x^p \} ) = \mathrm{conv}(X)$, $\max \{ c x :
G x = d ,\; x \in \mathrm{conv}(X) \}$. If the latter is feasible, both
linear programs are feasible (the first one always is, for $\eta$ large), and
linear programming duality gives the equality. The other claims follow from
$\{ x : G x = d \} \cap X \subseteq \{ x : G x = d \} \cap \mathrm{conv}(X)$,
and from $\mathrm{conv}(X) \subseteq P$ when $X \subseteq P$, since $P$ is
convex. $\square$

We remark that for rows $G x \le d$, relaxed with multipliers $y \ge 0$ (and
hence $\varphi$ minimized over $y \ge 0$), the proof applies verbatim, the
dual constraints $\sum_k \lambda_k (d - G x^k) = 0$ becoming $\sum_k
\lambda_k (d - G x^k) \ge 0$, i.e., $G x \le d$ in the convexified
relaxation; a minimization is the maximization of the opposite objective.

In other words, the convexified solution is optimal for the convexified
relaxation, and this is the precise sense in which it is "better" than any
single inner solution, none of which needs to satisfy $G x = d$. Of course,
it is not, in general, feasible for $(O)$, and $\min_y \varphi(y)$ may be
strictly larger than $v(O)$ when $X$ is not convex.

*The running example.* CFL in the knapsack formulation ([Chapter
12](12-sub-block.md#ch-12)) is a `Block` of this shape: a master carrying only
the linking constraints $\sum_i X_{ij} = 1$ (and, if it has one, the row of
the bound on the number of open facilities), over one `BinaryKnapsackBlock`
sub-`Block` per facility. Attaching a `LagrangianDualSolver` to it dualizes
the linking constraints, leaving one Lagrangian knapsack per facility, each a
`LagBFunction` over a `BinaryKnapsackBlock` solved by a
`CoreDPBinaryKnapsackSolver`. By [Theorem
14.1](14-lag-benders-bfunction.md#thm-14-1) its bound is that of the
formulation with each knapsack replaced by its convex hull, which is at least
as strong as the strong continuous relaxation of CFL. [Recipe
R4](R4-cfl-lagrangian.md#rec-R4) develops this end to end, and shows how
`PrimalProximalHeur` turns the convexified primal solution into a feasible
one.

The parameters of the `LagrangianDualSolver` are listed in [Table
14.2](14-lag-benders-bfunction.md#tab-14-2); all the others, i.e., those that
it does not know, are passed on to the inner `:Solver`, whose class is given
by `str_LDSlv_ISName`. Its default `FakeCDASolver` is only a placeholder,
which keeps the module dependent on the core only, and therefore it has to be
replaced (typically, by `BundleSolver`). Three of the parameters change what
the inner `:Solver` sees. With `int_LDSlv_NNMult` 1 (the default) the
multiplier of each relaxed inequality row is nonnegative in the Lagrangian
dual. In fact, a row whose multiplier would be nonpositive ($g(x)
\ge l$ in a minimization, $g(x) \le u$ in a maximization) enters the dual
multiplied by $-1$, and its multiplier is changed in sign again when it is
written as the dual value of the row, where the user finds the usual sign.
The multiplier of an equality row is free, whatever the value of the parameter.
With
`intSparseLagPairs` 1 (the default) each `LagBFunction` gets only the
multipliers of the rows in which its sub-`Block` appears (0 gives it all of
them), which on a very sparse coupling saves time and memory, but requires
the inner `:Solver` to handle components with different sets of active
`Variable`s. With `intRecursive` 1 the decomposition does not stop at the
children of $(B)$, since a child with the same shape as $(B)$ is decomposed
in turn and its linking rows are relaxed too, while with 0 (the default) it is
one component, solved by its `:Solver`. If the latter is exact (e.g., a
`:MILPSolver`) the bound is that of the dual with respect to the children,
which is at least as strong as the one obtained with 1. If it is a
`LagrangianDualSolver`, instead, the two settings give the same bound (that
of the convexified relaxation with respect to the leaves), with many masters
or with one, and which of the two is faster depends on the instance. The
weights of the `Objective`s of the `Block`s relaxed between $(B)$ and a
component (e.g., the probability of a scenario, for each unit in it) are put
on the component itself while its `LagBFunction` holds it, times its own
weight, which it gets back when it is given back to its father: thus they
multiply its `Objective` and not the Lagrangian term, and the master problem
of a bundle method, where a linear component may be easy (cf.
[the easy components](19-nondifferentiable.md)), applies them as any weight
of a `Block` (since SMS++ 0.9.0; before, they were the weight of the
`LagBFunction`, and such a component could not be easy).
`PrimalProximalHeur` and `LagrangianDualRelaxationSolver`, which derive from
`LagrangianDualSolver`, work on the same components, hence with 1 their
`Variable`s (those of the proximal term, of the recoveries and of the
branching) are those of the leaves, each with the weight of the `Block`s
above it, and the constant terms of the relaxed `Block`s are in the value
of their solutions (since SMS++ 0.9.0; before, they only looked at the
children of $(B)$, and found nothing to work on when these had no
`Variable`s of their own).

Other parameters determine how the sub-`Block`s and the hidden $(LB)$ are
configured. These are a `BlockConfig` and a `BlockSolverConfig` for all the
sub-`Block`s (`str_LagBF_BCfg`, `str_LagBF_BSCfg`), one per sub-`Block` out of
the list of files `vstr_LDSl_Cfg` (positionally with `vint_LDSl_WBCfg` and
`vint_LDSl_WBSCfg`, or for the sub-`Block`s listed in `vint_LDSl_W2BCfg` and
`vint_LDSl_W2BSCfg`), and one for the whole $(LB)$ (`str_LDBlck_BCfg`,
`str_LDBlck_BSCfg`), which is applied last. The `BlockSolverConfig`s of the
sub-`Block`s are given to their `LagBFunction`s, which register the
`Solver`s at their first `compute()`, while that of $(LB)$ does not reach the
inner `Block`s (since SMS++ 0.9.0; before, a `LagBFunction` with no
`BlockSolverConfig` of its own used the first `Solver` that it registered
there). A sub-`Block` that gets no `Solver` from any of them is assumed never
to be computed. A `ComputeConfig`
for all the `LagBFunction`s, or a meta-configuration of them by the
`classname()` of the inner `Block`, comes from `str_LagBF_CCfg` (since SMS++
0.9.0), applied right after their `BlockSolverConfig`: it may set only what a
`LagBFunction` keeps for itself (`intNoSol`, `intChkState`, `intPoolExtMem`,
`intPoolQuadMem`, `intPoolSides`, `dblCostTol`, `strChkCfg`), must be
differential and without "extra" `Configuration`, and `set_par()` reads and
checks the file at once, throwing `std::invalid_argument` and keeping the
previous one if it is wrong. With `intPoolLog` (since SMS++ 0.9.0) each
`compute()` ends with one line of the log giving the entries of the global
pools that followed a change of the sides and those deleted since the
previous line, i.e., all those that a change of the inner `Block` made
invalid (a change of the sides, of the data or of the weights, a `Variable`
or a `Constraint` removed).
Finally,
`int_InnerS_WVarSCfg` and `int_InnerS_WDualSCfg` pick, in the same list, the
`Configuration` with which the multipliers and the convex multipliers are
read from the inner `:Solver` (e.g., to read only a part of them)
([`LagrangianDualSolver.h`](https://gitlab.com/smspp/lagrangiandualsolver/-/blob/develop/include/LagrangianDualSolver.h),
`set_par()`). The first one also decides the duals of the components that
the inner `:Solver` handles as easy (cf.
[the easy components](19-nondifferentiable.md#sec-19-3)): no `:Solver` of
their own computes them, and they are written by `get_var_solution()` of
the inner `:Solver` only if its `Configuration` asks for them, i.e., for a
`BundleSolver` with `intDoEasy` 7, a `SimpleConfiguration<int>` with value
1 (the file `GetInnerVarSolConfig.txt` of the tools and of the tests). With
no valid `int_InnerS_WVarSCfg`, `get_dual_solution()` throws
`std::logic_error` when the duals of an easy component are asked for, by
`nullptr` or by a `Configuration` choosing it, rather than leaving them
with the values they had (since SMS++ 0.9.0; before, they stayed NaN where
an `InvestmentFunction` had reset them, and its first evaluation failed);
the duals of the relaxed constraints alone need nothing of the components.

`get_var_solution()` writes in each sub-`Block` the convexified solution,
which is feasible for the relaxed constraints at the optimum of the
Lagrangian Dual, but whose Lagrangian cost is above the value of the
component when the dual is stopped before. The sub-`Block`s whose
`classname()` is in `vstr_LDSl_LagrSol` (since SMS++ 0.9.0) get instead an
optimal solution of their Lagrangian subproblem at the multipliers of the
bound, found by the `:Solver` of `str_LagBF_BSCfg` (solved again if its last
solve was at another point, and always for an easy component, which is taken
out of the master problem meanwhile): its Lagrangian cost is the value of
the component there, so it gives a subgradient of the bound with respect to
data that multiply the component (e.g., the number of copies of a unit of
`UCBlock`, `get_replicate_linearization()`), but it need not satisfy the
relaxed constraints. As the other parameters of the sub-`Block`s, the choice
is by class, and all the sub-`Block`s of a listed class get it. For the easy
components of those classes `get_dual_solution()` also writes the duals at
the multipliers of the bound, found by the same `:Solver`, rather than those
of the last master problem, which are left (and the log says so) if that
`:Solver` gives none.

<span id="tab-14-2"></span>**Table 14.2.** The parameters of
`LagrangianDualSolver` and their defaults.

| Parameter | Default | Meaning |
|---|---|---|
| `int_LDSlv_iBCopy` | 0 | 1 wraps an R3B copy of each $(B_i)$, kept in sync by an `UpdateSolver` |
| `int_LDSlv_NNMult` | 1 | nonnegative multipliers of the inequality rows (no effect on equalities) |
| `int_InnerS_WVarSCfg` | $-1$ | position in `vstr_LDSl_Cfg` of the `Configuration` with which the multipliers, and the duals of the easy components, are read ($-1$ none, and then no duals of an easy component) |
| `int_InnerS_WDualSCfg` | $-1$ | the same for the convex multipliers of the convexified solution |
| `intPushCostToOwner` | 1 | the Lagrangian costs are written in the `Objective` of the sub-`Block` owning each `Variable` |
| `intSparseLagPairs` | 1 | each `LagBFunction` gets only its own multipliers (0 all of them) |
| `intRecursive` | 0 | 1 decomposes the children with the shape of $(B)$ too |
| `intPoolLog` | 0 | 1 logs, at each `compute()`, the entries of the global pools moved and deleted (since SMS++ 0.9.0) |
| `str_LDSlv_ISName` | `FakeCDASolver` | class of the inner `:Solver` (the default is a placeholder) |
| `str_LDSlv_ISCfg` | `""` | `ComputeConfig` of the inner `:Solver` |
| `str_LagBF_BCfg`, `str_LagBF_BSCfg` | `""` | `BlockConfig` and `BlockSolverConfig` of all the sub-`Block`s |
| `str_LDBlck_BCfg`, `str_LDBlck_BSCfg` | `""` | `BlockConfig` and `BlockSolverConfig` of the whole $(LB)$, applied last |
| `str_LagBF_CCfg` | `""` | `ComputeConfig` of all the `LagBFunction`s, checked when set (since SMS++ 0.9.0) |
| `vstr_LDSl_Cfg` | empty | the files of the per-sub-`Block` `Configuration`s |
| `vstr_LDSl_LagrSol` | empty | the `classname()`s of the sub-`Block`s given the solution of their Lagrangian subproblem at the multipliers of the bound, rather than the convexified one (since SMS++ 0.9.0) |
| `vint_LDSl_WBCfg`, `vint_LDSl_WBSCfg` | empty | which of them each sub-`Block` gets |
| `vint_LDSl_W2BCfg`, `vint_LDSl_W2BSCfg` | empty | the sub-`Block`s the previous two refer to (empty: all, by position) |
| `vintWhichPushCost` | empty | the `LagBFunction`s for which `intPushCostToOwner` is (not) set |

## 14.3 `BendersBFunction`: the value function of a `Block` {#sec-14-3}

`BendersBFunction` represents the *value function* of its inner `Block` $(B)$
as a function of outer `Variable`s that enter the sides of the constraints of
$(B)$
([`BendersBFunction.h:68-146`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h#L68-146)).
The inner `Block` has the form

$$
(B) \quad \min \{\, c(y) : l \le E(y) \le u ,\; y \in Y \,\} ,
$$

where $Y$ is a convex set described by `RowConstraint`s and bounds,
and typically comes from an original problem
$(O)\; \min \{ d(x) + c(y) : g \le F x + E(y) \le h ,\; x \in X ,\;
y \in Y \}$, reformulated as $\min \{ d(x) + \varphi(x) : x \in X \}$
with

$$
\varphi(x) = \min \{\, c(y) : g - F x \le E(y) \le h - F x ,\;
y \in Y \,\} .
\tag{14.2}
$$

Note that the roles of $x$ and $y$ are exchanged with respect to
[§14.2](14-lag-benders-bfunction.md#sec-14-2): here, as in
[§13.2](13-function-family.md#sec-13-2), the $x$ are the outer `Variable`s,
and the $y$ those of the inner `Block`. The dependence on $x$ is given by a
matrix $A$, a vector $b$ and a vector of pairs $(C_i, S_i)$, each made of a
`RowConstraint` $C_i$ of $(B)$ and a side $S_i$ (`eLHS`, `eRHS` or `eBoth`):
the mapping $M(x) = A x + b$ gives, in its $i$-th component, the value that
the side $S_i$ of $C_i$ takes, which is how $g - F x$ and $h - F x$ are
written. The outer `Variable`s $x$ are the active `Variable`s of the
`BendersBFunction`, the $j$-th corresponding to the $j$-th column of $A$; no
pair may appear twice, and a constraint with `eBoth` may not appear again.
Evaluating $\varphi(x)$ is one solve of $(B)$ with its sides set to $M(x)$.
The dual solution of $(B)$ gives the linearization (a Benders *optimality
cut*), and when $(B)$ is infeasible at $x$ an unbounded dual direction (a
Farkas certificate) gives a *vertical* linearization (a Benders *feasibility
cut*). Both are valid by linear programming duality, which we state for the
linear case, in which $c(y) = c y$, $E(y) = E y$ and $Y$ is folded into the
rows of $E$ with sides that do not depend on $x$.

<span id="lem-14-3"></span>**Lemma 14.3.** *Let $\varphi(x) = \min \{ c y :
l(x) \le E y \le u(x) \}$, with $l(x)$ and $u(x)$ affine in $x$ (some
components possibly infinite and constant). (i) For every $(\lambda, \mu)
\ge 0$ with $(\lambda - \mu) E = c$ and $\lambda_k = 0$ ($\mu_k = 0$)
wherever $l_k = -\infty$ ($u_k = +\infty$), the affine function $L(x) =
\lambda l(x) - \mu u(x)$ satisfies $L(x) \le \varphi(x)$ for all $x$, with
equality at $\bar x$ if $(\lambda, \mu)$ is dual optimal there and
$\varphi(\bar x)$ is finite. Hence $\varphi$ is convex on its domain. (ii)
For every $(\lambda, \mu) \ge 0$ with $(\lambda - \mu) E = 0$ and the same
zeros, every $x$ at which $(B)$ is feasible satisfies $\lambda l(x) - \mu
u(x) \le 0$. If $\lambda l(\bar x) - \mu u(\bar x) > 0$, the inequality is
violated at $\bar x$ and cuts it off.*

*Proof.* (i) If $y$ is feasible at $x$, then $\lambda l(x) \le \lambda E y$
and $\mu u(x) \ge \mu E y$ (the terms with infinite sides having zero
multiplier), hence $L(x) \le (\lambda - \mu) E y = c y$. Taking the infimum
over the feasible $y$ gives $L(x) \le \varphi(x)$, which is trivially true
where $(B)$ is infeasible ($\varphi = +\infty$). At $\bar x$, if $(\lambda,
\mu)$ is dual optimal, strong duality of linear programming gives $L(\bar x) =
\varphi(\bar x)$. Convexity follows as in [Lemma
14.1](14-lag-benders-bfunction.md#lem-14-1), $\varphi$ being the supremum of
the affine $L$ over the dual feasible set, by strong duality wherever it is
finite. (ii) The same chain gives $\lambda l(x) - \mu u(x) \le (\lambda - \mu)
E y = 0$ for every feasible $y$. $\square$

Since $l$ and $u$ are affine in $x$ through $M(x) = A x + b$, the
linearization of (i) is $g x + \alpha$ with $g$ and $\alpha$ obtained
from $(\lambda, \mu)$, $A$ and $b$; the
`BendersBFunction` stores them in its pools. The rows of $E$ include the
bounds of the `ColVariable`s of $(B)$, and those implied by their type
(e.g., $[0, 1]$ for a binary one, $[-1, 1]$ for a unitary one) or by their
being fixed hold no dual value anywhere. Hence, since SMS++ 0.9.0, when
$\alpha$ is computed from the dual values each `ColVariable` with a nonzero
finite bound of this kind adds $d_j b_j$, where $d_j$ is the part of its
reduced cost that its rows and its `OneVarConstraint`s leave, i.e.,
`reduced_cost()` with `bounds` true (without the `Objective` for a
feasibility cut), and $b_j$ is the bound at which $d_j$ puts it, the lower
one if $d_j > 0$ in a minimization or $d_j < 0$ in a maximization; before,
these terms were missing, which made $\alpha$ wrong, and the cut invalid,
when a `:MILPSolver` with `intThrowReducedCostException` 0 (the default)
could not write the reduced cost of such a column in a `OneVarConstraint`.
For a nonlinear convex $(B)$ the
same holds with Lagrangian duality in place of linear duality, under a
constraint qualification
([Geoffrion 1972](Z-bibliography.md#ref-geoffrion1972)). How the dual of a
`ConeConstraint` of $(B)$ enters $\alpha$ (presumably through the constant
term of its affine map) is still to be decided. Hence, since SMS++ 0.9.0, a
cone of $(B)$ that is not relaxed makes the `BendersBFunction` throw
`std::invalid_argument`, naming the cone, whenever $\alpha$ is computed from
the dual values, i.e., for a feasibility cut and for an optimality cut whose
constant is not computed from the bound.

Since SMS++ 0.9.0, the dual solution of the last `compute()` is read from
the `:Solver` of $(B)$ only once, and $g$ is computed out of it only once,
for `get_linearization_coefficients()`, `get_linearization_constant()` and
`store_linearization()` alike. The second one also needs $g$ when $\alpha$
is computed from the bound (the default of `intLinComp`, see below), i.e.,
as the bound on $\varphi(\bar x)$ given by the `:Solver` minus $g \bar x$.
This matters when $(B)$ is large, since reading the dual values of all its
rows and the reduced costs of all its columns may cost a sizable fraction of
the solve. Both are read again after a `Solution` of the global
pool has been written in $(B)$, after a `Modification` of $(B)$, after a new
dual solution
(`compute_new_linearization()`) and after a new `compute()`. Furthermore,
when the last linearization asked for was a diagonal one, `compute()` itself
fetches the dual solution and computes the next linearization (its constant
comprised, when this comes from the bound), and the calls above then only
copy them. Hence, in a `ParallelBundleSolver`
([§17.4](17-parallel.md#sec-17-4)) this work is done by the thread that has
evaluated the component, instead of by the one that gathers the
linearizations of all of them, where it would add to the sequential part of
the method.

Since SMS++ 0.9.0, two parameters allow the "tiny" entries of $A$ (say, the
numerical noise of the computation that produced the matrix) to be taken as
zero. An entry $a_{ij}$ is set to 0 when $|a_{ij}| \le \max \{ T_a ,\, T_r
\max_k |a_{ik}| \}$, where $T_a \ge 0$ is `dblAZeroAbs` and $0 \le T_r < 1$ is
`dblAZeroRel`, i.e., when it is small in absolute terms or relative to the
largest entry (in absolute value) of its row
([`BendersBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h),
`dbl_par_type_BendersBF`). The test is made when an entry enters $A$ (by
`set_mapping()`, in the rows added or modified, or in the columns added, an
entry of the latter being compared with the largest one of its whole row) and
on all of $A$ when
either parameter is set, in which case the rows that change issue the
`BendersBFunctionMod` of `modify_rows()`. Note that an entry set to 0 stays
so if the parameter is then decreased. Both parameters are 0 by default, and
therefore $A$ is taken as it is given.

Furthermore, the computation of the linearizations is set by `intLinComp`,
coded bit-wise and 7 by default
([`BendersBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h),
`set_par()`). With bit 0, the constant of an optimality cut is computed from
the bound as $\alpha = w \beta - g \bar x$, where $\beta$ is the lower bound
given by the `:Solver` of $(B)$ (the upper one for a maximization) and $w$ is
the product of the weights of $(B)$ and of the `BendersBFunction`. This is
the cut $\varphi(x) \ge \varphi(\bar x) + g (x - \bar x)$ of (i) of [Lemma
14.3](14-lag-benders-bfunction.md#lem-14-3) with $w \beta$ in place of
$\varphi(\bar x)$, and therefore it is exact when $(B)$ is solved to
optimality. Without bit 0, $\alpha$ is computed from the dual values of all
the `RowConstraint`s of $(B)$ and of its sub-`Block`s. Bits 1 and 2 declare
that the `Solution`s of $(B)$ stored in the global pool suffice to compute
again, respectively, the coefficients and the constant of their
linearizations; without them, a change of $(B)$ that affects the coefficients
(or the constant) deletes the linearization from the global pool. The
coefficients and the constant of a linearization are computed when it is
stored in the global pool, as they are given for the current linearization
(the constant from the bound with bit 0), and kept with it (since SMS++
0.9.0): a linearization read by name is the one that was stored, whatever the
`Solution` of $(B)$ holds and whatever was computed afterwards. They are
computed again out of that `Solution` only after a change of $A$ (the
coefficients) or of $b$ or of the sides of $(B)$ (the constants), for which its
`Solution` `Configuration` has to ask for the dual values (`intGPMaxSz`).

The `:Solver` of $(B)$ is the one in position `intSolverIndex` (0 by default)
among those registered to it, which has to be a `CDASolver` for the
linearizations to come from its dual solution (since SMS++ 0.9.0 it may be
any `:Solver`, whose linearizations are then the no-good cuts below). The
`BendersBFunction` forwards several of its own parameters to it: those of
`ThinComputeInterface` (`intMaxIter`, `intMaxThread`, `intEverykIt`,
`dblMaxTime`, `dblEveryTTm`) and `dblRelAcc` as they are, `dblAbsAcc`,
`dblUpCutOff` and `dblLwCutOff` divided by the weight (cf.
[§14.1](14-lag-benders-bfunction.md#sec-14-1)), a NaN cutoff being no
cutoff, `intLPMaxSz` as `intMaxDSol`, and `dblRAccLin` and `dblAAccLin` as
`dblRAccDSol` and `dblAAccDSol`, since the linearization comes from the dual
solution; the last three do nothing on a `:Solver` that is not a
`CDASolver`. Those of the `:Solver` itself are reached by name, and by an
index past `intLastBendersBFPar` (`dblLastBendersBFPar` for the double ones).
Since SMS++ 0.9.0 all of them are kept in a differential `ComputeConfig`
that `compute()` gives to the `:Solver`, as in `LagBFunction`: they can be
given before $(B)$ has a `:Solver`, `set_ComputeConfig()` sets them after the
`BlockSolverConfig` that registers it, and the `:Solver` that
`intSolverIndex` chooses, or one that replaces the `:Solver` of $(B)$, gets
them all. One of the `:Solver` itself given while $(B)$ has no `:Solver`,
by index or by a name, is kept until there is one, as in `LagBFunction`: a
name it does not know is then ignored if the `ComputeConfig` is relaxed,
while `compute()` throws if it is not. In the same way,
`set_inner_log()` gives a log stream
([§6.8](06-solver.md#sec-6-8)) to the `:Solver` of $(B)$, now if there is
one and to each new one at the first `compute()` that uses it, as
`BendersDecompositionSolver` does with its own log (since SMS++ 0.9.0).

Every dual value of $(B)$ is NaN before its `:Solver` is asked for the dual
solution or the dual direction (since SMS++ 0.9.0), and `compute()` asks
for it right after the solve. A dual value that the `:Solver` does not write,
as a `LagrangianDualSolver` does with the `Constraint`s of a component solved
by a dynamic programming or by a MILP, makes `compute()` return `kError` if
the optimality cut reads it, i.e., if it belongs to a row of the mapping, or
to any `Constraint` when the constant is computed from the dual values (bit 0
of `intLinComp` off); with the constant from the bound, the cut is stored in
the global pool with its coefficients, as the no-good cuts are. A dual
direction with a dual value left unwritten is taken as no dual direction.

### The phase one and the global lower bound

A feasibility cut needs an unbounded dual direction, which the `:Solver` of
$(B)$ may not give; e.g., a `:Solver` of convex QPs usually does not. For this
case, `set_phase_one()` (since SMS++ 0.9.0) gives the `BendersBFunction` a
second `BendersBFunction`, its *phase one*, with the same active `Variable`s
in the same order
([`BendersBFunction.h:2230-2269`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h#L2230-2269)).
Its inner `Block` is a copy of $(B)$ (cf. `AbstractBlock::mirror()`,
[§10.4](10-r3block.md#sec-10-4)) in which the `Constraint`s that the mapping
writes into are relaxed by nonnegative slacks, and whose `Objective` minimizes
the weighted sum of the slacks. When $(B)$ is infeasible at $x$, its `:Solver`
gives no unbounded dual direction, and no `Constraint` has its left-hand side
above its right-hand side, the phase one is computed. Its optimal dual
solution, written in the `Constraint`s of $(B)$ of which those of the copy are
the copies (0 in the others), is a dual direction of $(B)$, since the
`Objective` of the copy is zero on the `Variable`s of $(B)$. The vertical
linearization is that of the phase one, scaled by the ratio of the weights of
the two inner `Block`s, and it is valid by the following statement, in which
we write $\psi$ for the value function of the phase one.

<span id="lem-14-4"></span>**Lemma 14.4.** *Let $\psi(x)$ be the least
weighted violation, with nonnegative weights, of the `Constraint`s of a copy
of $(B)$ from which some `Constraint`s may have been left out, and let $L(x) =
g x + \alpha$ satisfy $L \le \psi$ everywhere. Then $L(x) \le 0$ at every $x$
at which $(B)$ is feasible; hence, if $L(\bar x) > 0$, the cut $L(x) \le 0$
cuts off $\bar x$ and no feasible point.*

*Proof.* If $(B)$ is feasible at $x$, a feasible point of $(B)$ with all the
slacks at zero is feasible for the copy, also when some `Constraint`s have
been left out, and it has value 0; since $\psi \ge 0$, $\psi(x) = 0$, and
$L(x) \le \psi(x) = 0$. $\square$

By [Lemma 14.3](14-lag-benders-bfunction.md#lem-14-3) (i), applied to the
phase one (which is feasible for every $x$), its linearization at the current
point satisfies the hypothesis of [Lemma
14.4](14-lag-benders-bfunction.md#lem-14-4). When the `:Solver` of $(B)$
returns `kUnbounded` (as a `:Solver` of convex QPs may do for an inner `Block`
that is infeasible by less than its tolerance) and the linearization of the
phase one is positive at the current point, `compute()` returns `kInfeasible`,
the value is $+\infty$, and the linearization is the vertical one of the phase
one. The phase one is used only for an inner `Block` that minimizes, and it is
not owned by the `BendersBFunction`. Furthermore, `set_global_lower_bound()`
(since SMS++ 0.9.0) gives a value below which the `BendersBFunction` is known
not to go (e.g., 0 when the `Objective` of $(B)$ is a sum of squares), which is
not checked and is returned by `get_global_lower_bound()`; a bundle method uses
it to keep its cutting-plane master bounded.

### The no-good cuts

When the `:Solver` of $(B)$ gives no dual solution, e.g., because $(B)$ has
integer `Variable`s and is solved as the mixed-integer problem it is, or
because the `:Solver` is not a `CDASolver`, [Lemma
14.3](14-lag-benders-bfunction.md#lem-14-3) gives no linearization. If the
outer `Variable`s are binary, the value function can still be bounded below by
the values it takes, which is what the *no-good cuts* do (since SMS++ 0.9.0).
Let $J$ be the set of the active `Variable`s with a nonzero column in $A$,
the only ones $\varphi$ depends on, $\bar x$ the current point, with
$\bar x_i \in \{0, 1\}$ for $i \in J$, $S = \{ i \in J : \bar x_i = 1 \}$
and

$$
d(x) = \sum_{i \in S} x_i - \sum_{i \in J \setminus S} x_i - |S| + 1 .
\tag{14.5}
$$

<span id="lem-14-5"></span>**Lemma 14.5.** *Let $x$ range over the points
with $x_i \in \{0, 1\}$ for $i \in J$. (i) If $(B)$ is infeasible at $\bar
x$, then $d(x) \le 0$ at every $x$ at which $(B)$ is feasible. (ii) If $L \le
\varphi(x)$ for every such $x$ and $L \le \beta \le \varphi(\bar x)$, then
$\varphi(x) \ge (\beta - L)\, d(x) + L$ for every such $x$.*

*Proof.* For such an $x$, $1 - d(x)$ is the number of the $i \in J$ with
$x_i \neq \bar x_i$, since each of them contributes 1 to it, whether $i \in
S$ (through $1 - x_i$) or not (through $x_i$), and the others contribute 0.
Hence $d(\bar x) = 1$, and $d(x) \le 0$ at any other point, where the $x_i$,
$i \in J$, are not all equal to the $\bar x_i$. (i) At a point with $x_i =
\bar x_i$ for all $i \in J$, $(B)$ is the same problem as at $\bar x$, since
$M(x) = M(\bar x)$, and hence it is infeasible; therefore, $(B)$ feasible at
$x$ implies $d(x) \le 0$. (ii) At such a point $\varphi(x) = \varphi(\bar
x) \ge \beta = (\beta - L) d(x) + L$; at any other point $d(x) \le 0$ and
$\beta - L \ge 0$, hence $(\beta - L) d(x) + L \le L \le \varphi(x)$.
$\square$

The vertical linearization $d(x) \le 0$ of (i) is the no-good cut, which
forbids $\bar x$ alone, i.e., the weakest form of the combinatorial Benders
cuts of [Codato and Fischetti 2006](Z-bibliography.md#ref-codato2006); the
diagonal one of (ii) is the optimality cut of the integer L-shaped method of
[Laporte and Louveaux 1993](Z-bibliography.md#ref-laporte1993), with $L$ the
global lower bound of `set_global_lower_bound()` and $\beta$ the largest
between $L$ and the lower estimate of $\varphi(\bar x)$ given by the bound of
the `:Solver` (`get_lower_estimate()`), which is $\varphi(\bar x)$ if $(B)$
is solved to optimality. For a concave `BendersBFunction` (a maximization, or
a negative weight) the inequality is reversed, $L$ being the global upper
bound and $\beta$ the smallest between $L$ and the upper estimate. We remark
that neither cut is valid at a point where some $x_i$, $i \in J$, is not
binary, and that the cut of (ii) is not a linearization of a convex function
either, being valid on the binary points alone: hence they serve a `:Solver`
that keeps the $x$ binary, such as a `BundleSolver` with `intIntVars` 1
([Chapter 19](19-nondifferentiable.md#ch-19)), whose master problem is a
MILP over them, or the MILP master of
[§14.6](14-lag-benders-bfunction.md#sec-14-6).

When the no-good cuts are given is set by `intNoGood`, coded bit-wise and 2 by
default
([`BendersBFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BendersBFunction.h),
`set_par()`). With bit 0, the vertical linearization is always the no-good
cut, and the unbounded dual direction, the phase one and the rows with the
left-hand side above the right-hand side are not looked at; the `Variable`s in
$J$ have then to be binary, and `std::logic_error` is thrown if they are not.
With bit 1, the no-good cuts are given when the `:Solver` of $(B)$ gives no
dual information: the diagonal one when $(B)$ has been solved (`kOK` or
`kLowPrecision`) and the `:Solver` has no dual solution, and the vertical one
when no other vertical linearization is found, provided that the `Variable`s
in $J$ are binary (there is no linearization otherwise, as without the bit);
the diagonal one needs a finite $L$, and `std::logic_error` is thrown if there
is none. In both cases, `std::logic_error` is thrown if one of the `Variable`s
in $J$ is, at the current point, farther than $10^{-6}$ from 0 and from 1. A
no-good cut has no dual solution to be stored with, hence it is stored in the
global pool with its coefficients and its constant; so is a combination of
linearizations that includes one, and in the `State` they are serialized as
`BendersBFunction_Coef_X` over the dimension `BendersBFunction_NumCoef`.

### Reoptimization

Like `LagBFunction`, `BendersBFunction` has no `Variable` or `Constraint`
beyond those of $(B)$, evaluates by a generic `:Solver` registered to $(B)$,
maintains the linearization pools, and maps the changes of $(B)$ into the
`FunctionMod*` types of [§13.3](13-function-family.md#sec-13-3). This
translation has to preserve the dual solutions in its global pool, and it
distinguishes the cases accordingly (`BendersBFunction::add_Modification()`).
A change that only moves the sides of some `Constraint` of $(B)$ (including
relaxing or enforcing one) keeps all of them dual feasible, since dual
feasibility in [Lemma 14.3](14-lag-benders-bfunction.md#lem-14-3) (i) does not
involve the sides, and therefore only the constants of the linearizations are
computed again. The value moves with the feasible region when this moves one
way only, by the monotonicity of (14.2) in its feasible set. In fact, if a
change turns the feasible region $Y(x)$ of $(B)$ into $Y'(x) \supseteq Y(x)$
for every $x$, and leaves the `Objective` unchanged, then each $y$ feasible
before is still feasible, and hence the new function satisfies $\varphi' \le
\varphi$ everywhere; symmetrically, $Y'(x) \subseteq Y(x)$ gives $\varphi'
\ge \varphi$. Accordingly, `sides_changed()` issues the `C05FunctionMod` with
`shift()` $-\infty$ or $+\infty$ (exchanged if $(B)$ maximizes) when the
`Modification` declares that the region may only grow or only shrink, and NaN
otherwise
([`BendersBFunction.cpp:2006-2037`](https://gitlab.com/smspp/smspp/-/blob/develop/src/BendersBFunction.cpp#L2006-2037)).

Removing `Variable`s from $(B)$ also keeps the pool (a removed column only
drops one of the equations of dual feasibility), the value changing
unpredictably. Adding a `Constraint` keeps the pool (its multiplier being 0),
and removing one keeps the entries in which its multiplier is zero. Any other
change of the model of $(B)$ may take away the feasibility of the dual
solutions, and it is reported as the "nuclear" `FunctionMod`, save a changed
constant of an `Objective` of $(B)$, which moves $\varphi$ by a known amount
and is reported with that shift, the constants of the optimality cuts of the
pool moving by it (since SMS++ 0.9.0); the mapping is
therefore coarser than that of `LagBFunction` for changes of the
coefficients and of the `Objective` of $(B)$. The no-good cuts of the pool,
instead, are written with the values of $\varphi$, and they are deleted (with
the `BendersBFunctionMod` that says so) by any change of $(B)$ or of the
mapping that may change $\varphi$, the removal of a `Constraint` and the
addition of active `Variable`s included; the removal of an active `Variable`,
which is as if it were 0, keeps them without its coefficient.

At the same $x$, `compute( false )` solves $(B)$ again whenever something has
changed since the last solve: a parameter given to its `:Solver` (an accuracy,
a cutoff or a time, as a `BundleSolver` gives before it evaluates a point
again), a `Modification` of $(B)$, or the `:Solver` itself; it also solves it
again after a stop on a limit or an error, so that the `:Solver` can go on.
Only when nothing has changed and the last status was final (`kOK`,
`kInfeasible` or `kUnbounded`) is that status returned without asking the
`:Solver` (since SMS++ 0.9.0; before, the status of the last solve was
returned whenever $x$ had not changed, and the tighter accuracy never reached
the `:Solver`).

*The running example.* CFL in the Benders formulation
([§3.5](03-mental-model.md#sec-3-5)) is built on this. The master carries
the design `Variable`s $Y$ and a single epigraphic `Variable` $v$, and the
transportation subproblem is a hidden `MCFBlock` (the flow relaxation of
[§10.5](10-r3block.md#sec-10-5), with the facility arcs at cost 0) wrapped
in a `BendersBFunction`. At each design point $\hat Y$ at which the master
`:MILPSolver` calls `generate_dynamic_constraints()` of the CFL `Block` (in
its separation loop or in its lazy-constraint callback), the
`BendersBFunction` is evaluated (one MCF solve), and it gives either an
optimality cut, from the dual, or, in the feasibility-cuts variant, a
feasibility cut, from the Farkas ray. [Recipe R5](R5-cfl-benders.md#rec-R5)
develops this end to end.

`BendersBFunction` is also the component that produces the cuts in an
`SDDPBlock`, where the Benders cuts generated at each stage are
accumulated into a `PolyhedralFunction`
([§13.5](13-function-family.md#sec-13-5)) representing the
approximation of the recourse cost of the following stage. The enclosing
Benders master of a generic `Block` is built by the
`BendersDecompositionSolver` of [§14.6](14-lag-benders-bfunction.md#sec-14-6),
in the way in which `LagrangianDualSolver` builds the Lagrangian one.

## 14.4 Generality of the two constructions {#sec-14-4}

The inner `Block` $(B)$ of the two hybrids is not constrained to be of any
particular type, and neither is the `:Solver` that evaluates it. A
`LagBFunction` can wrap a `BinaryKnapsackBlock` solved by dynamic programming,
a `UCBlock` solved by a `:MILPSolver`, or a `Block` that is in turn decomposed
and solved by a nested `LagrangianDualSolver`; a `BendersBFunction` can wrap
an `MCFBlock` solved by a network simplex, or a far more complex subproblem
solved by whatever fits. Hence, SMS++ can (at least in principle) express
multi-level, heterogeneous, nested decompositions (Benders outside, SDDP in
the middle, Lagrange inside, dynamic programming at the leaves) by composing
these components, none of which makes any assumption on the others. We remark
that the guarantees of Lemmas
[14.1](14-lag-benders-bfunction.md#lem-14-1) and
[14.3](14-lag-benders-bfunction.md#lem-14-3) hold only as far as the inner
`:Solver` returns optimal (or $\varepsilon$-optimal) primal and dual
solutions, since only then are the linearizations exact (or
$\varepsilon$-exact) at the point where they are computed. A solution of
$(B)$ that is only feasible still gives a valid linearization of (14.1),
i.e., a minorant of $\varphi$ when $(B)$ is a maximization. However, the
value that `LagBFunction` gives as a bound comes from the upper bound
`get_ub()` of the inner `:Solver` (the lower bound `get_lb()` for a
minimization), weighted as in
[§14.1](14-lag-benders-bfunction.md#sec-14-1) and plus the constant of the
Lagrangian term, and therefore it is valid only as far as the bound of the
inner `:Solver` is (see `get_value()`, `get_lower_estimate()` and
`get_upper_estimate()` in
[`LagBFunction.h:2134-2197`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LagBFunction.h#L2134-2197)).

## 14.5 Idioms {#sec-14-5}

*A `LagrangianDualSolver` instead of a hand-built `LagBFunction`.* For
a `Block` with the shape "linking constraints over independent
sub-`Block`s", attaching a `LagrangianDualSolver` builds the
`LagBFunction`s and the hidden `LagrangianDualBlock`; constructing
`LagBFunction`s by hand is for the cases that fall outside that shape.

*The configuration of the inner `Solver`.* Both hybrids
evaluate their inner `Block` with a `:Solver` that must be registered and
configured. For a `BendersBFunction` whose inner `Block` is hidden (as
in CFL/BenForm), the inner `:Solver` is configured through the
`f_extra_Configuration` of the outer `Block`
([§11.6](11-configuration.md#sec-11-6)), and forgetting it makes the
`Block` throw.

*A bound, then a heuristic.* A dual built on `LagBFunction`s gives a bound
and a convexified primal solution ([Theorem
14.1](14-lag-benders-bfunction.md#thm-14-1)), and a master built on
`BendersBFunction`s gives a bound and the solution of the master, which is
fractional if the master is a continuous relaxation. Either has to be turned
into a feasible integer solution by a subsequent heuristic
(`PrimalProximalHeur`, rounding, branching), which the hybrids do not
provide.

*A phase one for a `:Solver` that gives no rays.* When the inner `:Solver` of
a `BendersBFunction` gives no unbounded dual direction, as a `:Solver` of
convex QPs usually does not, a phase one
([§14.3](14-lag-benders-bfunction.md#sec-14-3)) keeps the feasibility cuts
available. A subproblem that is always feasible (e.g., because the rows that
$x$ can make unsatisfiable carry a slack with a large cost) needs none.

## 14.6 `BendersDecompositionSolver` {#sec-14-6}

The `BendersDecompositionSolver` is a `CDASolver` that, attached to a suitably
structured `Block` $(B)$, builds and solves its Benders decomposition
([`BendersDecompositionSolver.h:128-344`](https://gitlab.com/smspp/bendersdecompositionsolver/-/blob/develop/include/BendersDecompositionSolver.h#L128-344)).
The `Block` is assumed to encode

$$
(O) \quad \min \Big\{\, d(x) + \sum_{k \in K} c^k(y^k) :
x \in X ,\; (x, y^k) \in Z^k ,\; k \in K \,\Big\}
\tag{14.3}
$$

(or the corresponding maximization), where $x$ are the *complicating*
`Variable`s, $d$ and $X$ are the `Objective` and the `Constraint`s of the
*master*, and each subproblem $k \in K$ has its `Variable`s $y^k$, its
`Objective` $c^k$ and its `Constraint`s, coupled to the master only through
rows of the form $l^k \le F^k x + E^k(y^k) \le u^k$, i.e., affine in $x$. A
subproblem in which no $x$ appears is allowed, its value function being then
a constant. Projecting out the $y^k$ gives

$$
(O') \quad \min \Big\{\, d(x) + \sum_{k \in K} v^k(x) : x \in X \,\Big\} ,
\qquad
v^k(x) = \min \{\, c^k(y^k) : l^k - F^k x \le E^k(y^k) \le u^k - F^k x \,\} ,
\tag{14.4}
$$

and each $v^k$ is the function (14.2) of a `BendersBFunction`, whose active
`Variable`s are the $x$. The cuts are therefore generated by the
`BendersBFunction`s through the standard interface of `C05Function`, and
none by the `BendersDecompositionSolver`; the `BendersDecompositionSolver` is
the layer that automates the decomposition.

*The reformulation.* Which sub-`Block`s are in the master and which
`Variable`s are complicating cannot be read off a `Block`, since the same
`Block` admits many Benders reformulations. The vector-of-int parameters
`vintMasterBlock` and `vintMasterVars` give the positions of the sub-`Block`s
that belong to the master (the subproblems being the others) and the positions
of the complicating `Variable`s among those of the master. Both are empty by
default, which means that the root is the master, that each sub-`Block` of it
is a subproblem, and that each `ColVariable` of the root is complicating.
These defaults are used by the test `test_bds.cpp` of
`TwoStageStochasticBlock` and by the option `-k` of `smspp_tssb_solver` (whose
`TSSBSCfg-BDS.txt`, since SMS++ 0.9.0, solves the master by the cutting-plane
method of Kelley of a `BundleSolver`, whose master problem HiGHS solves, and
the subproblems by HiGHS), both on the form that a `TwoStageStochasticBlock`
gives through `get_Benders_form()`, while the test of `AbstractBlock` sets them
(`BSPar-BDS-Keep.txt`). The `:Solver` then finds, in each subproblem, the rows
that are linear in $x$, takes the term $F^k x$ out of them (recording $F^k$),
and builds one `BendersBFunction` per subproblem, which becomes the father of
the subproblem; all this is done with $(B)$ `lock()`-ed by the `:Solver`
(since SMS++ 0.9.0), so that whoever reads the tree of `Block`s under a lock
never finds a half-changed father, and the lock is given back before the
`:Solver`s of the subproblems, which lock them in turn, are attached, while a
$(B)$ that cannot be locked makes `compute()` return `kBlockLocked` and
`set_Block()` throw. An exception in the middle of the reformulation (since
SMS++ 0.9.0) leaves $(B)$ as it was, whatever had been done being dismantled
as at the end, and `set_Block()` leaves the `:Solver` without a `Block`. The
master is assembled
differently in the two regimes, since they add different things to $(B)$. In
the MILP regime the master is a `Block` of the `:Solver`, holding the epigraph
`Variable`s and the cuts, in which $(B)$ is grafted as the only sub-`Block`,
and any `Block` can be the root. $(B)$ stays a sub-`Block` of its father, if
it has one, and the master passes it the `Modification`s of $(B)$ (not those
of the cuts), so that the `:Solver`s above $(B)$, e.g., those of a Benders
decomposition of which $(B)$ is a subproblem, hear them as before (since
SMS++ 0.9.0). In the convex regime the value functions are
carried by sub-`Block`s of the `Block` that holds the $x$, which (since SMS++
0.9.0) is always the copy of the abstract representation of $(B)$
([§10.4](10-r3block.md#sec-10-4)), the sub-`Block`s that `vintMasterBlock`
keeps in the master being copied into its root (the argument `flat` of
`AbstractBlock::mirror()`). Thus, what the master `:Solver` changes in the
copy reaches no other `Solver` of $(B)$, the solution and the dual values are
written back into $(B)$, and a change of $(B)$ out of the subproblems made in
between two calls to `compute()` is made to the copy as well
(`AbstractBlock::mirror_forward_Modification()`), one that the copy cannot
follow having the reformulation done again. In both regimes the subproblems
stay in $(B)$, inside their `BendersBFunction`s, and they are declared excluded
to the `:Solver` of the master (`Solver::set_excluded_blocks()`).

*The convex regime* (`int_BDSlv_Regime` 0, the default). The `Objective` of
the master is $d(x) + \sum_k v^k(x)$, the $v^k$ entering as `C05Function`s,
and the master is handed to a `CDASolver` of the bundle family
([Chapter 19](19-nondifferentiable.md#ch-19)), which runs the (stabilized)
cutting-plane method by asking the `BendersBFunction`s for linearizations
([van Ackooij et al. 2016](Z-bibliography.md#ref-vanackooij2016)). With
continuous $x$ this solves $(O')$; with integer $x$, it solves either its
continuous relaxation or, with a `BundleSolver` that keeps them integer
(`intIntVars` 1), the stabilized decomposition over the integer $x$. Since
SMS++ 0.9.0 this is the one path of the `:Solver`, used by all the
configurations of the tests but those of the unified cut. The cutting-plane method of [Kelley
1960](Z-bibliography.md#ref-kelley1960) is a `BundleSolver` with no
stabilization and the primal master (`intMPStbl` 3, `intMPPrimal` 1), which
evaluates all the components at each iteration (`dblMinNrEvls` $-1$), never
discards a linearization, and stops when the value at the stability center
exceeds the minimum of the model by at most `dblRelAcc` times $\max\{1,
|f|\}$ (cf. [Chapter 19](19-nondifferentiable.md#ch-19)). The trust region of
the MILP regime is then the `intMPStbl` 4 of the `BundleSolver`, the single
cut the aggregation of its components, and the cap on the rounds its
`intMaxIter`; hence, the parameters of the MILP regime alone
(`int_BDSlv_CutType` 1, `int_BDSlv_MaxRounds`, `int_BDSlv_CutNorm`,
`dblTRRadius` and `int_BDSlv_Pareto` 2) are refused in the convex regime by an
exception, instead of being silently ignored. We remark that the epigraph
`Variable`s of the MILP regime are nonnegative, which bounds the first master
when the value functions are known to be nonnegative; in the convex regime
the same bound is given by `dblSubLB` 0, and without it a component with no
linearization yet gets a fictitious lower bound
(`BundleSolver::sync_fictitious_LB()`). Also, the stopping test is (in
practice) absolute for values below 1, and it may not go below the accuracy to
which the master problem is solved: on the levels of an `HQPBlock`, whose
values are of the order of $10^{-4}$ and whose master problem is solved to
$10^{-9}$, a `dblRelAcc` below about $3 \cdot 10^{-8}$ makes the method stop
with `kLowPrecision`.

*The MILP regime* (`int_BDSlv_Regime` 1). It is still needed by the cut that
is not a linearization of a value function, i.e., the unified cut below,
which the convex regime cannot give to its master `:Solver`. The master is a MILP with one epigraph `Variable` $\eta^k$ per
subproblem (`int_BDSlv_CutType` 0, the multi-cut default) or a single one for
their sum (`int_BDSlv_CutType` 1), solved by a `:MILPSolver`, and the cuts are
added to it as dynamic `Constraint`s by the following loop ([Baena et al.
2020](Z-bibliography.md#ref-baena2020)). On continuous $x$, with a master that
is an LP or a convex QP, it is the cutting-plane method ([Kelley
1960](Z-bibliography.md#ref-kelley1960)). In it, $f(x) = d(x) + \sum_k v^k(x)$
is the objective of $(O')$, and the box $\| x - c \|_\infty \le \delta$ around
a center $c$ is the *trust region*, used only if `dblTRRadius` is positive.

<span id="alg-14-1"></span>**Algorithm 14.1** (the cut loop of the MILP
regime, with the trust region).

```text
 1  procedure BENDERS-MILP(x⁰)
 2     c ← x⁰;  δ ← dblTRRadius;  box ← (δ > 0)
 3     if box then evaluate each v^k at c, add its cut;  f_c ← f(c)
 4     repeat
 5        solve the master, with ‖x − c‖_∞ ≤ δ if box
 6        (x̂, η̂) ← its solution;  v ← its value
 7        evaluate each v^k at x̂;  add its feasibility cut if v^k(x̂) = +∞,
          and, unless (x̂, η̂) is that of the previous round, its optimality
          cut if this is violated at (x̂, η̂) by more than
          dblCutTol · max{1, |value of the cut at x̂|}
 8        serious ← box and f(x̂) < +∞
                  and (f_c = +∞ or f(x̂) ≤ f_c − 0.1 (f_c − v))
 9        if serious then
10           if the box is binding at x̂ then δ ← 2 δ
11           c ← x̂;  f_c ← f(x̂)
12        if no cut has been added then
13           if not box then return x̂
14           if the box is not binding at x̂ or not serious then box ← false
15        else if not box and f* − v ≤ dblRelAcc · max{1, |v|} then
16           return x*
17     until int_BDSlv_MaxRounds rounds, or dblMaxTime, have been used
```

This is `solve_MILP_master()` in
[`BendersDecompositionSolver.cpp`](https://gitlab.com/smspp/bendersdecompositionsolver/-/blob/develop/src/BendersDecompositionSolver.cpp).
At line 7, an infeasible subproblem gives a feasibility cut, as discussed
below. The value $v$ of a master with the box is not a lower bound, and the
lower bound is therefore $-\infty$ until the box is taken away (line 14, or
when the box leaves out all the master), while without the box it is $v$. At
the end, the upper bound is the value of the master plus how much the value
functions exceed their epigraph `Variable`s at its solution, which is
$f(\hat x)$ when the master is solved exactly; a loop stopped by a budget
reports none (the log prints the best $f(\hat x)$ over the rounds in which
every subproblem has a value). A master that returns the solution of the
previous round gets no optimality cut at line 7, and, if every subproblem is
feasible there, that round is the last one. At line 15 (since SMS++ 0.9.0),
$f^*$ is the least $f(\hat x)$ over the rounds so far in which every
subproblem has a value, and $x^*$ the $\hat x$ of that round: when the lower
bound $v$ is within `dblRelAcc` of it, the loop stops with `kOK` even if some
cut is still violated at $\hat x$, which happens when the master has an
optimal face of more than one point and returns, round after round, points of
it where the model is not exact yet, all of value $v$; the solution is then
put back to that of $x^*$ (the $x$, the other `Variable`s of $(B)$ in the
master and the epigraph `Variable`s, which take the values of the $v^k$),
where the value functions are evaluated once more, and the upper bound is
$f^*$. The loop of the unified cuts (`int_BDSlv_Unified`) stops at the same
test, but it has an $f(\hat x)$ only in the rounds where their separation
finds no cut and the value functions are evaluated. On
continuous $x$ the box keeps the cuts where the solution is while few cuts
bound the $x$ (e.g., unbounded $x$ in the first rounds), and with integer $x$
it is a heuristic phase, after which the loop is the ordinary one. A
subproblem solved by a `:Solver` that is not exact (e.g., a Lagrangian dual)
gives a value above its cut, and then the loop stops with the master value as
lower bound and the values at the incumbent as upper one, returning
`kLowPrecision` if they are farther apart than `dblRelAcc` allows. A
subproblem stopped by its own limits of time or of iterations (since SMS++
0.9.0) gives no cut in that round, which is then `kLowPrecision`, and the loop
goes on with the cuts of the others. The parameter `dblMaxTime` bounds the
whole `compute()`: the master and each subproblem are given what is left of
it, or their own limit if shorter, the loop returns `kStopTime` when it is
over, and the recovery `:Solver` described below is also given what is left.
The subproblems of a round are evaluated, and their `:Solver`s attached, in
`intMaxThread` threads (1 by default, i.e., sequentially).

*The feasibility cuts.* An infeasible subproblem proves that $\hat x$ is not
feasible for $(O)$ either, and `int_BDSlv_FeasCut` chooses how it is cut away.
With 0 the subproblems are declared never infeasible, which is the case
whenever the rows that the master can make unsatisfiable carry a slack with a
large enough cost, and which requires nothing of the `:Solver` of the
subproblems. With 1, the default, the cut is the Farkas certificate of [Lemma
14.3](14-lag-benders-bfunction.md#lem-14-3) (ii), which the `:Solver` of the
subproblem has to produce. With 2, it is the no-good cut of [Lemma
14.5](14-lag-benders-bfunction.md#lem-14-5) (i) on the complicating
`Variable`s that appear in the subproblem, which only forbids their current
assignment and needs all of them to be binary; it is the weakest form of the
combinatorial Benders cuts of [Codato and Fischetti
2006](Z-bibliography.md#ref-codato2006), which restrict it to the `Variable`s
of a minimal infeasible subsystem, and it requires nothing of the `:Solver`,
but it is much weaker. In both regimes (in the convex one since SMS++ 0.9.0)
it is the vertical linearization of the `BendersBFunction`, whose `intNoGood`
is then 3; in the convex regime the master `:Solver` has to keep the $x$
binary (e.g., a `BundleSolver` with `intIntVars` 1), since a point at which
they are not makes the `BendersBFunction` throw `std::logic_error`. With 3, in
both regimes, it is the cut of the phase one of a replica of the subproblem, as
in [Lemma 14.4](14-lag-benders-bfunction.md#lem-14-4), made by
`AbstractBlock::mirror()` and solved by the `BlockSolverConfig` in
`strPhaseOneBSC` (since SMS++ 0.9.0; that of the subproblems if empty); the
Farkas certificate is asked for only if this cut does not cut off $\hat x$ (in
the convex regime since SMS++ 0.9.0, through the argument `first` of
`BendersBFunction::set_phase_one()`). The multipliers of the phase one are
bounded by the costs of its slacks, which are therefore the normalization that
selects the cut ([Fischetti et al. 2010](Z-bibliography.md#ref-fischetti2010)),
and `int_BDSlv_PhaseOneWeights` chooses them: 1 for each slack (0, the
default), the inverse of the 2-norm of the coefficients of its row (1), which
makes the cut independent of the scaling of the rows, or a single slack for all
the rows, weighted by the row sums of the mapping (2). Also,
`int_BDSlv_CutNorm` scales a feasibility cut by the 1-norm (1), the 2-norm (2)
or the largest (3) of its coefficients, or not at all (0, the default).

We remark that the presolve of the `:Solver` of the subproblems has to be
switched off if Farkas cuts are wanted, since a presolve that detects the
infeasibility on the reduced problem returns no certificate for the
original one; the `BlockSolverConfig` `BDSSCfg.txt` of the CFL tests does
so. A missing certificate is reported by an exception, instead of letting
the loop converge to a wrong optimum. The optimality cuts, instead, come
from any optimal dual solution, basic or not.

*Stronger cuts.* A subproblem is often dual degenerate, and then each of its
optimal dual solutions gives a valid cut, some of which dominate the others on
the feasible set of the master. A cut that no other dominates is
*Pareto-optimal* ([Magnanti and Wong
1981](Z-bibliography.md#ref-magnanti1981)), and `int_BDSlv_Pareto` 1 adds one
per round in the one-step form of [Papadakos
2008](Z-bibliography.md#ref-papadakos2008), i.e., by evaluating the value
function at a *core point* $x^\circ$. The core point starts where the $x$ are
when the loop starts, and after each round that adds cuts it moves towards the
incumbent, $x^\circ \leftarrow x^\circ + \beta (\hat x - x^\circ)$, with
$\beta$ = `dbl_BDSlv_CoreMove` (0.5 by default). In the convex regime (since
SMS++ 0.9.0) the cut at the core point is that of a replica of the subproblem
whose active `Variable`s hold $x^\circ$, which the value function gives to
the master `:Solver` as one more linearization after that of the `:Solver` of
the subproblem (`BendersBFunction::set_pareto()`); the configuration of the
master has then to ask for two linearizations per component and iteration
(`intBPar3` 2 of a `BundleSolver`, as in `BDSMCfg-Pareto.txt` of the tests of
`AbstractBlock`). The two questions that the classical decomposition poses to a
subproblem (is it feasible, and what is its value function) can also be
answered together, by one cut-generating problem whose cut is a feasibility cut
or an optimality cut according to the solution ([Fischetti et al.
2010](Z-bibliography.md#ref-fischetti2010)). With `int_BDSlv_Unified` 1 this
problem is the phase one with the epigraph row $c^k(y^k) \le \eta^k$ added,
whose slack costs `dbl_BDSlv_EpiWeight` (1 by default). Since the multipliers
are bounded by the costs, the ratio of this weight to those of the coupling
rows decides how strong the cut is, and on a model whose `Objective` and
coupling rows are measured in different units it has to be set accordingly.
With `int_BDSlv_Unified` 2, the *deepest* cut, the normalization bounds the
coefficients of the cut instead of the multipliers, and the cut is the one
whose $\ell_1$ distance from $(\hat x, \hat \eta)$ is largest, with no weight
to tune. Both require the MILP regime and the multi-cut aggregation. With
either of them, `int_BDSlv_Pareto` 2 (which is rejected otherwise) separates
the unified cut once per round at the incumbent moved towards the core point by
the step `dbl_BDSlv_ParetoMu` (0.1 by default), which gives a nondominated cut
with one problem per subproblem ([Sherali and Lunday
2013](Z-bibliography.md#ref-sherali2013)).

*Giving the `Block` back.* The reformulation is a change of $(B)$, since the
$x$ are taken out of the `Constraint`s of the subproblems and, in the MILP
regime, $(B)$ is grafted into the master; while it lasts, another `Solver`
attached to $(B)$ sees a different problem. With `int_BDSlv_Restore` 1, the
reformulation is made at the beginning of each `compute()` and undone at its
end, the solution being written in the `Variable`s of $(B)$ before. This is
needed when the `BendersDecompositionSolver` is registered beside other
`Solver`s, as in a cross-check, and it costs the reformulation at each
`compute()` and the cuts, which are not kept. With 0, the default, the
reformulation stays until the `:Solver` is unregistered, and then (since
SMS++ 0.9.0) $(B)$ goes back to the father it had when it was grafted only if
it is still in the master: whoever has taken it meanwhile, as a
`LagrangianDualSolver` does with its components in between two calls to
`compute()`, keeps it. Also since SMS++ 0.9.0, a subproblem that changes in
between two calls to `compute()` makes the next one do it again, in the MILP
regime and in the convex one with a phase one, since the cuts of the master
and the replicas of the phase one were built on the subproblem as it was (in
the convex regime without a phase one, the master `Solver` is told of the
change by the value function, and keeps its bundle). Two
`BendersDecompositionSolver`s that keep their reformulation
cannot share $(B)$, the second one reformulating what the first one has
already changed: an `HQPSolver` with one of them as its inner `Solver` wants
`intOneInner` 1 and all its levels on the same `BlockSolverConfig` (no
`vintLevelBSCfg`), so that a single one solves all the levels.

*Nested Benders' decomposition.* A subproblem may be in the form of a
Benders' decomposition in turn, and be solved by another
`BendersDecompositionSolver`: this is the form that a
`MultiStageStochasticBlock` gives through `get_Benders_form()` (since SMS++
0.9.0), in which the root holds the first stage, each of its sub-`Block`s a
continuous copy of it and the second stage of an inner
`TwoStageStochasticBlock`, and so on down the tree, the leaves being
coupled to the copies of all the stages above them. The cut of such a
subproblem is read off the dual solution of the master of the inner
`:Solver`: with all its cuts, the master is a lower approximation of the
value of the subproblem that is exact at its optimum, hence its duals of the
rows that couple the subproblem to the master above give a linearization of
that value, as for a linear program, provided that the master is
continuous. Since SMS++ 0.9.0 both regimes give this dual solution: the MILP
one its duals of the rows of $(B)$ divided by the weight of the `Objective` of
$(B)$ in the master, as the bounds are, and the convex one the duals that the
`:Solver` of the master problem of the `BundleSolver` writes in the rows of
the copy of $(B)$, which are written back into $(B)$. That `:Solver` writes
them only when the master problem hosts the copy, i.e., with the primal
master (`intMPPrimal` 1) and continuous `Variable`s, as in `BSCfg-Kelley.txt`;
with the dual master the rows of the copy keep the duals they had, since
`BundleSolver::get_dual_solution()` writes the dual solution of the value
functions and not that of the rows of its `Block`, and the cut read off them
is not valid. In both regimes there is no dual solution while the lower
bound of the inner `:Solver` is not finite (since SMS++ 0.9.0), as that of
a `BundleSolver` with no lower bound on the value functions (`dblSubLB`) may
be, since the constant of the cut is that bound; a `BendersBFunction` whose
constant is computed from a bound that is not finite throws. A subproblem
that is infeasible at the point of the master above, as one coupled by an
equality to the stages above may be, has the phase one of its replica solved
by the inner `:Solver` too, and the `Objective` of the replica keeps the
`Variable`s of that of the root of the subproblem with a zero cost (since
SMS++ 0.9.0), as the master of a `BundleSolver` wants its linear part to
list all the `Variable`s the value functions are active in. The inner `:Solver`
keeps its reformulation (`int_BDSlv_Restore` 0), or the master would be gone
when the dual solution is asked for, its copy following the sides of the
coupling rows that the value function above changes at each evaluation, and
the subproblems of the deepest level are solved as linear programs. The
configurations `BSPar-NBDS.txt` (two levels) and `BSPar-NBDS-4.txt` (one per
level of four stages) of the suite `tests/TwoStageStochasticBlock` are
examples, used by `batch-planning` of the suite
`tests/MultiStageStochasticBlock`.

*The coupling of the Benders forms.* In the forms of `TwoStageStochasticBlock`
and `MultiStageStochasticBlock` the copy $u$ of a here-and-now `Variable` in a
subproblem is coupled to its master $z$ by $u - z = 0$
(`TwoStageStochasticBlock::add_Benders_link()`), which makes the form the
problem whatever the recourse (since SMS++ 0.9.0; before, the coupling was
always $u - z \le 0$). Bit 1 (value 2) of the `SimpleConfiguration<int>`
`f_static_constraints_Configuration` of the `BlockConfig` of the stochastic
`Block` (of the root, for `MultiStageStochasticBlock`) declares the recourse
*monotone*, and then the coupling is $u - z \le 0$, so that the value of a
subproblem is the least value of its leaf over all the $u \le z$: raising $z$
never increases the value of the stages below, i.e., a capacity that is not
used costs nothing, as for the design of a network or of a facility, and the
two couplings give the same problem. Where the hypothesis does not hold (e.g.,
a commitment whose imbalance is paid both ways, or a leaf whose rows bound $u$
from below), the inequality relaxes the non-anticipativity of that `Variable`,
and the value of the form is a lower bound on that of the stochastic `Block`,
not the value itself; on a three-stage energy-community instance, where the
declarations are of this kind, $u - z \le 0$ gives 3617419 against the 3637574
of the problem, which $u - z = 0$ gives. The declaration is not checked. Bit 0
of the same value still chooses the form of the non-anticipativity
constraints ([§D.2](D-concept-block-map.md#sec-D-2)), so that 3 asks for the
sequential form and the monotone coupling. With $u - z = 0$ the nested forms
of `batch-planning` of the suite `MultiStageStochasticBlock`, solved in the
convex regime with a `BundleSolver` master at each level, stop far below the
optimum (3.56 against 14.09), while with $u - z \le 0$ they reach it in 27
iterations; the battery therefore declares the recourse monotone
(`InnerBCfg-le.txt` of the suite `TwoStageStochasticBlock`).

<span id="tab-14-1"></span>**Table 14.1.** The parameters of
`BendersDecompositionSolver` and their defaults.

| Parameter | Default | Meaning |
|---|---|---|
| `int_BDSlv_Regime` | 0 | 0 convex master, 1 MILP master |
| `int_BDSlv_CutType` | 0 | 0 multi-cut, 1 single-cut (MILP regime; refused by the convex one) |
| `int_BDSlv_FeasCut` | 1 | 0 always feasible, 1 Farkas, 2 combinatorial (in the convex regime since SMS++ 0.9.0), 3 phase one |
| `int_BDSlv_MaxRounds` | $+\infty$ | rounds of the cut loop of the MILP regime (refused by the convex one) |
| `int_BDSlv_Pareto` | 0 | 0 none, 1 core point, 2 perturbed incumbent (MILP regime) |
| `int_BDSlv_CutNorm` | 0 | scaling of the feasibility cuts (MILP regime) |
| `int_BDSlv_PhaseOneWeights` | 0 | 0 unit, 1 row norms, 2 row sums, one slack |
| `int_BDSlv_Unified` | 0 | 0 separate cuts, 1 unified, 2 deepest |
| `int_BDSlv_Restore` | 0 | 1 gives $(B)$ back after each `compute()` |
| `int_BDSlv_iBCopy` | 0 | reserved: any other value throws |
| `intMaxThread` | 1 | threads for the subproblems of a round (0 one per core), for the attachment of their `:Solver`s and for the recovery |
| `dblTRRadius` | 0 | initial radius of the trust region of the MILP regime, 0 for none |
| `dblCutTol` | $10^{-9}$ | relative violation for a cut to be added |
| `dblSubLB` | $-\infty$ | global lower bound of each $v^k$, needed by the cut of the integer L-shaped method (since SMS++ 0.9.0) |
| `dbl_BDSlv_CoreMove` | 0.5 | step of the core point towards the incumbent |
| `dbl_BDSlv_ParetoMu` | 0.1 | step of the perturbed incumbent |
| `dbl_BDSlv_EpiWeight` | 1 | cost of the slack of the epigraph row |
| `vintMasterBlock`, `vintMasterVars` | empty | the master and the complicating `Variable`s |
| `str_BDSlv_MSName` | empty | reserved: read by nothing |
| `str_Mstr_BSCfg` | empty | `BlockSolverConfig` of the master, whose first `:Solver`, a `CDASolver`, is the master `:Solver`; required (empty throws at the first `compute()`) |
| `str_Bsub_BSCfg` | empty | `BlockSolverConfig` of the subproblems |
| `strPhaseOneBSC` | empty | `BlockSolverConfig` of the replicas of the phase one |
| `strRecoveryBSC` | empty | `BlockSolverConfig` of the recovery of a solution |

The parameter `dblSubLB` is passed to each `BendersBFunction` by
`set_global_lower_bound()`, and `strRecoveryBSC`, if not empty, makes the
`:Solver` solve each subproblem once more at the end of `compute()`, at the
design of the master, with the `Solver` that the file attaches (e.g., a
`:MILPSolver`): the upper bound then becomes the value of a feasible solution,
also when the subproblems have been solved by a `:Solver` whose values are
only bounds. Two limitations are stated in the header: the coupling of each
subproblem with $x$ must be affine, and the subproblems must be convex
(typically LPs), unless the $x$ are binary. In that case (since SMS++ 0.9.0),
in both regimes, a subproblem whose `:Solver` gives no dual solution, e.g., a
mixed-integer one solved by a `:MILPSolver`, gives the cuts of [Lemma
14.5](14-lag-benders-bfunction.md#lem-14-5), the optimality one needing
`dblSubLB` finite, and in the convex regime the master `:Solver` has to keep
the $x$ binary. Finally, the
arrangement of [Recipe R5](R5-cfl-benders.md#rec-R5), in which the cuts are
emitted on the request of the master `:MILPSolver` (by its separation loop or
by its lazy-constraint callback) through `generate_dynamic_constraints()`,
remains available; it may be the more natural one when the cuts are to be seen
by the branch-and-cut of the master while it proceeds. The test `CFL_BDS_test`
compares the two on the same instance, in both regimes and with and without
the Pareto-optimal cuts, with the `BlockSolverConfig`s `BSPar-BDS.txt`,
`BSPar-BDS-MILP.txt` and `BSPar-BDS-Pareto.txt`. For the two runs of the MILP
regime it prints the number of rounds (`get_elapsed_iterations()`, which in
the convex regime counts the iterations of the master `:Solver` instead) and
that of the cuts added to the master (`get_num_cuts()`).

## 14.7 Notes and references {#sec-14-7}

Lagrangian relaxation for integer programming, and the equality of the
Lagrangian dual with the convexified relaxation of [Theorem
14.1](14-lag-benders-bfunction.md#thm-14-1), are due to [Geoffrion
1974](Z-bibliography.md#ref-geoffrion1974), and the use of Lagrangian methods
in integer optimization is surveyed in [Frangioni
2005](Z-bibliography.md#ref-frangioni2005). The decomposition of
[§14.3](14-lag-benders-bfunction.md#sec-14-3) and
[§14.6](14-lag-benders-bfunction.md#sec-14-6) is that of [Benders
1962](Z-bibliography.md#ref-benders1962), and the master of the MILP regime
without stabilization is the cutting-plane method of [Kelley
1960](Z-bibliography.md#ref-kelley1960). The stabilized (and possibly inexact)
decomposition with a bundle-type master of the convex regime follows [van
Ackooij et al. 2016](Z-bibliography.md#ref-vanackooij2016), and the stabilized
combinatorial master of the MILP regime follows [Baena et al.
2020](Z-bibliography.md#ref-baena2020); the bundle methods themselves are
those of [Frangioni 2020](Z-bibliography.md#ref-frangioni2020) ([Chapter
19](19-nondifferentiable.md#ch-19)). The Pareto-optimal cuts are those of
[Magnanti and Wong 1981](Z-bibliography.md#ref-magnanti1981), in the one-step
form of [Papadakos 2008](Z-bibliography.md#ref-papadakos2008), and the
nondominated cut obtained at a perturbed point is that of [Sherali and Lunday
2013](Z-bibliography.md#ref-sherali2013). The combinatorial cuts are those of
[Codato and Fischetti 2006](Z-bibliography.md#ref-codato2006), the optimality
cut of a subproblem without dual solutions is that of the integer L-shaped
method of [Laporte and Louveaux 1993](Z-bibliography.md#ref-laporte1993),
while the role
of the normalization in the selection of a feasibility cut, and the separation
of feasibility and optimality cuts by one problem, are discussed in [Fischetti
et al. 2010](Z-bibliography.md#ref-fischetti2010).
