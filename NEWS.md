# Release notes

Version 0.1.0 was the first release, so the renames listed under it were
made without a deprecation period. This file records the renames in
particular, so that someone reading an old issue or pull request can find
what a term became. The numbers are issues and pull requests of the
repository.

## Unreleased

### Added: clusters of blocks (#130)

Blocks that were sampled together, such as the patients of one clinic, can
be given a cluster label: `clusters`, one label per row, with a matrix, and
`cluster`, the name of a column, with a table. In a trial every block of a
cluster gets the same arrangement of the treatments, and different clusters
are arranged independently. The treatment means are still those of the
blocks; only the p-values change.

Without clusters, the results are those of 0.2.0 to the last bit. With
them, a run shuffles one column per cluster, so it takes less time than
without. "Blocks that are not independent" in the manual says what clusters
are for and what few clusters do to the p-values.

### Breaking: `hdi` returns a named tuple (#132)

`hdi(p)` returns `(lower=..., upper=...)` in place of the plain tuple
`(lower, upper)`. The values are the same, and unpacking by position,
`(lo, hi) = hdi(p)`, works as before. Two things that worked before do not:

- Comparing the result with a plain tuple, `hdi(p) == (0.04, 0.05)`, is now
  `false`, with no error. Compare `Tuple(hdi(p))`, or the fields.
- Broadcasting over the result, `isapprox.(hdi(p), hdi(q))`, is now an
  error. Use the fields, `hdi(p).lower` and `hdi(p).upper`.

The functions inside the package that return several values return named
tuples too, and `CONTRIBUTING.md` makes that a rule.

### Added: blocks that are not independent (#125)

- The home page states that the test treats the blocks as independent units,
  and a manual page, "Blocks that are not independent", says what goes wrong
  when they are not (pseudoreplication: repeated responses for one block and
  treatment, or blocks sampled together), what the library does about it,
  and where to read more. The glossary defines pseudoreplication and
  cluster.
- The error for a block and treatment with more than one row in a tidy table
  now says that the test takes one response per block and treatment, and
  names that page.
- Folds and seeds are no longer given as examples of blocks (#128). The folds
  of one dataset share training data, and several seeds on one dataset are
  repeated runs, so neither gives independent blocks. The manual page names
  folds as a case to watch for.

## 0.2.0 (2026-11-16)

The p-values for a fixed generator state differ from those of 0.1.0, which
is why the minor number changes. The interface is unchanged.

### Changed: the package's own shuffle (#95, #96)

Each trial now shuffles the blocks with a shuffle of the package's own, in
place of Julia's `shuffle!`. The shuffle is most of a trial, and this one is
faster: in the runs timed for #96 (one thread, 20 blocks x 3 treatments to
700 x 50), a run took 8 to 46% less time on Julia 1.13 and 33 to 62% less on
Julia 1.10, the smallest problem gaining least.

- **The p-values for a fixed generator state changed, once.** The same
  `rng`, responses and number of trials give different p-values from those
  of 0.1.0. They are as valid as before (the exact-enumeration and Sakai
  reference tests pass unchanged) and differ from the earlier ones by Monte
  Carlo error. To reproduce numbers recorded with 0.1.0, install 0.1.0.
- Everything else about reproducibility is as it was: the p-values for a
  fixed generator state do not depend on the number of threads, on the
  chunks or on how Julia is started.
- The arrangement a trial makes of its random stream no longer depends on
  the Julia version. With 0.1.0 it did: Julia's `shuffle!` was rewritten
  between Julia 1.10 and 1.13 and arranges the same stream differently
  (`shuffle!(Xoshiro(1), collect(1:10))` starts with 10 on Julia 1.10.12 and
  with 2 on 1.13.2), so 0.1.0 gives different p-values for the same seed on
  those two versions. Seeding the stream is still Julia's, so a new Julia
  can still change the p-values for a seed.
- The interface is unchanged.

### Changed: a run makes its buffers once (#95, #97)

The matrices a trial shuffles are made once, by `init`, one for every
thread, where they were made again for every chunk of 64 trials. A step
starts one task for every thread, and each task takes chunks until none is
left. The p-values are the same to the last bit. A run allocates far less:
20 000 trials of 700 blocks x 50 treatments allocated 188 MiB and now
allocate 9, most of what is left being the trials' random streams. The time
of a run is unchanged on a quiet machine.

