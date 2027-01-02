# Appendix B: writing a new `:Solver` {#app-B}

[Source: [`Solver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h),
[`CDASolver.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/CDASolver.h),
[`ThinComputeInterface.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h),
[`Modification.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Modification.h),
[`SMSFactory.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSFactory.h)]

We are concerned in this appendix with the construction of a new
`:Solver`, on the example of a trivial first-fit greedy heuristic for
the `BinPackingBlock` of [Appendix A](A-writing-block.md#app-A); as
there, the code is a teaching example. The choice
of the base class is discussed in [§B.1](B-writing-solver.md#sec-B-1),
the contract of `compute()` in [§B.2](B-writing-solver.md#sec-B-2) and
the parameters in [§B.3](B-writing-solver.md#sec-B-3). The reaction to
the `Modification`s is the subject of
[§B.4](B-writing-solver.md#sec-B-4), the optional asynchronous
computation and `State` that of [§B.5](B-writing-solver.md#sec-B-5),
and [§B.6](B-writing-solver.md#sec-B-6) puts all this together in the
worked example. The scaffolding of a new `:Solver` module (builds, CI,
tests, boilerplate) comes, as for a `:Block`
([Appendix A](A-writing-block.md#app-A)), from the
[ModuleTemplate](https://gitlab.com/smspp-develop/moduletemplate)
repository. Since the name ends in `Solver`, `./init.sh --name
FirstFitBPSolver` generates a stub `:Solver` (to be replaced by the class of
[§B.6](B-writing-solver.md#sec-B-6)) together with a smoke test
`test/test.cpp` that constructs it by `Solver::new_Solver(
"FirstFitBPSolver" )`. With `--umbrella <path>`, it also puts the module
among the `:Solver`s of the umbrella.

## B.1 `Solver` versus `CDASolver` {#sec-B-1}

The first choice is the base class ([Chapter 6](06-solver.md#ch-6)):

- derive from `Solver` for a `:Solver` that produces *primal*
  solutions only;
- derive from `CDASolver` ("Convex Duality Aware") when the
  `:Solver` also produces *dual* solutions and bounds with an
  associated dual object, as `MCFSolver` and the `MILPSolver` family
  do.

Since a greedy heuristic for Bin Packing produces a feasible assignment and
no dual information, the one of [§B.6](B-writing-solver.md#sec-B-6) derives
from `Solver`.

Where each piece goes follows a few rules. A concept lives in the class
whose concept it is: the "easy" components are a notion of the bundle
method, and hence their parameters are those of `BundleSolver` and not of the
`LagrangianDualSolver` that uses it, while the state that is convenient for
one `:Solver` stays in that `:Solver`. A base class has no case for one of its
derived classes, each of which handles its own peculiarities by answering the
virtual methods of the base (as the back-ends of `MILPSolver` do), so that
the others are not affected. Finally, a `:Solver` that uses an inner
`:Solver` does not know which one it is: it gets it from a
`BlockSolverConfig` or from the factory ([§6.9](06-solver.md#sec-6-9)), and a
default exists only in the configuration files of the tests and of the
tools.

## B.2 The `compute()` contract {#sec-B-2}

`compute( bool changedvars )` is the main method of a `:Solver` ([Chapter
6](06-solver.md#ch-6), [§6.3](06-solver.md#sec-6-3)). Its obligations are
the following:

- run the algorithm and return a `sol_type`. An *exact* solver returns
  `kOK`, `kUnbounded` or `kInfeasible` when it concludes; a stop on a
  resource limit returns `kStopTime` or `kStopIter`, and a stop at one
  of the cutoffs (`dblUpCutOff`, `dblLwCutOff`) returns `kCutOff`;
  errors return a value $\ge$ `kError` ([§6.3](06-solver.md#sec-6-3)).
  A *heuristic* that finds a feasible solution but cannot prove its
  optimality returns `kLowPrecision`, which lies *above* `kError`
  (`kError + 2`); hence, a caller that takes any code $\ge$ `kError` as a
  failure has to test this one apart, since at least one solution has
  been found.
- honor `changedvars` ([§6.1](06-solver.md#sec-6-1)): with `false`, the caller
  guarantees that the relevant `Variable` values are unchanged since the last
  call, and the `:Solver` may resume; with `true` it must assume that they may
  have changed (a one-shot heuristic can simply ignore the hint and
  recompute).
- if it uses the estimate of the optimal value of `set_value_estimate()`
  ([§6.4](06-solver.md#sec-6-4)), redefine `set_value_estimate()` to keep
  only the end it uses, read it and reset it once at the start of
  `compute()`, before any early return, so that it serves that call only,
  and solve again without it if a wrong estimate leaves no answer (since
  SMS++ 0.9.0); a `:Solver` that ignores it has nothing to do, and keeps
  nothing.
- protect itself against a second call made from the same thread while it
  runs, e.g., from an event handler, which the lock of the `:Solver` does not
  prevent; the documentation of `Solver::compute()` suggests returning an
  error when a field of state already holds `kStillRunning`.
- if it calls event handlers, call each of them as `call_event_handler( ev
  )` rather than as `ev()`, so that `in_event_handler()` tells the methods
  that they are called inside `compute()`, and have the methods that give
  information on a solution give, while it is true, that of the current
  iteration, or say that there is none
  ([§6.8](06-solver.md#sec-6-8), since SMS++ 0.9.0); the defaults of
  `has_var_solution()`, `has_dual_solution()` and `get_var_value()` say
  that there is none, and a monotone method, whose final iteration is the
  best one, has nothing to redefine.
- if it needs the `Block` to stay unchanged while it works, lock it (or
  `read_lock()` it, as `MILPSolver` does) unless the `:Solver` already owns
  the lock, most simply with a `BlockLock`, which gives the lock back on
  every way out of `compute()`, an exception included (since SMS++ 0.9.0;
  [§17.1](17-parallel.md#sec-17-1)); the code foreseen for a lock that
  cannot be acquired is
  `kBlockLocked`, which `compute()` of every `:MILPSolver` returns with no
  solution, after releasing the lock of the `:Solver` (since SMS++ 0.9.0;
  before, it threw and kept that lock, and the next `compute()` waited
  forever). Both locks are best taken by scoped objects, i.e., a
  `std::unique_lock< Solver >` on the `:Solver` and a `BlockLock`
  ([§17.1](17-parallel.md#sec-17-1)) on the `Block`, which give them back
  also when an exception leaves `compute()`; the lock of the `Block` is
  given back (by `BlockLock::unlock()`) before an inner `:Solver` that locks
  the same `Block`, or a part of it, is attached or run, unless the
  identity of the `:Solver` is lent to it (with `set_id()`, see
  [§17.1](17-parallel.md#sec-17-1)). This is what the `:Solver`s of the
  catalog do since SMS++ 0.9.0, e.g., `SATSolver`, `FlatZincCSPSolver` and
  `PlanningSearchSolver`, which `read_lock()` their `Block` for the whole
  call, `PlanningRelaxationSolver`, which gives it back before its inner
  `:Solver` runs, `BoxSolver`, which `lock()`s it since it writes its
  `Variable`s, and `SDDPSimulationSolver` and `IntegralityBarrierSolver`,
  which `lock()` it and lend their identity to the `:Solver`s they run on
  it.
- record the solution for later reading: `compute()` keeps it in the
  `:Solver`, and `get_var_solution()`, the one method besides `compute()`
  that a `:Solver` must implement, deposits it into the `Block` on request
  (for a `:Block` with abstract `Variable`s, by writing their values),
  through which the user then reads it ([§6.9](06-solver.md#sec-6-9)).

## B.3 Parameters {#sec-B-3}

A `:Solver` inherits the parameter machinery of
[§6.4](06-solver.md#sec-6-4) (`set_par()` and `get_int_par()`,
`get_dbl_par()`, `get_str_par()` over integer, double and string slots,
e.g., `intMaxIter` and `dblMaxTime`) and may extend it with its own enum
values. The base class `Solver` provides the default values of its
parameters, but among their setters it only overrides the one of the string
parameters, for `strLogFileName`. Hence, a parameter such as `intMaxIter` or
`dblMaxTime` has an effect only if the `:Solver` overrides `set_par()` to read
it and its algorithm honors it. A heuristic that ignores them, as the example
below does, need not do anything, but then it does not stop on them either.
Since every parameter is one more choice left to the user, a new one is only
added when the `:Solver` cannot make that choice well, and an
existing one (say, of the base class) is reused when it has the same
meaning; a device that does no harm and helps is simply always applied. A
`:Solver` that adds parameters declares them in a new enum, starting at the
sentinel of its base (say, `intLastAlgPar`) and ending with a new sentinel.
It then overrides `set_par()`, `get_num_int_par()`, `get_dflt_int_par()`,
`get_int_par()`, `int_par_str2idx()` and `int_par_idx2str()` (or their `dbl`
and `str` analogues), as `DPBinaryKnapsackSolver` does for `intBoundPrune`
([Recipe R2](R2-knapsack-reopt.md#rec-R2)); without these overrides, the
parameter can be neither set from a `ComputeConfig` nor named in a
configuration file. Note that an override of `get_int_par( idx_type )` hides
the overload of the base that takes the name, which `using
Solver::get_int_par;` keeps visible (as `DPBinaryKnapsackSolver` does, since
SMS++ 0.9.0, for its `dblReopt`, which before could not be read by name).
In the same way, an override of some of the `set_par()` hides all the others,
by index and by name, when the `:Solver` is the static type of the call: then
`set_par( "intMaxIter" , 5 )` does not compile, and a double given by index to
a `:Solver` that only overrides the int version is converted to int. Hence, a
class that redefines some of the `set_par()` or of the `get_*_par()` writes
`using Base::set_par;` (and the same for each `get_*_par()` it redefines),
with `Base` its direct base, as the classes of the modules do since SMS++
0.9.0; the nightly build with Clang fails on any class that hides an overloaded
virtual method of its base (`-Werror=overloaded-virtual`).

## B.4 Reacting to `Modification`s {#sec-B-4}

The framework fills the `:Solver`'s pending list with the `Modification`s
issued since it was attached ([Chapter 8](08-modification-janus.md#ch-8)). A
`:Solver` consumes that list at the start of `compute()` and reacts: an exact,
reoptimizing solver uses the fine-grained information to warm-start ([Recipe
R2](R2-knapsack-reopt.md#rec-R2)), while a one-shot heuristic may simply
clear the list and recompute from scratch. Either way, the `:Solver` is
responsible for emptying its own list. It does so through the protected
methods `pop()`, `front()`, `pop_front()` and `mod_clear()` of `Solver`,
which take the lock that guards the list against the `Modification`s arriving
meanwhile from other threads; `mod_back()` and `mods_after()` give those that
arrived after a point, say while the `:Block` generates its dynamic
`Constraint`s ([§17.1](17-parallel.md#sec-17-1)).

Which `Modification`s reach the list at all is decided by the `:Solver`
itself, by overriding `concerned_by()`: this returns the
`Modification::ModConcern` mask of the kinds it reads
([§C.2](C-writing-modification.md#sec-C-2)), all of them in the base class,
and the `Block` passes it only the `Modification`s of those kinds. A `:Solver` that only reads the physical representation, as
`DPBinaryKnapsackSolver` and the heuristic below, returns
`Modification::eModPhys` and is spared the abstract `Modification`s
altogether; one that only reads the abstract representation, as the
`MILPSolver` family, returns abstract kinds only and is spared the physical
ones. A `:Solver` that takes a `VariableGroupMod` whole, deleting the columns
of the removed `Variable`s at once, adds `Modification::eVariableOp` (since
SMS++ 0.9.0), and when all the listeners do so the `:Block` may leave out the
removal of their coefficients from the `Constraint`s and the `Objective`
([§8.7](08-modification-janus.md#sec-8-7)).

## B.5 Optional: `compute_async` and `State` {#sec-B-5}

The method `compute_async()` comes for free from `ThinComputeInterface`
([§17.2](17-parallel.md#sec-17-2)), and a `:Solver` only needs its `compute()`
to be safe with respect to the `Block` and to a call made while it runs, as
explained in [§B.2](B-writing-solver.md#sec-B-2) (the recursive locking is in
[§17.1](17-parallel.md#sec-17-1)). A `:Solver` with meaningful internal state
implements `get_State()` / `put_State()` for checkpointing and warm-starting
([§17.3](17-parallel.md#sec-17-3)). One without, like the greedy
heuristic, needs no code at all, since the default `get_State()` of
`ThinComputeInterface`, which `Solver` does not override, returns `nullptr`.

## B.6 Worked example: a first-fit heuristic for `BinPackingBlock` {#sec-B-6}

The heuristic reads the physical representation of the `BinPackingBlock` (the
sizes and capacity, through the accessors of
[§A.2](A-writing-block.md#sec-A-2)), places each item into the first bin that
has room (opening a new bin when none does), and deposits the resulting
assignment into the `Block` when `get_var_solution()` is called. Besides the
*upper* bound given by the feasible solution (the number of bins used), it
computes the cheap *lower* bound of $\lceil (\sum_i s_i) / C \rceil$ bins.
The two bounds are reported separately through `get_lb()` and `get_ub()`, and
their comparison gives the return value: `kOK` when they happen to coincide,
in which case the greedy solution is provably optimal, and `kLowPrecision`
otherwise (feasible, but optimality not proven).

```cpp
// FirstFitBPSolver.h
#include "Solver.h"
#include "BinPackingBlock.h"

namespace SMSpp_di_unipi_it
{

class FirstFitBPSolver : public Solver
{
 public:
 using Index = Block::Index;

 void set_Block( Block * block ) override {
  f_bp = dynamic_cast< BinPackingBlock * >( block );
  if( block && ! f_bp )
   throw( std::invalid_argument( "FirstFitBPSolver: not a BinPackingBlock" ) );
  Solver::set_Block( block );
  }

 int compute( bool /* changedvars */ = true ) override {
  // consume any pending Modifications: this heuristic just restarts,
  // so we clear the list and recompute from scratch
  mod_clear();

  const Index n = f_bp->get_NItems();
  const double C = f_bp->get_Capacity();
  std::vector< double > load( n , 0.0 );  // current load of each bin
  std::vector< Index > bin_of( n , 0 );   // bin chosen for each item

  double total = 0;  // sum of all item sizes
  Index nbins = 0;   // number of bins opened

  for( Index i = 0 ; i < n ; ++i ) {
   const double s = f_bp->get_Size( i );
   if( s > C ) {  // item bigger than a bin: no solution, and no bound
    f_lb = f_ub = Inf< OFValue >();
    v_bin_of.clear();
    f_has_sol = false;
    return( kInfeasible );
    }
   total += s;
   Index j = 0;
   while( load[ j ] + s > C + 1e-9 )
    ++j;  // first bin with room
   load[ j ] += s;
   bin_of[ i ] = j;
   if( j + 1 > nbins )
    nbins = j + 1;  // a new bin was opened
   }

  v_bin_of = std::move( bin_of );  // keep the solution
  f_has_sol = true;

  // upper bound: the value of the feasible solution just built
  f_ub = OFValue( nbins );
  // lower bound: no packing can use fewer than ceil( total / C ) bins
  // (the tolerance keeps a ratio that is an integer up to the rounding
  // from being rounded up, which would make the bound invalid)
  f_lb = std::ceil( total / C - 1e-9 );

  // if the two bounds coincide, the greedy solution is provably optimal
  if( f_lb == f_ub )
   return( kOK );
  return( kLowPrecision );
  }

 // report the two bounds separately (BinPackingBlock is a minimization)
 OFValue get_lb( void ) override { return( f_lb ); }
 OFValue get_ub( void ) override { return( f_ub ); }

 // whether there is a solution to deposit (none after kInfeasible)
 bool has_var_solution( void ) override { return( f_has_sol ); }

 // deposit the solution into the Block (compact + abstract; see below)
 void get_var_solution( Configuration * = nullptr ) override {
  if( f_has_sol )
   f_bp->set_assignment( v_bin_of );
  }

 // only the physical representation is read: no abstract Modification
 Modification::ModConcern concerned_by( void ) const override {
  return( Modification::eModPhys );
  }

 // a one-shot heuristic keeps no warm-startable state
 // (get_State() inherits the nullptr default)

 private:
 BinPackingBlock * f_bp = nullptr;
 std::vector< Index > v_bin_of;     // bin of each item, as last computed
 OFValue f_lb = -Inf< OFValue >();  // valid lower bound (none yet)
 OFValue f_ub = Inf< OFValue >();   // best feasible value (none yet)
 bool f_has_sol = false;            // v_bin_of holds a solution

 SMSpp_insert_in_factory_h;  // so Solver::new_Solver("FirstFitBPSolver") works
 };

}  // namespace
```

```cpp
// FirstFitBPSolver.cpp
#include "FirstFitBPSolver.h"

using namespace SMSpp_di_unipi_it;

SMSpp_insert_in_factory_cpp_0( FirstFitBPSolver );  // Solver factory: 0 args
```

The `set_assignment` helper that `get_var_solution()` calls is the
`Block`-side method declared in [§A.2](A-writing-block.md#sec-A-2). We give it
in full, since it shows that the *compact* (physical) form of a solution and
the *abstract* form generally have different shapes, and that the translation
between them is a task of the `:Block`. Here the compact form is a single
$n$-vector (`v_bin_of[i]` = the bin holding item $i$); the abstract form is
the $n\times m$ matrix of `x` binaries plus the $m$-vector of `y` binaries.
The method stores the compact form and then *derives* the abstract one from
it; in particular, it infers which bins are used (the `y[ j ]`s) from the bin
of each item, which the compact representation does not give explicitly:

```cpp
// BinPackingBlock.cpp
void BinPackingBlock::set_assignment( const std::vector< Index > & bin_of )
{
 v_bin_of = bin_of;  // store the compact solution

 // reflect it into the abstract Variables, if they have been generated
 if( v_y.empty() )
  return;  // no abstract face to fill

 for( auto && row : v_x )  // start from all-zero ...
  for( auto & xij : row )
   xij.set_value( 0 );
 for( auto & yj : v_y )
  yj.set_value( 0 );

 for( Index i = 0 ; i < f_n ; ++i ) {
  const Index j = v_bin_of[ i ];
  v_x[ i ][ j ].set_value( 1 );  // item i is placed in bin j
  v_y[ j ].set_value( 1 );       // hence bin j counts as used
  }
 }
```

The return values rest on the following statement.

<span id="lem-B-1"></span>**Lemma B.1.** *If $s_i \le C$ for every item, the
first-fit loop terminates with every item in a bin of index at most $n - 1$,
the load of each bin being at most $C$ up to the tolerance $10^{-9}$; every
packing uses at least $\lceil \sum_i s_i / C \rceil$ bins; hence, if this
bound equals the number of bins used, the packing is optimal. If some $s_i >
C$, no packing exists.*

*Proof.* When item $i$ is placed, at most $i$ bins have been opened, so
the bin of index $i$ has load 0 and accepts $s_i \le C$; hence the
inner loop stops at some $j \le i \le n - 1$, and it only stops at a
bin whose load stays within $C + 10^{-9}$. A packing into $k$ bins puts
at most $k C$ in them, hence $k C \ge \sum_i s_i$, and $k$ being an
integer, $k \ge \lceil \sum_i s_i / C \rceil$. If the number of bins
used attains this bound, no packing uses fewer. Finally, an item larger
than $C$ fits in no bin. $\square$

We remark that:

- `set_Block` downcasts to the concrete `:Block` for which the solver
  is written and rejects anything else, the standard guard of a
  *specialized* `:Solver`.
- By [Lemma B.1](B-writing-solver.md#lem-B-1), `compute()` returns
  `kInfeasible` with a certificate by construction (an item larger than a
  bin), and then both bounds are $+\infty$, as `Solver` prescribes for a
  minimization, while `has_var_solution()` returns `false`. Otherwise, it
  returns `kOK` when the lower bound matches the bins used, since the greedy
  solution is then optimal, and `kLowPrecision`, i.e., a feasible
  solution not proven optimal, when it does not
  ([§6.3](06-solver.md#sec-6-3)). The bound is computed in floating
  point, and hence needs the tolerance: without it, a ratio
  $\sum_i s_i / C$ that is an integer, but is computed slightly above
  it, would be rounded up to a bound larger than the true one, which is
  invalid and could give a wrong `kOK`. With it, the computed bound is
  at most the true one whenever the rounding error of the ratio is
  below $10^{-9}$. The two bounds are exposed separately through the
  inherited `get_lb()` / `get_ub()`.
- The solution is kept in the `:Solver` by `compute()` and written
  *into the `Block`* by `get_var_solution()` through `set_assignment`,
  which keeps both the compact physical solution and the abstract
  `x` and `y` values; hence, the user can read it back through the
  `Block` in either form, as for any `:Solver`
  ([§6.9](06-solver.md#sec-6-9)).
- `SMSpp_insert_in_factory_cpp_0` (zero-argument constructor)
  registers the `:Solver`, which can then be named in a
  `BlockSolverConfig` ([Chapter 11](11-configuration.md#ch-11)), and
  defines `SMSpp_force_load_FirstFitBPSolver()`, by which the CMake
  target of the module keeps it in each program that links it (cf.
  `smspp_keep_module()`, [§18.7](18-factories-netcdf.md#sec-18-7)). A
  program that may be built without the module calls
  `Solver::has_Solver( "FirstFitBPSolver" )` before naming it: this
  returns `true` if and only if `Solver::new_Solver()` would construct
  one instead of throwing, both loading the plugin of the module if the
  program is not linked to it. Also, `Solver::get_factory_names()` lists
  the `:Solver`s that the factory holds at that moment. The keeping by
  `smspp_keep_module()`, the plugins and `get_factory_names()` are
  available since SMS++ 0.9.0.

This heuristic has no parameters of its own, gives no dual information and
does not reoptimize; yet, it can be registered to a `BinPackingBlock` and
solve it, which suffices for a test of the `:Block`, since without a
`:Solver` nothing can be computed on it
([§2.4](02-installation.md#sec-2-4)).
