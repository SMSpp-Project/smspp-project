# 16. Change {#ch-16}

[Source: [`SMS++/include/Change.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h),
[`SMS++/include/AbstractChange.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/AbstractChange.h),
[`SMS++/include/ChangeSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ChangeSolver.h),
[`SMS++/include/GlobalInformation.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/GlobalInformation.h),
[`SMS++/include/BranchingRule.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BranchingRule.h),
[`BinaryKnapsackBlock/include/BinaryKnapsackBlock.h`](https://gitlab.com/smspp/binaryknapsackblock/-/blob/develop/include/BinaryKnapsackBlock.h),
[`BranchAndXSolver/include/BranchAndXSolver.h`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/include/BranchAndXSolver.h);
the tests of [`BranchAndXSolver/test/test.cpp`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/test/test.cpp)
and of [`tests/BinaryKnapsackBlock`](https://gitlab.com/smspp/tests/-/tree/develop/BinaryKnapsackBlock)]

We are concerned in this chapter with the `Change`, i.e., the object that
represents a change of a `Block` before it is made, and with the algorithms
written in terms of `Change`s, foremost the generic Branch-and-X (B&X) of
`BranchAndXSolver`, in which nothing depends on the `:Block` being solved. We
first define the concept and its undo, and prove that undoing a sequence of
`Change`s restores the state it started from ([§16.1](16-change.md#sec-16-1)).
Then we distinguish the abstract from the specific `:Change`s
([§16.2](16-change.md#sec-16-2)), explain why the concept exists alongside the
`Modification` ([§16.3](16-change.md#sec-16-3)), and list the `:Change`s of
the catalog around the reference example of `BinaryKnapsackBlock`
([§16.4](16-change.md#sec-16-4)). We introduce the two traits of the core and
the B&X built on them in [§16.5](16-change.md#sec-16-5), while
[§16.6](16-change.md#sec-16-6) discusses when a `Change` is to be preferred to
a `Modification`.

Most of the chapter is then devoted to the B&X. In
[§16.7](16-change.md#sec-16-7) we give the contract of the traits
`ChangeSolver` and `RelaxationSolver`, with the protocol of the statuses and
of the cutoff, and the `GlobalInformation` through which the cooperating
`:Solver`s share what is global to the search. We then state the B&X and prove
its correctness in [§16.8](16-change.md#sec-16-8), and give the exploration of
the tree, as pseudocode, in [§16.9](16-change.md#sec-16-9).
[§16.10](16-change.md#sec-16-10) discusses the strategies, the reoptimization
across `compute()` calls and the parallel exploration. Finally, the components
for choosing the branching variable and for estimating the children are in
[§16.11](16-change.md#sec-16-11), the `:RelaxationSolver`s of the catalog in
[§16.12](16-change.md#sec-16-12), and the notes and references in
[§16.13](16-change.md#sec-16-13).

## 16.1 Concept {#sec-16-1}

A
[`Change`](https://smspp.gitlab.io/smspp-project/db/d4d/class_s_m_spp__di__unipi__it_1_1_change.html)
is, like a `Modification`, an object that describes a change to a `Block`. The
two are duals of each other in *time*
([`Change.h:69-98`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h#L69-98)):
a `Modification` ([Chapter 8](08-modification-janus.md#ch-8)) *notifies* of a
change that has already occurred in a `Block`, so that the listening
`:Solver`s can react, while a `Change` *represents* a change that may be
applied later, carrying all the data needed to perform it.

Since a `Change` has to *enact* the change, whereas a `Modification` only
describes one that some other code has already made, a `Change` must contain
*all the new data* of the change; hence, a `Modification` may well be a thin
notification ("cost of arc 3 changed"), while a `Change` is necessarily a
self-contained instruction ("set the cost of arc 3 to 7.0").

The single defining operation is

```cpp
virtual Change * apply( Block * block ,
                        bool doUndo = false ,
                        ModParam issueMod = eNoBlck ,
                        ModParam issueAMod = eNoBlck ) = 0;
```

which applies the change to `block` (issuing `Modification`s in the usual way,
governed by the two `ModParam`s) and, if `doUndo` is `true`, returns an
*UndoChange*, i.e., a new `:Change` that, applied to `block`, restores it to
the state it was in before
([`Change.h:421-438`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h#L421-438));
the caller owns the UndoChange.

Formally, if $s$ denotes the state of a `Block` (its data, and therefore the
problem it encodes), a `Change` $c$ is a partial map $s \mapsto c(s)$, which
is defined where `apply()` does not throw, since a `:Change` refuses, by an
exception, a `Block` of the wrong type, data of the wrong size and the states
in which it could not produce its undo (cf. [§16.2](16-change.md#sec-16-2)).
The UndoChange $c^{-1}_s$ depends on $s$, since it records the data that $c$
overwrites, and it is required to satisfy $c^{-1}_s(c(s)) = s$. For some
`:Change`s, however, the undo gives back a state that encodes the same problem
(the same feasible region and the same objective function) without being the
same state of the objects, and we write $s \equiv s'$ for two such states. The
search schemes of [§16.3](16-change.md#sec-16-3) need this contract to
compose, which we make precise by the following lemma.

<span id="lem-16-1"></span>**Lemma 16.1** (Undoing a sequence of `Change`s).
*Let $C_1, \ldots, C_n$ be `Change`s applied in this order to a `Block` in
state $s_0$, each with `doUndo` true, leading to the states
$s_1, \ldots, s_n$, and let $U_k$ be the UndoChange returned by $C_k$, so that
$U_k$ applied in state $s_k$ gives a state $U_k(s_k) \equiv s_{k-1}$, where a
`Change` defined at a state $s$ is assumed to be defined at every
$s' \equiv s$ and to give two states $c(s) \equiv c(s')$. Then applying
$U_n, U_{n-1}, \ldots, U_1$ in this order in state $s_n$ gives a state
$\equiv s_0$, and it gives $s_0$ itself if $U_k(s_k) = s_{k-1}$ for each $k$.
In particular, the UndoChange of a `GroupChange` of $C_1, \ldots, C_n$, which
is the `GroupChange` of $U_n, \ldots, U_1$, restores the state before the
`GroupChange`, under the same hypotheses, provided that each sub-`Change`
either returns its UndoChange or leaves the state unchanged.*

*Proof.* By induction on $j = n, n - 1, \ldots, 0$, the state $t_j$ after
applying $U_n, \ldots, U_{j+1}$ satisfies $t_j \equiv s_j$. This holds for
$j = n$, and if it holds for $j$, then
$U_j(t_j) \equiv U_j(s_j) \equiv s_{j-1}$, by the assumption on the `Change`s
and by hypothesis. In the exact case $t_j = s_j$ and
$U_j(t_j) = U_j(s_j) = s_{j-1}$, with no need of the assumption. For $j = 0$
the claim follows. `GroupChange::apply()` with `doUndo` applies its
sub-`Change`s in order and pushes each UndoChange at the front of the new
`GroupChange`, which therefore holds them in reverse order; a sub-`Change`
that returns no UndoChange contributes nothing to it, and if a sub-`Change`
throws, the partial UndoChange is deleted and the exception propagated, the
sub-`Change`s before it remaining applied (since SMS++ 0.9.0 for the missing
UndoChange and for the deletion of the partial one;
[`Change.h:579-604`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h#L579-604)).
Hence, the first part applies to it, the sub-`Change`s that return no
UndoChange being, by hypothesis, the identity on the states where they are
applied. $\square$

We remark that the hypothesis is on each $U_k$ in the state $s_k$ in which it
was produced, since an UndoChange applied after other changes of the `Block`
restores what it recorded (e.g., the old weights of its items), which need
not be the state before its `Change`.

<span id="rem-16-1"></span>**Remark 16.1.** The specific `:Change`s of the
catalog ([Table 16.1](16-change.md#tab-16-1)) satisfy the hypothesis of
[Lemma 16.1](16-change.md#lem-16-1) with equality in each state they accept.
In fact, those of `BinaryKnapsackBlock` and `SATBlockChange` refuse to fix a
variable that is fixed and to unfix one that is not, since the undo could not
tell the previous state, and the undo of a `CSPBlockChange` sets back the
previous domains; that of a `PlanningBlockChange` (or of a
`PlanningStepChange`) sets back the old data, or with `eOpenOps` and
`eCloseOps` changes back only the operators whose availability has
changed. `AbstractChange` is exact on the "natural" states, with two
exceptions. On a variable that is not fixed, the undo of `eUnfixX` fixes it
(at its current value), and then the hypothesis fails; the undo of `eChgObj`
on a variable that was not in the objective `Function` leaves it there with a
zero coefficient, which gives an equivalent state. Similarly, the first bound
that `LagrangianDualRelaxationSolver` puts on a variable with
`intApplyStrategy` `eMaster` ([§16.12](16-change.md#sec-16-12)) becomes a new
dual pair of a `LagBFunction`, and its undo resets the constant of that pair
to the bound of the variable. Again, the redundant pair that is left gives an
equivalent state, on which a later bound on the same variable acts as on the
original one.

## 16.2 Abstract and specific `Change`s {#sec-16-2}

Like `Modification`s and `Block`s, `Change`s come in two flavors. An
*abstract* `:Change` operates on the abstract representation and therefore
applies to any `Block`; a *specific* `:Change` is written for a particular
`:Block` and uses its specialized interface to change its physical
representation directly.

In the core, the abstract `:Change` is
[`AbstractChange`](https://smspp.gitlab.io/smspp-project/db/d74/class_s_m_spp__di__unipi__it_1_1_abstract_change.html),
whose types are `eChgObj`, `eChgSense`, `eChgIntegrality`, `eFixX`, `eUnfixX`,
`eChgLB` and `eChgUB`
([`AbstractChange.h:52-82`](https://gitlab.com/smspp/smspp/-/blob/develop/include/AbstractChange.h#L52-82)).
It identifies the `ColVariable` and the `Objective` it acts upon by their
`AbstractPath` relative to the `Block` it is applied to, and hence the same
object applies to any identical copy of that `Block`. Some types have
conditions of their own, in that `eChgObj` needs an `FRealObjective` whose
`Function` is a `LinearFunction` or a `DQuadFunction` (in which case the new
quadratic coefficient is given as well) and adds to the `Function` a variable
that is not yet in it, while `eChgLB` and `eChgUB` write the new bound in the
left- or right-hand side of the first `BoxConstraint`, `LBConstraint` or
`UBConstraint` active on the variable that is a bound of it in the `Block`
the `Change` is applied to, i.e., that is not relaxed and is of that
`Block` or of one of its sub-`Block`s, and throw if there is none (since
SMS++ 0.9.0; before, the first one of any `Block`, even if relaxed, was
written). Finally,
`eFixX` on a variable fixed at another value unfixes it first, and whoever
reads the fixings receives both steps. Only `issueAMod` is used, since the
change is made on the abstract representation.

A specific `:Change` can support at most the changes that its target `:Block`
supports, and it may deliberately support *fewer*, since producing the
UndoChange of an arbitrary change can be complicated (or even impossible), and
a `:Change` that guarantees its undo may therefore be restricted to the subset
of changes it can reliably invert
([`Change.h:88-98`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h#L88-98));
the `:Change`s of `BinaryKnapsackBlock`, e.g., refuse to fix an item that is
already fixed.

## 16.3 Why `Change` exists {#sec-16-3}

### Serialization and distribution

If a `Change` only ever applied a change in the same process that created it,
it would add little over calling the `:Block`'s `chg_*()` methods directly.
Unlike a `Modification`, however, a `Change` is a plain object that holds all
its data and no reference to a `Block`, and therefore it can be written to
netCDF and read back independently of any `Block`. `Change` carries a
class-name factory of the same kind as those of `Block`, `Solver` and
`Solution` ([Chapter 18](18-factories-netcdf.md#ch-18)), with the static
methods
([`Change.h:155-320`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h#L155-320))
`Change::new_Change( name )`, which constructs an empty `:Change` of the given
class, and `Change::new_Change( group )`, which constructs the right concrete
type out of the `"type"` attribute of a netCDF group and fills it by its
`deserialize( group )`. As for files, `serialize_f( file )` appends the
`Change` to an open file as the group `Change_<n>`, where $n$ is the number of
groups that the file already has, and the static
`Change::deserialize( file , n )` reads back the $n$-th `Change` of a file.
Similarly, `serialize( filename )` writes the `Change` as the only one of a
new file, and `Change::deserialize(
"filename[n]" )` reads the $n$-th one of the named file. Each leaf `:Change`
of the catalog ([§16.4](16-change.md#sec-16-4)) can be serialized and read
back (`BinaryKnapsackBlockSbstChange` since SMS++ 0.9.0, as in 0.8.0 it wrote
the bytes of its vector of items instead of the items), with two exceptions
that concern the `Change`s of the B&X. A `GroupChange` writes only its
type and cannot be read back (its `deserialize()` throws), and a
`LagrangianChange` writes only the data of the `AbstractChange` it is; hence,
it is read back as a `LagrangianChange` without the multipliers and the record
of the branching that it carries for its children
([§16.12](16-change.md#sec-16-12)).

One intended use of this is message-passing distributed computation, in
which a process computes a `Change`, serializes it and ships it to another
process holding a copy of the `Block`, which deserializes and `apply()`s it.
`:Solver`s distributed in this sense are not part of SMS++ at present; within
one process, however, the parallel exploration of `BranchAndXSolver` already
uses `Change`s as plain data, since its workers apply the `Change`s found
along the path to a node to their copies of the `Block`
([§16.10](16-change.md#sec-16-10)).

### Support for generic search schemes

A second reason, and at present the main one, for `Change` to exist is that it
makes it possible to write search algorithms in terms of abstract *moves* that
are independent of the `:Block` they are applied to. A branch-and-bound, a
B&X scheme, a large-neighborhood search and a local-search metaheuristic all
repeat, in their simplest form, the steps "apply a move, explore, then undo or
commit"; if the move is a `Change`, the *search driver* need know nothing
about the concrete `:Block`, since it only applies `Change`s and rolls them
back, and therefore the same driver works for any problem class that supplies
the appropriate `:Change`s. The undo facility of
[§16.1](16-change.md#sec-16-1) makes this roll-back rather cheap, since by
[Lemma 16.1](16-change.md#lem-16-1) the UndoChanges applied in reverse order
restore any previous state of the path, wherever the `:Change`s support the
undo.

In a B&X, in particular, the `Change`s encode the *branching rule*, and they
are produced by the `:Solver` that solves the relaxation. Since this
`:Solver` may be a *specialized* one, it can construct branching `Change`s
tailored to the structure of the problem and to its ability to
reoptimize after the branch, i.e., moves that its warm-start machinery (cf.
the reoptimization vocabulary of [Chapter 13](13-function-family.md#ch-13))
can usually absorb cheaply. The search driver, instead, stays generic, in
that it receives the `Change`s from the relaxation `:Solver`, applies them to
descend the tree and uses the UndoChanges to backtrack, with no code specific
to the problem. We describe this decoupling of a generic B&X driver from a
source of branching `Change`s specific to the problem and to the `Solver`
from [§16.5](16-change.md#sec-16-5) on.

## 16.4 The reference example: `BinaryKnapsackBlock`'s `Change`s {#sec-16-4}

`BinaryKnapsackBlock`, the reference implementation of the `Change` family,
has three specific `:Change` classes:

- [`BinaryKnapsackBlockChange`](https://smspp.gitlab.io/smspp-project/d8/d50/class_s_m_spp__di__unipi__it_1_1_binary_knapsack_block_change.html),
  the base, which holds a type (`eChgWeight`, `eChgProfit`,
  `eChgIntegrality`, `eChgCapacity`, `eFixX`, `eUnfixX`, `eChgSense`
  or `eEmpty`) and a vector of data;
- `BinaryKnapsackBlockRngdChange`, a change of a contiguous range of
  items;
- `BinaryKnapsackBlockSbstChange`, a change of an arbitrary subset of
  items,

mirroring, on the `Change` side, the `Rngd` / `Sbst` distinction that the
`Modification` family draws ([Chapter 8](08-modification-janus.md#ch-8)) and
that the methods factory draws ([Chapter 15](15-methods-factory.md#ch-15)).
Each carries the new data (weights, profits, capacity, fixings) for the items
it covers, can be serialized to netCDF, applied to a `BinaryKnapsackBlock`,
and produce its UndoChange within the subset it supports. Any other `Block`
makes `apply()` throw `std::invalid_argument`, as does a data vector whose
size differs from that of the range. For a change of weights the UndoChange is
the change with the old weights of the same items, which satisfies the
hypothesis of [Lemma 16.1](16-change.md#lem-16-1) with equality. For instance,
if `bkb` is a `BinaryKnapsackBlock` of 3 items whose weights are 1, 2 and 3,
we can write

```cpp
// new weights for the items [ 0 , 3 ); in a distributed setting it would
// rather be read with Change::new_Change() out of a netCDF group
BinaryKnapsackBlockRngdChange chg( BinaryKnapsackBlockChange::eChgWeight ,
                                   { 5 , 6 , 7 } , Block::Range( 0 , 3 ) );

Change * undo = chg.apply( &bkb , true );  // weights 5 , 6 , 7
// ... explore the changed Block ...
undo->apply( &bkb );                       // back to the weights 1 , 2 , 3
delete undo;
```

The other `:Change` classes of the catalog are listed in [Table
16.1](16-change.md#tab-16-1).

<span id="tab-16-1"></span>**Table 16.1.** The `:Change` classes in `develop`,
with their types and the UndoChange that `apply()` returns.

| Class | Module | Types | UndoChange |
|---|---|---|---|
| `AbstractChange` | core | `eChgObj`, `eChgSense`, `eChgIntegrality`, `eFixX`, `eUnfixX`, `eChgLB`, `eChgUB` | the same type with the old data; `eUnfixX` after `eFixX` of a free variable, `eFixX` after `eUnfixX` ([Remark 16.1](16-change.md#rem-16-1)) |
| [`GroupChange`](https://smspp.gitlab.io/smspp-project/d9/d1c/class_s_m_spp__di__unipi__it_1_1_group_change.html) | core | a list of `Change`s applied in order | the `GroupChange` of the undos in reverse order |
| `BinaryKnapsackBlock[Rngd/Sbst]Change` | `BinaryKnapsackBlock` | as above | the old data; `eUnfixX` after `eFixX` and vice versa |
| [`SATBlockChange`](https://smspp.gitlab.io/smspp-project/d9/d02/class_s_m_spp__di__unipi__it_1_1_s_a_t_block_change.html) | `SATBlock` | `eFixX`, `eUnfixX` of some $x$ | the other type, at the previous values |
| [`CSPBlockChange`](https://smspp.gitlab.io/smspp-project/d2/d63/class_s_m_spp__di__unipi__it_1_1_c_s_p_block_change.html) | `CSPBlock` | `eAssign`, `eRemove`, `eSplitLE`, `eSplitGT`, `eSetDomain` of some domains | `eSetDomain` with the previous domains and the whole previous state of their view |
| [`LagrangianChange`](https://smspp.gitlab.io/smspp-project/d7/da2/class_s_m_spp__di__unipi__it_1_1_lagrangian_change.html) | `LagrangianDualSolver` | those of `AbstractChange` | as `AbstractChange`, or as in [Remark 16.1](16-change.md#rem-16-1) |
| `PlanningBlockChange` | `PlanningBlock` | `eChgInit`, `eChgGoal`, `eChgCost`, `eChgDesign`, `eChgBudget` (since SMS++ 0.9.0) with the new data, `eOpenOps`, `eCloseOps` of some operators | the same type with the old data; `eCloseOps` (`eOpenOps`) of the operators that `eOpenOps` (`eCloseOps`) has opened (closed) |
| `PlanningStepChange` | `PlanningBlock` | `eChgInit` by an operator, forward or backward | the other direction |

`CSPBlockChange` (since SMS++ 0.9.0) restricts or restores the current domains
of some variables of a `CSPBlock`, as a branching does. With the value $d_k$
given for the variable $v_k$, `eAssign` makes the domain of $v_k$ the value
$d_k$ only, `eRemove` takes $d_k$ out of it, `eSplitLE` keeps its values not
larger than $d_k$ and `eSplitGT` those larger; `eSetDomain` gives each
variable the values listed for it, and it is the undo of the others. The
box, the fixings and the indicators of the abstract representation follow
the new domains, as the `issueAMod` of `apply()` says, and with a structure
the change goes to the sub-`Block`s that hold the variables; the undo
carries the whole state of before of the variables (domains, boxes and
fixings), which it writes back as it is, so that it gives back exactly
what was there after any `AbstractChange` undone before it (since SMS++
0.9.0). A
`LagrangianChange` is an `AbstractChange` that the `apply()` of a
`LagrangianDualRelaxationSolver` handles in a specific way
([§16.12](16-change.md#sec-16-12)); applied directly to a `Block`, this has to
be an `AbstractBlock`.

## 16.5 `ChangeSolver`, `RelaxationSolver` and `BranchAndXSolver` {#sec-16-5}

[Source: [`SMS++/include/ChangeSolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ChangeSolver.h),
[`BranchAndXSolver/include/BranchAndXSolver.h`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/include/BranchAndXSolver.h)]

