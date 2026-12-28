# Bibliography

This bibliography is kept to what the text refers to. The manual is a
companion to the SMS++ source code, Doxygen, and Wiki, which remain the
authoritative references for the software itself; the entries below are
the reference paper and the sources of the framework, the works on which
the algorithms implemented by SMS++, and described in the text, are
based, as well as the libraries and solvers that it wraps, which the
chapters cite as author and year, and the standard, the format and the
project that the text names in words (the last three sections).

## The framework

<span id="ref-smspp-paper"></span>
1. A. Frangioni, N. Iardella, R. Lobato. *A Structured Modelling System for
   Large-Scale Optimization.* Optimization Methods and Software, to appear.
   <!-- not yet on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-smspp-project"></span>
2. The SMS++ project: source repository
   <https://gitlab.com/smspp/smspp-project>, API reference (Doxygen)
   <https://smspp.gitlab.io/smspp-project/>, and project Wiki
   <https://gitlab.com/smspp/smspp-project/-/wikis/home>. Version covered by
   this manual: 0.8.0 (November 2026), with what has entered the development
   branch since, marked "since SMS++ 0.9.0".

## Decomposition and nonsmooth optimization

<span id="ref-astorino2011"></span>
3. A. Astorino, A. Frangioni, M. Gaudioso, E. Gorgone. *Piecewise-quadratic
   approximations in convex numerical optimization.* SIAM Journal on
   Optimization **21**(4) (2011), 1418–1438,
   <https://doi.org/10.1137/100817930>.

<span id="ref-baena2020"></span>
4. D. Baena, J. Castro, A. Frangioni. *Stabilized Benders methods for
   large-scale combinatorial optimization, with application to data
   privacy.* Management Science **66**(7) (2020), 3051–3068,
   <https://doi.org/10.1287/mnsc.2019.3341>.

<span id="ref-bahiense2002"></span>
5. L. Bahiense, N. Maculan, C. Sagastizábal. *The volume algorithm
   revisited: relation with bundle methods.* Mathematical Programming
   **94**(1) (2002), 41–69, <https://doi.org/10.1007/s10107-002-0357-3>.

<span id="ref-barahona2000"></span>
6. F. Barahona, R. Anbil. *The volume algorithm: producing primal solutions
   with a subgradient method.* Mathematical Programming **87**(3) (2000),
   385–399, <https://doi.org/10.1007/s101070050002>.

