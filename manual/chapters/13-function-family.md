# 13. The Function family {#ch-13}

[Source: [`SMS++/include/Function.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h), [`C05Function.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05Function.h),
[`C15Function.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C15Function.h), [`LinearFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/LinearFunction.h), [`DQuadFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/DQuadFunction.h),
[`QuadFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/QuadFunction.h), [`PolyhedralFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/PolyhedralFunction.h), [`PolyhedralFunctionBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/PolyhedralFunctionBlock.h),
[`C05SumFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05SumFunction.h)]

We are concerned in this chapter with the `Function`s, i.e., the objects
that supply the value inside an `FRowConstraint` (its left-hand side) and
inside an `FRealObjective`, and that are also the mathematical content of the
two hybrids of `Block` and `Function` of
[Chapter 14](14-lag-benders-bfunction.md#ch-14). We describe the hierarchy
and the idea on which the algorithms rely, i.e., the *linearization
pools* of `C05Function`, together with the `Modification`s by which a
`:Solver` reuses them.

We start from the base `Function`, with the properties it advertises
([§13.1](13-function-family.md#sec-13-1)), and from the first-order
information of `C05Function` and its pools
([§13.2](13-function-family.md#sec-13-2)). Then we give the vocabulary by
which a change of a function is described, and we prove what a `:Solver` can
keep of its work in each case ([§13.3](13-function-family.md#sec-13-3)).
The second-order information of `C15Function`
([§13.4](13-function-family.md#sec-13-4)) and the leaf classes with a closed
form ([§13.5](13-function-family.md#sec-13-5)) follow; we close with a
pointer to the hybrids of [Chapter 14](14-lag-benders-bfunction.md#ch-14)
([§13.6](13-function-family.md#sec-13-6)) and with the idioms
([§13.7](13-function-family.md#sec-13-7)).

![Figure 13.1. Part of the `Function` hierarchy: from the base `Function` through `C05Function` (first-order information) and `C15Function` (second-order information) to some of the leaf classes; `QuadFunction` (derived from `DQuadFunction`) and `C05SumFunction` (derived from `C05Function`) are not drawn.](../figures/Function-doxy.svg){#fig-13-1}

## 13.1 The base `Function` {#sec-13-1}

A
[`Function`](https://smspp.gitlab.io/smspp-project/d9/dd8/class_s_m_spp__di__unipi__it_1_1_function.html)
is a real-valued function of a set of *active* `Variable`s. Like `Constraint`
and `Objective`, it derives from both
[`ThinVarDepInterface`](https://smspp.gitlab.io/smspp-project/da/df9/class_s_m_spp__di__unipi__it_1_1_thin_var_dep_interface.html)
(it depends on a set of `Variable`s) and `ThinComputeInterface` (it must be
`compute()`-d, possibly at significant cost). Its value type is
`FunctionValue` (a `double`). The base class exposes only *values*:
`compute()` evaluates the function at the current values of its active
`Variable`s, and `get_value()` reads the result, while first- and second-order
information, and any specific algebraic form, are left to the derived classes.

The base `Function` also *advertises* some mathematical properties on which a
`:Solver` can rely to choose its algorithm, through a family of predicates
([`Function.h:588-644`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h#L588-644)):
`is_convex()` and `is_concave()`, `is_linear()`, defined as `is_convex() &&
is_concave()`, and `is_lower_semicontinuous()`, `is_upper_semicontinuous()`
and `is_continuous()`, which holds when both of the former do. A bundle method
(cf. [Chapter 19](19-nondifferentiable.md#ch-19)), for example, checks
`is_convex()` (or `is_concave()`) before treating the linearizations as
subgradients (or supergradients), and a `:Solver` that requires a continuous
objective can check `is_continuous()` in the same way. The base class returns the conservative
`false` to `is_convex()` and `is_concave()`, but `true` to the two
semicontinuity predicates (hence to `is_continuous()`); a concrete
`:Function` overrides them to declare the structure it has (a discontinuous one
has to override the latter), as `PolyhedralFunction` does by returning `true`
to `is_convex()` or to `is_concave()` according to the sense given to its
constructor.

Three further facts about the base class should be kept in mind. First,
a `Function` reports its `Modification`s to *one* `Observer`
([Chapter 8](08-modification-janus.md#ch-8)), typically the
`FRowConstraint`, `FRealObjective` or `Block` that contains it. Second, a
`Function` can be evaluated *approximately*: a caller may accept a
lower and an upper estimate of the value (`get_lower_estimate()` and
`get_upper_estimate()`), provided they are accurate enough, which makes
inexact bundle and Benders methods possible.

Whether the estimates are "accurate enough" is decided by four parameters that
a `Function` has besides those of `ThinComputeInterface` (`intMaxIter`,
`intMaxThread`, `intEverykIt`, `dblMaxTime` and `dblEveryTTm`, cf.
[§6.4](06-solver.md#sec-6-4)). Their meaning is that of the homonymous
parameters of a `Solver`, with the value of the function in place of the
optimal value
([`Function.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h),
`dbl_par_type_F`). With $ub$ and $lb$ the upper and the lower estimate,
`compute()` can stop when $ub - lb \le \epsilon_r \max \{ |lb| , 1 \}$, where
$\epsilon_r$ is `dblRelAcc` ($10^{-6}$ by default), or when $ub - lb \le
\epsilon_a$, where $\epsilon_a$ is `dblAbsAcc` ($\infty$ by default, i.e.,
only the relative test is made). It can also stop when $lb \ge$ `dblUpCutOff`
or $ub \le$ `dblLwCutOff` ($+\infty$ and $-\infty$ by default), since either
condition certifies that the value is at least, or at most, the cutoff. A
`LagBFunction` and a `BendersBFunction` pass these parameters to the `:Solver`
of their inner `Block`, with the absolute accuracy and the cutoffs divided by
the weight $w$ of its `Objective`, which the inner `:Solver` does not see
(cf.
[§14.1](14-lag-benders-bfunction.md#sec-14-1)); a `LagBFunction`, whose value
is $w v + y b$ with $v$ the value of the inner `:Solver` and $y b$ the linear
term of the dualized constraints, which the inner `:Solver` does not see
either, gives it a cutoff $c$ as $( c - y b ) / w$, anew at each `compute()`
(since SMS++ 0.9.0; before, as $c / w$, which is not the same cutoff unless
$y b = 0$). With $w = 0$ the three are
not passed at all; with $w < 0$ a `LagBFunction` does not pass them either,
while a `BendersBFunction` divides the accuracy by $|w|$ and exchanges the
roles of the two cutoffs. Hence, a caller that only
needs to know on which side of a given value the function lies can have the
inner problem stopped (possibly well) before optimality.

Third, a `Function` does *not* register with its active `Variable`s. A
free-floating `Function` has no way of knowing whether it is a part of some
`Constraint` or `Objective`, and therefore the responsibility of registering
with the `Variable`s falls on the `ThinVarDepInterface` that *uses* the
`Function` (the `FRowConstraint`, the `FRealObjective`, and so on). When a
`Variable` is added to or removed from the `Function`, the `Function` issues a
`FunctionModVars`, which the containing object observes and reacts to by
registering with that `Variable`, or unregistering from it
([`Function.h:93-123`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h#L93-123)).
Hence, a `Function` is normally handed to a carrier (`set_function()`,
[§5.3](05-variable-constraint-objective.md#sec-5-3)) that takes care of this,
and one does not hold a bare `Function` expecting it to maintain its
dependencies.

## 13.2 `C05Function`: first-order information and linearization pools {#sec-13-2}

[`C05Function`](https://smspp.gitlab.io/smspp-project/dd/d96/class_s_m_spp__di__unipi__it_1_1_c05_function.html)
extends `Function` with *first-order* information, not necessarily continuous,
in the form of *linearizations*. Assuming that the active `Variable`s are
single reals (`ColVariable`s), a linearization is an affine function $L(x) = g
x + \alpha$, defined by a real $n$-vector $g$ and a scalar $\alpha$.
Geometrically it is an object in the graph space $\mathbb{R}^{n+1}$ that, for
a convex function, supports the graph from below (a subgradient inequality),
and for a concave one from above.

For many of the structured functions of SMS++ a linearization is a (more or
less cheap) by-product of the computation of the value, the canonical case
being the Lagrangian function of a structured problem
([`C05Function.h:97-136`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05Function.h#L97-136)).
Let $U$ be a set, $c$ a vector, $A$ a matrix and $b$ a vector of compatible
sizes, and consider

$$
\begin{aligned}
(P) \quad & \max \{\, c u : A u = b ,\; u \in U \,\} , \\
& f(x) = \max \{\, c u + x (b - A u) : u \in U \,\} ,
\end{aligned}
\tag{13.1}
$$

where the maximum is assumed to be attained for every $x$ (e.g., $U$
compact and nonempty). The following is the property on which the
Lagrangian machinery of [Chapter 14](14-lag-benders-bfunction.md#ch-14)
rests.

<span id="lem-13-1"></span>**Lemma 13.1.** *For each $\bar u \in U$, the
affine function $L_{\bar u}(x) = c \bar u + x (b - A \bar u)$ satisfies
$L_{\bar u}(y) \le f(y)$ for all $y$. If, furthermore, $\bar u$ is optimal in
(13.1) at $\bar x$, then $L_{\bar u}(\bar x) = f(\bar x)$, and $g = b - A \bar
u$ is a subgradient of $f$ at $\bar x$, i.e., $f(y) \ge f(\bar x) + g (y -
\bar x)$ for all $y$. In particular, $f$ is convex.*

*Proof.* For all $y$, $\bar u$ is feasible for the maximization that
defines $f(y)$, hence $f(y) \ge c \bar u + y (b - A \bar u) =
L_{\bar u}(y)$. If $\bar u$ is optimal at $\bar x$, then $f(\bar x) =
c \bar u + \bar x (b - A \bar u) = L_{\bar u}(\bar x)$, and
$L_{\bar u}(y) = L_{\bar u}(\bar x) + g (y - \bar x) = f(\bar x) +
g (y - \bar x)$, which with the first part gives the subgradient
inequality. Finally, $f$ is the pointwise maximum of the affine
functions $L_u$, $u \in U$, and therefore convex. $\square$

The same argument with $\bar u$ an $\varepsilon$-optimal solution at
$\bar x$ gives $f(y) \ge f(\bar x) - \varepsilon + g (y - \bar x)$,
i.e., an $\varepsilon$-subgradient (see [Hiriart-Urruty and Lemaréchal
1993](Z-bibliography.md#ref-hiriarturruty1993), chapter XI, for the
$\varepsilon$-subdifferential); this is why a linearization may
"refer to several points", and one point may provide several
linearizations. `LagBFunction` exploits this mechanism
([Chapter 14](14-lag-benders-bfunction.md#ch-14)).

`C05Function` organizes linearizations into two *pools*.

- The *local pool* is tied to the last point $x$ at which `compute()` was
  called, and it is entirely reset when `compute()` is called again. It is
  meant to hold the linearizations "significant at $x$" (for a convex
  function, $\varepsilon$-subgradients at $x$; for a concave one,
  $\varepsilon$-supergradients; for a smooth one, the gradient), and its
  maximum size is the parameter `intLPMaxSz`, 1 by default.
- The *global pool* persists across `compute()` calls and is the basis of
  *reoptimization*: it holds linearizations (or the information to compute
  them, such as $\bar u$ in [Lemma 13.1](13-function-family.md#lem-13-1)) that
  remain valid as the point moves. Hence, a method that evaluates the function
  at many nearby points (a bundle method, a cutting-plane method) can reuse
  them instead of computing them again. Linearizations are moved from the
  local to the global pool, combined with
  `store_combination_of_linearizations()` (the convex combination of some of
  them, with given multipliers), and there is usually one "important"
  combination, the one that certifies optimality at the end of the solution of
  a problem in which $f$ is minimized. The maximum size of the global pool is
  the parameter `intGPMaxSz`, 0 by default (a smooth function needs none), and
  the base class refuses any value of the two parameters other than the
  defaults. Other values are accepted by the classes that do have pools:
  `PolyhedralFunction` any $\text{intLPMaxSz} \ge 1$ and $\text{intGPMaxSz}
  \ge 0$, and so do `LagBFunction` and `BendersBFunction` (the former since
  SMS++ 0.9.0; before, it took any value), which throw `std::invalid_argument`
  on the other values and pass
  `intLPMaxSz` to the `:Solver` of the inner `Block` (as `intMaxSol` and
  `intMaxDSol`, respectively), since each solution of the inner problem gives
  one linearization.

The accuracy of a linearization is measured by its *linearization error*:
for a convex $f$ and a linearization $(g, \alpha)$ computed at $x$ one has
$f(x) \ge g x + \alpha$, and the linearization is an $\varepsilon$-subgradient
at $x$ when $f(x) - (g x + \alpha) \le \varepsilon$ (the concave case is
symmetric). Three parameters of `C05Function`
([`C05Function.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05Function.h),
`dbl_par_type_C05F`) determine which linearizations are reported, and
therefore stored in the local pool. Of these, `dblRAccLin` and
`dblAAccLin`, both 0 by default (i.e., only exact linearizations are
reported), require that

$$
f(x) - (g x + \alpha) \le \text{dblRAccLin} \cdot \max \{ |f(x)| , 1 \}
\quad \text{and} \quad
f(x) - (g x + \alpha) \le \text{dblAAccLin} .
$$

Note that $f(x)$ may only be known to within its estimates, and therefore the
concrete class uses the available bound in its place (typically the upper
estimate, for a convex function). A `LagBFunction` passes the two parameters
to the inner `:Solver` as `dblRAccSol` and `dblAAccSol`, a `BendersBFunction`
as `dblRAccDSol` and `dblAAccDSol`, since the error of the solution of the
inner problem is that of the linearization (cf. [Lemma
13.1](13-function-family.md#lem-13-1)). The third, `dblAAccMlt` ($10^{-10}$ by
default), is the tolerance on the multipliers $\theta_1 , \ldots , \theta_n$
given to `store_combination_of_linearizations()` and
`set_important_linearization()`. For the usual unitary simplex these have to
satisfy $\theta_i \ge - \text{dblAAccMlt}$ and $| 1 - \sum_i \theta_i | \le n
\cdot \text{dblAAccMlt}$; the tolerance is absolute, since the simplex is
(rather) well scaled.

The linearization machinery is supported by a family of abstract
`Modification`s ([Chapter 8](08-modification-janus.md#ch-8)), the
`C05FunctionMod`s, which describe how a change of the data of the function
affects its value and its pools, and which are the subject of the next
section.

## 13.3 Modifications, directionality, and reoptimization {#sec-13-3}

The `Modification`s of the `Function` family describe in some detail *how* a
function has changed, in order to allow a `:Solver` to *reoptimize*, i.e., to
reuse the work it has already done instead of starting over.

### Directionality of a value change: `FunctionMod`

The base `FunctionMod` describes a change of the *values* of a function, and
its payload, the extended real returned by `shift()`, encodes the
predictability and the direction of the change
([`Function.h:813-893`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h#L813-893)
and the comment of `shift()`). Writing $f$ and $f'$ for the function before
and after the change, the four cases are the following.

- A finite `shift()` $s$: $f'(x) = f(x) + s$ for all $x$ (the constant
  term of the function changed).
- $+\infty$ (`INFshift`): the values changed unpredictably but
  monotonically upwards, i.e., $f'(x) \ge f(x)$ for all $x$.
- $-\infty$ (`-INFshift`): symmetrically, $f'(x) \le f(x)$ for all $x$.
- NaN (`NaNshift`, to be tested with `std::isnan()`, never with `==`):
  the values changed unpredictably all over the space. The set of
  active `Variable`s, however, is unchanged, changes of it having
  their specific `Modification`.

We now state what a `:Solver` can keep in each case, for the minimization
of $f$ over a set $X$ that does not change, with $v = \inf_X f$ and $v' =
\inf_X f'$.

<span id="lem-13-2"></span>**Lemma 13.2.** *Let $\ell \le v \le u$ be a lower
and an upper bound known before the change, and let $\hat x \in X$ be a point
with known value $f(\hat x)$. (i) If `shift()` is finite, $\ell + s \le v' \le
u + s$ and $f'(\hat x) = f(\hat x) + s$. (ii) If it is $+\infty$, then $\ell
\le v'$, while no upper bound survives. (iii) If it is $-\infty$, then $v' \le
u$, and $v' \le f(\hat x)$, while no lower bound survives. (iv) If it is NaN,
no bound survives.*

*Proof.* (i) Taking the infimum over $X$ of $f' = f + s$ gives
$v' = v + s$. (ii) For all $x \in X$, $f'(x) \ge f(x) \ge v \ge \ell$,
hence $v' \ge \ell$. (iii) $v' \le f'(\hat x) \le f(\hat x)$, and for
all $x \in X$, $v' \le f'(x) \le f(x)$, whence $v' \le v \le u$.
That no other bound survives in (ii), (iii) and (iv) is seen by
taking $f' = f + t$ for a constant $t$ of the appropriate sign (or of
either sign) and arbitrarily large modulus, which is compatible with the
information given. $\square$

Hence, the more a `:Solver` knows about the direction of a change, the
more of its previous work it can keep, since after an exact shift its
bounds and known values hold up to the translation by $s$, after a
monotone change only the bounds on one side survive, and in the NaN case
it has, in general, to start afresh. For a maximization the roles of (ii)
and (iii) are exchanged. The same reasoning applies to the linearizations
of a convex $f$, in that a linearization $L \le f$ stays below $f'$ in
case (ii), and $L + s$ is a linearization of $f'$ in case (i).

Between the finite shift and the three infinite cases lies the one in which
the change is not the same at every point, but it is known to lie in an
interval (since SMS++ 0.9.0): the issuer of a `FunctionMod` says with
`set_shift_interval( lo , hi )` that $lo \le f'(x) - f(x) \le hi$ for all
$x$, either end possibly infinite, and leaves `shift()` as it is, so that a
`:Solver` that does not know the interval reacts as it always did. One that
knows it reads `shift_lower()` and `shift_upper()`, which combine the
interval with what `shift()` says (a finite $s$ gives $[ s , s ]$,
`INFshift` a lower end not below 0, `-INFshift` an upper end not above 0, NaN
nothing); with no interval set, the default is $[ -\infty , +\infty ]$, and
the two ends say exactly what `shift()` says. The argument of
[Lemma 13.2](13-function-family.md#lem-13-2) then gives $\ell + lo \le v'
\le u + hi$, while the known values at the points survive only if $lo =
hi$. This is the case, e.g., of a change $\Delta c$ of the linear costs of
a function of $x$ ranging in a box $[ l , u ]$, whose value changes by
$\sum_j \Delta c_j x_j$, whence $lo = \sum_j \min \{ \Delta c_j l_j ,
\Delta c_j u_j \}$ and $hi = \sum_j \max \{ \Delta c_j l_j , \Delta c_j
u_j \}$. `C05SumFunction` adds up the intervals of its components end by
end, and `FRealObjective` and `FRowConstraint` read from the two ends the
direction of the change that they pass on to their `Block`.

### Quasi-additivity: `FunctionModVars`

When the change is the *addition or removal of active `Variable`s*, the
relevant `Modification` is a `FunctionModVars` (`FunctionModVarsAddd` for an
addition, `FunctionModVarsRngd` and `FunctionModVarsSbst` for the removal of a
range or of a subset), which carries the affected `Variable`s and encodes,
again in the value of `shift()`, whether the change is *quasi-additive*
([`Function.h:1131-1274`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Function.h#L1131-1274)).
Adding `Variable`s $y$ to a function $f_{\text{old}}(x)$ is quasi-additive if

$$
f(x, 0) = f_{\text{old}}(x) + s \quad\text{for all } x ,
$$

with $s$ = `shift()` finite, i.e., if fixing the new `Variable`s to their
default value 0 recovers the old function up to a constant shift; the
removal of $y$ from $f_{\text{old}}(x, y)$ is quasi-additive if
$f(x) = f_{\text{old}}(x, 0) + s$ for all $x$. A NaN `shift()` means that
the change is not quasi-additive; $+\infty$ and $-\infty$ mean that it is
not, but that it is monotone, i.e., $f(x, 0) \ge f_{\text{old}}(x)$ (or
$\le$) for an addition, and $f(x) \ge f_{\text{old}}(x, 0)$ (or $\le$)
for a removal. A quasi-additive change, therefore, leaves the values
computed before it usable after it, in the sense of the following lemma.

<span id="lem-13-3"></span>**Lemma 13.3.** *If the addition of $y$ is
quasi-additive with shift $s$, each value $f_{\text{old}}(\bar x)$ computed
before the change gives the value $f(\bar x, 0) = f_{\text{old}}(\bar x) + s$
after it, and each bound $\ell \le \inf_X f_{\text{old}}$ gives $\ell + s \le
\inf \{ f(x, y) : x \in X, y = 0 \}$. If the removal of $y$ is quasi-additive
with shift $s$, each value $f_{\text{old}}(\bar x, \bar y)$ computed at a
point with $\bar y = 0$ gives $f(\bar x) = f_{\text{old}}(\bar x, 0) + s$,
while the values computed at points with $\bar y \ne 0$ give no information on
$f$.*

*Proof.* The first two claims are the definition evaluated at $\bar x$ and its
infimum over $X$, as in [Lemma 13.2](13-function-family.md#lem-13-2) (i). The
third is the definition evaluated at $\bar x$. For the last, the definition
only constrains $f_{\text{old}}$ on $\{ y = 0 \}$, and therefore
$f_{\text{old}}(\bar x, \bar y)$ with $\bar y \neq 0$ can be changed
arbitrarily without affecting $f$. $\square$

### Strong quasi-additivity: `C05FunctionModVars*`

For a `C05Function`, reusing *values* is not enough: one would like to reuse
*linearizations*, i.e., the contents of the global pool, as well. A
`C05FunctionModVarsAddd` (respectively, `C05FunctionModVarsRngd` and
`C05FunctionModVarsSbst` for a removal) declares that the change is *strongly*
quasi-additive
([`C05Function.h:2214-2252`](https://gitlab.com/smspp/smspp/-/blob/develop/include/C05Function.h#L2214-2252)),
which means that the linearizations in the global pool can be updated to
linearizations of the new function: for an addition, by computing the $N$ new
entries of their vector $g$ with `get_linearization_coefficients()`, for a
removal, by deleting the entries of the removed `Variable`s. Strong
quasi-additivity likely means that the function is convex or concave, although
this is not required. If the change
is only quasi-additive (a base `FunctionModVarsAddd` that is *not* a
`C05FunctionModVarsAddd`), a `:Solver` has to consider each linearization
computed at a point with $y \neq 0$ as invalid, even in its $g_x$ part, and
the `C05Function` then has to issue also a `C05FunctionMod` of type
`GlobalPoolRemoved` with an empty `which()`, which makes explicit that the
whole global pool is invalid (before the `FunctionModVarsAddd`, as working on an
empty pool is cheaper). Note that a `C05FunctionModVarsAddd` derives from
`FunctionModVarsAddd`, and therefore it has to be tested for first. A
`DQuadFunction` from which `Variable`s are removed issues a
`DQuadFunctionModVarsRngd` or a `DQuadFunctionModVarsSbst` (since SMS++
0.9.0), which carries the linear and the quadratic coefficients of the removed
`Variable`s, as the `C05FunctionModVarsRngd` and the `C05FunctionModVarsSbst`
that `LinearFunction` issues carry the linear ones (`linear_delta()`). Whoever
holds data that depend on them (e.g., the constants of the global pool of a
`LagBFunction`, [§14.2](14-lag-benders-bfunction.md#sec-14-2)) can then update
them. A `QuadFunction` from which `Variable`s are removed issues first, for
each off-diagonal term $q_{ij} x_i x_j$ of a removed `Variable`, the
`QuadFunctionModSbst` that setting $q_{ij}$ to 0 would issue (its `delta()` is
$-q_{ij}$), with shift 0 as the removal, and then the Modification of
`DQuadFunction` for the diagonal part (since SMS++ 0.9.0); a `:Solver` that
keeps the quadratic coefficients therefore takes the off-diagonal terms away
with the `Variable`.

The Lagrangian function (13.1) is the case that motivates the
distinction. If a block $A' u = b'$ of constraints is added to $(P)$ and
relaxed with multipliers $y$, the function becomes
$f(x, y) = \max \{ c u + x (b - A u) + y (b' - A' u) : u \in U \}$.

<span id="lem-13-4"></span>**Lemma 13.4.** *In the setting above, the addition
of $y$ is quasi-additive with $s = 0$ and strongly quasi-additive: for each
$\bar u \in U$ stored in the global pool, the extended linearization $c \bar u
+ x (b - A \bar u) + y (b' - A' \bar u)$ is below $f(x, y)$ everywhere, and it
is a subgradient inequality at every point $(\bar x, \bar y)$ at which $\bar
u$ is optimal, whatever the point at which $\bar u$ was computed. Conversely,
removing the multipliers $y$ of a block of constraints is quasi-additive with
$s = 0$, and each linearization of $f(x, y)$ with the entries of $y$ deleted
is below the new $f(x)$.*

*Proof.* At $y = 0$ the two maximizations coincide, hence $f(x, 0) =
f_{\text{old}}(x)$ for all $x$. The extended linearization is $L_{\bar u}$ of
[Lemma 13.1](13-function-family.md#lem-13-1) for the problem with the
constraints $[A ; A'] u = [b ; b']$, and [Lemma
13.1](13-function-family.md#lem-13-1) gives both claims, since its proof only
uses $\bar u \in U$ and, for the second claim, the optimality of $\bar u$ at
the point. For the removal, the new function is the old one at $y = 0$, and a
linearization of the old one, $c \bar u + x (b - A \bar u) + y (b' - A' \bar
u) \le f(x, y)$ for all $(x, y)$, gives at $y = 0$ the linearization with the
entries of $y$ deleted, below $f(x, 0) = f(x)$. $\square$

We remark that the linearizations so obtained are, in general,
$\varepsilon$-subgradients at the points of interest with an $\varepsilon$
that changes with the function ([Lemma 13.1](13-function-family.md#lem-13-1)
and the remark after it), which is why the information stored in the global
pool (here, $\bar u$) matters more than the vector $g$. Without convexity the
situation is different: for the quasi-additive removal of $y$ from
$f_{\text{old}}(x, y) = x e^y$, i.e., $f(x) = x$, the old gradient $[e^{\bar
y}, \bar x e^{\bar y}]$ reduced to its first entry is not a linearization of
$f$ unless $\bar y = 0$, and it is unclear whether anything can be saved.

These types (exact shift, monotone or unpredictable change of the values;
quasi-additive or strongly quasi-additive change of the `Variable`s) are
used in [Chapter 14](14-lag-benders-bfunction.md#ch-14): `LagBFunction` maps
into them the `Modification`s coming from its inner `Block`, and therefore a
`BundleSolver` driving the Lagrangian dual can reoptimize across changes of
the inner problem.

## 13.4 `C15Function`: second-order information {#sec-13-4}

[`C15Function`](https://smspp.gitlab.io/smspp-project/db/dbd/class_s_m_spp__di__unipi__it_1_1_c15_function.html)
extends `C05Function` with *second-order* information, i.e., (partial)
Hessians, for the cases where a method can exploit curvature, and it has its
own `C15FunctionMod`. It is used far less often than `C05Function` in the
current catalog, since the structure-exploiting methods that dominate the
applications of SMS++ (bundle, Benders, SDDP) are first-order; however, the
leaf classes `LinearFunction` and `DQuadFunction` below derive from it.

## 13.5 The "easy" leaf Functions {#sec-13-5}

For the functions that have a simple closed algebraic form, whose
evaluation and linearizations cost very little, SMS++ provides the
following concrete leaf classes.

- [`LinearFunction`](https://smspp.gitlab.io/smspp-project/d9/d23/class_s_m_spp__di__unipi__it_1_1_linear_function.html)
  (a `C15Function`) is a linear form $\sum_i a_i x_i$ in `ColVariable`s plus a
  constant. It is the `Function` inside an `FRowConstraint` that encodes a row
  of a linear program, or inside an `FRealObjective` that encodes a linear
  objective. `MCFBlock`, `BinaryKnapsackBlock` and the natural formulation of
  CFL use it for their constraints and objectives ([Chapter
  5](05-variable-constraint-objective.md#ch-5), [Chapter
  7](07-physical-abstract.md#ch-7)).
- [`DQuadFunction`](https://smspp.gitlab.io/smspp-project/d3/dc2/class_s_m_spp__di__unipi__it_1_1_d_quad_function.html)
  (a `C15Function`) is a *separable* quadratic function, a sum of terms $q_i
  x_i^2 + a_i x_i$ plus a constant, and
  [`QuadFunction`](https://smspp.gitlab.io/smspp-project/d3/d99/class_s_m_spp__di__unipi__it_1_1_quad_function.html),
  derived from it, a general (non-diagonal) quadratic function. These two and
  `LinearFunction` keep the value of the last `compute()`, which
  `compute( false )` returns as it is only if the `Function` has not changed
  since then: every method that modifies the coefficients, the constant term
  or the active `Variable`s marks the value as to be computed anew, and
  `compute( false )` then computes it even though the `Variable`s have not
  changed (since SMS++ 0.9.0). The value of a `QuadFunction`, which
  `get_lower_estimate()` and `get_upper_estimate()` also return, includes its
  off-diagonal part. A `QuadFunction` answers `is_convex()` and
  `is_concave()` out of an $LDL^T$ factorization of its Hessian, which it
  keeps until the quadratic part changes: any change does, whether made by
  the methods of `QuadFunction` or by those of `DQuadFunction` (e.g., a
  negative diagonal term set by `modify_term()`), and a zero Hessian is both
  convex and concave (since SMS++ 0.9.0).
- [`PolyhedralFunction`](https://smspp.gitlab.io/smspp-project/de/da6/class_s_m_spp__di__unipi__it_1_1_polyhedral_function.html)
  is the pointwise maximum (convex case) or minimum (concave case) of a finite
  set of affine pieces, possibly with a bound and with "vertical" pieces that
  define its domain. It is a `C05Function` whose linearizations are its
  defining pieces, which makes it the natural recipient of cuts generated
  elsewhere. The companion
  [`PolyhedralFunctionBlock`](https://smspp.gitlab.io/smspp-project/df/dcc/class_s_m_spp__di__unipi__it_1_1_polyhedral_function_block.html)
  wraps one as a `Block`, which can present it as an `FRealObjective` with the
  `PolyhedralFunction` inside or as a linear program (that of its epigraph, or
  its dual), as described below.
  `PolyhedralFunction` is, for instance, where the Benders cuts produced
  inside an `SDDPBlock` are accumulated. Since SMS++ 0.9.0 its constants may
  depend affinely on a vector $p$ of *parameter* `ColVariable`s, $b_i(p) =
  \bar b_i + D_i p$ (`set_parameter_variables()`, with the matrix $D$ given
  with the data). These are not active `Variable`s, since the linearizations
  have coefficients for $x$ only and $D_i p$ is in their constants. Also, a
  change of the value of a `ColVariable` issues no `Modification`, and
  therefore the code that changes $p$ has to call `update_from_parameters()`,
  which issues the same `PolyhedralFunctionMod` as a change of the constants
  ([`PolyhedralFunction.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/PolyhedralFunction.h)).

  In a `PolyhedralFunctionBlock`, the representation is chosen by the
  `SimpleConfiguration<int>` passed to `generate_abstract_variables()`, coded
  bit-wise and 0 by default
  ([`PolyhedralFunctionBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/PolyhedralFunctionBlock.h)).
  Bit 0 selects a linearized representation instead of the natural one (an
  `FRealObjective` with the `PolyhedralFunction` inside); with it, bit 1
  selects the linearized dual representation (the abstract form of the
  conjugate of the function) instead of the epigraphic primal one. Bit 4
  leaves the `Block` with no `Objective`, for a caller that handles that part
  by other means. Bits 2 and 3 scale either linearized representation. With
  bit 2, each row $A_i x + b_i \le v$ of the epigraph ($\ge$ for a concave
  function) is multiplied by

  $$
  s_i = 1 / \sqrt{M_i} , \qquad M_i = \max \{ 1 , \| A_i \|_\infty , |b_i| \} ,
  $$

  which, since $s_i > 0$, gives an equivalent row. With the square root, which
  is our choice, the largest coefficient of the scaled row is at most
  $\sqrt{M_i}$ and that of $v$ is $1 / \sqrt{M_i}$, both within a factor
  $\sqrt{M_i}$ of 1. The factor $1 / M_i$ would instead bring the first to 1
  and the second to $1 / M_i$. With bit 3, one factor $1 / \sqrt{M}$, where
  $M$ is the median of the $M_i$, multiplies all the rows (on top of $s_i$, if
  bit 2 is also set). Thus, a single row far out of scale (e.g., a cut taken
  where the function is "huge") cannot push all the others below the
  tolerances of the solver, as it would if the maximum were used. With bit 3,
  in the primal representation the cuts use an internal `ColVariable` for the
  scaled epigraph value, tied to the one seen outside by an equality, and
  therefore the scaling is invisible outside the `Block`. Furthermore, the
  factor is computed again only when the ratio of $M$ to the value it had at
  the last scaling leaves $[10^{-2} , 10^2]$, a heuristic choice meant to keep
  the rescaling (which rewrites all the coefficients that depend on it) a
  rather occasional operation.

- [`C05SumFunction`](https://smspp.gitlab.io/smspp-project/d9/d47/class_s_m_spp__di__unipi__it_1_1_c05_sum_function.html)
  is the sum $f(x) = \sum_{h \in G} f_h(x)$ of a given group $G$ of
  `C05Function`s, its members, which it neither owns nor changes, and which
  must be all convex or all concave. Its active `Variable`s are the union of
  theirs, its value, global bounds and Lipschitz constant are the sums of
  theirs, and a linearization of the group is the sum of linearizations of
  the members, its entries, which the group stores in their global pools (a
  member at its global bound taking part with the horizontal linearization
  at that bound). Those pools are shared with the other `:Solver`s of the
  `Block` of the members and with other groups on them, and the group keeps
  to its own entries: the entry of a member has the name of the
  linearization of the group if the member has nothing there, and the first
  name the member has nothing at otherwise, a `Modification` of a member
  concerning the group only through its entries (since SMS++ 0.9.0).
  It is, by default, the `Observer` of its members, whence what happens to
  them is seen as happening to the sum, while the `Observer` that each member
  had keeps receiving its `Modification`s, passed on by the sum; the members
  can be evaluated in parallel (`set_members_at_once()`), possibly on the
  threads of whoever drives the group (`set_member_runner()`), in which case
  each of them is given an `intMaxThread` of 1 and gets back the one given
  to the group when they are evaluated one at a time again (since SMS++
  0.9.0). The parameters are passed on to the members as they are, but for
  the cutoffs `dblUpCutOff` and `dblLwCutOff`, which are not, and for
  `dblMaxTime` and the absolute accuracies `dblAbsAcc`, `dblAAccLin` and
  `dblAAccMlt`, which the group keeps and shares out among them, and which
  `get_dbl_par()` returns as they were given to the group (since SMS++
  0.9.0); a member with a shorter `dblMaxTime` of its own keeps it during
  `compute()` of the group, and has it back when this ends, also with an
  exception (since SMS++ 0.9.0). The share of a member is
  proportional to the absolute value of its last evaluation, raised to at
  least $1 / (10 |J|)$ before the shares are normalized, or the same for all
  with `set_equal_shares()` (since SMS++ 0.9.0) and until each member has a
  finite value. `BundleSolver` uses it to put several components of its
  function into one, giving each group the tightest absolute accuracies of
  its members ([§19.3](19-nondifferentiable.md#sec-19-3)).

That the sum of linearizations is a linearization of the sum is the
following elementary fact, stated for the convex case (the concave one
is symmetric).

<span id="lem-13-5"></span>**Lemma 13.5.** *If $L_h(x) = g_h x + \alpha_h \le
f_h(x)$ for all $x$ and all $h \in G$, then $L(x) = \sum_h L_h(x) \le f(x)$
for all $x$. If, furthermore, each $L_h$ is an $\varepsilon_h$-subgradient
inequality of $f_h$ at the same point $\bar x$, then $L$ is an
$\varepsilon$-subgradient inequality of $f$ at $\bar x$ with $\varepsilon =
\sum_h \varepsilon_h$.*

*Proof.* Summing the inequalities $L_h(x) \le f_h(x)$ over $h$ gives the
first claim. For the second, summing $f_h(\bar x) - \varepsilon_h \le
L_h(\bar x)$ gives $f(\bar x) - \varepsilon \le L(\bar x)$, and $L$ is
affine with $L \le f$, which is the definition of an
$\varepsilon$-subgradient inequality. $\square$

This is why a linearization of the group that is not vertical is made of the
linearizations that the members have computed at the *same* point (those
stored under the same name): summed at different points, they would still be
below $f$ by the first part of the lemma, but the sum of the $\varepsilon_h$
would not be measured at any one point.

## 13.6 The hybrids of `Block` and `Function` {#sec-13-6}

The two members of the family that matter most to the decomposition methods
are the hybrids that are at the same time a `Block` and a `C05Function`,
[`LagBFunction`](https://smspp.gitlab.io/smspp-project/d2/df7/class_s_m_spp__di__unipi__it_1_1_lag_b_function.html)
and
[`BendersBFunction`](https://smspp.gitlab.io/smspp-project/dd/d28/class_s_m_spp__di__unipi__it_1_1_benders_b_function.html).
Each wraps an inner `Block` and turns it into a `C05Function` whose evaluation
is the solution of that inner `Block`, and whose linearizations are produced
from the primal or dual solutions of the inner `Block`: the mechanism of
[Lemma 13.1](13-function-family.md#lem-13-1), made into a reusable component.
They are the subject of [Chapter 14](14-lag-benders-bfunction.md#ch-14), and
the engines of [Recipe R4](R4-cfl-lagrangian.md#rec-R4) (Lagrangian) and
[Recipe R5](R5-cfl-benders.md#rec-R5) (Benders).

## 13.7 Idioms {#sec-13-7}

*A `Function` in a carrier.* Since a `Function` does not register with
its `Variable`s, the supported way to use one is to give it to an
`FRowConstraint`, an `FRealObjective`, or one of the hybrids of `Block`
and `Function`, which takes ownership and maintains the dependencies. A
bare `Function` held by user code is an advanced use that requires
managing the registration by hand.

*A `C05Function` when first-order structure exists.* If the value of a
function comes with a linearization "for free" (a Lagrangian dual, a
value function, a polyhedral epigraph), modeling it as a `C05Function`
lets any bundle, cutting-plane or Benders `:Solver` exploit the
linearization pools, which a plain `Function` has no means to provide.

*The pools for reoptimization.* When a function is evaluated at a sequence of
nearby points, a `:Solver` adds linearizations to the global pool and draws
them from it instead of computing them again, which is the mechanism on which
`BundleSolver` relies, and which usually makes the sequence much cheaper than
the same evaluations made from scratch. The `Modification`s of
[§13.3](13-function-family.md#sec-13-3) determine which of the stored linearizations
survive a change (Lemmas [13.2](13-function-family.md#lem-13-2) to
[13.4](13-function-family.md#lem-13-4)).