The search schemes of [§16.3](16-change.md#sec-16-3) rest on two *traits* of
the core,
[`ChangeSolver`](https://smspp.gitlab.io/smspp-project/d9/d60/class_s_m_spp__di__unipi__it_1_1_change_solver.html)
and
[`RelaxationSolver`](https://smspp.gitlab.io/smspp-project/db/d72/class_s_m_spp__di__unipi__it_1_1_relaxation_solver.html).
A `ChangeSolver` can `apply()` a `Change` to the `Block` it works on, or to
its internal state, returning the UndoChange on request. A `RelaxationSolver`
is a `ChangeSolver` that solves a *relaxation* of the problem; besides its
bound, it gives the solutions of the original problem that it finds, and it
can `branch()`, i.e., produce the `Change`s that generate the children of the
current node. Their contract is the subject of [§16.7](16-change.md#sec-16-7).

[`BranchAndXSolver`](https://smspp.gitlab.io/smspp-project/d9/d56/class_s_m_spp__di__unipi__it_1_1_branch_and_x_solver.html)
is the generic driver built on them (the Relaxation-Agnostic Branch-and-X). A
node of its enumeration tree is identified by the `Change` that generates it
from its father, and it is evaluated by the `:Solver`s that a
`BlockSolverConfig` describes: one or more `:RelaxationSolver`s, which give
the bound and branch the node, and zero or more plain `:ChangeSolver`s acting
as primal heuristics.

Each level does its own work and relies on the one below. The driver treats
a `:RelaxationSolver` as a box that bounds, branches and reoptimizes, and
knows nothing of how it does so; whatever rests on the meaning of the
relaxation, such as the bound of a node kept valid, or shifted, after a
change of the data ([§16.10](16-change.md#sec-16-10)), is therefore done by
the `:RelaxationSolver`, which also chooses the variable to branch upon
([§16.11](16-change.md#sec-16-11)), and the numerical difficulties of the
relaxation are dealt with by the `:Solver` that solves it, not by the tree.

## 16.6 `Change` versus `Modification`: which to use {#sec-16-6}

For ordinary, in-process model edits (the "change a cost, re-solve" of
Chapters [8](08-modification-janus.md#ch-8) and [10](10-r3block.md#ch-10)) the
`Modification` mechanism, driven by the `chg_*()` methods of the `:Block`,
remains the natural tool, and it is the one that the rest of this manual
uses. A `Change` is to be preferred when one needs what a `Modification`
cannot provide, i.e., (i) to *serialize* an edit and apply it elsewhere or
later, (ii) to *transmit* it across a process boundary, or apply it to
several copies of a `Block`, (iii) to *undo* it cheaply by an automatically
generated inverse, or (iv) to write a search over moves that is independent
of the `:Block`, as the B&X of the following sections. Hence, the author of a
`:Block` adds a `Change` family when the `:Block` is to be solved by a search
of this kind, or when its edits are to be stored or shipped ([Appendix
C](C-writing-modification.md#app-C)); otherwise, one may use the
`AbstractChange` of the core, as long as the changes needed are among those of
its types.

## 16.7 The traits `ChangeSolver` and `RelaxationSolver` {#sec-16-7}

Neither trait derives from `Solver`, and hence a concrete class derives from
one of them *alongside* its problem-specific `:Solver` base, with a
non-virtual inheritance on both sides (the trait `RelaxationSolver` inherits
`ChangeSolver` virtually, so that a class reaching it along several paths
has a single `ChangeSolver` sub-object). Whoever holds plain `Solver`
pointers discovers the trait by a `dynamic_cast` cross-cast, which succeeds
on the objects whose class derives from both.
`BranchAndXSolver` keeps, for each inner `Solver`, the pair of its two
personalities, and it refuses (by an exception) a `BlockSolverConfig`
describing a `Solver` that is not a `:ChangeSolver`. We list below the public
methods of the two traits
([`ChangeSolver.h:144-512`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ChangeSolver.h#L144-512)).

```cpp
// ChangeSolver
virtual Change * apply( Change * chg , bool doUndo = false ) = 0;
virtual void set_global_information( GlobalInformation * gi );

// RelaxationSolver : public virtual ChangeSolver
virtual std::vector< Change * > branch() = 0;
[[nodiscard]] virtual Solver::OFValue get_true_lb( void );
[[nodiscard]] virtual Solver::OFValue get_true_ub( void );
[[nodiscard]] virtual bool has_true_var_solution( void );
[[nodiscard]] virtual int get_true_solution_source( void );  // since 0.9.0
[[nodiscard]] virtual bool new_true_var_solution( void );
virtual void get_true_var_solution( Configuration * solc = nullptr ) = 0;
virtual Solution * get_true_solution( Configuration * solc = nullptr ) = 0;
// bounding a node again after a change of the data (since SMS++ 0.9.0)
[[nodiscard]] virtual BoundCertificate * get_bound_certificate( void );
[[nodiscard]] virtual bool prepare_bound_shift( void );
[[nodiscard]] virtual Solver::OFValue shifted_bound( Solver::OFValue bound ,
                                                     BoundCertificate * cert );
```

The `apply()` of a `ChangeSolver` applies the `Change` and, with `doUndo`,
returns the (caller-owned) `Change` that brings back the `Block` and the
internal state of the `:Solver`. In the "simplest" case the implementation
just forwards to `Change::apply()` on the `Block`. Yet, a `:Solver` can rather
intercept the `Change`s it understands and apply them to its internal state
without touching the `Block`, as `GreedyRelaxationBinaryKnapsackSolver` does
(and `LagrangianDualRelaxationSolver` with `intApplyStrategy` `eMaster`),
which makes moving along a sequence of related problems "cheap". The
`GlobalInformation` given by `set_global_information()` is not owned by the
`:Solver`, and `nullptr` means that the `:Solver` must work as if the
information did not exist. The tightenings that a `:Solver` makes at its
discretion are folded into its branching `Change`s when they are local to a
node, and go into the `GlobalInformation` when they are global
([`ChangeSolver.h:161-178`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ChangeSolver.h#L161-178)).

A `RelaxationSolver` gives the value of the relaxation, a valid bound on the
optimal value of the node, through the plain `get_lb()` / `get_ub()` of its
`Solver` personality. Its true bounds `get_true_lb()` / `get_true_ub()` are the
values of solutions of the original problem that it has found ($-\infty$ and
$+\infty$ by default). Whether one is available is stated by
`has_true_var_solution()` (true by default, which suits a relaxation that
always produces a feasible rounding), and `new_true_var_solution()` (false by
default) produces another one. Where it comes from is told by
`get_true_solution_source()` (since SMS++ 0.9.0), a value of the enum
`true_solution_source`: `eNoTrueSolution` if there is none, otherwise
`eRelaxationSolution` if it is the solution of the relaxation itself,
`eRoundedSolution` if it is a rounding of it and `eHeuristicSolution` if a
heuristic run along with the relaxation has found it; by default it is
`eRelaxationSolution` whenever `has_true_var_solution()` holds, which suits a
relaxation with no rounding and no heuristic. Finally,
`get_true_var_solution()` writes it in the `Variable`s of the `Block`, under
the same locking rules as `Solver::get_var_solution()`, while
`get_true_solution()` returns it as a caller-owned `Solution`, possibly without
passing through the `Block`.

After `compute()`, the `branch()` of a `RelaxationSolver` returns the
caller-owned `Change`s each of which, applied in the current state, generates
one of the children of the current node, the most "promising" first (e.g., for
a binary variable, "$x = 1$" before "$x = 0$" if fixing to 1 changes the
relaxation the most); the order matters, since the caller may explore the
children in that order. These `Change`s must be such that the children cover
the part of the node that may contain solutions better than the incumbent (cf.
[§16.8](16-change.md#sec-16-8)). As a rule the vector is not supposed to be
empty, with one exception, which the catalog uses, for a `RelaxationSolver`
whose `compute()` has *solved* the node, i.e., has found there a solution of
the original problem within its tolerance of the bound; such a solver may
return no `Change`, and `BranchAndXSolver` then takes the node as a leaf.
`LagrangianDualRelaxationSolver` does so when its convexified solution has no
fractional variable among those branched upon and the gap is closed (since
SMS++ 0.9.0), while `SATSolver` throws when all the variables are fixed,
since such a node is solved by its `compute()` and fenced by its bound before
`branch()` is called.

### The statuses and the cutoff

The status that the `compute()` of a `:RelaxationSolver` returns determines
what `BranchAndXSolver` may do with the node, as we summarize in [Table
16.2](16-change.md#tab-16-2) (since SMS++ 0.9.0 for the branching on a partial
result and for the treatment of `kCutOff`, which in 0.8.0 fenced the node in
any case). Before the evaluation of a node each relaxation is given the
incumbent as its cutoff (`dblLwCutOff` for a maximization, `dblUpCutOff` for a
minimization), so that one that proves that the node cannot improve on the
incumbent may stop there, returning `kCutOff`.

<span id="tab-16-2"></span>**Table 16.2.** The effect of the status of a
`:RelaxationSolver` on the evaluation of a node; $D(\nu)$ is the bound of the
node ([§16.8](16-change.md#sec-16-8)).

| Status | Effect on the node |
|---|---|
| `kOK` | the bound is used, and the relaxation may branch the node |
| `kStopTime`, `kStopIter`, `kCutOff`, or any other in $(\mathtt{kOK}, \mathtt{kError})$ | the bound is used; the relaxation may branch the node only if $D(\nu)$ is finite and it has a solution of the relaxation, otherwise the result is *partial* |
| `kLowPrecision` | the bound and the true solution are used, but the relaxation never branches the node: the result is partial |
| `kInfeasible`, or any below `kError` with the bound $-\infty$ (for a maximization) and no true solution | the node is fenced as infeasible |
| `kInfeasible` with no bound ($+\infty$ for a maximization, $-\infty$ for a minimization) and no true solution (since SMS++ 0.9.0) | the evaluation has failed: it stops, and the whole solve ends with `kError` |
| any other (e.g., `kError`, `kUnbounded`) | the evaluation stops, and the whole solve ends with that status |

A partial result does not stop the solve. Indeed, the node is fenced if its
bound allows it; otherwise, if no relaxation of the node can branch it, the
node is *set aside* with its bound, which enters the bound of the solve as
that of an open node, and an unresolved `kCutOff` is recorded as
`kLowPrecision`. A failed certificate, instead, ends the solve with `kError`,
as is the case of a bound that is NaN, of a true solution whose value is not
finite, of a bound that the value of the true solution exceeds (for a
maximization) by more than the tolerance, and of an improving true solution
that `get_true_solution()` does not give.

### GlobalInformation

A
[`GlobalInformation`](https://smspp.gitlab.io/smspp-project/db/d3b/class_s_m_spp__di__unipi__it_1_1_global_information.html)
([`GlobalInformation.h:421-512`](https://gitlab.com/smspp/smspp/-/blob/develop/include/GlobalInformation.h#L421-512))
is a registry, keyed by name, of objects `Collection< T >` of arbitrary
(heterogeneous) type `T`. Whoever first needs a piece of global information
declares it with `add_to_Universe< T >( name )` (which throws if the name is
taken, by a `Collection` of any type), and from then on any holder of the
`GlobalInformation` obtains the same `Collection` by `get_from_Universe< T >(
name )`, or `nullptr` if there is none of that name and type. This returns a
`std::shared_ptr`, which keeps the `Collection` valid even if
`remove_from_Universe()` drops it concurrently. A `Collection< T >` is a map
from string keys to values of type `T`, guarded by a shared mutex (many
readers or one writer), with `read()` / `write()` and the functor forms
`read_with()` / `write_with()`. In the specialization `Collection<
std::atomic< T > >`, instead, the values are read and written lock-free
through a reference cached once, which suits the "hot" scalars read at each
step by everybody (typically, the incumbent). There is no `erase()`, and
therefore a cached reference is never invalidated.

Two design rules make the sharing sound. First, the data are *append-only and
monotone*, in that entries are added and improved but never removed (the
incumbent only gets better within a `compute()`, a pool of cuts only grows),
and hence a reader working on a stale value draws valid, if (possibly) less
effective, conclusions. Second, the values are held by the `Collection` or through
shared-ownership handles; thus, an object consumed by several `:Solver`s at
once (e.g., the `Change` of a cut) stays valid for each of them. The reserved
names are `AtomicScalars` and `AtomicFlags`, the first of which is a
`Collection< std::atomic< double > >` whose key `Incumbent` holds the value of
the best solution found by anybody (not finite while there is none).
`AtomicFlags`, in turn, is a
`Collection< std::atomic< bool > >` whose key `LocalFixingAllowed` states
whether a tightening that depends on the incumbent or on the data (e.g., a
reduced-cost fixing folded into a branching `Change`) is currently sound; it
is true when absent.

`BranchAndXSolver` owns one `GlobalInformation`, and it declares there the two
reserved `Collection`s when it is given a `Block`. It writes the incumbent in
it whenever this improves, and lends it to each `:RelaxationSolver` it
creates. It also fixes the name `GlobalCuts` and the key `Cuts` of a pool of
globally valid cuts (a
`Collection< std::vector< std::shared_ptr< Change > > >`), which it neither
creates nor reads, as a channel between relaxations. No `:RelaxationSolver` of
the catalog uses it at present, while
`LagrangianDualRelaxationSolver` adds a `Collection` of its own for the
columns that its fixings purge ([§16.12](16-change.md#sec-16-12)).

## 16.8 Branch-and-X: formulation and correctness {#sec-16-8}

We now state the B&X as the code does (cf. the class comment,
[`BranchAndXSolver.h:104-316`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/include/BranchAndXSolver.h#L104-316)).
Its `Block` encodes the problem $$ z^* = \max \{ f(x) : x
\in X \} $$ (a minimization being the mirror image, which the sense of the
`Objective` selects). It is solved by recursively partitioning $X$ and
bounding each part through a relaxation $\hat{X} \supseteq X$ over which
maximizing $f$ is "easy". We denote by $\bar{z}$ the value of the best
feasible solution found so far (the *incumbent*), $-\infty$ while there is
none. For a node $\nu$ of the enumeration tree, $X_\nu \subseteq X$ is the
subproblem it represents and $D(\nu) \geq \max \{ f(x) : x \in X_\nu \}$ its
bound.

*The enumeration tree.* A node $\nu$ is identified by the `Change` $c_\nu$
that generates it from its father $p(\nu)$. It owns $c_\nu$, the undo
$c_\nu^{-1}$ that goes back to the father, the `Change`s that generate its
children and its bound; hence
$$
X_\nu = ( c_\nu \circ c_{p(\nu)} \circ \cdots \circ c_{r'} ) X ,
$$
where $r'$ is the child of the root $r$ on the path to $\nu$. A `GroupChange`
$g = \langle c_1, \ldots, c_k \rangle$ is applied as the single `Change`
$c_k \circ \cdots \circ c_1$, and its undo is
$g^{-1} = c_1^{-1} \circ \cdots \circ c_k^{-1}$ ([Lemma
16.1](16-change.md#lem-16-1)). Thus, a branching decision that touches several
things at once is a `Change` like any other.

*Bounding and pruning.* With the tolerances $\varepsilon_a$ = `dblAbsAcc` and
$\varepsilon_r$ = `dblRelAcc` of `BranchAndXSolver`, let
$$
\varepsilon(\bar{z}) = \max \{ \varepsilon_a , \varepsilon_r
                               \max \{ | \bar{z} | , 1 \} \} ,
$$
where the default $\varepsilon_a = +\infty$ is taken as "not active", i.e., as
$\varepsilon_a = 0$ (plugged in literally, it would prune each node as soon as
there is an incumbent). A node $\nu$ is pruned when its bound cannot improve
on the incumbent within the tolerance, i.e., when
$$
\mathrm{PRUNE}( D(\nu) , \bar{z} ) \;\equiv\; \bar{z} > -\infty
\;\;\mbox{and}\;\; D(\nu) \leq \bar{z} + \varepsilon( \bar{z} ) ,
$$
and also when its relaxation is empty; in both cases we say that the node is
*fenced*. Note that a node is never pruned by its bound while there is no
incumbent.

*The `:Solver`s of a node.* A node is evaluated by the inner `:Solver`s that
the `BlockSolverConfig` of `strNameOfBlockSolverConfigurationFile` describes.
These are a set $\mathcal{R}$ of one or more `:RelaxationSolver`s, each giving
a bound $D_R(\nu)$ and possibly a true solution of value $\underline{z}_R$,
and a set $\mathcal{H}$ of zero or more plain `:ChangeSolver`s, the primal
heuristics, each giving only a feasible solution $x_H$ and never a bound; the
`BlockSolverConfig` must describe at least one `:RelaxationSolver`.
`BranchAndXSolver` creates and owns the inner `:Solver`s, and attaches them to
its `Block` without registering them. It forwards to each of them the
`Modification`s it receives that are of its concern, as the `Block` would do,
and accordingly its `concerned_by()` is the union of theirs, but for
`eVariableOp` ([§8.7](08-modification-janus.md#sec-8-7)), which it declares only
if each of them that reads `eModVarSet` declares it. It passes on to them,
also to those of the copies of the `Block` of a parallel exploration, the
sets of `set_excluded_blocks()` and `set_excluded_objectives()`
([§6.8](06-solver.md#sec-6-8)), as it reads nothing of the `Block` itself
and branches as they say (since SMS++ 0.9.0). In a copy, each excluded
`Block` is the one in the same position of the tree, found by descending the
sub-`Block`s of the `Block` rather than by climbing the fathers, since a
sub-`Block` that a `:Solver` holds for a time under a `Block` of its own (as
`LagrangianDualSolver` does with its components) has that `Block` as father.
A set other than the one `BranchAndXSolver` has, given after a solve, counts
as a change of everything: the next `compute()` solves from scratch.
The *relevant* `Variable`s of `compute( changedvars )` are the `ColVariable`s
that the `Constraint`s and the `Objective`s of the `Block` have but that are
not of the `Block` (nor of an excluded sub-`Block`), which the relaxations
take as constants at their values (since SMS++ 0.9.0). `BranchAndXSolver`
finds them by a pass over the `Constraint`s and the `Objective`s at the first
`compute()`, and keeps the list up to date by the `Modification`s that may
add some (`Variable`s added to a `Function`, an added `FRowConstraint`, a new
`Function` of an `FRowConstraint` or of an `FRealObjective`, whose
`Modification` says only that the coefficients have changed), each read in a
time linear in what it adds, in `compute()` under the lock of the `:Solver`
and a read lock of the `Block`; the pass is made again only after a removal,
a change of everything, or the end of an `inhibit_Modification()`, which may
have lost some `Modification`s. With `changedvars` true, the next `compute()`
solves from scratch if one of them has another value than at the last one,
dropping the answer of the last solve, the frontier of a solve stopped by a
budget and the tree kept for reoptimization, while with no such
`ColVariable`, the common case, `changedvars` changes nothing; the inner
`:Solver`s always have `changedvars` true, since the solutions of the nodes
are written in the `Block` between their `compute()` calls. For the bound of
the node one takes the tightest of those of the relaxations,
$$
D(\nu) = \min \{ D(p(\nu)) , \min \{ D_R(\nu) : R \in \mathcal{R} \} \} ,
$$
since the bound of the father is valid for the child as well. The
incumbent, in turn, is updated with the best solution found by any `:Solver`
of the node,
$$
\bar{z} \leftarrow \max \{ \bar{z} \,,\,
                     \max \{ \underline{z}_R : R \in \mathcal{R} \} \,,\,
                     \max \{ f( x_H ) : H \in \mathcal{H} \} \} .
$$
A heuristic therefore changes neither the partition nor the bounds, only
$\bar{z}$; yet, a "good" incumbent found early is often decisive for the
pruning. Among the relaxations that may branch the node (cf. [Table
16.2](16-change.md#tab-16-2)), taken in the order of the `BlockSolverConfig`,
the one that branches it (the *brancher*) is the last whose bound has strictly
improved $D(\nu)$, or the first if none has.

*The covering of the children.* Let $c_1, \ldots, c_k$ be the `Change`s that
the brancher returns at $\nu$ when the incumbent is $\bar{z}$. We require of
the `RelaxationSolver` that
$$
\{ x \in X_\nu : f(x) > \bar{z} \} \subseteq \bigcup_{i=1}^k X_{\nu c_i} ,
$$
which holds in particular when the children partition the node,
$X_\nu = \bigcup_i X_{\nu c_i}$. This somewhat weaker form allows a branching
to fold in the local fixings that depend on the incumbent, as the reduced-cost
pegging of `GreedyRelaxationBinaryKnapsackSolver` does ([Proposition
16.4](16-change.md#prop-16-4)). We call *leaves* of the tree the nodes that
have been generated but never branched, i.e., those that are open, fenced or
set aside ([§16.7](16-change.md#sec-16-7)), and those whose brancher has
returned no `Change`.

<span id="prop-16-1"></span>**Proposition 16.1** (The leaves cover the
improving solutions). *Assume that (i) each bound is valid, i.e.,
$D_R(\nu) \geq f(x)$ for all $x \in X_\nu$, and a relaxation or a heuristic
returns `kInfeasible` only if $X_\nu = \emptyset$, (ii) each branching
satisfies the covering condition above, and (iii) the `:Solver`s moved to a
node $\nu$ ([§16.9](16-change.md#sec-16-9)) solve the problem $X_\nu$. Then,
at any time of a `compute()`, each $x \in X$ with $f(x) > \bar{z}$, for the
current incumbent $\bar{z}$, belongs to $X_\nu$ for some leaf $\nu$.*

*Proof.* By induction on the steps of the exploration. At the start the root
is the only leaf, and $X_r = X$. An improvement of the incumbent can only
shrink the set of the points $x$ with $f(x) > \bar{z}$, and fencing a node or
setting it aside does not change the set of the leaves. Branching a leaf
$\nu$, when the incumbent is $\bar{z}_t$, replaces it with its children
(including those fenced at their creation, which are leaves too). By (ii),
each point of $X_\nu$ better than $\bar{z}_t$, and hence each point better
than any later incumbent $\bar{z} \geq \bar{z}_t$, belongs to the region of a
child, and (iii) ensures that the regions of the children are those that the
`:Solver`s evaluate. $\square$

As we have seen in [§16.1](16-change.md#sec-16-1), hypothesis (iii) holds when
the `Change`s of the tree satisfy the hypotheses of [Lemma
16.1](16-change.md#lem-16-1), since a move between two nodes applies undos and
`Change`s along the path joining them ([Algorithm
16.3](16-change.md#alg-16-3)). From this we obtain the correctness of the B&X,
under one further hypothesis on the nodes whose brancher returns no `Change`.

<span id="prop-16-2"></span>**Proposition 16.2** (Correctness of the B&X).
*Under the hypotheses of [Proposition 16.1](16-change.md#prop-16-1), assume
that $\varepsilon_r \leq 1$ and that (iv) a brancher returns no `Change` at
$\nu$ only if it has found there a true solution of value at least
$D(\nu) - \varepsilon_R$, for some $\varepsilon_R \geq 0$; let
$\hat{\varepsilon} = \max \{ \varepsilon(\bar{z}) , \varepsilon_R \}$. If
`compute()` returns `kOK`, then $z^* \leq \bar{z} + \hat{\varepsilon}$, with
$\bar{z}$ the value of the solution it gives; if it returns `kInfeasible`,
then $X = \emptyset$. If it stops with any other status in
$[\mathtt{kOK}, \mathtt{kError})$ or with `kLowPrecision`, then
$z^* \leq \max \{ \bar{z} + \hat{\varepsilon} , \bar{D} \}$, where $\bar{D}$
is the largest bound of the nodes open or set aside in a serial exploration,
and the bound of the root in a parallel one.*

*Proof.* Let $x \in X$ with $f(x) > \bar{z}$ (if there is none,
$z^* \leq \bar{z}$). By [Proposition 16.1](16-change.md#prop-16-1),
$x \in X_\nu$ for a leaf $\nu$, and $f(x) \leq D(\nu)$ by (i). The leaf cannot
be fenced as infeasible, by (i). If it was fenced by its bound when the
incumbent was $\bar{z}_t \leq \bar{z}$, then
$f(x) \leq \bar{z}_t + \varepsilon(\bar{z}_t)$, which is at most
$\bar{z} + \varepsilon(\bar{z})$, since $z \mapsto z + \varepsilon(z)$ is
nondecreasing for $\varepsilon_r \leq 1$. If its brancher returned no
`Change`, the true solution found there has made the incumbent at least
$D(\nu) - \varepsilon_R$, and hence $f(x) \leq \bar{z} + \varepsilon_R$.
Otherwise the leaf is open or set aside at the end, which gives the last claim
(in a parallel exploration, $D(\nu)$ is at most the bound of the root, since a
node inherits the bound of its father). With `kOK`, each such node satisfies
$\mathrm{PRUNE}( D(\nu) , \bar{z} )$ (lines 26-28 of [Algorithm
16.2](16-change.md#alg-16-2)), and therefore
$f(x) \leq \bar{z} + \varepsilon(\bar{z})$. Finally, `kInfeasible` is returned
in place of `kOK` when there is no incumbent. Then no node has been fenced by
its bound, none has had an empty branching, by (iv), and none is left open or
set aside, since $\mathrm{PRUNE}$ is false without an incumbent; hence, all
the leaves are infeasible, and $X = \emptyset$ by [Proposition
16.1](16-change.md#prop-16-1). $\square$

The tolerance $\varepsilon_R$ is the one to which the relaxations close a
node; for `LagrangianDualRelaxationSolver` it is the `dblRelAcc` of the
solver, which need not be that of `BranchAndXSolver`. We remark that the
covering condition in the weaker form holds only for the incumbent in force
when the branching is made. This is fine within a `compute()`, where the
incumbent only improves, but not for a tree retained across calls, and for
this reason `BranchAndXSolver` clears the flag `LocalFixingAllowed`
([§16.7](16-change.md#sec-16-7)) whenever it retains the tree
([§16.10](16-change.md#sec-16-10)).

We now turn to the bounds that `BranchAndXSolver` reports, which follow the
same lines. For a maximization, `get_lb()` is the incumbent, while
`get_ub()` is the largest among the incumbent and the bounds of the nodes left
open, set aside or fenced, among which the leaves with an empty branching
(whose bound is within $\varepsilon_R$ of the incumbent by (iv)); this reduces
to the incumbent after a proof of infeasibility. The best solution is written
in the `Block` by `get_var_solution()`, and `has_var_solution()` states whether
the last `compute()` has found one. A `compute()` with no change since
a previous one that ended with `kOK`, `kInfeasible` or `kUnbounded` returns
that result again, without exploring.

With `intMaxSol` $k > 1$ (since SMS++ 0.9.0), `BranchAndXSolver` keeps,
besides the incumbent, up to $k - 1$ other feasible solutions in a pool,
sorted from the best value to the worst, and gives them back by the
protocol of `Solver` ([§6.1](06-solver.md#sec-6-1)): the first
`get_var_solution()` after `compute()` writes the incumbent, and each
`new_var_solution()` that returns `true` moves to the next solution of the
pool, whose value `get_var_value()` gives, as does the bound on the side of
the solutions (`get_lb()` for a maximization), while the other bound stays
the global one. A solution enters the pool only if it is within
`dblRAccSol` $\varepsilon^s_r$ and `dblAAccSol` $\varepsilon^s_a$ of the
incumbent, i.e., for a maximization, if its value $v$ satisfies
$\bar{z} - v \leq \varepsilon^s_a$ and $\bar{z} - v \leq \varepsilon^s_r
\max \{ |v| , |\bar{z}| , 1 \}$; at the end of `compute()` the same test is
made with the global bound in place of $\bar{z}$, which is the stricter of
the two, and the solutions worse than the cutoff, as well as those equal
to the incumbent or to another solution of the pool, are dropped. Since
the base `Solution` has no comparison of its own, two solutions of the
same value (up to a relative $10^{-12}$) are told apart by writing them in
turn in the `Block` and comparing the values of its `ColVariable`s, which
are then written back as they were; this costs two writes per tie and
nothing otherwise. Each solution of the pool, as the incumbent, is the
`Solution` that the `Block` gives when it is asked for one with no
`Configuration`, since `BranchAndXSolver` asks every inner `:Solver` for
its solutions that way (`get_true_solution()` with no argument), and hence
what it keeps is chosen by `f_solution_Configuration` in the `BlockConfig`
of the `Block` ([§11.3](11-configuration.md#sec-11-3)) (since SMS++
0.9.0): a `Solution` that keeps only some of the `Variable`s, say, makes
the pool take less memory, of which $k$ times that of one `Solution` is a
bound in any case. The copies of the `Block` of a parallel exploration are
given its `BlockConfig`, while the `AbstractBlock` that mirrors a `Block`
giving no copy of itself is not, and the solutions that its workers find
are then `ColVariableSolution`s. With the default $k = 1$ there is no pool
at all, and the search runs as it does without it. A
`compute()` with no change since a solve that has ended reads again from
the incumbent, as `CPXMILPSolver` does
([Table 6.3](06-solver.md#tab-6-3)), and does not look for further
solutions (say, by reopening the nodes fenced within $\varepsilon^s_r$ of
the incumbent).

## 16.9 The exploration of the tree {#sec-16-9}

We describe the exploration as a single loop over a set $\mathcal{O}$ of open
nodes, whose discipline is the strategy ([§16.10](16-change.md#sec-16-10)). It
is driven by the evaluation of a node and by the move of the `:Solver`s
between two nodes, and we give the three procedures in this order. They are
written for a maximization; "within the time left" means that, for that call,
the `dblMaxTime` of an inner `Solver` is the smaller between the value set for
it and the time left to the solve (since SMS++ 0.9.0). The evaluation of a
node *runs out of time* when no time is left to run an inner `Solver`, or
when one given the time left, smaller than its own `dblMaxTime`, returns
`kLowPrecision` after at least half of it has elapsed (a `:Solver` may keep
up to half of its time for a last step, and hence return before the
deadline); in the latter case the evaluation reports `kStopTime` in place
of `kLowPrecision` (since SMS++ 0.9.0).

<span id="alg-16-1"></span>**Algorithm 16.1** (EVALUATE, the evaluation of a
node).

```text
 1  procedure EVALUATE(ν)                       ▷ the solvers are at ν
 2     D(ν) ← D(p(ν)), or +∞ at the root;  B ← nil;  s̄ ← kOK
       give each R ∈ 𝓡 the cutoff z̄
 3     for each R ∈ 𝓡, in the order of the BlockSolverConfig do
 4        s ← R.compute(), within the time left
 5        if no time was left to run R then return kStopTime
 6        if s = kInfeasible then
             if R gives the bound +∞ and no true solution then return kError
             fence ν as infeasible;  return kOK
 7        if s ∉ [kOK, kError) ∪ {kLowPrecision} then return s
 8        d ← the bound of R;  if d is NaN then return kError
 9        if R has a true solution x̂, of value ẑ, then
10           if ẑ is not finite or d < ẑ − ε(ẑ) then return kError
11           if ẑ > z̄ then z̄ ← ẑ;  x̄ ← x̂
12        better ← ( d < D(ν) );  if better then D(ν) ← d
13        ready ← s ∈ [kOK, kError) and ( s = kOK or
                    ( D(ν) < +∞ and R has a solution of the relaxation ) )
14        if ready and ( better or B = nil ) then B ← R
15        if PRUNE(D(ν), z̄) then fence ν by its bound;  return kOK
16        if not ready and s̄ = kOK then s̄ ← s (kLowPrecision if s = kCutOff)
17     if B = nil then return s̄                ▷ a partial result
18     for each H ∈ 𝓗 do
19        s ← H.compute(), within the time left
20        if s = kInfeasible then fence ν as infeasible;  return kOK
21        if s ≠ kOK then return s
22        if H has a feasible x with f(x) > z̄ then z̄ ← f(x);  x̄ ← x
23     return kOK                               ▷ B is the brancher of ν
```

In the code, the procedure corresponds to `computeRelaxations()` and
`computeHeuristic()` in
[`BranchAndXSolver.cpp:665-925`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/src/BranchAndXSolver.cpp#L665-925).
We now comment on the lines that are (perhaps) not obvious. Line 2 gives every
relaxation the incumbent at the start of the evaluation as its cutoff
([§16.7](16-change.md#sec-16-7)), and hence an incumbent improved by a
relaxation at line 11 is not passed to the later ones. Lines 6-7 are the last
two rows of [Table 16.2](16-change.md#tab-16-2), where a status below `kError`
with which $R$ gives the bound $-\infty$ and no true solution is taken as
`kInfeasible`, since such a bound proves the node empty. A `kInfeasible`
with the bound $+\infty$ (i.e., no bound at all) and no true solution,
instead, proves nothing (say, the status of a relaxation whose inner
`:Solver` has failed at its first iteration), and the evaluation has then
failed (since SMS++ 0.9.0; before, the node was fenced as infeasible, or by
its bound when there was an incumbent). Lines 8-10 check the
certificates, after which a true solution improving on the incumbent replaces
it (line 11). With `intMaxSol` > 1 ([§16.8](16-change.md#sec-16-8)), the
incumbent so replaced goes to the pool instead of being deleted, a true
solution that does not improve the incumbent is read (and goes to the pool)
only if the pool would keep its value, and the further true solutions of
$R$, which `new_true_var_solution()` moves to, are taken in the same way,
as are those of a heuristic through its `new_var_solution()` at line 22;
with the default `intMaxSol` 1 none of this is done (since SMS++ 0.9.0).
Line 12 keeps the bound inherited from the father unless the
relaxation improves it, and lines 13-14 choose the brancher as
[§16.8](16-change.md#sec-16-8) prescribes. Line 15 is tested after each
relaxation, and hence the later ones are not run on a node already fenced,
while line 16 records the first partial status, which line 17 returns if no
relaxation can branch the node, the caller then setting it aside. Heuristics
run only on a node that is neither fenced nor set aside; one that proves the
node empty fences it (line 20), while one that returns another status but
`kOK` ends the evaluation with that status, as a relaxation does (line 21).
With `intThreadForDifferentSolvers` > 1 and several relaxations (or
heuristics), their `compute()` run concurrently, and their results are then
reduced in the order of lines 6-16; this gives the outcome of the serial loop,
except that a node found empty by one relaxation is fenced without using the
true solutions of the others. An eager root is always evaluated serially.

<span id="alg-16-2"></span>**Algorithm 16.2** (EXPLORE, the serial
exploration).

```text
 1  procedure EXPLORE
 2     z̄ ← the cutoff (−∞ if none);  𝓤 ← ∅      ▷ 𝓤: the nodes set aside
 3     r ← the root;  D(r) ← +∞;  𝓞 ← {r}
 4     if the protocol is eager then
 5        s ← EVALUATE(r);  if s ≠ kOK then return s
 6        if r is not fenced then β(r) ← B.branch()
 7     while 𝓞 ≠ ∅ and no budget is exhausted do
 8        ν ← the node of 𝓞 that the strategy selects;  remove it from 𝓞
 9        MOVE(the solvers, to ν)
10        if ν has not been evaluated then
11           if PRUNE(D(ν), z̄) then fence ν;  continue
12           s ← EVALUATE(ν)
13           if s is partial then 𝓤 ← 𝓤 ∪ {ν};  fence ν;  continue
14           if s ≠ kOK then return s
15           if ν is not fenced then β(ν) ← B.branch()
16        if ν is fenced or PRUNE(D(ν), z̄) then fence ν;  continue
17        for each c ∈ β(ν), in their order do
18           μ ← the child of ν by c, with D(μ) ← D(ν) and the estimate of c
19           if the protocol is lazy then keep μ;  continue
20           MOVE(the solvers, to μ);  s ← EVALUATE(μ)
21           if s is partial then 𝓤 ← 𝓤 ∪ {μ};  fence μ
22           else if s ≠ kOK then return s
23           else if μ is not fenced and not PRUNE(D(μ), z̄) then
                β(μ) ← B.branch();  keep μ
24           MOVE(the solvers, to ν)
25        put the kept children in 𝓞, in reverse order if 𝓞 is a stack
26     if some ν ∈ 𝓞 has not PRUNE(D(ν), z̄) then
27        return kStopIter if the node budget is exhausted, else kStopTime
28     if some ν ∈ 𝓤 has not PRUNE(D(ν), z̄) then
          return kStopTime if out of time or if some ν ∈ 𝓤 ran out of time,
          else the status of the first in 𝓤
29     return kOK
```

[Algorithm 16.2](16-change.md#alg-16-2) is implemented by `treeSolve()` and
`explore()` in [`BranchAndXSolver.cpp:2918-3594`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/src/BranchAndXSolver.cpp#L2918-3594),
and `compute()` turns a `kOK` with no incumbent into `kInfeasible`. If a
cutoff of `BranchAndXSolver` is set (`dblLwCutOff` for a maximization,
`dblUpCutOff` for a minimization; since SMS++ 0.9.0), the exploration starts
from it as if it were the incumbent (line 2), and a `kOK` with no solution
better than it becomes `kCutOff`, with the cutoff as the bound (the proof
of [Proposition 16.2](16-change.md#prop-16-2), with $\bar{z}$ the cutoff,
gives $z^* \leq \bar{z} + \varepsilon(\bar{z})$ in this case). When a
node is evaluated is decided by the *bounding protocol*
(`intBoundingProtocol`). With the eager one (the default) a node is evaluated
as soon as it is created, inside the branching of its father (lines 20-23). It
then enters $\mathcal{O}$ only if its bound can improve on the incumbent, and
the open set holds the true bound of each node, by which a best-first
discipline orders them. The `Change`s of a kept child are obtained from its
brancher at once, while the `:Solver`s are still at the child whose
relaxation they come from. With the lazy protocol a node enters $\mathcal{O}$
unevaluated, carrying the bound of its father (line 19), and it is evaluated
when it is extracted (line 12). However, the incumbent found in the meantime
may fence it without any evaluation (line 11), which may save the evaluation
of quite a few nodes. The root is extracted and evaluated as any other node.
Either way a node is evaluated at most once, and the protocol only decides
when the inner `:Solver`s are run on it, although this may change which nodes
are fenced before being evaluated.

At line 25, ties apart, the first of β(ν) comes out first among the kept
children, unless the discipline orders them by bound or by estimate
([§16.10](16-change.md#sec-16-10)). Line 7 ends the loop when $\mathcal{O}$ is
empty, or when one of the two budgets is over. Here, the time budget
`dblMaxTime` covers the whole solve, while the node budget `intMaxNodes`
counts the extractions from $\mathcal{O}$, and the loop stops when
`intMaxNodes` $- 1$ of them have been made. In the parallel exploration
([Algorithm 16.5](16-change.md#alg-16-5)) it counts instead the extractions of
the ramp-up and the nodes that the workers evaluate depth-first. A node with
no kept child is a leaf, from which the `:Solver`s go back to its father, and,
unless the tree is retained, the ancestors left without children are deleted
on the way.
A node set aside is fenced for the exploration (lines 13 and 21), and it only
counts at the end, in the status (line 28) and in the bound of the solve. At
line 28, the status is `kStopTime` if the evaluation of some node set aside
has run out of time, since more time could then resolve it, also when the
search ends before the deadline (since SMS++ 0.9.0; before, the same kind of
run ended with `kStopTime` or with `kLowPrecision` depending on whether the
last nodes were set aside after the deadline or a few seconds before it),
and that of the first node set aside otherwise, with no priority among the
other partial statuses.

<span id="alg-16-3"></span>**Algorithm 16.3** (MOVE, the move of the
`:Solver`s between two nodes).

```text
 1  procedure MOVE(s, t)                         ▷ the solvers are at s
 2     P ← ∅                                     ▷ the nodes to descend
 3     while depth(s) ≠ depth(t) do
 4        if depth(s) > depth(t) then apply c_s⁻¹ to each solver;  s ← p(s)
 5        else P ← P ∪ {t};  t ← p(t)
 6     while s ≠ t do
 7        apply c_s⁻¹ to each solver;  s ← p(s)
 8        P ← P ∪ {t};  t ← p(t)
 9     for each u ∈ P, from the shallowest to the deepest do
10        if c_u⁻¹ is not known then
11           c_u⁻¹ ← the undo returned by the first solver, with doUndo
12           apply c_u to the other solvers
13        else apply c_u to each solver
```

In the code, MOVE is `ExploringNode::moveBetweenNodes()`
([`BranchAndXSolver.h:3171-3230`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/include/BranchAndXSolver.h#L3171-3230)).
It climbs from the deeper of the two nodes to the depth of the other, then
from both until they meet at their lowest common ancestor, applying the undos
on the side of $s$; finally, it descends to $t$ applying the `Change`s. Only
the first `:ChangeSolver` produces the undo of a node, which is then applied
to all of them. This presumes that a `Change` has the same effect on each of
the inner `:Solver`s, which holds when, as is the case in `BranchAndXSolver`,
they are all at the same node. A node entered for the first time gets its undo
at line 11, and this is how a node created by the lazy protocol, into which
the `:Solver`s have never descended, obtains it. A `:ChangeSolver` that
applies the `Change`s to its internal state never locks nor reads the `Block`
in a move, and the efficiency of the enumeration (possibly) comes from this.

### The CSV log

When a log stream is set ([§6.8](06-solver.md#sec-6-8)), the serial
exploration writes one line per evaluated node, in CSV form, as soon as its
fate is decided, under the header (a single line, here split in two)

```text
iter,node,father,level,incumbent,dualBound,elapsedTime,evaluationTime,
boundPruned,infeasible,moves,moveChanges,moveTime
```

In order, we find the number of the extraction during which the node was
evaluated (0 for an eager root), the progressive names of the node and of its
father ($-1$ for the root), its depth, the incumbent and the bound of the node.
They are followed by the time since the start of the solve, that of the
evaluation of this node, whether it was fenced or set aside, and whether it was
found infeasible. The last three columns (since SMS++ 0.9.0) give the moves of
the `:ChangeSolver`s ([Algorithm 16.3](16-change.md#alg-16-3)) made since the
previous line, the arcs of their paths (i.e., the `Change`s applied to each
`:ChangeSolver`) and their time, which tell the time of the moves from that of
the evaluations; the clock is read only when the log is set. The nodes fenced
by the lazy protocol without evaluation have no line, nor do the leaves of a
retained frontier re-evaluated by [Algorithm 16.4](16-change.md#alg-16-4).
Whatever the exploration, the log of each `compute()` ends with the line
`[BranchAndXSolver] nodes_evaluated=` followed by the value of
`get_evaluated_nodes()`, i.e., the number of the evaluations started by the
last `compute()`, and, with `intReoptimize` > 0 (since SMS++ 0.9.0), by the
counts of `get_frontier_counts()`, i.e., the nodes of the frontier looked at,
those evaluated, those bounded again and fenced by the shifted bound, and those
fenced unevaluated by the lazy protocol. The true solutions that the
`:RelaxationSolver`s have given in the last `compute()` are counted by
`get_incumbent_sources()` (since SMS++ 0.9.0) by their source
(`get_true_solution_source()`, [§16.7](16-change.md#sec-16-7)), both those
found and those of them that have bettered the incumbent (that of the worker,
in the schemes); in a parallel exploration the counts depend on the order in
which the workers meet the solutions. With `intLogVerb` $\geq 1$ (since SMS++
0.9.0) a few lines follow it with the work of the exploration: one for the
serial exploration, or else one for the serial ramp-up of the parallel
depth-first one, one for each worker and one with their totals. Each of them
gives the nodes evaluated, the iterations of their `:RelaxationSolver`s, the
time of the evaluations (that of the first one also apart), the nodes evaluated
after one that is neither their father nor a brother, and the moves with their
`Change`s and their time. The line of a worker also gives the time taken to
create its copy of the `Block` and its `Solver`s; hence, what a node costs to a
worker can be compared with what it costs to the serial exploration. The log
stream is also given (since SMS++ 0.9.0) to the `Solver`s that the
`BranchAndXSolver` creates on its `Block` out of the `BlockSolverConfig`, so
that what a relaxation writes, e.g., the `PPHSTAT` lines of the
`LagrangianDualRelaxationSolver` with the time of each part of a node, comes
out with the line of the node; the `Solver`s of the copies of the `Block` of a
parallel exploration are not given it.

## 16.10 Strategies, reoptimization and parallelism {#sec-16-10}

*Strategies.* By strategy (`intSolveMethod`) we only mean the rule that
selects the next node in $\mathcal{O}$ at line 8 of [Algorithm
16.2](16-change.md#alg-16-2), and the open list implements it. This is a stack
for depth-first (`DFS`), a queue for breadth-first (`BFS`) and a priority
queue on the bounds for best-first (`BestFS`, the default). `BestFSDive` adds
dives to best-first, the search following the first child of the node just
branched down to a leaf and leaving its siblings to the priority queue. With
a finite `dblPlungeQuot` $\gamma \geq 0$ ($+\infty$ by default, since SMS++
0.9.0) the dive stops earlier, as the plunging of SCIP ([Achterberg
2007](Z-bibliography.md#ref-achterberg2007)): for a maximization with
incumbent value $\bar{z}$, it goes on to the child it would follow, of bound
$D$, only if $D \geq D^{\max} - \gamma ( D^{\max} - \bar{z} )$, with
$D^{\max}$ the best bound of the open nodes, the children included, and
otherwise the children go to the priority queue and the next node is the one
of best bound. While there is no incumbent the dive always goes on. The same
$\gamma$ is the gap of the plunging of the schemes.
Finally, best-estimate (`BestEstimate`) uses a priority queue on the
estimates. Each node has as estimate the one that the brancher of its father
gives of it, if it derives from `BranchEstimator` (cf.
[§16.11](16-change.md#sec-16-11)), and the bound of the node otherwise (that
of its father while it is unevaluated); it
is never taken better than the bound of the node. Note that the nodes are
still pruned by their bounds, and hence the estimates only change the order of
the exploration. Best-first explores the fewest nodes for a given relaxation,
since no node with $D(\nu) \leq z^*$ is ever branched, but it stores the whole
of $\mathcal{O}$. Depth-first only stores the current path and its siblings,
and hence it is usually the safer choice on "deep" trees.

*Reoptimization.* With `intReoptimize` > 0 (0 by default) a serial exploration
keeps the tree and its *frontier*, i.e., the leaves that are fenced, set aside
or left open, alive across `compute()` calls. A new `compute()` then
re-evaluates the frontier instead of deriving the tree again, provided that
the changes since the last solve leave the tree valid. Each `Modification`
received in the meantime is examined separately (those in a
`GroupModification` included). One that `keeps_tree()` rejects, or a physical
one that does not declare a change of the `Variable`s, of the `Constraint`s or
of the `Objective`, makes the next `compute()` solve from scratch. Only the
`Modification`s received between two `compute()` calls count (since SMS++
0.9.0): those that come while `compute()` runs are issued by the inner
`:Solver`s themselves, say by the fixings with which
`LagrangianDualRelaxationSolver` branches in the sub-`Block`s and which are
undone before `compute()` returns, and they are passed to the other inner
`:Solver`s but not kept, also for the tree of the schemes. The test
`keeps_tree()`
([`BranchAndXSolver.cpp:5119-5144`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/src/BranchAndXSolver.cpp#L5119-5144))
rejects three kinds of change. The first is a change of the data of the
`Variable`s, which a move along the tree might undo, since the undos restore
the data they recorded. Then comes a change of integrality that may enlarge
the feasible region, since a variable that becomes continuous may have been
branched upon as an integer one (and $x \leq 0$, $x \geq 1$ do not cover
$(0, 1)$). Finally, it rejects the removal of `Variable`s or of `Constraint`s,
which may be those that the `Change`s act upon. Any other change is a
relaxation or a restriction of the problem, of which the re-evaluation of the
frontier takes care, an added `Variable` being free in each node and an added
`Constraint` holding in each node. When the changes can only worsen the bounds
of the nodes (a restriction, or an `Objective` that can only get worse), the
frontier is not re-evaluated at once: its nodes enter the open set with their
old bounds, and a node is evaluated only if, when extracted, it can still
improve the incumbent. When the whole frontier has to be re-evaluated,
instead, and it has more nodes than the last solve from scratch has
evaluated, the tree is discarded and the solve starts from scratch (since
SMS++ 0.9.0).

The incumbent and the pool of solutions ([§16.8](16-change.md#sec-16-8)),
instead, are not part of the tree, and `compute()` carries them across the
changes in the same way whatever the exploration, i.e., the serial one, the
parallel depth-first one and the schemes, whether they keep their tree or
not (`carry_solutions()`, since SMS++ 0.9.0; before, the parallel
depth-first exploration and the schemes that keep no tree started with no
incumbent). With `intReoptimize` > 0 each solution, the incumbent included,
is written in the `Block`, kept if it is still feasible after every
`Modification` that may restrict the region, by the rule of the tree of the
schemes (see below), and valued again if the `Objective` has changed (which
is possible only for a solution whose value is the one that the `Objective`
gives, as checked at the end of each solve), and otherwise dropped; the
incumbent is kept only if it is better than the cutoff. The best solution
of the pool that survives takes the place of the incumbent if it is better
than it, which may happen after a change of the `Objective`, or if the
incumbent is lost and the solution is better than the cutoff, the
incumbent, if not lost, going to the pool. The exploration then starts from
the incumbent so carried, so that the nodes, the frontier of a retained
tree included, are pruned against it from the start, and
`get_frontier_counts()` says whether it has. A change by `eModAll`, or
`intReoptimize` 0, carries nothing and empties the pool at the start of the
next exploration, unless the schemes keep their tree (`intBnXIncremental`),
which is a reoptimization as well. This needs no new argument: the solution
is feasible for the new problem and its value is the one that it has there,
and the nodes fenced against the old incumbent, which was at least as good
before the changes, are tested again against the new one, when extracted in
the serial exploration and by the repair in the tree of the schemes, as
they are when the incumbent kept is worse after a change of the
`Objective`; an exploration that keeps no tree prunes against it as it
would against a cutoff. All this is done before any worker exists, and
hence all of them read the incumbent so carried when they start. In the tree
of the schemes, whose incumbent is that of a node, the node of the
incumbent is given a copy of the solution that `compute()` carries, and an
incumbent lost is told to the tree, since that node may then no longer
contain its solution; a tree that has no incumbent to be given it (a new
one, say) searches without it, with the cutoff as the incumbent of the
`GlobalInformation`, since what the relaxations fence against the
incumbent carried would be taken as infeasible by a search that has none,
and its solution replaces the incumbent carried only if it is not worse.

The reoptimization of SCIP ([Gamrath, Hiller and Witzig
2015](Z-bibliography.md#ref-gamrath2015)), which `SCIPMILPSolver` uses with
its own `intReoptimize` (since SMS++ 0.9.0; 1 by default, see
[§6.10](06-solver.md#sec-6-10)), follows the same scheme inside the engine:
the leaves of the last tree, those pruned by bound or found infeasible
included, are the first nodes of the next solve. It is narrower, though,
since it accepts only a change of the `Objective` and restrictions of the
feasible region (`MILPSolver::restricts_only()`), any other change making
the problem be loaded again, and it re-evaluates every leaf rather than
shifting its bound without solving, as `intReoptimize` 2 does here.

With `intReoptimize` 2 (since SMS++ 0.9.0) a node of the frontier is first
bounded again without being evaluated, by the `RelaxationSolver`s that can do
it. Each of them keeps with the node a `BoundCertificate` of the relaxation it
has solved there (say, the multipliers of a Lagrangian or LP relaxation with
the value they give, or the ray proving it empty). After the change, a
`RelaxationSolver` whose `prepare_bound_shift()` returns true (the default is
false) gets the `Modification`s, and its `shifted_bound()` turns the
certificate of each node into a bound valid under the new data, by weak
duality and by the coordinate-wise minimization of a linear function over the
box of the node, or returns NaN when it knows none
([`ChangeSolver.h:451-512`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ChangeSolver.h#L451-512)).
The node takes the tightest of these bounds, and it is fenced at once if the
bound cannot improve the incumbent, or as infeasible if the bound proves it
empty; otherwise, it is evaluated when the bounding protocol prescribes
(`intBoundingProtocol`), i.e., at once with the eager protocol and when it is
extracted with the lazy one. A node that no `RelaxationSolver` can bound is
evaluated as with 1, and hence the frontier is never evaluated more than with
1. A certificate refers to the data under which it has been given or last
shifted, and so the driver drops it at a change that does not shift it (all
of them with 1, and those of an infeasible node that stays fenced), and when
its node is evaluated again without asking for a new one: a later change
never shifts a certificate of older data (since SMS++ 0.9.0). When the old
bounds stay valid, the shifted bound is the one with which the nodes enter
the open set. Among the `RelaxationSolver`s of the library,
only `GreedyRelaxationBinaryKnapsackSolver` of `BinaryKnapsackBlock` can bound
a node in this way at present, and we now make precise the requirement that a
retained tree has to satisfy.

<span id="prop-16-3"></span>**Proposition 16.3** (A retained tree under a
change). *Let a tree be retained from a solve in which no local fixing has
been made, and let the data change so that (a) each `Change` of the tree still
applies to the new data, with the same meaning, and (b) for each branched node
$\nu$, with children $\nu c_1, \ldots, \nu c_k$, the new regions satisfy
$X'_\nu \subseteq \bigcup_i X'_{\nu c_i}$. Then the leaves of the tree cover
the new feasible region $X'$, and re-evaluating them, as [Algorithm
16.4](16-change.md#alg-16-4) does, the conclusion of [Proposition
16.1](16-change.md#prop-16-1) holds for the new problem throughout the next
`compute()`, under the hypotheses (i)-(iii) for the new problem.*

*Proof.* Let $x \in X' = X'_r$. Starting from the root, by (b) each branched
node whose new region contains $x$ has a child whose new region contains it.
Since the tree is finite, a leaf whose new region contains $x$ is reached, and
by (a) the `:Solver`s moved to that leaf solve its new region. Since no local
fixing has been made, the covering of each branching does not depend on the
incumbent of the previous solve, and the induction of [Proposition
16.1](16-change.md#prop-16-1) starts from a set of leaves that covers $X'$,
instead of from the root. $\square$

Under any change that keeps the variables and their integrality, condition (b)
holds for a branching that partitions the integer values of the variables it
acts upon, as $x \leq \lfloor v \rfloor$ and $x \geq \lceil v \rceil$ for an
integer variable, or the fixings of a binary variable at 0 and at 1; the tests
of `keeps_tree()` are meant to ensure (a). The incumbent of the previous solve
is kept only if it survives the changes, with its value computed again, and
otherwise `compute()` starts from the best solution of the pool that
survives, if any, or with no incumbent (but the cutoff, if any; since SMS++
0.9.0, see [§16.10](16-change.md#sec-16-10)). Since a fixing that
depends on the incumbent may not hold under the new data, while the tree is
retained `BranchAndXSolver` also clears `LocalFixingAllowed`, and therefore
the relaxations do not fold into their branchings such fixings.

<span id="alg-16-4"></span>**Algorithm 16.4** (REOPTIMIZE, the re-evaluation
of the frontier of a retained tree).

```text
 1  procedure REOPTIMIZE                    ▷ z̄ ← −∞, the tree is retained
 2     F ← the leaves of the frontier that are not infeasible
 3     if the changes may enlarge the feasible region then
 4        F ← F ∪ the leaves fenced as infeasible
 5     sort F by nonincreasing bound, as found in the previous solve
 6     for each ν ∈ F do
 7        MOVE(the solvers, to ν);  D(ν) ← +∞;  s ← EVALUATE(ν)
 8        if s is partial then set ν aside, in the frontier;  continue
 9        if s ≠ kOK then MOVE(the solvers, to r);  return s
10        if ν is not fenced and not PRUNE(D(ν), z̄) then
11           if β(ν) = ∅ then β(ν) ← B.branch()
12           put ν in 𝓞
13        else put ν back in the frontier
14     continue with lines 7-29 of Algorithm 16.2
```

[Algorithm 16.4](16-change.md#alg-16-4) is implemented by `reseedFrontier()`
([`BranchAndXSolver.cpp:2665-2914`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/src/BranchAndXSolver.cpp#L2665-2914)).
The interior of the tree is not evaluated again, and a leaf is re-evaluated
from scratch (line 7), since its old bound refers to the old data. A leaf
fenced as infeasible stays fenced, with no evaluation at all, unless the
changes may enlarge the feasible region (line 3); otherwise, the region of an
empty node can only shrink. By the sort of line 5, the leaves where the
optimum most likely lies come first; hence, the incumbent (hopefully) improves
early and the rest of the frontier is often fenced again. A leaf reopened
keeps the branching `Change`s of the previous solve, if it had any (line 11).
Of course, in a binary enumeration the frontier is about as large as the
interior, and therefore retaining the tree is usually convenient only when
the evaluation of a node is "expensive", or when few nodes reopen, and it may
use a lot of memory.

*Parallelism across the `:Solver`s of a node.* With
`intThreadForDifferentSolvers` > 1, the `compute()` of the several relaxations
and heuristics of a node run concurrently on that many threads. Yet, the
reduction of their results stays serial (cf. the comment to [Algorithm
16.1](16-change.md#alg-16-1)). This is active in the serial explorations, but
for an eager root, which is evaluated serially, and it is typically
convenient only when several costly inner `:Solver`s are attached.

*Parallelism across the tree.* With `intSolveMethod` = `DFS` and the inherited
`intMaxThread` $= K > 1$ (or 0, one worker per core), `compute()` runs the
parallel depth-first exploration of [Algorithm 16.5](16-change.md#alg-16-5)
with $K$ workers,
instead of [Algorithm 16.2](16-change.md#alg-16-2). Each worker drives a
private set of inner `:Solver`s on a private `Block` (since SMS++ 0.9.0).
Worker 1 uses the inner `:Solver`s of `BranchAndXSolver`, and each other
worker a set created out of the same `BlockSolverConfig` and registered to an
identical copy of the `Block`, obtained by `get_R3_Block( nullptr )`
([§10.4](10-r3block.md#sec-10-4)), and therefore applying the `Change`s needs
no synchronization. Since the copy is built out of the data of the `Block`,
it is given the `BlockConfig` of the `Block` and of its sub-`Block`s at any
depth (`OCRBlockConfig::get_right_BlockConfig()`) before its abstract
representation is generated, so that it has the same formulation, e.g., the
same `Variable`s and `Objective` (since SMS++ 0.9.0; before, it had the
default formulation, e.g., a `ThermalUnitBlock` of a `UCBlock` configured to
have the reserve terms in its `Objective` had none in the copies). The copy
is also given, once its abstract `Variable`s are generated (since some
sub-`Block`s may only appear then) and before any `:Solver` is registered to
it, the weight of the
`Objective` and the constraints weight of the `Block` and of each of its
sub-`Block`s at any depth (`Block::set_objective_weight()` and
`Block::set_constraints_weight()`), which `get_R3_Block()` does not carry
(since SMS++ 0.9.0; before, only those of the `Block` itself, and the workers
solved a problem in which every sub-`Block` counted once); a copy whose
sub-`Block`s are not those of the `Block` where a weight is not 1 is refused.
The copy is made with the `Block` `read_lock()`-ed with the identity of
`BranchAndXSolver`, unless it owns it already (since SMS++ 0.9.0; before,
with no lock), and `compute()` throws `std::runtime_error` if it cannot.
The `Change`s apply to any of the copies, since they
identify what they change by indices or by `AbstractPath`s relative to the
`Block`; a `Block` that gives no copy, or whose `get_R3_Block()` throws
`std::invalid_argument` (as the default `Block::get_R3_Block()` does for a
`Block` with sub-`Block`s and no base, e.g., a `StochasticBlock`), is copied
as an `AbstractBlock` mirroring its abstract representation
(`AbstractBlock::mirror()`), and only if the mirror
misses something, being then a relaxation of the `Block`, it cannot be explored
in parallel and `compute()` throws, saying why there is no R3 copy and what the
mirror misses (since SMS++ 0.9.0). An inner `:Solver` that throws during any
exploration does not leave the `Block` at a node, since the inner `:Solver`s
are taken back to the root and the tree is deleted before the exception
leaves `compute()`, and in the parallel explorations (across the tree or across
the `:Solver`s of a node) the first exception stops the other threads and is
thrown
by `compute()` once they have all returned (since SMS++ 0.9.0).

<span id="alg-16-5"></span>**Algorithm 16.5** (PARALLEL-DFS, the parallel
depth-first exploration with $K$ workers).

```text
 1  procedure PARALLEL-DFS(K)
 2     give the workers 2, ..., K a copy of the Block, each with its solvers
 3     EVALUATE(r) with the solvers of the Block;  β(r) ← B.branch();  Q ← (r)
 4     while Q ≠ ∅ and |Q| < 4K and no budget is exhausted do   ▷ the ramp-up
 5        ν ← the first node of Q;  remove it;  MOVE(the solvers, to ν)
 6        if not PRUNE(D(ν), z̄) then
 7           for each c ∈ β(ν) do
 8              evaluate the child μ of ν by c, with D(μ) ← D(ν)
 9              if μ is neither fenced nor set aside then
                   β(μ) ← B.branch();  append μ to Q
10     MOVE(the solvers, to r)
11     each worker repeats, until Q = ∅ and no worker is busy:
12        take the first node ν of Q, waiting while Q = ∅
13        apply to its solvers the Changes of the path from r to ν
14        if not PRUNE(D(ν), z̄) then
15           for each c ∈ β(ν) do
16              if this worker has explored a child of ν and 2|Q| < K then
17                 evaluate the child μ by c;  if kept, β(μ) ← B.branch()
                   and append μ to Q
18              else DFS(the child of ν by c)
19        apply to its solvers the undos of the path from ν to r
20  procedure DFS(μ)                              ▷ recursive, in a worker
21     if a budget is exhausted then stop
22     move the solvers to μ;  s ← EVALUATE(μ)
23     if s is partial then set μ aside
24     else if μ is not fenced and not PRUNE(D(μ), z̄) then
25        for each c ∈ B.branch() do DFS(the child of μ by c)
26     move the solvers back to p(μ)
```

In the code, the procedure is split between `ParallelDFSSolve()` and
`workerDFS()` in
[`BranchAndXSolver.cpp:3600-4399`](https://gitlab.com/smspp/branchandxsolver/-/blob/develop/src/BranchAndXSolver.cpp#L3600-4399).
The ramp-up (lines 3-9) expands the tree in the order of discovery, with the
`:Solver`s of the `Block`, until the pool $Q$ holds $4K$ open subtrees. Each
node of the pool has its bound and its branching `Change`s already
computed, and a worker claims it by applying the `Change`s of its path (line
13). Each worker always claims the oldest node of the pool, which keeps the
order of the sequential search and makes the runs replicable ([Archibald et
al. 2018](Z-bibliography.md#ref-archibald2018)). A worker donates a branch of
its subtree to the pool, evaluated as in the ramp-up, when the pool holds
fewer than $K/2$ nodes (line 16). Only the incumbent, whose
updates are made under a mutex, the pool of open subtrees and, with
`intMaxSol` > 1, the pool of solutions ([§16.8](16-change.md#sec-16-8)) are
shared, and an error of one worker stops all. The pool of solutions has a
mutex of its own, and a threshold read without locking that rejects a value
it would not keep before the `Solution` is even built, so that the workers
contend for it only rarely (once it is full of good solutions, hardly
ever); the workers of the schemes, which keep an incumbent each, offer to it
a copy of the solution of each node that improves their own, and the copy
of the final incumbent is dropped at the end. Since the order in which the
workers offer is not deterministic, which solutions of equal value are kept
when the pool is full may differ from one run to another. A worker applies
the `Change`s of the path with undo
`Change`s of its own (since SMS++ 0.9.0), and therefore it can claim any node
hanging off the tree, also one not evaluated yet, which it evaluates first.
Unlike the serial one, the parallel exploration retains no tree for
reoptimization (`intReoptimize` only carries the incumbent and the pool,
as for any exploration, see above) and writes no CSV line per node;
when stopped by a budget it keeps its frontier, as described below, and the
bound of the solve is the best among those of the frontier (since SMS++ 0.9.0;
before, it was that of the root, which may be rather weak). Of course, it is
subject to the usual anomalies of a parallel branch-and-bound ([Gendron and
Crainic 1994](Z-bibliography.md#ref-gendron1994)), in that a worker finding a
good incumbent early may let the others prune subtrees that the sequential
search would enter (and vice versa), and hence the speedups may be
superlinear as well as below one.

*The `State`s of the nodes.* With `intNodeState` $\neq 0$ (0 by default,
since SMS++ 0.9.0), the `State` of each inner `:RelaxationSolver`
(`get_State()`, cf. [§17.3](17-parallel.md#sec-17-3)) is saved after the
evaluation of a node $\nu$ that is kept to be branched, and it is shared by
the children of $\nu$. Before a child of $\nu$ is evaluated, the `State` is
given back (`put_State()`) to the `:RelaxationSolver` in the same position,
unless the last node that they have evaluated is $\nu$; this happens
whenever the exploration jumps across the tree, as in best-first,
breadth-first, the lazy protocol or the restart of a dive. Since the `State`
was taken with the data of $\nu$, the `:Solver`s are first moved to $\nu$,
then given the `State`, and only then moved to the child. In this order the
`Modification`s issued by the `Change` of the child come after the `State`,
as they would after the evaluation of $\nu$ (`BundleSolver`, say, leaves
those it has queued to its next `compute()`, which its `put_State()` does
not touch). A `State` is released once no child needs it, i.e., with the
eager protocol when the children are evaluated and with the lazy one when
the last of them is; hence, at most one `State` per `:RelaxationSolver` is
kept for each open node, which may still be "large" for a bundle method. In
the parallel exploration a node of the pool carries the `State` saved when
it was evaluated, and the worker claiming it gives that `State` to its
`:RelaxationSolver`s before each child of the node. Within the depth-first
recursion of a worker nothing is saved, and the parallel branch-and-bound
schemes use no `State`. Since a `State` is only a warm start
([§17.3](17-parallel.md#sec-17-3)), one that a `:Solver` refuses is ignored;
whatever the `:Solver` does with it, the bounds stay valid, and only the
time of the evaluations (possibly) changes.

*Stopping and resuming.* A solve of the explorations of `BranchAndXSolver`
stopped by a budget (`intMaxNodes`, `dblMaxTime`) keeps its frontier (since
SMS++ 0.9.0). This is made of the open nodes and, for the parallel
exploration, of the nodes of the pool, of what is left of the subtree that
each worker was exploring and of the nodes whose evaluation the time budget
has interrupted, which are kept as they were. The branches not explored yet
along the depth-first path of a worker are hung off the tree as nodes, so
that their path of `Change`s from the root is known. The incumbent with its
`Solution`, the bound of the closed region and the nodes set aside
unresolved are kept as well. Since each region not explored yet is in the
frontier once, the bound of the solve is the best among those of the closed
region, of the frontier and of the incumbent. The next `compute()` with no
`Modification` in between goes on from the frontier instead of the root, with
the whole budgets again, by the exploration and with the workers that are
set then (e.g., serial after parallel, or $K'$ workers after $K$). Any
`Modification` discards the frontier, but a tree retained for reoptimization
stays. Furthermore, the frontier can be written to a netCDF file
(`strCheckpointFile`), each open node as the `Change`s of its path from the
root (cf. [§16.3](16-change.md#sec-16-3)) together with its bound, and then
the incumbent, its `Solution` and the bounds. A new `BranchAndXSolver` on
the same `Block` rebuilds the frontier out of the file (`strRestartFile`),
each node as a separate path from the root, not evaluated yet, and it goes on
from there with the exploration and the number of workers that are set. A
`Change`
whose class cannot read back what it writes (say, a `GroupChange`) makes
`compute()` throw `std::logic_error`, the frontier staying in memory, and the
`State`s of the nodes are not written. The parallel branch-and-bound schemes
keep no frontier.

*The parallel branch-and-bound schemes.* With `intTreeExplorer` =
`SchemeExplorer` (1) the tree is explored by a parallel branch-and-bound
scheme (since SMS++ 0.9.0), on
$K$ workers for $K$ = `intMaxThread` (one per core with 0), each with a copy
of the `Block` and a set of inner `:Solver`s, while the strategy, the bounding
protocol, the tolerances and the budgets are those of the serial exploration;
`intReoptimize` is ignored, and the tree is kept across `compute()` calls only
with `intBnXIncremental` (see below). The scheme by which the workers share
the open nodes is named by `strBnXScheme`.
Among the best-first ones, `sequential` has one worker, `shared` one queue
for all, `distributed` a queue per worker, `deterministic` proceeds by
synchronous rounds, `selfsplit` gives each worker its share of a sampling of
the tree, and `stealing` has a queue per worker, the idle ones stealing from
the others. Then `multiqueue` is the relaxed priority queue of [Rihani et al.
2015](Z-bibliography.md#ref-rihani2015), while `affinity` has a queue per
worker and a shared pool, each worker extracting from its own queue the nodes
within a window of the best bound it sees and handing the others to the
pool; finally, `depthbounded`, `budget`, `stackstealing` and `ordered` are
the depth-first skeletons of [Archibald et al.
2018](Z-bibliography.md#ref-archibald2018).
The spawn depth and the budget of the latter are `intBnXSpawnDepth` and
`intBnXBudget`, while `intBnXSplitShared` makes the workers of
`selfsplit` share their incumbent. With `vintBnXRace` the search
starts with a race, one worker for each of the strategies given exploring the
tree from the root for at most `intBnXRaceNodes` nodes, after which the
scheme goes on from the open nodes of the racer with the best bound; the
workers but the first may have inner `:Solver`s configured otherwise, by the
files of `vstrWorkerBlockSolverConfigurationFile`. Which scheme is best
depends mostly on the cost of a node. On the knapsacks of [Jooken et al.
2022](Z-bibliography.md#ref-jooken2022), whose nodes take a few microseconds
and whose moves along the tree dominate, `stealing` keeps each worker within
its subtree, and on 16 workers it was about three times as fast as `shared`;
for this reason it is the default, while on the generalized assignment, whose
nodes take a tenth of a second, the moves are negligible and `shared` was
better. An evaluation that fails (i.e., whose status ends the serial
exploration) is reported to the scheme as an error, which stops the search,
and `compute()` returns the status of the failure (`kError` if the scheme
aborts for
another reason), with the incumbent found so far and no bound. With the eager
protocol, a child whose evaluation fails is given to the search with the
bound of its father, instead of being dropped, and therefore the search
reaches it
(since SMS++ 0.9.0; before, a failed node was given to the scheme as
infeasible,
and the search went on).

In the schemes `sequential`, `shared` and `affinity` the open nodes can also
be chosen by their locality (`intBnXLocality` = 1, since SMS++ 0.9.0). For
a maximization with incumbent value $\bar{z}$, let $g$ =
`dblBnXLocalityGap` and let $D^{\max}$ be the best bound of the open nodes;
among the open nodes $\nu$ of the window
$D(\nu) \geq D^{\max} - g (D^{\max} - \bar{z})$, which holds only the nodes
of the best bound while there is no incumbent, a worker extracts the one
whose path from the node it has evaluated last has the fewest `Change`s,
i.e., the one that moves its inner `:Solver`s the least. To this end it looks
at no more than `intBnXLocalityScan` nodes in the queue of `sequential`,
and at no more than `intBnXLocalityLockedScan` in the queues under a lock
(that of `shared` and the pool of `affinity`), where the default 1
leaves the order to the bound alone. The ties of the bound go to
the deeper node and then to the last one pushed (`intBnXTiesByDepth`), the
children of a node come out in the order of its branches, and with the eager
protocol the value of a feasible solution that the evaluation of a child
finds reaches the incumbent of the scheme when the child is generated; hence,
`sequential` with one worker evaluates the nodes of the serial best-first
exploration. `BranchAndXSolver` uses the commit of the branch `main` of
PBeFS pinned by `BXS_PBEFS_COMMIT` (in `cmake/PBeFS.cmake`).

*The tree kept by the schemes.* With `intBnXIncremental` not 0 (0 by
default, since SMS++ 0.9.0) the branch-and-bound of the schemes keeps the
leaves of its tree across `compute()` calls, by an incremental
branch-and-bound, and a
new `compute()` passes it what each `Modification` received since the last
one has changed, the `Modification`s being those that `keeps_tree()` accepts
for the serial explorations. A change that may only shrink the feasible region
is a restriction, one that may only enlarge it is an enlargement, and one
that may do both makes the bounds of the leaves and the incumbent unknown.
A `:Block` says which way a change of its data goes when it knows it: since
SMS++ 0.9.0 the variables of `BinaryKnapsackBlock` being binary, weights that
only go up and a capacity that goes down are restrictions, weights that only
go down and a capacity that goes up are enlargements, and profits that move
one way only move the objective that way, while weights that move both ways
are still both.
A change of the `Objective`, in turn, leaves the bounds valid if it cannot
make the objective better, and otherwise moves them by the constant it adds
or, for a change of the coefficients of a `LinearFunction`, by the least value
of the change over the box of the node, both times the weight of the
`Objective` within the `Block` (`Block::get_objective_weight()`, which is not
negative), so that the change of the `Objective` of a sub-`Block` that counts
twice moves the bounds twice as much and one that counts for nothing (weight
0, or an `Objective` that every `RelaxationSolver` ignores) moves nothing.
For the change of the coefficients each node keeps the bounds of
the `ColVariable`s of the `OneVarConstraint`s, read in the `Block` and in its
sub-`Block`s that are not excluded (those of an excluded one, which the
relaxations ignore, would make the box of the node narrower than the region
its bound is of) when it is evaluated, as a difference from those of its
father, so that a restriction
of the bounds of a `ColVariable` concerns only the nodes whose bounds of it
are not within the new ones. The incumbent stays, with its value computed
again if the `Objective` has changed, when no change may shrink the region
or when its `Solution` is still feasible after each one that may: a changed
`RowConstraint` or a `Variable` made integer is checked directly, any other
change by the `is_feasible()` of its `:Block`, which has to implement it,
as `BinaryKnapsackBlock`, `GeneralizedAssignmentBlock` and
`MultiKnapsackAssignBlock` do (since SMS++ 0.9.0; before, the incumbent was
dropped). The scheme then
searches again only the leaves that the changes reopen, or the whole tree
when these are more than all the nodes evaluated by its last search from the
root, those that the eager protocol evaluates as it generates them included
(since SMS++ 0.9.0; before, only the nodes branched or extracted were
counted, about half of them, and the whole tree was searched again as soon
as every leaf was reopened), and also when the bound of every leaf is lost:
then each leaf would be evaluated again, about half of the nodes, with no
bound to choose among them, while the search from the root keeps the
incumbent and prunes with it (since SMS++ 0.9.0). Then
`get_kept_tree_repair()` gives what the last `compute()` has done of the
tree: the leaves it has kept, searched again, left closed and found not
concerned, the bounds it has corrected and made unknown, the events told
by class (with those that have no test of the leaves or no correction of
the bounds, and the `Modification`s that no rule has refined), the
evaluations of the seeds apart from those of the new nodes, the nodes of
the last search from the root and the time of the repair alone. With a
cutoff (`dblUpCutOff`, or `dblLwCutOff` when maximizing) every search is
from the root all the same. The option is off by default, as it has not been
convenient on the sequences we have tried, i.e., sequences of random changes
of the capacity, of the weights and of the profits of the knapsacks, on which
the re-solves out of the kept tree evaluated in all 0.9 to 1.5 times the
nodes of a solve from scratch with the schemes, and 1.1 to 2.4 times with
the own exploration (fewer than a tenth of them on the changes of the
weights or of the profits that leave the bounds valid, but more on those
that do not, mainly as the local fixing of the relaxation is off with a
kept tree); the testers of `BinaryKnapsackBlock` and of
`GeneralizedAssignmentBlock` make such sequences by their option `-K`
([`tests/BinaryKnapsackBlock`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/README.md)).

*Parameters.* [Table 16.3](16-change.md#tab-16-3) lists the parameters of
`BranchAndXSolver`; the inherited `intMaxIter` is left to the inner
`:Solver`s, since a node may take several of their iterations.

<span id="tab-16-3"></span>**Table 16.3.** The parameters of
`BranchAndXSolver`, with their defaults.

| Parameter | Default | Meaning |
|---|---|---|
| `intSolveMethod` | `BestFS` (2) | `DFS` (0), `BFS` (1), `BestFS` (2), `BestFSDive` (3), `BestEstimate` (4) |
| `dblPlungeQuot` | $+\infty$ | $\gamma$: a dive of `BestFSDive` goes on to a child within $\gamma$ times the gap from the best bound (since SMS++ 0.9.0) |
| `intBoundingProtocol` | `Eager` (0) | `Eager`: a node is evaluated when created; `Lazy` (1): when extracted |
| `intThreadForDifferentSolvers` | 1 | threads over the inner `:Solver`s of a node (positive) |
| `intReoptimize` | 0 | > 0: the tree is retained across `compute()` calls (serial explorations), and the incumbent and the pool are carried by every exploration (since SMS++ 0.9.0); 2: the frontier is bounded again by `shifted_bound()` first (since SMS++ 0.9.0) |
| `intMaxNodes` | `INT_MAX` | the node budget; $\leq 0$ means no limit; a stopped solve is resumed by the next `compute()` (since SMS++ 0.9.0) |
| `intMaxThread` (inherited) | 1 | $K > 1$: $K$ workers of the parallel depth-first exploration (with `DFS`) or of the branch-and-bound schemes (with `intTreeExplorer` = `SchemeExplorer`, whatever `intSolveMethod`), 0 one per core; ignored by the other explorations of `OwnExplorer` |
| `dblMaxTime` (inherited) | $+\infty$ | the time budget of the whole solve, in seconds |
| `dblRelAcc` (inherited) | $10^{-6}$ | $\varepsilon_r$ of the pruning |
| `dblAbsAcc` (inherited) | $+\infty$ (inactive) | $\varepsilon_a$ of the pruning |
| `dblLwCutOff`, `dblUpCutOff` (inherited) | $-\infty$, $+\infty$ | the cutoff of a maximization (minimization), from which the exploration starts as from an incumbent; `kCutOff` if no solution is better (since SMS++ 0.9.0) |
| `strNameOfBlockSolverConfigurationFile` | `""` | the file of the `BlockSolverConfig` of the inner `:Solver`s |
| `intTreeExplorer` | `OwnExplorer` (0) | `SchemeExplorer` (1): the tree explored by a parallel branch-and-bound scheme (since SMS++ 0.9.0) |
| `strBnXScheme` | `"stealing"` | the scheme: `sequential`, `shared`, `distributed`, `deterministic`, `selfsplit`, `stealing`, `multiqueue`, `affinity`, `depthbounded`, `budget`, `stackstealing`, `ordered` (since SMS++ 0.9.0) |
| `intBnXSpawnDepth`, `intBnXBudget` | 0 (the default of the scheme) | the spawn depth and the budget of the depth-first skeletons (since SMS++ 0.9.0) |
| `intBnXSplitShared` | 0 | not 0: the workers of `selfsplit` share their incumbent (since SMS++ 0.9.0) |
| `vintBnXRace`, `intBnXRaceNodes` | empty, 0 | the strategies of the race that starts the search, and the nodes of each racer (since SMS++ 0.9.0) |
| `vstrWorkerBlockSolverConfigurationFile` | empty | the files of the `BlockSolverConfig`s of the workers but the first (since SMS++ 0.9.0) |
| `intBnXLocality` | 0 | 1: the open nodes of `sequential`, `shared` and `affinity` chosen by their locality within a window of the best bound (since SMS++ 0.9.0) |
| `dblBnXLocalityGap` | 0.25 | the width of the window, as a fraction of the gap (since SMS++ 0.9.0) |
| `intBnXLocalityScan`, `intBnXLocalityLockedScan` | 16, 1 | the most nodes looked at in the queue of `sequential` and in the queues under a lock (since SMS++ 0.9.0) |
| `intBnXTiesByDepth` | 1 | not 0: the ties of the bound go to the deeper node, then to the last pushed (since SMS++ 0.9.0) |
| `intBnXIncremental` | 0 | not 0: the branch-and-bound of the schemes keeps its tree across `compute()` calls and searches again only the leaves that the `Modification`s reopen (since SMS++ 0.9.0) |
| `intNodeState` | 0 | not 0: the `State` of the `:RelaxationSolver`s saved at a node and given back before its children (since SMS++ 0.9.0) |
| `strCheckpointFile` | `""` | the netCDF file to which a solve stopped by a budget writes its frontier (since SMS++ 0.9.0) |
| `strRestartFile` | `""` | the netCDF file out of which the next `compute()` rebuilds the frontier and goes on (since SMS++ 0.9.0) |
| `intMaxSol` (inherited) | 1 | $k > 1$: up to $k - 1$ other feasible solutions kept besides the incumbent, read by `new_var_solution()`, also written to `strCheckpointFile` as the groups `Pool_<k>` (since SMS++ 0.9.0); 0 is taken as 1 |
| `dblRAccSol`, `dblAAccSol` (inherited) | $+\infty$, $+\infty$ | the relative and absolute distance from the incumbent (from the global bound at the end) within which a solution is kept in the pool (since SMS++ 0.9.0) |

A new `BlockSolverConfig` replaces the inner `:Solver`s of the previous one.
Giving `BranchAndXSolver` another `Block` drops all that belongs to the old
one (inner `:Solver`s, retained tree, best solution, pool of solutions, and
the pool of the global cuts). A complete example is
the `ComputeConfig`
[`tests/BinaryKnapsackBlock/BX-baseCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/BX-baseCfg.txt),
whose `BlockSolverConfig`
[`InnerBSCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/InnerBSCfg.txt)
attaches a single `GreedyRelaxationBinaryKnapsackSolver`.

## 16.11 Branching rules and estimates {#sec-16-11}

[Source: [`SMS++/include/BranchingRule.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BranchingRule.h)]

The components of `BranchingRule.h` help a `:RelaxationSolver` choose the
variable to branch upon and estimate its children, knowing nothing of the
enumerative `Solver` nor of the relaxation. Each `:RelaxationSolver` describes
its candidates and decides which component to use (typically, by one of its
parameters), and it gives strong branching the way to evaluate the children of
a candidate. We call candidate (`BranchCandidate`) a variable fractional in a
point of the relaxation, which is described by its index for the
`:RelaxationSolver`, its value in that point and in a second one (possibly the
same), its cost in the objective of its block, its position among the
variables of the block, in $[0, 1]$, and the index of the block.

*Features.* `BranchingFeatures` sorts the candidates by nonincreasing
fractionality (stably), and gives each of them 8 features that do not depend
on the scale of the data. These are (i) its fractionality, (ii) its value in
the point of the candidates, (iii) its value in the second point, (iv) the
absolute difference of the two, (v) its cost over the largest absolute cost of
the candidates, (vi) its position in its block, (vii) the fraction of the
variables fixed at the node and (viii) its rank over the number of candidates
less one.

*Strong branching.* `StrongBranching` computes, by the function that the
`:RelaxationSolver` gives, the bounds $L^0_v$ and $L^1_v$ of the two children
of each candidate $v$. It scores the candidate by the product
$$
s_v = \max \{ L^0_v - L , \delta \} \cdot \max \{ L^1_v - L , \delta \} ,
\qquad \delta = 10^{-6} \max \{ | L | , 1 \} ,
$$
of the improvements over the bound $L$ of the node (with the sign of the sense
of the problem), a child found empty counting as an infinite improvement
([Achterberg 2007](Z-bibliography.md#ref-achterberg2007)). Ties go to
the first candidate, i.e., to the most fractional. It can also append to a CSV
file one line per candidate, out of which a rule can be learned.

*Learned branching.* `LearnedBranching` scores a candidate of features
$\phi_v$ by the perceptron
$\sigma(\phi_v) = w_2^\top \tanh( W_1 \phi_v + b_1 ) + b_2$ with one hidden
layer. Its model is
read from a text file that holds the line `LBRModel <nin> <nhid>`, followed by
the rows of $W_1$, the biases $b_1$, the weights $w_2$ and the bias $b_2$.

*Estimates.* A `:RelaxationSolver` that also derives from `BranchEstimator`
gives, right after each `branch()`, an estimate of the value of the best
solution in the region of each child (NaN for none), which the best-estimate
search uses ([§16.10](16-change.md#sec-16-10)); an estimate is no bound. In
`PseudoCosts` the estimates are those of the best-estimate search of [Bénichou
et al. 1971](Z-bibliography.md#ref-benichou1971). The pseudocost $\Psi^d_v$ of
the candidate $v$ in the direction $d$ (0 "down", 1 "up") is the mean, over
the branchings on $v$ observed so far, of the worsening of the bound from the
node to its child in that direction per unit of the distance $\delta^d_v$
moved by the value of $v$, i.e., $x_v - \lfloor x_v \rfloor$ down and $\lceil
x_v \rceil - x_v$ up. The estimate of the child in the direction $d$ of a node
of bound $L$ branched upon $b$ is then $L$ worsened by $$ \Psi^d_b \,
\delta^d_b + \sum_{v \neq b} \min \{ \Psi^0_v \, \delta^0_v , \Psi^1_v \,
\delta^1_v \} , $$ i.e., by the cheapest rounding of each fractional
candidate, that of $b$ being forced by the child. A candidate with no
observation in a direction takes its prior, if one is given, and otherwise the
mean of the pseudocosts of all the candidates in that direction (0 if there is
none). In `LearnedPseudoCosts` the priors come from two models of
`LearnedBranching` read from one file, the first for the "down" pseudocost and
the second for the "up" one, both relative to $\max \{ | L | , 1 \}$, a
negative output counting as 0.

*The rule.* `BranchingRule` (since SMS++ 0.9.0) puts these components
together as a `:RelaxationSolver` uses them, so that each one of them has the
same parameters with the same meaning. It holds the strategy (the most
fractional candidate, strong branching on the first `intStrongCands`, or the
learned model of `strBranchModel`), the file of the data of strong branching
and the pseudocosts with their priors. Given the candidates sorted by
fractionality, the bound of the node and the function that evaluates the
children of a candidate (only strong branching calls it), `choose()` returns
the position of the candidate to branch upon. Then `observe()` records the
bound of each child as an observation of the pseudocosts, and `estimates()`
gives the estimates of the two children of the candidate chosen.
`LagrangianDualRelaxationSolver` and `MILPRelaxationSolver` both use it.

## 16.12 The `:RelaxationSolver`s of the catalog {#sec-16-12}

We now describe in turn the `:RelaxationSolver`s in `develop`, whose
parameters are listed in [Table 16.4](16-change.md#tab-16-4); no heuristic
`:ChangeSolver` is in the catalog at present.

### `GreedyRelaxationBinaryKnapsackSolver`

[`GreedyRelaxationBinaryKnapsackSolver`](https://smspp.gitlab.io/smspp-project/d3/d0d/class_s_m_spp__di__unipi__it_1_1_greedy_relaxation_binary_knapsack_solver.html)
solves the continuous relaxation of a `BinaryKnapsackBlock` by the greedy
fractional fill along the items sorted by nonincreasing efficiency ([Dantzig
1957](Z-bibliography.md#ref-dantzig1957)). This fill also identifies the
*critical* item, the one that is fractional, and the greedy solution with the
critical item rounded away is feasible, and hence it is the true solution of
the relaxation. The solver applies the fixings to its internal state, not to
the `Block`, and `branch()` gives two children that fix the critical
item to 0 and to 1. With `intIncremental` = 0 (the default) each `compute()`
resumes the greedy fill from the first item, in the efficiency order, that has
entered or left the relaxation since the last solve, finding the critical item
by a binary search on the part of the fill before it (since SMS++ 0.9.0;
before, from the first item). With `intIncremental` = 1 the greedy fill is
kept across the `Change`s, in that a fixing updates the residual capacity and
the profit of the fill, and the position from which the next `compute()`
resumes the search of the critical item, each child carrying the state of its
fill.
Any `Modification` of the `Block`, instead, makes the next `compute()` rebuild
the fill from the data; in a tree retained across the `Modification` the
fixings of the path to a node are then applied in $O(1)$ each, and the fill is
rebuilt once per `compute()` (since SMS++ 0.9.0).

With `intIncremental` = 0, when there is an incumbent and `LocalFixingAllowed`
is true, each child also carries the reduced-cost pegging valid in its subtree
([Martello and Toth 1990](Z-bibliography.md#ref-martello1990)), in a
`GroupChange` with the fixing of the critical item (since SMS++ 0.9.0; in
0.8.0 the incumbent was read where nobody wrote it, and no item was pegged).
We justify the pegging by the following statement.

<span id="prop-16-4"></span>**Proposition 16.4** (Reduced-cost pegging). *In
the normalized instance at a node (a maximization with positive data, the
fixed items removed and the capacity $C$ reduced accordingly), let $c$ be the
critical item, $\rho = p_c / w_c$ its efficiency, $U$ the value of the
continuous relaxation and $\bar{x}$ its solution. For each free item
$j \neq c$, every solution $x$ of the continuous relaxation with
$x_j = 1 - \bar{x}_j$ has value at most $U - | p_j - \rho w_j |$. Hence, if
$U - | p_j - \rho w_j | \leq \bar{z}$, fixing $x_j = \bar{x}_j$ in the subtree
loses no solution better than $\bar{z}$.*

*Proof.* Since $\rho \geq 0$ and $\sum_i w_i x_i \leq C$, each solution $x$ of
the continuous relaxation has
$$
\sum_i p_i x_i \leq \rho C + \sum_i ( p_i - \rho w_i ) x_i
\leq \rho C + \sum_{i \neq j} \max \{ 0 , p_i - \rho w_i \}
+ ( p_j - \rho w_j ) x_j .
$$
The greedy solution takes the items before $c$, for which
$p_i - \rho w_i \geq 0$, leaves out those after $c$, for which
$p_i - \rho w_i \leq 0$, and fills the capacity with $c$, whose term is 0;
hence $U = \rho C + \sum_i \max \{ 0 , p_i - \rho w_i \}$. If $\bar{x}_j = 1$,
then $p_j - \rho w_j \geq 0$, and $x_j = 0$ makes the last term 0, i.e.,
$\max \{ 0 , p_j - \rho w_j \} - | p_j - \rho w_j |$. If $\bar{x}_j = 0$, then
$p_j - \rho w_j \leq 0$, and $x_j = 1$ makes it
$p_j - \rho w_j = \max \{ 0 , p_j - \rho w_j \} - | p_j - \rho w_j |$. In both
cases the value of $x$ is at most $U - | p_j - \rho w_j |$, and the integer
solutions with $x_j = 1 - \bar{x}_j$ in the subtree are among these $x$.
$\square$

The pegging depends on the incumbent, and therefore it satisfies the covering
condition of [§16.8](16-change.md#sec-16-8) only in its weaker form; for this
reason it is made only while `LocalFixingAllowed` is true. In practice, the
test is guarded by a tolerance of $10^{-9}$ relative to the incumbent.
Also, no item is looked at when $U$ exceeds the incumbent by more than the
largest margin $| p_j - \rho w_j |$ of the items, nor in a block of
consecutive items whose largest margin is below the excess. With
`intIncremental` = 1 there is no pegging; however, the child that takes the
critical item is not produced when the item does not fit the capacity left by
the fixed items, again only while `LocalFixingAllowed` is true.

### `LagrangianDualRelaxationSolver`

[`LagrangianDualRelaxationSolver`](https://smspp.gitlab.io/smspp-project/d5/dc5/class_s_m_spp__di__unipi__it_1_1_lagrangian_dual_relaxation_solver.html)
solves at each node the Lagrangian Dual of the `Block`, with the primal
recovery of `PrimalProximalHeur`, which gives the true bounds and solution
([Chapter 14](14-lag-benders-bfunction.md#ch-14)); it is also a
`BranchEstimator`. Its `branch()` picks a binary variable of the sub-`Block`s
whose value in the convexified Lagrangian solution is fractional. It gives two
`LagrangianChange`s that identify the variable by its `AbstractPath` relative
to the `Block`, which needs the sub-`Block`s not to be copied into the
Lagrangian Dual (`int_LDSlv_iBCopy` = 0). Where the branching is applied is
decided by `intApplyStrategy`. With `eMaster` (the default) the bound of each
child, $x \leq \lfloor v \rfloor$ or $x \geq \lceil v \rceil$, becomes a new
dual pair of the `LagBFunction` of the sub-`Block` of the variable, i.e., it
is relaxed with a dedicated multiplier; a later bound on the same variable
changes the constant term of that pair. With `eSubproblem` the variable is
fixed in its sub-`Block` at $\lfloor v \rfloor$ or $\lceil v \rceil$. In this
case, the columns of the global pool of the `LagBFunction` that the fixing
makes infeasible are kept in a `Collection` of the `GlobalInformation`, which
this strategy needs, and they are given back to the `LagBFunction` when the
variable is unfixed (`LagBFunction::restore_purged_solutions()`). Since a
column out of the global pool follows none of the `Modification`s of the
sub-`Block` (a cost, the weight of an `Objective`, another fixing), its
linearization may no longer be valid when it comes back: a point is written
again in the sub-`Block`, and deleted if a fixed variable has another value,
its constant and subgradient being computed again there, and a convexified
column (a combination of several points, cf.
[§14.2](14-lag-benders-bfunction.md#sec-14-2)), whose constant cannot be
computed so, comes back only if no cost has changed meanwhile (since SMS++
0.9.0; before, all came back as they had been purged). As we now show,
fixing gives the same bound, since the two strategies give the inner
`Solver` two Lagrangian Duals with the same optimal value; the price of
fixing is that the sub-`Block`s are solved with the variable fixed, which
their `:Solver`s have to support.

<span id="prop-16-5"></span>**Proposition 16.5** (Fixing in the sub-`Block`
against relaxing the bound). *Let the `Block` be
$\max \{ c x : G x \leq d ,\; x \in X_1 \times \cdots \times X_m \}$, with
finite sets $X_h$, whose constraints $G x \leq d$ are relaxed in the
Lagrangian Dual, and let a child of a node fix a binary variable $x_j$ of the
sub-`Block` $k$ at $b \in \{ 0, 1 \}$. Then the optimal value of the
Lagrangian Dual of the child with `eSubproblem` is equal to that with
`eMaster`.*

*Proof.* By [Theorem 14.1](14-lag-benders-bfunction.md#thm-14-1) and the
remark after it, the optimal value of a Lagrangian Dual is that of the
convexified relaxation, with $\max \emptyset = -\infty$. With `eMaster` it is
$\max \{ c x : G x \leq d ,\; x \in Y \}$, where $Y$ is $\mathrm{conv}(X_1)
\times \cdots \times \mathrm{conv}(X_m)$ intersected with $\{ x_j \leq 0 \}$
for $b = 0$ or with $\{ x_j \geq 1 \}$ for $b = 1$. In both cases this is the
intersection with $\{ x_j = b \}$, since $0 \leq x_j \leq 1$ on
$\mathrm{conv}(X_k)$. With `eSubproblem` it is the same with
$\mathrm{conv}(X_k)$ replaced by $\mathrm{conv}(X_k \cap \{ x_j = b \})$,
which equals $\mathrm{conv}(X_k) \cap \{ x_j = b \}$, since this is a face of
$\mathrm{conv}(X_k)$ and the vertices of a face of the convex hull of a finite
set belong to the set; hence, the two problems coincide. $\square$

Of course, the statement concerns the exact optimal values, while the
Lagrangian Dual is solved only to the accuracy of its inner `Solver`. Each
child starts from the Lagrangian multipliers of its father when the inner
`Solver` supports `intRstAlg`. In fact, the `LagrangianChange`s of a branching
carry them (as the "center"), `apply()` queues them, and they are restored
just before the next inner solve, the multipliers added since being set to
zero. As for the statuses, `compute()` returns `kOK` when the convexified
solution is there and has a fractional variable among those that may be
branched upon. It also returns `kOK` when there is none and the node is solved
(the Lagrangian Dual solved and a feasible solution within `dblRelAcc` of its
bound), in which case `branch()` returns no `Change`. A node that can be
neither branched nor fenced gets `kLowPrecision` (or the status of the
Lagrangian Dual, if it has failed), and `kCutOff` is returned as it is (cf.
[Table 16.2](16-change.md#tab-16-2)).

The variable to branch upon is chosen by `intBranchStrategy` among the binary
variables of the groups that `vstrBranchGroups` names, all of them if it is
empty; a continuous variable in one of these groups is never a candidate
(since SMS++ 0.9.0). An entry may also be `name[i]` or `name[i:j]`, and the entries are
priorities (since SMS++ 0.9.0), i.e., the candidates are those of the first
entry that has a fractional variable. Typically, a group whose variables are
determined by those of the others (e.g., start-up variables by the commitment
ones) need not be branched upon, and leaving it out also spares the `:Solver`
of the sub-`Block` fixings that it may not support. An entry with no variable
(no group of that name, or a range past the end of the group) is refused, by
an exception. The chosen variable is the most fractional (`eMostFractional`,
the default), or the best of the `intStrongCands` most fractional ones by
strong branching (`eStrongBranching`, whose data are appended to
`strStrongLog` if it is not empty; the trials of the children are given what
is left of `dblMaxTime` of the node, and a child not tried counts as no
improvement), or the one that the model of
`strBranchModel` ranks first among the `intStrongCands` most fractional ones
(`eLearned`). With `intBranchEstimate` = 1 the solver gives the estimates of
the pseudocosts, with the priors of `strEstimateModel`
([§16.11](16-change.md#sec-16-11)); these are learned from the bound of each
child solved after its father branched, and from those of strong branching.
With `intHeurFreq` = $h$ (since SMS++ 0.9.0) the heuristic of
`PrimalProximalHeur` runs at the first `compute()` and then at one every $h$
of them (0 meaning at the first only). In the other calls only the Lagrangian
Dual of the original objective is solved, which gives the bound and the
convexified solution that the branching needs.
With `strNodeISCfg` (since SMS++ 0.9.0) the inner `Solver` of the
Lagrangian Dual is given the `ComputeConfig` of that file, on top of that of
`str_LDSlv_ISCfg`, at every `compute()` after the first one since
`set_Block()`, i.e., at the nodes of a B&B whose root is the first call.
The nodes can thus be solved, say, with fewer iterations and a coarser
accuracy than the root, since the bound of a node is valid whenever the inner
`Solver` stops, and the inner `Solver` gets back the `ComputeConfig` it had
at the next first call.

With `intDeltaCutOff` = 1 (since SMS++ 0.9.0) `compute()` may fence a node
without solving it, much as reduced-cost fixing fixes a variable without
branching on it. The bound $z$ of the last solve of the node is recorded in
the `LagrangianChange` that leads to it, together with the `Objective` it was
solved with. If the costs have gone from $c$ to $c + \Delta c$ since then, and
the constant term by $\Delta c^0$, then for a minimization problem
$$
z + \delta , \qquad \delta = \Delta c^0 + \sum_j \min \{ \Delta c_j l_j \,,\,
\Delta c_j u_j \}
$$
is still a valid bound of the node, $[ l_j , u_j ]$ being the box that the type
of $x_j$ gives (its value, if it is fixed). Indeed, with the same
multipliers the Lagrangian function changes by at least the minimum of
$\Delta c x$ on the node, which is at least the one on the box (by at most
the maximum, for a maximization problem). When
$z + \delta$ does not improve on the cutoff that the driver has set (i.e., it
is at least `dblUpCutOff` for a minimization), `compute()` returns
`kCutOff` at once, with $z + \delta$ as the bound and no solution. This holds
only as long as the feasible region has not changed, and therefore a
`Modification` that may change it (`Modification::may_shrink_region()` or
`may_grow_region()`), unless the solver issues it on the thread of its own
`compute()`, `apply()` or `branch()`, makes the recorded bounds unusable (one
that another thread issues meanwhile, say a solver working in parallel on the
same `Block`, does count, and so does a `GroupModification`, which the thread
that closes its channel delivers whoever has issued what it holds), even while
`intDeltaCutOff` is 0, while an `Objective` of a sub-`Block` that is not an
`FRealObjective` with a
`LinearFunction` turns the test off. The intended use is a B&B within a
Lagrangian relaxation, where only the costs of the sub-problem change between
two solves of a retained tree (`intReoptimize` of `BranchAndXSolver`); hence,
it is off by default.

`LagrangianDualRelaxationSolverML` is in the library
`SMS++::LagrangianDualSolverML`, built only if Torch is found, and it adds
`intBranchStrategy` = `eOnline`. In the first `intLearnNodes` nodes it
branches by strong branching, keeping the features of their candidates and
their scores. Then it fits on those data the perceptron of `eLearned`, with
`intHidden` hidden units, by `intTrainEpochs` epochs of Adam ([Kingma and
Ba 2015](Z-bibliography.md#ref-kingma2015)) with step
`dblLearnRate` on the listwise loss of [Cao et al.
2007](Z-bibliography.md#ref-cao2007), and from then on it branches on the
candidate that the model scores best. Both the data and the model are kept in
the `GlobalInformation`; thus, all the solvers of a search (e.g., those of the
workers of a parallel exploration) gather their data together and use the same
model, which the first of them to reach `intLearnNodes` nodes fits, while a
solver with no `GlobalInformation` keeps its own. Once fitted, the model can
be written to `strOnlineModel`, and used by `eLearned` in another run.

### The `:MILPSolver`s

Every engine of the `MILPSolver` module (`GRBMILPSolver`, `CPXMILPSolver`,
`HiGHSMILPSolver`, `SCIPMILPSolver`, `DAQPMILPSolver` and the others of
[§6](06-solver.md#ch-6)) derives, since SMS++ 0.9.0, from
`MILPRelaxationSolver`, which makes it a `:RelaxationSolver` and a
`BranchEstimator`: named in the `BlockSolverConfig` of `BranchAndXSolver`,
the engine itself solves the relaxation of each node, with its own
`Modification`s, warm start and parameters. With `intRelaxIntVars` 1 in its
`ComputeConfig` the relaxation is the continuous one, which is the intended
use; with 0 the engine solves each node to optimality, the relaxation being
the problem itself. Nothing of the solve changes, so that an engine that is
not driven as a `:RelaxationSolver` solves as a plain `:MILPSolver`, and an
engine can redefine the methods of the `:RelaxationSolver` with features of
its own (`FASTQPARelaxationSolver` does so with the nodes of the search of
`FASTQPAMILPSolver`). Its `branch()` picks, by the `BranchingRule` of
[§16.11](16-change.md#sec-16-11), an integer variable fractional beyond
`dblIntFeasTol`, and gives two `MILPRelaxationChange`s, i.e.,
`AbstractChange`s that set $x \leq \lfloor v \rfloor$ and $x \geq \lceil v
\rceil$, the nearer side first (`eChgUB` and `eChgLB`, or `eFixX` on a
variable whose type bounds it, a binary one say). As `ChangeSolver::apply()`
allows, `apply()` writes these bounds in the engine only, with no
`Modification` and the `Block` untouched, when the engine can do so
(`MILPSolver::write_col_bounds()`: `GRBMILPSolver`, `CPXMILPSolver`,
`HiGHSMILPSolver`, `SCIPMILPSolver` and the engines that change their data
in place); these bounds are intersected with those of the `Block`, so that a
later `Modification` of a bound keeps the branching, and the undo `Change`
is the one that the `Block` would give. The bounds that a branching reads
are those of the problem of the engine: a `OneVarConstraint` of a `Block`
out of it ([§6](06-solver.md#ch-6)), or relaxed, does not turn a change of
a bound into a fixing, nor does the undo of a branching bring its side
into the column (since SMS++ 0.9.0; before, the undo took the side of the
first `BoxConstraint`, `LBConstraint` or `UBConstraint` of the variable,
whatever its `Block`, and wrote it in the column if tighter, cutting off
the solutions of the rest of the tree). Any other `Change`, and every
`Change` for an engine that cannot write the bounds, is applied to the
`Block`, which sends the engine the `Modification`s: there an integer
variable needs a `BoxConstraint` (with infinite sides, if it has no bound),
or an `LBConstraint` and an `UBConstraint`. The `State` of a node is that of
the engine ([§6](06-solver.md#ch-6)), with the bounds of the branchings,
which `intNodeState` gives back to a node whose father is not the node
evaluated last; strong branching starts each child from the `State` of the
node. A node where every integer variable is within
`dblIntFeasTol` of an integer gives the solution rounded as a true one, and
the bound is that of the engine, i.e., the safe one of `intSafeBound` when
it is finite. At any other node, with `intRoundRelaxation` 1 (the default,
since SMS++ 0.9.0) the solution of a solve that ended with `kOK` is rounded
into a true one: the fractional integer variables go to the nearest integer
within their bounds (those of the branchings included), and the point is
kept if every row is satisfied within `dblFAccSol` (an absolute tolerance)
and its value is not better than the bound of the node; the node is solved
all the same, the rounded point only being an incumbent for
`BranchAndXSolver`. `intRoundRelaxation` 0 turns it off, e.g., when a bound
is already known or the rounding is known to fail on the problem.

With `intRoundRelaxation` 2 (since SMS++ 0.9.0), when the rounding $\tilde{x}$
is not a true solution, `compute()` runs the feasibility pump of [Fischetti
et al. 2005](Z-bibliography.md#ref-fischetti2005), with the objective of
[Achterberg and Berthold 2007](Z-bibliography.md#ref-achterberg2007fp), on
the relaxation of the node. Each iteration solves it with the costs of
$(1 - \alpha) \Delta(x) + \alpha ( \sqrt{|L| + |U| + |G|} / \| c \| )
c^\top x$, where $\Delta(x) = \sum_{j \in L} ( x_j - l_j ) + \sum_{j \in U}
( u_j - x_j ) + \sum_{j \in G} d_j$ is the distance from $\tilde{x}$ of the
integer variables that are at their lower bound $l_j$ (the set $L$), at
their upper one $u_j$ (the set $U$) or strictly within them (the set $G$) in
$\tilde{x}$, $c$ are the costs of the `Objective` as minimized, and $\alpha$
starts at `dblPumpAlpha` and is multiplied by `dblPumpAlphaDecay` at each
iteration. For $j \in G$ the column $d_j \geq 0$ and the rows $x_j - d_j
\leq \tilde{x}_j$ and $- x_j - d_j \leq - \tilde{x}_j$ make $d_j \geq | x_j
- \tilde{x}_j |$; they are columns and rows of the engine that
`MILPRelaxationSolver` reserves for itself when the problem is loaded
(`reserved_slots()`, [§6](06-solver.md#ch-6)), one column and two rows for each
integer variable whose bounds in the `Block` are more than 1 apart, plus
one row for the cutoff, if `intRoundRelaxation` is 2, `intRelaxIntVars` 1,
`intCutSepPar` not set, and the engine can write them
(`can_write_reserved_slots()`). Otherwise, as when `intRoundRelaxation` is set
to 2 after the load (which the log says once) or a dynamic integer variable
finds no free column, an integer variable rounded strictly within its
bounds is out of $\Delta$, and is rounded anew at each iteration. When the
node has a cutoff $\bar{z}$ (`dblUpCutOff`, or `dblLwCutOff` for a
maximization) the row $c^\top x \leq \bar{z} - \gamma - \delta$, with
$\gamma$ the constant of the `Objective` and $\delta$ the accuracy of
`MILPSolver::objective_slack()`, i.e., $\max \{ 10^{-6} \max \{ 1 ,
|\bar{z}| \} , \varepsilon_r |\bar{z}| , \varepsilon_a \}$ with
`dblRelAcc` and `dblAbsAcc`, keeps the pump among the solutions better
than the incumbent, and a solve that it makes empty ends the pump. All of
them are written at each iteration only where they change, and made inert
again (a column fixed at 0 and a row with infinite right-hand side) at the
end of the pump. The solution is rounded
and checked as above, against the bound of the node before the pump; a
rounding that repeats the previous one moves its `intPumpPerturb` components
farthest from the solution by one towards it, one that repeats an older one
(with an $\alpha$ within 0.005 of that of then) restarts from a random
perturbation of fixed seed, and the pump ends at the first true solution or
after `intPumpIter` iterations. The costs are written in the engine only,
with no `Modification` (`MILPSolver::write_obj_coefs()`, which
`GRBMILPSolver`, `CPXMILPSolver`, `HiGHSMILPSolver` and `SCIPMILPSolver`
have), and the solves of the pump have no cutoff but the row above;
afterwards its reserved rows are emptied, and the costs and
the `State` of the engine are given back (`MILPSolver::give_back_obj_coefs()`)
and the relaxation is solved again, warm, so that the bound, the solution,
the duals and the `State` of the node are those of the relaxation. A
`Modification` that comes during the pump, say a change of the costs of the
`Block`, waits in the queue and is applied by that last solve to the costs of
the `Block`, not to those of the pump; the solves of the pump check only the
primal residual of `dblKKTTol`, and the pump does not start if a
`Modification` has come since the solve of the node. The pump and the solve
of the relaxation after it are within the `dblMaxTime` $T$ of `compute()`,
all their solves counting from its start: with $s$ the seconds `compute()`
has taken when the pump starts and $r = \max \{ s , T / 10 \}$, the solves
of the pump are given what is left of $T - r$, the $r$ seconds being kept
for the solve of the relaxation, which starts from its `State`, and the pump
does not start if no more than $r$ seconds are left (since SMS++ 0.9.0;
before, each solve of the pump had the whole of $T$). The pump runs at the
root, or with `intPumpFreq` $k > 0$ at the nodes whose depth is a multiple
of $k$; the depth is carried by the `MILPRelaxationChange`s of `branch()` and
by the undo `Change`s that `apply()` gives of them. Another engine, and an
`Objective` that is not linear, take 2 as 1, which the log says once. The
`get_true_solution_source()` of `MILPRelaxationSolver` (since SMS++ 0.9.0)
tells an integral solution of the relaxation (`eRelaxationSolution`) from
its rounding (`eRoundedSolution`) and from a point of the pump
(`eHeuristicSolution`), which the counts of `get_incumbent_sources()` of
`BranchAndXSolver` ([§16.9](16-change.md#sec-16-9)) are made of; the battery
`batch-pump` of the suite `MILPSolver/ConvexMIQP` of `tests` checks, with
the four engines as the relaxation of `BranchAndXSolver`, that the pump
leaves the optimum as it is, that no true solution comes from the rounding
or the pump with `intRoundRelaxation` 0 nor from the pump with 1, and that
the pump of each engine finds some on equality knapsacks whose rounding
fails. Since the pump runs with the row of the cutoff, it finds only points
better than the incumbent of the moment, which become the incumbent; with
`intMaxSol` > 1 they go to the pool of `BranchAndXSolver`
([§16.8](16-change.md#sec-16-8)) when a better solution replaces them, and
the two rows of `batch-pump` with `intMaxSol` 5 check that every solution of
the pool is feasible on the data of the instance (since SMS++ 0.9.0). The
pump ends at its first true solution, and hence it gives one point per node.

### `SATSolver`

The `SATSolver`s of `SATBlock` (one per SAT solver, CaDiCaL and
MiniSat) are `:RelaxationSolver`s as well, and they apply the
`SATBlockChange`s to the `Block`. A node is a set of fixed variables, which
the SAT solver sees as assumptions; hence, the cores found below a node keep
holding while its fixings are there. With `intMaxIter` set, the weighted
MaxSAT algorithm stops after that many calls of the SAT solver in its main
loop, but in a node whose variables are all fixed, and its relaxation is that
of the cores found so far. Then `compute()` returns `kOK`, with `get_lb()`
that bound and `get_ub()` the value of the best solution found, and the node
is closed when the two meet. Its `branch()` fixes the unfixed variable that
appears in the most soft assumptions of the cores, the first child taking the
value it has in the best solution found. If `strBranchRule` names a
`SATBranchRule` (which reads the file `strBranchRuleFile`), this rule chooses
first; an unknown name of `strBranchRule` is an error.

### `PlanningRelaxationSolver`

The `PlanningRelaxationSolver` of `PlanningBlock` (since SMS++ 0.9.0) makes
`BranchAndXSolver` enumerate the plans of a classical planning task by their
prefixes, i.e., as a best-first search over the states does. A node is a
prefix of cost $g$, and the `PlanningBlock` holds the state it reaches as its
initial state: the `PlanningStepChange` of a child applies one operator to
it, by the change of the initial state that the operator makes, and its undo
restores the old values; the solver reads the operator off the `Change` to
keep the prefix and $g$. The bound of a node is $g + h( s )$, with
$h( s )$ the lower bound of an inner `:Solver` of the `PlanningBlock` from
the state $s$ (the `BlockSolverConfig` of the file `str_PRS_BSCfg`, in
additive mode, since the `PlanningRelaxationSolver` is registered to the same
`PlanningBlock`), e.g., the linear program of the optimal cost partitioning
over the groups of variables, which the change of the initial state lets
reoptimize from one node to the next; with no `str_PRS_BSCfg`, $h = 0$. A
node whose state agrees with the goal is solved, with the plan of cost $g$,
and one is empty when no operator applies to its state, when the inner
`:Solver` finds no plan from it or, with `intPRSTransp` set, when a cheaper
prefix has reached the same state before, which prunes the duplicates of the
graph of the states as the closed list of A* does (the table being that of
one solver, i.e., of one worker of a parallel exploration, and emptied when
the goal, the costs, the available operators or the budgets change other
than by a step, since the cost of a state then changes too; with finite
budgets of the operators, a state is the initial state together with the
budgets left). Such a node is only dominated under the current costs, not
empty, and therefore it is pruned only while `LocalFixingAllowed` is true,
i.e., not when the tree is retained across changes of the data. An empty
node returns `kInfeasible` with the lower bound $+\infty$, by which
`BranchAndXSolver` fences it, since a `kInfeasible` with no bound proves
nothing ([§16.7](16-change.md#sec-16-7)). Its
`branch()` gives a child per available operator that applies to the state,
and whose budget is not 0, so that the children partition the plans with
the prefix; the `PlanningStepChange` of a child takes 1 from the finite
budget of its operator, and its undo gives it back (since SMS++ 0.9.0),
adding 1 to the budget as it is then: a budget changed from outside
between a step and its undo (finite to $+\infty$ or back) is not
tracked, which `BranchAndXSolver` never does. The battery of
`tests/PlanningBlock` runs `BranchAndXSolver` over it, best-first,
depth-first and depth-first on two workers, against `PlanningSearchSolver`.

### `FASTQPARelaxationSolver`

The `FASTQPARelaxationSolver` of `MILPSolver` (since SMS++ 0.9.0) is a
`FASTQPAMILPSolver` ([§6](06-solver.md#ch-6)) that gives `BranchAndXSolver`
the nodes of its tree one at a time, so that the problem, the shift of a
singular Hessian, the order $x_0 , \ldots , x_{n_1 - 1}$ in which the
integer variables are fixed and the parameters are those of
`FASTQPAMILPSolver`. A node fixes $x_0 , \ldots , x_{d-1}$, and it either
leaves $x_d$ free, as the root does, or restricts it to a side, i.e., an
interval $[ a , b ]$ of integer values (an end possibly infinite) on one side
of the value $v_d$ that $x_d$ has in the relaxation of the node that has
generated it; `compute()` evaluates a side at its value $r$ closest to $v_d$
($r = b$ below $v_d$, $r = a$ above it), and since the value of the shifted
relaxation is convex in $x_d$, the bound of $r$ that keeps the constant of
the shift of $x_d$ bounds the whole side. Then `branch()` gives, in this
order, the side of $x_{d+1}$ closer to $v_{d+1}$ and the farther one, each a
`GroupChange` of the `eFixX` of $x_d = r$ and of the `eChgUB` or `eChgLB` of
$x_{d+1}$, and the rest of the side ($[ a , r - 1 ]$ or $[ r + 1 , b ]$, an
`eChgUB` or `eChgLB` of $x_d$), which is left out, as are the children of a
point whose bound reaches the incumbent, only when
`GlobalInformation::str_LocalFixingAllowed` is true; hence, each node of
`BranchAndXSolver` is a node of `FASTQPAMILPSolver`, and with the lazy
protocol and the depth-first exploration the two trees differ only in the
order in which the two sides of a variable are explored. The `Change`s are
applied to the solver and never to the `Block` (the undo of a bound carries
the kind of the side after the old bound), and the order is a contract:
`apply()` throws `std::invalid_argument` on a fixing or a bound of an integer
variable other than the next one, on an unfixing other than of the last one
fixed and on a bound of a continuous variable. The dual of a child starts
from the multipliers of its father, which the solver keeps along the path
and which a `FASTQPARelaxationSolverState` gives back when the exploration
jumps (`intNodeState`), the incumbent is the cutoff that `BranchAndXSolver`
sets before each evaluation, and the data of every depth, which do not
depend on the fixings, are shared by all the solvers of a parallel
exploration on the same problem in the
`Collection< std::shared_ptr< const FQDepthData > >` of name
`FASTQPARelaxationSolver::str_FQDepthData` of the `GlobalInformation`, under
a key computed from what they depend on.

<span id="tab-16-4"></span>**Table 16.4.** The `:RelaxationSolver`s of the
catalog and their parameters, with their defaults.

| `:RelaxationSolver` | Parameter | Default |
|---|---|---|
| `GreedyRelaxationBinaryKnapsackSolver` | `intIncremental` | 0 |
| `LagrangianDualRelaxationSolver` | `intApplyStrategy` | `eMaster` (0); `eSubproblem` (1) |
| | `intBranchStrategy` | `eMostFractional` (0); `eStrongBranching` (1), `eLearned` (2), `eOnline` (3) |
| | `intStrongCands` | 10 |
| | `intBranchEstimate` | 0 |
| | `intHeurFreq` | 1 |
| | `intDeltaCutOff` | 0 |
| | `strStrongLog`, `strBranchModel`, `strEstimateModel` | `""` |
| | `strNodeISCfg` | `""` (the same `ComputeConfig` at every node) |
| | `vstrBranchGroups` | empty (all the groups) |
| `LagrangianDualRelaxationSolverML` | `intLearnNodes`, `intTrainEpochs`, `intHidden`, `intLearnSeed` | 20, 300, 16, 0 |
| | `dblLearnRate` | $10^{-2}$ |
| | `strOnlineModel` | `""` |
| `:MILPSolver` (`MILPRelaxationSolver`) | `intBranchStrategy` | `eMostFractional` (0); `eStrongBranching` (1), `eLearned` (2) |
| | `intStrongCands` | 10 |
| | `intBranchEstimate` | 0 |
| | `intRoundRelaxation` | 1; 0 (none), 2 (the feasibility pump, since SMS++ 0.9.0) |
| | `intPumpIter`, `intPumpFreq`, `intPumpPerturb` | 50, 0 (the root only), 10 |
| | `dblPumpAlpha`, `dblPumpAlphaDecay` | 1, 0.9 |
| | `strStrongLog`, `strBranchModel`, `strEstimateModel` | `""` |
| `SATSolver` | `strBranchRule`, `strBranchRuleFile` | `""` |
| `PlanningRelaxationSolver` | `intPRSTransp` | 0 |
| | `str_PRS_BSCfg` | `""` ($h = 0$) |
| `FASTQPARelaxationSolver` | those of `FASTQPAMILPSolver` | as in `FASTQPAMILPSolver` |

## 16.13 Notes and references {#sec-16-13}

The B&X of `BranchAndXSolver` is a branch-and-bound in the sense of the
classical survey [Lawler and Wood 1966](Z-bibliography.md#ref-lawler1966),
and we refer to [Morrison et al. 2016](Z-bibliography.md#ref-morrison2016)
for a survey of the strategies of search, branching and pruning that it
offers. In `BranchAndXSolver`, however, the relaxation, the branching and the
tightenings are left to the `:RelaxationSolver`s, which communicate with the
driver only through `Change`s and a `GlobalInformation`. For the parallel
exploration we follow the synthesis of [Gendron and Crainic
1994](Z-bibliography.md#ref-gendron1994), and its workers claim the subtrees
in the order that [Archibald et al.
2018](Z-bibliography.md#ref-archibald2018) show to give replicable runs. As
for the relaxations, the continuous relaxation of the knapsack problem is due
to [Dantzig 1957](Z-bibliography.md#ref-dantzig1957), and the reduced-cost
pegging of [Proposition 16.4](16-change.md#prop-16-4) is described in
[Martello and Toth 1990](Z-bibliography.md#ref-martello1990). Pseudocosts
and the best-estimate search come from [Bénichou et al.
1971](Z-bibliography.md#ref-benichou1971), strong branching is studied in
[Achterberg et al. 2005](Z-bibliography.md#ref-achterberg2005), and the
product score of its candidates comes from [Achterberg
2007](Z-bibliography.md#ref-achterberg2007). Learning a branching rule from
the data of strong branching is proposed in [Khalil et al.
2016](Z-bibliography.md#ref-khalil2016), and the listwise loss used to fit it
online in [Cao et al. 2007](Z-bibliography.md#ref-cao2007). The feasibility
pump of `MILPRelaxationSolver` is that of [Fischetti et al.
2005](Z-bibliography.md#ref-fischetti2005), with the objective of
[Achterberg and Berthold 2007](Z-bibliography.md#ref-achterberg2007fp).
Finally, the convexification argument behind [Proposition
16.5](16-change.md#prop-16-5) is that of [Geoffrion
1974](Z-bibliography.md#ref-geoffrion1974).
