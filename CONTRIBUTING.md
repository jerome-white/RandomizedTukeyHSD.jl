# Contributing

This file records the conventions that contributors, human or
otherwise, are expected to follow. It is short on purpose: where a
convention is the standard one in the Julia ecosystem it is named, not
re-explained.

## Making a change

These rules apply to every contributor, human or agent:

- **Every change has an issue**; however small. Describe the problem
  and the intended change fully enough that someone without your
  context can act on it. Length should be commensurate with achieving
  that level of clarity.
- **One issue, one branch, one pull request.** Branch from `master`
  and name the branch `<type>/<issue>/<short-slug>`. This extends
  [Conventional Branches](https://conventionalbranch.org/): `<type>`
  is one of `feature`, `bugfix`, `hotfix`, `release` or `chore`, and
  `<short-slug>` is a few lowercase words joined by hyphens. We add
  `<issue>`, the number of the issue, as its own segment, which the
  convention does not define. Examples: `feature/79/ai-use` or
  `bugfix/74/summation-order`. Use `chore` for changes to
  documentation, tests, CI and other upkeep. The pull
  request description starts with `Closes #N`, explains what changed,
  why it changed, and the problem it solves. It should also say what
  was verified and what was not.
- **Commit at each logical step**; not once at the end. A commit
  message has a summary line, a body that says what changed and why,
  and ends with `Refs #N` (where N is the issue being
  addressed). Commit history is viewed as part of the project
  documentation: `git blame` should answer "why is it like this".
- **Dependabot pull requests are the exception** to the rules above that
  every change has an issue and to the branch name: Dependabot opens them
  to bump the versions of the GitHub Actions in `.github/workflows`, and the
  pull request itself is the record. The maintainer merges them once CI
  passes, after reading the release notes of a major bump. (They cannot use
  the repository's secrets, so the coverage upload and the documentation
  preview are absent from them; neither fails the checks.)
- **The maintainer merges.** Do not push to `master`, and do not merge your
  own pull request.
- **Run the tests, and build the documentation if you touched it,** before
  you open the pull request (see below).

## Style

The layout of the code is set by
[JuliaFormatter](https://github.com/domluna/JuliaFormatter.jl), configured in
`.JuliaFormatter.toml`, and CI fails if a Julia file is not formatted. Before
you commit, run from the root of the repository:

```bash
julia -e '
  using Pkg
  Pkg.activate(temp=true)
  Pkg.add(name="JuliaFormatter", version="2.14.12")
  using JuliaFormatter
  format(readlines(`git ls-files "*.jl"`))'
```

It formats the Julia files git tracks, so `git add` a new file first. The
version is pinned because a new version of the formatter can lay out the
same code differently. Raise it here and in `.github/workflows/CI.yml`
together, in a pull request of its own that also applies the new layout.

The formatter does not cover everything. Follow these rules by hand:

- Lines are at most 80 columns, and code is ASCII. The formatter wraps
  code, but not long strings or comments.
- Check an argument with an `if` block that throws, not with
  `cond || throw(...)`.
- No module-level mutable globals.
- A helper used once is written inline, not as a function. The one
  exception is a script's `main`, which keeps its loops out of global scope.
- Choose what to do by the type of a value with the methods of one
  function, not with an `if` on its type or on `nothing`: `_notify(monitor,
  run)` and `_notify(::NoMonitor, run)`. Such methods are not single-use
  helpers, even when each is called from one place.
- A function that returns several values returns a named tuple, with each
  value named for what it is: `(; lower, upper)`, not `(lower, upper)`.
  Callers unpack it by name, `(; lower, upper) = hdi(p)`, or take a field,
  `hdi(p).upper`. A `struct` is for a value with behavior of its own, as
  `MonteCarloPValue` has, not for grouping the results of one function.
- Code in docstrings and in the manual follows the same layout. The
  formatter does not reach it.

In general, follow the style of the file you are editing.

The commit that first formatted the code (#131) is listed in
`.git-blame-ignore-revs`, which GitHub's blame view skips. To skip it in
`git blame` too, run `git config blame.ignoreRevsFile .git-blame-ignore-revs`
once.

## Running the tests

```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

or `] test` from the package environment. The suite takes under a minute.
It starts with [Aqua.jl](https://github.com/JuliaTesting/Aqua.jl), the
community's package-quality checks (method ambiguities, undefined exports,
stale dependencies, compat bounds, type piracy and others), run with all
checks at their defaults. If a check has to be relaxed, pass that one
keyword in `test/aqua.jl` and say why in a comment.

CI uploads the coverage of one job to [Codecov](https://codecov.io/gh/jerome-white/RandomizedTukeyHSD.jl)
(the latest Julia on four threads). It is information for review, not a
gate: a failed upload does not fail CI, and no coverage level is required.
A change that adds code should add the tests that cover it.

## Documentation

The documentation is built with [Documenter.jl](https://documenter.juliadocs.org)
from `docs/`: the pages are in `docs/src/`, the configuration in
`docs/make.jl`. To build it:

```bash
julia --project=docs -e 'using Pkg; Pkg.instantiate()'
julia --project=docs docs/make.jl
```

and open `docs/build/index.html`. The `docs` environment needs Julia 1.11
or newer, because `docs/Project.toml` points at the library with a
`[sources]` path entry, which also means the build uses the library as it
is in your checkout. The build fails on a doctest that does not
match, a link that does not resolve, and an exported name without a
docstring (`checkdocs = :exports`), and CI runs the same build on every pull
request. So:

- Document every exported name with a docstring; the API reference is
  generated from the docstrings, and the manual pages link to them with
  `` [`name`](@ref) ``.
- Use a `jldoctest` for an example whose output is deterministic (integers,
  strings). Use `@example` where the output depends on the random stream,
  which Julia does not promise to keep between versions, so a new Julia does
  not fail the build for a harmless change.
- Keep the pages and the docstrings in step with the code in the same change.
  The README stays short; put new explanation in `docs/src/`.

CI deploys the site to the `gh-pages` branch: the development version on a
push to `master`, a versioned copy on a tag, and a preview for each pull
request from this repository (the link is posted on the pull request).
Deployment signs in with the `DOCUMENTER_KEY` repository secret.

## Dependencies and compat

`[compat]` in a `Project.toml` states which versions of each dependency the
package works with. Users and the Julia resolver rely on it, so it is a
promise, and these rules keep the promise honest.

**Two projects.**

- `Project.toml` lists only what the package needs at run time.
- `test/Project.toml` lists every package the tests load directly: `Test`,
  `Aqua`, `DataFrames`, and also the run-time dependencies the tests use
  (`Random`, `Tables`, ...), because the package's own dependencies are not
  loadable from test code unless the test project lists them. Do not use
  `[extras]` and `[targets]`; that is the older form.

**Every entry gets a compat bound.** Each package in `[deps]` of either
project has an entry in that project's `[compat]`, and so does `julia` in
the root project. This includes standard libraries (`"1"`). The General
registry requires an upper-bounded entry only for non-standard-library
dependencies, but Aqua's compat check requires all of them, and one
uniform rule is easier to follow.

**Form of a bound.** Use the major series: `"2"` for a package at 2.x, and
the minor series for a 0.x package (`"0.2"`). Never `">=1"` or `"0"`: the
registry rejects bounds with no upper limit.

**The lower bound is a tested claim.** The `downgrade` job in
`.github/workflows/CI.yml` resolves every dependency to the lowest version
its bound allows and runs the tests on Julia 1.10. The other jobs always
install the newest allowed versions, so they cannot catch a bound that is
too loose.

- A lower bound means "the oldest version known to pass the tests", not
  the oldest version that might work. Do not claim a version the job has
  not run.
- If the `downgrade` job fails, the lower bound is too low. Raise it to the
  oldest version that passes, in the same pull request, and say why in the
  commit message. The usual causes are a function the package uses that
  the old version lacks (the first run of the job found this for
  `CommonSolve.step!` and `StatsAPI.pvalue`) and a numerical difference
  in the old version.
- If you change the code so that it needs a feature of a newer version of
  a dependency, raise the lower bound in the same commit.
- Raising a lower bound is an ordinary change, not a breaking one: users
  of older versions of the dependency can stay on an older version of this
  package. Record it in `NEWS.md` under the release that contains it.

**Widening an upper bound.** When a dependency releases a new major
version, test the package against it first, then widen the bound
(`"2"` becomes `"2, 3"`) in its own commit. Do not widen a bound that has
not been tested.

**Adding a dependency.** Add it to `[deps]` and `[compat]` of the right
project in one commit, then run the tests, which run Aqua. Prefer
dependencies that are registered in General; the registry cannot accept a
package that depends on an unregistered one.

**The Julia floor** is the `julia` entry in the root `Project.toml` (now
1.10), and CI tests it. Raising it is a user-visible change: record it in
`NEWS.md`.

## Use of AI

This package is developed with an AI coding agent, and contributors may use
one too. This section says how, so that readers, reviewers and journals can
judge the work, and what is expected of anyone who contributes with AI.

### How this package was developed

- The initial commit came from another project developed by the
  maintainer
  ([jerome-white/sakai-book](https://github.com/jerome-white/sakai-book/blob/master/chapters/04/rthsd.jl)). That
  implementation was developed by hand, not using a coding agent. The
  first 12 commits in this repository (2020-10-13 to 2021-09-15) come
  from that.
- Since 2026-10-20 (commit `f1d9d51`, "Create the project structure")
  the work has been done with Claude Code. The model it runs has
  changed over time, and each commit names its own (see the
  `Co-Authored-By:` trailer below). The agent turned the script into a
  Julia package and added what came after: the `init`/`solve`/`step!`
  interface, monitors, `trials_for`, table input, tests, benchmarks
  and documentation. The maintainer set the direction, the
  architecture, reviewed the work on GitHub, and corrected it where it
  departed from the design or style they wanted.
- Every change has an issue, a branch and a pull request; so the
  requests, reviews and corrections can be read in order. In practice
  the maintainer sets the agenda: the problem being solved and how
  that problem breaks down into one or more issues. The agent then
  drafts the issues, pull requests and commit messages. The maintainer
  reads them on GitHub and asks for changes; the maintainer merges
  every pull request.
- Every commit an agent wrote has a `Co-Authored-By:` trailer naming the
  model, so the model behind any commit is in the history:

  ```bash
  git log --format='%h %(trailers:key=Co-Authored-By,valueonly)'
  ```

  Commits that do not contain that trailer came from a human.
- Review is not the only evidence of correctness. The library is tested
  against the exact p-values (every within-block arrangement enumerated) and
  against Sakai's own implementation (see `test/reference/README.md`), and CI
  runs the tests on two Julia versions, at the lowest dependency versions,
  and builds the documentation.

### What is expected of contributors

These are requirements. They apply to both people and agents.

- **Say that AI helped**, in the pull request description. Keep the
  `Co-Authored-By:` trailer on commits an agent wrote.
- **You are accountable for what you post** (issues, comments, commits,
  pull requests, code), whoever or whatever wrote it. Maintainers may close
  contributions with unverified claims, text that does not match the code, or
  changes nobody asked for.
- **Do not run an agent unattended.** An agent works in a session that a
  person is running and answers for.
- **Hold AI-written tests and documentation to the standard of code:** the
  tests must test something, and the documentation must be true of the code.
- **Say what you verified** in the pull request, and what you did not.
- The rules in "Making a change" apply, including an issue for every change.

## Releasing

A release is an ordinary change: it has an issue, a branch and a pull
request, and the maintainer merges it. Versions follow
[semantic versioning](https://semver.org) (for a `0.x` version, a change of
the minor number may break the interface).

**In the release pull request**

1. `NEWS.md`: name the section with the version and the date,
   `## X.Y.Z (YYYY-MM-DD)`, and check that it lists every user-visible
   change since the last release. The date is the day the release pull
   request is prepared. The registry merges later and reads neither this
   date nor the one of step 3.
2. `Project.toml`: `version = "X.Y.Z"`. If the minor number of a `0.x`
   version changes (or the major number later), also the bound on the
   package in `docs/Project.toml`, which otherwise excludes the new version
   and fails the Documentation workflow.
3. `CITATION.cff`: `version: X.Y.Z` and `date-released: YYYY-MM-DD`. These
   three versions and the two dates must be equal; they are changed together
   or not at all. Also delete the `doi:` line: it is the DOI of the previous
   version, and the new version does not have one until Zenodo issues it
   (step 8). The `identifiers` entry for all versions stays.
4. The tests pass on every CI job (including the lowest-bounds job), and the
   documentation builds.

**Register** (the maintainer does this, once the pull request is merged)

5. Comment `@JuliaRegistrator register` on the merge commit on GitHub (or in
   an issue). The JuliaRegistrator GitHub app opens a pull request on the
   [General registry](https://github.com/JuliaRegistries/General) with the
   version, from the `Project.toml` of that commit. If the version breaks
   something (for a `0.x` version, a change of the minor number), write
   release notes under the comment, or the registry holds the version back.
   They must contain the word "breaking" or "changelog":

   ```
   @JuliaRegistrator register

   Release notes:

   ## Breaking changes

   - What changed, and what a user of the last version has to do.

   See the changelog in NEWS.md for details.
   ```

   TagBot puts the same notes in the GitHub release.

   The bot acts on that phrase wherever it appears in a new comment, issue
   or issue body, even between backticks. Write it only in the registration
   comment: in an issue or pull request about a release, say "the register
   comment". On 2026-11-16 the phrase in the text of an issue (#115)
   registered 0.2.0 again, without the notes, over the comment that had
   them.
6. The registry's AutoMerge checks it: compat bounds, the package name, a
   license, that the package loads. A new package waits three days before it
   merges; a new version of a registered package waits less. If a check
   fails, the pull request says why; fix it on `master` and comment
   `@JuliaRegistrator register` again, on the new commit. That updates the
   same registry pull request to the new commit and the new notes, and can
   be done for any reason until the registry merges.

**After the registry merges**

7. The TagBot workflow tags the registered commit and creates the GitHub
   release. The tag starts the Documentation workflow, which publishes the
   versioned documentation, and the release is archived by Zenodo, which gives
   it a DOI. If TagBot cannot create the release, create it by hand from the
   tag it pushed (select the existing tag; do not make a new one); Zenodo
   archives a published release either way. TagBot could not create the
   release of 0.1.0 (403, #91) and created that of 0.2.0; the tagged
   commit of 0.1.0 added a workflow file and that of 0.2.0 changed none,
   which may be the difference.
8. In a follow-up pull request: add the DOI of this version to `CITATION.cff`
   (`doi:`) and to the README "Citing" section (once Zenodo has issued it;
   never guess one), and check that the Zenodo record shows the authors, ORCID
   and license of `CITATION.cff`. The record's page also gives the DOI for all
   versions, which does not change.

A registered version cannot be changed or reused. If a release is wrong, fix
it on `master` and release the next patch version.
