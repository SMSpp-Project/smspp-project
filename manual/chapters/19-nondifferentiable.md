# 19. Nondifferentiable optimization solvers {#ch-19}

[Source: [`SMS++/include/MasterProblemBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/MasterProblemBlock.h);
[`BundleSolver/include/BundleSolver.h`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolver.h),
[`ParallelBundleSolver.h`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/ParallelBundleSolver.h),
[`BundleSolverML.h`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolverML.h);
[`SubGradSolver/include/SubGradSolver.h`](https://gitlab.com/smspp/subgradsolver/-/blob/develop/include/SubGradSolver.h),
[`Stepsize.h`](https://gitlab.com/smspp/subgradsolver/-/blob/develop/include/Stepsize.h),
[`Deflection.h`](https://gitlab.com/smspp/subgradsolver/-/blob/develop/include/Deflection.h);
[`FrankWolfeSolver/include/FrankWolfeSolver.h`](https://gitlab.com/smspp/frankwolfesolver/-/blob/develop/include/FrankWolfeSolver.h),
[`IntegralityBarrierSolver.h`](https://gitlab.com/smspp/frankwolfesolver/-/blob/develop/include/IntegralityBarrierSolver.h),
[`IntegralityBarrierFunction.h`](https://gitlab.com/smspp/frankwolfesolver/-/blob/develop/include/IntegralityBarrierFunction.h);
`BDMinQuadSolver/include/BDMinQuadSolver.h`; the configurations of
[`tests`](https://gitlab.com/smspp/tests/-/tree/develop) named in
[§19.8](19-nondifferentiable.md#sec-19-8)]

We are concerned in this chapter with the `:CDASolver`s that minimize a
convex nondifferentiable function given as a sum of `C05Function`s
([§13.2](13-function-family.md#sec-13-2)), i.e., with the solvers that
the `LagrangianDualSolver` and the `BendersDecompositionSolver` of
[Chapter 14](14-lag-benders-bfunction.md#ch-14) run on the functions
built by `LagBFunction` and `BendersBFunction`, and with the
Frank-Wolfe method, which works on a similar structure from the primal
side. We first state the problem and the place of these solvers in a
decomposition ([§19.1](19-nondifferentiable.md#sec-19-1)). Then we
describe the master problem of the stabilized methods, which is a
`Block` of the core library ([§19.2](19-nondifferentiable.md#sec-19-2)),
the generalized bundle method of `BundleSolver` with its integer
variant ([§19.3](19-nondifferentiable.md#sec-19-3)), its parallel and
learned variants ([§19.4](19-nondifferentiable.md#sec-19-4)) and the
specialized solver of its master problem
([§19.5](19-nondifferentiable.md#sec-19-5)). Subgradient methods are
the subject of [§19.6](19-nondifferentiable.md#sec-19-6), and
`FrankWolfeSolver`, together with the heuristic built on it, that of
[§19.7](19-nondifferentiable.md#sec-19-7). In
[§19.8](19-nondifferentiable.md#sec-19-8) we collect the
configurations of the tests that use each solver, and
[§19.9](19-nondifferentiable.md#sec-19-9) gives the references. We
state the convergence results without proof, referring to the papers;
only the short facts on which the description relies are proved here.

## 19.1 The problem and the place of the solvers {#sec-19-1}

`BundleSolver` and `SubGradSolver` solve

$$
\min \Big\{\, f(x) = f_0(x) + \sum_{k \in K} f_k(x) \;:\; x \in X
\,\Big\} \tag{19.1}
$$

where each *component* $f_k$ is a convex `C05Function`, accessed as a "black
box" that, given $x$, returns $f_k(x)$ (possibly only within an accuracy) and a
linearization, i.e., a pair $(g, \alpha)$ with $f_k(y) \ge g y + \alpha$ for
all $y$. The *0-th component* $f_0$ is instead a `LinearFunction` or a
separable quadratic `DQuadFunction` (in `BundleSolver`, a quadratic $f_0$ has
to be convex, and it requires the primal MP with the proximal, the trust region
or no stabilization, [§19.2](19-nondifferentiable.md#sec-19-2)). If the
components are all concave, (19.1) is instead a maximization, which both
solvers turn internally into the minimization of the opposite; a quadratic
$f_0$ is then concave, with coefficients $q_j \le 0$, and the MP gets the
convex quadratic part of $-f_0$ (since SMS++ 0.9.0). Either the
`Block` has no sub-`Block` and an `FRealObjective` with a `C05Function` inside,
or its `Objective` holds the 0-th component (possibly empty) and each component
is in a sub-`Block` with no `Variable` or `Constraint`, whose `FRealObjective`
contains it; in both cases the $x$ are the `ColVariable`s of the `Block`. For
`SubGradSolver`, $X$ is a box given by `OneVarConstraint`s, possibly unbounded
on either side. For `BundleSolver`, $X$ is a box $[L, U]$ given by the sign of
the `ColVariable`s (each either free or nonnegative) and by `OneVarConstraint`s
with any bounds $L_j \le U_j$; the `ColVariable`s are treated as continuous
even when integer, unless `intIntVars` says otherwise
([§19.3](19-nondifferentiable.md#sec-19-3)). With the primal MP it may be cut
by any `Constraint` that the `:Solver` of the MP can read, also on other
`Variable`s of the `Block`: the `Block` is then registered (not copied) as a
sub-`Block` of the MP, whose `:Solver` is told to ignore its `Objective` and
its sub-`Block`s, and the `Modification`s of these `Constraint`s reach that
`:Solver` directly. With the dual MP, only by `FRowConstraint`s with a
`LinearFunction` of the $x$ inside, which it has as multipliers; these are all
read again, and given anew to the MP, at any `Modification` of them (a side or
a coefficient changed, a row added, removed, relaxed or enforced). In both
cases the values at the stability center and at the trial point are then
computed again, since the indicator function of $X$ may have changed there,
while the bundle is kept, the constraints belonging to no component; the level
stabilization starts again, since a larger $X$ may have a minimum below its
bound. The components of `BundleSolver` need not have the same active
`Variable`s: the $x$ are the union of those of all the components (and of the
0-th one), and the rows of each component are put in the MP through the map
from its own indices to those of the union. When all of them have the same
active `Variable`s in the same order, and the changes of these come as one
`GroupModification` of identical `Modification`s, one per component (plus one
for the `Objective` of the `Block`, if this is not empty), the cheaper path in
which every component sees the whole $x$ is kept; a change of the active
`Variable`s of a single component switches to the general one, and a quadratic
0-th component, which need not have all of $x$, works with both
([`BundleSolver.h:6049-6109`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolver.h#L6049-6109)).
`SubGradSolver` has no such restriction either.

This is the shape of the `LagrangianDualBlock` built by a
`LagrangianDualSolver` ([§14.2](14-lag-benders-bfunction.md#sec-14-2)),
whose components are the `LagBFunction`s of the sub-`Block`s and whose
$x$ are the multipliers of the relaxed constraints. It is also the
shape of the master of the convex regime of `BendersDecompositionSolver`
([§14.6](14-lag-benders-bfunction.md#sec-14-6)), whose components are
`BendersBFunction`s. In both cases the solver is the inner `:Solver` of
the decomposition, named by a parameter of its `ComputeConfig` (e.g.,
`str_LDSlv_ISName`), and its parameters are written in the same
`ComputeConfig` as those of the decomposition
([§19.8](19-nondifferentiable.md#sec-19-8)). It returns a point
$\bar x$, the value $f(\bar x)$, a lower bound when one can be
certified, and a convex combination of linearizations of each component,
which the component keeps as its *important* linearization
([§13.2](13-function-family.md#sec-13-2)); for a `LagBFunction` this is
the convexified primal solution, whose meaning is given by
[Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1).
The weights are the multipliers of the MP divided by the mass $\lambda$
of the rows of each component. When the lower bounds of the MP (the
global one, which is also the cutoff of a caller, e.g., the incumbent of a
branch-and-bound, and those of the components) take part of the mass, the
combination is a convex one only if the bounds of the components take
none, and its residual (in the Lagrangian case, that of the relaxed
constraints) is bounded only by $\frac{t}{2} \| w \|^2 \le \Delta^* /
\lambda^2$, which is large exactly when the cutoff is nearly tight. Since
SMS++ 0.9.0, when the share of the mass of the bounds exceeds
`dblRecMPThr`, `BundleSolver` solves the MP once more without them before
returning, and the combination is read from that solve: it is then the one
that minimizes $D^*_t(w) + \sigma$ over the convex hull of the bundle, and
its merit lies between $\Delta^*$ and $\Delta^* / \lambda^2$. Nothing else
of the run changes.

`FrankWolfeSolver` solves a different problem, i.e., the minimization
of a differentiable function over a product of convex hulls
([§19.7](19-nondifferentiable.md#sec-19-7)). It needs no decomposition
`:Solver` around it, since it attaches directly to a `Block` whose
sub-`Block`s hold all the `Variable`s.

## 19.2 The master problem: `MasterProblemBlock` {#sec-19-2}

A stabilized method keeps, for each component $k$ of (19.1), a set $B^k$ of
linearizations (the *bundle*) and the cutting-plane model $\check f_k(x) = \max
\{ g_i x + \alpha_i : i \in B^k \} \le f_k(x)$. Its *master problem* (MP)
chooses the next trial point by minimizing the model plus a stabilizing term
around the current *stability center* $\bar x$. In SMS++ the MP is the `Block`
[`MasterProblemBlock`](https://smspp.gitlab.io/smspp-project/d0/d34/class_s_m_spp__di__unipi__it_1_1_master_problem_block.html)
of the core library, which any `:Solver` registered to it can solve (typically
a `:MILPSolver` able to handle convex quadratic programs). Its proximal
*primal* form reads

$$
\min \Big\{\, b d + \sum_{k} v^k + \frac{1}{2t} \| d \|_2^2 \;:\;
v^k \ge g^k_i d + \alpha^k_i \;\; i \in B^k ,\;
v^k \ge LB^k \,\Big\}
\tag{19.2}
$$

where $d = x - \bar x$ is the step, $b$ the gradient of a linear 0-th
component, $v^k$ the epigraphic variable of component $k$, $\alpha^k_i$ the
value at $\bar x$ of its $i$-th linearization and $LB^k$ a lower bound on it.
Its *dual* form is the Lagrangian dual of (19.2), whose main variables are the
convex multipliers $\theta^k_i$ of the linearizations
([`MasterProblemBlock.h:10-75`](https://gitlab.com/smspp/smspp/-/blob/develop/include/MasterProblemBlock.h#L10-75)).

The names of the two forms are those of the MP as an optimization problem in
its own right, and they are the reverse of those of the decomposition
literature. In fact, when $f$ is the Lagrangian function of $\max \{ c u : A u
= b ,\; u \in U \}$ ([§13.2](13-function-family.md#sec-13-2)), the primal MP
(19.2) is the "dual" master $(\Delta)$, a problem in the multipliers $x$, while
the dual MP is the "primal" master $(\Pi)$ of Dantzig-Wolfe decomposition
([Dantzig and Wolfe 1960](Z-bibliography.md#ref-dantzig1960)), a problem in the
convex multipliers $\theta$ of the solutions $u_i$ that the oracle has
produced. With $\bar u = \sum_i \theta_i u_i$, the dual MP reads $\max \{ c
\bar u + \bar x z - D^*_t(-z) : z = b - A \bar u ,\; \sum_i \theta_i = 1 ,\;
\theta \ge 0 \}$, where $D^*_t$ is the conjugate of the stabilizing term, i.e.,
$\frac{t}{2} \| \cdot \|_2^2$ for the proximal one, $t \| \cdot \|_1$ for the
trust region and, without stabilization, the indicator of $\{ 0 \}$ (apart from
the box of the variables). The latter forces $z = 0$, and with `kNone` the dual
MP is therefore the restricted Dantzig-Wolfe master $\max \{ c \bar u : A \bar
u = b \}$, and $\theta$ gives the convexified solution $\bar u$.

Each *hard* component, i.e., one known only through its oracle, is a
`PolyhedralFunctionBlock` sub-`Block` holding $B^k$ in the form of the
MP. An *easy* component has instead a compact convex description (in
`BundleSolver`, it is a `LagBFunction` whose inner `Block` is a linear
program in continuous variables). Its inner `Block` is put in the
dual MP in place of an inner approximation, as in
[Frangioni and Gorgone 2014](Z-bibliography.md#ref-frangioni2014); such
a component is never evaluated, and its inner `Block` needs no
`:Solver`. The `MasterProblemBlock` also holds the variables and the
constraints that couple the components, and the `Objective` with the
stabilizing term. The latter is chosen by one of the values of the enumerator
`MasterProblemBlock::stabilization_type`, as follows.

- `kProximal` gives the term $\frac{1}{2t} \| d \|_2^2$ of (19.2).
- `kLevel` gives the constraint that the model be at most a *level*
  $f_{lev}$, the objective being the squared distance from $\bar x$, i.e.,
  $\frac12 \| d \|_2^2$ (the proximal term with $t = 1$)
  ([Lemaréchal et al. 1995](Z-bibliography.md#ref-lemarechal1995)).
- `kDoublyStabilized` gives both of them
  ([de Oliveira and Solodov 2016](Z-bibliography.md#ref-deoliveira2016)),
  and it is the default of the class.
- `kNone` gives no stabilization, i.e., the cutting-plane method of
  [Kelley 1960](Z-bibliography.md#ref-kelley1960) over the box of the
  variables, which is unbounded as long as the cuts do not bound the
  model there.
- `kTrustRegion` gives the box $\| d \|_\infty \le t$, intersected with the
  box of the variables, with a linear objective, which $t = +\infty$ removes
  (hence `kNone` is
  `kTrustRegion` with an infinite $t$).
- `kUpperLower` would give a pair of upper and lower centers; it is a
  reserved enumerator, for which the construction of the MP throws
  `std::logic_error`.

Note that the two forms do not offer the same features. In the primal one, the
MP can host the `Block` of the user, and thus carry its linear `Constraint`s
and its other `Variable`s; it can also keep integer coordinates integer, which
makes the MP a mixed-integer program (a linear one with the trust region or
with no stabilization, when the 0-th component is linear). Only the dual one,
instead, can have easy components. Both can carry a global lower bound on the
function: in the dual one as the coefficient of the multiplier of a
horizontal linearization at the bound, where it bounds something only if the
mass $\lambda$ is free (cf. *Easy components* below), in the primal one as the
left-hand side of the row of the value. Only the primal one carries a separable
quadratic 0-th component: inside the stabilizing term with the proximal
stabilization, and as it is in the `Objective` with the trust region or with
no stabilization (these two since SMS++ 0.9.0). With the dual form, and with
the level or the doubly stabilized one, the construction of the MP throws
`std::logic_error`. The row of the value then has the model of $f$ without the
quadratic part $Q(x) = \sum_j (\rho_j / 2) x_j^2$ of $f_0$, which would make
it not convex; hence, with such an $f_0$, the valid lower bound that the
`Block` declares by `set_valid_lower_bound()` has to be one of $f - Q$ (i.e.,
of the linear part of $f_0$ plus the other components), which is also one of
$f$ since $Q \ge 0$, while a bound of $f$ alone may cut off the optimum and is
not to be set. The row translates it with $f(\bar x) - Q(\bar x)$, and the
cutoff $f_c$ below, a value of $f$, never enters it (since SMS++ 0.9.0).
A quadratic $f_0$ also requires that every other component, and every group
of components (*Aggregation of the components* below), has all the
variables active in the same order: otherwise `set_Block()` (or the
aggregation of the components) throws `std::logic_error`.

We remark that more than an optimal value is required of the `:Solver` of
the MP ([`MasterProblemBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/MasterProblemBlock.h),
general notes of the class). It has to reoptimize from the base of the previous
call, a few new columns at a time. Its multipliers also have to be accurate,
since the method builds out of them the aggregate linearization and the
stopping test; hence, an active-set method is usually appropriate, and an
interior point one rather less so, since it cannot restart and its multipliers
are only accurate to about $10^{-7}$ (relative). Furthermore, it has to satisfy the
rows of the MP more tightly than the oracle satisfies its own, for otherwise a
point that violates a row by less than the accuracy of the oracle is answered
with the cut that is already there. Its tolerances must therefore be well below
the accuracy required of the method that drives it.

We now derive what a bundle method reads from the MP out of the duality
of (19.2), which we state for one component with no 0-th
component and no bounds. We write each linearization as
$f(\bar x) + g_i d - \sigma_i$, where $\sigma_i \ge 0$ is its
*linearization error* at $\bar x$.

<span id="prop-19-1"></span>**Proposition 19.1.** *Let $d^*$ be optimal
for $\min \{ v + \frac{1}{2t} \| d \|^2 : v \ge g_i d - \sigma_i ,\;
i \in B \}$ and $\theta^*$ optimal for its dual
$\max \{ - \frac{t}{2} \| \sum_i \theta_i g_i \|^2 - \sum_i \theta_i
\sigma_i : \theta \ge 0 ,\; \sum_i \theta_i = 1 \}$, and let
$z^* = \sum_i \theta^*_i g_i$ and $\sigma^* = \sum_i \theta^*_i
\sigma_i$. Then (i) $d^* = - t z^*$, and the decrease predicted by the
model is $v^* = - t \| z^* \|^2 - \sigma^*$; (ii) $z^*$ is a
$\sigma^*$-subgradient of $f$ at $\bar x$, i.e., $f(x) \ge f(\bar x) -
\sigma^* + z^* (x - \bar x)$ for all $x$; (iii) for every $t^* > 0$
and every $x$,*

$$
f(x) \;\ge\; f(\bar x) - \Big( \frac{t^*}{2} \| z^* \|^2 + \sigma^*
\Big) - \frac{1}{2 t^*} \| x - \bar x \|^2 .
$$

*Proof.* (i) The Lagrangian of the primal problem is
$v + \frac{1}{2t} \| d \|^2 + \sum_i \theta_i ( g_i d - \sigma_i - v )$;
its minimum over $v$ is finite only if $\sum_i \theta_i = 1$, and its
minimum over $d$ is attained at $d = - t \sum_i \theta_i g_i$, which
gives the stated dual. Since the primal problem is a convex quadratic
program with linear constraints and a feasible point (for $v$ large),
there is no duality gap, and $d^* = - t z^*$ for any dual optimal
$\theta^*$. Equating the optimal values gives $v^* + \frac{t}{2} \| z^*
\|^2 = - \frac{t}{2} \| z^* \|^2 - \sigma^*$. (ii) Each linearization is
a lower bound on $f$, i.e., $f(x) \ge f(\bar x) + g_i (x - \bar x) -
\sigma_i$, and the convex combination with weights $\theta^*$ gives the
claim. (iii) From (ii) and $z^* (x - \bar x) \ge - \| z^* \| \, \| x -
\bar x \| \ge - \frac{t^*}{2} \| z^* \|^2 - \frac{1}{2 t^*} \| x - \bar
x \|^2$, by the Cauchy-Schwarz inequality and by $a b \le \frac{t^*}{2}
a^2 + \frac{1}{2 t^*} b^2$. $\square$

By (iii), the quantity $\frac{t^*}{2} \| z^* \|^2 + \sigma^*$ bounds the
decrease obtainable within a distance of about $t^* \| z^* \|$ from
$\bar x$; this is the meaning of the stopping test of `BundleSolver` and, with
$\| z^* \|$ in place of its square, of `SubGradSolver`. With several
components, $z^*$ and $\sigma^*$ are the sums of those of each one. With
the box and the linear rows of $X$, the dual MP also has their
multipliers, and (ii) holds for $f$ plus the indicator function of $X$,
with a term of the support function of $X$ in $\sigma^*$ (cf. the dual
form in `MasterProblemBlock.h`). Note that when the components are
`LagBFunction`s, $z^*$ is the violation of the relaxed constraints at
the convexified primal solution, and therefore the threshold `dblNZEps`
on its norm is best chosen as the tolerance of feasibility of the
original problem.

*Variables of the MP.* The `MasterProblemBlock` is dimensioned by `SetDim()`
and built by `CreateEmptyMP()`, which creates as static the parts that exist
throughout the optimization and as dynamic the others. In the dual MP, the
mass $\lambda$ of the lower model, the multiplier $r$ of the global lower bound
and the multiplier $\omega$ of the level row are static `ColVariable`s, tied by
the row $\lambda + r - \omega = 1$ ($= 0$ under the pure level stabilization,
whose objective has no model value). $\omega$ is fixed to 0 under the proximal
stabilization and released when a finite level is set, and $r$ is fixed to 0
until a finite global lower bound is set, so that each hard component then has
the whole mass; the row of the bound depends on $\bar x$, and it is set again
at each move of the center. For each hard component the multiplier $\gamma_k$
of its lower bound is static (fixed to 0 if the component has none), while the
multipliers $\theta_i$ of its rows come and go with them, and are dynamic. So
are the variables $z$ and the multipliers $s^+$, $s^-$ of the box (one per
coordinate and side, fixed to 0 where the bound is infinite), since coordinates
may be added and removed, and the multipliers of the linear constraints of $X$,
one per row and side. The primal MP has instead the step $d$ with its box, and
the linear constraints as a dynamic group of `FRowConstraint`s on $d$, whose
sides `set_x_bar()` moves in the displacement form. The groups that exist once
per coordinate are `std::list`s paired with a vector of pointers for the access
by index. The variables of an easy component are those of its inner `Block`,
which the MP does not create.

