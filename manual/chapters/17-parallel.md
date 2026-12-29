# 17. Parallel and asynchronous computation {#ch-17}

[Source: [`SMS++/include/Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h) (locking),
[`ThinComputeInterface.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h) (`compute_async`, `State`),
[`Solver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h); [`BundleSolver/include/ParallelBundleSolver.h`](https://gitlab.com/smspp/bundlesolver/-/blob/develop/include/ParallelBundleSolver.h)]

We are concerned in this chapter with parallel and asynchronous
computation in SMS++, which is designed for *coarse-grained* parallelism:
the unit of concurrent work is the solution of a `Block` (or of a
sub-`Block`), instead of a fine-grained data-parallel loop. We collect the
mechanisms that make such parallelism safe, i.e., the locking of a `Block`,
the asynchronous evaluation and the state of a `Solver`, and we state what
they do not guarantee.

We first describe the locking protocol, prove that it cannot deadlock under
its rule of direction, and discuss the lending of an identity by which a
`:Solver` delegates work on a part of a tree it holds
([§17.1](17-parallel.md#sec-17-1)). Then we give the asynchronous
computation ([§17.2](17-parallel.md#sec-17-2)) and the `State` of a
`:Solver`, with its uses for checkpointing and reoptimization
([§17.3](17-parallel.md#sec-17-3)). A parallel Lagrangian dual of the CFL
illustrates how these pieces combine ([§17.4](17-parallel.md#sec-17-4)),
the other parallel `:Solver`s are listed in
[§17.5](17-parallel.md#sec-17-5), and the idioms follow
([§17.6](17-parallel.md#sec-17-6)); the chapter closes with the `Executor`,
by which the threads of nested parallel parts are split along the tree of
`Block`s ([§17.7](17-parallel.md#sec-17-7)).

## 17.1 Locking a `Block` {#sec-17-1}

Since several threads may read or modify the same `Block` tree, SMS++
provides a locking protocol on `Block`, made of the following methods:

- `bool lock( const void * owner )` acquires an *exclusive* (write) lock on
  behalf of `owner`, which identifies the locking entity (usually the
  `Solver`, whose identity `f_id` is initialized with `this`). The lock is
  *recursive over the tree*: locking a `Block` locks all its sub-`Block`s, in
  a pre-order visit (`lock_sub_block()`), since an entity that holds a `Block`
  must hold all its sub-tree to operate on it safely ([Chapter
  12](12-sub-block.md#ch-12)). It returns `true` at once if `owner` already
  holds the `Block`. It returns `false` if the `Block` is write-locked by
  another owner running in the same thread, or read-locked by the same thread
  (either would otherwise deadlock), and otherwise it sleeps on a mutex until
  the `Block` is free. It also returns `false` if a sub-`Block` cannot be
  locked, in which case the sub-`Block`s it had locked are released. It throws `std::logic_error` for a
  null or reserved `owner`.
- `void unlock( const void * owner )` releases it, and the sub-tree.
- `bool read_lock( void )` and `read_unlock()` acquire and release a *shared*
  (read) lock. Any number of concurrent readers are allowed, as long as no
  writer holds the `Block`.

Besides taking a `std::mutex`, the lock records an *owner*, since the same
entity may need to re-enter a `Block` it already holds (say, a `Solver`
recursing into a sub-`Block`), and a plain mutex would deadlock on re-entry.
By comparing the caller with the recorded owner, `lock()` distinguishes a
`Block` held by another entity from one that the caller already holds. The
thread of the owner is recorded as well, once the sub-`Block`s are locked,
and `unlock()` forgets it, so that a `lock()` or `read_lock()` from the
thread of a former owner, made while a new owner of another thread is still
locking the sub-`Block`s, sleeps on the mutex rather than failing.

Every lock that is taken has to be given back, also when an exception leaves
the code that took it, and the protocol gives no help in this: a `Block`
whose `unlock()` is skipped stays locked forever, and every later `lock()`
by another entity either fails or sleeps for good. The scheme of a lock
taken only when the caller does not hold the `Block` already, and given
back only in that case, is implemented by the class `BlockLock` (since
SMS++ 0.9.0), whose constructor `BlockLock( block , owner , read = false )`
`lock()`s `block` on behalf of `owner` (or `read_lock()`s it) unless
`owner` already owns it, and which gives the lock it has taken back exactly
once, either by an explicit `unlock()` or by its destructor, hence also
when an exception crosses its scope; its `operator bool()` tells whether
the `Block` can be used, and `owns_lock()` whether a lock has still to be
given back. The explicit `unlock()` serves when the `Block` has to be given
back at a precise point, say before a mutex of the caller is released or
before another entity has to lock it in turn
([`Block.h:9002-9110`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L9002-9110)).
Of course, the methods of the protocol themselves give back what they have
taken when they throw (say, a `std::bad_alloc` while the sub-`Block`s are
locked), leaving the `Block` and its sub-tree as they were before the call
(since SMS++ 0.9.0).

A single rule of *direction* is left to the user: an entity that owns a
sub-`Block` never tries to own a `Block` that includes it, and no entity tries
to own two different `Block`s
([`Block.h:1933-1975`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L1933-1975)).
Under this rule the protocol cannot deadlock, as the following lemma
states.

<span id="lem-17-1"></span>**Lemma 17.1.** *Let a finite set of entities each
call `lock()` on one `Block` of the same tree, holding no lock before the call
and keeping the lock, once acquired, only for a finite time. Say that an
entity $e$ waits for an entity $e'$ if $e$ sleeps on a `Block` owned by $e'$.
Then the relation "waits for" has no cycle, and at every moment some entity
that is locking or holding a `Block` is not waiting; hence there is no
deadlock. (The statement concerns `lock()` only; the readers of `read_lock()`
are not covered by it.)*

*Proof.* Let $B_e$ be the `Block` on which $e$ called `lock()`. If $e$ sleeps
on $B_e$, it holds no `Block`, and therefore no entity waits for $e$; such an
$e$ is in no cycle, and it can only be the first element of a chain of waits.
Otherwise, since `lock()` takes a `Block` before its sub-`Block`s and keeps
what it has taken while it sleeps, an entity $e$ that waits for $e'$ owns
$B_e$ and sleeps on a `Block` $C \neq B_e$ of the sub-tree of $B_e$ owned by
$e'$. The entity $e'$ owns $C$ only as a part of its sweep from $B_{e'}$,
hence $C$ is in the sub-tree of $B_{e'}$ too, and the two sub-trees intersect;
therefore one of $B_e$, $B_{e'}$ is an ancestor of the other (or they
coincide). If $B_{e'}$ were an ancestor of $B_e$ or equal to it, then $e'$,
which visits $B_e$ before $C$ in pre-order, would own $B_e$, which is owned by
$e$: a contradiction. Hence $B_{e'}$ is a proper descendant of $B_e$, and
along any chain of the relation, from its second element on, the depth of
$B_e$ strictly increases. A cycle is therefore impossible, and since the tree
has finite depth every chain ends in an entity that does not wait, which
either completes its sweep or fails (returning `false` and releasing what it
holds), and in both cases eventually releases its `Block`s. $\square$

As a consequence, to lock any set of `Block`s safely one locks their nearest
common ancestor. If several entities do so on the same ancestor, they
contend on one `Block`, and one of them succeeds; and since the ancestor is
above all the `Block`s of the set, no entity can own one of them while waiting
for another. We remark that [Lemma 17.1](17-parallel.md#lem-17-1) gives no
guarantee of fairness.

<span id="rem-17-1"></span>**Remark 17.1.** The protocol gives no precedence
to a waiting writer
([`Block.h:2207-2313`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L2207-2313)).
The first `read_lock()` of a `Block` takes its mutex, on which a `lock()` from
another thread then sleeps. A `read_lock()` on a `Block` that is already
read-locked, instead, joins the readers at once without the mutex, since it
only updates the count of the readers of its thread (under a short active wait
on the atomic field that records the owner). Hence, a steady stream of overlapping readers
can, in principle, keep a writer waiting indefinitely. A `read_lock()` on a
`Block` that is write-locked by another thread, finally, sleeps on the mutex,
and once woken up releases it at once and tries again, as `lock()` does when
its attempt fails; the mutex is then taken again only by whoever gets the
`Block` (possibly this same reader, if it is the first one). Before SMS++
0.9.0 the reader tried again holding the mutex, which it then locked a second
time from the same thread, and therefore it could block itself forever.

The immediacy of [Lemma 8.3](08-modification-janus.md#lem-8-3) does not
depend on the locks, but it holds for one thread at a time. A change made by a
thread while another one works on the same `Block` is therefore safe only if
the changer holds the lock of the `Block` (or of an ancestor), which the code
does not take on its behalf.

The queue of the `Modification`s of a `:Solver` is guarded, instead, by an
active lock of its own (a `std::atomic_flag` taken by the scoped `FlagLock`
of `SMSTypedefs.h`, which is given back also when an exception leaves the
critical section), since `add_Modification()` may be called by any thread,
also by one that holds no lock of the `Block`. Hence a `:Solver` that wants
the `Modification`s issued while it does something (say, those of the
`Constraint`s that `generate_dynamic_constraints()` adds) does not compare
the length of the queue before and after, which an `NBModification` (which
clears the queue) followed by as many `Modification`s as there were leaves
unchanged; it marks the back of the queue with `mod_back()`, and then takes
those after the mark with `mods_after()`, in one step under the lock, all of
them if the mark is no longer in the queue (since SMS++ 0.9.0). The list of a
`FakeSolver` is taken in the same way, by the `FlagLock` that
`scoped_lock_Modification_list()` returns (the pair
`lock_Modification_list()` / `unlock_Modification_list()`, which takes the
same `FlagLock` but has to give it back by hand on every way out, is
deprecated). Finally, the prefixes of the names
of the files that `Block`, `Configuration`, `Solution` and `State` read and
write (`set_filename_prefix()`) may be set by a thread while others read them:
each value set is kept, so that the reference returned by
`get_filename_prefix()` stays valid and unchanged afterwards (`FilenamePrefix`,
since SMS++ 0.9.0).

The `:Solver`s registered with a `Block`, and whether anyone listens to it
from an ancestor, may also be changed by a thread while others issue
`Modification`s of the `Block` or of its sons, as the threads of
`BendersDecompositionSolver` do when they register the `:Solver`s of the
recovery with the sub-`Block`s, and as `MasterProblemBlock` does when it
takes in its tree an inner `Block` that its `LagBFunction` still owns. Since
SMS++ 0.9.0 the list of the `:Solver`s is changed, and read by
`add_Modification()` and `concerned()`, under a mutex of the `Block`, under
which the sons are also told whether anyone listens to them, and
`anyone_there()` reads two atomic flags, hence with no lock. The mutex is only
taken from a `Block` to its sons, never upwards, and the only methods of a
`:Solver` called under it are `add_Modification()` (which takes the active
lock of the queue and nothing else) and `concerned_by()`;
`Solver::set_Block()` is called outside it. A `:Solver` that is unregistered
and deleted is deleted once out of the list, so that no other thread passes it
a `Modification` any longer. What the mutex does not decide is which of the
`Modification`s issued while a `:Solver` is being registered reach it: those
issued before the registration completes may or may not, as with any
`Modification` issued while nobody listens.

The netCDF-C library is not thread-safe (up to 4.10 at least, also over a
thread-safe HDF5): two threads that call it at the same time, even on
different files, corrupt its global state. The calls to it are therefore made
under one recursive mutex of the whole program, taken by the scoped `NcLock`
of `SMSnetCDF.h` (since SMS++ 0.9.0), which an `NcMemFile` holds for its
whole life and which the functions of `Block`, `Configuration`, `Solution`,
`State` and `Change` that open a file by its name hold until it is closed.
Hence the `R3Block` copies that `get_R3_Block()` makes through an
`NcMemFile` (say, of the `UnitBlock`s that the threads of a
`BendersDecompositionSolver` give their `:Solver`s to), and the copies of
an `SDDPBlock` that an `SDDPSimulationSolver` reads back from its image, are
read and written one at a time; the rest of the work of the threads goes on
in parallel. A `:Block` or a `:Solver` that opens a netCDF file by itself
where other threads may be at work (say, to load cuts in `compute()`)
declares an `NcLock` before the `netCDF::NcFile`.

### Lending an ID

Suppose that a `:Solver` that has `lock()`-ed a `Block` to perform an atomic
computation *delegates* a part of it to a sub-`Solver`, which works on a part
of the tree (say, a sub-`Block`) and therefore needs to `lock()` it. The
sub-`Block` is *already* locked, as a part of the sub-tree that the outer
`:Solver` holds, and the outer `:Solver` cannot release it either, since
another entity could then grab it before the atomic computation is finished.

This is resolved by letting the outer `:Solver` *lend its identity*
to the inner `:Solver`s, with `ThinComputeInterface::set_id( void * id =
nullptr )`
([`ThinComputeInterface.h:942-1022`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h#L942-1022)),
where `nullptr` ends the lease; the base implementation is empty, as is
appropriate for an object that never changes the `Block`. The inner `:Solver`
then follows the usual pattern: it checks `is_owned_by( me )` with the lent
identity, finds the `Block` already owned, does its work, and does *not*
unlock it, since the lender still assumes it is locked. A `lock()` with the
lent identity would equally return `true` at once, without changing
anything. Hence, the outer `:Solver` can delegate work on a part of the
tree it holds without releasing the lock, and therefore without letting
another entity in before the atomic computation is finished. An entity whose
own identity has been lent passes it on to the `:Solver`s it drives on the
same `Block` with the static `Solver::lend_id( solvers , id )`, which calls
`set_id( id )` of each `:Solver` of a range (and takes the identity back with
`nullptr`): `LagBFunction` and `BendersBFunction` do so with the `:Solver`s of
their inner `Block`, and `BranchAndXSolver` with its relaxation and heuristic
`:Solver`s, which get the identity also when they are created afterwards and
give it back when they are detached (since SMS++ 0.9.0; before,
`BranchAndXSolver` kept its identity to itself, and those of its `:Solver`s
that lock the `Block`, such as `BoxSolver`, found a `Block` owned by its
lender locked by someone else). Since none of their `lock()` changes
anything, `:Solver`s sharing a lent identity must not write the `Block` at
once: with an identity lent, `BranchAndXSolver` computes the `:Solver`s of a
node one at a time, also with `intThreadForDifferentSolvers` > 1. A lending
that lasts only for a piece of code is best made by the scoped
`Solver::LentId( solvers , id )` (or `LentId( solver , id )`), which gives
each `:Solver` back the identity it had when it goes out of scope, also
when an exception leaves, as the `BoxSolver` of `LagBFunction` and of
`LagrangianDualSolver`, `IntegralityBarrierSolver`, `SDDPSimulationSolver`,
`InvestmentFunction` and `BendersDecompositionSolver` do (since SMS++
0.9.0); `CSSCScenarioReductionSolver` does so with the `:Solver` of the
inner `Block` of its scenario applicator, which it `lock()`s while it
writes its data (since SMS++ 0.9.0; before, it wrote the applicator with
no lock).

Of course, the mechanism only solves the *locking* side of delegation. It is
the responsibility of the lending `:Solver` to ensure, by other means,
that the inner `:Solver`s behave, i.e., that they confine themselves to
the part of the tree they were delegated and do not corrupt the
invariants of the outer computation. In particular, the lock no longer
protects the `Block` from concurrent access if the borrower runs in a
different thread from the lender, and any synchronization this
requires is up to the lender.

## 17.2 Asynchronous computation {#sec-17-2}

Any `ThinComputeInterface`, hence any `Solver`, but also any `Function` such
as a `LagBFunction` or a `BendersBFunction`, can be evaluated asynchronously.
In fact, `std::future< int > compute_async( bool changedvars = true )`
launches `compute()` in a separate task (by `std::async`) and returns a `std::future< int >` on which the
caller can later wait for the result
([`ThinComputeInterface.h:1278-1297`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h#L1278-1297)).
Coarse-grained parallel solution can be built on top of this primitive, since
a driver can launch the `compute_async()` of several independent subproblems
and collect their results as the futures resolve. However, the parallel
`:Solver`s of [§17.4](17-parallel.md#sec-17-4) and
[§17.5](17-parallel.md#sec-17-5) manage their threads directly, and among the
objects of the catalog only `C05SumFunction` uses it.

For this to be safe, the `compute()` of a `:Solver` must be
*thread-safe* with respect to the `Block` it solves, and the recursive
locking of [§17.1](17-parallel.md#sec-17-1), including the lent identity,
makes this achievable when a `:Solver` delegates to inner `:Solver`s on
sub-`Block`s.
A const method of a `Function` can be called by several threads at once,
while no one changes the `Function`, only if it changes nothing inside, as
is the case of `LagBFunction::is_active()` (since SMS++ 0.9.0), which with
more than 16 multipliers reads their positions in an index that the
methods changing them keep.

## 17.3 Solver `State` and checkpointing {#sec-17-3}

A `ThinComputeInterface` may expose a
[`State`](https://smspp.gitlab.io/smspp-project/d6/dff/class_s_m_spp__di__unipi__it_1_1_state.html)
object, a snapshot of its internal algorithmic state, through `virtual State *
get_State( void ) const` and `put_State( const State & )` or `put_State( State
&& )`
([`ThinComputeInterface.h:2070-2122`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h#L2070-2122)).
A `State` can be serialized to netCDF, stored, and later restored into a
(compatible) `:Solver`. This serves (at least) three purposes: (i)
*checkpointing*, whereby a long-running solve saves its `State` periodically
and resumes from it after an interruption; (ii) *reoptimization across
invocations or processes*, whereby a `State` captured from one `:Solver`
warm-starts another; and (iii) *restoring the same `:Solver` to an earlier
condition*, when it is invoked under different conditions in an order that is
not topological. The second is mostly of use in the distributed and SDDP
settings, where the same kind of subproblem is solved at many nodes.

The third case typically arises in a branch-and-X search, which solves a node,
jumps to an unrelated part of the tree and only later comes back to one of
the children of the node. In order to resume the children efficiently, one
wants the `:Solver` back in the condition it was in *right after the children
of the node were generated* (e.g., for an LP relaxation `:Solver`, holding
the optimal basis at that node, whence the child is solved by a few
dual-simplex pivots instead of from scratch). This is obtained by capturing
the `State` of the node when it is first solved, and by re-installing it when
a child is visited. A `:Solver` with no meaningful internal state returns
`nullptr` from `get_State()`, and then the mechanism has no cost.

## 17.4 Example: a parallel Lagrangian dual {#sec-17-4}

The knapsack formulation of CFL (Chapters [12](12-sub-block.md#ch-12) and
[14](14-lag-benders-bfunction.md#ch-14)) decomposes into one Lagrangian
knapsack per facility, and therefore evaluating the Lagrangian function at a
vector of multipliers means solving as many knapsacks, which are independent
and can be solved in parallel. This is done by the
[`ParallelBundleSolver`](https://smspp.gitlab.io/smspp-project/df/d0d/_parallel_bundle_solver_8h.html),
the parallel variant of `BundleSolver` ([Chapter
19](19-nondifferentiable.md#ch-19)), which evaluates the `LagBFunction`s of
the facilities concurrently and otherwise drives the bundle method as
`BundleSolver` does. The evaluations run on a fixed set of threads, started
the first time they are needed and kept waiting between one evaluation and the
next, and hence no thread is created per evaluation. Their number is usually
the minimum of the threads that `intMaxThread` allows (the parameter of
`ThinComputeInterface` that `BundleSolver` ignores) and of the hard
components; it reaches the former when the hard components are fewer than the
threads and some of them are groups, whose members are then evaluated on the
same threads ([§17.5](17-parallel.md#sec-17-5)). The order in which the
results are consumed is chosen by `intParFrm`, i.e., the order of completion
(faster, but not reproducible) or a fixed one
([§19.4](19-nondifferentiable.md#sec-19-4)). The linearizations are gathered,
and the master problem is updated, by the thread that drives the method,
which is therefore the sequential part of it. Hence, whatever a component can
do on its own is better done in its `compute()`, as a `BendersBFunction` does
(since SMS++ 0.9.0) with the dual solution of its inner `Block` and the
linearization computed out of it
([§14.3](14-lag-benders-bfunction.md#sec-14-3)).

For the user, switching from the serial to the parallel solution of the
Lagrangian dual is a change of configuration. The `BlockSolverConfig`
([Chapter 11](11-configuration.md#ch-11)) names `ParallelBundleSolver` instead
of `BundleSolver`, and it has to set the number of threads (`intMaxThread`,
which is 1 by default since SMS++ 0.9.0, i.e., a sequential run, and 0 for one
per core). The
decomposition structure ([Chapter 12](12-sub-block.md#ch-12)), the
`LagBFunction`s ([Chapter 14](14-lag-benders-bfunction.md#ch-14)) and the
`compute()` of each of them on a thread of the pool do the rest, and the code
of the user does not change.

## 17.5 Other parallel `Solver`s {#sec-17-5}

The same pattern, i.e., independent subproblems evaluated concurrently by
a `:Solver` that holds their common ancestor, recurs elsewhere. In the
`:Solver`s below the number of threads is given by `intMaxThread`, which all
of them read (since SMS++ 0.9.0) with the convention of the solvers of MILP:
1 by default, i.e., a sequential run, $k > 1$ for at most $k$ threads, the
calling one included, and 0 for one per core. `C05SumFunction`, which is not
a `:Solver`, does not read it, and the number of members it evaluates at once
is set by whoever drives it (`set_members_at_once()`); it passes
`intMaxThread` on to its members, which spend it on themselves when they are
evaluated one at a time and are given 1 each when they are evaluated
together, so that the two levels do not multiply (since SMS++ 0.9.0).

- `BendersDecompositionSolver` ([§14.6](14-lag-benders-bfunction.md#sec-14-6))
  reads `intMaxThread` in both regimes for attaching the `:Solver`s of the
  subproblems when the reformulation is made and for solving the subproblems
  once more at the design of the master in the recovery of `strRecoveryBSC`,
  and in the MILP regime also for evaluating the subproblems of a round,
  each of these loops running on its `Executor`
  ([§17.7](17-parallel.md#sec-17-7)) since SMS++ 0.9.0. In
  the convex regime, the default, the subproblems are evaluated by the master
  `:Solver`, which asks the value functions for their linearizations, and
  hence they are evaluated in parallel only if this is a
  `ParallelBundleSolver` with an `intMaxThread` of its own (with `intParFrm`
  5 it evaluates all of them at each iteration, in a fixed order, as the
  cutting-plane method of Kelley does in `BDSMCfg-Kelley-par.txt` of the
  tests of `TwoStageStochasticBlock`);
- `PrimalProximalHeur` solves the components of its consensus
  recovery in parallel;
- `FrankWolfeSolver` runs the linear minimization oracles of its
  sub-`Block`s, one per sub-`Block`, in parallel on at most as many threads,
  lending its identity to their `:Solver`s
  ([§17.1](17-parallel.md#sec-17-1)), and hence their locks never contend;
  the `Modification`s each of them issues go into a channel of its
  sub-`Block`, opened in the father and shipped after them, since a
  `GroupModification` is not thread-safe
  ([§19.7](19-nondifferentiable.md#sec-19-7));
- `C05SumFunction` ([§13.5](13-function-family.md#sec-13-5)), a `Function`
  instead of a `:Solver`, can evaluate its members in parallel
  (`set_members_at_once()`), possibly on the threads of whoever drives it,
  and `ParallelBundleSolver` evaluates in this way the groups of components
  of `BundleSolver`;
- `BranchAndXSolver` explores the tree with several workers, each on a
  private copy of the `Block`, when it searches depth-first and
  `intMaxThread` is not 1, and with `intTreeExplorer` = `SchemeExplorer`
  (since SMS++ 0.9.0) a parallel branch-and-bound scheme explores it on
  `intMaxThread` workers whatever the strategy. Besides,
  `intThreadForDifferentSolvers` runs the `:Solver`s of one node
  concurrently ([§16.10](16-change.md#sec-16-10));
- `ThermalUnitDPSolver` of UCBlock solves the economic dispatches of the
  different on nodes of its graph, which are independent, on a pool of
  threads that it keeps (an executor). This happens when `intMaxThread` is not 1
  and the horizon has at least `intParMinN` periods (768 by default, while 0
  forces the parallel path on every horizon), with as many threads as
  `intMaxThread` allows (the caller included, and at most one per core). The pool is made at the first
  parallel solve, kept for the following ones and made again only when
  `intMaxThread` changes (since SMS++ 0.9.0, before which the threads were
  FastFlow workers). Also, the graph may be searched by bounds with
  `intBoundPrune` (since SMS++ 0.9.0, 0 by default). With 1 the search stays
  sequential, whereas with 2 the best-first searches that the string
  parameter `strAStarScheme` names, save A* (`"astar"`), expand their nodes
  on the same pool under the same two conditions, and otherwise run as the
  sequential A* (cf. the paragraph on `UCBlock` in
  [§D.2](D-concept-block-map.md#sec-D-2)). We remark that the parameter
  `intBoundPrune` of the `DPBinaryKnapsackSolver` of [Recipe
  R2](R2-knapsack-reopt.md#rec-R2) and of `ThermalUnitExtDPSolver` (both
  since SMS++ 0.9.0, 0 by default in the former and 1 in the latter) only
  distinguishes 0 from nonzero values;
- `NuclearUnitDPSolver` (since SMS++ 0.9.0) is a `ThermalUnitDPSolver`
  (through the mixin `NuclearUnitRules`) and has its parameters, but the
  nodes of its graph carry labels. Instant by instant, it solves in parallel the dispatches of
  the on nodes of that instant that have been reached and are not dominated,
  and then scans them in topological order, which gives the schedule of the
  sequential search.

The threads that these classes start may be more than the process can
create (say, when it is at its limit of threads or of address space, as
happens on a machine under heavy load). Since SMS++ 0.9.0,
`BendersDecompositionSolver`, `PrimalProximalHeur`, `FrankWolfeSolver`,
`BranchAndXSolver` and the parallel build of the inner `Block`s of
`MultiStageStochasticBlock` then run on the threads that could be created,
the calling one included, and `ParallelBundleSolver` runs on the threads of
its pool that could be created, whose number it keeps and asks no more of
until `intMaxThread` is set again, or with none its sequential inner loop,
evaluating the members of its groups one at a time; before, the
`std::system_error` thrown by `std::thread` ended the process. Likewise, an
exception thrown by a member of a `C05SumFunction` evaluated in parallel
reaches the caller only after all the other members that have been started
have ended (since SMS++ 0.9.0), so that none of them is still changing its
`Block` when the caller handles it.

## 17.6 Idioms {#sec-17-6}

*The nearest common ancestor.* To operate atomically on a set of `Block`s, one
locks their nearest common ancestor instead of each of them in turn, which
could deadlock on the ordering; by [Lemma 17.1](17-parallel.md#lem-17-1) this
cannot deadlock against other top-down lockers.

*A lent identity.* When a `:Solver` delegates work on sub-`Block`s, it lends
its identity with `set_id()` instead of inventing a new owner per level, and
this keeps the recursive locks re-entrant.

*Building `Block`s in parallel.* Making the construction of the `Block`s
thread-safe is a duty of the framework, and hence threads that construct,
load or copy different `Block`s at the same time (say, the copies of the
subproblems of a decomposition) should need no locks of the user; a `:Block`
that keeps static data has to guard them likewise. In the core, the data
that the `Block`s share are guarded: the lookups and the loading
of the plugins in the factories ([Lemma
18.2](18-factories-netcdf.md#lem-18-2)), the calls to netCDF
([§17.1](17-parallel.md#sec-17-1)) and the prefix of the names of the files
(`Block::set_filename_prefix()`). The exception is a
registration in the methods factory made at run time, which must not run
concurrently with a lookup ([§15.7](15-methods-factory.md#sec-15-7)); the
same `Block`, instead, is shared among threads only under its lock.

*`get_State()` only for a real state.* A `State` pays off only for a
`:Solver` that benefits from checkpointing or warm-starting, while the others
are usually better left with the default `get_State()`, which returns
`nullptr` ([§17.3](17-parallel.md#sec-17-3)).

*Parallelism and formulation.* Once a parallel `:Solver` is
applicable, selecting it is a change of the `BlockSolverConfig`. Yet,
*whether* it is applicable is decided earlier, before the `:Solver`, by the
formulation chosen for the `:Block` through the `BlockConfig` ([Chapter
11](11-configuration.md#ch-11)), which determines the `:Solver`s that can be
attached to it and hence the parallelism that is available. In CFL, for
instance, only the knapsack formulation exposes the block-diagonal
structure that `LagrangianDualSolver` (and hence `ParallelBundleSolver` on
the dual) requires, while the natural formulation does not, and the Benders
one has a single (transportation) subproblem, i.e., no evaluations to run in
parallel.

## 17.7 Threads split along the tree of `Block`s {#sec-17-7}

Since SMS++ 0.9.0 the threads of the parallel parts of a `:Solver` come
from an `Executor` (in `Executor.h`), which can be split recursively as the
tree of `Block`s is: a `:Solver` that solves its sub-`Block`s in parallel
gives each of their `:Solver`s a share of its own threads, and these may do
the same with theirs, so that the threads of the nested levels do not
multiply. The `Executor` offers three ways of running work, i.e., (i)
`parallel_for( n , f )`, which calls `f( i )` for each `i` in `[0, n)`,
(ii) `run_gang( k , f )`, which calls `f( i , w )` for each `i` in `[0, w)`
with all the `w <= k` calls running at once (for the methods whose calls
wait for each other, as in a barrier), where `w` is the number of threads
that are free at that moment, since a gang never waits for threads, and
(iii) `new_TaskGroup()`, a group of tasks that are added while others run
and waited for one at a time (`wait_any()`), as the subproblems of a
branch-and-bound or of an asynchronous method are. In all three, the first
exception thrown by a call reaches the caller, after the calls that have
started have ended, and the calls that have not started are not made.

`split( q )` gives a child `Executor` with at most `q` threads, and the
calls running in its subtree never exceed them, whatever the children of the
child do; the shares of the children of an `Executor` may add up to more
than its threads, which then bound their sum, so that a child that finds its
siblings idle takes the threads they leave, and the threads of a loop are
given back to the father as its calls end, for the loops started later. The
`Executor` whose loop or group runs the calling thread is
`Executor::current()`, and hence a `:Solver` called inside a parallel part
of another one finds its share there without being told.

A `:Solver` gets its `Executor` by the protected method `executor()`, with
this rule: (i) if a caller has given it one by `set_executor()` (a method
of `ThinComputeInterface`), a share of it; (ii) otherwise, if it runs
inside a parallel part, a share of `Executor::current()`; (iii) otherwise
an `Executor` of its own, kept from one call to the next, of the kind named
by the string parameter `strExecutor` (`"ThreadPool"`, the default, or
`"Sequential"`) and with `max_thread( intMaxThread )` threads. In the
first two cases `intMaxThread` bounds the share, and 0 means no bound,
i.e., the whole `Executor` of the caller; a sequential root (`intMaxThread`
1, the default) gives every level below it a single thread. The
`"ThreadPool"` `Executor` runs on the pool of threads of ADS, which is a
dependency of the core since SMS++ 0.9.0. We remark that the threads of a
solver of MILP are outside the `Executor`, and are bounded by its own
parameters.
