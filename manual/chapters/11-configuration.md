# 11. Configuration {#ch-11}

[Source: [`SMS++/include/Configuration.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Configuration.h), [`Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h) (`BlockConfig`),
[`RBlockConfig.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/RBlockConfig.h), [`BlockSolverConfig.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BlockSolverConfig.h),
[`ThinComputeInterface.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/ThinComputeInterface.h) (`ComputeConfig`)]

We are concerned in this chapter with `Configuration`, the object through
which a `Block` and a `Solver` are given the choices that the instance does
not fix, and with its concrete classes, which range from the single value of
`SimpleConfiguration< T >` to those that configure the model and the solving
of a tree of `Block`s.

After the concept ([§11.1](11-configuration.md#sec-11-1)) we describe
`SimpleConfiguration< T >` and the meta-configurations keyed by class name,
which also select the part of a solution that a `:Solver` writes
([§11.2](11-configuration.md#sec-11-2)), then `BlockConfig` and its
recursive variants ([§11.3](11-configuration.md#sec-11-3)),
`BlockSolverConfig` ([§11.4](11-configuration.md#sec-11-4)) and
`ComputeConfig` ([§11.5](11-configuration.md#sec-11-5)). The slot for what
the others cannot express is in [§11.6](11-configuration.md#sec-11-6), and
the loading from text and netCDF files, with the text format, in
[§11.7](11-configuration.md#sec-11-7). An example
([§11.8](11-configuration.md#sec-11-8)) and the idioms
([§11.9](11-configuration.md#sec-11-9)) close the chapter.

## 11.1 Concept {#sec-11-1}

Almost every behavior of a `Block` and of a `Solver` that is not
fixed by the problem instance is controlled by a
[`Configuration`](https://smspp.gitlab.io/smspp-project/d2/d32/class_s_m_spp__di__unipi__it_1_1_configuration.html)
object. This decides, e.g., which parts of the abstract representation to
generate and with which options, which `:Solver`s to attach and with which
parameters, which part of a solution to keep and what tolerances to use in
the feasibility checks. A `Configuration` is a first-class object, which can
be constructed programmatically, loaded from a text file, or
`[de]serialize`-d to netCDF, and which mirrors the tree structure of the
`Block` it configures.

The chapters so far have used `Configuration` objects in passing, to select a
CFL formulation ([§3.5](03-mental-model.md#sec-3-5),
[§7.3](07-physical-abstract.md#sec-7-3)), to gate the construction of
`MCFBlock`'s bound constraints ([§7.3](07-physical-abstract.md#sec-7-3)), to
select an R3 Block ([§10.5](10-r3block.md#sec-10-5)), and to pick which part
of a `Solution` to keep ([§9.1](09-solution.md#sec-9-1)); this chapter gives
the systematic treatment.

## 11.2 `SimpleConfiguration<T>` {#sec-11-2}

The simplest concrete `Configuration` is the template
[`SimpleConfiguration< T >`](https://smspp.gitlab.io/smspp-project/d9/d88/class_s_m_spp__di__unipi__it_1_1_simple_configuration.html),
which wraps a single value of type `T` in a public field `f_value`. `T` is
typically `int`, `double`, a `std::pair<>`, or a `std::vector<>` of such;
nesting is allowed, so a
`SimpleConfiguration< std::vector< Configuration * > >` is also a
`Configuration`, carrying a list of sub-configurations.

`SimpleConfiguration< T >` is used in the many places where a
`:Block` needs "one number" to gate a decision. For instance, the four
formulations of `CapacitatedFacilityLocationBlock` are selected by a
`SimpleConfiguration< int >` whose `f_value` is the bit-mask `wf`
([§3.5](03-mental-model.md#sec-3-5)), and `MCFBlock` omits the bound
constraints of its arcs, when all the capacities are infinite, if the
`Configuration` of `generate_abstract_constraints()` is a
`SimpleConfiguration< int >` with a nonzero value
([§7.3](07-physical-abstract.md#sec-7-3)). Similarly, the R3 Block selector
of [§10.5](10-r3block.md#sec-10-5) is a `SimpleConfiguration< int >`, or a
`SimpleConfiguration< std::pair< int , double > >` when it also carries a
number. Each `:Block` documents the exact type and meaning it expects.

Two container instantiations are described separately, since they recur
as the way to configure a *tree of `Block`s* at once:

- `SimpleConfiguration< std::vector< Configuration * > >`, a *positional*
  list: the i-th element configures the i-th sub-`Block` (this is, for
  instance, the form `get_R3_Block` accepts to pass a distinct
  sub-configuration to each inner `Block`, [§10.3](10-r3block.md#sec-10-3)).
  Its drawback is that the caller must know the exact position of each `Block`
  in the tree.
- `SimpleConfiguration< std::map< std::string , Configuration * > >`, a
  *non-positional*, by-name alternative that is more convenient and is used
  extensively in the `tools/` and `tests/` directories for
  *meta-configuration*: "apply this `Block[Solver]Config` to *every* `Block`
  of a given type", keyed by the class name. It removes the need to know where
  in the tree the `Block`s of that type reside, and is typically sufficient,
  since it is rare for two sub-`Block`s of the same type within a given parent
  to require *different* `Block[Solver]Config`s. This by-type
  meta-configuration is the idiom for configuring a large or programmatically
  built tree. Two `Configuration`s of the core carry such a map:
  `MetaBlockConfig`
  ([`RBlockConfig.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/RBlockConfig.h))
  and `MetaBlockSolverConfig`
  ([`BlockSolverConfig.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/BlockSolverConfig.h))
  are a `BlockConfig` and a `BlockSolverConfig`, respectively, for the `Block`
  they are applied to, plus the map that gives the `BlockConfig`
  (`BlockSolverConfig`) applied to each of its descendants according to
  their `classname()`, the special key `"*"` acting as the default for the
  classnames that match no other key. Since the descendants are visited
  father-first, a `BlockConfig` changing the structure of a `Block`
  ([§11.3](11-configuration.md#sec-11-3)) is applied before its new
  sub-`Block`s are looked up. Unlike the visit of [Algorithm
  11.1](11-configuration.md#alg-11-1) below, these two apply their map to the
  descendants only (not to the `Block` itself), skip a descendant whose
  entry is `nullptr`, and go on into the sub-`Block`s of a matched descendant.
  A `MetaBlockConfig` applies each entry through a copy, so that the map is
  unchanged, and `clear()`-ing a `MetaBlockSolverConfig` also clears all the
  `BlockSolverConfig`s of the map, giving the object that undoes all of it
  ([§11.4](11-configuration.md#sec-11-4)).

This map is also the one format of a `Configuration` that every
`:Solver` understands in `get_var_solution()` and `get_dual_solution()`,
which write the solution in the `Block` and accept a `Configuration` that
selects a part of it ([`Solver.h:1544-1562`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solver.h#L1544-1562)). Since this map does not depend on how
the sub-`Block`s of an instance are numbered, a `:Solver` can read it
without knowing the `:Block`s of the tree. Those `Block`s whose
`classname()` is a key, or that the key `"*"` covers, are *chosen*, and
have their part of the solution written as prescribed by the
`Configuration` they are mapped to (`nullptr` meaning all of it, sub-`Block`s included). That
`Configuration` may be a positional one, or a meta one in its turn,
which then chooses among the sub-`Block`s of that `Block`. A `Block` that is
not chosen is not written, but its sub-`Block`s are looked at in turn; a
`:Solver` visits the chosen `Block`s by `for_each_selected()`, which is the
following algorithm.

<span id="alg-11-1"></span>**Algorithm 11.1** (the visit of a meta
selection).

```text
 1  procedure FOR-EACH-SELECTED(B, M, f)
 2     if B = nil or M = ∅ then return
 3     Q ← the queue holding B alone
 4     while Q ≠ ∅ do
 5        b ← the first Block of Q;  remove it from Q
 6        if classname(b) is a key of M then f(b, M[classname(b)])
 7        else if "*" is a key of M then f(b, M["*"])
 8        else append the sub-Blocks of b to Q
```

It is implemented by `for_each_selected()`
([`Block.h:10476-10519`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L10476-10519)). The visit is breadth-first, hence father-first,
and a chosen `Block` stops it on its branch (line 6 or 7), even when the
`Configuration` it is mapped to is `nullptr`, while `has_selected()` returns
whether the map chooses any `Block` at all. The latter is used by a
`:Solver` whose solution comes in pieces larger than a `Block` (say, the
components of a decomposition), which writes all of a piece as soon as any
`Block` in it is chosen, and therefore may write more than is required (but
never less).

## 11.3 `BlockConfig` and the `[C/O/R]` family {#sec-11-3}

A
[`BlockConfig`](https://smspp.gitlab.io/smspp-project/d6/d34/class_s_m_spp__di__unipi__it_1_1_block_config.html)
gathers, in one object, all the `Configuration` slots that a `Block`
exposes. Its fields ([`Block.h:10234-10266`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L10234-10266)), in the order in which they
are declared and in which the text format lists them, are the
following.

- `f_structure_Configuration`: passed to `set_structure()`, which
  chooses the tree of sub-`Block`s of the `Block` when this is a
  modeling choice rather than a datum of the instance. It comes
  first, since the structure comes before any part of the abstract
  representation, and `set_BlockConfig()` calls `set_structure()`
  as soon as it has digested the `BlockConfig`. The base class does
  nothing for a `nullptr` and throws for any other `Configuration`,
  since giving a structure to a `:Block` that has none to choose is an
  error in the configuration. Calling it after the abstract
  representation exists is the "nuclear option": the representation
  has to be rebuilt, and an `NBModification` issued.
- `f_static_constraints_Configuration`: passed to
  `generate_abstract_constraints()`.
- `f_dynamic_constraints_Configuration`: passed to
  `generate_dynamic_constraints()`.
- `f_static_variables_Configuration`: passed to
  `generate_abstract_variables()`.
- `f_dynamic_variables_Configuration`: passed to
  `generate_dynamic_variables()`.
- `f_objective_Configuration`: passed to `generate_objective()`.
- `f_is_feasible_Configuration`: the tolerances and options used by
  `is_feasible()`.
- `f_is_optimal_Configuration`: the tolerances and options used by
  `is_optimal()`.
- `f_solution_Configuration`: which part of the solution
  `get_Solution()` keeps, and which part `map_back_solution()` and
  `map_forward_solution()` map when their `solc` is `nullptr`
  ([§10.3](10-r3block.md#sec-10-3)).
- `f_extra_Configuration`: a `:Block`-specific catch-all (used,
  for instance, by `CapacitatedFacilityLocationBlock` in BenForm
  to configure the hidden `BendersBFunction`,
  [§11.6](11-configuration.md#sec-11-6)).

A `BlockConfig` carries a flag `f_diff` (read by `is_diff()`) that indicates
whether it is a *differential* configuration, i.e., one that changes only the
slots it sets and leaves the others untouched, as opposed to a
complete one, which replaces the whole `BlockConfig` of the `Block`.
It is given to a `Block` with
`set_BlockConfig( BlockConfig * newBC = nullptr , bool deleteold = true )`,
or with `BlockConfig::apply( Block * , bool deleteold = true )`, which
moves the non-null slots into a new `BlockConfig` and passes that to
`set_BlockConfig()`. Hence, the `BlockConfig` passed to `set_BlockConfig()`
becomes property of the `Block`, while the one on which `apply()` is
called stays with the caller, emptied of its non-null slots. A sequence of
them has the following effect.

<span id="lem-11-1"></span>**Lemma 11.1.** *Let $c_1, \ldots, c_k$ be
`BlockConfig`s given in this order to a `Block` with `set_BlockConfig( c_h ,
true )`, and let $h_0$ be the last index with $c_{h_0}$ not differential ($h_0
= 0$ if there is none, the `Block` having then no `BlockConfig` at the start).
Then each slot of the resulting `BlockConfig` of the `Block` is the value of
that slot in the last $c_h$, $h \ge h_0$, in which it is not `nullptr`, and it
is `nullptr` if there is no such $c_h$.*

*Proof.* By induction on $k$, using the semantics documented for
`set_BlockConfig()` ([`Block.h:2448-2484`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L2448-2484)). A non-differential $c_h$ is
moved into the `Block`, the previous `BlockConfig` being deleted, and
hence after it each slot is that of $c_h$, which is the statement for
$k = h = h_0$. A differential $c_h$ is moved as it is if the `Block`
has no `BlockConfig`, and otherwise each of its non-null slots replaces
the corresponding one of the `Block`, the null ones leaving it
untouched. In both cases, each slot after $c_h$ is that of $c_h$ if it is
not `nullptr`, and the one before $c_h$ otherwise, which by the inductive
hypothesis is the last non-null value since $h_0$. $\square$

In words, a non-differential `BlockConfig` resets, and the differential
ones that follow it override slot by slot, which allows a file to
change one slot of a configuration read elsewhere. Note that
`set_BlockConfig()` does not regenerate the abstract representation:
the slots are read when `generate_abstract_variables()` and its
companions are called, and therefore a `BlockConfig` changing the
formulation has to be given before that. A `BlockConfig` applies to one
`Block` (and, through the `R` variants below, to its sub-`Block`s): the core
has no list of alternative `BlockConfig`s to be tried in turn, and the
variants that a comparison needs are given by the tester, typically as one
(differential) configuration file each.

The ten slots above, which the base `BlockConfig` carries, configure
*one* `Block`, i.e., the one to which the object is applied, while the
`[C/O/R]` family of derived classes adds to them three capabilities,
namely the configuration of the sub-`Block`s (R) and the `ComputeConfig`
of the `Objective` (O) and of individual `Constraint`s (C).

The last two are easily confused with the named slots above. Recall
([§5.1](05-variable-constraint-objective.md#sec-5-1)) that `Objective`
and `Constraint` both derive from `ThinComputeInterface`: their value
(or satisfaction) must be `compute()`-d, and that computation may in
principle need specific parameters, i.e., a `ComputeConfig`
([§11.5](11-configuration.md#sec-11-5)). Most of the `Objective`s and
`Constraint`s of the current `:Block` catalog are cheap to evaluate and need
none; however, the `Objective` of `InvestmentBlock` is an `InvestmentFunction`,
whose evaluation requires solving an inner `Block`, and the tests give it its
`ComputeConfig` (with the `BlockSolverConfig` of the inner `Block` in the extra
`Configuration`, and the `BlockConfig` of its `UCBlock`s, `UnitBCfg.txt`) by
an `OBlockConfig`, as in
[`IBOCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/InvestmentBlock/IBOCfg.txt).
The named slot `f_objective_Configuration` gates the *generation* of the
`Objective`, while the `O` handler carries the *`ComputeConfig`* that the
`Objective` uses when it is `compute()`-d (an `FRealObjective` passes it on to
its `Function`).

Three internal handlers ([`RBlockConfig.h:100-673`](https://gitlab.com/smspp/smspp/-/blob/develop/include/RBlockConfig.h#L100-673)) implement the
three capabilities, and the concrete classes are the non-empty
combinations of the corresponding letters (always written in the
fixed order O, C, R):

- O, `OHandler`: carries one `ComputeConfig` for the single
  `Objective` of the `Block` (`set_Config_Objective()`).
- C, `CHandler`: carries a *list* of `ComputeConfig`s, one per
  selected `Constraint`. Since a `Block` may have many `Constraint`s
  in many groups, each entry *addresses* the `Constraint` it
  configures, by a pair (`constraint_group_id`, `constraint_index`)
  added with `add_ComputeConfig_Constraint()`, where
  `constraint_group_id` is either the name or the index of the group,
  and `constraint_index` is the position of the `Constraint` within
  that group (the `Block::ConstraintID` convention;
  [`RBlockConfig.h:374-418`](https://gitlab.com/smspp/smspp/-/blob/develop/include/RBlockConfig.h#L374-418)). Thus, each entry of a C-flavored configuration
  gives its `ComputeConfig` to the `Constraint` at index $j$ of group
  $g$.
- R, `RHandler`: carries a list of `BlockConfig`s, each with the index or
  the name of the sub-`Block` to which it is applied
  (`add_sub_BlockConfig()`), an `R`-flavored one recursing further; an
  invalid index or name makes `apply()` throw `std::logic_error`
  ([`RBlockConfig.cpp:204-225`](https://gitlab.com/smspp/smspp/-/blob/develop/src/RBlockConfig.cpp#L204-225)).

<span id="tab-11-1"></span>**Table 11.1.** The classes of the `[C/O/R]`
family.

| Class | O | C | R | Adds |
|---|:-:|:-:|:-:|---|
| `OBlockConfig`   | ● |   |   | `ComputeConfig` of the `Objective`, this `Block` |
| `CBlockConfig`   |   | ● |   | `ComputeConfig`s of selected `Constraint`s, this `Block` |
| `RBlockConfig`   |   |   | ● | a `BlockConfig` for each sub-`Block` given by index or name, recursively |
| `OCBlockConfig`  | ● | ● |   | both `Objective` and `Constraint` `ComputeConfig`s |
| `ORBlockConfig`  | ● |   | ● | `Objective` `ComputeConfig`, recursively |
| `CRBlockConfig`  |   | ● | ● | `Constraint` `ComputeConfig`s, recursively |
| `OCRBlockConfig` | ● | ● | ● | both, recursively |

Each of these is also a `BlockConfig`, and hence it carries the ten named
slots in addition to the data of its handlers, the prefix only indicating
the capabilities that are added. The `R` variants configure the
sub-`Block`s individually, each with a separate `BlockConfig` (while the
same `BlockConfig` is given to all the `Block`s of a class by a
`MetaBlockConfig`, [§11.2](11-configuration.md#sec-11-2)), and the
prefixes `O`, `C` and `OC` select the objective, the constraints or both.

## 11.4 `BlockSolverConfig` and `RBlockSolverConfig` {#sec-11-4}

While a `BlockConfig` configures the *model*, a
[`BlockSolverConfig`](https://smspp.gitlab.io/smspp-project/d1/de4/class_s_m_spp__di__unipi__it_1_1_block_solver_config.html)
configures the *solving*: it specifies which `:Solver`(s) are registered with
a `Block` and, for each, the `ComputeConfig` (the solver parameters,
[§11.5](11-configuration.md#sec-11-5)) to apply. It is applied to a `Block`
with `apply( Block * block , const std::unordered_set< Block * > * ignored =
nullptr )`, where `ignored`, if given, is the set of the `Block`s of the tree
that the new `Solver`s must ignore, passed to `Solver::set_excluded_blocks()`
before the `Solver` is registered. The effect of `apply()` depends on the
mode of the object. In *setting* mode (`eSetMode`) the `:Solver`s already
registered are replaced by the listed ones, position by position, and
those in excess are deleted. In *differential* mode (`eDiffMode`), instead, the
registered `:Solver` in the position of an empty name, or of a name equal
to its classname, is kept, and a `nullptr` `ComputeConfig` leaves its parameters as
they are. In *additive* mode (`eAddMode`), finally, the listed `:Solver`s
are registered in addition to the existing ones, which are not touched. A
`BlockSolverConfig` also records, per `Block`, which `:Solver`s it has
created and registered (`get_Solvers( block )`). Its `clear()` empties it
and puts it in setting mode, while keeping this record; hence, applying the
cleared object unregisters and deletes the `:Solver`s that this object had
registered to that `Block`, and only them, as stated precisely below.

<span id="lem-11-2"></span>**Lemma 11.2.** *Let $c$ be a `BlockSolverConfig`
that has been applied to a `Block` $B$ (possibly several times, in any mode),
and let $S$ be the set of the `Solver`s that $c$ has created and registered to
$B$ and that are still registered to it. If $c$ is then `clear()`-ed and
applied to $B$, afterwards the `Solver`s registered to $B$ are exactly those
registered before, minus $S$; the `Solver`s of $S$ are deleted, and a further
application of $c$ to $B$ does nothing.*

*Proof.* `clear()` sets the mode to `eSetMode` and empties the names and
the `ComputeConfig`s, but leaves the per-`Block` record of the `Solver`s
that $c$ has registered, to which each application of $c$ in any mode adds
the `Solver`s it registers, and from which it removes those it
deletes ([`BlockSolverConfig.cpp:291-396`](https://gitlab.com/smspp/smspp/-/blob/develop/src/BlockSolverConfig.cpp#L291-396)). Applying a `BlockSolverConfig`
in setting mode with no names takes the branch at
[`BlockSolverConfig.cpp:247-268`](https://gitlab.com/smspp/smspp/-/blob/develop/src/BlockSolverConfig.cpp#L247-268): for each recorded `Solver` it checks
that it is still registered to $B$, and if so it unregisters and deletes
it, while it does not touch the others. Since the record of $B$ is then
erased, the next application finds none and returns at once; also, the
recorded `Solver`s that are still registered form $S$ by definition. $\square$

Lemma 11.2 makes the cleanup at the end of the example of
[§11.8](11-configuration.md#sec-11-8) safe. We remark, however, that the
record identifies the `Solver`s by their address, and therefore a `Solver` of
$S$ deleted by someone else and replaced by a new one at the same address
would be mistaken for it.

[`RBlockSolverConfig`](https://smspp.gitlab.io/smspp-project/d8/d23/class_s_m_spp__di__unipi__it_1_1_r_block_solver_config.html)
is the recursive variant: it carries, in addition to the
`:Solver`s for the `Block` itself, a list of `BlockSolverConfig`s,
each with the index or the name of the sub-`Block` to which it is
applied, recursively. Hence, a `Block` tree can get its `:Solver`s
attached in one operation, for instance a `:Solver` on a
master and one on each of its sub-`Block`s ([Recipe
R4](R4-cfl-lagrangian.md#rec-R4) obtains the same effect through the
parameter `str_LagBF_BSCfg` of the `LagrangianDualSolver`).

## 11.5 `ComputeConfig` {#sec-11-5}

A
[`ComputeConfig`](https://smspp.gitlab.io/smspp-project/da/daf/class_s_m_spp__di__unipi__it_1_1_compute_config.html)
configures any `ThinComputeInterface`, hence any `Solver`, but also any
`Function` or other computing object. It bundles the integer, double and
string parameters introduced in [§6.4](06-solver.md#sec-6-4) (`intMaxIter`,
`dblMaxTime`, `dblRelAcc`, and so on), and the vectors of integer, double and
string parameters, into one serializable object, plus an optional "extra"
`Configuration` (`f_extra_Configuration`) for object-specific settings. Like a
`BlockConfig`, it is either *differential* (`diff()`: the parameters it does
not mention are left as they are) or not (they are reset to their default
value), and it can be *relaxed* (`relax()`: the names of parameters that the
object does not know are ignored, instead of raising an exception). In a
differential `ComputeConfig` a `nullptr` extra `Configuration` means "leave it
as it is", while a non-differential one replaces the current extra
`Configuration` with the one it carries, possibly `nullptr`. A
`BlockSolverConfig` holds one `ComputeConfig` per `:Solver` it manages;
`set_ComputeConfig( const ComputeConfig * )` applies one directly. Note
that the extra `Configuration` may carry rather more than a few settings.
For instance, an `R3BSolver` (since SMS++ 0.9.0), which solves its `Block`
through one of its R3 Blocks, takes the description of the latter from the
extra `Configuration` (the `Configuration` of the R3 Block, a `BlockConfig`
and a `BlockSolverConfig` for it), which is the only way in which it can be
configured ([Chapter 10](10-r3block.md#ch-10)).

## 11.6 The `f_extra_Configuration` escape hatch {#sec-11-6}

Most of a `Block`'s configurable behavior fits the named slots of
[§11.3](11-configuration.md#sec-11-3). For the cases that do not,
`BlockConfig` carries `f_extra_Configuration`, a slot whose meaning is
entirely `:Block`-specific.

The instructive use is `CapacitatedFacilityLocationBlock` in BenForm, where the
transportation subproblem is held in a `BendersBFunction` wrapping a hidden
`MCFBlock` that is *not* a sub-`Block` of the CFL `Block` (it has
`father == nullptr`), and that the recursive `[C/O/R]BlockConfig` and
`RBlockSolverConfig` machinery therefore cannot reach. The configuration of
that hidden `BendersBFunction` and of its inner `MCFBlock` (including the
`BlockSolverConfig` that attaches a `:Solver` to the inner `MCFBlock`, which
BenForm requires) is then passed through `f_extra_Configuration`. Its
format is documented at
[`CapacitatedFacilityLocationBlock.h:802-863`](https://gitlab.com/smspp/capacitatedfacilitylocationblock/-/blob/develop/include/CapacitatedFacilityLocationBlock.h#L802-863):
it is a
`SimpleConfiguration< std::pair< Configuration * , Configuration * > >`
whose first element is the R3 Block configuration of the inner `MCFBlock`,
and whose second is the `ComputeConfig` of the `BendersBFunction`. Of the
first, only the scale of the cost of the slack arcs is used, and only in the
variant with slack arcs (`wf & 3` equal to 2,
[§10.5](10-r3block.md#sec-10-5)), `nullptr` meaning the defaults. A bare
`BlockSolverConfig` for the inner `MCFBlock`, or a pair whose second element
is such a `BlockSolverConfig`, is also accepted. Anything else, including
no `f_extra_Configuration` at all, makes a BenForm `Block` throw
`std::logic_error`. This is the use for which `f_extra_Configuration` is
provided: a configurable component that is logically part of the `Block` but
structurally outside its sub-`Block` tree.

A smaller use is that of `MultiStageStochasticBlock` (since SMS++ 0.9.0),
whose `f_extra_Configuration`, if it is a `SimpleConfiguration< int >` with
value $N > 1$, has its inner `TwoStageStochasticBlock`s built on $N$ threads
while it is de-serialized (an experimental feature), and one after the other
otherwise. Since it is read by `deserialize()`, it has effect only if the
`BlockConfig` is set before, e.g., by the function `f` that
`Block::new_Block( netCDF::NcGroup , Block * , f )` calls on the newly
minted `Block` before de-serializing it
([§18.5](18-factories-netcdf.md#sec-18-5)). For instance, `par_build_test -B`
(in `tools/mssb_solver`) does so with `config/MSSBBCfg-par.txt`. Also,
since SMS++ 0.9.0 the tool `smspp_mssb_solver` applies the `BlockConfig` of
its `-B` both before and after the de-serialization, and therefore `-B
InnerBCfg-par.txt` (the "meta" `BlockConfig` `InnerBCfg.txt` of the inner
`Block`s plus `MSSBBCfg-par.txt` for the `MultiStageStochasticBlock`) builds
them on 8 threads.

## 11.7 Loading and serializing {#sec-11-7}

A `Configuration` (of any of the above kinds) can be:

- constructed programmatically, by setting its fields directly;
- loaded from a text file with the static
  `Configuration::deserialize( const std::string & filename )`, which
  returns `nullptr` if anything goes wrong (or
  `Configuration::deserialize( std::istream & )`, or `operator>>` on
  an object of the right type). This is the form of the configuration
  files shipped in the `tests/` directories, e.g., the `*BCfg*.txt`
  `BlockConfig`s and the `*BSCfg*.txt` and `BSPar*.txt`
  `BlockSolverConfig`s of the CFL tests of
  [Recipe R3](R3-cfl-three-ways.md#rec-R3),
  [Recipe R4](R4-cfl-lagrangian.md#rec-R4) and
  [Recipe R5](R5-cfl-benders.md#rec-R5);
- `[de]serialize`-d to / from a netCDF group, as any other first-class
  SMS++ object.

The factory `Configuration::new_Configuration( ... )` reconstructs the right
concrete `:Configuration` from a class name, which lets a text or
netCDF file specify, say, an `RBlockSolverConfig` without the reading code
knowing the type at compile time ([Chapter 18](18-factories-netcdf.md#ch-18)).

### The text format

A text file holds a `Configuration` as its classname, as known to the factory,
followed by the body that the `load()` of that class reads, in which `#`
starts a comment that runs to the end of the line. The comments of each
`load()` describe its body. Wherever a `Configuration` is expected (a slot of a
`BlockConfig`, a `ComputeConfig` of a `BlockSolverConfig`, the "extra"
`Configuration` of a `ComputeConfig`, an entry of a meta-configuration) three
forms are accepted (`Configuration::deserialize( std::istream & )`):

- the classname and the body, written in place;
- `*` followed by whitespace, which means `nullptr` (in a
  differential object, "leave this one as it is");
- `*file.txt`, with no whitespace after the `*`, which reads the
  `Configuration` out of that file; a name not ending in `.txt` is
  taken as an SMS++ netCDF file, possibly followed by `[idx]` to
  select the idx-th `Configuration` in it, and a relative name is
  taken relative to the prefix set by
  `Configuration::set_filename_prefix()`, if any.

The third form has a differential variant, `*file.txt +`, in which the
`Configuration` is read out of the file and the body that follows the `+`
is merged on top of it (`merge_overrides()`); this allows a file to share a
common fragment and only restate what differs. Note that the `+` is
separated by whitespace from the name, since `*file.txt+` is read as the
name of a file. The base class refuses the override with a
`std::invalid_argument`, while among the `Configuration`s of the core it is
supported by `ComputeConfig`, with a body of the form read by its `load()`
(cf. the end of this section), and by the meta-configuration and
`BlockConfig`, as described below. The differential and relaxed flags at its
head replace those of the base file, and each parameter of the body replaces
the one of the same name, or is added, while the others are kept. For
instance, a `ComputeConfig` that takes all the parameters of
[`BX-baseCfg.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/BX-baseCfg.txt),
which has no integer one, and adds `intSolveMethod` (as the second
`ComputeConfig` of
[`BSPar-bx-astar-dive.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BinaryKnapsackBlock/BSPar-bx-astar-dive.txt)
does, with two more parameters) reads

```
*BX-baseCfg.txt +
1                  # differential, not relaxed
1                  # number of integer parameters
intSolveMethod 3
0 0 0 0 0          # no double, string, vector parameters
```

where the "extra" `Configuration` of the base file is kept since the
trailing slot is omitted; if present, it replaces that of the base
file (and `*` there makes it `nullptr`).

A meta-configuration supports it too (since SMS++ 0.9.0): its body is the
number of the entries that change followed by each class name and its
`Configuration`, which replaces the entry of the same class or is
added, while the other entries are kept. For instance, the
meta-configuration
[`InnerBCfg-PTDF.txt`](https://gitlab.com/smspp/tests/-/blob/develop/InvestmentBlock/InnerBCfg-PTDF.txt)
of InvestmentBlock is `InnerBCfg.txt` with the `DCNetworkBlock` in
the PTDF formulation:

```
*InnerBCfg.txt +
1                  # the number of elements that change
DCNetworkBlock          *DCNBCfg-PTDF.txt
```

A `BlockConfig` supports it as well (since SMS++ 0.9.0). Its body is the
number of the slots that change followed by, for each of them, its name,
i.e., that of its netCDF group (`structure`, `static_constraints`,
`dynamic_constraints`, `static_variables`, `dynamic_variables`,
`objective`, `is_feasible`, `is_optimal`, `solution`, `extra`), and its
`Configuration`, which replaces that of the file, while the other slots and
the differential flag are kept. Of a `:BlockConfig` with further fields only
the ten slots are overridden, unless it redefines `merge_overrides()`. For instance, a
`BlockConfig` of `ThermalUnitBlock` that separates its Perspective
Cuts down to a threshold of $10^{-9}$, instead of the default
$10^{-7}$ of `ThermalUnitBlock`, reads

```
*TUBCfg-T-PC.txt +
1                  # the number of slots that change
dynamic_constraints SimpleConfiguration<double> 1e-9
```

In the body of a meta-configuration and of a `BlockConfig` an entry
given twice takes the last value, `*` sets the entry to `nullptr` (which
in a differential `BlockConfig` leaves the slot of the `Block` as it
is), and an empty body (`0`, or the end of the stream) leaves the base
file unchanged. Conversely, a negative or unreadable number of entries,
more entries announced than given, an entry without its `Configuration`
and, for a `BlockConfig`, an unknown slot are refused with a
`std::invalid_argument`. Similarly, the full text of a meta-configuration
refuses a negative or unreadable number of entries and a key without its
`Configuration`, while it tolerates a number larger than the entries that
follow when the stream ends after them. Note that when the override is in a
file read by name (`*file.txt` in another file) the exception is caught
there, and the file is then read as `nullptr`.

The name after `*` is taken relative to the working directory of the
program (after the prefix above), and not to the directory of the file in
which it is written. Hence, a fragment that files of directories at
different depths include must include no other file, i.e., it must be a
leaf of the chain, since a name written in it would be read from a
different place by each of them; furthermore, the body of an override
cannot include a fragment of its own, and therefore a file has one base
only. The tests use such leaves for the parameters that the stabilizations
of `BundleSolver` ask for (since SMS++ 0.9.0):
[`BundleSolver/BSCfg-prox.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BundleSolver/BSCfg-prox.txt)
has the entries that the proximal bundles of the suites have in common,
and each suite writes `*../BundleSolver/BSCfg-prox.txt +` followed by its
own (`*../../BundleSolver/BSCfg-prox.txt +` from the directories of
`SMS++`), while
[`BundleSolver/BSCfg-Kelley.txt`](https://gitlab.com/smspp/tests/-/blob/develop/BundleSolver/BSCfg-Kelley.txt)
is the cutting-plane method of Kelley, on which the `BSCfg-Kelley.txt` of
a suite writes the `:Solver` of the master problem. The other
stabilizations are overrides of the `ComputeConfig` of the suite, named by
the stabilization (`-level`, `-doubly`, `-TR`), as
[`SMS++/LagBFunction/BSCfg-level.txt`](https://gitlab.com/smspp/tests/-/blob/develop/SMS++/LagBFunction/BSCfg-level.txt),
which is its `BSCfg.txt` with `intMPStbl` 1; thus, the parameters of a
stabilization other than the proximal one are written once in each suite,
and not once for all of them.

The body of a `ComputeConfig` is, in this order, the differential
and relaxed flags (bit 0 and bit 1 of one number), the number of
integer parameters followed by their names and values, and likewise
the double, string, vector of integer, vector of double and vector of
string parameters, then the extra slot. As `load()` reads it, the full
text of a `BlockConfig` starts instead with the
differential flag and the version of the format (currently 2),
followed by the ten slots in the order of
[§11.3](11-configuration.md#sec-11-3); a file of the earlier format,
without the version, is refused with an exception. Finally, a `double`
parameter of a
`ComputeConfig` can be written `inf`, `+inf`, `-inf` or `infinity`
(in any case), and is then read as an infinite value.

## 11.8 Example: selecting a CFL formulation and a solver {#sec-11-8}

The following fragment takes the formulation of a CFL instance from one
configuration file and its `:Solver`s from another, solves, and cleans up.

```cpp
// cfl is a CapacitatedFacilityLocationBlock loaded out of a CFL instance

// configure the MODEL: the BlockConfig of the file selects the knapsack
// formulation (wf = 1), and apply() moves its slots into the Block, whose
// set_structure() constructs at once the BinaryKnapsackBlock sub-Blocks
auto bc = dynamic_cast< BlockConfig * >(
  Configuration::deserialize( "CFLBCfg-KF-LD.txt" ) );
bc->apply( &cfl );
delete bc;
cfl.generate_abstract_variables();  // KskForm
cfl.generate_abstract_constraints();
cfl.generate_objective();

// configure the SOLVING: the Solver(s) and their parameters
auto bsc = dynamic_cast< BlockSolverConfig * >(
  Configuration::deserialize( "BSPar-LDS.txt" ) );
bsc->apply( &cfl );  // constructs and registers them
bsc->clear();        // empty, but it keeps the record

cfl.get_registered_solvers().front()->compute();

// cleanup: the clear()-ed object, applied again, unregisters and deletes
// the Solver(s) it had registered (Lemma 11.2)
bsc->apply( &cfl );
delete bsc;
```

The two halves are independent. The `BlockConfig` decides *what model* `cfl`
exposes, here KskForm with its `BinaryKnapsackBlock` sub-`Block`s, since the
file sets `f_structure_Configuration` and `f_static_variables_Configuration`
to a `SimpleConfiguration< int >` of value 1 (and
`f_static_constraints_Configuration` to one of value 9, by which only the
satisfaction constraints of the customers and the row of the bound on the
number of open facilities are generated). The
`BlockSolverConfig` decides *how it is solved*, here by the `LagrangianDualSolver` that
[`BSPar-LDS.txt`](https://gitlab.com/smspp/tests/-/blob/develop/CapacitatedFacilityLocationBlock/BSPar-LDS.txt)
names. Changing the formulation is a change of a few numbers in the first
file, and changing the `:Solver` that of one line in the second; [Recipe
R3](R3-cfl-three-ways.md#rec-R3) shows the same `CFL_test` executable
producing three different solution strategies by only swapping the
configuration files. Note that the `BlockConfig` is applied before the
abstract representation is generated, since the slots are read by the
`generate_*()` methods ([Lemma 11.1](11-configuration.md#lem-11-1) and the
remark after it); also, `apply()` moves its slots into a new `BlockConfig`
of the `Block`, and therefore the emptied `bc` can be deleted.

## 11.9 Idioms {#sec-11-9}

*Model and solver configured apart.* A `BlockConfig` decides the model
and a `BlockSolverConfig` how it is solved; keeping them in distinct objects
(and distinct files) allows one to change the formulation and the `:Solver`
independently.

*The Meta and R variants for a tree.* The `Meta` ones of
[§11.2](11-configuration.md#sec-11-2), by classname, or, sub-`Block` by
sub-`Block`, `RBlockConfig` and `RBlockSolverConfig` configure a tree
without walking it by hand.

*The extra slot only for what the named slots cannot express.*
`f_extra_Configuration` is meant for the cases of
[§11.6](11-configuration.md#sec-11-6) (e.g., the hidden `BendersBFunction` of
BenForm), and it should not be used to smuggle in configuration that a named
slot already covers.

*Configuration from files.* In the intended workflow of the framework,
formulations and stacks of `:Solver`s are described in text or netCDF
configuration files that are read at run time, instead of being built in
code; the `tests/` directories are the reference examples of this style,
which the example of [§11.8](11-configuration.md#sec-11-8) follows.
