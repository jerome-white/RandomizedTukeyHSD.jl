# Blocks that are not independent

Each trial shuffles the responses within every block, and it shuffles each
block independently of the others. So the test treats the blocks as
independent units. When they are not, the shuffled ranges vary less than the
responses do, and the p-values are too small. The test still runs, and
nothing in its output shows the problem.

Treating observations that are not independent as if they were is called
*pseudoreplication* (Hurlbert, 1984). Two forms of it are common in data for
this package:

- **Repeated responses.** One treatment is measured several times in one
  block: a randomized algorithm is run several times on one dataset, a lab
  measures one sample in replicate, a rater scores one item twice. Entered as
  separate blocks, the repeats count as independent blocks.
- **Blocks sampled together.** Several blocks were drawn as a group, and a
  treatment's responses are correlated within the group: several questions
  about one passage, patients of one clinic. Such a group is a *cluster*.
  Entered as they are, the blocks of a cluster count as independent blocks.

The folds of a cross-validation are a case to watch for. They share training
data, so their results are correlated: in 10-fold cross-validation, each pair
of training sets shares 80% of the examples (Dietterich, 1998). Entered as
blocks, the folds of one dataset count as independent blocks.

Whether blocks form clusters is a question of how they were collected.
Abadie et al. (2023) argue that whether to account for clustering is a
question of design, of how units were sampled or how treatments were
assigned, and not of correlation in the data alone.

## What the library does

A tidy table with more than one row for a block and treatment is rejected,
with an error that names the pair. The library does not combine the rows for
you: how to summarize repeated responses is part of your analysis, as with
[Missing responses](@ref). The library cannot detect the other cases, because
they are facts about how the data were collected: repeats that were given
their own block ids, and clusters.

## Where to read more

- Hurlbert, S. H. (1984). Pseudoreplication and the design of ecological
  field experiments. *Ecological Monographs* 54(2), 187-211.
  [doi:10.2307/1942661](https://doi.org/10.2307/1942661). The paper that
  named the problem, with a review of how often it occurred in published
  experiments.
- Cochran, W. G. (1977). *Sampling Techniques*, 3rd edition. Wiley. The
  standard text on sampling. Its chapters on single-stage cluster sampling
  cover blocks sampled together, and its chapters on subsampling (two-stage
  sampling) cover several measurements drawn from each sampled unit.
- Kish, L. (1965). *Survey Sampling*. Wiley. Introduced the design effect:
  how much a design such as cluster sampling changes the variance of an
  estimate, compared with a simple random sample of the same size.
- Hayes, R. J. and Moulton, L. H. (2017). *Cluster Randomised Trials*, 2nd
  edition. Chapman and Hall/CRC.
  [doi:10.4324/9781315370286](https://doi.org/10.4324/9781315370286). The
  chapter "Analysis Based on Cluster-level Summaries" analyzes clustered data
  through one summary per cluster.
- Abadie, A., Athey, S., Imbens, G. W. and Wooldridge, J. M. (2023). When
  should you adjust standard errors for clustering? *The Quarterly Journal of
  Economics* 138(1), 1-35.
  [doi:10.1093/qje/qjac038](https://doi.org/10.1093/qje/qjac038). When
  clustering needs to be accounted for, and why that depends on the design.
- Dietterich, T. G. (1998). Approximate statistical tests for comparing
  supervised classification learning algorithms. *Neural Computation* 10(7),
  1895-1923.
  [doi:10.1162/089976698300017197](https://doi.org/10.1162/089976698300017197).
  Tests for comparing two learning algorithms on one dataset, and what
  overlapping training sets do to them.

Most of these sources work with the variance of estimates, or with trials in
which a whole cluster receives one treatment. In this package every block
receives every treatment, and the test is a randomization test, so their
methods do not carry over word for word. Adapting them to your data is part
of your analysis.
