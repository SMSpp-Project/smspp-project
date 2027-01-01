# 18. Factories and netCDF serialization {#ch-18}

[Source: [`SMS++/include/SMSFactory.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSFactory.h) (factory macros),
[`SMSnetCDF.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSnetCDF.h), [`SMSTypedefs.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSTypedefs.h), [`Block.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h), [`Configuration.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Configuration.h),
[`Solution.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Solution.h), [`Change.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Change.h),
[`SMS++/src/SMSFactory.cpp`](https://gitlab.com/smspp/smspp/-/blob/develop/src/SMSFactory.cpp), [`SMS++/cmake/SMSppModule.cmake`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/SMSppModule.cmake),
[`SMS++/lib/makefile-shared`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-shared)]

We are concerned in this chapter with two mechanisms to which the rest of the
manual refers without treating them head-on: the *class-name factories*,
which let an object be created out of the name of its class, and the
*netCDF serialization*, which lets a `Block` tree be written to and
read from disk; we also discharge the promise of
[§15.7](15-methods-factory.md#sec-15-7) about the linker.

We first describe the factories and the registration of a class in them
([§18.1](18-factories-netcdf.md#sec-18-1)), and the reasons why a
registered class may still be missing at run time, with their remedies
([§18.2](18-factories-netcdf.md#sec-18-2)). Then we turn to netCDF: why
it is used ([§18.3](18-factories-netcdf.md#sec-18-3)), the cost of its
groups and the functions that avoid it
([§18.4](18-factories-netcdf.md#sec-18-4)), and the contract of the
serialization ([§18.5](18-factories-netcdf.md#sec-18-5)), followed by the
idioms of both mechanisms ([§18.6](18-factories-netcdf.md#sec-18-6)).
Finally, we describe how the factories are kept unique, and their classes
kept in the program, when the modules are shared libraries
([§18.7](18-factories-netcdf.md#sec-18-7)). Such a library can also be
loaded while the program runs, when the factory has to construct one of its
classes ([§18.8](18-factories-netcdf.md#sec-18-8)).

## 18.1 The class-name factories {#sec-18-1}

Six base classes of the framework carry a *factory*: a static map from
a class name (a `std::string`) to a constructor for that class. The
entry points are

```cpp
static Block * Block::new_Block( const std::string & classname ,
                                 Block * father = nullptr );
static Solver * Solver::new_Solver( const std::string & classname );
static Configuration * Configuration::new_Configuration(
                                     const std::string & classname );
static Solution * Solution::new_Solution( const std::string & classname );
static Change * Change::new_Change( const std::string & classname );
static State * State::new_State( const std::string & classname );
```

with an overload taking a `netCDF::NcGroup` for `Block`, `Configuration`,
`Solution`, `Change` and `State`, which reads the class name from the group
([§18.5](18-factories-netcdf.md#sec-18-5)). Outside the core, other families
have the same structure, e.g., those of `ScenarioGenerator`
(`StochasticBlock`), of `Stepsize` and `Deflection` (`SubGradSolver`) and of
`NetworkBlock::NetworkData` (`UCBlock`). Each map is defined once in the
program ([§18.7](18-factories-netcdf.md#sec-18-7)), and since SMS++ 0.9.0
`new_Block()` and `new_Solver()` load the shared library that registers a
class not yet in their factory ([§18.8](18-factories-netcdf.md#sec-18-8)).

Each of them returns a freshly constructed object of the concrete type
named by the string, as a pointer to the base class. Hence, one
can read "the inner `Block` is a `UCBlock`", or "attach a
`CPXMILPSolver`", or "this serialized object is a
`BinaryKnapsackBlockRngdChange`" from a configuration file or a
netCDF group and build the right object without the reading code
having any compile-time dependency on the concrete type. This factory,
which *creates* objects by class name, is the companion of the *methods*
factory of [Chapter 15](15-methods-factory.md#ch-15), by which the data of
an existing `:Block` are *changed* (or read) through a function retrieved
by name.

### Registering a class

A concrete class joins its factory through two macros
([`SMSFactory.h:60-150`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSFactory.h#L60-150) and [`SMSFactory.h:392-661`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSFactory.h#L392-661)):

- in the class declaration (private part of the `.h`):
  `SMSpp_insert_in_factory_h;`
- in *exactly one* `.cpp` (usually the class's own):
  `SMSpp_insert_in_factory_cpp_0( ClassName );` if the base-class
  constructor takes no argument, or
  `SMSpp_insert_in_factory_cpp_1( ClassName );` if it takes one
  (e.g., a `:Block`, whose constructor takes the father `Block *`,
  which is why [`MCFBlock.cpp`](https://gitlab.com/smspp/mcfblock/-/blob/develop/src/MCFBlock.cpp) uses the `_1` form,
  [§4.5](04-block.md#sec-4-5)); the number only refers to the constructor
  that the factory calls, since `boost::factory` forwards any number of
  arguments and the two macros expand to the same code. *Template*
  classes use the `_t` variants
  (`SMSpp_insert_in_factory_cpp_0_t` / `_1_t`), which add the
  `template<>` specialization the compiler requires; this is the case of
  the `SimpleConfiguration< T >` family of
  [Chapter 11](11-configuration.md#ch-11), whose instantiations (e.g.,
  `SimpleConfiguration< int >`) are registered with a `_t` macro. Since
  the `_t` macros take the class name as a variable number of arguments, a
  name with commas (a template instantiation with more than one parameter,
  e.g., `SimpleConfiguration< std::pair< int , int > >`) is passed as it
  is; extra parentheses around it are accepted, and stripped from the name
  in the factory, but not needed.

The `_h` macro defines a tiny private `_init` class with a single
static member `_initializer`; the `_cpp` macro defines that
member. When the program starts (or, for a library loaded while the program
runs, when it is loaded), the `_initializer`'s constructor runs and does two
things: it registers the class in the factory of its
base, and it calls the `static_initialization()` method of the class,
which is where the registrations in the methods factory of
[Chapter 15](15-methods-factory.md#ch-15) belong. Hence, the two
factory systems are wired up by the same one-time static
initialization.

## 18.2 Factories and the linker {#sec-18-2}

The registration code lives inside the static `_initializer` of a
translation unit, which the rest of the program usually does not reference
by any symbol, since it only gives the factory the name of the class as a
string. From a static library the linker takes only the objects that
resolve a symbol still undefined in the link, and therefore it leaves out an
object whose only business is a registration. A shared library is taken
whole or not at all; however, some linkers (in particular the ELF ones
under `--as-needed`, the default of several distributions) record it as
needed only if a regular object of the link uses one of its symbols. Either
way, the `_initializer` then never runs, and the program fails at run time
with

```
terminate called after throwing an instance of 'std::invalid_argument'
  what():  XXXX not present in YYYY factory
```

even though the class is present in the source ([`SMSFactory.h:89-131`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSFactory.h#L89-131)).
If the class does carry the two macros, the cause is a translation unit
that the linker has left out or, with shared libraries, a module that the
program does not link and that no table of the plugins names
([§18.8](18-factories-netcdf.md#sec-18-8)).

There are four remedies:

1. *Forcing an object into the executable.* Instantiate an object
   of the missing type somewhere reachable from `main()`. This
   requires `#include`-ing the type's header and is therefore the
   least clean option.
2. *Passing the linker the options that keep the library*, which depend on
   its kind. A static library is linked whole by `-Wl,--whole-archive`
   (closed by `-Wl,--no-whole-archive`) with the GNU linkers, by
   `-force_load` followed by the archive (or `-all_load`, for all of them)
   with `ld64`, and by `/WHOLEARCHIVE:` with MSVC. A shared library is kept
   by `-Wl,--no-as-needed` with the ELF linkers, while `ld64` keeps a dylib
   unless `-dead_strip_dylibs` is given. Where the import of a DLL is
   recorded only for the symbols that are used (MinGW and MSVC), the DLL is
   kept by requiring one of its symbols, i.e., by `-u` followed by the name
   of the function of remedy 3 with MinGW and by `/INCLUDE:` with MSVC. Note
   that the default behavior varies across toolchains, and even across OS
   distributions of the *same* toolchain, and that the options for a static
   library retain *everything* in it.
3. *Linking the module through its CMake target.* The `_cpp`
   macros also define, for each registered non-template class, an empty
   `extern "C"` function `SMSpp_force_load_<ClassName>`, and (since SMS++
   0.9.0) the CMake target of each SMS++ module makes whoever links it call
   the one named after the module, while the static libraries are linked
   whole ([§18.7](18-factories-netcdf.md#sec-18-7)). A program that links a
   module with `target_link_libraries()` therefore gets its registrations
   without doing anything; the first two remedies are for a program
   built otherwise.
4. *Letting the factory load the module.* With shared libraries, a
   class of a module that the program does not link is constructed all
   the same if a table of the plugins names it
   ([§18.8](18-factories-netcdf.md#sec-18-8)). The error then means that the
   module has not been built or installed, or that its table is not on the
   search path.

Since the types are resolved by name at run time, none of these failures can
be detected when the program is linked, and the message ("not present in
factory") is the same whichever of the causes above is at work.

## 18.3 Why netCDF {#sec-18-3}

SMS++ serializes `Block`s, `Configuration`s, `Solution`s,
`State`s and `Change`s to
[netCDF](https://www.unidata.ucar.edu/software/netcdf/), a binary,
self-describing, hierarchical file format, which fits the structure of the
framework in two respects. First, netCDF files are organized into nested
*groups*, which map directly onto the nested structure of a `Block` tree: a
`Block` serializes into a group and its sub-`Block`s into nested sub-groups,
recursively, and therefore the shape of the file mirrors that of the objects
in memory. Second, netCDF stores native binary arrays efficiently, which
suits the large numeric data (cost vectors, constraint matrices, scenario
trees) of the problems SMS++ targets far better than a text format such as
JSON would.

Since netCDF is a widely adopted standard, an SMS++ file can also be
inspected with general-purpose tools: the standard `ncdump` utility turns it
into readable text, `ncview` visualizes array data, and
[Panoply](https://www.giss.nasa.gov/tools/panoply/), a graphical viewer, shows
the groups and the arrays of a file.

## 18.4 The cost of netCDF groups {#sec-18-4}

The structural fit of [§18.3](18-factories-netcdf.md#sec-18-3) comes at a
price of which the user should be aware: creating a file with a very large
number of groups is rather inefficient, since netCDF groups are (apparently)
meant as an organizing device of moderate cardinality, and the cost of
writing a file grows rapidly with the number of groups in it.

The canonical serialization of a deeply or widely nested
`Block` tree may well incur this cost. The standard example
is the `Solution` of a `UCBlock`, which contains, among other things,
the `Solution` of a `NetworkBlock` *for each time instant*, and whose
canonical encoding would put each `NetworkBlockSolution` in its own
group. Since the number of time instants can be large (8760 for the
hours of a year), writing 8760 (or many more) groups per solution
makes solution files very slow to produce.

Two further facts make the matter worse. First, netCDF-C (up to
4.9.3 at least) crashes when a file gets its 32768-th group, and
therefore, past some size, the one-group-per-object encoding cannot be
written at all. Second, in a netCDF-4 file each passage from the
define mode to the data mode, which netCDF does by itself at the
first write after a definition, writes the metadata of the file
and flushes every dataset open in the process. Therefore, a `serialize()`
that writes its variables one at a time, as those of `Block` and
`Solution` do, costs a time quadratic in the number of
the variables of the file.

To cope with this, [`SMSnetCDF.h`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSnetCDF.h) provides a few general functions
that any `:Block` or `:Solution` can use to write a group made of
many parts ([`SMSnetCDF.h:2315-2471`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSnetCDF.h#L2315-2471)):

- `write_via_memory()` has a given function write each part into
  an in-memory netCDF file of its own (an `NcMemFile`), and then
  copies all of them into the destination group with
  `copy_group()`, which makes all the definitions before writing
any value, at the price of holding all the parts in memory together
([Lemma 18.1](18-factories-netcdf.md#lem-18-1) below gives the cost);
- `write_stacked()` writes the parts in the same way, but then
  *stacks* those whose netCDF trees are identical (values apart)
  into a single group, each variable of which gets a leading
  dimension `Stacked` indexed by the part (one stack per distinct
  tree, with the variables `PartStack` and `PartPosition` giving the stack
  and the position of each part when there are several). Hence, a file of
  many parts of few kinds has the groups of one part of each kind, however
  many the parts are. Stacks can also be nested (e.g., in the `Solution` of a
  multi-stage `Block` whose scenarios have stacked scenarios), in which case
  the dimension of a stack is `Stacked_n`;
- `read_stacked()` gives back the i-th part of a stack, rebuilt in
  an in-memory file, and `stacked_size()` the number of the parts
  in it.

With a netCDF-C earlier than 4.6.2, which has no in-memory files,
`write_via_memory()` writes each part directly in its sub-group,
`write_stacked()` does the same and returns `false`, and `read_stacked()`
throws `std::logic_error`. Also, `copy_group()` throws `std::length_error`,
without copying, if the destination file would have more than 32767 groups.

These functions are used in the standard example above: a `UCBlockSolution` writes the
`NetworkBlockSolution`s of all the time instants stacked in a single group
`NetworkBlock` when there is one for every time instant, and one group per
time instant (by `write_via_memory()`) otherwise
([`UCBlock.cpp:4006-4027`](https://gitlab.com/smspp/ucblock/-/blob/develop/src/UCBlock.cpp#L4006-4027)),
and the solutions of its units stacked in the group `UnitBlock`, with one
stack per tree (in practice, per type of unit). Similarly, the `Solution` of
a `TwoStageStochasticBlock` writes those of its scenarios stacked in the
group `ScenarioSolution`, and the `deserialize()` of both reads the stacked
and the one-group-per-part encodings.

The cost model behind these functions is the following, where we count
only the passages from the define mode to the data mode, each of which
costs a time proportional to the number of the datasets open in the process
(it writes the metadata of the file and flushes those datasets, the ones of
the other files too).

<span id="lem-18-1"></span>**Lemma 18.1.** *Let a group of $n$ variables be
made of $p$ parts of $n_1, \ldots, n_p$ variables, and let no dataset other
than those written here be open in the process while the group is written
(in particular, let the destination file hold no variable yet). Writing the
variables one at a time, each definition followed by its values, costs
$\Theta(n^2)$; writing each part into an in-memory file of its own in the
same way, and then copying all of them with all the definitions first, costs
$O\big(\sum_{k} n_k^2 + n\big)$, which is $O(n)$ when the size of the parts
is bounded by a constant.*

*Proof.* In the first case the $k$-th variable is defined when $k - 1$
are already there, and its first write causes a passage that costs
$\Theta(k)$; summing over $k = 1, \ldots, n$ gives $\Theta(n^2)$. In
the second case, part $k$ is written in a file of its own, whose
passages cost $\Theta(1 + \cdots + n_k) = \Theta(n_k^2)$ by the same
argument, since the files of the previous parts have been closed and, by
hypothesis, no other dataset is open; the copy makes
all the definitions and then one passage, of cost $\Theta(n)$, and
writes the values in a time linear in their size. If $n_k \le c$ for
all $k$, then $\sum_k n_k^2 \le c \sum_k n_k = c\, n$. $\square$

In practice, the writing is therefore linear, as the comments of
`SMSnetCDF.h` state, since the parts (the solution of a time instant, of a
unit, of a scenario) are small and of bounded size, while their number
grows with the instance. The stacking of `write_stacked()` saves instead on
the number of groups; by construction, a file of $p$ parts whose netCDF trees fall into $q$
distinct shapes has the groups of $q$ parts, whatever $p$ is, which
also keeps the file far from the limit of 32767 groups.

The quadratic term of Lemma 18.1 is also removed, without changing the
format, by `NcDeferredPuts` (since SMS++ 0.9.0). Within the life of an
object of this class, the `serialize()` functions of `SMSnetCDF.h` define
their variable at once and keep a copy of its values, which the `flush()`
of the object writes after all the definitions, in a single passage to the
data mode; the objects nest, each one writing the values deferred since it
was constructed. `Block::serialize( netCDF::NcFile & , int )` and
`Solution::serialize( netCDF::NcFile & )`, hence the serialization to a
file and to the image of a file, open one such scope, and
`write_via_memory()` and `write_stacked()` open one per part, which they
flush before the in-memory file of the part is closed. Writing the $n$
variables of a group then costs $O(n)$ passages' worth of time plus the
values, at the price of a copy of the values held until the `flush()`. For
instance, a `MultiStageStochasticBlock` of 21 `TwoStageStochasticBlock`
(some 5000 groups and 23000 variables) is written in memory and read back,
as the tester of the class does, in about 90 seconds instead of about 2200.
Of course, a value written by calling `NcVar::putVar()` directly is not
deferred, and its first write still causes a passage; hence, a `serialize()`
that writes many variables in this way keeps a part of the quadratic cost,
which it avoids by using the functions of `SMSnetCDF.h` instead.

We remark that `write_via_memory()` and `write_stacked()` are a facility that
a `:Block`/`:Solution` author calls in its own `serialize()` and
`deserialize()`, and which the framework does not apply by itself. Hence,
a high-cardinality `:Block` or `:Solution` written in the
one-group-per-object way keeps its number of groups, and the limit of
32767 of them, unless its author decides to write it stacked. Since the
stacked encoding is a different file format, the readers of the file
(including the ones outside SMS++) have to know it.

## 18.5 The serialization contract {#sec-18-5}

Serialization is symmetric and recursive. On the writing side,
`serialize( netCDF::NcGroup & group ) const` writes the object into the
given group; the `serialize()` of a `:Block` writes its own data and
then that of each sub-`Block` into a nested group, and therefore the
tree is written by one top-level call. Yet, the recursion is the business of
each `:Block`, since the base `Block::serialize()` and
`Block::deserialize()` only handle the attributes common to every
`Block` (the sub-`Block`s may be structured in groups with different
properties), and the `serialize()` of a `:Block` calls the one of the
base. There are convenience overloads that take a filename and create
the group structure of an SMS++ file.

On the reading side, the contract has two levels. The *static* `deserialize(
const netCDF::NcGroup & )` (or `new_Block()` with a group) reads the string
attribute `"type"` from the group, passes it to the factory (`new_Block`,
`new_Configuration`, ...) to construct an empty object of the right concrete
type, and then calls the *virtual* `deserialize` of that object to fill it in.
Hence, deserializing an object of a type not known at compile time requires
the class-name factory of [§18.1](18-factories-netcdf.md#sec-18-1), which
turns the stored `"type"` string into the right object. A group may also describe a `Block` *indirectly*, with
no `"type"` and a string attribute `"filename"`, which names the file (netCDF,
where the name can also give the position of the object, or text) from which
the `Block` is read. If both attributes are there, `"type"` takes precedence;
the same holds for a `Configuration`, a `Solution` and a `State`. Note that
`new_Block()` with a group returns `nullptr`, instead of throwing, if anything
goes wrong
([`Block.h:1307-1355`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L1307-1355)).

By the same `"type"` attribute, a `Configuration` file names an
`RBlockSolverConfig` ([Chapter 11](11-configuration.md#ch-11)), a serialized
solution a `CapacitatedFacilityLocationSolution`
([Chapter 9](09-solution.md#ch-9)), and a shipped `Change` a
`BinaryKnapsackBlockRngdChange` ([Chapter 16](16-change.md#ch-16)), which the
reader constructs with no compile-time knowledge of their type.

At the top level, an SMS++ netCDF file carries an `int` attribute
`SMS++_file_type`, one of the values of the enum `smspp_netCDF_file_type`
([`SMSTypedefs.h:163-220`](https://gitlab.com/smspp/smspp/-/blob/develop/include/SMSTypedefs.h#L163-220)),
which determines how its child groups are organized: `eProbFile` (child groups
`Prob_0`, `Prob_1`, ..., each with the three child groups `Block`,
`BlockConfig` and `BlockSolver`), `eBlockFile` (`Block_0`, `Block_1`, ...),
`eConfigFile` (`Config_0`, ...), `eSolutionFile` (`Solution_0`, ...) and
`eStateFile` (`State_0`, ...). The `deserialize()` that takes a filename
reads the object whose index is appended to the name in square brackets.
Besides `"type"`, the group of a `Block` has the optional attributes
`"name"`, `"ObjectiveWeight"` and `"ConstraintsWeight"` (the weights of
[§12.2](12-sub-block.md#sec-12-2), written only when they are not 1, and 1
when absent; `"ConstraintsWeight"` since SMS++ 0.9.0), and whatever the
specific `:Block` needs; the formats of the existing `:Block`s are
described in the SMS++ File Format Manual in the `doc/` folder of the
umbrella project.

Finally, a `Block` can also be written to, and read from, an image of a
netCDF-4 file in memory, with `void serialize( std::vector< unsigned char > &
image , int type = eProbFile ) const` and the static `Block::deserialize(
std::span< const unsigned char > image , unsigned int idx = 0 , Block * father
= nullptr , std::function< void( Block * ) > * f = nullptr )`, which need
netCDF-C 4.6.2 or later. This allows one, e.g., to copy a `Block` as it is
now, its changes included, without passing through the filesystem. The latter
returns `nullptr` if anything goes wrong, while the former throws and leaves
the image as it was. Through a pointer to a `:Block` that redefines
`serialize( netCDF::NcGroup & )`, which hides the other forms, the former is
called as `myBlock->Block::serialize( image )`
([`Block.h:1276-1304`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L1276-1304)
and [`Block.h:7332-7352`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L7332-7352)).

## 18.6 Idioms {#sec-18-6}

*Every concrete class in its factory.* A `:Block`, `:Solver`,
`:Configuration`, `:Solution`, `:Change` or `:State` that is meant to be
created from a string (and almost all are) must carry the
`SMSpp_insert_in_factory_h` / `_cpp_k` macro pair. Forgetting it makes the
class invisible to `new_X( name )`.

*The error "not present in factory".* If the
class carries the two macros, the error means that the registering
translation unit was left out by the linker or, for a module that the
program does not link, that no table of the plugins names the class. Link
the module through its CMake target, which keeps the registering units, or
use the linker options of [§18.2](18-factories-netcdf.md#sec-18-2); for a
plugin, check that the module is built or installed and
that its table is on the search path of
[§18.8](18-factories-netcdf.md#sec-18-8).

*Serializing the tree.* Since the `serialize()` and `deserialize()` of a
`:Block` recurse into its sub-`Block`s, a `Block` tree round-trips through a
single top-level call, on which one should build instead of serializing each
sub-`Block` separately. The `Configuration`s and the `Solution`s of the tree
are not part of it, and are written by their own `serialize()`.

*Acting on a `Block` before it is read.* The last argument `f` of
`new_Block( netCDF::NcGroup )` and of the `deserialize()` that end in it,
if not `nullptr`, is called on the newly minted `:Block` after the factory
has built it and before it reads its data, e.g., to give it something that
is not in the file. Only the `:Block` that is returned is passed to `f` (the
inner ones that it builds while reading itself are not, since
`deserialize( netCDF::NcGroup )` has no such argument). The same is done by
hand with `almost_new_Block()` (and `almost_deserialize()`), which returns
the `:Block` not yet read together with the group to read it from
([`Block.h:1358-1395`](https://gitlab.com/smspp/smspp/-/blob/develop/include/Block.h#L1358-1395)).

*`ncdump` for debugging.* When a serialized
`Block` does not deserialize as expected, `ncdump` on the file is
usually the fastest way to see what was actually written, including the `"type"`
attributes.

## 18.7 Factories across shared libraries {#sec-18-7}

When the modules are built as shared libraries (DLLs on Windows), the core
and each module are separate units of the dynamic linker, and two
requirements follow: every library has to reach the same map of each
factory, and the library of a module has to be kept by the linker of every
program that links it, although the program never names any of its symbols.

*One map per family.* A static member of a class, or a static local variable
of an inline function or of a template, that a header defines may exist once
per library that uses it. This is the case of the DLLs, each of which would
then have a map of its own, so that a class registered by the DLL of a module
would go into a map that the core never reads. Hence, each map is a static
local variable of a function defined once, in a source file of the core:
`f_factory()` of `Block`, `Solver`, `Configuration`, `Solution`, `Change` and
`State` is in `Block.cpp`, `Solver.cpp`, `Configuration.cpp`, `Solution.cpp`,
`Change.cpp` and `ThinComputeInterface.cpp`, respectively, and the maps of the
methods factory of [Chapter 15](15-methods-factory.md#ch-15) are in
`Block.cpp`. The DLLs built by the umbrella export all their functions
(`CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS`), but not their data, and therefore all
the libraries call the same function and reach the same map. Also, the factories of
the modules are defined in the same way, in a source file of the module: that
of `ScenarioGenerator` in
[`DiscreteScenarioSet.cpp`](https://gitlab.com/smspp/stochasticblock/-/blob/develop/src/DiscreteScenarioSet.cpp#L614-623),
those of `Stepsize` and `Deflection` in `SubGradSolver.cpp`, and that of
`NetworkBlock::NetworkData` in `NetworkBlock.cpp`. These, and the factory of
the rules of `SATSolver` (`SATBranchRule`, in `SATSolver.cpp`), are read
under the shared lock of the factories of the core (`SMSpp_factory_mutex()`,
see [§18.8](18-factories-netcdf.md#sec-18-8)), and the object is constructed
out of it, as `new_Block()` and `new_Solver()` do (since SMS++ 0.9.0), since
a plugin that registers one of their classes may be loaded meanwhile by
another thread; those of `NetworkData`, `Stepsize`, `Deflection` and
`ScenarioGenerator` (whose map `MultiStageScenarioGenerator` shares) read it
by `SMSpp_find_or_load()`, and therefore load the plugin of a class that the
program does not link, as those of the core do (since SMS++ 0.9.0).

*Keeping a library.* For each non-template class, the macros
`SMSpp_insert_in_factory_cpp_0` and `_1` define the empty function `extern "C"
void SMSpp_force_load_<ClassName>( void )`. The function `smspp_keep_module(
<target> [<name> ...] )` of `SMSppModule.cmake` (since SMS++ 0.9.0, as
`smspp_keep_modules()` below) generates a source, compiled
into every target that links `<target>`, whose static object calls
`SMSpp_force_load_<name>()` for each `<name>` (`<target>` if none is given)
when the program starts
([`SMSppModule.cmake:63-97`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/SMSppModule.cmake#L63-97)).
A module that has no non-template class named after it (e.g.,
`MCFClassSolver`, whose classes are `MCFSolver< ... >` and `MCFSolverState`)
defines that function by `SMSpp_define_force_load( <module> )`, as
`MCFSolver.cpp` does, or passes the name of one of its classes as `<name>`, as
`LagrangianDualSolver` does for the target of
`LagrangianDualRelaxationSolverML`. A library that provides a symbol to a
regular object of the link is kept by every linker, and therefore the library
of the module, with all its registrations, is loaded with the program. The
source is installed with the package configuration file of the module, and
hence a project that finds the module with `find_package()` and links it with
`target_link_libraries()` gets it as well. A static library, instead, loses
the objects that nothing names: `smspp_keep_modules()` makes each program and
shared library of the directory in which it is called (and of those below it)
link whole, by the `WHOLE_ARCHIVE` feature of CMake, the static libraries that
it reaches through its links, i.e., those of the build tree and the installed
ones of SMS++
([`SMSppModule.cmake:99-174`](https://gitlab.com/smspp/smspp/-/blob/develop/cmake/SMSppModule.cmake#L99-174)).
This needs CMake 3.30 or later; an older one stops the configuration with an
error, instead of linking an archive whole twice. Finally, the makefiles do the same
with the options of remedy 2 of [§18.2](18-factories-netcdf.md#sec-18-2)
(`--no-as-needed` on Linux, `-u` on Windows).

## 18.8 Plugins {#sec-18-8}

A class registered in a factory may also be in a shared library that the
program does not link at all, a *plugin* (since SMS++ 0.9.0). When
`new_Block()`, `new_Solver()`, `new_Configuration()`, `new_Solution()`,
`new_Change()` or `new_State()` is given the name of a class that its
factory does not hold, it looks for the plugin that registers it and loads
it, which registers its classes as if it were linked, and then looks again
(the last four since SMS++ 0.9.0). The entry points are

```cpp
bool SMSpp_load_plugin( const std::string & classname );
std::shared_mutex & SMSpp_factory_mutex( void );

template< class F >
F SMSpp_find_in_factory( const std::map< std::string , F > & factory ,
                         const std::string & classname );
template< class F >
F SMSpp_find_or_load( const std::map< std::string , F > & factory ,
                      const std::string & classname );
template< class F >
std::vector< std::string > SMSpp_factory_names(
                            const std::map< std::string , F > & factory );

static bool Solver::has_Solver( const std::string & classname );
static std::vector< std::string > X::get_factory_names( void );
```

where `X` is any of `Block`, `Solver`, `Configuration`, `Solution`,
`Change` and `State` (the last four since SMS++ 0.9.0), and the three
templates are what their factories, and any other one made with the macros
of [§18.1](18-factories-netcdf.md#sec-18-1) (e.g., those of the modules),
call on their own map (since SMS++ 0.9.0); the last parameter of
`SMSpp_find_or_load()`, `bool resolve = true`, leaves out RESOLVE for a
caller that only asks whether a name is a class of the factory, as
`ComputeConfig` does with the token after an override block, which may be
the name of its extra `Configuration` or the next item of the enclosing
container.

*Tables.* The plugin that registers a class is found in the *tables*, the
files with extension `.smspp`, each line of which is the name of a class and
the file of its plugin, relative to the directory of the table, but the
first, which is `@core` followed by the version and the build identifier of
the core that wrote it, as `SMSpp_core_identity()` gives them (since SMS++
0.9.0). The build identifier is the one that the linker writes in the file
of the core (the GNU build-id of ELF, the `LC_UUID` of Mach-O, the CodeView
GUID of a DLL linked with `/DEBUG`), which a new link changes and a change
of the run paths (by `cmake --install` or by conda) keeps. A table of
another core is not read, since its plugin is linked to another build of
the core, with which it may not work (or, on Windows, whose DLLs have no
version in their name, it may load another core beside the one that runs):
a class named only there makes `SMSpp_load_plugin()` throw
`std::runtime_error`, telling the table and its core. A field that either
side does not know (`-`, e.g., the version with the makefiles, which do not
derive it, or the build identifier where the linker writes none) is not
compared, and a table with no such line, of an older core, is read. The
writes them after the link, by the tool `smspp_plugin_names` of the core,
which loads the shared libraries that the plugin links (whose classes are
not its own) and then the plugin, and lists each class that the plugin has
registered in any factory (only each `:Block` and `:Solver` before SMS++
0.9.0): the macros of [§18.1](18-factories-netcdf.md#sec-18-1) record
each class they register by `SMSpp_record_class()`, whatever its factory
(that of `Block` or that of `Stepsize` of a module), and the tool writes
those that the plugin adds to `SMSpp_recorded_classes()`, so that it knows
no factory by name. This tool runs with OpenBLAS on one
thread, since a plugin linked to OpenBLAS would otherwise start one thread
per core, whose buffers may not fit under a limit on the address space
(`ulimit -v`) of a machine with many cores.

The shared library of every module is a plugin, whose table is written in the
directory of the plugins of the build tree and next to the library (with the
makefiles, since SMS++ 0.9.0, in `SMS++/obj/`, next to `libSMS++`), and is
installed with it; a static library is no plugin. A library that nothing
links becomes a plugin by `smspp_plugin( <target> )`, and a class that wraps
an optional external library (e.g., a solver that may be missing) is put by
`smspp_backend( <module> <name> <var> )` in a plugin `<name>` of its own,
which links the library of the module and the external one, so that neither
the library of the module nor the programs that link it need the external
library; with static libraries, instead, the class stays in the library of
its module, and every program that links the module needs the external
library (i.e., each solver found by the build is then a dependency of the
programs). The plugins of this kind are those of
[Table 18.1](18-factories-netcdf.md#tab-18-1), i.e., the back-ends of
`MILPSolver` and (since SMS++ 0.9.0, before which they were in the library
of their module) the classes of the other rows; hence, a program built
where an external library is missing runs with the plugins that are there.

A class may also open its external library only when it is used, instead
of linking it (since SMS++ 0.9.0), so that it is built, and its plugin
loaded, where the library is not there; this is what `GRBMILPSolver`
and `CPXMILPSolver` do with `MILPSolver_GUROBI_RUNTIME` and
`MILPSolver_CPLEX_RUNTIME` ([§2](02-installation.md)). The
entry points are

```cpp
const void * SMSpp_load_library( const std::vector< std::string > & names ,
                                 const std::vector< std::string > & dirs ,
                                 std::string * tried = nullptr );
SMSpp_library_function SMSpp_library_symbol( const void * library ,
                                             const std::string & name );
void SMSpp_set_usable( const std::string & classname ,
                       bool ( * usable )( void ) );
bool SMSpp_is_usable( const std::string & classname );
```

`SMSpp_load_library()` tries each of the names of the library, without
the decorations of the system (e.g., `gurobi140` for `libgurobi140.so`,
`libgurobi140.dylib` and `gurobi140.dll`), in each of the directories
given and then where the system looks for libraries, and keeps the
library loaded until the end; `SMSpp_library_symbol()` gives a function
of it by its name. A class whose library may be missing tells the
factories, from its `static_initialization()`, the function that says
whether the library is there (`SMSpp_set_usable()`), and
`Solver::has_Solver()` answers false for it when it is not, so that who
picks the first `:Solver` of a configuration that can be used passes over
it, while `new_Solver()` constructs it all the same and its constructor
throws saying why. The same function may also say whether the license of
the library is there, as those of `GRBMILPSolver`, `CPXMILPSolver` and
`MOSEKMILPSolver` do (since SMS++ 0.9.0): a `:Solver` without it is
constructed, but its solves fail.

A class may instead run an external program (e.g., a solver that is only
an executable), for which the core has the class `SMSppRunner` of
`details/SMSppRunner.h` (since SMS++ 0.9.0): its `run()` starts the program
with no shell, the arguments as a vector and an explicit environment, the
standard input from the null device and the two outputs merged (or, with
`Options::merge_error` false, the standard error left as that of the
program, for an output that the caller parses) and given to a function of
the caller as they come, in a group of processes of its own (a Job Object
on Windows), and ends the group at a timeout or when a function of the
caller asks it to stop; `search_path()` finds an executable in the
`PATH`, with the extensions of `path_extensions()` (those of `PATHEXT` on
Windows). `FlatZincCSPSolver` of `CSPBlock` and `FastDownwardSolver` of
`PlanningBlock` run their programs by it. Under POSIX the command is started by
`posix_spawn()`, which copies no memory of the program, gets no descriptor
of the program but the three standard ones, and has the default action of
the signals that the program handles and of `SIGCHLD`, `SIGPIPE` and
`SIGXFSZ`; the runner installs no handler of `SIGCHLD`, as it asks
`waitid()` every 10 ms whether the command has ended. A process that leaves
the group (by `setsid()` or `setpgid()`) is not reached under POSIX, and
where the C library has neither `POSIX_SPAWN_CLOEXEC_DEFAULT` (macOS) nor
`posix_spawn_file_actions_addclosefrom_np()` (glibc 2.34, FreeBSD) a
descriptor that another thread opens without `O_CLOEXEC` while the command
starts may reach it; OpenBSD and NetBSD are tested only through the branch
that the environment variable `SMSpp_RUNNER_CLOSE=2` forces on Linux
(`Runner_test`, `RunnerPosix_test`).

<span id="tab-18-1"></span>**Table 18.1.** The classes that wrap an
optional external library, each in a plugin of its own when the libraries
are shared.

| Module | Plugin | Classes | External library |
|---|---|---|---|
| `MILPSolver` | one per back-end, named as its class | `CPXMILPSolver`, `GRBMILPSolver`, `SCIPMILPSolver`, `HiGHSMILPSolver`, `PIPSMILPSolver`, `DAQPMILPSolver`, `QPOASESMILPSolver`, `ClarabelMILPSolver`, `MOSEKMILPSolver`, `ProxQPMILPSolver`, `PIQPMILPSolver`, `OSQPMILPSolver`, `QPMADMILPSolver`, `QuadProgMILPSolver`, `HPIPMMILPSolver`, `PERMONMILPSolver`, `PDHCGMILPSolver` (since SMS++ 0.9.0) | the solver of each |
| `MCFClassSolver` | `MCFCplexSolver` | `MCFSolver< MCFCplex >` | CPLEX, through the library `MCFClass::MCFCplex` |
| `SVMBlock` | `LIBSVMSolver`, `LIBLINEARSolver` | the same | LIBSVM, LIBLINEAR |
| `SATBlock` | `CaDiCaLSATSolver`, `MiniSATSolver` | the same | CaDiCaL, MiniSat |
| `HQPBlock` | `HQPDAQPSolver` | the same | DAQP |

The libraries of the modules that link Torch (`BundleSolverML` and
`LagrangianDualSolverML`) are, instead, plugins as those
of the other modules. A program that asks the factory for its `:Block`s or
its `:Solver`s by name, without naming their classes in its code, links the
libraries of their modules by `smspp_link_modules( <target> <name> ... )`,
which links only those that are static, the shared ones being loaded as
plugins (since SMS++ 0.9.0). Thus, `block_solver` links the core alone, and
neither it nor `mcfblock_solver`, `cflblock_solver`, `svm_solver` and
`planningblock_solver` need CPLEX, Gurobi, SCIP, HiGHS, StOpt, Torch,
LIBSVM or a SAT solver to start, each plugin being loaded only by the run
that asks for one of its classes. A program that names such a class in its
code still links its library (e.g., `investmentblock_solver`, which uses
`SDDPBlock` and `SDDPSolver`, and hence StOpt). Every program that
calls `smspp_copy_runtime()` (e.g., the tests of the modules and of the
umbrella) depends on the
target `smspp_plugins`, which builds all the plugins made by
`smspp_plugin()`; hence, building a program alone (`cmake --build build
--target <program>`) builds the back-ends it may load as well.

The makefiles ([Chapter 2](02-installation.md#ch-2)) make the plugins of
[Table 18.1](18-factories-netcdf.md#tab-18-1) too (since SMS++ 0.9.0), by
`SMSppSOplugin` of
[`SMS++/lib/makefile-shared`](https://gitlab.com/smspp/smspp/-/blob/develop/lib/makefile-shared),
wherever the objects of their module go in its shared library, as they do
in the `makefile-c` of a module and in the programs of the tests and of the
tools, which put their objects in the libraries by `SMSppSOlib`; the tables
are written in `SMS++/obj`, next to `libSMS++`, by the same tool
`smspp_plugin_names`. The libraries of the other modules are no plugins
there, and a program that links the objects of a module as they are (by its
`makefile-s`) links its back-ends and their libraries as well, as the static
build does (`SMSppSTATIC`), which makes no plugin. Finally, the tables are
looked for in a *search path* made of the directories of the environment
variable `SMSpp_PLUGIN_PATH` (separated as in `PATH`), the directory of the
plugins of the build tree, that of the library of SMS++ and (where this is a
DLL among the programs) that of the libraries of its installation, in this
order. The directory of the plugins of the build tree is in the search path
only when the library of SMS++ that runs (or the program that a static one
is linked into) is in the build tree, or in the prefix of an installation
that holds the tree, as the one of `INSTALL.sh` does (its tree being the
directory `build` of the prefix, so that a module built again there is
found without installing it again), and only when no directory from it up
to that tree or prefix is writable by others: the real paths of the file,
taken at run time, are compared with those that the tree and the prefix
have when the tree is configured, and the paths of the tree are never
looked up again. Hence, a core installed elsewhere never reads that
directory, whose path it keeps, whether the tree has been removed, is
stale, or has been made again at the same path by another user; the last
case is a real one where a package recipe builds in the directory of the
temporary files (as Homebrew does, in `/private/tmp`), since a table put
there would make the program load a library of whoever made the directory.
Likewise, a directory of the search path that others may write in is not
read. Who the others are depends on the system (`SMSpp_dir_open_to_others()`
in `SMSFactoryDir.h`, whose two implementations the build chooses): under
POSIX, anyone, if the permissions of the directory let anyone write in it;
on Windows, anyone but the user that runs, the administrators, the system
and the installer of Windows (TrustedInstaller), if he owns the directory or
an entry of its access list grants him the right to write, to append, to
delete a child, to delete the directory itself (by which he renames it and
puts another at its path; since SMS++ 0.9.0), or to change the list or the
owner. Nor is a directory read, whatever the directory of the tables, if
others may replace it or a directory above it, i.e., rename it and put
another at its path (since SMS++ 0.9.0; `SMSpp_dir_replaced_through()`):
under POSIX, if anyone may write in its parent and the parent has not the
sticky bit (with which, as in `/tmp`, only the owner of an entry, the one
of the parent and the superuser may rename the entry); on Windows, if the
others just said own it, or may delete it or change its list or owner, or
own its parent, or may delete an entry of the parent or change its list
or owner (the right to add a directory, which every
authenticated user has in `C:\`, does not suffice to take away the one
there); the root of a file system (`/`, or `C:\` and every other volume
of Windows), whose rights are the system's, is not asked as a parent; the
error then tells the parent, or the directory itself, and the
command that closes it. Under POSIX the owner and the group of the
directory, and of every directory above its real path, are asked as well
(since SMS++ 0.9.0; `SMSpp_path_owner_untrusted()`, as for the resolver
below): a directory that belongs to another user than the one that runs and
the superuser, or that a group which is not trusted may write in, is not
read, since its owner or the members of the group could put a table there,
and the error tells the command that closes it (`chown` to the user, which
root runs, or `chmod g-w`); hence the tables of an installation shared by a
group that may write in it are not read, unless the group is trusted. The
group of a directory above that has the sticky bit (as `/tmp`) is not
asked, since its members may not rename an entry of another, and a group
whose members may already become the superuser is trusted (the group 0 and
those named `admin`, as the one of macOS that may write in the prefix of
Homebrew, `wheel` and `sudo`). The
rights matter most on Windows, where `C:\` lets every authenticated user create a directory and
change what is in those that he has not made: `INSTALL.ps1` closes the root
that it makes (`C:\smspp-project` by default) by `icacls`, which leaves the
full control to the user, the administrators and the system and the right
to read to the Users, and closes again a root that it finds open, as
`INSTALL.sh` does by `chmod o-w`; both close in the same way the
directories that they install a dependency in (on Windows `C:\vcpkg`,
`C:\IBM`, `C:\torch` and the prefixes of the installers of the modules,
e.g., `C:\gurobi`, where the back-ends of `MILPSolver` open their DLLs at
run time) when they make them, leaving as it is a directory of the user
that is open (since SMS++ 0.9.0). When a class is named only by tables that
are not read for this reason, `SMSpp_load_plugin()` throws
`std::runtime_error`, telling the directory and the command that closes it,
rather than leaving the factory to say that the class is not there (since
SMS++ 0.9.0; `PluginBuildDir_test` checks both layouts, and
`PluginDirPerms_test` a directory of the search path, also through its
parent).

<span id="alg-18-1"></span>**Algorithm 18.1** (loading the plugin of a
class).

```text
 1  function LOAD-PLUGIN(c)
 2     lock the factories exclusively
 3     if the tables have not been read yet then
 4        for each directory d of the search path, in order do
 5           for each table t in d do
 6              for each line (name, file) of t do
 7                 if others may write in d (or above it), or replace d
                       or a directory above it, or (under POSIX) d or a
                       directory above it has an owner or a group that is
                       not trusted, then
 8                    if name ∉ R then R[name] ← d
 9                 else if name ∉ T and t is of the core that runs then
                       T[name] ← the file, as a path in d
10        mark the tables as read
11     if c ∉ T and c ∈ R, or c is only in tables of another core, then
          throw runtime_error, telling R[c] or the table
12     if c ∉ T or T[c] has been loaded then return false
13     load T[c], its symbols global and resolved at once
14     if the loading fails then throw runtime_error
15     record T[c] as loaded;  return true
```

<span id="alg-18-2"></span>**Algorithm 18.2** (constructing an object of
a factory by name).

```text
 1  function NEW(c)
 2     c ← c without whitespace and enclosing parentheses
 3     F ← the constructor of c in the factory, read under the shared lock
 4     if F = none then
 5        LOAD-PLUGIN(c)
 6        F ← the constructor of c in the factory, read under the shared lock
 7     if F = none then RESOLVE(c);  throw invalid_argument
 8     return F()                             ▷ out of the lock
```

[Algorithm 18.1](18-factories-netcdf.md#alg-18-1) is implemented by `SMSpp_load_plugin()`
([`SMSFactory.cpp:175-322`](https://gitlab.com/smspp/smspp/-/blob/develop/src/SMSFactory.cpp#L175-322)), and [Algorithm 18.2](18-factories-netcdf.md#alg-18-2) by
`SMSpp_find_or_load()` (lines 3-7), which the six `new_X()` call;
`Solver::has_Solver()` runs lines 2-6 and returns
whether $F$ is there and the class is usable (`SMSpp_is_usable()`, since
SMS++ 0.9.0), and `false` if LOAD-PLUGIN throws. The registration of
the classes happens at line 13, where loading the library runs its static
initialization ([§18.1](18-factories-netcdf.md#sec-18-1)). A plugin is never
unloaded, since its classes may be in use (in the factories and in the
static objects) until the end of the program. All the six factories load
plugins (those of `Configuration`, `Solution`, `Change` and `State` since
SMS++ 0.9.0; before, their classes were registered only when the library
that holds them was loaded, by linking it or as the plugin of one of its
`:Block`s or `:Solver`s), so that, e.g., a program that reads a
`UCBlockSolution` or a `BundleSolverState` from a file before any `:Block`
or `:Solver` of its module finds it (`PluginFactories_test`).

The registrations of the classes linked into the program are made before
`main()`, with no lock. Every other write into the six factories is made at
line 13, under the exclusive lock, while their readers
(lines 3 and 6 of [Algorithm 18.2](18-factories-netcdf.md#alg-18-2), and `get_factory_names()`) hold the lock
shared. The construction of the object (line 8) is made out of the lock,
which therefore protects only the maps. The following statement collects
what this gives to concurrent callers.

<span id="lem-18-2"></span>**Lemma 18.2** (Construction on demand). *Let $c$
be the name of a class that the program does not link and that only the
library $f$ registers. Let the first directory of the search path whose
tables name $c$ have only one table that names it, and let $f$ be the file
that this table gives for it, as the tables are when they are first read in
the run. Then, however the steps of the threads that call `NEW` and
`has_Solver()` interleave, (i) no thread reads a map of the
six factories while another one writes it, (ii) $f$ is loaded at most once,
and (iii) `NEW`($c$) returns an object of class $c$ if $f$ can be loaded,
and throws `std::runtime_error` if it cannot.*

*Proof.* (i) After `main()` has started, a map is written only by the static
initialization of a library, which runs at line 13 of [Algorithm
18.1](18-factories-netcdf.md#alg-18-1) under the exclusive lock, while every
read is made under the shared lock, and the two exclude each other. (ii) The
test of line 12 and the record of line 15 are made in the same critical
section, and the record follows every successful load. (iii) By the choice of
$f$ and since the tables are read once, $T[c] = f$ at every call. If $c$ is
found at line 3 of [Algorithm 18.2](18-factories-netcdf.md#alg-18-2) the claim
holds, since only $f$ registers $c$. Otherwise, let $f$ be loadable. The call
of LOAD-PLUGIN at line 5 either loads it, registering $c$ before the lock is
released, or finds it loaded by another thread, which has registered $c$
before releasing the lock that this call has acquired afterwards; in both
cases line 6 finds $c$. If $f$ cannot be loaded, it is never recorded at line
15, and every call of LOAD-PLUGIN($c$) throws at line 14. $\square$

If no table names $c$, LOAD-PLUGIN returns `false` and `NEW` throws
`std::invalid_argument`, as it would without plugins, after RESOLVE, i.e.,
`SMSpp_resolve_class()`, has said how to get $c$ (see below). Since the tables are
read once per run, a table written after the first reading is not seen until
the next run. Both hypotheses of the lemma are needed, since a class
registered by two libraries is constructed by the one of them that has been
loaded last, whose registration replaces the other; likewise, the tables of a
directory are read in an unspecified order, and the first one that names $c$
is kept. Furthermore, the same static initialization writes the methods
factory and the factories of the modules of
[§18.1](18-factories-netcdf.md#sec-18-1) (e.g., of `ScenarioGenerator` and
`Stepsize`), which are read under the shared lock as well; hence, (i) also
holds for them. Of course, RESOLVE only writes a line and builds nothing,
and LOAD-PLUGIN and RESOLVE are called with no lock of the factories held;
thus, `NEW` may be called anywhere, also in the `compute()` of a `:Solver`
whose `Block` is `read_lock()`-ed, but not in the static initialization of
a class, which runs at line 13 of [Algorithm
18.1](18-factories-netcdf.md#alg-18-1) under the exclusive lock.

Consequently, a program linked to the core alone can construct any object
of the six factories (a `:Block`, a `:Solver`, a `:Configuration`, a
`:Solution`, a `:Change` or a `:State`) of the modules whose tables are on
the search path, e.g.,
those built in the same build tree or installed with the core. A program
that applies a configuration naming a `:Solver` can call `has_Solver()` first,
and leave out (with a message) one whose module, or external library, is not
there.

*The class of a module that is not there.* Before throwing, the six
`new_X()` call (since SMS++ 0.9.0, the last four since SMS++ 0.9.0)

```cpp
bool SMSpp_resolve_class( const std::string & classname );
```

which looks for $c$ in the *map of the classes*, the file
`smspp-classes.tsv` that the core keeps in `SMS++/lib`, copies in the
subdirectory `smspp` of the directory of the plugins of the build tree (with
the makefiles, in `SMS++/obj/smspp`) and installs in `<libdir>/smspp`, and
which is looked for in the subdirectory `smspp` of each directory of the
search path of the tables, the first one found being read. On Windows,
`smspp_copy_runtime()` copies the map of an installed core, together with
the DLLs, into the subdirectory `smspp` of the directory of the program
(since SMS++ 0.9.0), since the copy of the core next to the program looks
for it there, and not in `<libdir>/smspp`. Each line of the
map gives the name of a class, as the factories normalise it, the module
that has it (whose option is `BUILD_<module>`), the target of its library
(e.g., `HiGHSMILPSolver`, the plugin of the back-end, for
`HiGHSMILPSolver`), the acronym of the packages of the module
(`libsmspp-<acronym>`, `-` if it has none), the modules it needs, the
external libraries that the class needs, by the names of `packages.tsv`
(e.g., `highs`), and whether the repository of the module is private. An
external that the class needs at run time only, i.e., one without which its
target is built all the same, is written `<name>:run`, followed by
`=<option>` when the target is so only with an option of CMake on: such
are the libraries of CPLEX and Gurobi for `CPXMILPSolver` and
`GRBMILPSolver` (`cplex:run=MILPSolver_CPLEX_RUNTIME`,
`gurobi:run=MILPSolver_GUROBI_RUNTIME`), which open them when they are used
under those options, so that whoever builds the module reads in the map the
option to turn on, and the
programs that a class runs, the bundle of MiniZinc for `FlatZincCSPSolver`
(`flatzinc:run`) and Fast Downward, or Scorpion, for `FastDownwardSolver`
(`fastdownward:run`), while `MOSEKMILPSolver`, which links MOSEK, has
`mosek`. The map is written out of the sources of the modules by
`packaging/gen_class_map.py` of the umbrella, which leaves out a class whose
registration an `#ifdef` of a macro that the `CMakeLists.txt` of the module
does not define skips (e.g., `MCFSolver<CS2>` without `HAVE_CSCL2`), so that
the map never sends one to build a module that would not give it, and
takes a class registered by hand by its `SMSpp_record_class()` (e.g.,
`PrimalDual` of `SubGradSolver`, which is in two factories); its
`--check <build>` fails when a table of the plugins of the build (those of
`SMSpp_PLUGIN_DIR`, where no plugin of a test goes) has a class that the map
written from the sources has not, or has it in another target, and warns
when the map in `SMS++` is not that one, as it is between the pin of a
module with a new class and the merge of the merge request below (its
`--check` with no build fails then). Nobody
writes the map by hand: on every push to `develop` of the umbrella, i.e.,
when a module that adds or removes a class is pinned, the workflow
`Class map` (the job `class-map` when GitLab runs the pipeline) writes it
out of the modules pinned and, if it has changed, proposes it by a merge
request of `SMS++` and one of the umbrella that pins it, and `init.sh` of
ModuleTemplate writes it when it registers a new module. The same
script copies in `SMS++/lib` the tables `deps.tsv`, `packages.tsv` and
`toolchains.tsv` of the umbrella, which the core installs with the map in
`<libdir>/smspp` (their names are too generic for `<libdir>` itself), so
that the installers of the modules (`tools/install_*.sh`) find them there;
the workflow `Deps bump` of the umbrella brings them up to date in both, and
`--tables --check`, which needs `SMS++` alone, checks the copies on every
push (the workflow `Tables` and the job `class-map-tables` of GitLab). It
also copies `channels.tsv` of the umbrella, the table of the channels of
the core and of what gets a module in each, which the core copies and
installs next to the map and from which the line below is written, so that
a new channel is a new record of the table and no change of the code (as
were those of Homebrew, MSYS2, Conan, Nix and xmake, since SMS++ 0.9.0); a
record `<channel>+externals` is taken instead of that of its channel for a
target that needs external libraries at build time, which is how the
installation of `INSTALL.sh` names the options that have left them out.
Next to the map the core also installs (since SMS++ 0.9.0) the *pins* of
the umbrella that built it, `smspp-pins.tsv`, each line of which gives the
path of a submodule (nested ones included, e.g., `MCFClassSolver/MCFClass`,
where their parent is checked out), the URL of its repository, the relative
ones of `.gitmodules` being resolved against the repository of the umbrella
on GitLab, and the commit that the umbrella pins; whoever adds a module to an
installed core thus fetches it at the commit the core was built with. The
configuration of the core writes it out of the gitlinks when the umbrella is
a checkout of git, and copies otherwise the one that `packaging/tarball.sh`
puts at the root of a tarball, which has no `.git`; both are written by
`SMS++/cmake/SMSppPins.cmake`, and a core built out of the umbrella has none.

If the map has $c$, `SMSpp_resolve_class()` writes one line on `std::cerr`,
which says that $c$ is in the module, or, when the tables have other classes
of the module, in a target that the module has been built without, with the
external libraries that it needs (those needed at run time only said as
such), and how to get it where the core runs:

- in a program that a static core is linked into, the library to link,
  `SMS++::<target>`;
- with the core of a build tree of the umbrella (the subdirectory `SMS++`
  of the project `SMS++_project`, not a core that another project takes
  by `FetchContent` or `add_subdirectory`, which gets the line of the
  last case; since SMS++ 0.9.0), the commands that build the module there,
  `cmake -DBUILD_<module>=ON <tree> && cmake --build <tree> --config
  <type> --target <target>`, where `<type>` is the type of the build of the
  core (a generator of several configurations, such as the one of Visual
  Studio, would otherwise build the module as Debug next to a Release
  core);
- with the core of an umbrella built by the makefiles (a checkout of git
  whose `CMakeLists.txt` makes the project `SMS++_project`), the command that
  gets the sources of the module, `git -C <umbrella> submodule update
  --init --recursive <module>` (`--recursive` for the submodules of a
  module, e.g., `MCFClass` in `MCFClassSolver`), and its `lib/makefile-c`
  to include in the makefile of the program;
- with the core installed by `INSTALL.sh` (`INSTALL.ps1` on Windows), the
  same commands followed by `cmake --install <tree> --config <type>`, or,
  when the class needs an external library to be built, the script run
  again without the option `--without-<name>` (`-without<Name>`) that has
  left it out;
- with the package of conda (a record of a package `smspp` in the
  `conda-meta` above the directory of the library that lists the library,
  so that a core installed by `cmake --install` in an environment of conda
  or pixi is not taken for it), or with the package of a channel, named
  at build time by the option `SMSpp_CHANNEL` of the core (`aur`, `msys2`,
  `conan`, `nix`, `spack` and `xmake`, which their recipes in
  `packaging/` set since SMS++ 0.9.0, and `apt`, `vcpkg` and `brew`, which
  the packaging of the PPA, the port of the registry of vcpkg and the
  formula of the tap of Homebrew set from the same release) or at run time
  by the environment variable of the same name, which comes first,
  the package of the module (e.g., `sudo apt install libsmspp-ucblock`, the
  option `smspp/*:ucblock=True` of Conan, `smspp.override { modules = [
  "ucblock" ]; }` of Nix), or the umbrella with `-DBUILD_<module>=ON` when
  the channel has no package of the module (the package of conda has all the
  modules it builds, as those of Homebrew and MSYS2 do);
- otherwise, the umbrella with `-DBUILD_<module>=ON`, or `INSTALL.sh`.

Paths are quoted as the shell of the system wants them. The line is written
once per class and run, and nothing is written for a class that the map has
not (e.g., one of the program, which is no module of SMS++), nor for a
record whose module, target, acronym or lists have characters other than
ASCII letters, digits and `_+-` (and the `:run` of an external), whatever
the locale of the program, since they go into commands and the map may come
from any directory of `SMSpp_PLUGIN_PATH`, nor by
`has_Solver()`, whose caller asks whether a `:Solver` is there and goes on
without it. `ClassMap_test` checks the line of each case, and
`PluginBuildDir_test` the channel of conda.

With the environment variable `SMSpp_RESOLVE` set to `on` or `1` (it is
off by default), in the build tree of the umbrella and in the installation
of `INSTALL.sh`, `SMSpp_resolve_class()` builds the module instead (the
resolver, since SMS++ 0.9.0, on Linux and macOS): it turns its option on
by `cmake`, whose configuration also clones its submodule if missing,
builds its target (in the installation, all of the module, then installs
it), with the jobs of `CMAKE_BUILD_PARALLEL_LEVEL` or as many as the
threads of the hardware, reads the tables again and loads the plugin of
the class, which the factory then constructs; if the configuration or the
build fails, it turns the option off again, when it was off. The commands
run under `SMSppRunner`, with no prompt of git, their output in the file
`smspp/smspp-resolve.log` of `XDG_STATE_HOME` (or of `~/.local/state`);
one process at a time builds in a tree, by a lock on its file
`.smspp-resolve.lock`, and each module is tried at most once per run, so
that the times of the run include the build, as the line that ends it
says. The resolver does not build under a channel of packages, under MPI
(the variables of the launchers of Open MPI, MPICH, Intel MPI, MVAPICH and
PMIx are set), on Windows, or where others may write or replace the tree
or its sources, up to the prefix of the installation (as for the tables);
it then writes the line, and a second one that says why.

Since the resolver runs the CMake code of the tree, it also asks who owns
it (since SMS++ 0.9.0): every directory from the real path of the build
tree and of the sources up to the root, and the `CMakeLists.txt` and the
config of git of the umbrella, of `SMS++` and of the modules to build
(those that the module needs included, as the map says), must belong to
the user or to root, and a group may write in them only if it is the
private group of the user (named as the user, with the uid of the user as
its identifier, as `USERGROUPS_ENAB` makes them) or a group that may write
in a directory of the `PATH` of root (by `ENV_SUPATH` of `/etc/login.defs`,
else by `/etc/paths`, else the usual six directories), whose members may
already put there a program that root runs, or one whose members may
already become the superuser (the group 0, `admin`, `wheel` and `sudo`);
the group of a directory above with the sticky bit is not asked, as for
the loader. Otherwise the
second line names the path and the command that closes it (`chmod g-w`,
or `chown` to the user, which root runs). This is
`SMSpp_path_owner_untrusted()` of `SMSFactoryDir.h`. It is a heuristic:
the `PATH` of `sudo`, of systemd and of cron is not read, and the right to
write that an access list of macOS or of NFSv4 gives is not seen, as the
permissions do not show it. The resolver does not check the CMake code of
the packages that `find_package()` finds, nor the hooks of git, which the
configuration runs as well. The loader asks the same of the directories
of the tables and of the map, as said above.

When the build of a module in the build tree of the umbrella does not give
the class (since SMS++ 0.9.0), because an external that the class needs at
build time is missing, the resolver installs that external by the installer
of a module and builds again; in the installation of `INSTALL.sh` it does
not, and the first line gives the option of the script that installs it. The installer is the one that `packages.tsv` of the umbrella names
for the manager of the toolchain of the core (the record
`@<Module>/<what>[:<backend>]`, i.e., `<Module>/tools/install_<what>.sh
--backend=<backend>`), the toolchain being the record of `toolchains.tsv`
whose C++ compiler is the one of the build; it runs with the fallback
version of `deps.tsv`, which the CI tests, in a prefix of the user,
`smspp/externals` of `XDG_DATA_HOME` (or of `~/.local/share`), and never
with `--system`. The resolver then configures with the `<NAME>_ROOT` that
the installer writes in its file of the environment, and builds again
(PyTorch included, by the installer of `BundleSolver`). An external that
no installer of a module installs for the toolchain of the core, one for
which the installer exits with 3 (it cannot be installed there), and one
whose record of `packages.tsv` has `yes` in its column `license` (CPLEX,
Gurobi and MOSEK, whose installation accepts a license for the user, which
a program does not do in place of the user) are left to the user, and the
second line says why. The externals needed at run
time only (MiniZinc, Fast Downward), whose targets build without them, are
not installed.

Next to the lock, the journal `smspp-resolve.journal` (since SMS++ 0.9.0)
records who builds (the host, with the namespace of its processes on
Linux, the identifier of the boot, the process and its start time, by
`SMSFactoryProc.h`), the class, the entry of the option of the module in
the cache as it was and, while a command runs, the group of its processes
and the start time of its leader, which `SMSppRunner` gives to the
function `Options::started` as soon as the command exists. The next
resolution in the tree that finds the journal of a process gone (another
boot, or no process with its identifier and its start time, e.g., one
killed by `SIGKILL`), or of one whose command was stopped, kills the group
of the command that it left running, if its leader still has that start
time, puts the option back as it was (off if it was missing) unless the
tables have the class, and removes the journal; the journal of a living
process, or of another host, is left, and the second line names it. A
process that dies between the start of a command and the record of its
group leaves that command unmarked; this window is left open, since
`cmake` writes on its pipe within its first step and dies there by
`SIGPIPE`. A program whose interrupt does not reach the commands of the
resolver, which run in a group of processes of their own (e.g., an
interpreter of Python with a handler of `SIGINT`), sets by
`SMSpp_set_resolve_stop()` a function that the resolver calls every 10 ms
while a command runs and while it waits for the lock of the tree: when it
returns true, the command gets `SIGTERM` and then `SIGKILL` after its grace
(5 seconds, 60 for an installer, which may undo a transaction), the
journal records the stop, and no other command of the resolver starts in
that process.

A `:Solver` that takes the first available `:Solver` of a list (e.g., of a
`BlockSolverConfig`) calls `SMSpp_first_available()` of `SMSFactory.h`
(since SMS++ 0.9.0), with the list and `Solver::has_Solver`: it returns
the index of the first that is there, or else, with the resolver on, of
the first that the resolver builds, trying in their order those that
`SMSpp_resolvable()` says it would build (its module may be built where
the core runs, and each external that the class needs at build time has
an installer, as above), and the size of the list if none. A list that
starts with `CPXMILPSolver` thus gets the first after it whose externals
the resolver installs. The function is free, and not a member of
`Solver`, so that no class knows of the resolver; `HQPSolver` and
`MMCFMaxMinSolver` use it for their inner `:Solver`s.
