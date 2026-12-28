# 10. R3 Blocks: Reformulation, Relaxation, Restriction {#ch-10}

[Source: [`SMS++/include/Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h) (R3 Block methods),
[`AbstractBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/AbstractBlock.h), [`UpdateSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/UpdateSolver.h),
[`R3BSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/R3BSolver.h);
[`CapacitatedFacilityLocationBlock/include/CapacitatedFacilityLocationBlock.h`](https://gitlab.com/smspp/capacitatedfacilitylocationblock/-/blob/develop/include/CapacitatedFacilityLocationBlock.h);
the configuration files `R3BSCfg-*.txt` and the test `CFL_test` of
[`tests/CapacitatedFacilityLocationBlock`](https://gitlab.com/smspp/tests/-/tree/develop/CapacitatedFacilityLocationBlock)]

We are concerned in this chapter with the *R3 Blocks* of a `Block`, i.e., the
Reformulations, Relaxations and Restrictions that a `Block` can produce of
itself, and with the methods that carry solutions and `Modification`s between
a `Block` and one of its R3 Blocks. We define the three relations, with the
classical argument by which a Relaxation is recognized
([§10.1](10-r3block.md#sec-10-1)), and we explain why a separate mechanism
is needed instead of a copy of the `Variable`s
([§10.2](10-r3block.md#sec-10-2)). Then we give the interface
([§10.3](10-r3block.md#sec-10-3)), the copy that any `Block` has through
the mirror of its abstract representation, together with the LP dual of an
`AbstractBlock` ([§10.4](10-r3block.md#sec-10-4)),
and the flow relaxation of the CFL, a non-trivial case
([§10.5](10-r3block.md#sec-10-5)). The rest of the chapter concerns an R3
Block that follows the changes of its original: we describe the
`UpdateSolver`, which keeps the two in sync
([§10.6](10-r3block.md#sec-10-6)), and we give slope scaling on the flow
relaxation as an example ([§10.7](10-r3block.md#sec-10-7)). After the idioms
([§10.8](10-r3block.md#sec-10-8)), we close with the `R3BSolver` (since SMS++
0.9.0), which solves a `Block` through one of its R3 Blocks and is configured
only from file ([§10.9](10-r3block.md#sec-10-9)).

## 10.1 Concept {#sec-10-1}

A model may have to be *transformed* for algorithmic reasons, and SMS++
supports this by letting a `Block` produce a different `Block` that is related
to it by one of three relations (cf.
[`Block.h:67-87`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L67-87)).
Let the original `Block` encode the problem

$$
(P) \qquad v(P) = \min \{\, c(x) : x \in X \,\}
$$

(a maximization is treated with the obvious changes of sign), and let
the new `Block` encode $(R)\; v(R) = \min \{\, c'(z) : z \in Z \,\}$ in
its `Variable`s $z$. Then $(R)$ is a *Reformulation* of $(P)$ if
its optimal solutions can be mapped to optimal solutions of $(P)$
(the two are equivalent, but one may be easier to work with), and a
*Relaxation* if $v(R) \le v(P)$ holds for all the instances of the data,
while $(R)$ is hopefully easier to solve. It is a *Restriction* if
$Z$ maps into a strict subset of $X$, which again may make $(R)$ easier
to solve, at the price of possibly cutting off the optimal solutions of
$(P)$. All three are collectively called the *R3 Blocks* of the
original `Block`.

The usual way of proving that $(R)$ is a Relaxation, which is the one
used in [§10.4](10-r3block.md#sec-10-4) and
[§10.5](10-r3block.md#sec-10-5), is the following classical argument,
stated here once for the chapter.

<span id="lem-10-1"></span>**Lemma 10.1.** *Let $\phi : X \to Z$ be a map such
that $c'(\phi(x)) \le c(x)$ for all $x \in X$. Then $v(R) \le v(P)$. If,
furthermore, $\psi : Z \to X$ satisfies $c(\psi(z)) \le c'(z)$ for all $z \in
Z$, then $v(R) = v(P)$, and $\psi$ maps each optimal solution of $(R)$ to an
optimal solution of $(P)$.*

*Proof.* For all $x \in X$ one has $v(R) \le c'(\phi(x)) \le c(x)$, and
taking the infimum over $X$ gives $v(R) \le v(P)$ (the inequality is
trivially true if $X = \emptyset$, i.e., $v(P) = +\infty$). Symmetrically,
the second map gives $v(P) \le v(R)$, hence equality. If $z^*$ is optimal
for $(R)$, then $\psi(z^*) \in X$ and
$c(\psi(z^*)) \le c'(z^*) = v(R) = v(P)$, hence $\psi(z^*)$ is optimal
for $(P)$. $\square$

In words, a Relaxation needs a map from the original to the new
`Variable`s that does not increase the cost, and a Reformulation needs a
second map back with the same property, which `map_back_solution()`
implements ([§10.3](10-r3block.md#sec-10-3)).

Which R3 Blocks a given `Block` has is decided by the `Block` itself, since
the base `Block` class provides no general one. Hence, a concrete `:Block`
that supports an R3 Block implements it explicitly, with the only exception
of the copy of the abstract representation that an `AbstractBlock` can make
of any `Block` ([§10.4](10-r3block.md#sec-10-4)).

## 10.2 R3 Blocks and the identity rule {#sec-10-2}

One may think of transforming a model by "just copying" the relevant
`Variable`s and `Constraint`s; however, by the identity rule of
[§4.2](04-block.md#sec-4-2) the *name* of a `Variable` is its memory
address, and therefore a copy of a `Variable` is necessarily a
*different* `Variable`. An R3 Block thus lives in a separate set of
`Variable`s and `Constraint`s, disjoint from those of the original; since
operating on it does not perturb the original, it can be used to branch, to
fix, to relax, or to solve a separate copy in a separate thread.

However, a solution found on the R3 Block lives in the `Variable`s of the R3
Block, and it is therefore of no direct use to a `:Solver` working on the
original. For this reason the framework provides a small family of *mapping*
methods, which move solution and modification information back and forth
between an original `Block` and one of its R3 Blocks.

## 10.3 The R3 Block API {#sec-10-3}

All the following are virtual methods of `Block`, declared as

```cpp
virtual Block * get_R3_Block( Configuration * r3bc = nullptr ,
                              Block * base = nullptr ,
                              Block * father = nullptr );

virtual void map_back_solution( Block * R3B ,
                                Configuration * r3bc = nullptr ,
                                Configuration * solc = nullptr );
virtual void map_forward_solution( Block * R3B ,
                                   Configuration * r3bc = nullptr ,
                                   Configuration * solc = nullptr );

virtual bool map_forward_Modification( Block * R3B , c_p_Mod mod ,
                                       Configuration * r3bc = nullptr ,
                                       ModParam issuePMod = eNoBlck ,
                                       ModParam issueAMod = eModBlck );
virtual bool map_back_Modification( Block * R3B , c_p_Mod mod ,
                                    Configuration * r3bc = nullptr ,
                                    ModParam issuePMod = eNoBlck ,
                                    ModParam issueAMod = eModBlck );

virtual void map_forward_Modifications( Block * R3B , Lst_sp_Mod & lmod ,
                                        Configuration * r3bc = nullptr ,
                                        ModParam issuePMod = eNoBlck ,
                                        ModParam issueAMod = eModBlck );
virtual void map_back_Modifications( Block * R3B , Lst_sp_Mod & lmod ,
                                     Configuration * r3bc = nullptr ,
                                     ModParam issuePMod = eNoBlck ,
                                     ModParam issueAMod = eModBlck );
```

and a concrete `:Block` overrides the ones it chooses to support. Their
meaning is as follows.

- `get_R3_Block()` produces an R3 Block; `r3bc` selects *which* one (a
  `:Block` may offer several), and `base` and `father` are discussed below. A
  `:Block` states in its documentation which R3 Blocks it can produce, and the
  caller checks the returned pointer for `nullptr` when in doubt.
- `map_back_solution()` takes the solution currently held in the `Variable`s
  of the R3 Block `R3B` and writes the corresponding solution into the
  `Variable`s of the original `Block`. Its `solc` selects which part of the
  solution to map (primal, dual, both, or a subset of the `Variable`s). If it
  is `nullptr` the corresponding field of the `BlockConfig` is used, and all
  the solution is mapped if that is not set either.
- `map_forward_solution()` does the reverse, from the original to the R3
  Block.
- `map_forward_Modification()` takes a `Modification` that occurred on the
  original `Block` and applies the corresponding change to the R3 Block, so
  that the two stay in sync. It returns `true` if the `Modification` has been
  mapped and `false` if it has not (an unsupported `Modification` is not an
  error); hence, one may hand it each `Modification` without first checking
  which ones are supported. The physical and the abstract `Modification`s that
  the change of the R3 Block produces are issued as prescribed by `issuePMod`
  and `issueAMod`, respectively ([§8.5](08-modification-janus.md#sec-8-5)). A
  `:Block` should map either its physical or its abstract `Modification`s,
  never both, since a
  change of a `Block` with both representations puts both in flight ([Chapter
  8](08-modification-janus.md#ch-8)). Mapping some `Modification`s may only be
  possible if it is done immediately after the original `Block` has changed:
  e.g., a dynamic `Constraint` that is changed and then removed leaves the
  original with no information on the change that a later mapping would need.
  A `:Block` states in its documentation which `Modification`s, if any, it
  can map only immediately
  ([`Block.h:5584-5597`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L5584-5597)).
- `map_back_Modification()` is the reverse direction, from the R3 Block to the
  original.
- `map_forward_Modifications()` and `map_back_Modifications()` take a list
  instead of one `Modification`, which allows a `:Block` to map the net effect
  of many changes instead of each of them in turn. The list is passed by
  reference, and the `Modification`s that have been mapped are removed from
  it. By default, these methods call the method for a single `Modification`
  on each element of the list, from the first to the last, and remove from
  the list of the caller those for which it returns `true`.

Each of these methods has a default in the base class. `get_R3_Block()` returns
`base` if the `Block` has no sub-`Block`; otherwise, it requires a non-null
`base`, and it throws `std::invalid_argument` if there is none, since `Block`
is abstract and the method cannot allocate the right concrete type. It then
empties the sub-`Block`s of `base` and fills them with the R3 Blocks of the
sub-`Block`s of `this`, each produced with `father = base`. The `r3bc` of
the $i$-th sub-`Block` is the $i$-th element of the vector if `r3bc` is a
`SimpleConfiguration< std::vector< Configuration * > >` that has one, and
`nullptr` (which by convention selects the copy) otherwise
([`Block.h:5313-5342`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L5313-5342)).
In the base class, `map_back_solution()` and `map_forward_solution()` serve
the mirror of [§10.4](10-r3block.md#sec-10-4), and they throw
`std::invalid_argument` for any other R3 Block. Also
`map_forward_Modification()` serves the mirror first, and otherwise it
returns `false` for a `Modification` of the `Block` on which it is called and
for one of a descendant deeper than a child. A `Modification` of one of its
*direct* sub-`Block`s is instead handed to that sub-`Block`, paired with the
sub-`Block` of `R3B` in the same position (and with the corresponding element
of `r3bc`, as above). `map_back_Modification()` does the same without the
mirror, with the roles of the two `Block`s exchanged. It returns `false` for a
`Modification` of `R3B` and for one of a descendant of `R3B` deeper than a
child, and hands one of a direct sub-`Block` of `R3B` to the sub-`Block` of
the `Block` on which it is called in the same position, paired with the
former (since SMS++ 0.9.0; before, it looked for the `Block` of the
`Modification` among the sub-`Block`s of the latter, where it is not, and
therefore mapped nothing). Hence, a leaf `:Block` that wants any R3 Block
other than the mirror has to implement it in full, the copy included.

In all cases the `Configuration` passed to a mapping method must be
the *same* (or an identical) `Configuration` that was used to produce
`R3B` in `get_R3_Block()`, since this is how the `Block` knows which kind of
R3 Block it is dealing with.

### The `base` and `father` parameters

Both trailing parameters of `get_R3_Block()` make the construction
of an R3 Block composable along a class hierarchy and along a `Block`
tree.

With the parameter `base`, the construction can happen piecemeal. Consider a
class `B1 : Block` that already provides some R3 Block (say, the copy)
and a derived class `B2 : B1`. It is sensible for `B2` to offer the same
R3 Block, and wasteful for it to re-implement the part that `B1` already
knows how to handle. Hence, `B2::get_R3_Block()` allocates the R3 Block
(an object of class `B2`, in the case of the copy) and then calls
`B1::get_R3_Block( r3bc , that_object )`; `B1` fills the part of the new
object that it knows of, while `B2` takes care of the rest. In
other words, `base` is an existing object that the method populates
instead of allocating one. A `:Block` that accepts a `base` has requirements
on its concrete type, depending on `r3bc`: for the copy, `base` must be
of a class derived from the one whose `get_R3_Block()` is called (any
`B1`-or-derived for `B1::get_R3_Block()`, hence a `B2` qualifies).

Conversely, the parameter `father` serves the situation in which `base`
is not supplied and the R3 Block has to be allocated inside the method.
Then `father` is the father `Block` of the new R3 Block, passed to its
constructor, and the R3 Block is correctly nested in the surrounding
tree.

### Dynamic `Variable`s and `Constraint`s in an R3 Block

The dynamic `Constraint`s and `Variable`s of [§4.3](04-block.md#sec-4-3)
require some care in an R3 Block, since a dynamic `Constraint` is conceptually
"there even when it is not there": it contributes to defining the feasible
region of the `Block`, and therefore each feasible solution must satisfy all of
them, whether or not they have been constructed. Only the subset that is useful
for algorithmic reasons (say, the ones that a separation procedure has found to
be violated) is generated, since there can be very many. Likewise, each dynamic
`Variable` that has not been generated is assumed to be in the `Block` at its
default value (most often zero), under the assumption that this does not
invalidate the feasibility of the generated part of the solution. Hence, only
the dynamic `Variable`s needed to encode an optimal solution need be
constructed.

An R3 Block may therefore inherit either all the dynamic `Variable`s and
`Constraint`s of the original, or only those that the original has generated
when the R3 Block is produced. The second case arises when the R3 Block works
only with the abstract representation of the original, since generating
dynamic objects may require separation or pricing procedures that are
available to the original `Block` but not necessarily to the R3 Block. If they
are available, the R3 Block may generate further dynamic objects, which the
original may import with `map_back_Modification()`
([`Block.h:5256-5290`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L5256-5290));
if they are not, the dynamic objects can only be generated by the original and
then, where supported, pushed forward to the R3 Block with
`map_forward_Modification()`. A `:Block` author who provides an R3 Block of a
model with dynamic components decides, and documents, which of the two
directions the R3 Block supports. Accordingly, `map_back_solution()` is
allowed to do a best-effort job (and the solution it writes may then be
infeasible) when the R3 Block holds dynamic objects that the original has not
generated. A full map is always possible if the two are brought in sync with
the `Modification` mappings before the call.

## 10.4 The trivial case: the copy {#sec-10-4}

The simplest R3 Block is the *copy* (clone): a new `Block` of the same type,
holding the same data, in separate `Variable`s and `Constraint`s. The copy is
a Reformulation in the trivial sense (it encodes the same problem, [Lemma
10.1](10-r3block.md#lem-10-1) holding with $\phi$ and $\psi$ the two
correspondences of the `Variable`s) and it should be offered by any reasonable
`:Block`. Even so, the copy is not free, since by the identity rule the
`Variable`s of the copy are distinct objects, which share no pointer with
those of the original, and hence `map_back_solution()` from the copy to the
original has to transfer the values one by one.

For `MCFBlock`, `get_R3_Block( nullptr )` produces a copy, which is the only
R3 Block it supports
([`MCFBlock.h:1211-1220`](https://gitlab.com/smspp/mcfblock/-/blob/develop/include/MCFBlock.h#L1211-1220));
`map_back_solution()` and `map_forward_solution()` move the flows, the
potentials and the reduced costs between the two. Their `solc` is a
`SimpleConfiguration< int >` with value 1 for "primal only", 2 for "dual only"
and anything else for both (the same format applying to the unbounded primal
and dual rays).

Whenever the netCDF group of a `:Block` holds all its data, a copy can also
be had without a line of code per class, by writing the `Block` with
`serialize()` in a group of a netCDF file held in memory (an `NcMemFile`, see
`SMSnetCDF.h`) and reading the group back into a new `Block` of the same
class, or into a `base` of that class. In this way `UCBlock`, every
`UnitBlock` and every `NetworkBlock` produce their copy (since SMS++ 0.9.0),
with the data as they are when the copy is made (those changed after loading
included) and with none of the abstract representation, the `BlockConfig` or
the `Solver`s ([Source:
[`UnitBlock.h`](https://gitlab.com/smspp/ucblock/-/blob/develop/include/UnitBlock.h),
`copy_R3_Block()`]). Between two such copies, which have the same structure,
`map_back_solution()` and `map_forward_solution()` move the `Solution` that
`get_Solution()` gives with `solc`, while for any `r3bc` other than `nullptr`
these methods and `get_R3_Block()` are those of the base `Block` class.
A change of the original reaches such a copy through
`map_forward_Modification()` (since SMS++ 0.9.0): a physical `Modification` of
the `UCBlock`, of a `UnitBlock` or of a `NetworkBlock` is mapped by calling on
the copy the setter that has issued it, with the data that the original has
when the mapping is done (so that it can be deferred), and one of a sub-`Block`
by the same method of the sub-`Block`, with the same sub-`Block` of the copy.
The setter changes the abstract representation of the copy as well, hence the
abstract `Modification` are not mapped and the method returns false for them;
it does so also for a change made to the abstract representation of the
original alone (a `Variable` fixed, say), and for the physical `Modification`
that no setter of the copy can make, i.e., the change of the investment cost
of a `ThermalUnitBlock`, which comes from its `Objective`, and the fixing of
its `Variable`s ([Source:
[`UnitBlock.h`](https://gitlab.com/smspp/ucblock/-/blob/develop/include/UnitBlock.h),
`copy_R3_Modification()`]).

### A copy for every `Block`: the mirror

A `:Block` that implements no R3 Block at all still has one copy available,
which an `AbstractBlock` makes of it ([Source:
[`AbstractBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/AbstractBlock.h),
"Mirroring the abstract representation of another Block"]).
`AbstractBlock::mirror( Block * blck )` builds the (empty) `AbstractBlock` as
a copy of the abstract representation of `blck`: one `ColVariable` per
`ColVariable`, one `Constraint` per `Constraint`, the `Objective`, and one
inner `AbstractBlock` per sub-`Block`, recursively, the groups keeping their
shape and their order. A `Variable` living outside the mirrored subtree (one
in which a `Constraint` coupling `blck` to the rest is written) is not copied
but shared. The objects that can be copied are those of which the abstract
representation is made, i.e., `ColVariable`s, the `OneVarConstraint` family,
and the `FRowConstraint`s and the `FRealObjective` whose `Function` is a
`LinearFunction` or a `DQuadFunction` (a `QuadFunction`, which derives from
the latter, is copied as a `QuadFunction`, off-diagonal terms included).
Anything else is skipped and recorded in `get_mirror_issues()`, a vector with
one string per skipped object. A row whose `Function` cannot be copied is kept
with an empty `LinearFunction` and infinite sides, and a `Constraint` group of
a type the mirror does not know is left empty, as is a `Variable` group that
the copy cannot make; an `Objective` that cannot be copied is left out. A
`Variable` group not made of `ColVariable`s, and a group whose shape the copy
does not reproduce, are recorded as well. A group of `ConeConstraint`s is not
copied either (since SMS++ 0.9.0): the copy has an empty group in its place,
so that the indices of the groups still match, and an issue records it. The
only exception is an empty group of a class derived from a cone of the core,
which its type does not distinguish from a group of another `Constraint`, and
which is therefore copied as an empty group with no issue (an empty group
loses no row of the original). The weights of the `Objective` and of the
`Variable`s of `blck` and of its sub-`Block`s are carried over. Of course, the
`AbstractBlock` must be empty, and mirroring twice is an error.

Each object of the copy knows to which object of the original it
corresponds (`mirror_of()` from the original to the copy, `mirrored_of()` from
the copy to the original, `get_mirrored()` for the mirrored `Block`).
The exact relation between the two problems is the following.

<span id="lem-10-2"></span>**Lemma 10.2.** *Let $A$ be an `AbstractBlock` on
which `mirror( blck )` has been called, and let $\sigma$ be the map
`mirror_of()` from the `ColVariable`s of the subtree of `blck` to those of
$A$, extended as the identity to the `ColVariable`s outside that subtree. (i)
If `get_mirror_issues()` is empty, a point $x$ is feasible for `blck` if and
only if $\sigma(x)$ is feasible for $A$, with the same objective value, and
hence $A$ is a Reformulation of `blck`. (ii) If each issue is a row kept with
infinite sides or a `Constraint` group left empty, $\sigma$ maps the feasible
points of `blck` into feasible points of $A$ with the same objective value,
and $A$ is a Relaxation of `blck`. (iii) If the `Objective` has been left out,
(ii) still holds for the feasible regions, but $A$ has no objective and
provides no bound.*

*Proof.* By construction, each `ColVariable` of $A$ has the type, the bounds
and the fixing of its counterpart, and each row of $A$ that is not an issue
has the `Function` of its counterpart written on $\sigma$ of its `Variable`s,
with the same sides. The same holds for the `Objective` and for the weights.
For (i), substituting $\sigma(x)$ for $x$ therefore leaves the value of each
row and of the `Objective` unchanged, and $\sigma$ is a bijection between the
two sets of `ColVariable`s (the identity outside the subtree), which gives
both directions and the equality of the objective values. [Lemma
10.1](10-r3block.md#lem-10-1) with $\phi = \sigma$ and $\psi = \sigma^{-1}$
gives the Reformulation. For (ii), the rows that are issues have infinite
sides, and the groups that are issues are empty, in $A$: hence the constraints
of $A$ are a subset of the images of those of `blck`, and each $\sigma(x)$
with $x$ feasible is feasible for $A$, with the same value. [Lemma
10.1](10-r3block.md#lem-10-1) gives $v(A) \le v(\mathtt{blck})$. For (iii),
the argument on the feasible regions does not involve the `Objective`.
$\square$

Because of case (iii), a copy with issues should not be called a relaxation
without qualification, and the caller should read the issues before using
the value of the copy as a bound.

Whenever the R3 Block it is given is an `AbstractBlock` that mirrors the same
`Block`, the base `Block` class dispatches `map_back_solution()`,
`map_forward_solution()` and `map_forward_Modification()` to the mirror,
calling `mirror_write()`, `mirror_read()` and `mirror_forward_Modification()`
respectively. Note that this `map_back_solution()` copies the primal values
only and ignores `solc`; the dual values of the copy are written into the
original by a separate call to `mirror_write_duals()`. Hence, a mirror is an R3
Block of any `Block` that does not override these methods, or whose overrides
call those of the base class first, and an `UpdateSolver`
([§10.6](10-r3block.md#sec-10-6)) registered to the original keeps it in sync
like any other R3 Block, without a line of code in the original. This is not
the case for `MCFBlock` and `CapacitatedFacilityLocationBlock`, whose overrides
do not call the base class: given a mirror, their `map_back_solution()` and
`map_forward_solution()` throw `std::invalid_argument`, and so does their
`map_forward_Modification()` for a physical `Modification`, while it returns
`false` for an abstract one (i.e., for those that the mirror would follow).
Also, an `R3BSolver` ([§10.9](10-r3block.md#sec-10-9)) can solve through the
mirror only if the `:Block` returns it from its `get_R3_Block()`, which the
base class does not do.

As for the `Modification`s, `mirror_forward_Modification()` follows the changes
of the coefficients of a `LinearFunction` or of a `DQuadFunction` and of the
`Variable`s it has, of the sides of a `RowConstraint` and of the `Variable` of
a `OneVarConstraint`, the relaxing and enforcing of a `Constraint`, the type
and the fixing of a `ColVariable`, the sense of the `Objective`, and the
weights of a `Block` of the subtree (since SMS++ 0.9.0), which are set to its
copy, the latter issuing a `BlockWeightMod` of its own; those of a `Block`
copied into an ancestor, which are in the coefficients of the copy, are not
followed, nor are they when a `Solver` registered to the copy cannot take the
change. It also follows dynamic `Constraint`s added to or removed from a
`std::list`, as well as dynamic `ColVariable`s added to one. However, a dynamic `Variable` removed,
a `ConeConstraint` added, a group made of a `boost::multi_array` and an
`NBModification` cannot be followed. Then `false` is returned, meaning "the
copy is stale", and `mirror()` has to be called again on a new `AbstractBlock`.
A physical `Modification`, which does not concern the abstract representation,
is ignored. When it is reached through `map_forward_Modification()`, the copy
issues the `Modification`s of its changes as prescribed by the `issueAMod` of
that method (`eModBlck` by default), and therefore a `Solver` registered to the
mirror is informed of the changes forwarded by an `UpdateSolver` or by an
`R3BSolver`. Called directly, instead, `mirror_forward_Modification()` makes
them with `eNoMod` by default, which suits a copy that no `Solver` has loaded.

### A sized copy

A mirror can also be *sized*. A `:Block` may have a size parameter $k$ that
multiplies some of its data (a row $A_i x \le b_i$ becoming $A_i x \le k\,
b_i$, or a cost $c$ becoming $k\, c$). When $k$ is a column of the model,
instead of a datum, it is a `Variable`, which is either one that the `Block`
owns, declares with `set_owned_size_variable()` and returns from
`get_size_variable()`, or one of another `Block` (normally the father) that
it is given with `set_size_variable( Variable * size_var , c_ModParam
issueAMod = eNoBlck )`. The latter returns `false`, with no change, if the
`Block` takes no such `Variable`, as the base class does ([Source:
[`Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h),
"Sizing of this Block"]).

`AbstractBlock::set_size_variable( v )` writes into a mirror the mirrored
`Block` scaled by $v$. Every row $l \le a x \le u$ becomes $a x - u v \le 0$
and $a x - l v \ge 0$ (one row when $l = u$ or a side is infinite), and the
finite nonzero sides of a `OneVarConstraint` become such rows, while its sides
0 stay as they are. The copy of a `OneVarConstraint` that would be left with no
finite side, or whose type does not let a nonzero side change, is put on a
`ColVariable` of its own that nothing else uses. The bounds $-1$ and $1$ of a
unitary `ColVariable` become rows, the `ColVariable` taking the type without
them, while a `ColVariable` fixed to $c$ is unfixed and given the row
$x - c v = 0$. Also, the constant $c_0$ of the `Objective` becomes the term
$c_0 v$. The added rows are in the last dynamic group of `Constraint`s of
the copy of the `Block` of the object they stand for, i.e., of the mirror or
of one of its sub-`Block`s, so that the constraints weight of a sub-`Block`,
which the copy has and which only concerns the rows outside of it, does not
multiply their terms (since SMS++ 0.9.0), while the added `ColVariable`s
are in the last dynamic group of `Variable`s of the mirror. A change of the
weights of a sub-`Block` leaves these rows as they are, and therefore the
sized copy of an easy component that the master of the `BundleSolver` holds
with bit 4 of `intDoEasy` survives it, instead of being replaced by the
inner `Block`. The mirrored
`Block` is not touched, and its `Modification`s are written in the copy in this form. The method returns `false`, with no change,
if `v` is not a `ColVariable`, if the `AbstractBlock` is not a mirror, if it
already has (or owns, or has kept from the mirrored `Block`) another size
`Variable`, or if it has mirror issues. It does the same if the mirrored
`Block` has an integer `ColVariable`, or a row or an `Objective` whose
`Function` is not a `LinearFunction`. Calling it again with the same `Variable`
has no effect, and `nullptr` takes away a `Variable` given by this method,
which gives back the plain copy (a size `Variable` owned or kept from the
mirrored `Block` cannot be taken away, and `false` is returned). Note that
`mirror()` keeps the size `Variable` of the mirrored `Block`, if any, i.e.,
its copy if the `Block` owns it and the same `Variable` if the `Block` has
been given one, which `Block::get_given_size_variable()` returns for every
`:Block` (since SMS++ 0.9.0; e.g., the multiplier lambda of a
`PolyhedralFunctionBlock`), and that `get_given_size_variable()` of the copy
returns the size `Variable` of the copy, given or kept. Since each scaled row
is the original one with its sides multiplied by
$v$, for $v > 0$ a point $x$ is feasible for the original if and only if $v x$
is feasible for the sized copy, whose feasible region is therefore the
perspective of the original one (on which, e.g., a capacity-expansion master
can be built).

### The LP dual of an `AbstractBlock`

When the abstract representation of an `AbstractBlock`, together with that
of its sub-`Block`s, is a Linear Program, the `AbstractBlock` also produces
the dual of that program as an R3 Block (since SMS++ 0.9.0; [Source:
[`AbstractBlock.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/AbstractBlock.h),
"The LP dual of the AbstractBlock as one of its R3 Block"]). This R3 Block
is selected by giving `get_R3_Block()` a `SimpleConfiguration< int >` whose
value is `AbstractBlock::kDualR3B`, while any other `r3bc` is handled as in
the base class. Since a mirror is an `AbstractBlock`, the dual of the
abstract representation of any `Block` is obtained from its mirror. We
dualize the problem of the full subtree as a `Solver` attached to the
`AbstractBlock` sees it: the `Objective` of each sub-`Block` is multiplied by
its weight, the coefficients of a `Variable` in the `Constraint`s of another
`Block` by the constraints weight, and the relaxed `Constraint`s are
left out. We write this problem as

$$
(P) \qquad \min \{\, c x + c_0 : l_i \le a_i x \le u_i \;\; i \in I \,\}
$$

where the rows $I$ are the `FRowConstraint`s, the `OneVarConstraint`s (with
$a_i x = x_j$) and, for each `ColVariable` $x_j$ whose type has a finite
bound or which is fixed, the row $lb_j \le x_j \le ub_j$ of its bounds (a row
that belongs to no `Constraint`). A `Variable` outside of the subtree, in
which a `Constraint` or an `Objective` coupling the `AbstractBlock` to the
rest of the model is written, is a constant of $(P)$. Its term, with the
value that the `Variable` has when the dual is built, is moved to the sides
of the row (to $c_0$, for an `Objective`), as is the constant term of the
`LinearFunction` of the row, and the value of a fixed `ColVariable` is read
in the same way. Since changing the value of a `Variable` issues no
`Modification`, a later change of either value is not followed by the dual,
which then has to be built again. The dual of $(P)$ is

$$
(D) \qquad \max \{\, \textstyle\sum_{i \in I} ( l_i w_i + u_i z_i ) + c_0 :
\sum_{i \in I} a_{ij} ( w_i + z_i ) = c_j \;\; \forall j \,,\;
w \ge 0 \,,\; z \le 0 \,\}
$$

where $w_i$ exists only for a finite $l_i$ and $z_i$ only for a finite
$u_i$, an equality row ($l_i = u_i$) has a single free $w_i$, and hence a
row with no finite side has no dual `Variable`; a maximization has the
minimization dual, with $w \le 0$ and $z \ge 0$. Its `AbstractBlock`
has no sub-`Block`, an `FRealObjective` and two static groups. The first holds
the `ColVariable`s of $(D)$ in the order of the rows of $(P)$, i.e., the
`Constraint`s of each `Block`, with the `Block`s in breadth-first order, and
then the rows of the bounds; the second holds the row of $(D)$ of each
`ColVariable` of $(P)$. Its method `get_dualized()` returns the `Block` of
which it is the dual. By LP duality, $(D)$ has the optimal value of $(P)$
whenever either of them has an optimal solution; hence $(D)$ is a
Reformulation of $(P)$ as far as the optimal value is concerned, and its
dual is again an LP with the sense of $(P)$.

Solutions are moved by `map_back_solution()` and `map_forward_solution()` of
the `AbstractBlock`, which recognize the dual by `get_dualized()` and ignore
`r3bc` and `solc`. The former writes into each `RowConstraint` of $(P)$ the
dual value $-(w_i + z_i)$, the coefficient of the row in the Lagrangian
function as the sign convention of `RowConstraint` requires
([§9.4](09-solution.md#sec-9-4)). It also writes into each `ColVariable` $x_j$
that is not fixed minus the dual value of its row in $(D)$, since each of the
two problems is the dual of the other; note that this value is available only
after the `Solver` of $(D)$ has written its dual solution
(`get_dual_solution()`, which the `R3BSolver` calls when `intR3BDualSol` is 1,
cf. [§10.9](10-r3block.md#sec-10-9)). Since the dual `Variable`s of the rows of
the bounds have no `Constraint` to be written into, they are lost. This loses
nothing for a `ColVariable` with a single finite bound, such as the sign
condition $x_j \ge 0$, or for a fixed one, since then the dual `Variable` is
the reduced cost $c_j - \sum_i a_{ij} ( w_i + z_i )$, which the dual values of
the `RowConstraint`s give anyway. For a `ColVariable` with both bounds finite
(i.e., with an upper bound), instead, the split of the reduced cost between its
lower and its upper bound is lost. The latter method does the reverse: minus
the dual value of each `RowConstraint` goes to the dual `Variable` of its row
whose sign admits it, the rows of the bounds take what is left of the equality
of $(D)$, and the row of $(D)$ of each $x_j$ gets the dual value $-x_j$.

The dual is built from the current state of $(P)$. It follows those changes
of $(P)$ that LP duality turns into changes of the data of $(D)$ without
touching its structure, i.e., the changes of the costs, which are the sides of
the rows of $(D)$, and those of the sides, which are the costs of $(D)$. Thus,
`map_forward_Modification()` of the `AbstractBlock` maps a change of the
coefficients of the `LinearFunction` of the `Objective` of a `Block` of the
subtree (a `C05FunctionModLin`) into one of the sides of the rows of $(D)$ of
the `ColVariable`s concerned (or of the constant of the `Objective` of $(D)$,
for a `Variable` outside of the subtree), and a change of the constant term of
that `LinearFunction` into one of the constant of the `Objective` of $(D)$.
Conversely, a change of the constant term of the `LinearFunction` of a
`FRowConstraint`, which moves its sides, and a change of the sides of a
`FRowConstraint` or of a `OneVarConstraint` (a `RowConstraintMod`) are mapped
into changes of the coefficients of $w_i$ and $z_i$ in the `Objective` of
$(D)$; this is why every dual `Variable` is in that `Objective`, with
coefficient 0 if its side is 0. In all cases, the `Modification`s of
$(D)$ are issued as prescribed by the `issueAMod` argument. However, a change
of the sides is mapped only if the finite sides stay finite, the infinite ones
stay infinite and an equality does not become a range, since otherwise a dual
`Variable` should appear or go, which the static group of the dual
`Variable`s cannot do. A range that becomes an equality is instead mapped,
$w_i + z_i$ then playing the role of its free dual `Variable`. Finally, a
change of a relaxed row, which is not in $(P)$, needs no mapping and is
answered with `true`, as are a physical `Modification` other than an
`NBModification`, since the abstract representation is not concerned with it,
and a `GroupModification` whose sub-`Modification`s are all mapped.

Any other change of the sides is answered with `false`, and so is any other
change of $(P)$, i.e., of a coefficient of a row, of the type, the bounds or
the fixing of a `ColVariable`, of the sense or the `Function` of an
`Objective`, of the weights or of the relaxation of a `Constraint`. The same
holds for the `Variable`s and `Constraint`s that come and go and for an
`NBModification`, and after any of these the dual has to be built again. We
remark that the sides are read from $(P)$ when the `Modification` is mapped,
and hence that the `Modification` is to be mapped as soon as it is issued, as
the `UpdateSolver` and the `R3BSolver` do. Since both ignore the value
returned by `map_forward_Modification()` ([§10.9](10-r3block.md#sec-10-9)), a
change that is not mapped leaves the dual out of date without notice.

Anything that is not a Linear Program makes `get_R3_Block()` throw
`std::logic_error` before any object is built (cf. the Doxygen of
`AbstractBlock::get_R3_Block()`), e.g., an integer `ColVariable`, a row or an
`Objective` whose `Function` is not a `LinearFunction`, or two `Objective`s of
opposite sense. A group of `ConeConstraint`s is skipped if it is empty or all
its cones are relaxed, as a relaxed row is; otherwise, it makes
`get_R3_Block()` throw `std::logic_error` as well, naming the first cone that
is not relaxed.

## 10.5 The non-trivial case: the MCF flow relaxation of CFL {#sec-10-5}

A non-trivial R3 Block is the one offered by
`CapacitatedFacilityLocationBlock`: besides the copy, it can produce an
`MCFBlock` that represents the continuous flow relaxation of the CFL problem
([`CapacitatedFacilityLocationBlock.h:1122-1194`](https://gitlab.com/smspp/capacitatedfacilitylocationblock/-/blob/develop/include/CapacitatedFacilityLocationBlock.h#L1122-1194)).
With the notation of the header, there are $m$ facilities $i \in I$ with
capacity $Q_i > 0$ and fixed cost $F_i$, and $n$ customers $j \in J$ with
demand $D_j > 0$; $C_{ij}$ is the cost of serving all the demand of $j$ from
$i$, $X_{ij} \in [0, 1]$ the fraction of it that is served, and $Y_i \in \{0,
1\}$ is 1 if $i$ is open. The problem reads

$$
\begin{aligned}
\min \;& \sum_{i \in I} \sum_{j \in J} C_{ij} X_{ij} +
\sum_{i \in I} F_i Y_i \\
& \sum_{i \in I} X_{ij} = 1 && j \in J , \\
& \sum_{j \in J} D_j X_{ij} \le Q_i Y_i && i \in I , \\
& X \in [0,1]^{m \times n} ,\; Y \in \{0,1\}^m
\end{aligned}
\tag{10.1}
$$

where some $Y_i$ may be fixed to 0 or to 1 (the optional bound on the number
of open facilities, cf. `get_NMaxFacilities()`, is left out of (10.1), since
the flow relaxation ignores it). The R3 Block is selected by `r3bc`, a
`SimpleConfiguration< int >` or a
`SimpleConfiguration< std::pair< int , double > >` whose `int` is

- 0 (also assumed if `r3bc` is `nullptr`, or of any other type): the copy,
  another `CapacitatedFacilityLocationBlock`;
- 1: an `MCFBlock` flow relaxation;
- 2: the same flow relaxation, with extra slack arcs that keep it feasible
  for every pattern of open facilities;

and whose `double`, if present, scales the cost of the slack arcs (100 by
default). Any other value of the `int` throws `std::invalid_argument`, and so
does a `base` that is not a `CapacitatedFacilityLocationBlock` for the copy,
or not an `MCFBlock` for the flow relaxation.

Call a facility *paid* if its fixed cost is paid whatever the flow, i.e.,
if it is fixed open, or if it is not fixed and $F_i < 0$ (`MCF_paid()`), and
let
$P \subseteq I$ be the set of the paid facilities. The graph has $m + n +
2$ nodes: one per facility (deficit 0), one per customer (deficit
$D_j$), a super-source (deficit $-\sum_j D_j - m$) and a "constant" node
(deficit $m$). It has at least $m(n + 2)$ arcs, i.e., (i) a facility
arc from the super-source to each facility $i$, with capacity $Q_i$ and
cost $F_i / Q_i$, or 0 if $i \in P$, and (ii) a transportation arc from
each facility $i$ to each customer $j$, with infinite capacity and cost
$C_{ij} / D_j$, the transportation cost per unit of demand. Last, there
is (iii) one arc per facility from the super-source to the constant node, with
capacity 1 and cost $F_i$ if $i \in P$ and 0 otherwise, which the
deficit of the constant node forces to carry one unit each; hence,
these arcs carry the constant $\sum_{i \in P} F_i$ of the objective.
Furthermore, the facility arcs of the facilities fixed closed are closed. In
variant 2,
$n$ further slack arcs go from the super-source to each customer, with
infinite capacity and a cost of the scale factor times one plus the
largest cost of a path to that customer, which absorb any demand that
the open facilities cannot serve. Their cost is not updated when the
costs of the CFL change.

That this `MCFBlock` is a Relaxation in the sense of
[§10.1](10-r3block.md#sec-10-1) is the following statement, where the
*weak continuous relaxation* of (10.1) is the problem obtained by
replacing $Y \in \{0,1\}^m$ with $Y \in [0,1]^m$ (with the same
fixings).

<span id="lem-10-3"></span>**Lemma 10.3.** *The optimal value of the flow
relaxation of variant 1 equals the optimal value of the weak continuous
relaxation of (10.1), and therefore it is a lower bound on the optimal value
of (10.1). The optimal value of variant 2 is not larger than that of variant
1, and variant 2 always has a feasible flow.*

*Proof.* Let $(X, Y)$ be feasible for the weak relaxation and define the
flow $\varphi_{ij} = D_j X_{ij}$ on the transportation arcs,
$\sum_j \varphi_{ij}$ on the facility arc of $i$, and 1 on each arc of
the constant node. Conservation at customer $j$ is
$\sum_i D_j X_{ij} = D_j$, i.e., the assignment constraint of (10.1);
conservation at facility $i$ holds by definition. The flow on the
facility arc is $\sum_j D_j X_{ij} \le Q_i Y_i \le Q_i$, and it is 0 if
$i$ is fixed closed ($Y_i = 0$); conservation at the super-source and at
the constant node follows from the others. Its cost is

$$
\sum_{i,j} \frac{C_{ij}}{D_j} D_j X_{ij} +
\sum_{i \notin P} \frac{F_i}{Q_i} \sum_j D_j X_{ij} +
\sum_{i \in P} F_i
\;\le\; \sum_{i,j} C_{ij} X_{ij} + \sum_{i \in I} F_i Y_i ,
$$

since, for $i \notin P$, either $i$ is fixed closed and both sides are 0, or
$F_i \ge 0$ and $\sum_j D_j X_{ij} \le Q_i Y_i$, while for $i \in P$ either
$Y_i = 1$ (fixed open) or $F_i < 0$ and $Y_i \le 1$, hence $F_i \le F_i Y_i$.
Conversely, let $\varphi$ be a feasible flow, and set
$X_{ij} = \varphi_{ij} / D_j$, $Y_i = 1$ for $i \in P$ and
$Y_i = \sum_j \varphi_{ij} / Q_i$ otherwise. Then $X \ge 0$ and
$\sum_i X_{ij} = 1$ by conservation at $j$, whence $X_{ij} \le 1$;
$Y_i \in [0, 1]$ by the capacity of the facility arc, a facility fixed closed
has $Y_i = 0$ and one fixed open is in $P$. The capacity constraint holds with
equality for $i \notin P$, and for $i \in P$ since
$\sum_j \varphi_{ij} \le Q_i$; and the cost of $(X, Y)$ in (10.1) equals that
of $\varphi$, term by term. The two maps satisfy the hypotheses of [Lemma
10.1](10-r3block.md#lem-10-1), which gives the equality; the weak relaxation
is a Relaxation of (10.1) by [Lemma 10.1](10-r3block.md#lem-10-1) with $\phi$
the identity. Every flow of variant 1 is a flow of variant 2 with the
slack arcs at 0 and the same cost, which gives the second inequality.
Finally, in variant 2 the flow that sends $D_j$ from the super-source to each
customer $j$ on its slack arc, 1 on each arc of the constant node and 0
elsewhere is feasible. $\square$

This proof also shows how a flow is read as a solution of the CFL, as
`map_back_solution()` does: $X_{ij} = \varphi_{ij} / D_j$, and
$Y_i = 1$ for a paid facility and $Y_i = \varphi_i / Q_i$ for the others,
$\varphi_i$ being the flow on its facility arc. The weak relaxation is
weaker than the one with the strong constraints $X_{ij} \le Y_i$ (cf.
the formulations of [§3.5](03-mental-model.md#sec-3-5)), which the flow
relaxation cannot express; it is, however, a min-cost flow instead of a
MILP, and it is usually solved faster.

Besides giving the R3 Block described here, the same construction is used in
the "Benders friendly" formulation of CFL (BenForm,
[§3.5](03-mental-model.md#sec-3-5)), where the `MCFBlock` is wrapped in a
`BendersBFunction` that produces the Benders cuts
([Chapter 14](14-lag-benders-bfunction.md#ch-14),
[Recipe R5](R5-cfl-benders.md#rec-R5)); there, the facility arcs cost 0,
since the fixed costs are in the master, and the constant node is absent.

The copy has all the data of the original, the bound on the number of open
facilities included (since SMS++ 0.9.0; before, the copy lost it, and
therefore a bound or a solution of the copy need not be one of the original).
`CapacitatedFacilityLocationBlock` implements `map_back_solution()`,
`map_forward_solution()` and `map_forward_Modification()` for both the copy
and the MCF R3 Block, with `solc` a `SimpleConfiguration< int >` whose bit 0
selects $Y$ and bit 1 selects $X$ (3, all, if `solc` is `nullptr`).
`map_forward_Modification()` maps the physical `Modification`s only (the
abstract ones are intercepted and turned into physical ones, [Chapter
8](08-modification-janus.md#ch-8)). When mapping to the MCF R3 Block, it
leaves the flow relaxation as it is, and returns `false`, for a change
between the splittable and the unsplittable version, which have the same
flow relaxation, and for one of the bound on the number of open facilities,
which the flow relaxation ignores; to the copy, instead, it maps both (the
latter since SMS++ 0.9.0), as well as the re-loading of the original by an
`NBModification`, with the bound and the unsplittability (which were
dropped before). `map_back_Modification()` is implemented for the
copy only, and returns `false` for the MCF R3 Block. `map_back_solution()` and
`map_forward_solution()` read or write the abstract `Variable`s of the
`CapacitatedFacilityLocationBlock`, and they throw `std::invalid_argument` if
these have not been generated, whereas `get_R3_Block()` and
`map_forward_Modification()` work on the data of the `:Block` and do not
require them.

## 10.6 Keeping an R3 Block in sync: `UpdateSolver` {#sec-10-6}

When an algorithm holds both an original `Block` and one of its R3 Blocks and
changes the original, the R3 Block has to be updated to match. Doing this by
hand (intercepting each `Modification` of the original and calling
`map_forward_Modification()`) is mechanical and error-prone, and the framework
packages it as a `:Solver`,
[`UpdateSolver`](https://smspp.gitlab.io/smspp-project/d4/d0f/class_s_m_spp__di__unipi__it_1_1_update_solver.html),
whose only job is to forward `Modification`s. Its constructor is

```cpp
UpdateSolver( Block * R3B , Configuration * r3bc = nullptr ,
              int options = 0 , ModParam issuePMod = eNoBlck ,
              ModParam issueAMod = eModBlck );
```

where `R3B` is the "other" `Block` (it throws `std::invalid_argument` if it is
`nullptr`), `r3bc` the `Configuration` that produced the R3 Block, and
`issuePMod` and `issueAMod` are passed on to the mapping methods
([`UpdateSolver.h:78-129`](https://gitlab.com/smspp/smspp/-/blob/develop/include/UpdateSolver.h#L78-129)).
Its `options` are coded bit-wise, and bit 0 chooses the direction: with 0, the
`Block` the `UpdateSolver` is registered to is the original, and each
`Modification` is mapped forward to `R3B`; with 1, it is the R3 Block, `R3B` is
the original, and each `Modification` is mapped back to it. Bit 1 passes the
`Modification` to `R3B` unchanged instead of mapping it, bits 2 and 3 restrict
the forwarding to the `Modification`s of the `Block` or to those of its
sub-`Block`s, and bits 4 and 5 to those with `concerns_Block()` true or false.
The forwarding is immediate, as the mapping of some `Modification`s requires
([§10.3](10-r3block.md#sec-10-3)): `add_Modification()` applies the filters
of bits 2 to 5 and passes the `Modification` unchanged if bit 1 is set, while
otherwise it locks `R3B`, if it does not hold its lock already (throwing
`std::logic_error` if it cannot), calls the mapping method and unlocks it,
also if the mapping throws. Hence, no `Modification` is stored, and
`compute()` only returns `kError`.

<span id="lem-10-4"></span>**Lemma 10.4.** *Let an `UpdateSolver` with bits 0
to 5 of `options` equal to 0 be registered to a `Block` $B$, with `R3B` $= R$
produced by `B->get_R3_Block( r3bc )` and the same `r3bc`. Suppose that, for
each `Modification` $\mu$ issued by $B$, `map_forward_Modification( R , mu ,
r3bc )` either returns `false` or changes $R$ into the R3 Block that
`get_R3_Block( r3bc )` would produce from $B$ after the change described by
$\mu$. If all these calls return `true`, then after any sequence of changes of
$B$, made while the `UpdateSolver` is registered, with `Modification`s not
inhibited and with no channel open at $B$ or at its ancestors (nor a default
channel set with `set_default_channel()`), $R$ is the R3 Block of the current
$B$.*

*Proof.* By induction on the number $k$ of changes. For $k = 0$, $R$ is the R3
Block of $B$ by construction. Each change of $B$ issues its `Modification`s to
each registered `Solver`, and hence to the `UpdateSolver`, whose
`add_Modification()` calls `map_forward_Modification()` at once, before any
further change of $B$, since no channel gathers the `Modification`s into a
group delivered later. By hypothesis that call returns `true`, and therefore
it turns the R3 Block of $B$ before the change, which $R$ is by the inductive
hypothesis, into the R3 Block of $B$ after it. $\square$

This hypothesis is the contract of
`map_forward_Modification()` for a `:Block` that implements it. However, the
lemma stops holding as soon as one call returns `false`, and since
`add_Modification()` ignores the returned value, a `Modification` that the
`:Block` cannot map is dropped without notice; hence, whoever relies on an
`UpdateSolver` has to know which `Modification`s the `:Block` maps (for the
mirror and for the copies of `UCBlock`, `UnitBlock` and `NetworkBlock`,
those listed in [§10.4](10-r3block.md#sec-10-4); for CFL, those listed in its
header). Conversely, a `false` does not necessarily leave $R$
out of date, since a `:Block` may also answer `false` for a change that does
not concern its R3 Block, as CFL does for its flow relaxation
([§10.5](10-r3block.md#sec-10-5)).

In the usual idiom, one builds the original `Block`, produces its R3 Block with
`get_R3_Block()`, registers on the original an `UpdateSolver` pointing at the
R3 Block, and from then on changes only the original, which the R3 Block
follows. This keeps a relaxation faithful to the model it relaxes while the
model changes (as in a slope-scaling or branch-and-bound loop). When the R3
Block only serves to be solved, the `R3BSolver` of
[§10.9](10-r3block.md#sec-10-9) makes the R3 Block, its `:Solver` and the
forwarding out of a configuration file, and the CFL test
([Recipe R3](R3-cfl-three-ways.md#rec-R3)) uses it.

## 10.7 Example: a CFL flow relaxation kept in sync {#sec-10-7}

Slope scaling is a simple heuristic for the CFL that solves its flow
relaxation ([§10.5](10-r3block.md#sec-10-5)) repeatedly, changing the fixed
costs between one solve and the next. In the solution of the relaxation, $Y_i
= \varphi_i / Q_i$ may be much smaller than 1, and hence a facility may be
used while paying only a small part of $F_i$. Therefore, the heuristic charges
each open facility the cost $F_i / Y_i \ge F_i$, by which its current use
pays $F_i$ in full, and it solves again, hopefully obtaining a solution that
concentrates the flow on fewer facilities. Each solution, with the facilities
it uses opened, is feasible for (10.1), and it gives an upper bound.

<span id="alg-10-1"></span>**Algorithm 10.1** (slope scaling on the flow
relaxation of a CFL).

```text
 1  procedure SLOPE-SCALING(B, R, k_max)   ▷ B a CFL, R its flow relaxation
 2     F ← the fixed costs of B;  U ← +∞
 3     solve R;  ℓ ← the optimal value of R
 4     for k = 1, …, k_max do
 5        map the solution of R back into (X, Y) of B
 6        Ŷ_i ← 1 if Y_i > 0 and 0 otherwise, for i ∈ I
 7        U ← min{ U , cost of (X, Ŷ) in (10.1) with the fixed costs F }
 8        if k = k_max or the value of R repeats an earlier one then break
 9        F'_i ← F_i / Y_i if Y_i > 10⁻⁶ and F'_i ← F_i otherwise, for i ∈ I
10        change the fixed costs of B into F'      ▷ forwarded to R
11        solve R
12     restore the fixed costs F in B
13     return ℓ, U
```

By [Lemma 10.3](10-r3block.md#lem-10-3), $\ell$ at line 3 is a lower bound on
the optimal value of (10.1), while the values of $R$ at the later iterations
are not, since the costs have changed. At line 7, $(X, \hat Y)$ is feasible
for (10.1), since $\sum_j D_j X_{ij} \le Q_i Y_i \le Q_i \hat Y_i$, and hence
$U$ is an upper bound; the test opens only the facilities with
$Y_i > 10^{-6}$, as a tolerance, and its $U$ is therefore an upper bound up to
the demand, at most $10^{-6} Q_i$, served by a facility left closed. Line 8
stops a cycle, which the heuristic may well enter, and it also avoids at the
last iteration a solve whose solution would not be read. The function
`SlopeScaling()` of the test `CFL_test`
([`test.cpp`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/test.cpp))
implements [Algorithm 10.1](10-r3block.md#alg-10-1) with an `R3BSolver`
([§10.9](10-r3block.md#sec-10-9)) on the flow relaxation, which makes lines 5
and 10 one call each. With `cfl` a `CapacitatedFacilityLocationBlock` to which
a `BlockSolverConfig` has registered, as its second `Solver`, an `R3BSolver`
configured by `R3BSCfg-MCF.txt`, the loop reads (without the bounds)

```cpp
auto r3bs = dynamic_cast< R3BSolver * >(
                      *std::next( cfl.get_registered_solvers().begin() ) );
const auto F = cfl.get_Fixed_Costs();  // a copy of the fixed costs
CapacitatedFacilityLocationBlock::CntSolution y( F.size() );

for( int k = 0 ; k < 10 ; ++k ) {
 if( r3bs->compute() != Solver::kOK )
  break;
 r3bs->get_var_solution();  // the flows, mapped back into cfl
 cfl.get_facility_solution( y.begin() );
 auto NF = F;
 for( Block::Index i = 0 ; i < NF.size() ; ++i )
  if( y[ i ] > 1e-6 )
   NF[ i ] = F[ i ] / y[ i ];
 cfl.chg_facility_costs( Block::MF_dbl_sp( NF ) );  // forwarded at once
 }
```

where `get_var_solution()` has the `MCFSolver` write the flows in the
`MCFBlock`, and then has `cfl` map them back into its `Variable`s, with the
formulae given after [Lemma 10.3](10-r3block.md#lem-10-3). Note that the fixed
costs are copied before the loop, since `get_Fixed_Costs()` returns a
reference to the data of `cfl`, which `chg_facility_costs()` overwrites. The
change of the costs issues its `Modification` (the default `eNoBlck` issues
it, since a `Solver` is registered), and the `R3BSolver` maps it at once to a
change of the costs of the arcs of those facilities, from the super-source and
into the constant node. [Recipe R3](R3-cfl-three-ways.md#rec-R3)
describes the test and its other arrangements.

## 10.8 Idioms {#sec-10-8}

*The same `Configuration` for all the calls.* The `Block` uses `r3bc` to
know which R3 Block it is dealing with, and using in
`map_back_solution()` a `Configuration` different from the one given to
`get_R3_Block()` is an error.

*An `UpdateSolver` instead of forwarding by hand.* Whenever an R3 Block must
track the changes of its original (or vice versa), an `UpdateSolver` is less
code than intercepting the `Modification`s by hand, and it gets right the
direction, the locking, and the filters on `concerns_Block()`. Its limits are
those stated after [Lemma 10.4](10-r3block.md#lem-10-4). When the R3 Block is
only there to be solved, an `R3BSolver` does the same from a configuration
file ([§10.9](10-r3block.md#sec-10-9)).

*Independent lifetimes.* An R3 Block has separate `Variable`s,
`Constraint`s and `Solver`s, and a separate lifetime: it is destroyed
explicitly (unless it was created with a `father` that owns it, or by an
`R3BSolver`, which deletes it), and a solution read off it is of no use to
the original until it has been mapped back.

*The bound of a Relaxation.* The MCF relaxation of CFL gives, at the cost of
a min-cost flow, a lower bound ([Lemma 10.3](10-r3block.md#lem-10-3)) and a
solution that is typically fractional; since this is not in general a
solution of the CFL, mapping it back is the start of a rounding or branching
procedure, as in [Algorithm 10.1](10-r3block.md#alg-10-1).

## 10.9 Solving a `Block` through an R3 Block: `R3BSolver` {#sec-10-9}

The `R3BSolver` (since SMS++ 0.9.0) is a `Solver` of the core that solves
the `Block` it is attached to through one of its R3 Blocks, instead of
directly
([`R3BSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/R3BSolver.h)).
When it has both a `Block` and its configuration, i.e., at the later of
`set_Block()` and `set_ComputeConfig()`, it gets the R3 Block from the
`Block` and applies a `BlockConfig` to it. Then it generates the abstract
`Variable`s of the R3 Block (some sub-`Block`s may only appear then) and
registers to it the `Solver`s of a `BlockSolverConfig`; we call *inner*
`Solver` the first one registered directly to the R3 Block. From then on,
each `Modification` of the original `Block` is mapped to the R3 Block as soon
as it reaches the `R3BSolver`, as an `UpdateSolver` does, and hence it
reaches the inner `Solver` as a `Modification` of the R3 Block. Furthermore,
(i) `compute()` is that of the inner `Solver`, (ii) `get_var_solution()` has
the inner `Solver` write its solution in the R3 Block, and the original
`Block` map it back into its `Variable`s, and (iii) `get_lb()` and `get_ub()`
are those of the inner `Solver`, but only on the side on which the R3 Block
gives a valid bound for the original `Block`.

The R3 Block belongs to the `R3BSolver`, which deletes it, with all the
`Solver`s that the `BlockSolverConfig` has registered to it, when it is
detached from the `Block` or deleted. It is made again, from the current
state of the `Block`, when the `R3BSolver` is attached to another `Block` and
when a new extra `Configuration` is given; hence, the `Modification`s issued
before the R3 Block is made are not needed. A differential `ComputeConfig`
with no extra `Configuration` keeps it, while a non-differential one (or
`nullptr`) with no extra `Configuration` deletes it and leaves the
`R3BSolver` with none. A `Modification` that the `Block` does not map (cf.
the returned value of `map_forward_Modification()`) is ignored, as in an
`UpdateSolver`, and it is up to the `Block` to map all those that matter
for the R3 Block it makes.

The `R3BSolver` is configured from file only, through the extra
`Configuration` of its `ComputeConfig`
([§11.5](11-configuration.md#sec-11-5)), which is a
`SimpleConfiguration< std::vector< Configuration * > >` with three elements
(`set_ComputeConfig()` throws `std::invalid_argument` otherwise). Its first
element is the `Configuration` that selects the R3 Block (the `r3bc` of
`get_R3_Block()`, `map_forward_Modification()` and `map_back_solution()`),
which may be `nullptr` for the R3 Block that the `:Block` makes by default,
i.e., its copy for the `:Block`s that offer one (the base class makes none,
and the `R3BSolver` then throws `std::invalid_argument`). Next comes the
`BlockConfig` of the R3 Block, which may be `nullptr`, in which case the R3
Block is left as the `Block` makes it, and last the `BlockSolverConfig` that
registers the `Solver`s to the R3 Block, which must be there and must
register at least one `Solver` directly to the R3 Block. Other `Solver`s may
be registered as well, e.g., to the sub-`Block`s of the R3 Block, as the
inner `Solver` may need; all of them receive the `Modification`s of the R3
Block, but only the inner one is computed by the `R3BSolver`.

Two parameters are specific to the `R3BSolver`. With `intR3BKind` the user
declares the relation between the optimal values: 0 (the default) if $v(R) =
v(B)$, as for a Reformulation that keeps the objective, 1 if $R$ is a
Relaxation ($v(R) \le v(B)$ for a minimization), and 2 if $v(R) \ge v(B)$, as
for a Restriction with the same objective (any other value is refused with
`std::invalid_argument`). Note that the definitions of a Reformulation and of
a Restriction in [§10.1](10-r3block.md#sec-10-1) do not give these relations
by themselves, since, e.g., a copy without the constant of the objective is
a Reformulation. If `intR3BDualSol` is 1, `get_var_solution()` has the inner
`Solver`, when it is a `CDASolver`, also write its dual solution in the R3
Block before the `Block` maps the solution back. With 0 (the default) only the
primal solution is written, and any other value is refused with
`std::invalid_argument`; a `Solver` that is not a `CDASolver` has no dual
solution to give, and then the parameter has no effect. The LP dual of an
`AbstractBlock` ([§10.4](10-r3block.md#sec-10-4)) requires the value 1, since
the values of the `ColVariable`s of the `AbstractBlock` are minus the dual
values of the rows of the dual, which with 0 are those that the rows happen
to have (usually 0).

<span id="tab-10-1"></span>**Table 10.1.** The bounds of the inner `Solver`
that the `R3BSolver` passes on, according to `intR3BKind` and to the sense of
the `Block` (−∞ or +∞ is returned in place of a bound that does not pass).

| `intR3BKind` | minimization | maximization |
|---|---|---|
| 0, Reformulation | `get_lb()`, `get_ub()` | `get_lb()`, `get_ub()` |
| 1, Relaxation | `get_lb()` | `get_ub()` |
| 2, Restriction | `get_ub()` | `get_lb()` |

Table 10.1 is justified by the following statement, where we let $B$ be the
`Block`, $R$ its R3 Block, $v(\cdot)$ the optimal value and $\ell \le v(R)
\le u$ the bounds that the inner `Solver` gives for $R$.

<span id="lem-10-5"></span>**Lemma 10.5.** *Let $R$ be the R3 Block of the
current $B$, and let $v(R) = v(B)$ if `intR3BKind` is 0, $v(R) \le v(B)$ if it
is 1 and $v(R) \ge v(B)$ if it is 2, for a minimization (with the two
inequalities exchanged for a maximization). Then each bound that [Table
10.1](10-r3block.md#tab-10-1) passes on is a valid bound for $v(B)$ on the
same side.*

*Proof.* For a minimization, a Reformulation gives $\ell \le v(R) = v(B) \le
u$, a Relaxation gives $\ell \le v(R) \le v(B)$, and a Restriction gives $v(B)
\le v(R) \le u$. For a maximization, a Relaxation gives $v(B) \le v(R) \le u$
and a Restriction $\ell \le v(R) \le v(B)$. $\square$

The hypothesis that $R$ is the R3 Block of the current $B$ holds by the
argument of [Lemma 10.4](10-r3block.md#lem-10-4), with the `R3BSolver` in
place of the `UpdateSolver`, as long as the `Block` maps all the
`Modification`s it issues. The hypothesis on $v(R)$ is declared by the user
with `intR3BKind`, and it is not checked. In the same way, a solution of a
Relaxation that is mapped back need not be feasible for the `Block`, and
therefore `is_var_feasible()` returns `false` for a Relaxation, while
`compute()`, `has_var_solution()`, `new_var_solution()` and `get_var_value()`
are those of the inner `Solver`, i.e., they refer to the R3 Block.

An example is given by the configuration files of the CFL test. In
`R3BSCfg-MCF.txt`, the `ComputeConfig` sets `intR3BKind 1`, since the flow
relaxation of [§10.5](10-r3block.md#sec-10-5) is a Relaxation. Its extra
`Configuration` names first `R3BCfg-MCF.txt`, a `SimpleConfiguration< int >`
of value 1 that selects that R3 Block, and then `MCFBCfg.txt` for the
`BlockConfig` of the `MCFBlock`. Last comes an inline `BlockSolverConfig` with
the single `Solver` `MCFSolver<MCFSimplex>`:

```text
SimpleConfiguration<std::vector<Configuration*>>
3  # how the R3Block is made, its BlockConfig, its BlockSolverConfig
*R3BCfg-MCF.txt         # how it is made
*MCFBCfg.txt            # its BlockConfig
BlockSolverConfig  # exact type of the Configuration object
1                  # the BlockSolverConfig is a "differential" one
1                  # number of (the names of) Solver
MCFSolver<MCFSimplex>
1                  # number of ComputeConfig
*DfltCfg.txt
```

In the same test, the `BlockSolverConfig` `CFLBSCfg-LP.txt` registers a
`HiGHSMILPSolver`, which solves the continuous relaxation of the CFL, and
seven `R3BSolver`s: the first is configured by `R3BSCfg-MCF.txt`, the other
six by the files `R3BSCfg-MCF-*.txt`, each a differential override
`*R3BSCfg-MCF.txt +` that differs only in the inner `Solver` (three
`MCFSolver`s and four `MCFLemonSolver`s in all). The test solves them all, and
it compares their lower bounds with each other within the tolerance of each
`Solver`. Among the others, the files `R3BSCfg-cuts.txt`, `R3BSCfg-ld.txt` and
`R3BSCfg-ben.txt` make, in the same way, a copy of the CFL (`R3BCfg-copy.txt`)
in another formulation, solved respectively by a `:MILPSolver` with
separation, by a `LagrangianDualSolver`, and by a `:MILPSolver` that receives
the Benders cuts of the formulation.
