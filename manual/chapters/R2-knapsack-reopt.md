# Recipe R2: reoptimizing a Binary Knapsack {#rec-R2}

[Source: [`tests/BinaryKnapsackBlock/test.cpp`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/test.cpp),
[`BinaryKnapsackBlock/include/BinaryKnapsackBlock.h`](https://gitlab.com/smspp/binaryknapsackblock/-/blob/develop/include/BinaryKnapsackBlock.h),
[`DPBinaryKnapsackSolver.h`](https://gitlab.com/smspp/binaryknapsackblock/-/blob/develop/include/DPBinaryKnapsackSolver.h)]

We are concerned in this recipe with the smallest illustration of the
reoptimization theme of SMS++ (Chapters [8](08-modification-janus.md#ch-8)
and [13](13-function-family.md#ch-13)): a Binary Knapsack is solved by the
specialized `DPBinaryKnapsackSolver`, then its data are changed
*incrementally* and it is solved again. In the second solve, the `:Solver`
restarts its dynamic program from a stored intermediate state rather than
from the beginning.
The tester of `BinaryKnapsackBlock`
exercises the same `chg_*()` paths, and compares the results of all the
`:Solver`s that its `BlockSolverConfig` attaches (the exact ones must agree
on the optimal value, the relaxations must bracket it). After the concepts
used, we give the code, state the dynamic program and prove that its restart
is exact, comment the code, show the expected output and discuss a few
variations.

## Concepts used

- the construction of a `Block` and `load()`
  ([Chapter 4](04-block.md#ch-4));
- a *native* specialized `Solver` ([Chapter 6](06-solver.md#ch-6));
- the `Modification` of a physical `chg_*()` change
  ([Chapter 8](08-modification-janus.md#ch-8));
- reoptimization, and what a `Solver` may reuse across a change
  ([Chapter 13](13-function-family.md#ch-13));
- (variation) the `Change` family ([Chapter 16](16-change.md#ch-16)).

## The code

```cpp
// 4 items, capacity 5; the weights must be integer for the DP Solver
BinaryKnapsackBlock bkb;
const std::vector< double > W = { 2.0 , 3.0 , 4.0 , 1.0 };  // weights
const std::vector< double > P = { 3.0 , 4.0 , 5.0 , 1.0 };  // profits
bkb.load( 4 , /* capacity = */ 5.0 , W , P );  // maximization by default
bkb.generate_objective();  // what get_objective_value() computes

Solver * solver = Solver::new_Solver( "DPBinaryKnapsackSolver" );
solver->set_par( DPBinaryKnapsackSolver::dblReopt , 1.0 );  // keep all slices
bkb.register_Solver( solver );

auto solve_and_report = [ & ]() {
 if( solver->compute() != Solver::kOK ) {
  std::cout << "not solved\n";
  return;
  }
 solver->get_var_solution();  // write x in the Block
 std::cout << "objective = " << bkb.get_objective_value() << " ; x = (";
 for( BinaryKnapsackBlock::Index i = 0 ; i < bkb.get_NItems() ; ++i )
  std::cout << ( i ? "," : "" ) << bkb.get_x( i );
 std::cout << ")\n";
 };

solve_and_report();                       // first solve
bkb.chg_profit( 8.0 , /* item = */ 2 );   // physical change: a Modification
solve_and_report();                       // reoptimization

bkb.unregister_Solver( solver , /* deleteold = */ true );
```

## The dynamic program and its restart

The `DPBinaryKnapsackSolver` first sets the items whose value is decided a
priori, i.e., those fixed by the user, those with a nonnegative weight and a
nonpositive profit, those with a nonpositive weight and a nonnegative
profit, and the integer ones heavier than the capacity that remains. Also, it
turns the items with negative weight and profit into items with positive
ones. It then has $N$ items of integer weights $w_i \ge 0$ and profits
$p_i$, some of them marked as preprocessed, and a residual capacity $C$,
rounded down to an integer. The *slice* $L_i$ is the vector, indexed by the
weights $j = 0, \ldots, C$, whose entry $L_i(j)$ is the largest profit of a
subset of weight exactly $j$ of the integer items $0, \ldots, i - 1$ that
are not preprocessed ($-\infty$ if there is none). Thus, $L_0(0) = 0$ and
$L_0(j) = -\infty$ for $j > 0$, and the optimal value of the integer part is
$\max \{ L_N(j) : j \le C \}$. The parameter `dblReopt`
$\rho \in [0, 1]$ decides which slices are stored: with
$k = \lfloor \rho \log_2 N \rfloor$ and the step
$s = \lfloor N / 2^k \rfloor$, those of index multiple of $s$, and $L_N$.

<span id="alg-R2-1"></span>**Algorithm R2.1** (dynamic program with stored
slices).

```text
 1  procedure DP-KNAPSACK(i₀)        ▷ i₀ = 0 at the first call
 2     k ← ⌊ρ · log₂ N⌋;  s ← ⌊N / 2^k⌋
 3     r ← ⌊i₀ / s⌋ · s
 4     L ← the stored slice L_r, truncated to the weights 0, …, C
 5     for i = r, …, N − 1 do
 6        if i is a multiple of s then store L as L_i
 7        if item i is preprocessed or continuous then continue
 8        for j = 0, …, C do
 9           L′(j) ← max{ L(j) , L(j − wᵢ) + pᵢ }   ▷ second term if j ≥ wᵢ
10        L ← L′
11     store L as L_N
12     return max{ L(j) : 0 ≤ j ≤ C }
```

Algorithm R2.1 is implemented by `compute()` in
[`DPBinaryKnapsackSolver.cpp`](https://gitlab.com/smspp/binaryknapsackblock/-/blob/develop/src/DPBinaryKnapsackSolver.cpp),
with `process_outstanding_Modification()` (lines 2-3), `preprocessing()` (line
4) and `dynamic_programming()` (lines 5-11). The latter also records at line
9 which term gives the maximum, so as to rebuild the optimal solution
backwards from $L_N$; this record takes one bit per entry (since SMS++ 0.9.0;
before, one byte), and with $N + 1$ rows of up to $C + 1$ entries it is most
of the memory of the Solver. Then, `compute()` adds to the value the profit
of the items preprocessed at 1, and fills the continuous items, if any, by a
greedy algorithm on the capacity left by each entry of $L_N$. The index
$i_0$, i.e., the first item whose data the pending `Modification`s change, is
set to 0 by a larger capacity, an item no longer fixed, a change of the
integrality and a change of the sense of the objective; furthermore,
`preprocessing()` sets it to 0 whenever the residual capacity (the capacity
minus the weights of the items fixed, or preprocessed, to 1) is larger than
that of the stored slices, whatever made it grow (e.g., a lighter item fixed
or preprocessed to 1), so that the hypothesis $C' \le C$ of [Lemma
R2.1](R2-knapsack-reopt.md#lem-R2-1) is checked on its actual value (since
SMS++ 0.9.0; before, $i_0$ was set to 0 by a smaller weight given by range,
and only by a smaller negative one given by subset, and a positive weight
made smaller by subset could make the restart inexact). It is set to $N$
by a capacity that does not grow, with no other change; the recursion then
restarts from the stored slice of index $\lfloor N / s \rfloor s$, which is
$L_N$ itself when $s$ divides $N$ (as with `dblReopt` 0 or 1). As we now
show, the restart at line 3 is exact whenever the residual capacity does not
grow.

<span id="lem-R2-1"></span>**Lemma R2.1.** *Let a change of the data leave
unchanged the weight, the profit, the fixing and the integrality of the items
$0, \ldots, i_0 - 1$ and the sense of the objective, and let the residual
capacity go from $C$ to $C' \le C$. Then, for every $i \le i_0$, the slice
$L'_i$ of the changed problem coincides with the slice $L_i$ of the previous
one on the weights $0, \ldots, C'$. Hence, [Algorithm
R2.1](R2-knapsack-reopt.md#alg-R2-1) started from a stored slice of index $r
\le i_0$ ends with the same slice $L'_N$, and the same optimal value, as when
started from $r = 0$.*

*Proof.* By induction on $i$, the case $i = 0$ is trivial. Let
$L'_i(j) = L_i(j)$ for $j \le C'$, and $i < i_0$. Whether item $i$ is
preprocessed depends on its own weight, profit, fixing and integrality, which
are unchanged, and on the residual capacity only through the test $w_i > C$.
If item $i$ is processed in both problems, then by line 9 the entry
$L'_{i+1}(j)$ with $j \le C'$ depends only on $w_i$, $p_i$ and the entries of
$L'_i$ at $j$ and $j - w_i$, both at most $C'$, and therefore it equals
$L_{i+1}(j)$. If it is preprocessed in both, both slices are copied. If it is
processed in the previous problem and preprocessed in the changed one, i.e.,
$C' < w_i \le C$, then the second term of line 9 concerns only the weights $j
\ge w_i > C'$; hence, $L_{i+1} = L_i$ on the weights up to $C'$, as is
$L'_{i+1} = L'_i$. The converse case would require $w_i \le C' \le C < w_i$.
For the second part, the iterations from $r$ to $N$ depend only on the data
and on the entries of $L'_r$ at the weights up to $C'$, which by the first
part are those of the stored $L_r$ truncated at line 4. $\square$

The same argument applies to the implementation, which at line 8 also skips
the weights whose entry is not larger than that of a smaller weight (such an
entry cannot lead to a better solution); indeed, the entry of $L'$ at $j$
still depends only on the entries of $L$ at the weights up to $j$. Note that
[Lemma R2.1](R2-knapsack-reopt.md#lem-R2-1) does not necessarily hold if the
residual capacity grows, since the items that were preprocessed as too heavy
may then enter the slices before $i_0$; this is why $i_0$ is then set to 0.

The parameter `intBoundPrune` (since SMS++ 0.9.0, 0 by default) turns
[Algorithm R2.1](R2-knapsack-reopt.md#alg-R2-1) into a branch-and-bound on
the states of the table. If it is nonzero, an entry $L_i(j)$ is not expanded
when $L_i(j) + U_i(C - j)$ is below the value of the best solution found so
far (up to a tolerance for the rounding), $U_i(c)$ being the Dantzig bound of
the items still to be decided with capacity $c$, i.e., the value of the
continuous relaxation of their knapsack. Since any completion of the entry is
feasible for that relaxation, no entry on an optimal path is pruned, and the
optimal value and the solution are those of the full table. However, a
pruned column is not one of the full table, and therefore no slice is stored:
a solve after one with `intBoundPrune` restarts from the first item, whatever
the value of `dblReopt`.

The core enumeration of `CoreDPBinaryKnapsackSolver` has three further
options (since SMS++ 0.9.0), all of them off by default, in which case the
run is the one described above. With `intMaxSol` larger than 1, the solver
keeps a pool of solutions, which `new_var_solution()` moves through: in the
pure 0-1 case it is filled with the packings that the solve meets (each
incumbent replaced, the solution of the small core, the previous solution
repaired), the first being optimal and the others feasible, distinct and of
non-increasing value, and the solutions of the last pool that are still
feasible after a change of the data are priced again and offered to the next
solve. With `intUseCutOff`, bit 0 floors the incumbent at the cutoff on the
side of the bounds and returns `kCutOff` if no solution beats it, while bit 1
stops the enumeration as soon as the incumbent reaches the cutoff on the side
of the solutions. Finally, `dblDomEps` and `dblDomAcc`, with the names and
the meaning that they have in the dynamic programs of `UCBlock`, give an error
that the solve may make, spent either in widening the cuts of the enumeration
or (with `intEpsDomination`) half of it in an eps-dominance of the merge;
`get_ub()` - `get_lb()` then reports the error actually made, which may be
much smaller than the one allowed. Inside a `LagrangianDualSolver` these are
the cutoffs, the accuracy and the several solutions that the bundle asks for
(cf. `set_value_estimate()` and `intTrgtMng` in
[Chapter 19](19-nondifferentiable.md#ch-19)).

## Walk-through

- `load( 4 , 5.0 , W , P )` sets the physical data of the knapsack,
  all the items being binary since the integrality vector is omitted;
  the default sense is maximization (`set_objective_sense( false )`
  would switch it to minimization). The `DPBinaryKnapsackSolver`
  requires the *weights* to be integer (they are), while the capacity
  and the profits may be real.
- `DPBinaryKnapsackSolver`, created through the factory
  ([§6.9](06-solver.md#sec-6-9)), is a *native* specialized `:Solver`
  ([Chapter 6](06-solver.md#ch-6)), i.e., [Algorithm
  R2.1](R2-knapsack-reopt.md#alg-R2-1) with no external dependency. It reads
  the physical representation, and therefore, as in [Recipe
  R1](R1-mcf.md#rec-R1), it needs no abstract representation to solve. The
  solution that `get_var_solution()` writes goes into the `ColVariable`s of
  the `Block`, which `load()` constructs. Instead, `get_objective_value()`
  computes the `Objective` of the `Block`, which has to be generated: without
  `generate_objective()` it returns $+\infty$, while `get_x( i )` works in any
  case.
- `chg_profit( 8.0 , 2 )` changes the profit of item 2 in the physical
  representation and issues a `BinaryKnapsackBlockRngdMod` on the range of
  that item (cf. [Chapter 8](08-modification-janus.md#ch-8)), which the
  registered `:Solver` receives in its list of pending `Modification`s.
- The second `compute()` processes that `Modification`, which gives $i_0 = 2$
  in [Algorithm R2.1](R2-knapsack-reopt.md#alg-R2-1). With `dblReopt` 1, as
  set above, $s = 1$ and the recursion restarts from the slice of item 2,
  while with the default `dblReopt` 0 only $L_0$ and $L_N$ are stored, $s =
  N$, and it restarts from the first item. In either case the result is the
  same ([Lemma R2.1](R2-knapsack-reopt.md#lem-R2-1)), and only the work
  differs. The parameter is set here with `set_par()` to keep the recipe
  self-contained, while a tool or a test reads it from the `ComputeConfig` of
  a configuration file ([Chapter 11](11-configuration.md#ch-11)). At a larger
  scale, the same reuse of a previous computation lets a `BundleSolver` keep
  its bundle across changes of an inner `Block` ([Chapter
  13](13-function-family.md#ch-13), [Recipe R4](R4-cfl-lagrangian.md#rec-R4)).

## Expected output

With weights (2, 3, 4, 1), profits (3, 4, 5, 1) and capacity 5, the
feasible subsets with at least two items are {0, 1} (weight 5, profit
7), {0, 3} (weight 3, profit 4), {1, 3} (weight 4, profit 5) and
{2, 3} (weight 5, profit 6), and no single item has a profit above 5;
hence, the first optimum is {0, 1}, of value 7. After the profit of
item 2 is raised to 8, {2, 3} has profit 9 and {2} has profit 8, while
the other subsets are unchanged, and the optimum becomes {2, 3}, of
value 9:

```
objective = 7 ; x = (1,1,0,0)
objective = 9 ; x = (0,0,1,1)
```

## Variations

*Several items at once, by range or subset.*
`chg_profits( MF_dbl_sp , Range )` and
`chg_profits( MF_dbl_sp , Subset && , bool )` (and the analogous
`chg_weights()`) change a contiguous interval or an arbitrary subset of
items in one call, issuing a single
`Rngd` / `Sbst` `Modification` that the solver can react to as a
unit ([Chapter 8](08-modification-janus.md#ch-8)), and
`chg_capacity( NC )` changes the capacity of the knapsack.

*The change as a `Change`.* Since `BinaryKnapsackBlock` provides a family
of `Change`s ([Chapter 16](16-change.md#ch-16)), the same edit can be
expressed as a `BinaryKnapsackBlockRngdChange`, `apply()`-ed with
`doUndo = true` to obtain the inverse; the changed `Block` can then be
explored, and the change rolled back with the returned UndoChange
([Lemma 16.1](16-change.md#lem-16-1)). This is the right tool when the edit
must be serialized, transmitted or undone, while for an ordinary in-process
re-solve the `chg_*()` path above is simpler.

*The data changed by name, through the methods factory.*
`BinaryKnapsackBlock` registers `chg_weights`, `chg_profits` and
`chg_capacity` in the methods factory
([Chapter 15](15-methods-factory.md#ch-15)), so the same edit made above
through the concrete type can also be issued by *string name* on a base
`Block *`:

```cpp
 auto fun = Block::get_method_fs( "BinaryKnapsackBlock::chg_profits" ,
                                  Block::MS_sp_dbl_rngd::args() );
 const std::vector< double > profit = { 8.0 };
 std::invoke( * fun , & bkb , Block::MF_dbl_sp( profit ) ,
              Block::Range( 2 , 3 ) , eModBlck , eModBlck );
```

In the same way, type-agnostic machinery (e.g., the `DataMapping`s of a
`StochasticBlock`, or a meta-configuration driver) changes the data of a
`BinaryKnapsackBlock` with no compile-time dependency on its type.

*The core dynamic program and its reoptimization.* The same re-solves
can be left to `CoreDPBinaryKnapsackSolver`, which does not fill the
table of `DPBinaryKnapsackSolver`. With the items ordered by
non-increasing efficiency $e_i = p_i / w_i$, it starts from the break
solution $\bar{x}$, which takes them in this order up to the first one,
$b$, that does not fit. As in the MINKNAP algorithm of [Pisinger
1997](Z-bibliography.md#ref-pisinger1997), only the deviations from
$\bar{x}$ are then enumerated (items $i < b$ removed, items $i \geq b$
added), and only the states $(p, w)$ that no other state dominates are
kept. Its memory is therefore that of the states instead of the $O(nC)$
of the table, which makes the Solver usable when $C$ is large. A state is
pruned by the continuous bound of [Dantzig
1957](Z-bibliography.md#ref-dantzig1957). The enumeration stops when the
incumbent reaches the bound $U_2$ of [Martello and Toth
1977](Z-bibliography.md#ref-martello1977) (the larger of the two
continuous bounds with $x_b = 0$ and with $x_b = 1$) or, once the states
are more than `intSurrTrigger` (2000 by default), the surrogate bound of
COMBO ([Martello et al. 1999](Z-bibliography.md#ref-martello1999)), i.e.,
for an integer multiplier $s$ of the right sign,
$$\max \Big\{ \sum_i p_i x_i \;:\; \sum_i (w_i + s) x_i \leq C + s k
\,,\; x \in [0, 1]^n \Big\}$$
minimized over $s$. This relaxes the capacity together with a
cardinality constraint $\sum_i x_i = k$, and it is used only when the
number of items of an improving solution can take one of two values only.
With `intSurrogate` 1 the surrogate problem only gives a bound, while
with the default 2 it is also solved exactly by the same enumeration, and
its optimum may then certify or raise the incumbent. The parameter
`intSurrAdapt` (1 by default) is a bit mask: with bit 0 the search of $s$
first tries the end of its range next to $s = 0$, where the surrogate
problem is the continuous relaxation, and stops there if the gradient points
to that end, while bit 1 (off by default) gives the exact solve a budget of
twice the states generated so far.

All the other components are on by default and exact; hence, they may
change the running time, but not the optimum. First, the classical
reduction (`intReductionFix`) fixes at its value in $\bar{x}$ an item
whose bound $\bar{p} \pm p_i + (C - \bar{w} \mp w_i) e_b$ cannot
beat the incumbent; `intLazyCore` applies it before the enumeration,
and finds $b$ by the quickselect of [Balas and Zemel
1980](Z-bibliography.md#ref-balas1980) instead of sorting the instance.
Then, as in RECORD ([da Silva et al.
2026](Z-bibliography.md#ref-dasilva2026)), `intDominanceFix` fixes the
items that an item already found useless dominates (with the default 2 it
marks them all at once, with 1 it checks each item against the last
useless one). Finally, `intDPExtension` skips an item whose expansion
cannot produce a state, and `intPrimalHeur` runs heuristics during the
enumeration.

Reoptimization is controlled by `intReopt`, which is 0 (i.e., none) by
default. With 1, the previous optimal solution $\bar{x}$, repaired to the
new data, is the first incumbent. With 2, no solve is done when the
changes cannot have made another solution better than $\bar{x}$, i.e.,
when the core is the same, the capacity is not larger, no weight is
smaller, $\bar{x}$ is still feasible, no taken item has less profit and
no other one has more. With 3, the same holds also when some items $k$
changed against $\bar{x}$, provided that for each of them the Lagrangian
bound with the multiplier $\lambda = e_b$ and $x_k = 1 - \bar{x}_k$,
$$\lambda C + (p_k - \lambda w_k)(1 - \bar{x}_k) + \sum_{i \neq k}
\max \{ 0 , p_i - \lambda w_i \} ,$$
cannot beat $\bar{x}$ (since a better solution has to flip one of them).
With 4, the items that fail this test are tried again with the bound
$U_2$, which takes into account that an item as large as the capacity is
either taken whole or not at all, as it happens in the subproblems of the
Lagrangian relaxation of the facility location problems of [Recipe
R4](R4-cfl-lagrangian.md#rec-R4). With 5, the same conditions are checked
on the original items instead of on the core, and therefore the
certificate survives a change of the core (e.g., at the nodes of a
branch-and-bound). These certificates are our construction, each level
adding sufficient conditions for $\bar{x}$ to stay optimal, and only the
pure 0-1 case (no continuous variable) is warm started.
`COMBOBinaryKnapsackSolver` and `RECORDBinaryKnapsackSolver` derive from
`CoreDPBinaryKnapsackSolver` and hand its integer core to COMBO and to
RECORD, with the same `intReopt`.

*A general-purpose MIP solver that keeps its search.* The same re-solves
can also be left to `SCIPMILPSolver`, which sees the knapsack as a
mixed-integer program. With `intReoptimize` 1, its default since SMS++
0.9.0, a change of profits only, or one that only restricts the feasible
region (a smaller capacity, a larger weight, an item fixed), lets SCIP
start the next solve from the leaves of the tree of the previous one
([§6.10](06-solver.md#sec-6-10)), while a larger capacity or a smaller
weight makes it solve the problem from scratch, since a node pruned as
infeasible may then be feasible again. The two rows of
`SCIPMILPSolver` in `BSPar-reopt.txt` of the tests, the one keeping the
search and the one with `intReoptimize` 0, must give the same optimum
after every change.
