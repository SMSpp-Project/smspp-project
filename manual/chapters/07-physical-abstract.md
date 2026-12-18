# 7. Physical vs Abstract representation {#ch-7}

[Source: [`SMS++/include/Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h), [`MCFBlock/include/MCFBlock.h`](https://gitlab.com/smspp/mcfblock/-/blob/develop/include/MCFBlock.h),
[`BinaryKnapsackBlock/include/BinaryKnapsackBlock.h`](https://gitlab.com/smspp/binaryknapsackblock/-/blob/develop/include/BinaryKnapsackBlock.h)]

We are concerned in this chapter with the two representations that a
`Block` carries of the same model, which [Chapter
3](03-mental-model.md#ch-3) introduced informally: the *physical* one, i.e.,
the data of the problem in the form natural to it, and the *abstract* one,
i.e., the same problem written with `Variable`s, `Constraint`s and an
`Objective`. Both can coexist in the same `Block`, and the user does
not have to pick one; we state what the framework guarantees about them, and
what is still missing for the "on demand" rule to cover the `Variable`s as
well (cf. [§3.3](03-mental-model.md#sec-3-3)).

We first describe the two faces, and prove for `MCFBlock` that they define
the same problem ([§7.1](07-physical-abstract.md#sec-7-1)); then we say why
both are needed ([§7.2](07-physical-abstract.md#sec-7-2)), how the abstract
one is constructed on demand ([§7.3](07-physical-abstract.md#sec-7-3)) and
how long it lives ([§7.4](07-physical-abstract.md#sec-7-4)). The checks of
feasibility and optimality, which can be made on either face and also on a
`Solution`, are the subject of [§7.5](07-physical-abstract.md#sec-7-5).
Finally, [§7.6](07-physical-abstract.md#sec-7-6) describes the part of the
interface that is still moving, and [§7.7](07-physical-abstract.md#sec-7-7)
collects the idioms.

## 7.1 Two faces of the same model {#sec-7-1}

The *physical* representation (sometimes called the *semantic* one) is
the data of the problem in their natural form, stored by the `:Block`
in ordinary fields. For `MCFBlock` these are the current numbers of
nodes and arcs `NNodes` and `NArcs`, the arrays `SN[a]` and `EN[a]` of
the start and end nodes of each arc `a` (numbered from 1), and the
vectors `U[a]` and `C[a]` of the capacities and costs of the arcs. To
these one adds the vector `B[i]` of the deficits of the nodes and the
counters of the static and dynamic nodes and arcs. For
`BinaryKnapsackBlock` they are the capacity `f_C`, the vectors of
weights `v_W` and of profits `v_P`, and the vector of integrality
flags `v_I`. For `CapacitatedFacilityLocationBlock` they are the
numbers `f_n_facilities` and `f_n_customers`, the maximum number
`f_max_facilities` of open facilities, the vectors of the demands, of
the capacities and of the fixed costs, and the matrix of the
transportation costs.

The *abstract* representation (sometimes called the *syntactic* one)
is the same model written with the `Variable`s, `Constraint`s and
`Objective` of [Chapter 5](05-variable-constraint-objective.md#ch-5),
i.e., in the form that a general-purpose solver expects. For
`MCFBlock` it consists of four parts, each of which has a
`std::vector` for the static nodes or arcs and a `std::list` for the
dynamic ones: the `ColVariable`s of the flows (`NStaticArcs` of them
in the vector), the `FRowConstraint`s of the flow conservation
constraints (`NStaticNodes` in the vector), possibly the
`LB0Constraint`s of the bounds given by the capacities, and an
`FRealObjective` carrying a `LinearFunction` for the total cost of the
flow. These `LB0Constraint`s can be omitted only when no capacity is
given (all of them are infinite) *and* the `Configuration` of
`generate_abstract_constraints()` requires it (cf.
[§7.3](07-physical-abstract.md#sec-7-3)); then the bound $x_a \ge 0$
is carried by the type `kNonNegative` of the `ColVariable`s. The
`LinearFunction` of the `Objective` is always "dense", i.e., all the
flow `ColVariable`s are active in it, even those with a zero cost.

Both representations are meant to describe the same problem, i.e., to
have the same feasible solutions with the same objective values, which
is a property that each `:Block` has to guarantee and that one can
check on its code; for `MCFBlock` it reads as follows. Let an
`MCFBlock` have $n$ nodes and $m$ arcs, all of them static, none of
them a loop ($SN_a \ne EN_a$), and let its three groups and its
`Objective` have been generated. Let $K$ be the set of the *closed*
arcs, i.e., those whose flow `ColVariable` is fixed (the test of
`is_closed( a )`), and whose value is then 0, since `close_arc()` sets
it before fixing (`load()` closes the arcs whose given cost is
$+\infty$, giving them the cost 0). With $b_i = B_i$ ($b_i = 0$ if `B`
is empty) and $u_a = U_a$ ($u_a = +\infty$ if `U` is empty), the
physical problem is

$$
(P) \qquad \begin{aligned}
\min \;& \sum_{a \notin K} C_a x_a \\
& \sum_{a : EN_a = i} x_a - \sum_{a : SN_a = i} x_a = b_i &&
i = 1, \dots, n , \\
& 0 \le x_a \le u_a ,\;\; x_a = 0 && a \in K
\end{aligned}
$$

where a negative deficit is a source and a positive one a sink. The
abstract problem $(A)$ is the one defined by the `ColVariable`s, the
`Constraint`s and the `Objective` of the `MCFBlock`.

<span id="prop-7-1"></span>**Proposition 7.1** (Equivalence of the two
representations of `MCFBlock`). *Under the above hypotheses, $(P)$ and $(A)$
have the same feasible set, and the same objective value at each feasible
point.*

*Proof.* We read $(A)$ off the code of
`MCFBlock::generate_abstract_variables()`, `generate_abstract_constraints()`
and `generate_objective()`. The `ColVariable` $x_a$ of each arc has
`is_positive( true )`, i.e., the type `kNonNegative`, which enforces $x_a \ge
0$, and it is fixed at 0 if and only if $a \in K$. The flow conservation
`FRowConstraint` $E_i$ of node $i$ has `set_both( b_i )`, i.e., $l = u = b_i$.
Its `LinearFunction` has the coefficient $-1$ for each arc $a$ with $SN_a = i$
and $+1$ for each arc with $EN_a = i$, and no `ColVariable` appears twice in
it, since no arc is a loop; hence $E_i$ is the $i$-th equation of $(P)$. The
`LB0Constraint` of arc $a$ has the right-hand side $u_a$ and the left-hand
side 0, i.e., it is the bound $0 \le x_a \le u_a$; when these constraints are
omitted, all the $u_a$ are $+\infty$, and the bound reduces to $x_a \ge 0$,
which the type of $x_a$ enforces. Hence the feasible sets coincide. Finally,
the `LinearFunction` of the `Objective` has the coefficient $C_a$ for each arc
that is not deleted, and no constant term. Since $x_a = 0$ for $a \in K$ on
the feasible set, its value there is $\sum_{a \notin K} C_a x_a$, whatever the
coefficients of the closed arcs, and the two objective values coincide.
$\square$

We remark that the hypotheses can be relaxed with some (rather
tedious) bookkeeping. The dynamic nodes and arcs are handled as the
static ones, in their lists; a deleted arc keeps its `ColVariable`,
fixed at 0, in the rows of its nodes (with its coefficients $-1$ and
$+1$), and has a zero coefficient in the `Objective`, and therefore it
contributes to neither problem. Finally, the changes made after the
generation are covered by the Janus discipline of [Chapter
8](08-modification-janus.md#ch-8), which keeps the two representations
in step ([Proposition 8.1](08-modification-janus.md#prop-8-1)).

## 7.2 Why two representations {#sec-7-2}

The reasons for keeping both faces are those of
[§3.3](03-mental-model.md#sec-3-3); here we follow the path of the data
in the two kinds of `:Solver` on `MCFBlock`. A *specialized* `:Solver`,
such as the `MCFSolver< MCFC >` of [Chapter 6](06-solver.md#ch-6), hands the
arrays `SN`, `EN`, `U`, `C` and `B` of the `MCFBlock` to the underlying
algorithm of `MCFClass`, and does not read the abstract representation,
which it only uses (through `set_x()`, `set_pi()` and `set_rc()` of the
`MCFBlock`) to write the solution.
A *general-purpose* `:Solver`, such as a `:MILPSolver`, goes instead
through the `Variable`s, builds the matrix of the constraints out of the
`FRowConstraint`s that carry a `LinearFunction`, reads the `Objective`,
and hands the resulting MILP to the underlying MIP solver. This works on
any `:Block` that exposes a suitable abstract representation, at the
price of holding the explicit `Variable`s, `Constraint`s and `Objective`
in memory.

## 7.3 Construction of the abstract representation on demand {#sec-7-3}

The physical representation exists as soon as the `:Block` has been
loaded (cf. [§4.5](04-block.md#sec-4-5)), while the abstract one is
built *on demand*, and its cost is paid only when a `:Solver` that
needs it is attached. This construction is done by five virtual
methods, which the concrete `:Block`s override:

```cpp
virtual void generate_abstract_variables( Configuration * stvv = nullptr );
virtual void generate_abstract_constraints( Configuration * stcc = nullptr );
virtual void generate_dynamic_variables( Configuration * dyvv = nullptr );
virtual void generate_dynamic_constraints( Configuration * dycc = nullptr );
virtual void generate_objective( Configuration * objc = nullptr );
```

which construct, respectively, the static groups of `Variable`s, the
static groups of `Constraint`s, the dynamic groups of `Variable`s
(typically empty at first), the dynamic groups of `Constraint`s, and
the `Objective`. Each takes a `Configuration *` that selects the
optional parts of the construction, which the `:Block` interprets as
it sees fit (in fact, there is no general format); the passed
`Configuration` overrides the corresponding field of the `BlockConfig`
of the `:Block` (cf. [Chapter 11](11-configuration.md#ch-11)), which
is used when the argument is `nullptr`. Its usual form is a
`SimpleConfiguration< int >` whose `f_value` is a bit mask of the
parts to construct. For instance, `MCFBlock` uses the `Configuration`
of `generate_abstract_constraints()` to decide whether the
`LB0Constraint`s of the capacities are omitted, which is allowed only
if all the capacities are infinite ([`MCFBlock.h:530-597`](https://gitlab.com/smspp/mcfblock/-/blob/develop/include/MCFBlock.h#L530-597)), while
`CapacitatedFacilityLocationBlock` goes further, and uses the
`Configuration` of `generate_abstract_variables()` to choose one of
the four formulations of [§3.5](03-mental-model.md#sec-3-5)
([`CapacitatedFacilityLocationBlock.h:474-627`](https://gitlab.com/smspp/capacitatedfacilitylocationblock/-/blob/develop/include/CapacitatedFacilityLocationBlock.h#L474-627)). When the same
`Configuration`s have to be applied to a tree of `Block`s, the
`BlockConfig` classes of [Chapter 11](11-configuration.md#ch-11)
carry those of the five methods (plus a few others): an `RBlockConfig`
holds a distinct `BlockConfig` for each sub-`Block`, named by index or
by name, and a `MetaBlockConfig` gives the same one to every `Block`
of a class.

Since SMS++ 0.9.0, the same `Configuration`s also choose how a `:Block`
writes a cone of its model, in one of the three forms of
[§5.3](05-variable-constraint-objective.md#sec-5-3). These are (i) a
`ConeConstraint`, i.e., the explicit cone, which only a `:Solver` that takes
cones can load, (ii) a quadratic row built by `quadratic_form()`, and (iii)
the perspective cuts, i.e., the linear outer approximation that the `:Block`
separates itself, which any `:Solver` that takes linear rows can load. This
form is chosen by the `Configuration` of `generate_abstract_constraints()` (or
of `generate_objective()`, for a cone that belongs to the `Objective`), as
any other optional part of the construction, and therefore by each `:Block`
as it sees fit, since the core has no field or default for it.

For the user, the rule is that if only specialized `:Solver`s are
attached the abstract representation need not be constructed at all
(with the exception of [§7.6](07-physical-abstract.md#sec-7-6)). A
`:Solver` that reads the abstract face calls the `generate_*` methods
it needs when it is registered (as `MILPSolver::set_Block()` does),
each of which returns at once if its part has already been
constructed. Both faces are then kept in step by the mechanisms of
[Chapter 8](08-modification-janus.md#ch-8).

## 7.4 The lifetime of the abstract representation {#sec-7-4}

Once constructed, the abstract representation lives as long as the `:Block`,
with two exceptions. First, a `:Block` may be reset by another `load( ... )`
(or by `deserialize( ... )`), which replaces the instance altogether. By
convention, `load( ... )` issues a single `NBModification` (the nuclear option
of [§4.6](04-block.md#sec-4-6)) to the listening `:Solver`s, and the abstract
representation of the old instance is deleted. In `MCFBlock` this is done by
the same code as the destructor, after the `Constraint`s have been emptied so
that they do not unregister from `Variable`s that are being deleted anyway. Of
the new instance, only the parts that `load( ... )` constructs exist afterwards
(for `MCFBlock` and `BinaryKnapsackBlock`, the `Variable`s); the other ones are
constructed again when a `:Solver` that needs them calls the `generate_*`
methods, typically while it processes the `NBModification`, which is
consistent with the "on demand" rule.

Second, the dynamic groups of `Variable`s and `Constraint`s can grow
and shrink at any time, through `add_dynamic_variables()`,
`remove_dynamic_variable[s]()`, `add_dynamic_constraints()` and
`remove_dynamic_constraint[s]()`. These support column and row
generation; they issue the dedicated `Modification`s `BlockModAdd`
and `BlockModRmv` (cf. [Chapter 8](08-modification-janus.md#ch-8)),
which are processed by the `:Solver`s that can handle them.

## 7.5 Checks of feasibility and optimality on both faces {#sec-7-5}

Three virtual methods of `Block` express the duality between the two
representations:

```cpp
virtual bool is_feasible( bool useabstract = false ,
                          Configuration * fsbc = nullptr );
virtual bool is_optimal( bool useabstract = false ,
                         Configuration * optc = nullptr );
virtual bool is_empty( bool useabstract = false ,
                       Configuration * optc = nullptr );
```

Here `is_empty()` returns `true` if the `Block` provably has no
feasible solution and a certificate is at hand. For a convex problem
this amounts to checking that the dual solution held by the `Block` is
a ray along which the dual objective is unbounded; the base class
returns `false`.

With `useabstract == false` (the default) the `:Block` checks the current
solution against its *physical* representation. This is typically much
cheaper, since the `:Block` goes through its arrays and applies the definition
of feasibility of its problem: for `MCFBlock`, `is_feasible( false )` calls
`flow_feasible()` and `bound_feasible()`, which check the flows against the
physical data
([`MCFBlock.h:976-1018`](https://gitlab.com/smspp/mcfblock/-/blob/develop/include/MCFBlock.h#L976-1018)).
The flows are still read from the `ColVariable`s, while the overloads of the
two methods that take the flow as a vector, used by `is_sol_feasible()`, do
without them. With `useabstract == true` the `:Block` checks the solution
against its *abstract* representation, by computing each `Constraint` that is
not relaxed and comparing its (relative) violation with the tolerance, which
is generally slower and is mainly meant for the general-purpose `:Solver`s that
do not know the physical representation. The flag is, however, only a hint: a
`:Block` whose abstract representation has not been built falls back on the
physical one (as `MCFBlock` does), since by the contract of
`Block::is_feasible()` it has to return a meaningful answer anyway.

The `Configuration *` gives the tolerance, and its form is documented by each
`:Block` (typically, a `SimpleConfiguration< double >`, taken from the field
`f_is_feasible_Configuration` of the `BlockConfig` when the argument is
`nullptr`). When neither of the two gives one, the contract of
`Block::is_feasible()` is that every `Constraint` has to be satisfied up to
the relative violation `Block::DefaultFeasTol` $= 10^{-12}$, i.e., exactly but
for rounding, which a point computed in floating point may need even on
"small" integer data. Since SMS++ 0.9.0 the running examples `MCFBlock`,
`BinaryKnapsackBlock` and `CapacitatedFacilityLocationBlock` keep this default
(before, the first two used 0 and the third $10^{-10}$). Under the same
tolerance the two answers should agree, by a property such as [Proposition
7.1](07-physical-abstract.md#prop-7-1) of the `:Block` at hand; they can
differ only when the abstract representation is not complete, in particular
when some dynamic `Constraint`s have not been generated yet, as the comment of
`Block::is_feasible()`
([`Block.h:4651-4761`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L4654-4764))
states precisely.

For `MCFBlock`, `is_optimal()` checks, within the tolerances, that the flows
are feasible, that the duals of the flow conservation and bound constraints
are dual feasible, and that the two satisfy the complementary slackness
conditions. This requires both the `Variable`s and the `Constraint`s to have
been generated, and the dual solution to have been written into the
`Constraint`s. Its `Configuration *` is either a
`SimpleConfiguration< std::pair< CNumber , FNumber > >`, with the dual and the
primal tolerance, or a `SimpleConfiguration< CNumber >` with the dual one,
in which case the primal one is taken as in `is_feasible()`. With
`nullptr` both come from the `BlockConfig` (the dual one from
`f_is_optimal_Configuration`), and they are `Block::DefaultFeasTol` when it
gives none (since SMS++ 0.9.0; before, both were 0)
([`MCFBlock.h:1148-1178`](https://gitlab.com/smspp/mcfblock/-/blob/develop/include/MCFBlock.h#L1148-1178)).

Furthermore, the `Variable`s need not hold a solution: they may hold a
*direction*, i.e., a ray of the feasible region along which the `Objective` is unbounded,
which has to satisfy the homogeneous version of the `Constraint`s instead of
the `Constraint`s themselves. Since only the `Solver` that writes the values
knows which of the two it has written, it informs the `Block` by
`is_direction( true )`, and `is_feasible()` reads the flag back with
`is_direction()`; hence one method serves for both. A `Block` whose feasible
region has no rays (the default) throws `std::invalid_argument` on
`is_direction( true )`, and `has_directions()` returns whether the `Block`
accepts it.

In an `AbstractBlock`, `is_feasible( true )` also checks each
`ConeConstraint` that is not relaxed (since SMS++ 0.9.0), by its `rel_viol()`
or `abs_viol()` as a row is. A direction $d$ is checked as $F d \in K$, i.e.,
with the constant $g$ left out, since the directions of $\{ x : F x + g \in K
\}$ are those of the homogeneous system when $K$ is a closed convex cone. This
holds for the four cones of the core and for the classes derived from them.
A group of any other `ConeConstraint` makes the method throw
`std::logic_error`, as a group of an unknown `Constraint` does; so does an
empty group of a class derived from one of the four, which its type alone
does not distinguish from a group of another `Constraint`. While `print()`
prints the cones, `write_lp()`, `write_mps()` and `write_is()` throw
`std::invalid_argument`, naming the cone, if a group of `Constraint`s holds a
`ConeConstraint`, since these files have no form for a cone and leaving it
out would write another model; an empty group of cones does not count. This
also holds for `serialize()` as soon as some part of the `AbstractBlock` is
not reserved to a derived class, since the model is then written as by
`write_lp()`, and in this case a cone in a reserved group is refused as well.

Both `is_feasible()` and `is_optimal()` have a counterpart that checks a
`Solution` (cf. [Chapter 9](09-solution.md#ch-9)) instead of the values held
by the `Variable`s:

```cpp
virtual bool is_sol_feasible( Solution * sol , Configuration * fsbc = nullptr );
virtual bool is_sol_optimal( Solution * sol , Configuration * optc = nullptr );
```

with the same meaning of the `Configuration *`. Their names differ from those
of `is_feasible()` and `is_optimal()` on purpose: since a pointer converts
silently to `bool`, an overload with the same name would turn a call meant to
check a `Solution` into `is_feasible( true )` in any `:Block` that only
overrides the latter. The default implementation, which requires the abstract
representation, writes the `Solution` into the `Variable`s, calls
`is_feasible( true )` (or `is_optimal( true )`), and puts back what was there.
For a `Block` $B$, a `Solution` $s$ and a test $T$ (one of the two) it is
the following.

<span id="alg-7-1"></span>**Algorithm 7.1** (checking a `Solution` through
the `Variable`s).

```text
 1  procedure CHECK(B, s, T)
 2     if s = nil then return false
 3     if s holds a direction and B has no directions then return false
 4     c ← a copy of s, filled by reading B        ▷ s.clone(false), c.read(B)
 5     if c = nil then throw logic_error
 6     d ← the flag is_direction() of B
 7     if s holds a direction then set the flag is_direction() of B
 8     try
 9        write s into B;  r ← T(B)
10     on domain_error do                ▷ s moves a fixed Variable
11        r ← false
12     on any other exception e do
13        RESTORE(B, c, d);  throw e
14     RESTORE(B, c, d)
15     return r

16  procedure RESTORE(B, c, d)
17     set the flag is_direction() of B to d
18     write c into B;  delete c
```

It is implemented by `check_Solution()`, called by
`Block::is_sol_feasible()` and `Block::is_sol_optimal()`
([`SMS++/src/Block.cpp:619-692`](https://gitlab.com/smspp/smspp/-/blob/develop/src/Block.cpp#L623-703)).

The property it relies upon is the round-trip contract (R) of a `Solution`
([§9.2](09-solution.md#sec-9-2)), applied to the solution $c$ that is a copy
of $s$ filled by `c.read( B )`. Since $c$ has the configuration of $s$, it
reads, and then writes back, every value that $s$ writes, provided that the
`:Solution` of $s$ reads and writes the same part of $B$ (as the
`:Solution`s of SMS++ do), which is a hypothesis of the following lemma.
Before SMS++ 0.9.0, $c$ was `B.get_Solution( nullptr , false )`, which holds
only the part of the solution that the `BlockConfig` of $B$ selects (cf.
[§9.1](09-solution.md#sec-9-1)), and therefore the values that $s$ wrote out
of that part were left in $B$. A copy of $s$ is used, rather than an empty
one (`s.clone( true )`), since some `:Solution`s keep their configuration in
the size of their vectors, which an empty copy does not have.

<span id="lem-7-1"></span>**Lemma 7.1** (The default checks leave the `Block`
as they find it). *Let $B$ satisfy (R), and let the `:Solution` of $s$ read
from $B$ the same part that it writes into it, so that $c$ holds every value
that $s$ writes. Then
`is_sol_feasible( s )` and `is_sol_optimal( s )` either return the value of $T$
on the state written by $s$ (or `false`), or pass on the exception that $T$ or
the write of $s$ throws when it is not a `std::domain_error`; in both cases,
afterwards the values of the `Variable`s and of the duals of $B$, and its flag
`is_direction()`, are those it had before the call.*

*Proof.* If one of the two early returns of [Algorithm
7.1](07-physical-abstract.md#alg-7-1) is taken (lines 2 and 3), no value has
been written. Otherwise $c$ is taken before anything is written (line 4); then
$s$ writes into $B$, which (writing values only) adds or removes no `Variable`
and no `Constraint`, and the test reads them. If $T$, or the write of $s$,
throws `std::domain_error` the exception is caught and the answer is `false`;
if it throws an exception of any other type, the handler runs the restoring
steps before passing it on (line 13). Hence control reaches RESTORE in every
case: the flag is set back to the value $d$ saved before it was changed, and
`c.write( B )` restores by (R) the values that $s$ has written, all of which
$c$ holds, while the others have not been touched. $\square$

In the implementation RESTORE is a single function, which also deletes $c$
(it is held by a `std::unique_ptr`), called both on the normal exit and in
the handler of the exceptions of the other types
([`SMS++/src/Block.cpp:647-670`](https://gitlab.com/smspp/smspp/-/blob/develop/src/Block.cpp#L658-681)). We remark that the lemma takes for
granted that `c.write( B )` itself does not throw, as the proof of (R)
for the `ColVariableSolution` in [Lemma 9.1](09-solution.md#lem-9-1) shows.

A `:Block` that can read its `:Solution` directly overrides the two
methods, and declares it by returning `true` from
`is_sol_feasible_physical()` (or `is_sol_optimal_physical()`), in
which case the `Variable`s are not touched and need not even exist.
`MCFBlock` does this for `MCFSolution`, while `BinaryKnapsackBlock`
(for `BinaryKnapsackSolution`) and `ThermalUnitBlock` do it for
feasibility only, the latter unless the unit carries something that its
schedule does not determine (a dimensioning variable, the reactive power, a
reference schedule, or a fixed `Variable` of a formulation that the schedule
only implies), and never for a `NuclearUnitBlock`.

## 7.6 The half-baked `Solution` {#sec-7-6}

> *Status: under development.* The picture of
> [§7.1](07-physical-abstract.md#sec-7-1), two faces that coexist and of
> which neither is privileged, is the one towards which the implementation is
> moving. The `Constraint`s and the `Objective` are built on demand, while
> `MCFBlock` and `BinaryKnapsackBlock` construct their `Variable`s in
> `load( ... )` whether or not any `:Solver` reads them, since the standard
> way for a `:Solver` to report its solution is to write it into them;
> `CapacitatedFacilityLocationBlock`, whose `Variable`s depend on the
> formulation, constructs them only in `generate_abstract_variables()`. The
> `Solution` returned directly by a "physical" `:Solver`, which can be checked
> by `is_sol_feasible()` and `is_sol_optimal()` of
> [§7.5](07-physical-abstract.md#sec-7-5) without the `Variable`s, is the way
> out; [§9.7](09-solution.md#sec-9-7) gives the full account, with the list of
> these `:Solver`s and of what is still missing.

## 7.7 Idioms {#sec-7-7}

Code that uses a `:Block` need not call the `generate_*()` methods,
since the `:Solver`s that need the abstract representation call them
when they are registered. Calling them by hand is mostly useful when
the abstract representation has to be present for inspection or for
`is_feasible( true )`, and when a `Configuration` different from the
one in the `BlockConfig` of the `:Block` has to be passed.

When the solution in the `Variable`s of a `:Block` has been put there
by a specialized `:Solver`, the physical check `is_feasible( false )`
is usually the cheaper one, and it checks the solution against the same
data that the `:Solver` has used, which the abstract representation
would only repeat in another form. The check `is_feasible( true )` is
rather meant for the cases where the abstract representation is the
only one available, and for debugging the differences between the two.

Until the interface evolves along the lines of
[§7.6](07-physical-abstract.md#sec-7-6), the abstract `Variable`s of a
`:Block` are best thought of as the place where a `:Solver` writes the
solution, rather than as the syntactic form of the problem. When the
abstract face is needed in full (say, by a `:MILPSolver`) it is
constructed on demand, while the code that reads the solution goes
through the methods of the `:Block` or through a `Solution`.