<span id="ref-benders1962"></span>
7. J. F. Benders. *Partitioning procedures for solving mixed-variables
   programming problems.* Numerische Mathematik **4**(1) (1962), 238–252,
   <https://doi.org/10.1007/BF01386316>. The original Benders decomposition,
   the scheme underlying `BendersBFunction` ([Chapter
   14](14-lag-benders-bfunction.md#ch-14)) and [Recipe
   R5](R5-cfl-benders.md#rec-R5).

<span id="ref-besancon2022"></span>
8. M. Besançon, A. Carderera, S. Pokutta. *FrankWolfe.jl: a high-performance
   and flexible toolbox for Frank-Wolfe algorithms and conditional
   gradients.* INFORMS Journal on Computing **34**(5) (2022), 2611–2620,
   <https://doi.org/10.1287/ijoc.2022.1191>.

<span id="ref-burkard1991"></span>
9. R. E. Burkard, H. W. Hamacher, G. Rote. *Sandwich approximation of
   univariate convex functions with an application to separable convex
   programming.* Naval Research Logistics **38**(6) (1991), 911–924,
   <https://doi.org/10.1002/nav.3800380609>.

<span id="ref-codato2006"></span>
10. G. Codato, M. Fischetti. *Combinatorial Benders' cuts for mixed-integer
   linear programming.* Operations Research **54**(4) (2006), 756–766,
   <https://doi.org/10.1287/opre.1060.0286>.

<span id="ref-daniilidis2005"></span>
11. A. Daniilidis, C. Lemaréchal. *On a primal-proximal heuristic in
    discrete optimization.* Mathematical Programming **104**(1) (2005),
    105–128, <https://doi.org/10.1007/s10107-004-0571-2>. The heuristic
    implemented by `PrimalProximalHeur` ([Recipe
    R4](R4-cfl-lagrangian.md#rec-R4)).

<span id="ref-danna2012"></span>
12. E. Danna, S. Mandal, A. Singh. *A practical algorithm for balancing the
    max-min fairness and throughput objectives in traffic engineering.*
    Proceedings of IEEE INFOCOM 2012, 846–854,
    <https://doi.org/10.1109/INFCOM.2012.6195833>. The exact sequence of linear
    programs of `MMCFMaxMinSolver` (since SMS++ 0.9.0).

<span id="ref-dantzig1960"></span>
13. G. B. Dantzig, P. Wolfe. *Decomposition principle for linear programs.*
    Operations Research **8**(1) (1960), 101–111,
    <https://doi.org/10.1287/opre.8.1.101>. The Dantzig–Wolfe reformulation
    dual to the Lagrangian view used in [Chapter
    14](14-lag-benders-bfunction.md#ch-14) and Recipes
    [R3](R3-cfl-three-ways.md#rec-R3)–[R4](R4-cfl-lagrangian.md#rec-R4).

<span id="ref-demelas2025"></span>
14. F. Demelas, J. Le Roux, A. Frangioni, M. Lacroix, E. Traversi, R.
    Wolfler Calvo. *Bundle Network: a machine learning-based bundle method.*
    arXiv:2509.24736 (2025), <https://doi.org/10.48550/arXiv.2509.24736>.
    <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-deoliveira2016"></span>
15. W. de Oliveira, M. Solodov. *A doubly stabilized bundle method for
    nonsmooth convex optimization.* Mathematical Programming **156**(1–2)
    (2016), 125–159, <https://doi.org/10.1007/s10107-015-0873-6>.

<span id="ref-fischetti2003"></span>
16. M. Fischetti, A. Lodi. *Local branching.* Mathematical Programming
    **98**(1–3) (2003), 23–47, <https://doi.org/10.1007/s10107-003-0395-5>.

<span id="ref-fischetti2010"></span>
17. M. Fischetti, D. Salvagnin, A. Zanette. *A note on the selection of
    Benders' cuts.* Mathematical Programming **124**(1–2) (2010), 175–182,
    <https://doi.org/10.1007/s10107-010-0365-7>.

<span id="ref-frangioni1996"></span>
18. A. Frangioni. *Solving semidefinite quadratic problems within nonsmooth
    optimization algorithms.* Computers & Operations Research **23**(11)
    (1996), 1099–1118, <https://doi.org/10.1016/0305-0548(96)00006-8>.

<span id="ref-frangioni2002"></span>
19. A. Frangioni. *Generalized bundle methods.* SIAM Journal on Optimization
    **13**(1) (2002), 117–156, <https://doi.org/10.1137/S1052623498342186>.

<span id="ref-frangioni2005"></span>
20. A. Frangioni. *About Lagrangian methods in integer optimization.* Annals
    of Operations Research **139**(1) (2005), 163–193,
    <https://doi.org/10.1007/s10479-005-3447-9>. Background for the
    Lagrangian dual computed by `LagBFunction` and `LagrangianDualSolver`
    ([Chapter 14](14-lag-benders-bfunction.md#ch-14), [Recipe
    R4](R4-cfl-lagrangian.md#rec-R4)).

<span id="ref-frangioni2014"></span>
21. A. Frangioni, E. Gorgone. *Bundle methods for sum-functions with "easy"
    components: applications to multicommodity network design.* Mathematical
    Programming **145**(1–2) (2014), 133–161,
    <https://doi.org/10.1007/s10107-013-0642-3>.

<span id="ref-frangioni2017"></span>
22. A. Frangioni, B. Gendron, E. Gorgone. *On the computational efficiency
    of subgradient methods: a case study with Lagrangian bounds.*
    Mathematical Programming Computation **9**(4) (2017), 573–604,
    <https://doi.org/10.1007/s12532-017-0120-7>.

<span id="ref-frangioni2020"></span>
23. A. Frangioni. *Standard bundle methods: untrusted models and duality.*
    In: A. M. Bagirov, M. Gaudioso, N. Karmitsa, M. M. Mäkelä, S. Taheri
    (eds.), *Numerical Nonsmooth Optimization: State of the Art Algorithms*,
    Springer, 2020, pp. 61–116,
    <https://doi.org/10.1007/978-3-030-34910-3_3>. The bundle-method theory
    behind `BundleSolver` ([Chapter 19](19-nondifferentiable.md#ch-19)).

<span id="ref-frangioni2021"></span>
24. A. Frangioni, S. Pan, E. Traversi, R. Wolfler Calvo. *A
    constraints-aware Reweighted Feasibility Pump approach.* Operations
    Research Letters **49**(5) (2021), 671–675,
    <https://doi.org/10.1016/j.orl.2021.07.004>.

<span id="ref-frank1956"></span>
25. M. Frank, P. Wolfe. *An algorithm for quadratic programming.* Naval
    Research Logistics Quarterly **3**(1–2) (1956), 95–110,
    <https://doi.org/10.1002/nav.3800030109>.

<span id="ref-fumero2001"></span>
26. F. Fumero. *A modified subgradient algorithm for Lagrangean relaxation.*
    Computers & Operations Research **28**(1) (2001), 33–52,
    <https://doi.org/10.1016/S0305-0548(99)00085-4>.

<span id="ref-geoffrion1972"></span>
27. A. M. Geoffrion. *Generalized Benders decomposition.* Journal of
    Optimization Theory and Applications **10**(4) (1972), 237–260,
    <https://doi.org/10.1007/BF00934810>. The Benders cuts of a nonlinear
    convex subproblem ([§14.3](14-lag-benders-bfunction.md#sec-14-3)).

<span id="ref-geoffrion1974"></span>
28. A. M. Geoffrion. *Lagrangean relaxation for integer programming.*
    Mathematical Programming Study **2** (1974), 82–114,
    <https://doi.org/10.1007/BFb0120690>. The equality of the Lagrangian
    dual and of the convexified relaxation ([Theorem
    14.1](14-lag-benders-bfunction.md#thm-14-1) and [Recipe
    R4](R4-cfl-lagrangian.md#rec-R4)).

<span id="ref-guelat1986"></span>
29. J. Guélat, P. Marcotte. *Some comments on Wolfe's "away step".*
    Mathematical Programming **35**(1) (1986), 110–119,
    <https://doi.org/10.1007/BF01589445>.

<span id="ref-hiriarturruty1993"></span>
30. J.-B. Hiriart-Urruty, C. Lemaréchal. *Convex Analysis and Minimization
    Algorithms II: Advanced Theory and Bundle Methods.* Grundlehren der
    mathematischen Wissenschaften, Springer, Berlin, Heidelberg (1993),
    <https://doi.org/10.1007/978-3-662-06409-2>.

<span id="ref-jaggi2013"></span>
31. M. Jaggi. *Revisiting Frank-Wolfe: projection-free sparse convex
    optimization.* Proceedings of the 30th International Conference on
    Machine Learning (ICML 2013), PMLR **28**(1), 427–435.

<span id="ref-kelley1960"></span>
32. J. E. Kelley, Jr. *The cutting-plane method for solving convex
    programs.* Journal of the Society for Industrial and Applied Mathematics
    **8**(4) (1960), 703–712, <https://doi.org/10.1137/0108053>.

<span id="ref-kiwiel1990"></span>
33. K. C. Kiwiel. *Proximity control in bundle methods for convex
    nondifferentiable minimization.* Mathematical Programming **46**(1–3)
    (1990), 105–122, <https://doi.org/10.1007/BF01585731>.

<span id="ref-lacostejulien2015"></span>
34. S. Lacoste-Julien, M. Jaggi. *On the global linear convergence of
    Frank-Wolfe optimization variants.* Advances in Neural Information
    Processing Systems **28** (NIPS 2015), 496–504,
    <https://proceedings.neurips.cc/paper/2015/hash/c058f544c737782deacefa532d9add4c-Abstract.html>.

<span id="ref-laporte1993"></span>
35. G. Laporte, F. V. Louveaux. *The integer L-shaped method for stochastic
    integer programs with complete recourse.* Operations Research Letters
    **13**(3) (1993), 133–142,
    <https://doi.org/10.1016/0167-6377(93)90002-X>.

<span id="ref-larsson1999"></span>
36. T. Larsson, M. Patriksson, A.-B. Strömberg. *Ergodic, primal convergence
    in dual subgradient schemes for convex programming.* Mathematical
    Programming **86**(2) (1999), 283–312,
    <https://doi.org/10.1007/s101070050090>.

<span id="ref-lemarechal1995"></span>
37. C. Lemaréchal, A. Nemirovskii, Yu. Nesterov. *New variants of bundle
    methods.* Mathematical Programming **69**(1–3) (1995), 111–147,
    <https://doi.org/10.1007/BF01585555>.

<span id="ref-lemarechal1997"></span>
38. C. Lemaréchal, C. Sagastizábal. *Variable metric bundle methods: from
    conceptual to implementable forms.* Mathematical Programming **76**(3)
    (1997), 393–410, <https://doi.org/10.1007/BF02614390>.

<span id="ref-luksan2000"></span>
39. L. Lukšan, J. Vlček. *Test problems for nonsmooth unconstrained and
    linearly constrained optimization.* Technical Report V-798, Institute of
    Computer Science, Academy of Sciences of the Czech Republic, Prague,
    2000, <https://invenio.nusl.cz/record/33912>.
    <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-magnanti1981"></span>
40. T. L. Magnanti, R. T. Wong. *Accelerating Benders decomposition:
    algorithmic enhancement and model selection criteria.* Operations
    Research **29**(3) (1981), 464–484,
    <https://doi.org/10.1287/opre.29.3.464>. The Pareto-optimal Benders
    cuts, compared on the CFL in [Recipe R5](R5-cfl-benders.md#rec-R5).

<span id="ref-nesterov2009"></span>
41. Yu. Nesterov. *Primal-dual subgradient methods for convex problems.*
    Mathematical Programming **120**(1) (2009), 221–259,
    <https://doi.org/10.1007/s10107-007-0149-x>.

<span id="ref-papadakos2008"></span>
42. N. Papadakos. *Practical enhancements to the Magnanti-Wong method.*
    Operations Research Letters **36**(4) (2008), 444–449,
    <https://doi.org/10.1016/j.orl.2008.01.005>.

<span id="ref-polyak1969"></span>
43. B. T. Polyak. *Minimization of unsmooth functionals.* USSR Computational
    Mathematics and Mathematical Physics **9**(3) (1969), 14–29,
    <https://doi.org/10.1016/0041-5553(69)90061-5>.

<span id="ref-held1974"></span>
44. M. Held, P. Wolfe, H. P. Crowder. *Validation of subgradient
    optimization.* Mathematical Programming **6**(1) (1974), 62–88,
    <https://doi.org/10.1007/BF01580223>.

<span id="ref-fisher1981"></span>
45. M. L. Fisher. *The Lagrangian relaxation method for solving integer
    programming problems.* Management Science **27**(1) (1981), 1–18,
    <https://doi.org/10.1287/mnsc.27.1.1>. The rule that halves $\beta$
    in `Polyak` when the value does not improve
    ([§19.6](19-nondifferentiable.md#sec-19-6)).

<span id="ref-rey2002"></span>
46. P. A. Rey, C. Sagastizábal. *Dynamical adjustment of the prox-parameter
    in bundle methods.* Optimization **51**(2) (2002), 423–447,
    <https://doi.org/10.1080/02331930290019495>.

<span id="ref-sherali2013"></span>
47. H. D. Sherali, B. J. Lunday. *On generating maximal nondominated Benders
    cuts.* Annals of Operations Research **210**(1) (2013), 57–72,
    <https://doi.org/10.1007/s10479-011-0883-6>.

<span id="ref-tsuji2022"></span>
48. K. Tsuji, K. Tanaka, S. Pokutta. *Pairwise conditional gradients without
    swap steps and sparser kernel herding.* Proceedings of the 39th
    International Conference on Machine Learning (ICML 2022), PMLR **162**,
    21864–21883.

<span id="ref-vanackooij2016"></span>
49. W. van Ackooij, A. Frangioni, W. de Oliveira. *Inexact stabilized
    Benders' decomposition approaches with application to chance-constrained
    problems with finite support.* Computational Optimization and
    Applications **65**(3) (2016), 637–669,
    <https://doi.org/10.1007/s10589-016-9851-z>.

<span id="ref-vanackooij2018"></span>
50. W. van Ackooij, A. Frangioni. *Incremental bundle methods using upper
    models.* SIAM Journal on Optimization **28**(1) (2018), 379–410,
    <https://doi.org/10.1137/16M1089897>.

## Branch-and-bound, branching and best-first search

<span id="ref-achterberg2005"></span>
51. T. Achterberg, T. Koch, A. Martin. *Branching rules revisited.*
    Operations Research Letters **33**(1) (2005), 42–54,
    <https://doi.org/10.1016/j.orl.2004.04.002>.

<span id="ref-achterberg2007"></span>
52. T. Achterberg. *Constraint Integer Programming.* PhD thesis, Technische
    Universität Berlin, 2007, <https://doi.org/10.14279/depositonce-1634>.

<span id="ref-archibald2018"></span>
53. B. Archibald, P. Maier, C. McCreesh, R. Stewart, P. Trinder. *Replicable
    parallel branch and bound search.* Journal of Parallel and Distributed
    Computing **113** (2018), 92–114,
    <https://doi.org/10.1016/j.jpdc.2017.10.010>.

<span id="ref-benichou1971"></span>
54. M. Bénichou, J. M. Gauthier, P. Girodet, G. Hentges, G. Ribière, O.
    Vincent. *Experiments in mixed-integer linear programming.* Mathematical
    Programming **1**(1) (1971), 76–94,
    <https://doi.org/10.1007/BF01584074>.

<span id="ref-buchheim2016"></span>
55. C. Buchheim, M. De Santis, S. Lucidi, F. Rinaldi, L. Trieu. *A feasible
    active set method with reoptimization techniques for convex quadratic
    mixed-integer programming.* SIAM Journal on Optimization **26**(3)
    (2016), 1695–1714, <https://doi.org/10.1137/140978971>.

<span id="ref-danna2005"></span>
56. E. Danna, E. Rothberg, C. Le Pape. *Exploring relaxation induced
    neighborhoods to improve MIP solutions.* Mathematical Programming
    **102**(1) (2005), 71–90, <https://doi.org/10.1007/s10107-004-0518-7>.
    The RINS of `PrimalProximalHeur` ([Recipe
    R4](R4-cfl-lagrangian.md#rec-R4), since SMS++ 0.9.0).

<span id="ref-felner2003"></span>
57. A. Felner, S. Kraus, R. E. Korf. *KBFS: K-best-first search.* Annals of
    Mathematics and Artificial Intelligence **39**(1–2) (2003), 19–39,
    <https://doi.org/10.1023/A:1024452529781>.

<span id="ref-gendron1994"></span>
58. B. Gendron, T. G. Crainic. *Parallel branch-and-bound algorithms: survey
    and synthesis.* Operations Research **42**(6) (1994), 1042–1066,
    <https://doi.org/10.1287/opre.42.6.1042>.

<span id="ref-hart1968"></span>
59. P. E. Hart, N. J. Nilsson, B. Raphael. *A formal basis for the heuristic
    determination of minimum cost paths.* IEEE Transactions on Systems
    Science and Cybernetics **4**(2) (1968), 100–107,
    <https://doi.org/10.1109/TSSC.1968.300136>.

<span id="ref-helmert2009"></span>
60. M. Helmert. *Concise finite-domain representations for PDDL planning
    tasks.* Artificial Intelligence **173**(5–6) (2009), 503–535,
    <https://doi.org/10.1016/j.artint.2008.10.013>.

<span id="ref-khalil2016"></span>
61. E. B. Khalil, P. Le Bodic, L. Song, G. Nemhauser, B. Dilkina. *Learning
    to branch in mixed integer programming.* Proceedings of the AAAI
    Conference on Artificial Intelligence **30**(1) (2016),
    <https://doi.org/10.1609/aaai.v30i1.10080>.

<span id="ref-kishimoto2009"></span>
62. A. Kishimoto, A. Fukunaga, A. Botea. *Scalable, parallel best-first
    search for optimal sequential planning.* Proceedings of the
    International Conference on Automated Planning and Scheduling (ICAPS
    2009) **19** (2009), 201–208,
    <https://doi.org/10.1609/icaps.v19i1.13350>.

<span id="ref-lawler1966"></span>
63. E. L. Lawler, D. E. Wood. *Branch-and-bound methods: a survey.*
    Operations Research **14**(4) (1966), 699–719,
    <https://doi.org/10.1287/opre.14.4.699>.

<span id="ref-morin1976"></span>
64. T. L. Morin, R. E. Marsten. *Branch-and-bound strategies for dynamic
    programming.* Operations Research **24**(4) (1976), 611–627,
    <https://doi.org/10.1287/opre.24.4.611>.

<span id="ref-morrison2016"></span>
65. D. R. Morrison, S. H. Jacobson, J. J. Sauppe, E. C. Sewell.
    *Branch-and-bound algorithms: a survey of recent advances in searching,
    branching, and pruning.* Discrete Optimization **19** (2016), 79–102,
    <https://doi.org/10.1016/j.disopt.2016.01.005>.

<span id="ref-nebel2000"></span>
66. B. Nebel. *On the compilability and expressive power of propositional
    planning formalisms.* Journal of Artificial Intelligence Research **12**
    (2000), 271–315, <https://doi.org/10.1613/jair.735>.

<span id="ref-rihani2015"></span>
67. H. Rihani, P. Sanders, R. Dementiev. *MultiQueues: simple relaxed
    concurrent priority queues.* Proceedings of the 27th ACM Symposium on
    Parallelism in Algorithms and Architectures (SPAA 2015), 80–82,
    <https://doi.org/10.1145/2755573.2755616>.

<span id="ref-roger2014"></span>
68. G. Röger, F. Pommerening, M. Helmert. *Optimal planning in the presence
    of conditional effects: extending LM-cut with context splitting.*
    Proceedings of the 21st European Conference on Artificial Intelligence
    (ECAI 2014), 765–770, <https://doi.org/10.3233/978-1-61499-419-0-765>.

<span id="ref-thiebaux2005"></span>
69. S. Thiébaux, J. Hoffmann, B. Nebel. *In defense of PDDL axioms.*
    Artificial Intelligence **168**(1–2) (2005), 38–69,
    <https://doi.org/10.1016/j.artint.2005.05.004>.

## Knapsack and assignment problems

<span id="ref-balas1980"></span>
70. E. Balas, E. Zemel. *An algorithm for large zero-one knapsack problems.*
    Operations Research **28**(5) (1980), 1130–1154,
    <https://doi.org/10.1287/opre.28.5.1130>.

<span id="ref-cattrysse1992"></span>
71. D. G. Cattrysse, L. N. Van Wassenhove. *A survey of algorithms for the
    generalized assignment problem.* European Journal of Operational
    Research **60**(3) (1992), 260–272,
    <https://doi.org/10.1016/0377-2217(92)90077-M>.

<span id="ref-dantzig1957"></span>
72. G. B. Dantzig. *Discrete-variable extremum problems.* Operations
    Research **5**(2) (1957), 266–288,
    <https://doi.org/10.1287/opre.5.2.266>.

<span id="ref-dasilva2026"></span>
73. R. F. F. da Silva, T. A. de Queiroz, R. C. S. Schouery. *Solving hard
    instances from knapsack and bounded knapsack problems: a new
    state-of-the-art solver.* arXiv:2604.05232 (2026),
    <https://doi.org/10.48550/arXiv.2604.05232>.
    <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-jooken2022"></span>
74. J. Jooken, P. Leyman, P. De Causmaecker. *A new class of hard problem
    instances for the 0-1 knapsack problem.* European Journal of
    Operational Research **301**(3) (2022), 841–854,
    <https://doi.org/10.1016/j.ejor.2021.12.009>.

<span id="ref-kataoka2014"></span>
75. S. Kataoka, T. Yamada. *Upper and lower bounding procedures for the
    multiple knapsack assignment problem.* European Journal of Operational
    Research **237**(2) (2014), 440–447,
    <https://doi.org/10.1016/j.ejor.2014.02.014>.

<span id="ref-lalonde2022"></span>
76. O. Lalonde, J.-F. Côté, B. Gendron. *A branch-and-price algorithm for
    the multiple knapsack problem.* INFORMS Journal on Computing **34**(6)
    (2022), 3134–3150, <https://doi.org/10.1287/ijoc.2022.1223>.

<span id="ref-martello1977"></span>
77. S. Martello, P. Toth. *An upper bound for the zero-one knapsack problem
    and a branch and bound algorithm.* European Journal of Operational
    Research **1**(3) (1977), 169–175,
    <https://doi.org/10.1016/0377-2217(77)90024-8>.

<span id="ref-martello1990"></span>
78. S. Martello, P. Toth. *Knapsack Problems: Algorithms and Computer
    Implementations.* John Wiley & Sons, Chichester, 1990.

<span id="ref-martello1999"></span>
79. S. Martello, D. Pisinger, P. Toth. *Dynamic programming and strong
    bounds for the 0-1 knapsack problem.* Management Science **45**(3)
    (1999), 414–424, <https://doi.org/10.1287/mnsc.45.3.414>.

<span id="ref-pisinger1997"></span>
80. D. Pisinger. *A minimal algorithm for the 0-1 knapsack problem.*
    Operations Research **45**(5) (1997), 758–767,
    <https://doi.org/10.1287/opre.45.5.758>.

<span id="ref-yagiura2004"></span>
81. M. Yagiura, T. Ibaraki, F. Glover. *An ejection chain approach for the
    generalized assignment problem.* INFORMS Journal on Computing **16**(2)
    (2004), 133–151, <https://doi.org/10.1287/ijoc.1030.0036>.

<span id="ref-yagiura2006"></span>
82. M. Yagiura, T. Ibaraki, F. Glover. *A path relinking approach with
    ejection chains for the generalized assignment problem.* European
    Journal of Operational Research **169**(2) (2006), 548–569,
    <https://doi.org/10.1016/j.ejor.2004.08.015>.

## Satisfiability, constraint programming and machine learning

<span id="ref-andres2012"></span>
83. B. Andres, B. Kaufmann, O. Matheis, T. Schaub. *Unsatisfiability-based
    optimization in clasp.* Technical Communications of the 28th
    International Conference on Logic Programming (ICLP 2012), LIPIcs **17**
    (2012), 212–221, <https://doi.org/10.4230/LIPIcs.ICLP.2012.211>.

<span id="ref-ansotegui2012"></span>
84. C. Ansótegui, M. L. Bonet, J. Gabàs, J. Levy. *Improving SAT-based
    weighted MaxSAT solvers.* Principles and Practice of Constraint
    Programming (CP 2012), Lecture Notes in Computer Science **7514**,
    Springer, 2012, 86–101, <https://doi.org/10.1007/978-3-642-33558-7_9>.

<span id="ref-bailleux2003"></span>
85. O. Bailleux, Y. Boufkhad. *Efficient CNF encoding of Boolean cardinality
    constraints.* Principles and Practice of Constraint Programming (CP
    2003), Lecture Notes in Computer Science, Springer, 2003, 108–122,
    <https://doi.org/10.1007/978-3-540-45193-8_8>.

<span id="ref-berg2017"></span>
86. J. Berg, M. Järvisalo. *Weight-aware core extraction in SAT-based MaxSAT
    solving.* Principles and Practice of Constraint Programming (CP 2017),
    Lecture Notes in Computer Science, Springer, 2017, 652–670,
    <https://doi.org/10.1007/978-3-319-66158-2_42>.

<span id="ref-cao2007"></span>
87. Z. Cao, T. Qin, T.-Y. Liu, M.-F. Tsai, H. Li. *Learning to rank: from
    pairwise approach to listwise approach.* Proceedings of the 24th
    International Conference on Machine Learning (ICML 2007), 129–136,
    <https://doi.org/10.1145/1273496.1273513>.

<span id="ref-cauwenberghs2001"></span>
88. G. Cauwenberghs, T. Poggio. *Incremental and decremental support vector
    machine learning.* Advances in Neural Information Processing Systems
    **13** (NIPS 2000), MIT Press (2001), 409–415,
    <https://proceedings.neurips.cc/paper/2000/hash/155fa09596c7e18e50b58eb7e0c6ccb4-Abstract.html>.

<span id="ref-chang2011"></span>
89. C.-C. Chang, C.-J. Lin. *LIBSVM: a library for support vector machines.*
    ACM Transactions on Intelligent Systems and Technology **2**(3) (2011),
    27:1–27:27, <https://doi.org/10.1145/1961189.1961199>.

<span id="ref-fan2005"></span>
90. R.-E. Fan, P.-H. Chen, C.-J. Lin. *Working set selection using second
    order information for training support vector machines.* Journal of
    Machine Learning Research **6** (2005), 1889–1918,
    <https://www.jmlr.org/papers/v6/fan05a.html>.

<span id="ref-fan2008"></span>
91. R.-E. Fan, K.-W. Chang, C.-J. Hsieh, X.-R. Wang, C.-J. Lin. *LIBLINEAR:
    a library for large linear classification.* Journal of Machine Learning
    Research **9** (2008), 1871–1874,
    <https://www.jmlr.org/papers/v9/fan08a.html>.

<span id="ref-ignatiev2019"></span>
92. A. Ignatiev, A. Morgado, J. Marques-Silva. *RC2: an efficient MaxSAT
    solver.* Journal on Satisfiability, Boolean Modeling and Computation
    **11**(1) (2019), 53–64, <https://doi.org/10.3233/SAT190116>.

<span id="ref-keerthi2001"></span>
93. S. S. Keerthi, S. K. Shevade, C. Bhattacharyya, K. R. K. Murthy.
    *Improvements to Platt's SMO algorithm for SVM classifier design.*
    Neural Computation **13**(3) (2001), 637–649,
    <https://doi.org/10.1162/089976601300014493>.

<span id="ref-kingma2015"></span>
94. D. P. Kingma, J. Ba. *Adam: a method for stochastic optimization.* 3rd
    International Conference on Learning Representations (ICLR 2015), San
    Diego, 2015, <https://arxiv.org/abs/1412.6980>.

<span id="ref-morgado2014"></span>
95. A. Morgado, C. Dodaro, J. Marques-Silva. *Core-guided MaxSAT with soft
    cardinality constraints.* Principles and Practice of Constraint
    Programming (CP 2014), Lecture Notes in Computer Science, Springer,
    2014, 564–573, <https://doi.org/10.1007/978-3-319-10428-7_41>.

<span id="ref-nethercote2007"></span>
96. N. Nethercote, P. J. Stuckey, R. Becket, S. Brand, G. J. Duck, G. Tack.
    *MiniZinc: towards a standard CP modelling language.* Principles and
    Practice of Constraint Programming (CP 2007), Lecture Notes in Computer
    Science **4741**, Springer, 2007, 529–543,
    <https://doi.org/10.1007/978-3-540-74970-7_38>.

<span id="ref-platt1998"></span>
97. J. C. Platt. *Fast training of support vector machines using
    sequential minimal optimization.* In B. Schölkopf, C. J. C. Burges, A.
    J. Smola (eds.), *Advances in Kernel Methods: Support Vector Learning*,
    MIT Press, Cambridge, MA (1998), 185–208,
    <https://doi.org/10.7551/mitpress/1130.003.0016>. Also Technical Report
    MSR-TR-98-14, Microsoft Research, 1998.

<span id="ref-shevade2000"></span>
98. S. K. Shevade, S. S. Keerthi, C. Bhattacharyya, K. R. K. Murthy.
    *Improvements to the SMO algorithm for SVM regression.* IEEE
    Transactions on Neural Networks **11**(5) (2000), 1188–1193,
    <https://doi.org/10.1109/72.870050>.

<span id="ref-williams2001"></span>
99. H. P. Williams, H. Yan. *Representations of the all_different predicate
    of constraint satisfaction in integer programming.* INFORMS Journal on
    Computing **13**(2) (2001), 96–103,
    <https://doi.org/10.1287/ijoc.13.2.96.10515>.

## Hierarchical quadratic programming

<span id="ref-arnstrom2022"></span>
100. D. Arnström, A. Bemporad, D. Axehill. *A dual active-set solver for
    embedded quadratic programming using recursive $LDL^T$ updates.* IEEE
    Transactions on Automatic Control **67**(8) (2022), 4362–4369,
    <https://doi.org/10.1109/TAC.2022.3176430>.

<span id="ref-breedveld2009"></span>
101. S. Breedveld, P. R. M. Storchi, B. J. M. Heijmen. *The equivalence of
    multi-criteria methods for radiotherapy plan optimization.* Physics in
    Medicine and Biology **54**(23) (2009), 7199–7209,
    <https://doi.org/10.1088/0031-9155/54/23/011>.

<span id="ref-escande2014"></span>
102. A. Escande, N. Mansard, P.-B. Wieber. *Hierarchical quadratic
    programming: fast online humanoid-robot motion generation.* The
    International Journal of Robotics Research **33**(7) (2014), 1006–1028,
    <https://doi.org/10.1177/0278364914521306>.

<span id="ref-kanoun2011"></span>
103. O. Kanoun, F. Lamiraux, P.-B. Wieber. *Kinematic control of redundant
    manipulators: generalizing the task-priority framework to inequality
    task.* IEEE Transactions on Robotics **27**(4) (2011), 785–792,
    <https://doi.org/10.1109/TRO.2011.2142450>.

<span id="ref-kronqvist2016"></span>
104. J. Kronqvist, A. Lundell, T. Westerlund. *The extended supporting
    hyperplane algorithm for convex mixed-integer nonlinear programming.*
    Journal of Global Optimization **64**(2) (2016), 249–272,
    <https://doi.org/10.1007/s10898-015-0322-3>.

<span id="ref-laine2019"></span>
105. F. Laine, C. Tomlin. *Efficient computation of feedback control for
    equality-constrained LQR.* 2019 International Conference on Robotics and
    Automation (ICRA) (2019), 6748–6754,
    <https://doi.org/10.1109/ICRA.2019.8793566>.

<span id="ref-lubin2016"></span>
106. M. Lubin, E. Yamangil, R. Bent, J. P. Vielma. *Extended formulations in
    mixed-integer convex programming.* Proceedings of the 18th International
    Conference on Integer Programming and Combinatorial Optimization (IPCO
    2016), LNCS **9682**, 102–113,
    <https://doi.org/10.1007/978-3-319-33461-5_9>.

<span id="ref-nielsen2018"></span>
107. I. Nielsen, D. Axehill. *Low-rank modifications of Riccati
    factorizations for model predictive control.* IEEE Transactions on
    Automatic Control **63**(3) (2018), 872–879,
    <https://doi.org/10.1109/TAC.2017.2737228>.

<span id="ref-nocedal2006"></span>
108. J. Nocedal, S. J. Wright. *Numerical Optimization*, 2nd edition.
    Springer, New York (2006), <https://doi.org/10.1007/978-0-387-40065-5>.

<span id="ref-rao1998"></span>
109. C. V. Rao, S. J. Wright, J. B. Rawlings. *Application of interior-point
    methods to model predictive control.* Journal of Optimization Theory and
    Applications **99**(3) (1998), 723–757,
    <https://doi.org/10.1023/A:1021711402723>.

## Solvers of linear, quadratic and mixed-integer programs

<span id="ref-bambade2022"></span>
110. A. Bambade, S. El-Kazdadi, A. Taylor, J. Carpentier. *PROX-QP: yet
    another quadratic programming solver for robotics and beyond.* Robotics:
    Science and Systems XVIII (2022),
    <https://doi.org/10.15607/RSS.2022.XVIII.040>.

<span id="ref-bolusani2024"></span>
111. S. Bolusani et al. *The SCIP Optimization Suite 9.0.* Technical report,
     arXiv:2402.17702 (2024), <https://arxiv.org/abs/2402.17702>.
     <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-ferreau2014"></span>
112. H. J. Ferreau, C. Kirches, A. Potschka, H. G. Bock, M. Diehl. *qpOASES:
     a parametric active-set algorithm for quadratic programming.*
     Mathematical Programming Computation **6**(4) (2014), 327–363,
     <https://doi.org/10.1007/s12532-014-0071-1>.

<span id="ref-frison2020"></span>
113. G. Frison, M. Diehl. *HPIPM: a high-performance quadratic programming
     framework for model predictive control.* IFAC-PapersOnLine **53**(2)
     (2020), 6563–6569, <https://doi.org/10.1016/j.ifacol.2020.12.073>.

<span id="ref-goldfarb1983"></span>
114. D. Goldfarb, A. Idnani. *A numerically stable dual method for solving
     strictly convex quadratic programs.* Mathematical Programming **27**(1)
     (1983), 1–33, <https://doi.org/10.1007/BF02591962>.

<span id="ref-goulart2026"></span>
115. P. J. Goulart, Y. Chen. *Clarabel: an interior-point solver for conic
     programs with quadratic objectives.* Mathematical Programming
     Computation **18**(4) (2026), 1279–1361,
     <https://doi.org/10.1007/s12532-026-00320-7>.

<span id="ref-gurobi"></span>
116. Gurobi Optimization. *Gurobi Optimizer Reference Manual.*
     <https://docs.gurobi.com/projects/optimizer/en/current/>.

<span id="ref-hapla2016"></span>
117. V. Hapla, D. Horák, L. Pospíšil, M. Čermák, A. Vašatová, R. Sojka.
     *Solving contact mechanics problems with PERMON.* Lecture Notes in
     Computer Science **9611**, Springer (2016), 101–115,
     <https://doi.org/10.1007/978-3-319-40361-8_7>.

<span id="ref-huang2025"></span>
118. Y. Huang, W. Zhang, H. Li, D. Ge, H. Liu, Y. Ye. *A restarted
     primal-dual hybrid conjugate gradient method for large-scale quadratic
     programming.* INFORMS Journal on Computing (2025),
     <https://doi.org/10.1287/ijoc.2024.0983>.

<span id="ref-huangfu2018"></span>
119. Q. Huangfu, J. A. J. Hall. *Parallelizing the dual revised simplex
     method.* Mathematical Programming Computation **10**(1) (2018),
     119–142, <https://doi.org/10.1007/s12532-017-0130-5>.

<span id="ref-li2026"></span>
120. H. Li, Y. Huang, H. Liu, D. Ge, Y. Ye. *GPU-accelerated conic
     quadratic programming with local linear convergence under strict
     complementarity.* Technical report, arXiv:2608.09159 (2026),
     <https://arxiv.org/abs/2608.09159>.

<span id="ref-mosek"></span>
121. MOSEK ApS. *MOSEK Optimizer API for C.*
     <https://docs.mosek.com/latest/capi/index.html>.

<span id="ref-rehfeldt2022"></span>
122. D. Rehfeldt, H. Hobbie, D. Schönheit, T. Koch, D. Möst, A. Gleixner. *A
     massively parallel interior-point solver for LPs with generalized
     arrowhead structure, and applications to energy system models.*
     European Journal of Operational Research **296**(1) (2022), 60–71,
     <https://doi.org/10.1016/j.ejor.2021.06.063>.

<span id="ref-schwan2023"></span>
123. R. Schwan, Y. Jiang, D. Kuhn, C. N. Jones. *PIQP: a proximal
     interior-point quadratic programming solver.* 62nd IEEE Conference on
     Decision and Control (CDC) (2023), 1088–1093,
     <https://doi.org/10.1109/CDC49753.2023.10383915>.

<span id="ref-stellato2020"></span>
124. B. Stellato, G. Banjac, P. Goulart, A. Bemporad, S. Boyd. *OSQP: an
     operator splitting solver for quadratic programs.* Mathematical
     Programming Computation **12**(4) (2020), 637–672,
     <https://doi.org/10.1007/s12532-020-00179-2>.

## Network flows, routing and design

<span id="ref-bertsekas1988"></span>
125. D. P. Bertsekas, P. Tseng. *Relaxation methods for minimum cost
     ordinary and generalized network flow problems.* Operations Research
     **36**(1) (1988), 93–114, <https://doi.org/10.1287/opre.36.1.93>.

<span id="ref-bertsekas1994"></span>
126. D. P. Bertsekas, P. Tseng. *RELAX-IV: a faster version of the RELAX
     code for solving minimum cost flow problems.* Technical Report
     LIDS-P-2276, Laboratory for Information and Decision Systems, MIT
     (1994), <https://hdl.handle.net/1721.1/3392>.
     <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-crainic2001"></span>
127. T. G. Crainic, A. Frangioni, B. Gendron. *Bundle-based relaxation
     methods for multicommodity capacitated fixed charge network design.*
     Discrete Applied Mathematics **112**(1–3) (2001), 73–99,
     <https://doi.org/10.1016/S0166-218X(00)00310-3>.

<span id="ref-dezso2011"></span>
128. B. Dezső, A. Jüttner, P. Kovács. *LEMON – an open source C++ graph
     template library.* Electronic Notes in Theoretical Computer Science
     **264**(5) (2011), 23–45,
     <https://doi.org/10.1016/j.entcs.2011.06.003>.

<span id="ref-dinkelbach1967"></span>
129. W. Dinkelbach. *On nonlinear fractional programming.* Management Science
     **13**(7) (1967), 492–498, <https://doi.org/10.1287/mnsc.13.7.492>. The
     Newton method from the right on the levels of `MMCFMaxMinSolver` with
     `intSearch` 2.

<span id="ref-edmonds1972"></span>
130. J. Edmonds, R. M. Karp. *Theoretical improvements in algorithmic
     efficiency for network flow problems.* Journal of the ACM **19**(2)
     (1972), 248–264, <https://doi.org/10.1145/321694.321699>.

<span id="ref-frangioni2006c"></span>
131. A. Frangioni, A. Manca. *A computational study of cost reoptimization
     for min-cost flow problems.* INFORMS Journal on Computing **18**(1)
     (2006), 61–70, <https://doi.org/10.1287/ijoc.1040.0081>.

<span id="ref-frangioni2015"></span>
132. A. Frangioni, L. Galli, M. G. Scutellà. *Delay-constrained shortest
     paths: approximation algorithms and second-order cone models.* Journal
     of Optimization Theory and Applications **164**(3) (2015), 1051–1077,
     <https://doi.org/10.1007/s10957-014-0624-5>.

<span id="ref-frangioni2024"></span>
133. A. Frangioni, B. Gendron, E. Gorgone. *Separable Lagrangian
     decomposition for quasi-separable problems.* In: T. G. Crainic, M.
     Gendreau, A. Frangioni (eds.), *Combinatorial Optimization and
     Applications: A Tribute to Bernard Gendron*, International Series in
     Operations Research & Management Science **358**, Springer, Cham, 2024,
     pp. 207–225, <https://doi.org/10.1007/978-3-031-57603-4_10>.

<span id="ref-gendron1999"></span>
134. B. Gendron, T. G. Crainic, A. Frangioni. *Multicommodity capacitated
     network design.* In: B. Sansò, P. Soriano (eds.), *Telecommunications
     Network Planning*, Centre for Research on Transportation, Kluwer
     Academic Publishers, 1999, pp. 1–19,
     <https://doi.org/10.1007/978-1-4615-5087-7_1>.

<span id="ref-goldberg1989"></span>
135. A. V. Goldberg, R. E. Tarjan. *Finding minimum-cost circulations by
     canceling negative cycles.* Journal of the ACM **36**(4) (1989),
     873–886, <https://doi.org/10.1145/76359.76368>.

<span id="ref-goldberg1990"></span>
136. A. V. Goldberg, R. E. Tarjan. *Finding minimum-cost circulations by
     successive approximation.* Mathematics of Operations Research **15**(3)
     (1990), 430–466, <https://doi.org/10.1287/moor.15.3.430>.

<span id="ref-goldberg1997"></span>
137. A. V. Goldberg. *An efficient implementation of a scaling minimum-cost
     flow algorithm.* Journal of Algorithms **22**(1) (1997), 1–29,
     <https://doi.org/10.1006/jagm.1995.0805>.

<span id="ref-klein1967"></span>
138. M. Klein. *A primal method for minimal cost flows with applications to
     the assignment and transportation problems.* Management Science
     **14**(3) (1967), 205–220, <https://doi.org/10.1287/mnsc.14.3.205>.

<span id="ref-kovacs2015"></span>
139. P. Kovács. *Minimum-cost flow algorithms: an experimental evaluation.*
     Optimization Methods and Software **30**(1) (2015), 94–127,
     <https://doi.org/10.1080/10556788.2014.895828>.

<span id="ref-lawler1972"></span>
140. E. L. Lawler. *A procedure for computing the K best solutions to
     discrete optimization problems and its application to the shortest path
     problem.* Management Science **18**(7) (1972), 401–405,
     <https://doi.org/10.1287/mnsc.18.7.401>.

<span id="ref-loebel1996"></span>
141. A. Löbel. *Solving large-scale real-world minimum-cost flow problems by
     a network simplex method.* Preprint SC-96-07, Konrad-Zuse-Zentrum für
     Informationstechnik Berlin (ZIB) (1996),
     <https://nbn-resolving.org/urn:nbn:de:0297-zib-2184>.
     <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-mencarelli2023"></span>
142. L. Mencarelli, J. Floquet, F. Georges, D. Grenier. *Mixed integer
     (non)linear approaches for the satellite constellation design problem.*
     Optimization and Engineering **24**(4) (2023), 2299–2320,
     <https://doi.org/10.1007/s11081-022-09774-9>.

<span id="ref-murty1968"></span>
143. K. G. Murty. *An algorithm for ranking all the assignments in order of
     increasing cost.* Operations Research **16**(3) (1968), 682–687,
     <https://doi.org/10.1287/opre.16.3.682>.

<span id="ref-nace2008"></span>
144. D. Nace, N. L. Doan, O. Klopfenstein, A. Bashllari. *Max–min fairness
     in multi-commodity flows.* Computers & Operations Research **35**(2)
     (2008), 557–573, <https://doi.org/10.1016/j.cor.2006.03.020>. The rule
     by which `MMCFMaxMinSolver` with `intSearch` 2 freezes a pair, of which
     it uses a quantitative version.

<span id="ref-radunovic2007"></span>
145. B. Radunović, J.-Y. Le Boudec. *A unified framework for max-min and
     min-max fairness with applications.* IEEE/ACM Transactions on
     Networking **15**(5) (2007), 1073–1083,
     <https://doi.org/10.1109/TNET.2007.896231>. The water-filling to which
     the rule of [Nace et al. 2008](Z-bibliography.md#ref-nace2008) amounts
     with multipliers of maximal support.

<span id="ref-shahrokhi1990"></span>
146. F. Shahrokhi, D. W. Matula. *The maximum concurrent flow problem.*
     Journal of the ACM **37**(2) (1990), 318–334,
     <https://doi.org/10.1145/77600.77620>. The dual bound of the max
     concurrent flow, by which `MMCFMaxMinSolver` with `intSearch` 2 bounds
     each level from above.

## Unit Commitment and power systems

<span id="ref-arroyo2000"></span>
147. J. M. Arroyo, A. J. Conejo. *Optimal response of a thermal unit to an
     electricity spot market.* IEEE Transactions on Power Systems **15**(3)
     (2000), 1098–1104, <https://doi.org/10.1109/59.871739>.

<span id="ref-bacci2021"></span>
148. T. Bacci, A. Frangioni, C. Gentile. *Start-up/shut-down MINLP
     formulations for the unit commitment with ramp constraints.* In C.
     Gentile, G. Stecca, P. Ventura (eds.), Graphs and Combinatorial
     Optimization: from Theory to Applications, AIRO Springer Series **5**,
     Springer (2021), 335–347,
     <https://doi.org/10.1007/978-3-030-63072-0_26>.

<span id="ref-bacci2024"></span>
149. T. Bacci, A. Frangioni, C. Gentile, K. Tavlaridis-Gyparakis. *New
     mixed-integer nonlinear programming formulations for the unit
     commitment problems with ramping constraints.* Operations Research
     **72**(5) (2024), 2153–2167, <https://doi.org/10.1287/opre.2023.2435>.

<span id="ref-carrion2006"></span>
150. M. Carrión, J. M. Arroyo. *A computationally efficient mixed-integer
     linear formulation for the thermal unit commitment problem.* IEEE
     Transactions on Power Systems **21**(3) (2006), 1371–1378,
     <https://doi.org/10.1109/TPWRS.2006.876672>.

<span id="ref-coffrin2016"></span>
151. C. Coffrin, H. L. Hijazi, P. Van Hentenryck. *The QC relaxation: a
     theoretical and computational study on optimal power flow.* IEEE
     Transactions on Power Systems **31**(4) (2016), 3008–3018,
     <https://doi.org/10.1109/TPWRS.2015.2463111>.

<span id="ref-damcikurt2016"></span>
152. P. Damcı-Kurt, S. Küçükyavuz, D. Rajan, A. Atamtürk. *A polyhedral
     study of production ramping.* Mathematical Programming **158**(1–2)
     (2016), 175–205, <https://doi.org/10.1007/s10107-015-0919-9>.

<span id="ref-fisher2008"></span>
153. E. B. Fisher, R. P. O'Neill, M. C. Ferris. *Optimal transmission
     switching.* IEEE Transactions on Power Systems **23**(3) (2008),
     1346–1355, <https://doi.org/10.1109/TPWRS.2008.922256>.

<span id="ref-frangioni2006a"></span>
154. A. Frangioni, C. Gentile. *Perspective cuts for a class of convex 0–1
     mixed integer programs.* Mathematical Programming **106**(2) (2006),
     225–236, <https://doi.org/10.1007/s10107-005-0594-3>.

<span id="ref-frangioni2006b"></span>
155. A. Frangioni, C. Gentile. *Solving nonlinear single-unit commitment
     problems with ramping constraints.* Operations Research **54**(4)
     (2006), 767–775, <https://doi.org/10.1287/opre.1060.0309>.

<span id="ref-frangioni2009"></span>
156. A. Frangioni, C. Gentile, F. Lacalandra. *Tighter approximated MILP
     formulations for unit commitment problems.* IEEE Transactions on Power
     Systems **24**(1) (2009), 105–113,
     <https://doi.org/10.1109/TPWRS.2008.2004744>.

<span id="ref-garver1962"></span>
157. L. L. Garver. *Power generation scheduling by integer
     programming-development of theory.* Transactions of the American
     Institute of Electrical Engineers, Part III: Power Apparatus and
     Systems **81**(3) (1962), 730–734,
     <https://doi.org/10.1109/AIEEPAS.1962.4501405>.

<span id="ref-guan2018"></span>
158. Y. Guan, K. Pan, K. Zhou. *Polynomial time algorithms and extended
     formulations for unit commitment problems.* IISE Transactions **50**(8)
     (2018), 735–751, <https://doi.org/10.1080/24725854.2017.1397303>.

<span id="ref-horsch2018"></span>
159. J. Hörsch, H. Ronellenfitsch, D. Witthaut, T. Brown. *Linear optimal
     power flow using cycle flows.* Electric Power Systems Research **158**
     (2018), 126–135, <https://doi.org/10.1016/j.epsr.2017.12.034>.

<span id="ref-jenkins2018"></span>
160. J. D. Jenkins, Z. Zhou, R. Ponciroli, R. B. Vilim, F. Ganda, F. de
     Sisternes, A. Botterud. *The benefits of nuclear flexibility in power
     system operations with renewable energy.* Applied Energy **222**
     (2018), 872–884, <https://doi.org/10.1016/j.apenergy.2018.03.002>.

<span id="ref-knueven2020"></span>
161. B. Knueven, J. Ostrowski, J.-P. Watson. *On mixed-integer programming
     formulations for the unit commitment problem.* INFORMS Journal on
     Computing **32**(4) (2020), 857–876,
     <https://doi.org/10.1287/ijoc.2019.0944>.

<span id="ref-knueven2020b"></span>
162. B. Knueven, J. Ostrowski, J.-P. Watson. *A novel matching formulation
     for startup costs in unit commitment.* Mathematical Programming
     Computation **12**(2) (2020), 225–248,
     <https://doi.org/10.1007/s12532-020-00176-5>.

<span id="ref-moralesespana2013"></span>
163. G. Morales-España, J. M. Latorre, A. Ramos. *Tight and compact MILP
     formulation for the thermal unit commitment problem.* IEEE
     Transactions on Power Systems **28**(4) (2013), 4897–4908,
     <https://doi.org/10.1109/TPWRS.2013.2251373>.

<span id="ref-queyranne2017"></span>
164. M. Queyranne, L. A. Wolsey. *Tight MIP formulations for bounded up/down
     times and interval-dependent start-ups.* Mathematical Programming
     **164**(1–2) (2017), 129–155,
     <https://doi.org/10.1007/s10107-016-1079-2>.

<span id="ref-rajan2005"></span>
165. D. Rajan, S. Takriti. *Minimum up/down polytopes of the unit commitment
     problem with start-up costs.* IBM Research Report RC23628 (W0506-050),
     IBM T. J. Watson Research Center (2005).
     <!-- no published version on Crossref, OpenAlex (2026-12-24) -->

<span id="ref-wuijts2021"></span>
166. R. H. Wuijts, M. van den Akker, M. van den Broek. *An improved
     algorithm for single-unit commitment with ramping limits.* Electric
     Power Systems Research **190** (2021), 106720,
     <https://doi.org/10.1016/j.epsr.2020.106720>.

## Stochastic programming

<span id="ref-birge1985"></span>
167. J. R. Birge. *Decomposition and partitioning methods for multistage
     stochastic linear programs.* Operations Research **33**(5) (1985),
     989–1007, <https://doi.org/10.1287/opre.33.5.989>.

<span id="ref-birge2011"></span>
168. J. R. Birge, F. Louveaux. *Introduction to Stochastic Programming.* 2nd
     ed., Springer Series in Operations Research and Financial Engineering,
     Springer (2011), <https://doi.org/10.1007/978-1-4614-0237-4>.

<span id="ref-dupacova2003"></span>
169. J. Dupačová, N. Gröwe-Kuska, W. Römisch. *Scenario reduction in
     stochastic programming: an approach using probability metrics.*
     Mathematical Programming **95**(3) (2003), 493–511,
     <https://doi.org/10.1007/s10107-002-0331-0>.

<span id="ref-efraimidis2006"></span>
170. P. S. Efraimidis, P. G. Spirakis. *Weighted random sampling with a
     reservoir.* Information Processing Letters **97**(5) (2006), 181–185,
     <https://doi.org/10.1016/j.ipl.2005.11.003>.

<span id="ref-gevret-stopt"></span>
171. H. Gevret, N. Langrené, J. Lelong, R. D. Lobato, T. Ouillon, X. Warin,
     A. Maheshwari, P. Gruet. *STochastic OPTimization library in C++.*
     Technical report, EDF Lab, HAL hal-01361291 (version 12),
     <https://hal.science/hal-01361291>.

<span id="ref-heitsch2003"></span>
172. H. Heitsch, W. Römisch. *Scenario reduction algorithms in stochastic
     programming.* Computational Optimization and Applications **24**(2–3)
     (2003), 187–206, <https://doi.org/10.1023/A:1021805924152>.

<span id="ref-infanger1996"></span>
173. G. Infanger, D. P. Morton. *Cut sharing for multistage stochastic
     linear programs with interstage dependency.* Mathematical Programming
     **75**(2) (1996), 241–256, <https://doi.org/10.1007/BF02592154>. The
     cuts of a stage shared among the scenarios, corrected by their dual
     solution when the right-hand sides depend on those of the previous
     stage: the exact counterpart of the rigid shift of the cuts of
     `SDDPSolver` after a change of the scenarios, named in [Appendix
     D](D-concept-block-map.md).

<span id="ref-keutchayan2023"></span>
174. J. Keutchayan, J. Ortmann, W. Rei. *Problem-driven scenario clustering
     in stochastic optimization.* Computational Management Science **20**(1)
     (2023), article 13, <https://doi.org/10.1007/s10287-023-00446-2>.

<span id="ref-pereira1991"></span>
175. M. V. F. Pereira, L. M. V. G. Pinto. *Multi-stage stochastic
     optimization applied to energy planning.* Mathematical Programming
     **52**(1–3) (1991), 359–375, <https://doi.org/10.1007/BF01582895>.
     Stochastic Dual Dynamic Programming, the archetype application of the
     polyhedral and Benders machinery, and the method that `SDDPSolver`
     runs, cited in [Chapter 1](01-introduction.md#ch-1) and in [Appendix
     D](D-concept-block-map.md).

<span id="ref-philpott2008"></span>
176. A. B. Philpott, Z. Guan. *On the convergence of stochastic dual dynamic
     programming and related methods.* Operations Research Letters **36**(4)
     (2008), 450–455, <https://doi.org/10.1016/j.orl.2008.01.013>.

<span id="ref-shapiro2011"></span>
177. A. Shapiro. *Analysis of stochastic dual dynamic programming method.*
     European Journal of Operational Research **209**(1) (2011), 63–72,
     <https://doi.org/10.1016/j.ejor.2010.08.007>.

<span id="ref-vanslyke1969"></span>
178. R. M. Van Slyke, R. J.-B. Wets. *L-shaped linear programs with
     applications to optimal control and stochastic programming.* SIAM
     Journal on Applied Mathematics **17**(4) (1969), 638–663,
     <https://doi.org/10.1137/0117061>.

<span id="ref-wolf2014"></span>
179. C. Wolf, C. I. Fábián, A. Koberstein, L. Suhl. *Applying oracles of
     on-demand accuracy in two-stage stochastic programming: a
     computational study.* European Journal of Operational Research
     **239**(2) (2014), 437–448,
     <https://doi.org/10.1016/j.ejor.2014.05.010>. The null steps decided
     by the stored linearizations, with no oracle call, of the separation
     from the pools of `BundleSolver`
     ([§19](19-nondifferentiable.md)).

<span id="ref-zou2019"></span>
180. J. Zou, S. Ahmed, X. A. Sun. *Stochastic dual dynamic integer
     programming.* Mathematical Programming **175**(1–2) (2019), 461–502,
     <https://doi.org/10.1007/s10107-018-1249-5>.

## The programming language

<span id="ref-iso2020"></span>
181. ISO/IEC 14882:2020. *Programming languages: C++.* International
     Organization for Standardization, Geneva, 2020,
     <https://www.iso.org/standard/79358.html>. The rules of invalidation of
     the iterators of `std::vector` and `std::list` ([vector.modifiers],
     [list.modifiers]) cited in [§4.2](04-block.md#sec-4-2).

## Serialization

<span id="ref-rew1990"></span>
182. R. Rew, G. Davis. *NetCDF: an interface for scientific data access.*
     IEEE Computer Graphics and Applications **10**(4) (1990), 76–82,
     <https://doi.org/10.1109/38.56302>. The serialization format used
     throughout SMS++ ([Chapter 18](18-factories-netcdf.md#ch-18)).

## Floating-point arithmetic

<span id="ref-ogita2005"></span>
183. T. Ogita, S. M. Rump, S. Oishi. *Accurate sum and dot product.* SIAM
     Journal on Scientific Computing **26**(6) (2005), 1955–1988,
     <https://doi.org/10.1137/030601818>. The compensated scalar product by
     which `intMPAlphaRef` of `BundleSolver` recomputes the constants of
     the master problem ([§19.3](19-nondifferentiable.md#sec-19-3)).

## Numerical linear algebra

<span id="ref-businger1965"></span>
184. P. Businger, G. H. Golub. *Linear least squares solutions by
     Householder transformations.* Numerische Mathematik **7**(3) (1965),
     269–276, <https://doi.org/10.1007/BF01436084>. The rank-revealing QR
     by which `HQPDAQPSolver` eliminates the equality rows of the levels
     solved ([§D.2](D-concept-block-map.md#sec-D-2)).

## Primal heuristics

<span id="ref-achterberg2007fp"></span>
185. T. Achterberg, T. Berthold. *Improving the feasibility pump.* Discrete
     Optimization **4**(1) (2007), 77–86,
     <https://doi.org/10.1016/j.disopt.2006.10.004>. The objective
     feasibility pump of `intRoundRelaxation` 2 of `MILPRelaxationSolver`
     ([§16.12](16-change.md#sec-16-12)).

<span id="ref-fischetti2005"></span>
186. M. Fischetti, F. Glover, A. Lodi. *The feasibility pump.* Mathematical
     Programming **104**(1) (2005), 91–104,
     <https://doi.org/10.1007/s10107-004-0570-3>. The feasibility pump of
     `intRoundRelaxation` 2 of `MILPRelaxationSolver`
     ([§16.12](16-change.md#sec-16-12)).

## Reoptimization

<span id="ref-gamrath2015"></span>
187. G. Gamrath, B. Hiller, J. Witzig. *Reoptimization techniques for MIP
     solvers.* Experimental Algorithms (SEA 2015), Lecture Notes in
     Computer Science **9125**, Springer (2015), 181–192,
     <https://doi.org/10.1007/978-3-319-20086-6_14>. The reoptimization of
     SCIP that `intReoptimize` of `SCIPMILPSolver` uses
     ([§6.10](06-solver.md#sec-6-10)).

## Funding acknowledgement

<span id="ref-resilient"></span>
188. RESILIENT, *Resilient Energy System Infrastructure Layouts for
     Industry, E-Fuels and Network Transition*, a project of the Clean
     Energy Transition Partnership (CETPartnership), which is co-funded by
     the European Union under the Horizon Europe research and innovation
     programme, grant agreement no. 101069750
     (<https://resilient-project.github.io>). Much of the recent work on the
     SMS++ `Block` library documented here was carried out in the framework
     of this project, in which SMS++ is interfaced with the energy planning
     tool PyPSA-Eur, as the umbrella project's
     [`README.md`](https://gitlab.com/smspp/smspp-project/-/blob/develop/README.md)
     states among the projects that use SMS++.