The aggregate subgradient $z^*$ and error $\sigma^*$ given by `get_z_vector()`
and `get_aggregated_alpha()` are, in both forms (in the primal one since
SMS++ 0.9.0), divided by `aggregate_mass()`, i.e., by the
mass $\mu = \lambda + r$ of all the rows, the horizontal one of the global
lower bound included (null subgradient, error $f(\bar x) - LB$); they are thus
a convex combination, and a certificate on $\max \{ f , LB \}$. The mass is 1
with the proximal term alone, $1 + \omega$ in the doubly stabilized MP and
$\omega$ under the pure level stabilization (save while no level is set, when
the MP has the proximal objective and the mass is 1). The KKT conditions of
the three quadratic MPs, $0 \in \mu \, \partial m(d^*) + d^* / t$ with the
proximal term and $0 \in \omega \, \partial m(d^*) + d^*$ under the pure
level, say that $d^*$ is also the step of the proximal MP with the parameter
$\tilde t = t \mu$, or $\tilde t = \omega$ under the pure level, which
`get_step_scale()` gives (since SMS++ 0.9.0; $t$ under the trust region):
$d^* = - \tilde t z^*$, which is how the primal MP reads $z^*$, and $- v^* =
\sigma^* + \tilde t \| z^* \|^2$, so that every result on the proximal MP
holds with $\tilde t$ in place of $t$. This is also the update $t \leftarrow
t (1 + \omega)$ of the doubly stabilized method at a serious step
([§19.3](19-nondifferentiable.md#sec-19-3)): $t (1 + \omega)$ is the
proximal parameter of the step just taken.

*Easy components in the MP.* The inner `Block` of an easy component is
registered as a sub-`Block` of the dual MP, which records the father it had
(the `LagBFunction`, or the `MasterProblemBlock` of another `:Solver` attached
to the same `Block` that has registered it before) and passes that father the
`Modification`s of the inner `Block`; these thus reach every MP in turn, and
finally the `LagBFunction`. `clear()` gives the inner `Block` that father back,
or has the MP that registered it next record it. Both change the father under
the lock of the inner `Block`, which whoever changes it in another thread
holds while reading the father in `add_Modification()`; if the lock fails,
the inner `Block` is held in the calling thread already, e.g., read-locked by
the `:Solver` of the MP (since SMS++ 0.9.0). The constraints of an easy
component are needed in the homogeneous form $E u + \lambda e \ge 0$, i.e.,
with its feasible region scaled by $\lambda$, and the MP never scales
coefficients itself. For each easy component it tries, in this order, (i) a
*size variable* $\lambda_k$ owned by the inner `Block`, which declares it by
`set_owned_size_variable()`, returns it by `Block::get_size_variable()` and
writes its rows with $\lambda_k e$ in place of $e$ (e.g., the supplies and the
capacities of a transportation problem multiplied by $\lambda_k$), for which
the MP adds the row $\lambda_k = \lambda$; (ii) `Block::set_size_variable()`,
by which an inner `Block` that accepts it writes $\lambda$ itself in its rows;
(iii) if asked by `use_easy_mirrors()` (bit 4 of `intDoEasy`), a copy of the
inner `Block` made by `AbstractBlock::mirror()` and sized by $\lambda$, which
the MP has in place of the inner `Block`. In the copy each row $\underline e
\le a u \le \bar e$ becomes the pair $a u - \bar e \lambda \le 0$, $a u -
\underline e \lambda \ge 0$ (a single row if $\underline e = \bar e$ or a side
is infinite), the finite nonzero bounds of single variables become rows of the
same kind, a variable fixed to $\bar u_j$ gives $u_j - \bar u_j \lambda = 0$,
and the constant of the objective becomes a term in $\lambda$. The
`Modification`s of the inner `Block` are written in the copy and the solutions
of the copy back into the inner `Block` (a change of the weights of a
sub-`Block` included, since SMS++ 0.9.0), and one that the copy cannot follow
(e.g., the removal of a dynamic variable) puts the inner `Block` back in the
MP, unscaled, with $\lambda$ fixed to 1. If every easy component is scaled in
one of these ways, $\lambda \ge 0$ is free and the global lower bound can take
its share of the mass. Otherwise, or with `use_easy_size_variables( false )`
(bit 3 of `intDoEasy`), $\lambda$ is fixed to 1, and so are the $\lambda_k$
through their rows; the constraints are then in their native form, and the
global lower bound can only contribute together with the level row, since the
row above gives $r = \omega$. Under the pure level stabilization $\lambda = 1$
forces $\omega = 1 + r$, whatever the level is: the MP is then the proximal one
with the parameter $t$ of the method and the step scale $t (1 + r)$, which no
level makes empty and whose solution the level does not change, and
`BundleSolver` treats it as such (since SMS++ 0.9.0;
`MasterProblemBlock::is_lambda_fixed()` tells this case). It stops by the
tests of the proximal MP, valid there since the aggregate has a mass of at
least 1; a NS after which the MP is unchanged is followed by the noise
reduction of the proximal MP, which increases $t$, instead of the level one;
and the level is set once and then left as it is. Note that $\lambda_k$ is not
fixed, since its row has to move it; hence, a copy of the inner `Block` solved
on its own has to fix it to 1 in order to give back the original problem. Way
(ii) binds the inner `Block` to one MP: $\lambda$ is not given to an inner
`Block` that the MP of another
`:Solver` has registered as well (which may still be scaled through a copy), an
MP that finds an inner `Block` sized by the $\lambda$ of another one throws
`std::logic_error`, and, since `Block::set_size_variable()` has no general way
of taking $\lambda$ back, the inner `Block` keeps it in its rows after
`clear()`. Only a copy takes it back, and the copies, which duplicate the
variables and the constraints of the components, are only made on request.

*Interface for a bundle method.* The rows of hard component $k$ are given by
`add_cut()`, changed by `modify_cut()` and, in the constant only, by
`modify_alpha()`, which store their constants in the form of the MP.
`set_reference()` gives the stability center and the values $f_k(\bar x)$,
which shifts the constants of the dual MP and caches the values needed to
recover the unshifted value of the function, and `set_x_bar()` refreshes the
coefficients of $z$; `set_xref_tol()` gives the tolerance of the lazy
reference ([§19.3](19-nondifferentiable.md#sec-19-3), `dblMPXRefTol`).
These methods, as `set_t()` and `set_linear_part()`, change the `Objective` of
the MP at once in both forms, so that the `:Solver` of the MP may be called
directly after them (since SMS++ 0.9.0; before, the primal one was rebuilt
only by a method of the `MasterProblemBlock` that solved it, no longer there,
and a `compute()` called directly solved the old problem). Since the linear
part of the `Objective` may depend on both the center and $t$,
`set_reference()` can take the two together.
`get_aggregated_alpha()` returns the shifted aggregate error, from which the
level row is left out: the error that includes it gives with $z^*$ an
inequality that only holds on the level set, which in general does not contain
$\bar x$, and it may be negative. For one component $k$, in the iterate form
of the dual MP the combination of the stored constants $f_k(\bar x) - a_i$
gives the first two terms of $\sigma_k = \sum_i \theta_i ( f_k(\bar x) - a_i -
\langle g_i , \bar x \rangle )$ at once, while the last one needs the
aggregate subgradient $g^*_k = \sum_i \theta_i g_i$, at the cost of $O( |B^k|
\, n )$.
In the primal MP the total comes from $\langle z^* , d^* \rangle$, the values
of the epigraph variables and the multiplier of the global lower bound, at a
cost linear in $n$; in the dual MP it comes row by row, under every
stabilization (the rows of the components,
plus the bounds, the box, the linear constraints and the easy components),
which in the iterate form costs a product $\langle g_i , \bar x \rangle$ per
row and also gives the value of each component at the solution of the MP.
`get_raw_aggregated_alpha()` returns the raw constant $\sum_i \theta_i a_i$
of the cuts $f(x) \ge \langle g_i , x \rangle + a_i$, read from the stored
constants in the primal MP in the iterate form and recovered from them and
from the cached $f_k(\bar x)$ otherwise. Both are those of $z^*_k$, the part of
component $k$ in the stationarity of the MP (all its rows and its lower bound,
divided by their mass $\lambda$), not those of the aggregate row that replaces
rows of a full bundle: `get_aggregate_combination( k , comb , eps , all_rows )`
(since SMS++ 0.9.0) gives the latter as the slots and coefficients of the rows
of component $k$ with a positive multiplier, the diagonal ones with $\theta_i$
divided by their mass $\lambda - \gamma_k$ (with `all_rows`, also the vertical
ones on the same scale) or, if this is not above `eps`, the vertical ones
divided by theirs, the lower bound of the component never entering. A change of the linear part of a
component moves each of its rows by the same $\Delta g$, the constants staying
as they are: `shift_cuts( k , slots , delta )` adds $\Delta g$ to the
subgradient of the rows of component $k$ in the given slots (the vertical rows
are untouched, and an empty or out-of-range slot is skipped), and the stored
constant follows the subgradient where the representation makes it depend on
it, i.e., in the displacement form, primal and dual, and stays as it is in the
iterate form. Hence, the component need not be queried again for the rows it
has given, nor its bundle reset.

Nor is the MP built anew when the space of the $x$ changes, e.g., when a
constraint is added to (or removed from) a `Block` whose Lagrangian dual is
being solved: the stability center, $t$, the level and the reference are kept,
and the MP grows or shrinks by the coordinates concerned. A new coordinate is
0 both at $\bar x$ and at the points where the rows were computed, and hence no
linearization error changes. `add_vars( n , coefficients )` takes, for each row
of each hard component, indexed by its slot, its coefficients on the new
coordinates, and appends the variables and the box of these, their coupling
rows in the dual MP, their terms in the level row and in the objective, and the
new columns of the hard components, all as ordinary `Modification`s, so that
the `:Solver` of the MP updates it in place. `remove_vars( subset , sz )`
projects the rows on the remaining coordinates, which is valid since the
component declares the removal *strongly quasi-additive*, i.e., the function
after it is the one before restricted to $x_j = 0$ for the removed $j$, up to a
constant (cf. `C05FunctionModVars` in `C05Function.h`; for a change that is not
declared so, `BundleSolver` resets the bundle of the component). In the
displacement form the constant of row $i$ then moves by $\sum_j a_{ij} \bar
x_j$ over the removed $j$ (by $\sum_j a_{ij} x_{ref,j}$ under the lazy
reference), while in the iterate form it does not depend on the reference; if
some removed $\bar x_j \neq 0$, the value at the center is no longer known, and
`BundleSolver` takes the next point where $f$ is finite as the new center. When
a component starts (or stops) depending on a coordinate that stays in the MP
because another component sees it, the rows of that component are reloaded
from its global pool through the new map from its indices to those of the MP
(an easy component gets or loses its terms in the coupling row of the
coordinate). If instead the rows of each hard component are kept on its
support $S_k$, the indices of the coordinates the component depends on, in
any order (the supports given to `configure()`, with `intMPSupports` 1 of
`BundleSolver`, since SMS++ 0.9.0), the change is made in place:
`remove_from_support( k , vars )` drops the columns of those coordinates from
the rows of component $k$, and `add_to_support( k , vars , coefficients )`
appends them with their coefficients, no row leaving the MP, while
`PolyhedralFunctionBlock::remove_coupling_terms()` takes the terms of the
component out of the coupling rows of the dual MP.

*Solution of the MP.* The MP is solved as any other `Block` (since SMS++
0.9.0): whoever drives it calls `compute()` of the `:Solver` registered to the
`MasterProblemBlock`, then `get_var_solution()` and, if
`needs_dual_solution()` says so or if the dual solution of the easy components
is wanted, `get_dual_solution()`; the methods that return the results of the
MP read them from there. `get_Solution()` returns a
`MasterProblemBlockSolution`, which saves the solution and writes it back; its
`Configuration` says which parts of it, primal and/or dual, of which hard and
of which easy components, the latter with a `Configuration` for the `Solution`
of each inner `Block`, if need be. With $\lambda \neq 1$ the variables of an
inner `Block` scaled by $\lambda$ hold $\lambda u^k$; with `kEasyUnit` (16)
the `Solution` saves $u^k$, writes it back into the inner `Block` and gives
the copy, if any, $\lambda u^k$ again, and `write_sized()` gives $\lambda u^k$
back to an inner `Block` that is in the MP itself (since SMS++ 0.9.0; before,
whoever read the solution of an easy component got $\lambda u^k$). The value
of an easy component that `get_model_values()` gives at a point $\bar x + d$
other than that of the MP is the value there of the $u^k$ of the MP, which is
feasible, hence a lower estimate of the component in the units of the MP,
exact at $d = d^*$ only (since SMS++ 0.9.0; before, it was the value at $d^*$
whatever $d$ was).

## 19.3 `BundleSolver` {#sec-19-3}

[`BundleSolver`](https://smspp.gitlab.io/smspp-project/d7/dd4/class_s_m_spp__di__unipi__it_1_1_bundle_solver.html)
implements the generalized bundle method of [Frangioni
2002](Z-bibliography.md#ref-frangioni2002) on a `MasterProblemBlock`, in the
incremental version with upper models of [van Ackooij and Frangioni
2018](Z-bibliography.md#ref-vanackooij2018) and with the easy components of
[Frangioni and Gorgone 2014](Z-bibliography.md#ref-frangioni2014). Its
parameter `intMPStbl` chooses the stabilization (0 to 4, i.e., `kProximal`,
`kLevel`, `kDoublyStabilized`, `kNone` and `kTrustRegion`), `intMPPrimal` the
form of the MP, and the file `strMPBSolverCfg` the `BlockSolverConfig` that
gives the MP its `:Solver`; with easy components (`intDoEasy`) the MP is the
dual one even if the primal one is requested (a warning is then logged). We
describe the method by [Algorithm
19.1](19-nondifferentiable.md#alg-19-1), from which we omit the vertical
linearizations, the start from a point out of $X$ and the management of the
level.

<span id="alg-19-1"></span>**Algorithm 19.1** (generalized proximal
bundle method).

```text
 1  procedure BUNDLE(x̄, t)
 2     evaluate every hard component at x̄; B ← the linearizations found
 3     loop
 4        solve the MP around x̄ with parameter t:
             d*, the predicted decrease v* < 0, z* and σ*
 5        if (t*/2)‖z*‖² + σ* ≤ ε, or σ* ≤ ε and ‖z*‖ ≤ ε_z then
 6           return x̄                                ▷ optimal
 7        if σ* < − ε and σ* ≤ − m₃ (t/2)‖z*‖² then
 8           increase t; continue                     ▷ noise reduction
 9        x ← x̄ + d*
10        repeat                                      ▷ incremental evaluation
11           evaluate one more hard component at x, adding its
                linearizations to B
12        until an upper bound on f(x) is ≤ f(x̄) + (1 − m₂) v*  (SS)
                or a lower bound on f(x) is ≥ the target of m₁   (NS)
13        if SS then x̄ ← x and possibly increase t
14        else possibly decrease t
15        remove from B the linearizations whose multiplier has been 0
             in the last intBPar1 MPs
```

[Algorithm 19.1](19-nondifferentiable.md#alg-19-1) is implemented by
`BundleSolver::compute()`, with the trial point and the inner loop in
`continuous_trial_point()` and the step in `continuous_step()`. At line 9, the
coordinate $i$ of $x = \bar x + d^*$ that lies within the rounding of the sum
from a finite bound of the box, i.e., not farther than
$4 \epsilon (|\bar x_i| + |d^*_i|)$ from it, with $\epsilon$ the machine
precision, is put exactly on that bound (since SMS++ 0.9.0): the MP puts
$d^*_i = - \bar x_i$ when the bound is active, and the sum in floating point
then gave, e.g., $2^{-50}$ instead of 0, which a `LagBFunction` wrote into the
Lagrangian costs of its inner `Block`
([§14.2](14-lag-benders-bfunction.md#sec-14-2)). The coordinates beyond the
box are then brought back on it, and the integer ones (with `intIntVars` 1)
rounded, as before. At line 5,
$\varepsilon = \min \{$ `dblAbsAcc` $,$ `dblRelAcc` $\cdot \max \{ |f(\bar x)|
, 1 \} \}$, $t^*$ is `dbltStar`, and the norm and the threshold
$\varepsilon_z$ come from `intWZNorm` and `dblNZEps`; a nonpositive `dbltStar`
leaves only the second test. In the primal MP with the proximal
stabilization $z^* = - d^* / t$ is read from the solution, which is the
optimal one only if the MP is solved exactly: an answer $d^* = 0$ with a gap
$\gamma > 0$ between the bounds of its `:Solver` gives $z^* = 0$ and $\sigma^*
= 0$ whatever $f$ is. Then (since SMS++ 0.9.0; before, the method stopped
there and declared the lower bound $f(\bar x) - \gamma$) both tests are made on the
aggregate $z^o$ of the optimal solution of the MP, which is within $\sqrt{2
\gamma / t}$ of $z^*$ in the 2-norm, the MP being strongly convex with modulus
$1 / t$, and whose $D_t(z^o) + \sigma^o$ is at most $D_t(z^*) + \sigma^* +
\gamma$, and the bound over the box below is not used. With the pure level
stabilization the first test
is applied to the aggregate of the level MP, divided by the multiplier of the
level row, when it is valid and the MP is not the initial proximal probe
(since SMS++ 0.9.0), and both tests with $\lambda$ fixed to 1, when the MP is
a proximal one (see [§19.2](19-nondifferentiable.md#sec-19-2)); besides, the
method stops when the gap between $f(\bar x)$ and the lower bound given by an
empty level set is within $\varepsilon$. A lower bound comes
from $z^*$ being "0" in this sense, from the model over the box of the
variables, from an empty level set (not while some component has the
fictitious lower bound described below, with which the model is not
a minorant of $f$, since SMS++ 0.9.0), or from a valid bound of the
`Block`. The
second is the minimum over the box of the linearization $f(\bar x) + \min \{
v^* , 0 \} + \langle s , x - y^* \rangle$ at the trial point $y^* = \bar x +
d^*$, which is a certified bound, and the centre is optimal when its value is
within $\varepsilon$ of it. With `intBoxLB` 0, the default, $s = z^*$ and the
minimum is bounded by the Hölder inequality, hence it is $-\infty$ as soon as a
coordinate with $z^*_j \neq 0$ has an infinite bound. With `intBoxLB` 1 (since
SMS++ 0.9.0), $s$ is the aggregate of the rows only, i.e., $z^*$ without the
normals of the box [see `MasterProblemBlock::get_box_multipliers()`], and the
minimum is taken by
sign, coordinate by coordinate, which is never lower and is finite as soon as
$s_j$ points to a finite bound on every coordinate; for the Lagrangian dual
of $A u \leq b$ over $x \geq 0$, $s$ is the residual $b - A \hat u$ of the
convexified primal solution $\hat u$, and the bound is finite as soon as
$\hat u$ is feasible. With `intBoxLB` 2 the minimum is taken over an
enclosure of the minima instead: an aggregate $g$ of a past iteration that
points strictly to the finite bound $B_j$ of each coordinate with one infinite
bound (on a Lagrangian dual, the residual of a strictly feasible $\hat u$,
as a Slater point) gives $\sum_j | g_j | \, | x^*_j - B_j | \leq R$ for
every minimum $x^*$, with $R$ from $f(\bar x)$ and the value of that
aggregate, and the bound is then finite whatever the sign of $s$. With
unbounded variables and no such aggregate only the first is usually
available, and an absolute threshold
(`intWZNorm` 2) may never be reached when $f$ is large (say, a cost of
the order of $10^8$); in this case the method stops on the test with $t^*$ and
gives no lower bound. With `intWZNorm` 10, instead, the threshold `dblNZEps`
is relative to the norm of the first complete subgradient, and therefore to
the scale of $f$. In general, bits 0-1 of `intWZNorm` choose the norm of $z^*$
(0 the $\infty$-norm, 1 the 1-norm, 2 the Euclidean one), and bits 2-3 the
factor of `dblNZEps`: 0 none, 1 the same norm of the gradient of the 0-th
component (fixed if it is linear, taken where the factor is computed if it is
quadratic; as 0 if there is no 0-th component), 2 that of the first full
subgradient, i.e., the sum of that gradient and of one diagonal linearization
of each hard component. The last two make the test relative to the size of the
subgradients of the function at hand, and the factor is computed once, at the
first MP at which it can be (for 2, the first at which every hard component
has a row), and not recomputed afterwards. When $t^* < 0$, $|t^*|$ still enters
the estimate $\varepsilon_U$ below, and with it the $t$-strategies and the
rules of `intBPar6` and `intTrgtMng`. No stop is declared while $\sigma^* < -
\varepsilon$ (line 7 handles it), while some hard component has no diagonal
linearization in the bundle (at the small $t$ of `dbltEmpty`, below, $z^*$ and
$\sigma^*$ are small because of the stabilization, not because $\bar x$ is
optimal), nor while the linearization errors are not computed at the current
center, e.g., after a change of the 0-th component, which also drops the global
lower bound, the bound over the box and the level, since the minimum may have
moved anywhere.
Conversely, a valid lower bound that the `Block` declares by
`set_valid_lower_bound()`, or the bound over the box under the proximal, the
trust region or no stabilization, stops the method as soon as it is within
$\varepsilon$ of $f(\bar x)$, whatever $z^*$ is. The latter is computed at
each MP of these three stabilizations (with none, $z^* = 0$ and the bound is
the value of the MP), but not under the level, the doubly stabilized and the
integer ones, whose MPs have bounds of their own, and the largest of the
bounds so found is kept as the global lower bound.

The cutoffs `dblUpCutOff` and `dblLwCutOff` of the `Solver` interface end
`compute()` with `kCutOff` (rather than `kOK`, since the answer need not be
optimal) as soon as a point is at least as good as asked, i.e., its value is at
most `dblLwCutOff` for a convex function and at least `dblUpCutOff` for a
concave one, the point becoming the stability center, or as soon as the
certified global bound proves that no point can be. The former cutoff, $f_c$
in the convex frame of the method, is also the global lower bound of the MP, or
the larger of it and the true one, with either form of the MP (save the primal
one with easy components, whose row of the value has the hard components only,
and which `BundleSolver` never builds, and save a quadratic 0-th component,
whose row of the value lacks the quadratic part, see above). In a branch-and-bound $f_c$ is the
value of the incumbent, which then stabilizes the dual of the node. Yet $f_c$
is not a bound: what the MP proves is a bound on $\max \{ f , f_c \}$, which is
recorded as the global lower bound only when it is above $f_c$, the level is
never put below $f_c$, and an optimality test passed with $f(\bar x)$ within
$\varepsilon$ of $f_c$ ends the call with `kCutOff`. An MP that fails with the
row of $f_c$ is solved again without it, which then stays out until `compute()`
returns. The test is part of the main loop, and hence it applies to the integer
variant below as well, which however does not give the cutoff to its MP.
At line 12, the
bounds on $f(x)$ come from the components already evaluated and, for the
others, from their models and (with bit 4 of `intTrgtMng`) from their
Lipschitz constants; a decision may thus be taken before all the components
have been evaluated. Bits 0 to 3 of `intTrgtMng` pass the decision on to the
`:Solver` of each component. Bits 0 and 1 give it, as `dblLwCutOff` and
`dblUpCutOff` (exchanged for a concave function), the values of the component
beyond which the null step (NS) and the serious step (SS), respectively, are
certain whatever it
returns, i.e., the targets less what the other components contribute. Bits 2
and 3 give it instead, as `dblRelAcc`, the gap between the two cutoffs (bit 2)
or the part of the error tolerated by the step that falls to the component
(bit 3, since SMS++ 0.9.0; (almost) the accuracy that the method had achieved
before), the larger one if both are set
([`BundleSolver.cpp:7882-8060`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/src/BundleSolver.cpp#L7882-8060)).
In formulae, let $\bar\tau$ and $\underline\tau$ be the targets of $m_2$
and $m_1$, and $\bar f(x)$ and $\underline f(x)$ the current upper and
lower estimates of $f$ at the trial point ($\bar f_k$ and $\underline
f_k$ those of component $k$). With $v^* = \sum_k v_k^*$, where $v_k^*$ is
the value at the trial point of the model of component $k$, i.e., of its
rows and lower bounds, and not what the solution of an inexact MP says that
it is (since SMS++ 0.9.0; see *Accuracy of the master problem* below), with
$\Delta^* = D^*_{\tilde t}(z^*) + \sigma^*$, with $\tilde t$ the step
scale above under the quadratic stabilizations (since SMS++ 0.9.0; $t$
before) and $t$ under the trust region, so that $\Delta^* \le - v^*$ (the
two are equal under the trust region), and with $\Delta = \Delta^*$ if
$m_1 > 0$ and $\Delta = - v^*$ otherwise, i.e., what multiplies $m_1$ in the
target of the NS (since SMS++ 0.9.0; $\Delta^*$ in both cases before),
component $k$ then gets the cutoffs
$$
\bar u_k = \max \{\, \bar\tau - ( \bar f(x) - \bar f_k(x) ) \,,\,
           \bar f_k(\bar x) + v_k^* - m_2 \beta_k v^* \,\} , \qquad
\underline u_k = \min \{\, \underline\tau - ( \underline f(x) -
           \underline f_k(x) ) \,,\, \bar f_k(\bar x) + v_k^* +
           |m_1| \beta_k \Delta \,\} ,
$$
where $\beta_k$ shares the required decrease among the hard components:
$\beta_k = 1 / h$, with $h$ their number, by default, and, with bits 5- of
`intTrgtMng` equal to 1, $\beta_k = \gamma_k / \sum_j \gamma_j$ with
$\gamma_k = |v_k^*| / ( |\bar f_k(\bar x)| + 1 )$, the choice suggested in
[van Ackooij and Frangioni 2018](Z-bibliography.md#ref-vanackooij2018),
section 3.6, or (with 2) $\gamma_k$ times the average time of an evaluation of
component $k$, so that a cheap component is asked a tighter accuracy (since
SMS++ 0.9.0). Its first term is the value that component $k$ has to
reach, given the current estimates of the others, and the second is its
share of the decrease; hence, the SS (NS) test holds when all the
components meet their share ([van Ackooij and Frangioni
2018](Z-bibliography.md#ref-vanackooij2018)). No cutoff is set when
the step is decided already, i.e., when the SS test holds, or the NS one
does and something has entered the bundle at the trial point (since SMS++
0.9.0; before, also when the NS test held with nothing inserted, which left
the remaining components without cutoffs), nor while some component has no
linearization. The accuracy of bit 2 is $( \bar u_k - \underline
u_k ) / \max \{ 1 , |\bar f_k(\bar x)| \}$, and that of bit 3 is
$$
\beta_k \rho \min \{ 1 , t / |t^*| \} \,
\Delta^*_{t^*} / \max \{ 1 , |\bar f_k(\bar x)| \} ,
$$
with $\rho = \max \{ ( 1 - \chi ) m_2 - m_1 , 0 \}$ if $m_1 \ge 0$ and $\rho
= ( 1 - \chi ) ( m_2 + m_1 )$ otherwise (since SMS++ 0.9.0; $( m_2 - |m_1| ) (
1 - \chi )$ before, larger by $\chi m_1$ than what is left to the oracles when
$m_1 > 0$), $\chi = \min \{$ `dblMPAcc` $, 0.9 \}$ the fraction of
$\Delta^*$ left to the error of the MP, and $\Delta^*_{t^*}$ the
$\Delta^*$ of the stopping test, i.e., with $|t^*|$ in place of $t$: this is
what component $k$ may be wrong by for the step to be decided. Neither
accuracy is ever below the same formula with $\varepsilon$ in place of
$\Delta^*_{t^*}$, since at that point `compute()` stops (since SMS++ 0.9.0;
`dblRelAcc` $/ 1.01$ for every component before).
When some hard component has no linearization there is no model to set the
targets with: the NS target is then $-\infty$, and the SS one is $f(\bar x)$,
which is $+\infty$ only while this is unknown, so that a SS always improves on
a known center (the recovery from the failures of the MP, below, may empty the
bundle in the middle of a call). In this loop `dblMinNrEvls` sets how many
components are evaluated in any case, i.e., $\lfloor$ `dblMinNrEvls`
$\rfloor$ when it is nonnegative and the fraction $-$ `dblMinNrEvls` of the
hard components when it is negative, which with many components avoids that
very few evaluations produce many costly MPs. With `dblIncrCost` the others
are evaluated anyway when what they are expected to cost is at most
`dblIncrCost` times what a MP is expected to cost (both exponential averages of
the times measured in the run; only the sequential inner loop applies it). A
NS shown on part of the components
may discard a point that the whole evaluation would make a SS, which happens
when the total model error $\sum_k e_k$, $e_k = f_k(x) - \check f_k(x)$, lies
between the two targets, i.e., above $m_1 \Delta^*$ but below $m_2 |v^*|$.
With `dblIncrPred` $= \pi > 0$ the loop goes on in this case if
$\underline f(x) + \pi |v^*| \sum_k r_k \le \bar\tau$, the sum running over
the components not yet evaluated, where $r_k$ is the average of the past
ratios $e_k / |v^*|$ of component $k$ (the mean of the others if it has none);
it never goes on when $\underline f(x) > \bar\tau$, since the step is then
null whatever the other components give. With `intIncrOrder` 1 the sequential
loop evaluates first the component with the largest ratio between $r_k$ and
its average time of evaluation, a component not evaluated for $h$ inner loops
first. Neither the order nor the choice to go on affects convergence ([van
Ackooij and Frangioni 2018](Z-bibliography.md#ref-vanackooij2018), section 3);
both are off by default (since SMS++ 0.9.0). Under the pure level
stabilization the loop goes on whenever $\underline f(x) < \bar\tau$, whatever
`dblIncrPred` is (since SMS++ 0.9.0): each NS raises the level by $v^l
\leftarrow m_l v^l$ ([de Oliveira and Solodov
2016](Z-bibliography.md#ref-deoliveira2016)), which assumes that the SS test
has failed, and NSs shown on part of the components while the SS is still
possible would take the level, one after the other, below the accuracy of the
MP. Each hard component is given,
before it is evaluated, the value of its model at the point, at least its
lower bound, as the estimate of its value of `set_value_estimate()`
([§6.4](06-solver.md#sec-6-4)) (since SMS++ 0.9.0): the lower end for a
convex component, the upper one for a concave one, the other infinite. The
value is the one that the MP has already computed, and since the model is
made of linearizations of the component (also of an inexact evaluation,
whose linearization is not tight at its point but still below the
component) the estimate is valid, save for the accuracy of the MP and of
the oracle. It is given only when it is the model at the point that is
evaluated, i.e., not when `Modification`s are waiting to be processed, when
the component has no linearization in the bundle, when the MP has been
solved with low precision or has no mass on the rows of each component (as
the primal MP of the pure level may have, whose $v^k$ are then bound only
by their sum), with integer `Variable`s, nor at a point other than that of
the MP (scaled, clamped into the box or rounded). A component that computes
through a `:Solver` (`LagBFunction`, `BendersBFunction`,
`InvestmentFunction`) gives it to it. Conversely, the estimate given to the
`BundleSolver` itself serves its next `compute()`: its end below the function
that is minimized, the only one that `BundleSolver::set_value_estimate()`
keeps, is a global lower bound, as that of the `Block`, and the
larger of the two is the one that the MP, the level and the stopping test
use, in that `compute()` only: what the MP proves with the estimate $L$ in
it is a bound on $\max \{ f , L \}$, hence one on $f$ when it is clearly
above $L$, and at the start of the next `compute()` the bounds within the
accuracy of $L$ are dropped and the others kept. So are, since SMS++
0.9.0, those proved with a global lower bound of the `Block` that has since
got looser or has been removed. For the NS, the target of $m_1$
(`dblm1`) is $f(\bar x) + (1 + m_1) v^*$ when $m_1 \le 0$, as in the shipped
configurations (e.g., $m_1 = -0.30$), and $f(\bar x) + v^* + m_1 \Delta^*$
when $m_1 > 0$ (the default 0.01), with the $\Delta^*$ defined above. Note that
both a SS and a NS may be possible when the target of $m_1$ is below that of
$m_2$ (e.g., when $|m_1| < m_2$ with $m_1 \le 0$), and then the SS is
preferred. The condition $|m_1| \le m_2$ is checked by `compute()`, so that
`dblm1` and `dblm2` can be set in any order. Line 7 is a noise reduction,
meant for oracles that do not deliver the accuracy they promise, which shows
in a "too negative" aggregate error. In the primal proximal MP solved with
an error $\epsilon$ (the gap of its `:Solver` plus the excess of the model
over the value it gives), $\sigma^*$ may be as low as $-\max \{ \| z^* \|
\sqrt{2 t \epsilon} , \epsilon + (t/2) \| z^* \|^2 \}$ with exact oracles,
and line 7 tests $\sigma^* + \max \{ 2 , 1/m_3 \} \epsilon$, which the error
of the MP alone cannot make hold (since SMS++ 0.9.0; before, $\sigma^*$,
which could raise $t$ for a fault of the MP); with the other stabilizations
$\sigma^*$ is tested as it is.
A NS is taken before all the components are evaluated only if the target of
$m_1$ is above the model at the trial point (since SMS++ 0.9.0), which
$v^* < 0$ ensures: with an inexact oracle a negative $\sigma^*$ within the
accuracy may give $v^* \geq 0$, and then all the components are evaluated
and, if the MP does not change, the noise reduction increases $t$.

*Management of t.* The rules for $t$ come in three layers, set by
`inttSPar1` and `dbltSPar3`. These are (i) a long-term strategy, chosen by bits 2
and 3 of `inttSPar1` (the default 12 selects the "balancing" one), (ii) the
counters `intMnSSC` and `intMnNSC`, i.e., $t$ may grow only after more than
`intMnSSC` consecutive SS, and shrink only after more than `intMnNSC`
consecutive NS, with the same $t$, by factors in given ranges and within
[`dbltMinor`, `dbltMaior`] (save for a positive `dbltEmpty`, below), and (iii)
the heuristics that pick the new value out of the data of the current
iteration (with no heuristic, the factor is the one of its range closest to
1, i.e., `dblmnIncr` or `dblmnDecr`). With $|$`dbltSPar3`$| > 1$ (0 by
default, as any value in $[-1, 1]$) the heuristics may change $t$ even where
the other two layers keep it: in $[t /$ `dbltSPar3` $, t \cdot$
`dbltSPar3`$]$ when it is positive (hence also a
decrease at a SS and an increase at a NS), and only upwards at a SS and
downwards at a NS, by a factor up to $-$`dbltSPar3`, when it is negative.

Until a point at which $f$ is finite is known (the starting point may be out
of $X$ or of the domain of $f$), the values of the components are measured
from the reference value 0 instead of $f_k(\bar x)$, so that the
linearization errors may be negative; the first trial point at which $f$ is
finite becomes the center (a SS), and from then on the errors are taken at
the center, the reference being $f_k(\bar x)$. While some component has no
subgradient yet (a vertical linearization,
which only cuts its domain, does not count), $t$ is `dbltEmpty`, and it goes
back to its previous value as soon as every hard component has one. Within a
sequence of NS this can only happen again if all the diagonal rows of some
component are removed, e.g., when the lower bounds take all its mass ($r = 1$,
or $\gamma_k = \lambda$), and each restoration of the previous value may then
be an increase of $t$. With the proximal term, alone or with the level, the
same $t$ is used by a later call of `compute()` as long as the value at the
stability center is not known, if the
`Modification`s since the previous call that have changed it have also removed
items from the bundle (e.g., a `GlobalPoolRemoved` of a `LagBFunction` whose
inner `Block` has lost part of its feasible region, with `shift()`
$\pm\infty$ or NaN): the first point at which $f$ is finite becomes the
center whatever its value, and with the $t$ of the previous call and a model
that has lost some of its linearizations that point may be very far. A model
that has kept all its items, only changed by the `Modification`s (e.g., the
costs of the inner `Block` of a `LagBFunction`), keeps its $t$, with which
its MP is much better conditioned than with `dbltMinor` (since SMS++ 0.9.0;
before, a
`GlobalPoolRemoved` with `shift()` NaN emptied the bundle of its component
instead, while only the linearizations it names leave it now, whatever the
`shift()`). The
default 0 means `dbltMinor`; a positive value is used up to `dbltMaior`, also
below `dbltMinor` (whence the exception above), and a negative one leaves $t$
as it is, so that the first step is one of the current $t$, which may be
preferable when the starting point is known to be poor. With the default, the
MP gives the point of the domain closest to the
stability center even when the 0-th component is not null, as in a Lagrangian
dual whose relaxed rows have a right-hand side (since SMS++ 0.9.0 this is done
for each component, while before it was done only when none of them had a
subgradient). An MP found empty with that $t$ may only be badly scaled, when
vertical linearizations of a far point cut it (cf. the failures of the MP,
below).

The values of `dbltInit`, `dbltMinor`, `dbltMaior`, `dbltEmpty` and
`dbltStar` are absolute, and they are right only for $f$ and $x$ of order
one: under $f \to a f$ and $x \to b x$ the MP is the same problem only if
$t \to (b^2 / a) \, t$, which the factors of the $t$-strategies respect and
these five numbers do not (hence, e.g., the runs of a Lagrangian dual with
costs of the order of $10^8$ need a smaller `dbltMinor`). With bit 0 of
`intTScale` (since SMS++ 0.9.0) they are multiplied by a reference value
$t_{ref}$, computed at the first MP in which every hard component has a
diagonal linearization: $t_{ref} = (f(\bar x) - LB) / \| \hat g \|^2$ (the
step of [Polyak 1969](Z-bibliography.md#ref-polyak1969)) with bit 1 and a
valid lower bound $LB$, and otherwise $\| \bar x \| / \| \hat g \|$, or $|
f(\bar x) | / \| \hat g \|^2$ with bit 2 or when $\bar x = 0$, where $\hat
g$ is the sum of the gradient of the 0-th component and of the diagonal
linearization of each hard component with the smallest error. All of them
scale as $b^2 / a$, and the method is then the same at every scale, up to
the "1" of $\max \{ |f(\bar x)| , 1 \}$ in $\varepsilon$. With bit 3, $t^*$
is `dbltStar` times the largest $t$ that has given a SS in the call (the
current $t$ before the first one), which makes the stopping test scale free
by itself: if $f$ has quadratic growth with modulus $\mu$ and $\mu t^* > 1$,
the test certifies $f(\bar x) - f_* \le \varepsilon \mu t^* / (\mu t^* -
1)$, and $\mu$ scales as $a / b^2$. $t_{ref}$ is computed once when $t$
starts (first call, resets) or, with bit 4, at each call; when it changes,
$t$ is multiplied by the ratio of the new value to the old one. As it
changes a finite number of times in a call, the bounds on $t$ of [Theorem
19.1](19-nondifferentiable.md#thm-19-1) still hold. The formulae of the
stopping test and of the $t$-strategies are those of the theory, and they are
not changed to get around a numerical difficulty of an instance: the method
is fitted to the problem through the tolerances and the parameters above,
and a case that falls outside the assumptions of the theory is a limit of the
method, to be stated in the documentation and respected by the tests.

In the doubly stabilized mode each SS sets $t \leftarrow t (1 + \mu)$, with
$\mu$ the multiplier of the level constraint, as in the update of the
proximal parameter of [de Oliveira and Solodov
2016](Z-bibliography.md#ref-deoliveira2016) (Algorithm 2.4); hence, the
values $t (1 + \mu)$ are the proximal parameters implicitly chosen by the
level (cf. the mass of the MP in [§19.2](19-nondifferentiable.md#sec-19-2)).
This update, within [`dbltMinor`, `dbltMaior`], overrides at a SS the
heuristics, the counter `intMnSSC` and the endgame rule below. With `intTDisc`
$k > 0$, the first $k$ iterations of each call are
doubly stabilized and serve to discover $t$. After them the level row is
switched off, $t$ is set to the geometric mean of the last 5 values of $t (1
+ \mu)$, and the method goes on as a proximal one (both the geometric mean
and the switch are our construction). The default 0 keeps the doubly
stabilized method throughout.

In the level stabilization the level is $f(\bar x) - \Delta$, and an empty
level set makes it a valid lower bound. When a lower bound $LB$ is known,
$\Delta = (1 - m_l)( f(\bar x) - LB )$, with $m_l$ = `dblLStabM` (0.5 by
default). After more than `intMnNSC` consecutive NS $\Delta$ is multiplied by
$m_l$ (in the doubly stabilized mode only if the multiplier of the level row
exceeds $10^{-8}$), and after more than `intMnSSC` consecutive SS, with a
known $LB$, it is capped at $(1 - m_l)$ times the new gap. Otherwise $\Delta$
is exogenous. It starts from the decrease
predicted by a proximal MP with the level row off (under the pure level
stabilization the MP keeps this proximal objective until a level is set),
which is solved again whenever a change of the function resets the level,
at the first iteration of the next call as well (since SMS++ 0.9.0), or
from `dblLStabDlt` $\cdot
\max \{ |f(\bar x)| , 1 \}$ (`dblLStabDlt` is 0.1 by default) when this is
not positive; in the doubly stabilized mode the latter is also a minimum of
the former. Under the pure level stabilization, while no lower bound is
known, it is then multiplied by `dblLStabIncr` (2 by default) when the gate of
`intMnSSC` opens, the last SS has decreased $f$ by at least $\Delta /$
`dblLStabIncr` and the model is accurate, i.e., $( f(x) - \check f(x) ) /
\max \{ |\check f(x)| , 1 \} \le$ `dblLStabSmall` ($10^{-2}$ by default,
$\check f$ being the cutting-plane model). The pure level stabilization also
has a device against stagnation, of our construction. After $\max \{ 3 ,$
`intMnNSC` $\}$ steps in which both the direction of the MP and the change of
$f$ are tiny w.r.t. the open gap $D^*_{t^*}(z^*) + \sigma^*$, with no sizable
change of $f$ in between, $\Delta$ is multiplied by `dblLStabIncr`$^2$, since
on the cycling cases that motivate the device one ordinary increase is at
once undone by the NS rule. When a lower bound given with the function leaves
the gap $g$, $\Delta$ is then kept within $[$`dblLStabDlt`$\cdot g , (1 - m_l)
g]$; otherwise a lower bound found by the method is dropped as a target, and
$\Delta$ is kept at least `dblLStabDlt` $\cdot \max \{ |f(\bar x)| , 1 \}$.
Furthermore, with the pure level stabilization a NS after which the MP is
unchanged, and the multiplier of the level row is at most 1, multiplies
$\Delta$ by `dblLStabIncr` instead of shortening it (a level noise
reduction, capped at the gap when a lower bound is known), and
`intMaxLevelNR` (5 by default) consecutive ones stop the method with
`kLowPrecision`. With $\lambda$ fixed to 1, when no level changes the MP (see
[§19.2](19-nondifferentiable.md#sec-19-2)), such a NS is instead followed by
the noise reduction that increases $t$ (since SMS++ 0.9.0), since the level
one would give back the same iterates until `intMaxLevelNR` stops the method;
with an inexact oracle this happens when the target of $m_1$ is below the
model at the trial point, i.e., $v^* \ge 0$ because of a negative $\sigma^*$.

Bits 0 and 1 of `inttSPar1` turn the heuristics on at a SS
and at a NS, bits 6-7 and 8-9 choose which one is used at each, and bit
10 replaces both choices with a fifth one. Let $d^* = -t z^*$, $g$ be the
new subgradient, $\alpha$ its linearization error at $\bar x$ and
$\Delta f = f(\bar x + d^*) - f(\bar x)$ (its lower estimate when not
all components have been evaluated). The first three heuristics fit a
quadratic $m(\tau)$ to some of the data $m'(0) = -\| z^* \|^2$,
$m(t) = \Delta f$ and $m'(t) = \langle g , d^* \rangle / t$, together
with a value at 0, and return its minimizer: $t_1$ uses $m(0) =
-\sigma^*$, $m'(0)$ and $m(t)$, $t_2$ uses $m(0) = 0$, $m(t)$ (in the
form $\langle g , d^* \rangle - \alpha$, which equals $\Delta f$ when the
oracle is exact) and $m'(t)$, and $t_3$ uses $m'(0)$ and $m'(t)$ only,
which fix the minimizer whatever the values of $m$ are, i.e.,
$$
t_1 = \frac{ t^2 \| z^* \|^2 }{ 2 ( \Delta f + t \| z^* \|^2 +
      \sigma^* ) } , \qquad
t_2 = t \, \frac{ 2 \alpha - \langle g , d^* \rangle }{ 2 \alpha } ,
      \qquad t_3 = \frac{ t \| z^* \|^2 }{ \langle g , d^* \rangle / t + \| z^*
      \|^2 }
$$
(our construction; when the quadratic is not convex, the result is
`dbltMaior` or `dbltMinor` according to the sign of its slope). The
fourth is the reversal form of the poorman's quasi-Newton update, $t_4 =
t + \langle g - z^* , d^* \rangle / \| g - z^* \|^2$, meant for a SS
([Lemaréchal and Sagastizábal
1997](Z-bibliography.md#ref-lemarechal1997), [Rey and Sagastizábal
2002](Z-bibliography.md#ref-rey2002)). The fifth (bit 10), also our
construction, multiplies $t$ by $e^{-\beta c}$, with $\beta$ =
`dbltSPar4` (0.3 by default) and $c$ the cosine of the angle between $g$
and the step. In fact,
$f(\bar x + d) - f(\bar x) \le \langle g , d \rangle$ by convexity,
while along the path $d(t)$ of the proximal MP the derivative of
$f(\bar x + d(t))$ is about $\langle g , d \rangle / t$;
hence, a negative $c$ suggests that a larger $t$ would have done better,
and a positive one that a smaller $t$ would. Any value proposed by a
heuristic then goes through the long-term strategy and the factors
`dblmxIncr`, `dblmnIncr` (10 and 1.5, the range of an increase) and
`dblmxDecr`, `dblmnDecr` (0.1 and 0.66, that of a decrease). No
heuristic is used with the level and the trust region stabilizations,
nor at a SS of the doubly stabilized one. The norm of $z^*$ in the
heuristics is the Euclidean one, whatever the norm `intWZNorm` chooses
for the stopping test, and $\alpha$ is summed over the components
evaluated in the iteration only.

Bit 11 (+2048) of `inttSPar1` replaces, at a NS, the heuristic and the
range of a decrease with the proximity control of [Kiwiel
1990](Z-bibliography.md#ref-kiwiel1990) (since SMS++ 0.9.0). When the
counter `intMnNSC` and the long-term strategy allow a decrease, $t$ is
decreased only if the new linearizations are far from the model at
$\bar x$, i.e., $\sum_{k \in E} \alpha_k > c \, (-v^*)$, with $E$ the
hard components evaluated in the iteration, $\alpha_k$ the linearization
error at $\bar x$ of the first new subgradient of component $k$ and $c$ =
`dbltSPar5` (1 by default); otherwise the NS is due to the model rather
than to the length of the step, $t$ is kept, and the counter is not reset,
so that the next NS tests again. A NS declared from the pools with no oracle
call (bit 1 of `intPoolSep`, below) has no new linearization, and it keeps
$t$ as well. When some component has not been
evaluated the sum is a lower bound on the error of the whole new
linearization, and the test is only stricter. When the test holds, the new
$t$ is the minimizer of the quadratic in the fraction of the step with
value 0 and slope $v^*$ at 0 and value $\Delta f$ at 1, i.e., $t_K = t
(-v^*) / (2 (\Delta f - v^*))$, taken in $[t \cdot$ `dblmxDecr` $, t]$
(Kiwiel's $[t / 10 , t]$ with the default 0.1); hence, $t$ never increases
at a NS, as [Theorem 19.1](19-nondifferentiable.md#thm-19-1) asks.
Kiwiel's test is $\alpha > \max \{ \varepsilon_v , -10 v^* \}$, with
$\varepsilon_v$ a running estimate of the variation of $f$ that depends on
the scale of the variables, which we leave out.

The long-term strategies use the estimate $\varepsilon_U = (\sigma^* +
D^*_{|t^*|}(z^*)) / \max \{ |f(\bar x)| , 1 \}$ of the relative gap,
where $D^*_t(z) = \frac{t}{2} \| z \|_2^2$ under the proximal and the doubly
stabilized stabilizations, $t \| z \|_1$ under the trust region and 0 with
no stabilization; the stopping test with $t^*$ is $\varepsilon_U \le$
`dblRelAcc` when the relative accuracy is the binding one. The "soft"
one (bits 2-3 equal to 1) inhibits the decreases of $t$ at a NS whose
predicted decrease is "small", i.e., $|v^*| \le$ `dbltSPar2` $\cdot
\varepsilon_U \, \varepsilon$, with $\varepsilon$ the accuracy of the
stopping test. The "hard" one (2) does the same at a NS. Furthermore,
when $|v^*| \le$ `dbltSPar2` $\cdot \varepsilon_U \max \{ |f(\bar x)| ,
1 \}$ (i.e., $|v^*|$ is below `dbltSPar2` times the estimated gap
$\sigma^* + D^*_{t^*}(z^*)$), before the trial point is formed it sets $t$
to the value at which the sensitivity analysis of the MP predicts $|v^*|$
to reach that threshold (but not above $t^*$, and only with `dbltStar` $> 0$),
and it solves the MP again.
Instead, the
"balancing" one (3, the default) inhibits the increases at a SS when
$D^*_{t^*}(z^*) \le$ `dbltSPar2` $\cdot \sigma^*$, unless 10 consecutive SS
have been done, and the decreases at a NS when `dbltSPar2` $\cdot
D^*_{t^*}(z^*) \ge |\sigma^*|$ (`dbltSPar2` is $10^{-3}$ by default). Bit 4
adds the "endgame" rule, which decreases $t$ regardless of the other rules
when $D^*_{t^*}(z^*)$ is below a tenth of the accuracy $\varepsilon$ of the
stopping test (with no guarantee, especially when the oracle generates its
variables dynamically); bit 5 is reserved.

Under the trust region $t$ is the radius of the box, and it only changes by
the significant increases and decreases above; a SS whose $d^*$ does not reach
a side of the box does not count towards
`intMnSSC`, since a larger box would not have changed it. As long as no point
of the domain is known the bundle only has vertical linearizations, and the
MP, a linear program, gives a vertex of the box they leave rather than the
point closest to $\bar x$: each MP then starts from `dbltMinor`, and the box
is enlarged by `dblmxIncr` only as long as the MP is empty. If the radius
reaches `dbltMaior` with the MP still empty, the MP is solved once without the
box: if it is empty again, so is the domain; otherwise the domain is only far
from $\bar x$, and the box is enlarged past `dbltMaior` (the step of the MP
without the box is never used). For the same reason, the vertical
linearizations are never removed from the bundle under the trust region and
with no stabilization.

*Management of the bundle.* At most `intBPar2` linearizations are kept
per component (at least 2, the value 2 forcing an aggregation at each
iteration), between `intBPar4` and `intBPar3` new ones are fetched
from it at each evaluation, and those unused in the last `intBPar1` MPs
are removed; with no stabilization and no finite trust region, though, those
that have left the base since the value of the MP last rose (by more than the
accuracy) are kept nonetheless, since the MP may then have many optimal
solutions and those out of base are what prevents it from giving again the
points already cut away. However, the maximum number actually requested may grow with the
accuracy, unless `intBPar6` is 0 (the default), which keeps it at
`intBPar3`. Let $\rho =$ `dblRelAcc` $/ \varepsilon_U < 1$ be the ratio
between the required and the estimated relative gap, $\beta$ =
`dblBPar5` (30 by default) and $b$ = `intBPar4` if $\beta > 0$,
`intBPar3` otherwise. The number is then $b + [\beta \rho]$, $b + [\beta
\sqrt\rho]$ or $b + [\beta / \log_{10}(1 / \rho)]$ for `intBPar6` 2, 3
and 4 (only when the upper estimate of $f$ at the current point is finite),
and $b$ changed by one every $\max \{ [|\beta|] , 1 \}$ iterations for 1,
always truncated and clipped to $[$`intBPar4`$,$ `intBPar3`$]$; nothing
changes with $\beta = 0$. These are
heuristic rules of our own, which with $\beta > 0$ request few
linearizations early, when the model is usually far from $f$ anyway, and more
of them near the optimum. The "extra" linearizations, i.e., those beyond the first
one of an evaluation (e.g., the
$\varepsilon$-optimal solutions that a `Solver` gives with `intMaxSol`
$> 1$), are removed after `intXtrLife` MPs in which they are unused,
when this is positive, instead of `intBPar1` ones. Also, with `intXtrOnNS` 1
more than `intBPar4` of them are requested only at the evaluations that
follow a NS, i.e., when the model has been found inaccurate. A component
whose `Solver` stops at one of its limits before reaching the required
accuracy is evaluated again, at most `intMaxNrEvls` times per iteration
(2 by default).

The bundle does not store the linearizations: it refers to those in the
global pool of each component ([§13.2](13-function-family.md#sec-13-2)). A
new linearization takes a free slot of the pool if there is one, and
otherwise one held by a linearization that is in the pool but not in the
bundle. When the bundle of the component is full, the row to be freed is
chosen before the new row is inserted, and it is the one that has been out of
the optimal base for the longest time, a diagonal row before a vertical one,
ties being broken by the largest linearization error (for a vertical row, by
the largest distance $\alpha_h / \| g_h \|$ of $\bar x$ from its boundary,
which does not change with the scale of $g_h$); failing that, a row of the
base is freed and its multiplier passed to an aggregate linearization (a
vertical row of the base being freed only when there are not two diagonal
ones, one to free and one to receive the aggregate, since its multiplier is
then lost from the dual solution). A diagonal aggregate takes the place of
the previous diagonal aggregate of the component, if that row has not been
freed since, and otherwise that of a row of the combination other than the
one freed. If the combination has a single row (up to the tolerance of the
`:Solver` of the MP), that row is kept as the aggregate of the iteration, and
if it is the one chosen another row of the base is freed in its place, by the
same rule (a diagonal one first); if no other row of the base exists, no row
is freed, which, as below, ends `compute()` with `kError` if the new row is
the first one of the iteration and discards it otherwise. A later new row of the same iteration may find no row to
free (e.g., when all the rows of the bundle have entered it in the
iteration); it is then discarded, together with the further rows that the
oracle has for the component in the iteration, and the method goes on, since
`compute()` stops with `kError` only if this happens to the first one.
The parameter `intVrtMng` (since SMS++ 0.9.0) says how the vertical rows
are treated: with 0, the default, as described above; with 1 they are never
removed for their age, under any stabilization (as under the trust region
and with no stabilization anyway), but they may still be freed and aggregated when the bundle is full;
with 2 they are never removed, freed nor aggregated, i.e., they stay in the
bundle as long as their component, and a full bundle with no diagonal row
to free ends `compute()` with `kError`. A vertical row that leaves the
bundle may well be generated again later, the oracle having no memory of
it, and a bundle full of vertical rows leaves no room for the diagonal ones
that make the model; `intVrtMng` 2 shows whether either happens. With
`intLogVerb` $\geq 1$ the summary of a `compute()` that has met a vertical
row or a full bundle says (since SMS++ 0.9.0) how many vertical rows have
been generated, how many of them are equal to one that has left the bundle
(each row gone matching one new row at most), how many have been removed
(for age, or to save a failed MP), freed, deleted by their component (a
`Modification` or a reset of the bundle) and aggregated, the largest share
of the slots they have held, how often a bundle has been full and in how
many components, and the longest run of NSs with the vertical rows among
the rows it has generated; `get_vertical_stats()` returns the same counts.
The aggregate given back to the component is the combination of
its diagonal rows divided by their mass, i.e., by $\lambda - \gamma_k$ up to
the accuracy of the `:Solver` of the MP, or, when these have no mass, that of
its vertical rows divided by theirs
(`MasterProblemBlock::get_aggregate_combination()`,
[§19.2](19-nondifferentiable.md#sec-19-2)), and the MP receives the same row,
read back from the global pool. The combination that a caller reads instead
([§19.1](19-nondifferentiable.md#sec-19-1)) divides the multipliers of all the
rows of the component by the mass of the diagonal ones, $\lambda - \gamma_k$
(since SMS++ 0.9.0), so that the diagonal coefficients are convex and the
vertical ones conic on the same scale, the lower bounds being left out; next to
the aggregate of the iteration it is the aggregate with coefficient 1 and the
vertical rows of the base with those coefficients. The primal solutions
recovered from it are not reliable with the doubly stabilized MP.
`has_dual_solution()` returns `false` when a linearization with a positive
multiplier has left the global pool of its component, whose primal information
the caller could no longer retrieve, and when no diagonal linearization of a
hard component has a positive multiplier (since SMS++ 0.9.0), i.e., when only
vertical rows or the lower bounds are in the base, as also after a failed MP:
there is then no point to combine.

Finally, bits 0-1 of `intBPar7` choose how
`BundleSolver` treats the global pool of each component, which other
`Solver`s attached to the same function may share. With 0 it overwrites
a slot only when the pool is full, oldest first, while with 1 a
linearization removed from the bundle stays in the pool as a free slot
that `BundleSolver` may reuse. The value 2, which the Doxygen describes as
an immediate deletion that spares the copies of stronger linearizations,
is at present handled as 1. With 3, the default, a linearization removed
from the bundle is deleted from the pool at once, and a stronger copy of
a linearization (same linear part, larger constant) replaces it in the
pool as well as in the bundle. This frees the memory of the
linearizations, and it is appropriate when `BundleSolver` is the only
user of the pool. Bit 2 (+4) inserts in the bundle at once a linearization
that another `Solver` has added to the pool (with 0 the `Modification` is
ignored, save that with bits 0-1 below 3 the linearization is then left
untouched as long as possible), and bit 3 (+8) inserts in the bundle all the
linearizations found in the pool of a component when this is added.
With `intPoolSep` $\neq 0$ (since SMS++ 0.9.0) the linearizations removed
from the bundle stay in the pool whatever `intBPar7` says (2 and 3 then act
as 0), and before any oracle is called the pool is separated at the trial
point $x$: for each hard component $k$, the largest of these rows at $x$,
say $\ell_k(x)$, enters the bundle if $\ell_k(x) - \check f_k(x) > \tau \mu
/ h$, with $\check f_k(x)$ the model value, $\mu$ the distance of the lower
estimate of $f(x)$ from the NS target, $\tau$ = `dblPoolSepTol` (0.5 by
default) and $h$ the number of hard components, and the lower estimate of
$f_k(x)$ becomes $\ell_k(x)$; a violated vertical row enters as well. The
rows are read back from the pool by name, which gives the linearization that
was stored there whatever the component computed afterwards (cf.
[§14.3](14-lag-benders-bfunction.md#sec-14-3) for `BendersBFunction`). Every
row of a pool is a linearization the oracle has computed at some earlier
point, so this is the NS test of the incremental method with a lower oracle,
and since rows only enter the bundle the $\beta$-strategy stays monotone.
Bit 1 (+2) declares the NS with no oracle call when the rows that have
entered prove it (or a vertical one has entered), as the "insubstantial
iterations" of [Wolf et al. 2014](Z-bibliography.md#ref-wolf2014) do, and
bit 2 (+4) values a group by the pools of its members, i.e., by the sum of
the largest linearization of each member, which is a linearization of the
group at least as large as each of its rows. With
`dblCmpAggr` $= \xi \in (0, 1]$, the $K_H$ hard components are summed into $G
= \min \{ K_H , [1 / \xi] \}$ groups, with $G \ge 1$ and $1 / \xi$ rounded to
the nearest integer (halves upwards), as equal in size as the rounding allows,
each a `C05SumFunction` ([§13.5](13-function-family.md#sec-13-5)), which
receives the tightest of the absolute accuracies (`dblAbsAcc`, `dblAAccLin`,
`dblAAccMlt`) of its members, the last one at most $10^{-7}$ as for a
single component (since SMS++ 0.9.0; before, the groups kept the default
accuracies of `C05SumFunction`); thus, $\xi$
is about the fraction of the hard components in a group, any $\xi \le 1 / (K_H
- 1/2)$ giving $G = K_H$, i.e., the disaggregate model, and any $\xi > 2/3$
giving $G = 1$. This gives a smaller MP and a coarser model (i.e., typically
cheaper iterations, but more of them). With `intCmpAggrRule` 0 the components
are assigned to the groups at random (with the seed `intCmpAggrSeed`, 42 by
default), and with 1 by the norm of their linearization at the starting point,
so as to group components of similar scale. With 2 and 3 they are grouped by
their sets of active variables, so that the components of a group share
as many or as few variables as possible. These are bits 0 and 1 of
`intCmpAggrRule`; bit 2 (+4, since SMS++ 0.9.0) has the absolute accuracies
of each group shared among its members in equal parts instead of in
proportion to their values (`C05SumFunction::set_equal_shares()`). The
grouping is done once, when the `Block` is set. A group asked for more than one row per evaluation queries
each member for one more linearization, and its next row is the sum of the
new row of each member that has one and of the current row of the others;
when no member has anything new, each further row is the sum of one
linearization per member, drawn at random among those it stores (the vertical
ones excluded), with a generator per group seeded by `intCmpAggrSeed` plus
the position of the group, and without repeating a sum within an evaluation;
10 draws in a row that only give sums already given end the request. A member
that gives no diagonal linearization at a point, as a convex `C05Function` may
do at its minimum, takes part in the diagonal row of the group with the
horizontal linearization at its finite global lower bound; one that knows no
finite bound leaves the group with no diagonal row at that point, and none is
given. A group
is the `Observer` of its members, and it reports a `Modification` of a member
as its own before passing it on to the former observer of the member, and
`BundleSolver`, which may observe both, drops the copy of the member.
An absolute accuracy asked of a group (`dblAbsAcc`, `dblAAccLin`,
`dblAAccMlt`) is shared among its $|J|$ members in proportion to the absolute
values of their last evaluation, each share being raised to at least $1 /
(10 |J|)$ before the shares are normalized to sum to 1 (the normalization
prevails, and a share may end below that floor, but not below $1 / (11 |J|)$,
since the floors add at most $1/10$ to the sum); equal shares are used
until every member has been evaluated, and whenever one of the values is not
finite or all of them are 0. A relative accuracy is passed to each member as
it is. The time limit `dblMaxTime` is not divided among the members but
cascaded: a member evaluated after others is given what they have left, and
the members evaluated together on different threads are each given all that
is left, which they spend together. A member with a `dblMaxTime` of its own
keeps the smaller of the two during the evaluation, and has its own back when
`compute()` of the sum ends, also with an exception (since SMS++ 0.9.0).

*Form of the master problem.* With `intMPV2Form` 0, the default, the
MP is in the displacement form, i.e., in the variable $d = x - \bar x$,
where a cut with subgradient $g_i$ and linearization error $\alpha_i$
at $\bar x$ reads $v \ge \langle g_i , d \rangle - \alpha_i$; its
constants are close to 0 at the cuts that matter, but they shift at each
move of $\bar x$. With 1 the MP is in the iterate form, in the variable
$x$, where the same cut reads $v \ge \langle g_i , x \rangle +
f(\bar x) - \alpha_i - \langle g_i , \bar x \rangle$ and its constant does not
depend on $\bar x$. Clearly, the two problems are equivalent, and the iterate
form is required by `intIntVars` 1. The primal MP is written in either form as
it is, with the bound and the level not shifted, and in the iterate form its
rows are the cuts $f_k(x) \ge \langle g_i , x \rangle + a_i$ as the oracle has
produced them, which is the representation of a `PolyhedralFunction`
([§13.5](13-function-family.md#sec-13-5)); the constant $\| \bar x \|^2 / (2
t)$ of the expanded proximal term $\| x - \bar x \|^2 / (2 t)$ does not affect
the minimizer, and it is left out of the `Objective`, mattering only when the
value of the MP is needed. The dual MP is instead written at a reference point
$x_{ref}$, i.e., in the variable $y = x - x_{ref}$, with the value of each
hard component measured from $f_k(\bar x)$ (rather than from $f_k(x_{ref})$,
which need not be known): a cut then reads $\tilde v_k \ge \langle g_i , y
\rangle - ( f_k(\bar x) - a_i - \langle g_i , x_{ref} \rangle )$, a vertical
one $0 \ge \langle g_h , y \rangle + a_h + \langle g_h , x_{ref} \rangle$, the
box $L - x_{ref} \le y \le U - x_{ref}$ (and similarly the rows of $X$), the
bound of component $k$ $\tilde v_k \ge LB_k - f_k(\bar x)$, and the
stabilizing term $D_t( y - ( \bar x - x_{ref} ) )$. The objectives of the
duals of these problems differ by a constant, and hence all of them have the
same optimal solutions and multipliers; the displacement form is $x_{ref} =
\bar x$, and the iterate one is $x_{ref} = 0$, whose diagonal rows are stored
with the constants $f_k(\bar x) - a_i$ and its vertical ones with the raw
$a_h$. When the center moves from $\bar x$ to $\bar x'$, the dual MP in the
iterate form changes (i) the constant of every diagonal row and the term
$f_k(\bar x) - LB_k$ of the multiplier $\gamma_k$ of the bound, for each hard
component $k$, all by the same $f_k(\bar x') - f_k(\bar x)$, (ii) the global
bound and the level, by the opposite of the sum of these changes, and (iii)
the coefficient $\bar x$ of $z$; the vertical rows, the box (save the sides of
the trust region, which move with $\bar x$ in both forms), the rows of $X$ and
the easy components are not touched. Thus, no product $\langle g_i , \bar x'
- \bar x \rangle$ is computed, although a SS still changes one constant per
row besides the objective. In the displacement form, instead, every constant
is shifted by the move, and so are the coefficients $L - \bar x$ and $U -
\bar x$ of the multipliers of the box and those of the multipliers of the rows
of $X$. In the displacement form of the
dual MP, `dblMPXRefTol` $> 0$ (since SMS++ 0.9.0) writes the cuts at a
reference point $x_{ref}$ that follows $\bar x$ only when $\| \bar x -
x_{ref} \|_\infty$ exceeds it. The rest of the shift goes in the
linear term $s \langle \bar x - x_{ref} , z \rangle$ on $z$ ($s = -1$
for a convex function and $1$ for a concave one). Thus, the MP does not
change, and a move of $\bar x$ then needs no per-cut product, at the
cost of larger constants. This only holds, however, while the 0-th
component has no linear part, since the MP has no place for the term
that this would add on the mass of the lower model, and $x_{ref}$ then
follows $\bar x$ at each move. Also, the dual MP of the trust region has
$z$ fixed to 0, and there the parameter is always taken as 0. At a move of
the reference the constants of the rows are shifted, e.g., $\alpha_i' =
\alpha_i + f(\bar x') - f(\bar x) - \langle g_i , \bar x' - \bar x
\rangle$, by one `Modification` per component (since SMS++ 0.9.0), and
the roundings of these shifts add up over the moves; `intMPAlphaRef` $=
r > 0$ (since SMS++ 0.9.0) recomputes them instead at every $r$-th move
from the raw constants of the cuts, $\alpha_i = f(\bar x) - a_i -
\langle g_i , \bar x \rangle$ for the cut $f(x) \ge \langle g_i , x
\rangle + a_i$, with a compensated scalar product and sum ([Ogita et al.
2005](Z-bibliography.md#ref-ogita2005)), so that the error is that of the
result alone. With `intMPFixQuad` 1 (since
SMS++ 0.9.0), or with `MasterProblemBlock::set_fixed_curvature()` for
any other user of the MP, the dual MP of the proximal stabilization has
$z' = \sqrt t \, z$ in place of $z$; hence, the term $(t / 2) \| z \|^2$
becomes $\frac12 \| z' \|^2$, and $t$ moves into the coefficients $1 /
\sqrt t$ of $z'$ in the rows. The problem, its optimal value and the dual
values of its rows do not change; however, a `Solver` that drops its
basis when the quadratic part of the objective changes (as Gurobi does)
can then re-optimize from it after each change of $t$; any other form of the
MP ignores the setting. Finally, `intMPHScaling` (1 by default) scales
the rows of the `PolyhedralFunctionBlock` of each hard component. With
bit 0 each row $\langle a_i , x \rangle + b_i$ is multiplied by $1 /
\sqrt{ \max \{ 1 , \| a_i \|_\infty , |b_i| \} }$. With bit 1 the
epigraph variable is multiplied by one factor, given by the same formula
on the median of these measures over the rows (and recomputed only when
the median moves by more than two orders of magnitude). Both scalings are our
construction and leave the problem unchanged; the first typically has no
measurable cost on well-conditioned instances, while it can rescue those
whose rows differ by orders of magnitude. The constant $b_i$ is the one the MP
stores, vertical rows are scaled in the same way, and the multipliers that the
`:Solver` gives for the scaled rows are multiplied by the factors to recover
the $\theta_i$; the median, rather than the maximum, keeps a single row with a
huge constant from pushing all the others below the tolerances of the
`:Solver`. With no stabilization (`intMPStbl` 3), $t$ and all that moves it
have no effect, $D^*_t$ is 0, and an unbounded MP ends the call with `kError`.
BundleSolver 1.0 chose the solver of its MP by the bit-wise parameter
`MPName` (bit 0 the QP solver of [Frangioni
1996](Z-bibliography.md#ref-frangioni1996) or the OSI interface, bit 1 the
solver behind the latter, bit 2 the boxstep or the quadratic stabilization of
the OSI MP); in SMS++ the `:Solver` of the `MasterProblemBlock` is chosen by
`strMPBSolverCfg`, and the boxstep is the trust region of `intMPStbl` 4, with
either form of the MP.

*Accuracy of the master problem.* Before each MP its `:Solver` is given,
as `dblAbsAcc`, the fraction $\chi = \min \{$ `dblMPAcc` $, 0.9 \}$
(`dblMPAcc` is 0.5 by default, since SMS++ 0.9.0) of the accuracy
$\varepsilon$ of the stopping test, unless it has a tighter one
already, so that its configuration (`strMPBSolverCfg`) can ask for more and
not for less; its `dblRelAcc`, which is relative to the value of the MP and
not of $f$, is left as it is. With the proximal stabilization the error on
the value of the MP and the violation of its rows together must stay below
$\varepsilon$ for the method to stop with that accuracy, hence $\chi$
has to be smaller than 1 (a value of `dblMPAcc` above 0.9 is used as 0.9,
since SMS++ 0.9.0; before, the test below took it up to 1, which accepts an
answer $d^* = 0$ whose error is the whole $\Delta^*$); with the pure level stabilization the value of the
MP is a squared distance, and it is left to the `:Solver` unless $\lambda$ is
fixed to 1. The predicted decrease $v^*$ that the targets of the step, the
cutoffs of `intTrgtMng` and the test of the NS use is the value of the model
at the trial point, i.e., that of the rows and of the lower bounds there,
and not the one that the solution of the MP gives, which an inexact MP gets
wrong (since SMS++ 0.9.0): the `:Solver` of the MP gives it if it has it
(the trait `MasterProblemModelValueSolver`, which `BDMinQuadSolver` has),
and `MasterProblemBlock::get_model_values()` computes it otherwise. After
each MP, and before any component is computed, the error that has actually
been made is measured as the sum of the gap between the bounds of the
`:Solver` and of how much that value of the model is above the one of the
solution (in the dual form, where that excess already contains the gap, the
larger of the two) (since SMS++ 0.9.0). If it is more than $\chi$ times
$\Delta^*$,
or times $\varepsilon \min \{ 1 , t / |t^*| \}$ if this is larger, the
oracles may be unable to decide the step however accurate they are: then the
violation allowed to the rows (`dblFAccSol` of the `:Solver`, divided by 10
until the end of `compute()`), its `dblAbsAcc`, or both, according to where
the error comes from, are tightened and the same MP is solved again with the
same $t$; the pure level MP must also give at least $1 - \chi$ times
the decrease that the level asks for. The rest of the margin of the step is
left to the oracles (bit 3 of `intTrgtMng`), hence the larger $\chi$, the
cheaper the MP and the more accurate the oracles have to be. A step that is
not decided with an MP accurate enough, or whose `:Solver` cannot be made so
(e.g., $10^{-9}$ for the feasibility tolerance of Gurobi, or a tightening that
has not halved the error), calls for the noise reduction, and a final
`kLowPrecision` says in the log which of the two is inexact. With `dblMPAcc`
0 the accuracies of the `:Solver` are left as they are.

*Failures of the master problem.* A failure of the `:Solver` of the MP,
including a solution that it reports but cannot hand over, or hands over
infeasible (as may happen with `kLowPrecision`), is answered by removing rows
and solving the MP again: first the row of the cutoff $f_c$, if there is one,
then a row of the bundle, among the removable ones with a positive multiplier
if any, and otherwise among all the removable ones, the one with the highest
name. The rows of the current iteration (the new and the aggregate
linearizations) are removed only when no older row can be, and, if $t$ is at
`dbltEmpty`, only after the MP has been solved once more with the previous
$t$, since at so small a $t$ the stabilizing term may be negligible against
the data of the easy components; without them the model is still a model of
$f$. The recovery looks at the time limit as the main loop does. The `:Solver`
of the MP and the components are given the time that is left, unless their own
`dblMaxTime` is shorter, and have the latter back when `compute()` ends,
also with an exception, when the `BundleSolver` is given another `Block` and
when it is deleted (since SMS++ 0.9.0). A `:Solver`
may fail on the MP as a whole rather than on some of its rows (e.g., an
active-set one that cannot tell that the MP is empty): each removed row then
comes back with the next trial point, and the method gives up with `kError` as
soon as the MP has failed in more iterations, since the last SS or the start of
the call, than the rows the bundle can hold. In the doubly stabilized MP the
first answer to a failure is to solve it again without the level row, i.e.,
as the proximal MP, and an iteration in which this happens counts among those
in which the MP fails, although it removes no row (since SMS++ 0.9.0; before,
nothing bounded these iterations). Under the pure level
stabilization no row is dropped, since the failure may come from the
normalization of the level MP: the row of the cutoff is removed, if any, and
the iteration is restarted from a proximal MP with the same center and bundle
and $t$ = `dbltInit`, the level stabilization being reset (its lower bound
aside), at most twice while the MP does not change (the count starts over
whenever new rows enter the bundle, and at a SS), after which the method
stops with `kLowPrecision`. The same recovery answers two cases peculiar to
the pure level MP: a solution in which the level row has a null multiplier,
which gives no aggregate, and an aggregate error $\sigma^* < - \varepsilon$,
for which the noise reduction of line 7 is not used.

An empty or unbounded MP is not necessarily a failure. The vertical
linearizations, or the constraints of $X$, may make it empty, and an easy
component may make it unbounded (if its Lagrangian subproblem is infeasible,
i.e., $f_k \equiv - \infty$) or empty (if its subproblem is unbounded along a
direction that leaves the relaxed constraints unchanged, i.e., $f_k \equiv +
\infty$). These two cases depend neither on $\bar x$ nor on the bundle; hence,
the status is taken as the answer of the easy components only at the first MP
solved after they have changed, or when the MP is not stabilized. With $t$ at
`dbltEmpty` the MP is badly scaled, and an empty or unbounded status is
believed only if it persists when the MP is solved once more with the previous
$t$. At the other iterations an empty MP is taken as the answer of the domain,
and `compute()` returns `kInfeasible`, if the bundle has vertical
linearizations or $X$ has constraints, i.e., if something in the MP may cut
the whole space (under the trust region only after the enlargements of the box
and the solve without it described above). Any other empty or unbounded MP, as
well as one that follows a failure of the `:Solver` in the same iteration, is
taken as a numerical error in disguise, since some `:Solver`s report one of
these statuses after failing on numerical difficulties, and a row is removed;
the exception is an unbounded MP with no stabilization (or with the trust
region at an infinite radius) that is not the answer of the easy components,
which removing rows cannot bound, and on which the method stops with `kError`.
Under the level stabilization, whose MP cannot be unbounded, an empty MP is
first ascribed to the level, which is relaxed, and only if this does not help
to the domain, by the same rule.

<span id="tab-19-1"></span>**Table 19.1.** Main parameters of
`BundleSolver`, with their default values.

| Parameter | Default | Meaning |
|---|---|---|
| `intMPStbl` | 0 | stabilization: 0 proximal, 1 level, 2 doubly stabilized, 3 none, 4 trust region |
| `intMPPrimal` | 0 | 1 for the primal MP, 0 for the dual one |
| `strMPBSolverCfg` | empty | `BlockSolverConfig` of the `:Solver` of the MP |
| `intMPV2Form` | 0 | form of the MP: 0 displacement, 1 iterate |
| `intMPFixQuad` | 0 | 1 writes the proximal dual MP in $z' = \sqrt t \, z$ |
| `intMPHScaling` | 1 | bit-wise scaling of the hard components: bit 0 rows, bit 1 epigraph variable |
| `intMPSupports` | 0 | 1 keeps the rows of each hard component of the MP on its support, with the sparse multipliers; 0 on all the variables, as `BDMinQuadSolver` requires (since SMS++ 0.9.0) |
| `intDoEasy` | 1 | bit-wise: easy components, and which of their duals are kept; with one not scaled, the pure level MP is a proximal one, stopped by its tests (since SMS++ 0.9.0) |
| `intRstAlg` | 10 | bit-wise: what a new `Block` resets, the starting point, a reset at each call, the bounds kept through a change in an interval (since SMS++ 0.9.0) |
| `intFrcLstSS` | 0 | bit-wise: bit 0 hard components evaluated last at the returned point, bit 1 function values of a `State` put back not trusted, bit 2 hard components whose value at the stability center is not known computed there at the start of `compute()` (since SMS++ 0.9.0) |
| `dblRelAcc`, `dblAbsAcc` | $10^{-6}$, $+\infty$ | accuracy $\varepsilon$ of the stopping test |
| `dblMPAcc` | 0.5 | error allowed on the value of the MP, as a fraction of $\varepsilon$ and of $\Delta^*$ at each step; 0 leaves the accuracies of its `:Solver` as they are (since SMS++ 0.9.0) |
| `dbltStar` | 100 | $t^*$ of the stopping test |
| `dblNZEps`, `intWZNorm` | 0, 2 | when $z^*$ is "0": threshold, norm and scaling |
| `intBoxLB` | 0 | bound over the box: 0 Hölder on $z^*$, 1 by sign on the rows, 2 also over an enclosure (since SMS++ 0.9.0) |
| `dblm1`, `dblm2`, `dblm3` | 0.01, 0.99, 0.99 | NS, SS and noise reduction tests |
| `intTrgtMng` | 0 | bit-wise: cutoffs and accuracy given to the components, Lipschitz constants |
| `dbltInit`, `dbltMinor`, `dbltMaior` | 1, $10^{-6}$, $10^{6}$ | initial, minimum and maximum $t$ |
| `dbltEmpty` | 0 | $t$ while some hard component has no subgradient, or the value at the center is not known in a later call whose `Modification`s have removed items from the bundle: 0 `dbltMinor`, negative the current $t$ |
| `dblmxIncr`, `dblmnIncr` | 10, 1.5 | largest and smallest factor of an increase of $t$ |
| `dblmxDecr`, `dblmnDecr` | 0.1, 0.66 | largest and smallest factor of a decrease of $t$ |
| `intTScale` | 0 | bit-wise: the five parameters of $t$ relative to $t_{ref}$, how $t_{ref}$ is computed, $t^*$ from the SS (since SMS++ 0.9.0) |
| `inttSPar1` | 12 | bit-wise choice of the $t$-strategies |
| `dbltSPar2`, `dbltSPar3`, `dbltSPar4` | $10^{-3}$, 0, 0.3 | long-term strategies, small heuristic changes of $t$, fifth heuristic |
| `intTDisc` | 0 | doubly stabilized iterations that discover $t$ before going proximal |
| `dblLStabM`, `dblLStabDlt` | 0.5, 0.1 | factor $m_l$ of the level, exogenous $\Delta$ |
| `dblLStabIncr`, `dblLStabSmall` | 2, $10^{-2}$ | increase of $\Delta$ and threshold on the model error (pure level) |
| `intMaxLevelNR` | 5 | consecutive level noise reductions before `kLowPrecision` (none with $\lambda$ fixed to 1) |
| `dbltSPar5` | 1 | factor of the test of Kiwiel's control at a NS (bit 11 of `inttSPar1`) (since SMS++ 0.9.0) |
| `intMnSSC`, `intMnNSC` | 0, 3 | consecutive SS / NS before $t$ changes |
| `intBPar1`, `intBPar2` | 10, 100 | age of removal, linearizations per component |
| `intBPar3`, `intBPar4` | 1, 1 | maximum / minimum new linearizations per evaluation |
| `intBPar6`, `dblBPar5` | 0, 30 | rule and parameter of the number of new linearizations |
| `intBPar7` | 3 | bit-wise use of the global pools |
| `intXtrLife`, `intXtrOnNS` | 0, 0 | age of removal of the extra linearizations, extra ones only after a NS |
| `intMaxNrEvls` | 2 | evaluations of a component per iteration |
| `dblMinNrEvls` | 0 | components evaluated before the SS/NS tests |
| `dblIncrCost` | 0 | ratio of the costs of the remaining evaluations and of a MP below which they are done anyway |
| `dblIncrPred`, `intIncrOrder` | 0, 0 | deferral of a NS on the predicted model error (always, under the pure level stabilization, while the SS is possible), order of the evaluations (since SMS++ 0.9.0) |
| `intVrtMng` | 0 | vertical rows: 0 as the diagonal ones, 1 never removed for age, 2 never removed, freed nor aggregated (since SMS++ 0.9.0) |
| `dblCmpAggr` | 0 | aggregation of the hard components |
| `intCmpAggrSeed`, `intCmpAggrRule` | 42, 0 | seed and rule (0 random) of the assignment to the groups, bit 2 equal shares of the accuracies (since SMS++ 0.9.0) |
| `intIntVars` | 0 | 1 keeps the integer `Variable`s integer |
| `dblIntRad`, `dblIntFeasTol` | 0.1, 0 | growth of the trust region with integer `Variable`s, integrality tolerance of the MP |
| `intMaxThread`, `intParFrm` | 1, 0 | threads and order of consumption of `ParallelBundleSolver` ([§19.4](19-nondifferentiable.md#sec-19-4)) |
| `dblMPXRefTol` | 0 | how far the stability center moves before the cuts of the dual MP are moved with it, 0 at each move (since SMS++ 0.9.0) |
| `intMPAlphaRef` | 0 | every how many moves of the reference the constants of the MP are recomputed from the raw ones, 0 never (since SMS++ 0.9.0) |
| `intPoolSep`, `dblPoolSepTol` | 0, 0.5 | separation from the pools before the oracles, bit-wise, and the share of the NS margin a recovered row exceeds (since SMS++ 0.9.0) |
| `dblRecMPThr` | 1 | share of the mass of the MP taken by its lower bounds above which the dual solution is read from the MP solved again without them, 1 never (since SMS++ 0.9.0) |

As for convergence, we only state it in the simplest case, i.e., with exact
oracles and the proximal stabilization, in which the SS test of line 12
reads $f(x) \le f(\bar x) + m v^*$ with $m = 1 - m_2 \in (0, 1)$.

<span id="thm-19-1"></span>**Theorem 19.1**
([Frangioni 2002](Z-bibliography.md#ref-frangioni2002)). *Let $f$ in (19.1) be
convex and finite on $X$, let the oracles be exact, and let $t$ stay in
$[t_{min}, t_{max}]$ with $t_{min} > 0$ and never increase during a sequence
of consecutive null steps. Then the values $f(\bar x)$ at the stability
centers converge to $\inf_X f$, and, if this is finite and $\varepsilon > 0$,
the stopping test of [Algorithm 19.1](19-nondifferentiable.md#alg-19-1) is
satisfied after finitely many iterations.*

More general stabilizing terms, the trust region among them, are covered by
the same paper, while the incremental method with inexact oracles is that of
[van Ackooij and Frangioni 2018](Z-bibliography.md#ref-vanackooij2018); the
doubly stabilized and the level methods have separate analyses ([de Oliveira
and Solodov 2016](Z-bibliography.md#ref-deoliveira2016), [Lemaréchal et al.
1995](Z-bibliography.md#ref-lemarechal1995)). It is worth noting that the
parameters of `BundleSolver` allow choices outside these hypotheses (e.g.,
`dbltSPar3` lets the heuristics increase $t$ at a null step), for which the
theorem gives no guarantee. In fact, during a sequence of NS $t$ is decreased
by the rules above, never below `dbltMinor`, and it may be increased in four
cases: (i) by the noise reduction of line 7, (ii) by the one that follows a
$v^* \ge 0$ with an unchanged MP, both of which cannot happen in exact
arithmetic, (iii) by the "hard" long-term strategy, which raises $t$ towards
$t^*$ before the trial point is formed when $|v^*|$ is "small", and (iv) by
the heuristics with `dbltSPar3` $> 1$; the last two are off by default (to
these one may add the restorations of the value put aside by `dbltEmpty`,
above).

*Easy components, restarts and states.* With `intDoEasy` nonzero, the
components that allow it (a `LagBFunction` whose inner `Block` is a
Linear Program) enter the MP with their whole inner `Block`, as in
[Frangioni and Gorgone 2014](Z-bibliography.md#ref-frangioni2014). The
weights of the `Objective`s of the inner `Block` and of its sub-`Block`s,
which a recursive `LagrangianDualSolver` uses for the probability of the
scenario of each unit, are applied by the `:Solver` of the MP and by the MP
in the value of the component (since SMS++ 0.9.0; before, the MP read the
`Objective`s without them). A component whose `Block` has a weight, which
multiplies its Lagrangian term too, or whose `LagBFunction` has one of its
own, is not easy (since SMS++ 0.9.0; before, the weight of the
`LagBFunction` was ignored, and the value of such a dual with `intDoEasy` 1
was wrong). The MP gives the exact value of an easy component at its own point, up to
its tolerance: at the point of the MP put into the box or with the integer
`Variable`s rounded, it is the value there of the solution of the MP,
while at a trial point along a step scaled by the ratio of the $t$
(`Tau` other than the $t$ of the MP) that value is only a lower estimate,
and the value at the point of the MP plus the Lipschitz constant of the
component times the distance is an upper one, unknown if the constant is
(since SMS++ 0.9.0; before, the value at the point of the MP was taken as
the exact one at the other point). `get_dual_solution()` gives the solution
$u^k$ of the inner `Block` whatever the mass $\lambda$ of the MP is, and
gives the MP back $\lambda u^k$ after the event handlers (since SMS++ 0.9.0;
before, it gave $\lambda u^k$ when the MP scaled the inner `Block`).
After `compute()` $u^k$ is that of the last MP; to an event handler it is
that of the MP whose solution is the point evaluated last, i.e., where the
hard components are, which at `eEverykIteration` and `eBeforeTermination`,
run after the MP that gives the next point, is the MP before the last,
kept in a second `Solution` only while a handler of either event is there;
if the point evaluated last is not that of an MP (the starting point, or
one scaled, put into the box or made integer), nothing is written for the
easy components and `has_dual_solution()` is false (since SMS++ 0.9.0;
before, the handler got the $u^k$ of the MP of the next point). The dual
values and the reduced costs of the easy components that
`get_var_solution()` gives follow the same rule, and `has_var_solution()`
is false to a handler when they are kept and there are none (since SMS++
0.9.0). To an event handler, `get_var_solution()` writes the point
evaluated last, the trial point or the stability centre evaluated again,
`get_var_value()` gives its value (the upper estimate of the function
minimized there, with the sign of the `Objective`), or the infinite value of
the sense if it is not known, and `has_var_solution()` is false if no point
has been evaluated yet in the call, or if the trial point has been formed
and not evaluated; after `compute()` they give the stability centre, or the
best point (since SMS++ 0.9.0; before, the handler got the stability
centre). For a hard component, `get_dual_solution()` gives to a handler the
combination of its linearizations with the multipliers of the MP whose
solution is the point evaluated last, saved when that MP is solved only
while a handler of either event is there, or nothing, with
`has_dual_solution()` false, if one of them has since left the global pool
or been replaced there (since SMS++ 0.9.0; before, those of the last MP). The $u^k$ of
an MP is optimal at its point, the MP being exact for the easy components,
except under the level stabilization alone with the level row inactive,
where the MP says nothing on it and $u^k$ is only a feasible solution of
the component, whose value bounds the component on one side only.
The bits of `intDoEasy` choose what is kept of them. Bit 1 (+2) keeps the reduced costs of
their `ColVariable`s at each MP, and bits 1 and 2 together (+6) also the dual
values of their `RowConstraint`s, which are needed to read the dual
solution of the easy components (`get_var_solution()` throws
`std::logic_error` if the values requested have not been kept). Bit 3 (+8) fixes to 1 the mass
$\lambda$ of the lower model, which gives a cheaper MP but loses the
global lower bound. Without bit 3, each easy component is scaled by
$\lambda$ through a size `Variable` of its inner `Block` or, with bit 4
(+16), through a copy of the inner `Block` that follows its changes. An easy
component that can be scaled in neither way (no size `Variable`, and bit 4
off) fixes $\lambda$ to 1 as bit 3 does, and then the global lower bound,
hence also the cutoff that a caller gives (`dblUpCutOff` for a concave
function, `dblLwCutOff` for a convex one, which `BundleSolver` takes as a
lower bound on the function it minimizes), is in the MP but bounds nothing.
With a finite `dblCutOffGap` $g$ (since SMS++ 0.9.0; `Inf` by default, the
behaviour before), the cutoff $L$ is not taken as a lower bound at all: no
trial point beyond $L$ and no "optimal at the bound" exit stop `compute()`,
which ends with `kCutOff` only once the stability centre reaches $L$ and the
improvement $D$ that the master of the same iteration predicts (or the gap
to the global lower bound of the master, if smaller) is at most $g$ times
the distance of the centre from $L$, i.e., at a point that proves the
cutoff and whose value the model can hardly improve. A master with no
model of some component predicts nothing, and then only the global lower
bound counts. The parameter is ignored with integer `Variable`s and with
the level and doubly stabilized masters; `MMCFMaxMinSolver` gives it to
the `BundleSolver` inside its `LagrangianDualSolver`
([appendix D](D-concept-block-map.md)).
A hard component with no linearization and no bound of its own is given
the fictitious lower bound $v^k \ge 0$ of
`MasterProblemBlock::set_fictitious_LB()`, which keeps the MP bounded until
the component has a linearization, unless the MP has a finite global lower
bound. With easy components in the MP the global lower bound is not
trusted, and those components keep the fictitious bound (since SMS++ 0.9.0;
before, they lost it, and a `compute()` given a finite cutoff found its first
MP unbounded, and returned `kUnbounded` with no evaluation).
Hence, 1 uses the easy components without keeping their duals, 7 keeps
them all, 9 and 15 are the same without the size `Variable`, and 17 and
23 use the copies; bit 2 without bit 1 is ignored, and the MP saves the dual
values at each solve (a pass over the rows) only when they are needed. The
master problems of BundleSolver 1.0 only allowed changes of the costs, of the
bounds and of the sides of the easy components, declared in advance by three
further bits of `intDoEasy`; with `MasterProblemBlock` any part of an easy
component may change, its constraint matrix included, and those bits are gone,
the others following bit 0 with no gap. When all the components are easy the
MP carries the exact model of each of them and is the problem itself:
`BundleSolver` then solves it with no stabilization, whatever `intMPStbl`
says, i.e., as the cutting-plane MP, and returns its optimum and the dual
values of the easy components, or `kUnbounded` or `kInfeasible` as the MP says
(since SMS++ 0.9.0; before, only the trust region dropped its box, and the
other stabilizations returned the proximal point at `dbltMaior`, optimal up to
a term of the order of $1 / t$). With `intRstAlg` (10 by default) one chooses
what a new `Block` resets. With bit 0 the algorithmic parameters are kept, with
bit 1 the starting point is read from the `Variable`s (otherwise it is 0), and
with bit 2 each call of `compute()` after the first empties the bundle and
starts as the first one (with $t$ back to `dbltInit`, to which it also goes
back whenever the whole bundle is emptied), which is mostly useful for
measuring the gain of the re-optimization. With bit 3 (since SMS++ 0.9.0), a
component whose change is only known to lie in an interval $[ lo , hi ]$
([§13.3](13-function-family.md#sec-13-3)), as that of a `LagBFunction` whose
linear costs change, keeps its lower estimates and the global lower bound
moved by $lo$ instead of losing them, and its values at the points moved by
$hi$, if it is finite, as upper bounds on those of the function (since SMS++
0.9.0; before, they were dropped as with a NaN `shift()`): the stability centre
is kept, with an upper bound on its value, and the first point of the next call
becomes the centre only if it improves on it. An infinite end drops the
estimates of its side, and the values at the centre are dropped also when bit
2 of `intFrcLstSS` computes the component there at the start of the next call;
the level target is set anew. In the next call, a value at the stability
centre within the accuracy of the bound so kept stops it at once; if the
call stops instead by the ordinary test, `kOK` claims the accuracy on the
value at the centre only, and `get_lb()` / `get_ub()` report the best bound
proven, possibly the one so kept, which is valid but may be looser than the
accuracy (as it is $-\infty$ when there is no global lower bound at all):
the bounds of `BundleSolver` are always proven ones, and those of a `kOK`
may be further apart than the accuracy asked. All these
values and bounds are those of the `Function` of the component times the
weight of the `Objective` of its sub-`Block`
([§12.2](12-sub-block.md#sec-12-2)), and a change moves them by its
`shift()`, or by its $lo$ and $hi$, times that weight (since SMS++ 0.9.0;
before, by the `shift()` alone, which left a wrong value at the centre and
a lower bound that could be above the optimum). Bit 3 is on by default (since
SMS++ 0.9.0), and
without it only `shift()` is read, as by the previous default 2. The state
of `BundleSolver` is a `BundleSolverState`, holding the stability
center, the parameters of the stabilization and the global pools of the hard
components; it is not stored, but built anew at each `get_State()`, which is
not possible with groups (`dblCmpAggr` $> 0$), whose `C05SumFunction` has no
`State`. Since the stability center at termination need not be the best point
evaluated (a lower value may give a NS when the decrease is too small), with
`intMaxSol` $> 1$ the point written in the `Block` by `get_var_solution()` is
the best one found whenever it is better than the final stability center.
Bit 0 of `intFrcLstSS` ensures that
all the hard components have been evaluated last at the point returned
by `get_var_solution()`, as needed to read other results of the
components (e.g., the primal solution of a `LagBFunction`), possibly at
the cost of a further evaluation of all of them. This happens after
`kStopTime` as well, and with no time limit on that evaluation, which may
therefore go beyond `dblMaxTime` by one evaluation of all the hard
components (since SMS++ 0.9.0; before, the time limit stopped it), so that
a dual solution taken from the components is at the point of the bound
([§6.3](06-solver.md#sec-6-3)) with no further solve of them by
`LagrangianDualSolver`. Bit 0 does so after `kCutOff` as well, which ends a
call at a point whose value proves the cutoff (since SMS++ 0.9.0; before, the
components could have been evaluated last elsewhere), and a point just
evaluated is not evaluated again. Bit 2 (since SMS++ 0.9.0) is the
counterpart at the beginning of `compute()`: every hard component whose value
at the stability centre is not known (after a `Modification` with a NaN
`shift()`, or one in an interval that leaves only an upper bound, a reset,
`Variable`s added or removed, or bit 1 after
`put_State()`) is computed there first, with no time limit, no cutoff and,
under target management, the accuracy `dblRelAcc`, so that the method goes
on from the same centre instead of taking as centre the first trial point
with a finite value, whatever that value is. Nothing of
this is done at the first
call, with integer `Variable`s, with bit 2 of `intRstAlg`, or for the easy
components; with bit 3 of `intRstAlg` the lower bound kept through a change
is compared with the value so computed, and the call may stop at once. It
costs one evaluation of each such component, and it lets the bundle of a
`LagBFunction` with `intPoolSides` ([§14.2](14-lag-benders-bfunction.md#sec-14-2)),
which keeps its moved entries, go on from the same centre. Bit 1 makes the
function values of a `BundleSolverState` untrusted when it is put back,
for a `Block` that may have changed while the `Solver` was not
receiving its `Modification`s.

*Configuration of the components.* The `Solver`s of the components are
configured from the `ComputeConfig` of `BundleSolver` when it is
registered to the `Block`. The files `strEasyCfg` and `strHardCfg`
(empty by default) give one `ComputeConfig` to all the easy and to all
the hard components, respectively. The vector `vstrCmpCfg` gives instead
one file per component, by position, and its nonempty entries override
the other two; a component for which all the applicable files are empty
keeps the configuration it has. The components are numbered as the
sub-`Block`s of the `Block` (or 0 if its `Objective` is the only
`C05Function` and it has no sub-`Block`). With `intDoEasy` nonzero, the
indices in `vintNoEasy` (increasing, hence without repetitions) are treated as
hard components even if they
could be easy. So are the components whose `Block` has a `classname()`
in `vstrNoEasy` (for a `LagBFunction`, that of the inner `Block` it
relaxes), a form that does not depend on how the components of an
instance are numbered. Finally, the pairs
`vstr_C05_SPAR_Names` / `vstr_C05_SPAR_Vals` set a string parameter of
each component $h$ to the given value with `_h` inserted before its last
".", once at registration. The pairs `vstr_C05_EI_SPAR_Names` /
`vstr_C05_EI_SPAR_Vals` do the same at each iteration $k$ of each call
$z$ with `_h_z_k`, which gives, e.g., a log or an instance file per
component (and per iteration).

*Integer variables.* With `intIntVars` 1 the integer `ColVariable`s are kept
integer, and what is minimized is $F(x) = f_0(x) + \sum_k f_k(x)$ over $X = [L,
U]$ with $x_j \in \mathbb{Z}$ for $j \in J$. Then the MP must be primal, in the
iterate form (`intMPV2Form` 1), since in the displacement form $d = x - \bar
x$ is integer only if $\bar x$ is; the easy components, which need the dual
MP, cannot be used. The MP is either proximal or level (a mixed-integer
quadratic program, a linear one when all the variables are binary, since $x_j^2
= x_j$ moves the quadratic coefficient of a binary coordinate into its linear
one) or with the trust region or no stabilization (a mixed-integer linear one);
any other choice makes `compute()` throw `std::logic_error`. The bundle is
never cleaned, since without multipliers there is no base to keep, and
`intBPar2` has to be large enough for all the linearizations of the call. Its
`:Solver` must keep the integrality, with the
tolerance `dblIntFeasTol` that `BundleSolver` passes to it at each call
(since SMS++ 0.9.0; 0 by default, which the `:Solver` takes as the smallest
value it allows), and a
relative gap tighter than `dblRelAcc`, since the point it returns is rounded
before being evaluated, and the linearization there might otherwise not cut it
away. The stabilized MP is also given a cutoff (since SMS++ 0.9.0; with the
proximal term or the trust region, once the values at the center are known),
so that its `:Solver`
may stop at the first point whose predicted decrease is below $-\varepsilon$;
only the cutting-plane MP, whose value is a bound, is solved to optimality.
Having no dual solution, the MP gives only its point and the lower bound of its
`:Solver` (its `get_lb()`). We are then in the
stabilized
cutting-plane method of [van Ackooij et al.
2016](Z-bibliography.md#ref-vanackooij2016), with the stabilization relaxed by
degrees as in [Baena et al. 2020](Z-bibliography.md#ref-baena2020)
([`BundleSolver.h:3967-4072`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolver.h#L3967-4072)).

<span id="alg-19-2"></span>**Algorithm 19.2** (stabilized
cutting-plane method with integer variables).

```text
 1  procedure INTEGER-BUNDLE(x̄, t)
 2     x̄ ← a point of X, integer in J, with F(x̄) < ∞; stab ← true
 3     loop
 4        if stab then
 5           xᵖ ← argmin { F̌(x) + ‖x − x̄‖²/(2t) : x ∈ X, x_J ∈ ℤ^J }
 6           v* ← F̌(xᵖ) − F(x̄)
 7           if v* < − ε then x ← xᵖ
 8           else if t < t_max then
 9              t ← min{ t · m_incr , t_max }; continue
10           else stab ← false
11        if not stab then
12           xᶜ ← argmin { F̌(x) : x ∈ X, x_J ∈ ℤ^J };  ℓ ← F̌(xᶜ)
13           if F(x̄) − ℓ ≤ ε then return x̄            ▷ ε-optimal
14           x ← xᶜ
15        evaluate the hard components at x, adding their
             linearizations to the bundle, until one of them cuts x
             away or all of them have been evaluated
16        if all have been evaluated and F(x) < F(x̄) then
             x̄ ← x; stab ← true
```

In `BundleSolver`, [Algorithm 19.2](19-nondifferentiable.md#alg-19-2) is
implemented by `integer_direction()`, `integer_trial_point()` and
`integer_step()`. At line 2, a starting point at which $F$ is not known is
rounded and evaluated, and it becomes the center if $F$ is finite there. At
line 5, the `:Solver` of the MP is given the cutoff $F(\bar x) -
\varepsilon'$ with $\varepsilon' = (1 + 10^{-3}) \varepsilon$, so that a point
where it stops has $v^* < - \varepsilon$ and is a step (since SMS++ 0.9.0;
before, the cutoff was $F(\bar x) - \varepsilon$, and a point at it, with
$v^* = - \varepsilon$, led to line 8 with no proof). At
line 15, all the hard components are evaluated while there is no center or the
MP has given no finite prediction; otherwise (since SMS++ 0.9.0), the
linearization of a component cuts $x$ away when its value exceeds the value
$v^k \ge \check f_k(x)$ that the
MP gives to that component at $x$ by more than $\varepsilon / h$, $h$ being the
number of hard components, which makes the step a null one whatever the other
components return (if none does, $F(x)$ exceeds the value of the MP by at most
$\varepsilon$);
`dblMinNrEvls` and `dblIncrCost` may still require more evaluations, as in the
continuous method. At line 16 the center moves at every decrease of $F$, with
no minimum decrease. With the trust region, line 5 has in place of the
proximal term the box $| x_j - \bar x_j | \le r_j$ on each variable that is
not binary, with the radius $r_j$ given below, and the local branching
constraint on the binary ones. Lines 8-9 then enlarge the
region by the fraction $p$ = `dblIntRad` (0.1 by default) of the whole one,
i.e., after $k - 1$ enlargements a variable with a finite box may move by $\min
\{ 1 , k p \}$ of its width (by at least 1 if it is integer), a variable with
no finite bound by $t$, multiplied by `dblmxIncr` at each enlargement within
[`dbltMinor`, `dbltMaior`], and the binary variables (the integer ones with box
$[0, 1]$, $B$ being their set) are limited by a local branching constraint with
$\kappa = \max \{ 1 , \lceil k p |B| \rceil \}$, so that after $\lceil 1 / p
\rceil - 1$ enlargements it is the whole one (since SMS++ 0.9.0 the
enlargements are counted, so that the fraction is exactly $\min \{ 1 , k p
\}$; before, it was summed, and with $p = 0.1$ the rounding of the sum took
one enlargement more). With only binary variables, a region
in which the center is optimal is then excluded by the reverse local branching
constraint, and a stabilized MP that these constraints make empty is taken as a
local optimum. The local branching constraint is $\sum_{j : \bar x_j = 1} (1 -
x_j) + \sum_{j : \bar x_j = 0} x_j \le \kappa$, the sums running over the
binary variables, which limits to $\kappa$ the number of those that differ from
$\bar x$ (the local branching constraint of [Fischetti and Lodi
2003](Z-bibliography.md#ref-fischetti2003), used in the stabilized Benders'
method of [Baena et al. 2020](Z-bibliography.md#ref-baena2020)), and the
reverse one is the same sum $\ge \kappa + 1$
([`MasterProblemBlock.h:2178-2229`](https://gitlab.com/smspp/smspp/-/blob/develop/include/MasterProblemBlock.h#L2178-2229)).
With the proximal term, $t_{max}$ is `dbltMaior` and $m_{incr}$ is `dblmxIncr`.
Neither $t$ nor the fraction is ever decreased, as in the experiments of [Baena
et al. 2020](Z-bibliography.md#ref-baena2020), where the radius is not reset
after a move of the center; hence, once the stabilization has been removed, any
later local optimum leads at once to the cutting-plane MP. There, however, the
radius is enlarged only when the stabilized MP is empty, the center is moved
only when it is optimal in its region, and then the unstabilized MP is solved;
here the center moves at every decrease of $F$, a local optimum enlarges the
region, and the cutting-plane MP is only solved when the region cannot grow
further. With reverse local branching constraints, $\ell$ in the test of line
13 is replaced by $\min \{ \ell , F(\bar x) - \varepsilon' \}$, the
excluded regions being better than $F(\bar x)$ by at most the $\varepsilon'$
of the cutoff of line 5 (since SMS++ 0.9.0; before, $\min \{ \ell , F(\bar
x) \}$, which `get_lb()` gave as a lower bound that may be above the minimum
by up to $\varepsilon'$), and the test of line 13 holds with $\varepsilon'$
in place of $\varepsilon$, and a cutting-plane MP that
they make empty proves $\bar x$ $\varepsilon'$-optimal. After a point of the
cutting-plane MP that is not lower than $F(\bar x)$, that MP is solved again
until the center moves; if the value at that point exceeds its prediction by at
most $\varepsilon$, the gap left can only be that of the `:Solver` of the MP,
and the method stops with `kLowPrecision`. An empty stabilized MP without
reverse constraints is taken as a proof that the feasible set is empty, which
with vertical linearizations may be wrong, since they may only empty the
region; this case is not yet told apart.
At line 12, $\ell$ is the value of the MP less the gap of its `:Solver`; if
that MP is unbounded, $t$ is increased tenfold and the stabilization is kept
from then on. All the parts of [Algorithm
19.1](19-nondifferentiable.md#alg-19-1) that need the multipliers of a
continuous MP (the noise reduction, the rules for $t$, the removal of
linearizations) are skipped, and $t$ never decreases. With the level
stabilization, the level method with binary variables of the same paper is
used instead: the cutting-plane MP is solved until there are a center and a
lower bound $\underline F$, and then the MP is $\min \{ \frac12 \| x - \bar x
\|^2 : \check F(x) \le \ell ,\; x \in X ,\; x_J \in \mathbb{Z}^J \}$ with $\ell
= F(\bar x) - \max \{ \varepsilon , (1 - m_l) ( F(\bar x) - \underline F )
\}$, $m_l$ being `dblLStabM`, i.e., at the fraction $m_l$ of the gap above
$\underline F$ as in the continuous level method, which is (19) of [van
Ackooij et al. 2016](Z-bibliography.md#ref-vanackooij2016) with their $\alpha$
set to $1 - m_l$ (since SMS++ 0.9.0; before, $\max \{ \varepsilon , m_l (
F(\bar x) - \underline F ) \}$, the same at the default 0.5). The level is
moved only when $F(\bar x)$ has decreased
by at least $\varepsilon$, when $F(\bar x) \le \ell$ or when the last level
set was empty (since SMS++ 0.9.0; before, only by more than $\varepsilon$ or
after an empty level set, and a trial point with $F = \ell$ moved the center
to the level, which then stayed there). An empty level set
makes $\ell$ a lower bound, but it only shrinks the gap by the factor $1 -
m_l$, and the cutting-plane MP, whose bound is exact, is solved as well each
time this happens; $\varepsilon$ has to be positive, since a level set can
never prove that its level is the optimal value. No doubly stabilized MP is
available with integer variables.

<span id="prop-19-2"></span>**Proposition 19.2.** *Let all the
variables be integer, $X$ bounded, the oracles exact and $F$ finite on $X$,
$t_{max} < \infty$ and $\varepsilon \ge 0$, and let each MP be solved exactly.
Then [Algorithm 19.2](19-nondifferentiable.md#alg-19-2) stops after finitely
many iterations.*

*Proof.* Since the bundle is never cleaned, after a component has been
evaluated at a point $x$ its model is exact there, and $\check F(x) =
F(x)$ once all of them have; also, $\bar x$ is always the best point at
which all the components have been evaluated. Hence, a point $x^p$ with
$v^* < - \varepsilon$ is not one of these, for otherwise $F(x^p) =
\check F(x^p) < F(\bar x)$, and neither is a point $x^c$ at which the
method does not stop, for otherwise $F(\bar x) \le F(x^c) = \check
F(x^c) = \ell$ and the test of line 13 holds. Since a component whose
model is exact at $x$ cannot cut $x$ away, each iteration that reaches
line 15 evaluates at least one component at a point at which it had not
been evaluated, and there are at most $|K| \, | X \cap \mathbb{Z}^n |$
such iterations. Between two of them, line 9 is executed finitely many
times, since $t$ grows by the factor $m_{incr} > 1$ up to $t_{max}$ and
never decreases. Similarly, with the trust region the region grows at
most $\lceil 1 / p \rceil$ times between two moves of $\bar x$, which
are finitely many. $\square$

With continuous variables as well, the level variant may reach
`intMaxIter` with the gap still open, since the cutting-plane model need
not become exact in finitely many steps.

## 19.4 `ParallelBundleSolver` and `BundleSolverML` {#sec-19-4}

[`ParallelBundleSolver`](https://smspp.gitlab.io/smspp-project/d8/df9/class_s_m_spp__di__unipi__it_1_1_parallel_bundle_solver.html)
runs the same method, deriving from `BundleSolver` and replacing only its inner
loop, with the components evaluated concurrently on at most `intMaxThread`
threads (a parameter that `BundleSolver` ignores): 1, the default, means that
they are evaluated one after the other by the calling thread, and 0 one thread
per core. The threads are started the first time they are needed and live as
long as the solver, waiting between one evaluation and the next. Its parameter
`intParFrm` chooses whether the results are consumed in the order in which they
complete (0, the default, which is fast but makes the components evaluated, and
hence the run, depend on the timing of the threads) or in a fixed round-robin
order (1), which makes the run deterministic, possibly discarding the
evaluations still in progress as soon as the MP is certain to change, so as to
evaluate exactly the components of the sequential method in the same order (3),
or evaluating all of them at each iteration, with the largest parallelism and
no incremental evaluation (5); `dblPoolingInt` is accepted but has no
effect. The members of the groups of `dblCmpAggr` are evaluated on the same
threads: those that the inner loop does not use for the components are handed
down to the groups, each of which is told once per pass of the inner loop how
many of its members it may compute concurrently. Since starting a thread and
waiting for it costs of the order of $10^{-4}$ seconds, while handing a member
to a thread of the pool costs about two orders of magnitude less, a group
evaluates its members concurrently only when the time per member measured so
far (an exponential average over the evaluations of the group) exceeds
$10^{-5}$ seconds, the first evaluation, at which this is not known, being
sequential; a group whose driver gives it no pool starts its own threads, and
then the threshold is $10^{-3}$ seconds. Since SMS++ 0.9.0, the thread that
ends the evaluation of a component is given the next one before the
linearizations of the former are gathered, and hence it does not wait for
them. In completion order this is done whenever
the round-robin order finds an eligible component before getting back to the
one just ended, and a component launched in this way when the inner loop then
stops is consumed together with the others still in flight. In a fixed order,
instead, it is done only when the components launched, and their order, are
those that launching it after the gathering would give, i.e., with 5 or while
fewer components than `dblMinNrEvls` requires have been evaluated; thus, each
deterministic formulation follows the same path as without this anticipation.
The threads are described, with an example, in
[§17.4](17-parallel.md#sec-17-4); with a single hard component the parallel
solver runs the sequential method, and hence it gains nothing, at a cost only
slightly higher than that of `BundleSolver`.

[`BundleSolverML`](https://smspp.gitlab.io/smspp-project/d3/d38/class_s_m_spp__di__unipi__it_1_1_bundle_solver_m_l.html)
replaces the heuristics of the bottom layer of the management of $t$ with a
neural network, written with the C++ interface of Torch, that predicts $t$ out
of 20 features of the state of the method. The multipliers $\theta$, and hence
the direction, still come from the MP. This is the part of the method of
[Demelas et al. 2025](Z-bibliography.md#ref-demelas2025) that predicts the
step, and the class is in the library `SMS++::BundleSolverML`, built only when
Torch is found. Its defaults let the network drive $t$ (`inttSPar1` 3,
`intMnSSC` and `intMnNSC` 0, `dblmnIncr` and `dblmnDecr` about 1). Among the
parameters it adds, `intMLModel` gives the core of the network (0, the default,
a feed-forward one, then RNN, GRU and LSTM). With `intMLFeatures` 1, the
default, the features are dimensionless and the output is the factor by which
$t$ changes. Hence, one network may (hopefully) serve instances of somewhat
different scale. `intMLLoss` chooses between a loss based on the objective (0)
and one based on the outcome of each step (1), and `intMLTrainOnline` 1 trains the
network at the end of each `compute()`. The parameter `dblMLTPenalty` (since SMS++ 0.9.0)
weighs a penalty $\lambda t^2 / 2$ added to the objective-based loss, which
without it pushes $t$ up without end when the best value of $f$ is negative. One network can be shared among several solvers, one per instance,
to train it over many instances. Torch is given `intMaxThread` threads (one per
core with 0, since SMS++ 0.9.0), and hence the default run, with 1, is reproducible; with more
threads, the order of the sums of the network, and with it the trajectory, may
change from a run to the next. The default run does not depend on the initial
weights: with `intMLFeatures` 1 the last layer starts null, and $t$ is left as
it is until the network is trained. Otherwise, `intMLSeed` $\ge 0$ seeds Torch
and makes them reproducible, while the default $-1$ leaves its generator
untouched.

## 19.5 `BDMinQuadSolver` {#sec-19-5}

`BDMinQuadSolver` is a `:CDASolver` for the MP of `BundleSolver`, i.e.,
a `:Solver` of a `MasterProblemBlock`, that solves it with the active-set
method for the disaggregate bundle master of [Frangioni
1996](Z-bibliography.md#ref-frangioni1996). It reads from the
`MasterProblemBlock` the rows of each hard component (also the vertical ones),
the center, $t$, the box, the lower bounds of the components and the global
one, and the level, and it writes back the solution and the multipliers of the
rows of the cuts and of the level. Its state is kept from one `compute()` to
the next, and it only receives the rows that have been added, removed or
changed, which lets it restart from the previous base, as
[§19.2](19-nondifferentiable.md#sec-19-2) requires of the `:Solver` of the MP.
Likewise, the variables that have left the MP since the previous `compute()`
are removed all at once (since SMS++ 0.9.0), rather than the variables being
given again: the remaining ones keep their bounds and whether they are at one,
and if the removed ones are at a bound the base is kept as well. It reads the
rows as dense on all the variables of the MP, hence it requires
`intMPSupports` 0 of `BundleSolver`.
It handles the MP in its primal form and, since SMS++ 0.9.0, in its dual one:
the method solves the two problems at once, and the form only determines where
the data is read and where the solution is written. It also handles all the
stabilizations: the proximal and the doubly stabilized one and, since SMS++
0.9.0, the level alone, the trust region and none. With the trust region and
with no stabilization the MP is a linear program, and all the variables must
have finite bounds, which a finite trust region always gives; otherwise
`compute()` returns `kError`, unless it can prove that the MP is empty or
unbounded. The linear program is solved as the proximal MP for increasing
finite $t$, each solve starting from the base of the previous one, until the
solution is optimal within the tolerance; only the solve at the last $t$ is as
accurate as asked for, $t$ grows by at most 30 times at once, and the next
`compute()` starts from the base of the first $t$ of this one, which is closer
than that of the last (since SMS++ 0.9.0). A claim that the MP is empty may
be relaxed, whatever the accuracy
asked for, up to a relative perturbation of the data of $10^{-2}$, and then
`compute()` returns `kInfeasible` (since SMS++ 0.9.0); an MP that a small
perturbation makes empty therefore no longer ends in `kError` with the default
accuracy. Also since SMS++ 0.9.0 it handles the separable quadratic 0-th
component of the primal MP; with the trust region and with no stabilization,
only the variables with no quadratic term then need finite bounds. When the
coefficients of that component are not all equal, all the scalar products
between the subgradients are computed again each time that $t$ or the
coefficients change. The solver throws `std::invalid_argument` on easy
components, linear constraints, a hosted `Block`, integer coordinates, a
quadratic 0-th component together with a global lower bound, the scaling of
the components, a hard component that is not a `PolyhedralFunctionBlock`, a
center out of the box, a concave component in the primal form, and an infinite
$t$ of the proximal term in the dual one. With the level alone the MP has to be
solved accurately, e.g., with `dblRelAcc` $10^{-10}$: close to the optimum the
level is only slightly below the value at the center, and with a loose
tolerance $d = 0$ is accepted as a solution, so that the method does not move.
The tolerances of the solver are `dblRelAcc`, on the duality gap relative to
$\max \{ 1 , |v| \}$, $v$ being the value of the `Objective` of the MP, or the
same without its constant if this is smaller (since SMS++ 0.9.0; before, it was
always the latter, and the gap could be larger than asked for where the
constant cancels part of the value), and `dblFAccSol`, on the feasibility of
the multipliers (since SMS++ 0.9.0), a
value out of $(0, \infty)$ giving the built-in $10^{-6}$. The gap is not pursued
below what the rounding errors allow at the given $t$, and if the solve with a
smaller tolerance fails, or its gap is not smaller, the solution is the one
found before it (since SMS++ 0.9.0). Also since SMS++ 0.9.0, `intBDMQQMode` chooses how the
entries of the matrix $Q$ of the method are computed (eagerly, a whole row
when an item enters, or lazily, the default), and `intBDMQPricing` whether the
reduced costs are computed by $Q$, by $z$ or, by default, by a choice made at
each pass. Here $Q$ is the matrix of the scalar products $g_i^\top g_j$ of the
subgradients in the bundle, and the reduced cost of a nonbasic item $h$
needs $g_h^\top z$, with $z = \sum_{j \in B} x_j g_j$ the aggregate
direction of the base $B$. By $Q$ this is $\sum_{j \in B} x_j Q_{hj}$, in
$O(|B|)$ per item (plus the entries of $Q$ not yet computed, in the lazy
mode), and by $z$ it is a scalar product in the space of the variables.
By default, the choice compares the two costs, estimated from those of the
kernels. These are fixed when the module is built: the shipped ones by
default, or, with the CMake option `BDMQ_CALIBRATE` on (the make
variable set to 1), those of the machine at hand, measured at build time
into `bdmq_costs.h`; no parameter of the `Solver` selects them. Since the
same table also chooses between a refactor and rank-one updates of the
KKT factor, which round differently, a measured table, varying from one
build to the next, changes the iterates, which is why it is off by default
(since SMS++ 0.9.0).
Since both ways compute the same reduced costs, the pricing mode only
affects the cost of a pass. Also since SMS++ 0.9.0, `intBDMQParanoia` activates additional safeguards of
the method, coded bit-wise: +1 fully verifies the solution of every KKT
system, rather than only of those that a cheap estimate of the conditioning
does not predict to be safe, and +2 makes the line searches of the box layer
finite by construction, by refusing to land twice on the same set of fixed
variables between two consecutive changes of the bundle base. The default is
0, i.e., none of them, and values outside of $[0, 3]$ throw
`std::invalid_argument`. Both have a cost and neither is needed in ordinary
use: the final answer is checked in any case, and the method switches to the
full verification by itself when it detects numerical trouble. They are meant
for instances on which the default settings fail. Since SMS++ 0.9.0, `dblLwCutOff` and
`dblUpCutOff`, in the frame of the `Objective` of the MP, stop the solve
with `kCutOff` at the first restricted optimum at which a point (whose
value `get_ub()` then returns) or a bound (which `get_lb()` returns, and
only with no box or with $t = +\infty$) reaches them, which is how the
improvement cutoff that `BundleSolver` sets with integer variables (the value
of the function at the center less $\varepsilon$, brought in the frame of the
`Objective` by `MasterProblemBlock::get_objective_shift()`) is honored. The
cutoffs are ignored when the MP has a quadratic 0-th component, the
stabilization has no quadratic term, and some variables have none either.
A `kCutOff` with no point, which only the upper cutoff gives, leaves the
solution written in the `MasterProblemBlock` as it was.
We remark that the module is private: its submodule is not checked out by
default (`update = none`), and `BUILD_BDMinQuadSolver` stays off until it is.

## 19.6 `SubGradSolver` {#sec-19-6}

[`SubGradSolver`](https://smspp.gitlab.io/smspp-project/d8/da1/class_s_m_spp__di__unipi__it_1_1_sub_grad_solver.html)
solves (19.1), with $X = \Lambda$ a box (we write $\lambda$ for $x$, as is
customary for Lagrangian multipliers), by the unified subgradient method of
[Frangioni et al. 2017](Z-bibliography.md#ref-frangioni2017), whose iterate is

$$
\breve\lambda_{i+1} = \bar\lambda_i - \nu_i d_i , \qquad
\lambda_{i+1} = \mathrm{P}_\Lambda( \breve\lambda_{i+1} ) , \qquad
d_i = \alpha_i g_i + (1 - \alpha_i) d_{i-1}
\tag{19.3}
$$

([`SubGradSolver.h:106-118`](https://gitlab.com/smspp/subgradsolver/-/blob/develop/include/SubGradSolver.h#L106-118)).
Here $\mathrm{P}_\Lambda$ is the projection on $\Lambda$, $\bar\lambda_i$ the
stability center, $g_i$ the sum of one linearization of each component at
$\lambda_i$ (the gradient for the 0-th one), $\nu_i$ the *stepsize* and
$\alpha_i \in (0, 1]$ the *deflection coefficient*. Both are given by objects
of the abstract classes `Stepsize` and `Deflection`, each with a factory in
which the concrete rules register themselves, and they are selected by name
with `strStepsize` and `strDeflection`. Since the parameters of the rules
belong to the `SubGradSolver`, they are set in its `ComputeConfig`, even before
the rule is built. [Table 19.2](19-nondifferentiable.md#tab-19-2) lists the
rules registered by the module.

<span id="tab-19-2"></span>**Table 19.2.** Rules of `SubGradSolver`, by
the name under which they are registered.

| Name | Factory | Rule | Source |
|---|---|---|---|
| `Polyak` | `Stepsize` | constant $\beta$ (or halved when the value does not improve), level at the target (lower bound or cutoff) | [Polyak 1969](Z-bibliography.md#ref-polyak1969), [Held et al. 1974](Z-bibliography.md#ref-held1974) |
| `ColorTV` | `Stepsize` | $\beta$ changed by green, yellow and red iterations (default) | [Barahona and Anbil 2000](Z-bibliography.md#ref-barahona2000) |
| `FumeroTV` | `Stepsize` | level moving from the target to the best value | [Fumero 2001](Z-bibliography.md#ref-fumero2001) |
| `Volume` | `Deflection` | the modified Volume algorithm (default) | [Bahiense et al. 2002](Z-bibliography.md#ref-bahiense2002) |
| `PrimalDual` | both | simple or weighted averages | [Nesterov 2009](Z-bibliography.md#ref-nesterov2009) |

`Polyak` and `FumeroTV` need a finite *target* for the level, and throw
without one, while `ColorTV` does not. The target (`Stepsize::read_target()`,
since SMS++ 0.9.0) is the best lower bound on $f$, given by the `Block` or by
the components, or the cutoff on the value of a point (`dblLwCutOff` for a
convex function, `dblUpCutOff` for a concave one) if it is larger. The cutoff
is the value that the caller is content with, e.g., the value of the
incumbent in a branch-and-bound, which bounds a Lagrangian dual: if it is
below the optimal value the level is a valid one, and if it is above it the
method stops with `kCutOff` once it reaches it. It is never a certified
bound. We
remark that the first three rules of the table are *target value* ones, i.e.,
$\nu_i = \beta_i ( f(\bar\lambda_i) - f^{lev}_i ) / \| d_i \|^2$ with $\beta_i
\in (0, 2)$, and they differ in the choice of $\beta_i$ and of the level
$f^{lev}_i$; in the stepsize-restricted scheme, the only one without
deflection, the safe rule (bit 0 of `intScheme`) also asks $\beta_i \le
\alpha_i$. Without deflection the bound is given by the rule
(`Stepsize::get_max_beta_undeflected()`, since SMS++ 0.9.0): it is 1 for
`ColorTV` and `FumeroTV`, and 2 for `Polyak`, which along the subgradient
converges for any $\beta_i \in (0, 2)$ [Polyak
1969](Z-bibliography.md#ref-polyak1969). `PrimalDual` chooses the stepsize and the deflection together,
and it plays both roles when it is named in `strStepsize`. With
`strDeflection` empty or `none` there is no deflection, i.e., $\alpha_i = 1$,
and each step is serious; otherwise the `Deflection` decides whether
$\bar\lambda$ moves (`do_SS()`).
The parameters of the rules are as follows. `Polyak` has $\beta_i =$
`dblPolyakBeta` (1.99 by default) and the level at the target. With
`intPolyakHalve` $N > 0$ (100 by default, since SMS++ 0.9.0), $\beta_i$
starts from `dblPolyakBeta` and is halved whenever the best value has not
decreased by a relative $10^{-6}$ for $N$ consecutive iterations, as in the
rule of [Held, Wolfe and Crowder 1974](Z-bibliography.md#ref-held1974) in
the form of [Fisher 1981](Z-bibliography.md#ref-fisher1981), which starts
from $\beta = 2$; this is meant for a level below the optimal value (e.g.,
the incumbent of a branch-and-bound), with which a constant $\beta$ makes
the iterates wander in a band around the optimal set whose width grows with
$\beta$. The default starts just below 2, since with a level equal to the
optimal value a $\beta$ at 2 makes each step a reflection, which gets
closer to the optimal set by a factor of only $\beta (2 - \beta)$ while
the value keeps improving, so that no halving happens. With
`intPolyakHalve` 0, $\beta_i$ stays at `dblPolyakBeta` (before SMS++
0.9.0, a constant $10^{-2}$). The halvings make the steps summable, and they
can therefore stop the iterates away from the optimal set; hence
`dblPolyakBetaMin` (since SMS++ 0.9.0) gives $\beta_i$ a floor, i.e., a
halving never takes it below the floor, and a floor that rises lifts it.
With 0 (the default) there is no floor, a positive value is the floor
itself, and a negative value $-c$ ties it to the accuracy: since, with a
level $\delta$ below the optimal value $f^*$ and a constant $\beta$, the
best value gets within $f^* + \beta \delta / (2 - \beta)$, and $\delta
\le f^{best}_i - f^{lev}_i$, the floor is $\min\{ c \, 2 \varepsilon_i /
(f^{best}_i - f^{lev}_i + \varepsilon_i) , \beta_0 \}$, where
$\varepsilon_i$ is the error allowed on $f^{best}_i$ by `dblRelAcc` and
`dblAbsAcc` and $\beta_0$ is `dblPolyakBeta`.
`ColorTV` calls an iteration green if $d_i^\top g_i \ge 10^{-6}$ and $f$
has decreased by a relative $10^{-6}$ at least, yellow if $d_i^\top g_i
< 10^{-6}$ but $f$ has decreased, and red otherwise. Starting from
`dblColorBeta0` (1), it doubles $\beta$ after `intColorGreen` (1)
consecutive green iterations (while $\beta < 2$). It multiplies $\beta$
by 1.1 after `intColorYellow` (400) yellow ones and by 0.67 after
`intColorRed` (10) red ones (while $\beta > 5 \cdot 10^{-4}$). Its level
starts 5% below the first value. Whenever the value comes within 5% of
it, the level is lowered by 2.5% of its absolute value, and at least to 5%
below the value, but never below the target. Near 0 the rule is
somewhat different: the level becomes $-10$ when the value is in $(-9.5,
10)$, and a level in $[-10, 10]$ is reset to about 5% below the value as
soon as this is below 10.
`FumeroTV` has the level $f^{lev}_i = \sigma(r) \underline f + (1 -
\sigma(r)) f^{rec}_i$, with $\sigma(r) = e^{-0.6933 (r / r_1)^{3.26}}$,
$r_1$ = `intFumeroR1` (5), $f^{rec}_i$ the best value and $r$ the number
of times that the first phase has shrunk $\beta$. In this phase, $\beta$
(from `dblFumeroBeta0`, 1) becomes $\beta / (2 \beta + 1)$, and $r$ grows
by one, after `intFumeroEta2` (5) consecutive failures to improve
$f^{rec}_i$, until $\sigma(r)$ is at most `dblFumeroSigmaMin` ($10^{-4}$);
in the second phase, $\beta$ is halved after `intFumeroEta1` (5)
consecutive failures and doubled at each improvement. `Volume`
takes $\alpha_i$ as the unconstrained minimizer of $\nu \| \alpha
g_i + (1 - \alpha) d_{i-1} \|^2 / 2 + \alpha \sigma_i + (1 - \alpha)
\varepsilon_{i-1}$, where $\nu$ is the latest stepsize (i.e., $\nu_i$ in the
deflection-restricted scheme, the default, and $\nu_{i-1}$ in the
stepsize-restricted one; 1 if it is not positive and finite). This
minimizer is replaced by $\min \{ \tau , 1 \}$ when it exceeds 1 and by $\tau / 10$ when
it is below $10^{-8}$ (and by 1 when the quadratic is almost flat). Here $\tau$
starts at `dblVolumeTauInit` (1), and it is multiplied by
`dblVolumeTauFactor` (0.5), not below `dblVolumeTauMin` ($10^{-4}$),
every `intVolumeTauIter` (100) iterations in which the best value has
not decreased by 1%. A SS is declared when $f$ decreases by at least
`dblVolumeM` (0.1) times `dblRelAcc` times $\max \{ 1 , |f_{rec}| \}$,
with $f_{rec}$ the best value found. `PrimalDual`
uses simple averages with `intPDAverage` 1, the default, and weighted
ones with 0, and the factor of its stepsize is `dblLipFactor`.
Finally, `intResetAlg` (4 by default) chooses what is reset at each call
of `compute()` after the first: bit 0 the rules, as after
a change of the function, and bit 1 the stability center, which is then
read from the `ColVariable`s. With bit 2 (since SMS++ 0.9.0), a change of
the components that is only known to lie in an interval $[ lo , hi ]$
([§13.3](13-function-family.md#sec-13-3)) moves the certified lower bound
by the sum of the lower ends, each times the weight of its component,
instead of dropping it, so that a value within the accuracy of the bound so
kept stops the next call; bit 2 is on by default (since SMS++ 0.9.0),
while bit 0, which resets the rules, drops the bound all the same. We can
now state the method.

<span id="alg-19-3"></span>**Algorithm 19.3** (deflected projected
subgradient method).

```text
 1  procedure SUBGRADIENT(λ̄)
 2     λ ← λ̄;  d ← 0
 3     loop
 4        evaluate every component at λ;  g ← the sum of their subgradients
 5        if the Deflection declares a SS (always without one) then λ̄ ← λ
 6        α ← the deflection coefficient (1 without a Deflection)
 7        d ← α g + (1 − α) d, the vectors projected as intProjection says
 8        if t* ‖d‖ + ε_d ≤ ε then return
 9        ν ← the stepsize
10        λ ← P_Λ( λ̄ − ν d )
```

[Algorithm 19.3](19-nondifferentiable.md#alg-19-3) is implemented by
`SubGradSolver::compute()`. At line 7, `intProjection` selects which of $g_i$,
$d_{i-1}$ and $d_i$ are projected on the tangent cone of $\Lambda$ at
$\bar\lambda$, and `intScheme` whether the *safe rule* is used and whether the
scheme is *stepsize-restricted* (lines 6-7 before line 9, the stepsize being
bounded by the deflection coefficient) or *deflection-restricted* (the
stepsize first, bounding the coefficient); the default 1 is the safe rule
in the deflection-restricted scheme, which without a `Deflection` is
always stepsize-restricted. At line 8, $\varepsilon_d$ is the
linearization error of $d_i$ at $\bar\lambda_i$, $\| d_i \|$ the norm of its
projection on the tangent cone, $t^*$ is `dbltStar` and $\varepsilon =
\min \{$ `dblAbsAcc` $,$ `dblRelAcc` $\cdot \max \{ |f_{rec}| , 1 \} \}$.
With
`intKeepHat` 1, the default, and out of the incremental variant,
$\varepsilon_d$ is the smaller of that error and of the one at the point
$\hat\lambda_{i+1} = \alpha_{i+1} \lambda_i + (1 - \alpha_{i+1})
\hat\lambda_i$. As for `BundleSolver`, the test means that no step of length
$t^*$ decreases $f$ by more than the accuracy, but it gives no lower bound. In
the *incremental* variant (`dblIncrFactor` $> 0$), each iteration is followed
by $\lceil$ `dblIncrFactor` $\cdot n \rceil$ inner iterations along the
subgradient of one component, in an order shuffled with the seed `intSeed` and
with the stepsize scaled by the Lipschitz constants (`dblLipFactor`), where
$n$ is the number of components ($|K|$, plus 1 when there is a 0-th one).
This variant cannot be deflected. When the stepsize is at most
$10^{-8}\,t^*$ for more than 100 consecutive iterations ($100\,n$ in the
incremental variant) in which the best value does not decrease by a relative
$10^{-6}$, `compute()` returns `kLowPrecision`; an improvement restarts the
count (since SMS++ 0.9.0), so that a method whose first steps are tiny
because its start is far from the optimum in scale (say, at value 0, with
`ColorTV` putting its level 5% below) is not stopped while it improves.

As an upper bound one has the best value found, while a lower bound is
only available from the `Block` (`get_valid_lower_bound()`) or from the
direction, which is a convex combination of linearizations.

<span id="lem-19-1"></span>**Lemma 19.1.** *Let $d$ be a convex
combination of linearizations of $f$, i.e., $f(\lambda) \ge
L(\lambda) = f(\bar\lambda) - \varepsilon_d + d (\lambda -
\bar\lambda)$ for all $\lambda$. Then (i) $\min \{ L(\lambda) :
\lambda \in \Lambda \} \le \inf_\Lambda f$; (ii) if the projection of
$-d$ on the tangent cone of $\Lambda$ at $\bar\lambda \in \Lambda$ is
0, this minimum is $f(\bar\lambda) - \varepsilon_d$.*

*Proof.* (i) Since $L \le f$ everywhere, the minimum of $L$ over
$\Lambda$ is at most that of $f$. (ii) If the projection of $-d$ on
the tangent cone $T$ is 0, then $-d$ is in the polar cone of $T$, i.e.,
in the normal cone of $\Lambda$ at $\bar\lambda$, and therefore $-d
(\lambda - \bar\lambda) \le 0$ for all $\lambda \in \Lambda$; hence
$L(\lambda) \ge L(\bar\lambda) = f(\bar\lambda) - \varepsilon_d$ on
$\Lambda$. $\square$

On a box the minimum in (i) is computed coordinate by coordinate, and it
is finite when the bounds are; with unbounded coordinates it is finite
only by chance, and the lower bound of a subgradient method therefore
usually stays $-\infty$. Case (ii) is the one used with `dblNZEps`,
below which the projected direction is declared "0"; the default 0
requires an exact 0, while a larger value may give an invalid bound.

*Primal recovery.* For each component with a global pool,
`SubGradSolver` keeps there the latest linearization and a convex
combination of the past ones, which `get_dual_solution()` makes the
important linearization of the component. With `intPrimalRec` 0 the
combination is that of the direction, whose weights are the deflection
coefficients (as in the Volume and Primal-Dual methods); with 1, and
always without a `Deflection`, it is the ergodic average, whose weights
are the stepsizes. For `LagBFunction` components this is a convex
combination of the solutions of the Lagrangian subproblems, by which
`LagrangianDualSolver` recovers its primal solution when it uses this
inner `:Solver`.

<span id="thm-19-2"></span>**Theorem 19.2.** *Let $f$ be convex with a
nonempty set of minima over the closed convex set $\Lambda$, of value
$f^*$. (i) ([Polyak 1969](Z-bibliography.md#ref-polyak1969)) Without
deflection, with $f^{lev}_i = f^*$ and $\beta_i \in [\beta_{min},
\beta_{max}] \subset (0, 2)$, $f(\lambda_i) \to f^*$. (ii)
([Larsson et al. 1999](Z-bibliography.md#ref-larsson1999)) If $f$ is
the Lagrangian function of a convex program over a compact set, and the
method runs without deflection with stepsizes $\nu_i > 0$, $\sum_i \nu_i
= \infty$ and $\sum_i \nu_i^2 < \infty$, the averages of the solutions
of the Lagrangian subproblems weighted by the stepsizes have
all their accumulation points in the set of the optimal solutions of
the convex program.*

Of course, the target value rules do not know $f^*$, and their stepsizes need
not satisfy the conditions of (ii). The convergence of the deflected and of the
incremental methods, under suitable choices of the stepsize and of the
deflection, is studied in [Frangioni et al.
2017](Z-bibliography.md#ref-frangioni2017). For a `LagBFunction` over a set
$X$, the convex program of (ii) is the convexified relaxation of [Theorem
14.1](14-lag-benders-bfunction.md#thm-14-1).

## 19.7 `FrankWolfeSolver` {#sec-19-7}

[`FrankWolfeSolver`](https://smspp.gitlab.io/smspp-project/d0/dfd/class_s_m_spp__di__unipi__it_1_1_frank_wolfe_solver.html)
attaches to a "father" `Block` with no `Variable` or `Constraint` and an
`FRealObjective` with a `C05Function` $f$ inside, of which only the diagonal
linearization (i.e., the gradient) is used. Its sub-`Block`s hold all the
`Variable`s and `Constraint`s, each with an `FRealObjective` whose `Function`
is a `LinearFunction`, a `DQuadFunction` or a `QuadFunction`. We write $X_j$
for the feasible region of sub-`Block` $j$ as its `:Solver` sees it (integer,
if that `:Solver` keeps the integrality) and $h_j$ for the part of its
objective that is kept in its oracle, so that the problem is

$$
\min \Big\{\, F(x) = f(x) + \sum_j h_j(x_j) \;:\; x \in X =
\prod_j \mathrm{conv}(X_j) \,\Big\}
\tag{19.4}
$$

where $h_j(y) = a\, c_j y + b\, q_j(y)$, $c_j$ and $q_j$ being the
linear and the quadratic part of the objective of the sub-`Block`, and
$(a, b)$ is set by `intLMOObj` to $(0, 0)$ (`LMOLinear`, the default),
$(0, 1)$ (`LMOQuad`) or $(1, 1)$ (`LMOFull`). For each sub-`Block`, the
`:Solver` registered at position `intLMOSlvr` is its *Linear
Minimization Oracle* (LMO): the gradient of $f$ is written in the
`Objective` of the sub-`Block`, and the `:Solver` minimizes it, plus
$h_j$, over $X_j$.

<span id="alg-19-4"></span>**Algorithm 19.4** (Frank-Wolfe method over
a product of convex hulls).

```text
 1  procedure FRANK-WOLFE(x)
 2     w ← the vertices the LMOs give at ∇f(x);  x ← w      ▷ eInitLMO
 3     for k ← 0, 1, 2, … do
 4        g ← ∇f(x)
 5        for each sub-Block j do                            ▷ in parallel
 6           write g_j in the Objective of sub-Block j
 7           w_j ← argmin { g_j y + h_j(y) : y ∈ X_j }      ▷ its LMO
 8        U ← g x + ∑_j h_j(x_j) − g w − ∑_j h_j(w_j)       ▷ the gap
 9        if U ≤ ε · max{ 1 , |F(x)| } then
10           restore the Objectives of the sub-Blocks; return x
11        γ ← the step of the line search in [0, 1]
12        x ← x + γ (w − x)
```

[Algorithm 19.4](19-nondifferentiable.md#alg-19-4) is implemented by
`FrankWolfeSolver::compute()`. At line 5 the LMOs run on at most `intMaxThread`
threads, each `:Solver` with the identity that `FrankWolfeSolver` lends it
([§17.1](17-parallel.md#sec-17-1)); the gradient is divided by the weight of
the `Objective` of the sub-`Block`, which its `:Solver` does not see. The
changes of the costs of lines 6 and 10 go into a channel of the father
([§8.6](08-modification-janus.md#sec-8-6)), which is discarded at the end if
the costs are back to those at the beginning, so that the other `:Solver`s
of the father see none of them. While the LMOs run, the father has back the
default channel it had before `compute()`, and what an LMO changes in its
sub-`Block` (say, the constraints that a `:MILPSolver` separates) reaches
them as it would without `FrankWolfeSolver`. Since a `GroupModification` is
not thread-safe, on more than one thread each sub-`Block` has as default
channel one of its own, opened in the father so that its `Modification`s
still reach its LMO, which `compute()` ships once the LMOs are done; they run
one after the other if a sub-`Block` already has a default channel. Under
(P2) below, the terms $h_j(x_j)$ of line 8 are replaced by the convex
combination of the costs of the vertices that make up $x$. At line 9,
$\varepsilon$ is `dblRelAcc`, and the gap is also compared with `dblAbsAcc` if
this is finite. At line 11, `intLineSearch` chooses the exact line search when
the objective is quadratic along the step (`LSAuto`, the default, or
`LSExact`). The alternatives are the open-loop rule $\gamma = 2 / (k + 2)$
(`LSAgnostic`, and `LSAuto` otherwise) and the fixed step `dblFWStep`
(`LSFixed`). `intAlgorithm` selects the vanilla method of [Algorithm
19.4](19-nondifferentiable.md#alg-19-4) (0), the away-step one (1, [Guélat and
Marcotte 1986](Z-bibliography.md#ref-guelat1986)) or the pairwise one (2,
[Lacoste-Julien and Jaggi 2015](Z-bibliography.md#ref-lacostejulien2015)). The
latter two keep $x$ as a convex combination of an active set of vertices, and
they may take weight away from the vertex $a^-$ of the set that is worst for
the gradient. The away-step method moves along $x - a^-$ instead of $w - x$
when the gap $\nabla f(x)(a^- - x)$ exceeds that of line 8. The pairwise one
always moves weight from $a^-$ to $w$, i.e., along $w - a^-$, which is the
pairwise step of Lacoste-Julien and Jaggi. Its enumerator `AlgBPCG` is named
after the blended pairwise method of [Tsuji et al.
2022](Z-bibliography.md#ref-tsuji2022), which, however, never takes this step:
it chooses at each iteration between the step towards $w$ of line 12 and a
pairwise step between two vertices of the set, and the latter is not
implemented. This set has at most `intMaxAtoms` vertices (0, the default, for
no limit); when it would grow past that, the least active ones are merged into
one aggregate point, which keeps $x$ unchanged (a rule of this implementation).
In the simplest case, the gap $U$ bounds the distance from the optimum.

<span id="lem-19-2"></span>**Lemma 19.2.** *Let $f$ be convex and
differentiable on $X$ and each $h_j$ affine. Then, for every $x \in X$,
$F(x) - \inf_X F \le U$, with $U$ as at line 8 of [Algorithm
19.4](19-nondifferentiable.md#alg-19-4).*

*Proof.* Let $M(y) = \nabla f(x) y + \sum_j h_j(y_j)$, which is affine;
its minimum over $\prod_j X_j$ is attained at $w$, and it is also its
infimum over $X$, since an affine function has the same infimum over a
set and over its convex hull. For every $y \in X$, convexity gives
$F(y) \ge f(x) + \nabla f(x)(y - x) + \sum_j h_j(y_j) = F(x) + M(y) -
M(x) \ge F(x) - ( M(x) - M(w) ) = F(x) - U$. $\square$

<span id="thm-19-3"></span>**Theorem 19.3**
([Frank and Wolfe 1956](Z-bibliography.md#ref-frank1956),
[Jaggi 2013](Z-bibliography.md#ref-jaggi2013)). *If $F$ is convex with
an $L$-Lipschitz gradient on $X$, and $D$ is the diameter of $X$, the
iterates of the vanilla method with each $h_j$ affine, and with the
open-loop step or with the exact line search, satisfy
$F(x^k) - \min_X F \le 2 L D^2 / (k + 2)$.*

*Two problems.* When some $h_j$ is not affine, the parameter
`intCvxComb` chooses between (19.4), called (P1) (`eObjAtX`), and the
problem (P2) (`eObjCvxComb`, the default). In the latter the cost of a
sub-`Block` is the convex combination of the costs of the points given
by the LMO, with the weights by which the iterate is built out of them:

$$
\inf \Big\{\, f\Big( \sum_k \lambda_k v^k \Big) + \sum_j \sum_k
\lambda_k h_j(v^k_j) \;:\; v^k \in \prod_j X_j ,\; \lambda \ge 0 ,\;
\sum_k \lambda_k = 1 \,\Big\}
\tag{19.5}
$$

over all the finite convex combinations. We stress that in the two
modes the oracle is the same, while the value, the gap and the line
search change, and so does the trajectory. To compare the two values, let
$\check h_j(y) = \inf \{ \sum_i \mu_i h_j(y^i) : y^i \in X_j ,\; \mu
\ge 0 ,\; \sum_i \mu_i = 1 ,\; \sum_i \mu_i y^i = y \}$ for $y \in
\mathrm{conv}(X_j)$, i.e., the convex envelope of $h_j$ restricted to
$X_j$.

<span id="prop-19-3"></span>**Proposition 19.3.** *(i) The value of
(19.5) is $\inf \{ f(x) + \sum_j \check h_j(x_j) : x \in X \}$. (ii) If
each $h_j$ is convex on $\mathrm{conv}(X_j)$, then $\check h_j \ge h_j$
there, and the value of (P2) is at least that of (P1). (iii) If each
$h_j$ is affine, the two values coincide; the converse does not hold,
since the values also coincide, for any convex $h_j$, when each $X_j$
is convex.*

*Proof.* (i) Given $\lambda$ and the $v^k$ of (19.5), let $x =
\sum_k \lambda_k v^k$; for each $j$ the pairs $(\lambda_k, v^k_j)$ form
a convex combination of points of $X_j$ whose sum is $x_j$, hence
$\sum_k \lambda_k h_j(v^k_j) \ge \check h_j(x_j)$, and the objective of
(19.5) is at least $f(x) + \sum_j \check h_j(x_j)$. Conversely, take
$x \in X$ and, for each $j$, a convex combination $(\mu^j_i, y^j_i)$ of
points of $X_j$ with sum $x_j$. Then the product weights $\lambda =
\prod_j \mu^j_{i_j}$ on the points $(y^1_{i_1}, y^2_{i_2}, \ldots) \in
\prod_j X_j$ form a finite convex combination whose marginal on each
$j$ is $\mu^j$; hence its sum is $x$, and its cost for sub-`Block` $j$
is $\sum_i \mu^j_i h_j(y^j_i)$. Taking the infimum over the
combinations gives the converse inequality. (ii) By the convexity of
$h_j$, $h_j(\sum_i \mu_i y^i) \le \sum_i \mu_i h_j(y^i)$ for each
combination in the definition of $\check h_j$; thus $h_j \le \check
h_j$ on $\mathrm{conv}(X_j)$, and the objective of (P1) is at most that
of (i) at each $x \in X$. (iii) If $h_j$ is affine, each combination
in the definition of $\check h_j(y)$ costs $h_j(y)$, hence $\check h_j
= h_j$. If $X_j$ is convex, the trivial combination $\mu = 1$, $y^1 =
y$ gives $\check h_j(y) \le h_j(y)$, and with (ii) $\check h_j = h_j$.
$\square$

Hence (P2) is the stronger of the two relaxations, i.e., the bound of the
Dantzig-Wolfe reformulation of the sub-`Block`s with their true costs, whose
columns are generated by the LMO. At present the exact line search of (P1) is
available only when the $h_j$ are linear, and otherwise (P1) falls back to the
open-loop rule
([`FrankWolfeSolver.h`](https://gitlab.com/smspp/frankwolfesolver/-/blob/develop/include/FrankWolfeSolver.h),
`intCvxComb`).

*Directions.* With `intFWDirection` 0 (the default) the LMO is given the
gradient, as above. The other values give it the aggregated subgradient of a
small stabilized master problem (for the value 1, the master of [Proposition
19.1](19-nondifferentiable.md#prop-19-1) with $t$ = `dblFWt`), which is built
on gradients that the method already has and hence costs no evaluation. These
are those of the current and of the previous iterate (1), a bundle of them in a
`MasterProblemBlock` (2), the current one and the aggregate of the older ones
(3), or a primal-dual variant whose master minimizes a bound on the gap (4).
Such a direction is accepted only if the decrease that the gradient promises
towards its vertex is at least `dblFWAccept` times its gap, and otherwise
`intFWOnReject` rules what happens. With the direction 2, a master problem
whose `:Solver`
returns neither `kOK` nor `kLowPrecision` (a limit reached, an error) gives the
gradient as direction, as a failed one does (since SMS++ 0.9.0; before, the
solution of an earlier master was read). The direction 2 needs `strFWMPBCfg`,
the
`BlockSolverConfig` of the `:Solver` of its `MasterProblemBlock` (`compute()`
throws otherwise), and keeps `intFWBundleSize` pieces (10 by default). Finally,
`intInitPoint` chooses where the iterates start from: the vertex given by the
LMOs at the current point (`eInitLMO`, the default, line 2 of [Algorithm
19.4](19-nondifferentiable.md#alg-19-4)) or the current values of the
`Variable`s (`eInitBlock`, with the vanilla method only). Also, `intFWBestLB` 1
uses in the stopping test (and in that of `dblFWAccept`) the best bound found
so far in the `compute()` in place of that of the iteration.

In formulae, let $z$ be the direction given to the LMO, $\alpha \ge 0$ its
linearization error at $x$ (so that $z$ is an $\alpha$-subgradient of $f$
at $x$), $w$ the vertex returned for it and $\delta_h = \sum_j ( h_j(x_j)
- h_j(w_j) )$, with the terms $h_j(x_j)$ as at line 8 (hence $\delta_h = 0$
with `LMOLinear`). Then $F(x) - \inf_X F \le U = z (x - w) + \delta_h +
\alpha$, and the step towards $w$ is taken only if

$$
G = \nabla f(x) (x - w) + \delta_h \ge \eta \, U
\tag{19.6}
$$

with $\eta$ = `dblFWAccept` (0 by default, i.e., no test). Hence, each
step keeps the fraction $\eta$ of a bound on the distance from the
optimum, as the gradient step does with $\eta = 1$, and the $O(1/k)$ rate
of [Theorem 19.3](19-nondifferentiable.md#thm-19-3) extends to these
directions. This is the test of a draft of Iommazzo, Rinaldi and
Frangioni, not yet published, while the directions 1 to 3 are the
formulae of a draft of Frangioni and Rinaldi, also unpublished. When
(19.6) fails, `intFWOnReject` 0 (the default) calls the LMO again with
the gradient. With 1, if $0 < G < \eta U$, the LMO is called instead with $(1 - \lambda) \nabla f(x) + \lambda z$,
$\lambda = (1 - \eta) G / (\eta (U - G))$, whose step satisfies (19.6),
and otherwise with the gradient; 2, only allowed with the direction 4,
takes no step and does not call the LMO again. Note that the direction 3 needs
$\eta > 0$, however small, since after a step that does not decrease $f$
the aggregate and its error shrink by the same factor, and the master
would then give the same direction again. The direction 4 is the
primal-dual method of the same draft of Iommazzo, Rinaldi and Frangioni.
Let $a$ be the aggregate, $w_a$ its vertex, $\sigma$ its error, $g =
\nabla f(x)$, and for each sub-`Block` $j$ let $\kappa_j$ be a constant
with $a_j (v_j - w_{a,j}) \ge (\kappa_j / 2) \| v_j - w_{a,j} \|^2$ on
its feasible region, of diameter $D_j$; then its master is

$$
\min \Big\{ (1 - \mu) \sigma + (a + \mu (g - a))(x - w_a) + \sum_j
\psi_j\big( \mu \| g_j - a_j \| \big) \;:\; \mu \in [0, 1] \Big\} ,
\quad \psi_j(r) = \max_{s \in [0, D_j]} \Big\{ r s - \frac{\kappa_j}{2} s^2
\Big\}
$$

whose value with $\mu = 0$ is the bound given by the aggregate; hence,
the bound $F(x) - U$ never decreases. The constants are known for a
Euclidean ball of radius $R_j$, $\kappa_j = \| a_j \| / R_j$, and for a
box, with one $\kappa_i = 2 |a_i| / (u_i - l_i)$ per interval, where with
`LMOFull` $a$ also includes the linear cost of the sub-`Block` that the LMO
is given. Both the box
and the cap of $\psi_j$ by $D_j$, which keeps each term finite as
$\kappa_j \to 0$, are our construction, and the direction 4 requires the
vanilla method and all the sub-`Block`s to be balls or boxes. With the
direction 2, `intFWCutPolicy` 0 (the default) keeps the
`intFWBundleSize` newest pieces, while 1 keeps a pool of `intFWCutPool`
of them (0, the default, meaning `intFWBundleSize`). From the pool, the
master gets the current gradient, then up to `intFWCutActive` of the
pieces with the largest weights in the previous master (at most
`intFWBundleSize` $-1$, a negative value such as the default $-1$
meaning half of that), and then those with the smallest linearization
error. Finally, a negative value of the stabilization $t$ = `dblFWt` (1 by
default) of the master of the directions 1 to 3 sets it to the modulus
of strong convexity of a quadratic $f$, bounded below by Gershgorin's
theorem. This is the choice $t \approx \delta$ that the draft of
Frangioni and Rinaldi suggests, without a proof. The step of `LSFixed` is
`dblFWStep` (0.75 by default). After a change of the `Function` of an
`FRowConstraint` of a sub-`Block`, the atoms of the active set are checked
again for feasibility only if the change may tighten the constraint, which
the two ends of the interval of the change tell
([§13.3](13-function-family.md#sec-13-3); since SMS++ 0.9.0, before only
`shift()` was read, and a change by 0 checked them again), and
[Table 19.3](19-nondifferentiable.md#tab-19-3) lists all the parameters.

*`IntegralityBarrierSolver`.* The class
[`IntegralityBarrierSolver`](https://smspp.gitlab.io/smspp-project/db/d9c/class_s_m_spp__di__unipi__it_1_1_integrality_barrier_solver.html)
is a plain `:Solver` that looks for a feasible solution of a mixed-integer
linear program held in a `Block` (e.g., an `AbstractBlock` read from an MPS
file). It minimizes over the polyhedron of the continuous relaxation an
`IntegralityBarrierFunction`, i.e., the `C05Function`

$$
\Phi(x) = \sum_{i \in I} \frac{\psi(x_i)}{P_i(x) + \varepsilon} ,
\quad P_i(x) = \prod_{k \in C(i)} \sigma_k(x)^{y_k} ,
\quad
\psi(t) = e^{-1 / (\cos(2 \pi (t - 1/2)) + 1 + \varepsilon)}
\tag{19.7}
$$

where $I$ is the set of the integer variables, $C(i)$ that of the rows
$a_k x \ge b_k$ in which $x_i$ appears, $y \in [0, 1]^m$ the exponents of
the rows and $\varepsilon$ = `dblBarrierEps` ($10^{-8}$ by default).
Also, $\sigma_k(x) = \min \{ \max \{ s_k, 0 \} + \varepsilon, 1 \}$, with
$s_k = (a_k x - b_k) / n_k$ the slack normalized by the largest value
$n_k$ it takes over the bounds of the variables (1 if that is not finite
and positive). With `intPsi` 1 the denominator of $\psi$ is under a square
root, which makes $\psi$ larger, and rather less flat, within about $1/4$
of the integers (where that denominator is below 1). The penalty
$\psi$ has period 1, and it is smallest ($e^{-1/\varepsilon}$, i.e., 0 in
floating point) at the integer values and largest at the half-integers.
The product of the slacks, "small" on the boundary of the polyhedron,
penalizes the fractional points of the boundary far more than those of
the interior, and the global minima of $\Phi$ are the integer points. The
function is our construction, in the line of the constraints-aware
reweighting of the feasibility pump of [Frangioni et al.
2021](Z-bibliography.md#ref-frangioni2021). Since the function is not
convex, the method is a heuristic: a `FrankWolfeSolver` (configured by the file
`strFWCfg`) runs on an abstract copy of the `Block`, with the `:Solver` of the
linear relaxation (registered by `strLMOBSCfg`) as its oracle, and stops as
soon as rounding gives a feasible point. Otherwise, the exponents (which
start at 0) are changed, and the starting point $x^0$ becomes
$(1 - \beta) x^0 + \beta x$, with $\beta$ = `dblX0Step` (0 by default)
and $x$ the last iterate. Then the run is repeated, at most `intMaxIter`
times (10 by default). The exponents of the rows with $s_k >$ `dblYLevel`
(0.9 by default) move by $y_k \leftarrow y_k + \tau d_k$, where $d$ is
the gradient of (19.7) w.r.t. $y$, normalized and with the components
that would leave $[0, 1]$ at a bound set to 0. In turn, $\tau$ is the
largest of $0.01, 0.02, \ldots, 1$ that keeps $y$ in $[0, 1]^m$, and
since that gradient is nonnegative, the barrier of those rows becomes
stronger. The exponent of an active row ($s_k = 0$) with a fractional
integer variable is instead set to 0, which removes its slack from $P_i$.
This rule is a heuristic of ours, with no convergence argument, and
Frank-Wolfe itself stops (at best) at a stationary point of $\Phi$. With `intInitSlvr` $\ge 0$ the
`Variable`s are first set to the solution of the `:Solver` registered to the
`Block` at that position (e.g., a barrier method without crossover, which
gives an interior point). A `Block` holding a `ConeConstraint` (cf.
[§5.3](05-variable-constraint-objective.md#sec-5-3)), in it or in a
sub-`Block`, is refused with `std::invalid_argument` naming the cone, since
the abstract copy holds the group of cones empty and the oracle would solve
the linear relaxation without them (since SMS++ 0.9.0).

<span id="tab-19-3"></span>**Table 19.3.** The parameters of
`FrankWolfeSolver` and their defaults (besides those of `CDASolver`, among
which `intMaxThread`, 1, and `dblRelAcc`).

| Parameter | Default | Meaning |
|---|---|---|
| `intLMOObj` | 0 | $(a, b)$ of (19.4): 0 $(0, 0)$, 1 $(0, 1)$, 2 $(1, 1)$ |
| `intLineSearch` | 0 | 0 auto, 1 open loop $2/(k+2)$, 2 exact, 3 fixed `dblFWStep` |
| `intLMOSlvr` | 0 | position of the LMO among the `Solver`s of each sub-`Block` |
| `intAlgorithm` | 0 | 0 vanilla, 1 away-step, 2 pairwise |
| `intMaxAtoms` | 0 | largest active set of 1 and 2 (0 no limit) |
| `intCvxComb` | 1 | 0 solves (P1), 1 solves (P2) |
| `intHandleMod` | 0 | 0 any `Modification` re-reads the structure, 1 only what it touches |
| `intFWDirection` | 0 | 0 gradient, 1 two pieces, 2 `MasterProblemBlock`, 3 aggregate, 4 primal-dual |
| `intFWBundleSize` | 10 | pieces of the direction 2 |
| `intInitPoint` | 0 | 0 the vertex of the LMOs, 1 the current `Variable`s (vanilla only) |
| `intFWOnReject` | 0 | a step refused by (19.6): 0 gradient, 1 corrected, 2 no step (direction 4) |
| `intFWBestLB` | 0 | 1 uses the best bound of the `compute()` in (19.6) and in the stop |
| `intFWCutPolicy` | 0 | pieces of the direction 2: 0 the newest, 1 the relevant ones of a pool |
| `intFWCutPool` | 0 | size of the pool (0 `intFWBundleSize`) |
| `intFWCutActive` | $-1$ | pieces with positive weight kept by 1 ($-1$ half the bundle) |
| `dblFWt` | 1 | $t$ of the directions 1 to 3 (0 gradient, negative from the problem) |
| `dblFWStep` | 0.75 | step of `LSFixed` |
| `dblFWAccept` | 0 | $\eta$ of (19.6) (0 no test) |
| `strFWMPBCfg` | `""` | `BlockSolverConfig` of the master of the direction 2 (required by it) |

<span id="tab-19-4"></span>**Table 19.4.** The parameters of
`IntegralityBarrierSolver` and their defaults.

| Parameter | Default | Meaning |
|---|---|---|
| `intInitSlvr` | $-1$ | position of the `Solver` whose solution starts the runs ($-1$ none) |
| `intPsi` | 0 | 0 the penalty $\psi$ of (19.7), 1 its denominator under a square root |
| `intMaxIter` | 10 | runs of Frank-Wolfe |
| `dblYLevel` | 0.9 | slack above which the exponent of a row moves |
| `dblX0Step` | 0 | step of the starting point towards the last iterate |
| `dblBarrierEps` | $10^{-8}$ | $\varepsilon$ of (19.7) |
| `dblRelAcc` | $+\infty$ | a heuristic promises no accuracy |
| `strFWCfg` | `""` | `ComputeConfig` of the `FrankWolfeSolver` (`""` its defaults) |
| `strLMOBSCfg` | `""` | `BlockSolverConfig` of the oracle on the copy (required) |

## 19.8 Configurations shipped with the tests {#sec-19-8}

Each solver is selected and configured by files, as in
[Chapter 11](11-configuration.md#ch-11), and the suites of
[`tests`](https://gitlab.com/smspp/tests/-/tree/develop) have at least
one for each of them; we quote the lines that matter.

*`BundleSolver` and `BundleSolverML`.* In the suite of `MMCFBlock` the
`ComputeConfig` of the `LagrangianDualSolver`
([`MMCFBlock/LDCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/MMCFBlock/LDCfg.txt))
carries the parameters of the decomposition and of the inner `BundleSolver`
together, the MP being solved by the `GRBMILPSolver` of `MPBCfg.txt`:

```text
dbltStar          1e+3
dblm1            -0.30
str_LDSlv_ISName BundleSolver         # the inner Solver used by
                                      # LagrangianDualSolver
strMPBSolverCfg  MPBCfg.txt
```

The simplex of that `GRBMILPSolver`, like that of the `GRBMILPSolver` of the
master problems of all the other suites but that of `PlanningBlock`, gives way
to the barrier after `intIPMFallback` 100000 iterations, with
`BarConvTol` $10^{-12}$ (since SMS++ 0.9.0; cf.
[§6.10](06-solver.md#sec-6-10)): on the largest instances of `MMCFBlock` it
would otherwise stall for millions of iterations.

The differential `ComputeConfig`
[`MMCFBlock/LDCfg-ML-K.txt`](https://gitlab.com/smspp/tests/-/blob/develop/MMCFBlock/LDCfg-ML-K.txt),
an override of the same file, names `BundleSolverML` instead, with the
parameters of $t$ of [§19.4](19-nondifferentiable.md#sec-19-4) and `intMLSeed`
0, while
[`MMCFBlock/BSPar-ML.txt`](https://gitlab.com/smspp/tests/-/blob/develop/MMCFBlock/BSPar-ML.txt)
also trains the network online. [Recipe R4](R4-cfl-lagrangian.md#rec-R4)
develops a complete example with `BundleSolver` on CFL.

*`BDMinQuadSolver`.* In the core suite, the `BlockSolverConfig`
[`SMS++/PolyhedralFunctionBlock/MPBCfg-BDMQ-level.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SMS++/PolyhedralFunctionBlock/MPBCfg-BDMQ-level.txt)
registers it with the `ComputeConfig` of `BDMQCfg.txt`, which has all the
parameters at their default, and `dblRelAcc` $10^{-10}$ written on top of
it with `*file +`, which the level stabilization needs;
`MPBCfg-BDMQ-prox.txt` includes the same `ComputeConfig` and changes only
`dblRelAcc` to $10^{-6}$, which is enough for the proximal bundles of the
suites `MMCFBlock` and `CSPBlock` and keeps them in time (since SMS++
0.9.0). The list `MPBSolvers.txt` of the
suite `SMS++/MasterProblemBlock` has it beside the `GRBMILPSolver` of reference
and nine other `:MILPSolver`s (among which `CPXMILPSolver`, `DAQPMILPSolver`
and `OSQPMILPSolver`), which solve the same master problems.

*`SubGradSolver`.* The suites of `MultiKnapsackAssignBlock` and of
`GeneralizedAssignmentBlock` (since SMS++ 0.9.0) relax the constraints that
link the `BinaryKnapsackBlock` sub-`Block`s with a `LagrangianDualSolver` whose
inner `:Solver` is a `SubGradSolver` with the rules of the Volume algorithm
([`MultiKnapsackAssignBlock/LDCfg-SG.txt`](https://gitlab.com/smspp/tests/-/blob/develop/MultiKnapsackAssignBlock/LDCfg-SG.txt)):

```text
intProjection          1 # the subgradient is projected on the tangent cone
                         # of the box of the multipliers
str_LDSlv_ISName   SubGradSolver  # the inner Solver of LagrangianDualSolver
strStepsize        ColorTV        # the stepsize rule
strDeflection      Volume         # the deflection rule
```

The file of `GeneralizedAssignmentBlock` only differs in
`int_LDSlv_NNMult 0`, which has no effect there. In fact, the parameter
only reverses the sign of the inequality rows whose multiplier would be
nonpositive (cf. [Table 14.2](14-lag-benders-bfunction.md#tab-14-2)),
while the relaxed constraints $\sum_i x_{ij} = 1$ are equalities, whose
multipliers are free whatever its value.

*`FrankWolfeSolver` and `IntegralityBarrierSolver`.* The suites of
`BinaryKnapsackBlock`, `MCFBlock` and `UCBlock` build a father `AbstractBlock`
over $K$ copies of a leaf `Block`, with a random father `Objective` (by default
a separable quadratic one), and solve it both with a `FrankWolfeSolver` and
with a `:MILPSolver`. Their variants are differential overrides of the fragment
`FWCfg.txt` (the away-step method with at most 50 vertices, `LMOFull` and
(P2)); e.g.,
[`BinaryKnapsackBlock/FatherBSCfg-fw.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/FatherBSCfg-fw.txt)
is the vanilla method:

```text
FrankWolfeSolver      # the decomposition, vanilla Frank-Wolfe
1  # number of ComputeConfig in this BlockSolverConfig
*FWCfg.txt +
1  # f_diff == 1 ==> only the entries below are changed
2  # number of integer parameters
intAlgorithm    0 # vanilla
intMaxAtoms     0 # no active set to bound
```

The suite of `SATBlock` runs `IntegralityBarrierSolver` on the MILP
formulations of its instances
([`SATBlock/IBCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/IBCfg.txt)),
with 10 runs of at most 100 iterations of the vanilla method with the fixed
step 0.75
([`SATBlock/FWIBCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SATBlock/FWIBCfg.txt)).

## 19.9 Notes and references {#sec-19-9}

The generalized bundle method, with the duality between the primal and the
dual MP that underlies [Proposition 19.1](19-nondifferentiable.md#prop-19-1),
is that of [Frangioni 2002](Z-bibliography.md#ref-frangioni2002); the survey
of [Frangioni 2020](Z-bibliography.md#ref-frangioni2020) treats the proximal,
trust region and level variants and the untrusted models in a single
framework. The incremental method with upper models, the easy components, the
doubly stabilized and the level methods are those of [van Ackooij and
Frangioni 2018](Z-bibliography.md#ref-vanackooij2018), [Frangioni and Gorgone
2014](Z-bibliography.md#ref-frangioni2014), [de Oliveira and Solodov
2016](Z-bibliography.md#ref-deoliveira2016) and [Lemaréchal et al.
1995](Z-bibliography.md#ref-lemarechal1995), respectively. The integer variant
follows [van Ackooij et al. 2016](Z-bibliography.md#ref-vanackooij2016) (cf.
its Theorem 1 for the argument of [Proposition
19.2](19-nondifferentiable.md#prop-19-2)) and [Baena et al.
2020](Z-bibliography.md#ref-baena2020). The unified view of the subgradient
methods, with the schemes, the safe rule and a computational comparison of the
rules on Lagrangian bounds, is that of [Frangioni et al.
2017](Z-bibliography.md#ref-frangioni2017), and the relation between the
Volume algorithm and the bundle methods is discussed by [Bahiense et al.
2002](Z-bibliography.md#ref-bahiense2002). `FrankWolfeSolver` follows, as
closely as possible, the package of [Besançon et al.
2022](Z-bibliography.md#ref-besancon2022), and (P2) is the bound of the
reformulation of [Dantzig and Wolfe 1960](Z-bibliography.md#ref-dantzig1960)
applied to the sub-`Block`s. Of course, the method is that of [Frank and Wolfe
1956](Z-bibliography.md#ref-frank1956), whose rate with the open-loop step
is proven by [Jaggi 2013](Z-bibliography.md#ref-jaggi2013). The
global linear convergence of the away-step and of the pairwise variants
on polytopes is proven by [Lacoste-Julien and Jaggi
2015](Z-bibliography.md#ref-lacostejulien2015). The directions other than
the gradient, the test (19.6) and its correction come from two drafts not
yet published (by Frangioni and Rinaldi, and by Iommazzo, Rinaldi and
Frangioni), which the code cites as such.

