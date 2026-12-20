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
solvers turn internally into the minimization of the opposite. Either the
`Block` has no sub-`Block` and an `FRealObjective` with a `C05Function` inside,
or its `Objective` holds the 0-th component (possibly empty) and each component
is in a sub-`Block` with no `Variable` or `Constraint`, whose `FRealObjective`
contains it; in both cases the $x$ are the `ColVariable`s of the `Block`. For
`SubGradSolver`, $X$ is a box given by `OneVarConstraint`s, possibly unbounded
on either side. For `BundleSolver`, $X$ is a box $[L, U]$ given by the bounds
of the `ColVariable`s and by `OneVarConstraint`s. With the primal MP, which
hosts the `Block`, it may be cut by any `Constraint` that the `:Solver` of the
MP can read, also on other `Variable`s of the `Block`; with the dual MP, only
by `FRowConstraint`s with a `LinearFunction` of the $x$ inside, which it has as
multipliers. Furthermore, `BundleSolver` requires that all the components have
the same active `Variable`s, in the same order, at all times
([`BundleSolver.h`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolver.h),
general notes of the class), while `SubGradSolver` does not.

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
  $f_{lev}$, the objective being (a multiple of) the squared distance
  from $\bar x$
  ([Lemaréchal et al. 1995](Z-bibliography.md#ref-lemarechal1995)).
- `kDoublyStabilized` gives both of them
  ([de Oliveira and Solodov 2016](Z-bibliography.md#ref-deoliveira2016)),
  and it is the default of the class.
- `kNone` gives no stabilization, i.e., the cutting-plane method of
  [Kelley 1960](Z-bibliography.md#ref-kelley1960) over the box of the
  variables, which is unbounded as long as the cuts do not bound the
  model there; before giving up on an unbounded MP, `BundleSolver` moves
  into it the linearizations of the global pools that the bundle does not
  have (left there by itself or by another `Solver` of the same
  `Function`s) and solves it again (since SMS++ 0.9.0).
- `kTrustRegion` gives the box $\| d \|_\infty \le t$ with a linear
  objective, which $t = +\infty$ removes (hence `kNone` is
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
`std::logic_error`. Both forms, instead, can give the proximal term a
diagonal metric $w > 0$ (`set_metric()`, since SMS++ 0.9.0), i.e., the term
$\frac{1}{2t} \sum_j d_j^2 / w_j$ of the primal MP, or
$\frac{t}{2} \sum_j w_j z_j^2$ of the dual one. This is the Euclidean term
in the variables $x_j / \sqrt{w_j}$; however, the cuts are written in the
original variables and do not depend on $w$, which can therefore change
between two solutions of the MP with the bundle kept as it is. Only the
proximal stabilization takes it (in the dual form, not with the fixed
curvature of `set_fixed_curvature()`).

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
dual one. We describe the method by [Algorithm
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
`continuous_trial_point()` and the step in `continuous_step()`. At line 5,
$\varepsilon = \min \{$ `dblAbsAcc` $,$ `dblRelAcc` $\cdot \max \{ |f(\bar x)|
, 1 \} \}$, $t^*$ is `dbltStar`, and the norm and the threshold
$\varepsilon_z$ come from `intWZNorm` and `dblNZEps`; a nonpositive `dbltStar`
leaves only the second test. A lower bound comes from $z^*$ being "0" in this
sense, from the model over the box of the variables when this is bounded, from
an empty level set, or from a valid bound of the `Block`. With unbounded
variables only the first is usually available, and an absolute threshold
(`intWZNorm` 2) may never be reached when $f$ is large (say, a cost of
the order of $10^8$); in this case the method stops on the test with $t^*$ and
gives no lower bound. With `intWZNorm` 10, instead, the threshold `dblNZEps`
is relative to the norm of the first complete subgradient, and therefore to
the scale of $f$.
A caller that needs the bound, as the Benders decomposition does with its
master, sets `intCertBound` 1: then the test with $t^*$ alone does not stop
the method, which goes on until the second test certifies the bound (since
SMS++ 0.9.0).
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
or (almost) the accuracy that the method has currently achieved (bit 3), the
larger one if both are set
([`BundleSolver.cpp:6198-6344`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/src/BundleSolver.cpp#L6203-6349)).
In formulae, let $\bar\tau$ and $\underline\tau$ be the targets of $m_2$
and $m_1$, and $\bar f(x)$ and $\underline f(x)$ the current upper and
lower estimates of $f$ at the trial point ($\bar f_k$ and $\underline
f_k$ those of component $k$). With $v^* = \sum_k v_k^*$ and
$\Delta^* = D^*_t(z^*) + \sigma^*$, component $k$ then gets the cutoffs
$$
\bar u_k = \max \{\, \bar\tau - ( \bar f(x) - \bar f_k(x) ) \,,\,
           \bar f_k(\bar x) + v_k^* - m_2 \beta_k v^* \,\} , \qquad
\underline u_k = \min \{\, \underline\tau - ( \underline f(x) -
           \underline f_k(x) ) \,,\, \bar f_k(\bar x) + v_k^* +
           |m_1| \beta_k \Delta^* \,\} ,
$$
where $\beta_k = 1 / h$, with $h$ the number of hard components, shares
the required decrease among them. Its first term is the value that component $k$ has to
reach, given the current estimates of the others, and the second is its
share of the decrease; hence, the SS (NS) test holds when all the
components meet their share ([van Ackooij and Frangioni
2018](Z-bibliography.md#ref-vanackooij2018)). No cutoff is set when
either test already holds, nor while some component has no
linearization. The accuracy of bit 2 is $( \bar u_k - \underline
u_k ) / \max \{ 1 , |\bar f_k(\bar x)| \}$, and that given by either bit
is never below `dblRelAcc` $/ 1.01$.
In this loop `dblMinNrEvls` sets how many components are
evaluated in any case, and with `dblIncrCost` the others are evaluated anyway
when this is cheap with respect to a MP. For the NS, the target of $m_1$
(`dblm1`) is $f(\bar x) + (1 + m_1) v^*$ when $m_1 \le 0$, as in the shipped
configurations (e.g., $m_1 = -0.30$), and $f(\bar x) + v^* + m_1 \Delta^*$
when $m_1 > 0$ (the default 0.01), with the $\Delta^*$ defined above. Note that
both a SS and a NS may be possible when the target of $m_1$ is below that of
$m_2$ (e.g., when $|m_1| < m_2$ with $m_1 \le 0$), and then the SS is
preferred. Line 7 is a noise reduction, meant for oracles that do not deliver
the accuracy they promise, which shows in a "too negative" aggregate error.

*Management of t.* The rules for $t$ come in three layers, set by
`inttSPar1` and `dbltSPar3`. These are (i) a long-term strategy, chosen by bits 2
and 3 of `inttSPar1` (the default 12 selects the "balancing" one), (ii) the
counters `intMnSSC` and `intMnNSC` of consecutive SS and NS before $t$ may
grow or shrink, by factors in given ranges and always within [`dbltMinor`,
`dbltMaior`], and (iii) the heuristics that pick the new value out of the
data of the current iteration.

While some component has no subgradient yet (a vertical linearization,
which only cuts its domain, does not count), $t$ is `dbltEmpty` (`dbltMinor`
by default). Hence, the MP gives the point of the domain closest to the
stability center even when the 0-th component is not null, as in a Lagrangian
dual whose relaxed rows have a right-hand side (since SMS++ 0.9.0 this is done
for each component, while before it was done only when none of them had a
subgradient). An MP found empty with that $t$ may only be badly scaled, when
vertical linearizations of a far point cut it, and it is therefore solved
again with the previous $t$ before it is believed.

In the doubly stabilized mode each SS sets $t \leftarrow t (1 + \mu)$, with
$\mu$ the multiplier of the level constraint, as in the update of the
proximal parameter of [de Oliveira and Solodov
2016](Z-bibliography.md#ref-deoliveira2016) (Algorithm 2.4); hence, the
values $t (1 + \mu)$ are the proximal parameters implicitly chosen by the
level. With `intTDisc` $k > 0$, the first $k$ iterations of each call are
doubly stabilized and serve to discover $t$. After them the level row is
switched off, $t$ is set to the geometric mean of the last 5 values of $t (1
+ \mu)$, and the method goes on as a proximal one (both the geometric mean
and the switch are our construction). The default 0 keeps the doubly
stabilized method throughout.

In the level stabilization the level is $f(\bar x) - \Delta$, and an empty
level set makes it a valid lower bound. When a lower bound $LB$ is known,
$\Delta = (1 - m_l)( f(\bar x) - LB )$, with $m_l$ = `dblLStabM` (0.5 by
default). Otherwise $\Delta$ is exogenous. It starts from
`dblLStabDlt` $\cdot \max \{ |f(\bar x)| , 1 \}$ (`dblLStabDlt` is 0.1 by
default). It is then multiplied by `dblLStabIncr` (2 by default) when the gate
of `intMnSSC` opens, the last SS has decreased $f$ by at least $\Delta /$
`dblLStabIncr` and the model is accurate, i.e., $( f(x) - \check f(x) ) /
\max \{ |\check f(x)| , 1 \} \le$ `dblLStabSmall` ($10^{-2}$ by default,
$\check f$ being the cutting-plane model). The pure level stabilization also
has a device against stagnation, of our construction. After $\max \{ 3 ,$
`intMnNSC` $\}$ steps in which both the direction of the MP and the change of
$f$ are tiny w.r.t. the open gap $D^*_{t^*}(z^*) + \sigma^*$, with no sizable
change of $f$ in between, $\Delta$ is multiplied by `dblLStabIncr`$^2$, since
on the cycling cases that motivate the device one ordinary increase is at
once undone by the NS rule. When a lower bound leaves the gap $g$, $\Delta$ is
then kept within $[$`dblLStabDlt`$\cdot g , (1 - m_l) g]$. Furthermore, with the
pure level stabilization a NS after which the MP is unchanged, and the
multiplier of the level row is at most 1, multiplies $\Delta$ by
`dblLStabIncr` instead of shortening it (a level noise reduction), and `intMaxLevelNR` (5 by default) consecutive ones stop the
method with `kLowPrecision`.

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
nor at a SS of the doubly stabilized one.

The long-term strategies use the estimate $\varepsilon_U = (\sigma^* +
D^*_{t^*}(z^*)) / \max \{ |f(\bar x)| , 1 \}$ of the relative gap. The "soft"
one (bits 2-3 equal to 1) inhibits the decreases of $t$ at a NS whose
predicted decrease is "small", i.e., $|v^*| \le$ `dbltSPar2` $\cdot
\varepsilon_U \, \varepsilon$, with $\varepsilon$ the accuracy of the
stopping test. The "hard" one (2) does the same at a NS. Furthermore,
when $|v^*| \le$ `dbltSPar2` $\cdot \varepsilon_U \max \{ |f(\bar x)| ,
1 \}$ (i.e., $|v^*|$ is below `dbltSPar2` times the estimated gap
$\sigma^* + D^*_{t^*}(z^*)$), before the trial point is formed it sets $t$
to the value at which the sensitivity analysis of the MP predicts $|v^*|$
to reach that threshold (but not above $t^*$), and it solves the MP again.
Instead, the
"balancing" one (3, the default) inhibits the increases when $D^*_{t^*}(z^*)
\le$ `dbltSPar2` $\cdot \sigma^*$ and the decreases when `dbltSPar2` $\cdot
D^*_{t^*}(z^*) \ge |\sigma^*|$ (`dbltSPar2` is $10^{-3}$ by default). Bit 4
adds the "endgame" rule, which decreases $t$ regardless of the other rules
when $D^*_{t^*}(z^*)$ is below a tenth of the accuracy $\varepsilon$ of the
stopping test.

*The metric.* With `set_metric()` the MP has the diagonal metric $w$ of
[§19.2](19-nondifferentiable.md#sec-19-2), and the norm of $z^*$ in the
stopping test and in the heuristics of $t$ is
$( \sum_i w_i ( z^*_i )^2 )^{1/2}$, while the Lipschitz constants of the
components stay Euclidean (since SMS++ 0.9.0). The file `strMetricFile`,
if given, holds the metric with which the MP is formed. The method can also
update the metric by itself, at up to `intMetricUpd` serious steps (since
SMS++ 0.9.0; 0, the default, keeps the metric given, if any); the
parameter is ignored with a stabilization other than the proximal one, and
with the fixed curvature of the dual MP (`intMPFixQuad`). The complexity
bounds of the methods of the bundle family depend on the instance through
the product of $\sum_i ( x^*_i - x^0_i )^2 / w_i$, the squared distance of
the optimum from the starting point, and of $\sum_i w_i G_i^2$, with $G_i$
a bound on the $i$-th component of the subgradients; by Cauchy-Schwarz, the
product is smallest for $w_i \propto | x^*_i - x^0_i | / G_i$. At a
serious step the distance is estimated by that ($\Delta_i$) of the
stability center from the starting point, and $G_i$ by the sum of the
bounds that the `Function`s of the hard components give on the $i$-th
component of their subgradients (`get_Lipschitz_constants()`, which
`LagBFunction` computes from the `BoxSolver` of its inner `Block`), or by
the largest $| g_i |$ of the linearizations in the bundle when some of them
gives none. A coordinate that has not moved gets the average $m$ of the
$\Delta_j G_j$, i.e., the candidate is $w'_i = ( \Delta_i + m / G_i ) /
G_i$, normalized to the geometric mean of the current weights (to which $t$
is tuned). It is taken only if some weight changes by a factor
`dblMetricWorth` at least, and the weights then move a fraction
`dblMetricStep` of the way to it on a logarithmic scale, which damps the
noise of the estimates. It is fair to remark that such an estimate is only
as good as its distances; hence, when the method without a metric hardly
moves from the starting point, its first serious steps say little about
$x^*$, and a metric given at the start (say, from the duals of a continuous
relaxation) is usually preferable. On the Lagrangian dual of the
fixed-charge network design problem, the updates together with the
structural scaling of the relaxed constraints of the `LagrangianDualSolver`
(`intRowScaling` 1, [§14.2](14-lag-benders-bfunction.md#sec-14-2)) solve
the most instances among the scalings that we compared; yet only the
scaling is a default, and the updates have to be asked for, since with the
bundle kept across changing problems they can stall the method, and with
the stopping test of `dbltStar` in the norm of the metric they can miss a
stop at tight accuracy.

*Management of the bundle.* At most `intBPar2` linearizations are kept
per component, between `intBPar4` and `intBPar3` new ones are fetched
from it at each evaluation, and those unused in the last `intBPar1` MPs
are removed. However, the maximum number actually requested may grow with the
accuracy, unless `intBPar6` is 0 (the default), which keeps it at
`intBPar3`. Let $\rho =$ `dblRelAcc` $/ \varepsilon_U < 1$ be the ratio
between the required and the estimated relative gap, $\beta$ =
`dblBPar5` (30 by default) and $b$ = `intBPar4` if $\beta > 0$,
`intBPar3` otherwise. The number is then $b + [\beta \rho]$, $b + [\beta
\sqrt\rho]$ or $b + [\beta / \log_{10}(1 / \rho)]$ for `intBPar6` 2, 3
and 4, and $b$ changed by one every $|\beta|$ iterations for 1, always
truncated and clipped to $[$`intBPar4`$,$ `intBPar3`$]$. These are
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
(2 by default). Finally, bits 0-1 of `intBPar7` choose how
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
user of the pool (cf. the Doxygen of `intBPar7` for the higher bits). With
`dblCmpAggr` in $(0, 1]$, the hard components are summed into about $1
/$ `dblCmpAggr` groups, each a `C05SumFunction`
([§13.5](13-function-family.md#sec-13-5)), which gives a smaller MP and
a coarser model (i.e., typically cheaper iterations, but more of
them). With `intCmpAggrRule` 0 the components are assigned to the
groups at random (with the seed `intCmpAggrSeed`, 42 by default), and
with 1 by the norm of their linearization at the starting point, so as
to group components of similar scale. With 2 and 3 they are grouped by
their sets of active variables, so that the components of a group share
as many or as few variables as possible.

*Form of the master problem.* With `intMPV2Form` 0, the default, the
MP is in the displacement form, i.e., in the variable $d = x - \bar x$,
where a cut with subgradient $g_i$ and linearization error $\alpha_i$
at $\bar x$ reads $v \ge \langle g_i , d \rangle - \alpha_i$; its
constants are close to 0 at the cuts that matter, but they shift at each
move of $\bar x$. With 1 the MP is in the iterate form, in the variable
$x$, where the same cut reads $v \ge \langle g_i , x \rangle +
f(\bar x) - \alpha_i - \langle g_i , \bar x \rangle$ and its constant does not
depend on $\bar x$. Clearly, the two problems are equivalent, and the iterate
form is required by `intIntVars` 1. In the displacement form of the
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
$z$ fixed to 0, and there the parameter is always taken as 0. With
`intMPFixQuad` 1 (since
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
whose rows differ by orders of magnitude.

<span id="tab-19-1"></span>**Table 19.1.** Main parameters of
`BundleSolver`, with their default values.

| Parameter | Default | Meaning |
|---|---|---|
| `intMPStbl` | 0 | stabilization: 0 proximal, 1 level, 2 doubly stabilized, 3 none, 4 trust region |
| `intMPPrimal` | 0 | 1 for the primal MP, 0 for the dual one |
| `strMPBSolverCfg` | empty | `BlockSolverConfig` of the `:Solver` of the MP |
| `intDoEasy` | 1 | bit-wise: easy components, and which of their duals are kept |
| `dblRelAcc`, `dblAbsAcc` | $10^{-6}$, $+\infty$ | accuracy $\varepsilon$ of the stopping test |
| `dbltStar` | 100 | $t^*$ of the stopping test |
| `dblNZEps`, `intWZNorm` | 0, 2 | when $z^*$ is "0": threshold, norm and scaling |
| `dblm1`, `dblm2`, `dblm3` | 0.01, 0.99, 0.99 | NS, SS and noise reduction tests |
| `dbltInit`, `dbltMinor`, `dbltMaior` | 1, $10^{-6}$, $10^{6}$ | initial, minimum and maximum $t$ |
| `inttSPar1` | 12 | bit-wise choice of the $t$-strategies |
| `intMnSSC`, `intMnNSC` | 0, 3 | consecutive SS / NS before $t$ changes |
| `intBPar1`, `intBPar2` | 10, 100 | age of removal, linearizations per component |
| `intBPar3`, `intBPar4` | 1, 1 | maximum / minimum new linearizations per evaluation |
| `dblMinNrEvls` | 0 | components evaluated before the SS/NS tests |
| `dblCmpAggr` | 0 | aggregation of the hard components |
| `intIntVars` | 0 | 1 keeps the integer `Variable`s integer |
| `dblMPXRefTol` | 0 | how far the stability center moves before the cuts of the dual MP are moved with it, 0 at each move (since SMS++ 0.9.0) |
| `intCertBound` | 0 | 1: no stop on the test with $t^*$ alone, only when the bound is certified (since SMS++ 0.9.0) |
| `intMetricUpd` | 0 | serious steps at which the metric of the stabilizing term may be updated, 0 none; proximal stabilization only (since SMS++ 0.9.0) |
| `dblMetricWorth`, `dblMetricStep` | 2, 0.5 | change of a weight that makes an update worth it, step of an update (since SMS++ 0.9.0) |
| `strMetricFile` | empty | text file with the number of `Variable`s and a weight for each, the initial metric (since SMS++ 0.9.0) |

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
theorem gives no guarantee.

*Easy components, restarts and states.* With `intDoEasy` nonzero, the
components that allow it (a `LagBFunction` whose inner `Block` is a
Linear Program) enter the MP with their whole inner `Block`, as in
[Frangioni and Gorgone 2014](Z-bibliography.md#ref-frangioni2014). Its
bits choose what is kept of them. Bit 1 (+2) keeps the reduced costs of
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
23 use the copies. With `intRstAlg` (2 by default) one chooses what a
new `Block` resets. With bit 0 the algorithmic parameters are kept, with bit 1
the starting point is read from the `Variable`s (otherwise it is 0), and with
bit 2 each call of `compute()` after the first empties the bundle and
starts as the first one, which is mostly useful for measuring the gain of
the re-optimization. Bit 0 of `intFrcLstSS` ensures that
all the hard components have been evaluated last at the point returned
by `get_var_solution()`, as needed to read other results of the
components (e.g., the primal solution of a `LagBFunction`), possibly at
the cost of a further evaluation of all of them. Bit 1 makes the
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
indices in `vintNoEasy` are treated as hard components even if they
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
iterate form (`intMPV2Form` 1), and either proximal or level (a mixed-integer
quadratic program) or with the trust region or no stabilization (a
mixed-integer linear one). Its `:Solver` must keep the integrality, with the
tolerance `dblIntFeasTol` that `BundleSolver` passes to it at each call
(since SMS++ 0.9.0; 0 by default, which the `:Solver` takes as the smallest
value it allows), and a
relative gap tighter than `dblRelAcc`. We are then in the stabilized
cutting-plane method of [van Ackooij et al.
2016](Z-bibliography.md#ref-vanackooij2016), with the stabilization relaxed by
degrees as in [Baena et al. 2020](Z-bibliography.md#ref-baena2020)
([`BundleSolver.h:3199-3305`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/BundleSolver.h#L3225-3331)).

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
`integer_step()`. At line 15, the linearization of a component cuts $x$ away
when it is above the value $v^k$ that the MP gives to that component at $x$,
which makes the step a null one whatever the other components return;
`dblMinNrEvls` and `dblIncrCost` may still require more evaluations, as in the
continuous method. With the trust region, line 5 has the box $\| x - \bar x
\|_\infty \le t$ in place of the proximal term. Lines 8-9 then enlarge the
region by the fraction $p$ = `dblIntRad` of the whole one (the binary variables
by a local branching constraint, a variable with no finite bound by $t$,
multiplied by `dblmxIncr` at each enlargement), so that after $\lceil 1 / p
\rceil$ enlargements it is the whole one. With only binary variables, a region
in which the center is optimal is then excluded by the reverse local branching
constraint, and a stabilized MP that these constraints make empty is taken as a
local optimum. The local branching constraint is $\sum_{j : \bar x_j = 1} (1 -
x_j) + \sum_{j : \bar x_j = 0} x_j \le \kappa$, the sums running over the
binary variables, which limits to $\kappa$ the number of those that differ from
$\bar x$ (the local branching constraint of [Fischetti and Lodi
2003](Z-bibliography.md#ref-fischetti2003), used in the stabilized Benders'
method of [Baena et al. 2020](Z-bibliography.md#ref-baena2020)), and the
reverse one is the same sum $\ge \kappa + 1$
([`MasterProblemBlock.h:1847-1898`](https://gitlab.com/smspp/smspp/-/blob/develop/include/MasterProblemBlock.h#L1847-1898)).
With the proximal term, $t_{max}$ is `dbltMaior` and $m_{incr}$ is `dblmxIncr`.
At line 12, $\ell$ is the value of the MP less the gap of its `:Solver`; if
that MP is unbounded, $t$ is increased tenfold and the stabilization is kept
from then on. All the parts of [Algorithm
19.1](19-nondifferentiable.md#alg-19-1) that need the multipliers of a
continuous MP (the noise reduction, the rules for $t$, the removal of
linearizations) are skipped, and $t$ never decreases. With the level
stabilization, a level variant of the same paper is used instead, which also
solves the cutting-plane MP whenever a level set is empty.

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
runs the same method, with the components evaluated concurrently on at most
`intMaxThread` threads (a parameter that `BundleSolver` ignores). Its parameter
`intParFrm` chooses whether the results are consumed in the order in which they
complete (0, the default, which is not reproducible) or in a fixed order (1),
possibly processing exactly the components that the sequential method would (3)
or all of them at each iteration (5); `dblPoolingInt` is accepted but has no
effect. Since SMS++ 0.9.0, the thread that ends the evaluation of a component
is given the next one before the linearizations of the former are gathered,
and hence it does not wait for them. In completion order this is done whenever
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

`BDMinQuadSolver` is a `:CDASolver` for the primal MP of `BundleSolver`, i.e.,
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
It handles the proximal and the doubly stabilized MP with a linear 0-th
component, and (since SMS++ 0.9.0) the diagonal metric of the proximal term,
which it sees as the Euclidean term in the variables $\delta$ with
$d = S \delta$ and $S = diag( \sqrt{w} )$: the rows and the linear part
are multiplied by $S$, and the box is divided by it. A change of the metric
only rebuilds the state of BDMinQuad, and the bundle of the MP is kept. It
throws `std::invalid_argument` on the dual MP, easy components,
linear constraints, a hosted `Block`, integer coordinates, a quadratic 0-th
component, the scaling of the components, a concave component, a hard
component that is not a `PolyhedralFunctionBlock`, a center out of the box,
and every stabilization other than the proximal and the doubly stabilized one
(i.e., the level alone, the trust region and none). Its tolerances are
`dblRelAcc`, on the relative duality gap, and `dblFAccSol`, on the feasibility
of the multipliers (since SMS++ 0.9.0), a value out of $(0, \infty)$ giving
the built-in $10^{-6}$. Also since SMS++ 0.9.0, `intBDMQQMode` chooses how the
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
kernels on the machine at hand. These are fixed when the module is
built (they are measured at configure time into `bdmq_costs.h` of the
build tree, or the shipped ones are used when the CMake option
`BDMQ_CALIBRATE` is off), and no parameter of the `Solver` selects them.
Since both ways compute the same reduced costs, the pricing mode only
affects the cost of a pass. Since SMS++ 0.9.0, `dblLwCutOff` and
`dblUpCutOff`, in the frame of the `Objective` of the MP, stop the solve
with `kCutOff` at the first restricted optimum at which a point (whose
value `get_ub()` then returns) or a bound (which `get_lb()` returns, and
only with no box) reaches them, which is how the cutoff that
`MasterProblemBlock::set_improvement_cutoff()` sets is honored.
A `kCutOff` with no point, which only the upper cutoff gives, is returned
by `solve_master()` with no solution read.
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
| `Polyak` | `Stepsize` | constant $\beta$, level at the best lower bound | [Polyak 1969](Z-bibliography.md#ref-polyak1969) |
| `ColorTV` | `Stepsize` | $\beta$ changed by green, yellow and red iterations (default) | [Barahona and Anbil 2000](Z-bibliography.md#ref-barahona2000) |
| `FumeroTV` | `Stepsize` | level moving from the lower bound to the best value | [Fumero 2001](Z-bibliography.md#ref-fumero2001) |
| `Volume` | `Deflection` | the modified Volume algorithm (default) | [Bahiense et al. 2002](Z-bibliography.md#ref-bahiense2002) |
| `PrimalDual` | both | simple or weighted averages | [Nesterov 2009](Z-bibliography.md#ref-nesterov2009) |

`Polyak` and `FumeroTV` need a finite lower bound on $f$, given by the `Block`
or by the components, and throw without one, while `ColorTV` does not. We
remark that the first three rules of the table are *target value* ones, i.e.,
$\nu_i = \beta_i ( f(\bar\lambda_i) - f^{lev}_i ) / \| d_i \|^2$ with $\beta_i
\in (0, 2)$, and they differ in the choice of $\beta_i$ and of the level
$f^{lev}_i$. `PrimalDual` chooses the stepsize and the deflection together,
and it plays both roles when it is named in `strStepsize`. With
`strDeflection` empty or `none` there is no deflection, i.e., $\alpha_i = 1$,
and each step is serious; otherwise the `Deflection` decides whether
$\bar\lambda$ moves (`do_SS()`).
The parameters of the rules are as follows. `Polyak` has $\beta_i =$
`dblPolyakBeta` ($10^{-2}$ by default) and the level at the best lower
bound. `ColorTV` calls an iteration green if $d_i^\top g_i \ge 10^{-6}$ and $f$
has decreased by a relative $10^{-6}$ at least, yellow if $d_i^\top g_i
< 10^{-6}$ but $f$ has decreased, and red otherwise. Starting from
`dblColorBeta0` (1), it doubles $\beta$ after `intColorGreen` (1)
consecutive green iterations (while $\beta < 2$). It multiplies $\beta$
by 1.1 after `intColorYellow` (400) yellow ones and by 0.67 after
`intColorRed` (10) red ones (while $\beta > 5 \cdot 10^{-4}$). Its level
starts 5% below the first value. Whenever the value comes within 5% of
it, the level is lowered by 2.5% of its absolute value, and at least to 5%
below the value, but never below the best lower bound. Near 0 the rule is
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
Finally, `intResetAlg` (0 by default) chooses what is reset at each call
of `compute()` after the first: bit 0 the rules, as after
a change of the function, and bit 1 the stability center, which is then
read from the `ColVariable`s. We can now state the method.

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
incremental variant), `compute()` returns `kLowPrecision`.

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
the `Objective` of the sub-`Block`, which its `:Solver` does not see. Under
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
`intFWOnReject` rules what happens. The direction 2 needs `strFWMPBCfg`, the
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
`dblFWStep` (0.75 by default), and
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
intWZNorm            0
dblRelAcc         1e-6 # relative accuracy required to solution
dblNZEps          1e-4
dbltStar         -1e+3
dblm1            -0.30
dbltInit          1e+4
str_LDSlv_ISName BundleSolver         # the inner Solver used by
                                      # LagrangianDualSolver
strMPBSolverCfg  MPBCfg.txt
```

The bundle stops on the second test of line 5 alone ($t^* < 0$), in the
infinity norm and with an absolute threshold: with the structural scaling of
the rows of `LagrangianDualSolver`
([§14.2](14-lag-benders-bfunction.md#sec-14-2)), the $i$-th component of $z^*$ is the residual of row $i$ relative to its
side, so that the test is the relative feasibility test of the LP solvers,
and the same `dblNZEps` stops all the instances of the batteries within
$10^{-6}$ of the optimum, while a fixed $t^*$ does not (since SMS++ 0.9.0).
The bundle starts from $t = 10^4$ (line 6; since SMS++ 0.9.0), since the
scaling divides the multiplier of each capacity by its side and the scaled
space wants a larger initial $t$: from $t = 10$, most of the iterations on the
`Canad` instances were serious steps along the same $z^*$ while $t$ grew.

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
[`SMS++/PolyhedralFunctionBlock/MPBCfg-BDMQ.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SMS++/PolyhedralFunctionBlock/MPBCfg-BDMQ.txt)
registers it with its default parameters, and the list `MPBSolvers.txt` of the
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