### Changed: a short step has work for every thread (#95, #105)

A task takes a chunk of 64 trials at a time, or less when the step has too
few trials to give every thread a chunk. Before, a step of 4 chunks had work
for 4 tasks on any number of threads, so a run with a monitor and few
trials, or a small `every`, left threads idle: with the default checkpoints,
20 000 trials of 700 blocks x 50 treatments on ten threads took 1.9 times
as long with a monitor as without, and now take 1.3 times as long. The
p-values, the checkpoints and the interface are unchanged, and so is a run
without a monitor.

A monitor still costs time on many threads, because the threads stop at
every checkpoint; "Watching a run" in the documentation now says by how
much and what to do about it (#107).

## 0.1.0 (2026-11-11)

### Added

- The documentation site, built with Documenter.jl from `docs/` and deployed
  to GitHub Pages (#69): the manual, the API reference and a glossary. The
  README is now a short front door that links to it, and `?RandomizedTukeyHSD`
  describes the package at the REPL.

### Renamed

The vocabulary moved from the information-retrieval words the method came
with to the statistical ones (#38, #42). The documentation has a glossary that
maps the words.

| Before                         | Now                           |
|--------------------------------|-------------------------------|
| `B`                            | `trials`                      |
| `systems=`                     | `treatments=`                 |
| `system1`, `system2`           | `treatment1`, `treatment2`    |
| `scores` (the matrix argument) | `responses`                   |
| `value=` (table keyword)       | `response=`                   |
| `scores_matrix`, `wide_scores` | `tidy_matrix`, `wide_matrix`  |
| topic, system, score           | block, treatment, response    |

`B` became `trials` in #39 (and `--B` was kept as an alias of the CLI that
no longer exists); the rest in #42. The first four rows are the public API:
the keyword and the argument of `randomized_tukey_hsd`, and the fields of
its result (the function itself was replaced in #58, below). `value=` is
the keyword of the table method (#41), and the two helpers are unexported.
The last row is the words in documentation, identifiers, tests and
fixtures.

Error messages changed with the words (for example "need at least two
treatments", "responses contain N NaN values"). The reference fixtures in
`test/data` are now `block,treatment,response`, and the stored outputs of
Sakai's code have the header `treatment1,treatment2,difference,p`.

### Added

- The generator is an optional first argument, as in `rand(rng, ...)`
  (#26, #31, #32, #33).
- Tables.jl tables are accepted, wide or tidy, with the names carried by the
  data (#41, #48).
- Results for a fixed generator state are the same at any number of
  threads (#24, #25).
- `MonteCarloPValue(exceeding, trials)` keeps a p-value with the trials it
  came from, and `hdi(p; level=0.95, prior=(1, 1))` and
  `probability_below(p, alpha; prior=(1, 1))` describe its Monte Carlo
  error: a highest density interval of the exact p-value, and the
  probability that it is below `alpha`. `pvalue` extends
  `StatsAPI.pvalue`. The result of `solve` is unchanged.
  This adds the dependencies SpecialFunctions and StatsAPI (#55).

### Added: monitors (#54, #57)

`init` and `solve` take `monitor=` and `every=`. A monitor is a type with a
method of `emit(monitor, checkpoint)`, called by `solve!` at every checkpoint
(every `every` trials, rounded up to chunks, and at the end) with a
`Checkpoint(trials, planned, pvalues, done)`. The checkpoint holds a copy
of the p-values, never the run, so a monitor can only observe: it cannot
change the results, which are the same with or without it, and stopping is
not offered (see #44). `NoMonitor()` is the default and with it `solve!` still
runs all its trials in one go. `LogMonitor()` emits a Logging record at
`LogLevel(-1)`, below `Info`, with the `progress` key progress bars read. Adds
the standard library Logging as a dependency.

### Added: precision targets (#43, #57)

`trials_for(target; p=0.5)` gives the number of trials that meets a
precision target, to pass to `FixedTrials`. The targets are
`StandardError(se)`, a bound on the standard error of a p-value, and
`HDIWidth(width; level=0.95, prior=(1, 1))`, a bound on the width of the
interval `hdi` reports. `p` is the exact p-value to assume; the default is
the worst case. A target is a type with a method `trials_for(target, p)`, so
others (a decision error, say) can be added. The test and its results are
unchanged.

### Changed: a random stream for every trial (#34, #57)

Each trial's random stream is now derived from a base seed and the number
of the trial, rather than one stream per chunk of 64 trials. The base seed
is the one value `init` draws from `rng`. The consequences:

- **The p-values for a fixed generator state changed, once.** They are as
  valid as before (the exact-enumeration and Sakai reference tests pass) but
  are different draws, so a recorded fixed-seed result is not reproduced by
  this version.
- The chunk size no longer affects the results; it only schedules the work.
  The README's caveat about it is gone.
- The memory for seeds is one number instead of one per 64 trials, and a
  run needs no planned total, which later rules need.
- Cost: every trial starts from the observed arrangement again and seeds
  a generator, which is a hash. The smallest problems take about twice as
  long (20 blocks × 3 treatments), 50 blocks × 100 treatments about 6 %
  longer, and the larger the problem the less it shows (see #34, #64).

### Added: a run that can be stepped (#57, #61)

`init` now returns a run that holds the counts of the trials so far.
`step!(run, nchunks=1)` advances it by chunks of 64 trials, `trials(run)`
says how many trials are done, and `pvalues(run)` gives a
`MonteCarloPValue` for each pair; `solve!` steps through what is left and
reports as before. Only `FixedTrials` exists, so a step past its trials
throws. The results are unchanged (the output of `benchmark/snapshot.jl` is
byte-identical), and a run keeps one count per pair instead of the ranges of
all the trials. Seeds are still drawn at `init` for all the chunks (#34
changed that, above).

### Changed: the interface is CommonSolve's (#57, #58)

`randomized_tukey_hsd` is removed. The test is now run with the verbs of
[CommonSolve.jl](https://github.com/SciML/CommonSolve.jl), which are
re-exported:

```julia
problem = RandomizedTukeyProblem(responses; treatments=["A", "B", "C"])
results = solve(problem, FixedTrials(10_000); rng=Xoshiro(1))
```

- `RandomizedTukeyProblem` is the data. Its constructor checks it (at least
  two treatments, one name per column, no `NaN`), with the same errors as
  before. A matrix and a Tables.jl table are the two constructors; a
  table's shape, wide or tidy, is taken from the `block`, `treatment` and
  `response` keywords as before.
- `FixedTrials(trials)` replaces the `trials` keyword.
- **`rng` is now a keyword** (`rng=Xoshiro(1)`), no longer the first
  positional argument, because CommonSolve needs the first positional
  argument to be a type of the package (reverses #26, #31).
- The result is the same vector of named tuples, and the p-values for a
  given generator state are the same as before: the output of
  `benchmark/snapshot.jl` is byte-identical.
- **The Julia floor is 1.10** (it was 1.9): CommonSolve 0.2.14 needs it.
- Adds the dependency CommonSolve.

### Removed

- The command-line interface (`bin/rthsd.jl`) and the helpers only it
  used. `examples/run.jl` shows how to read a CSV from a script (#49,
  #50). The last commit with the CLI is the parent of the first commit of
  #50.

### Changed

- `NaN` in the responses is an error (#22, #23).
- P-values are counted by binary search over the sorted ranges, and the
  trials no longer allocate (#4, #5, #20, #21); results for a fixed
  generator state are the same as before these two changes.

### Changed: the means are added in a fixed order (#74)

- The observed means and the means of every trial are now added by one
  plain loop, one block after the other. They were added by `mean(...;
  dims=1)` and `sum!`, whose order of addition can change with how Julia is
  started (for instance with and without `--check-bounds=yes`). That
  changed the last bit of a mean, and so whether a trial that equals the
  observed difference was counted. On `test/data/tiny.csv` the pair (A, B)
  gave 0.3935 in one mode and 0.3889 in the other for the same seed and
  data (the library's p-value, 400 000 trials: 0.3942 and 0.3894). It now
  gives the same value in every mode.
- In the default mode the old code could report a p-value of 0 for the
  pair with the largest difference when the responses were on a grid
  (`tiny.csv`, pair (A, C): 0.0 against 0.00472 now), although the smallest
  possible p-value is 6/1296 there, because the observed arrangement and its
  relabelings are themselves among the arrangements. They are now always
  counted.
- For random continuous responses (50 blocks and 6 treatments, 8 blocks and
  4 treatments) the p-values for a fixed seed are identical before and
  after. For tied data they can differ from earlier development versions.
- The package no longer depends on `Statistics` (it used it only for that
  one `mean`).
