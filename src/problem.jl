"""
    RandomizedTukeyProblem(responses; treatments=axes(responses, 2),
                           clusters=nothing)
    RandomizedTukeyProblem(table; block, treatment, response, cluster)

The data a randomized Tukey HSD test is run on, to be solved with
[`solve`](@ref CommonSolve.solve!) and a rule such as
[`FixedTrials`](@ref). A problem says what is tested and nothing about how:
the number of trials and the random number generator come in at `solve`.

The first form takes `responses`, a blocks x treatments matrix of real
numbers, `treatments`, one name per column, and optionally `clusters`, one
label per row.

The second takes a [Tables.jl](https://tables.juliadata.org) table, such as a
`DataFrame`, so that the names of the treatments come with the data. The
shape is told by which of `block`, `treatment` and `response` are given; each
is the name of a column, as a `Symbol` or a `String`.

- **Wide**, with none given: each column is a treatment and each row a
  block. The treatments are named by the column names, as `Symbol`s, as the
  table gives them. Pass only `block` to leave out a column that identifies
  the rows.
- **Tidy**, with all three given: one row per block and treatment, with the
  block in column `block`, the treatment in `treatment` and the response in
  `response`. The treatments are named by the values of the `treatment`
  column, and blocks and treatments are taken in the order they first
  appear.

In either shape, `cluster` names a column that labels the cluster of each
block. In the tidy shape every row of a block must have the same label; in
the wide shape the column is left out of the treatments.

**Clusters** are groups of blocks that were sampled together, such as the
patients of one clinic. Without them, every trial shuffles each block
independently of the others. With them, all the blocks of a cluster get the
same arrangement of the treatments, and different clusters are arranged
independently. The treatment means are still taken over all the blocks, so
they are the same, up to rounding, as without clusters; only the p-values
change. See "Blocks that are not independent" in the manual.

For a table, a `missing` response, and a pair of block and treatment with no
row, become `NaN` and are rejected like any other `NaN`. A matrix with real
elements takes the first form; a matrix of any other element type is
rejected as a table.

Throws an `ArgumentError` if there are fewer than two treatments, if
`responses` contains `NaN` (one `NaN` makes every p-value meaningless,
including those of pairs that do not involve its treatment), if `table` is
not a table, if a column does not exist, if the roles are given partly, if
a cluster label is `missing`, if a block of a tidy table has two cluster
labels, or if there are clusters but fewer than two of them (every p-value
would be 1); and a `DimensionMismatch` if `treatments` does not have one
name per column or `clusters` one label per row.

# Example

```julia
responses = [0.10 0.40 0.70; 0.20 0.50 0.60; 0.15 0.45 0.80; 0.25 0.35 0.65]
problem = RandomizedTukeyProblem(responses; treatments=["A", "B", "C"])

table = (block=["b1", "b1", "b2", "b2", "b3", "b3"],
         treatment=["A", "B", "A", "B", "A", "B"],
         response=[0.1, 0.4, 0.2, 0.5, 0.15, 0.45])
problem = RandomizedTukeyProblem(table; block=:block, treatment=:treatment,
                                 response=:response)

# blocks 1 and 2 were sampled together, and so were 3 and 4
problem = RandomizedTukeyProblem(responses; clusters=["x", "x", "y", "y"])
```
"""
struct RandomizedTukeyProblem{
    R <: AbstractMatrix{<:Real},
    T <: AbstractVector,
    C <: Union{Nothing, AbstractVector},
}
    responses::R
    treatments::T
    clusters::C

    function RandomizedTukeyProblem(
        responses::AbstractMatrix{<:Real},
        treatments::AbstractVector,
        clusters::Union{Nothing, AbstractVector}=nothing,
    )
        ntreatments = size(responses, 2)

        if ntreatments <= 1
            throw(ArgumentError("need at least two treatments"))
        end
        if length(treatments) != ntreatments
            msg =
                "$(length(treatments)) treatment names for " *
                "$ntreatments treatments"
            throw(DimensionMismatch(msg))
        end

        nans = count(isnan, responses)
        if nans != 0
            throw(ArgumentError("responses contain $nans NaN values"))
        end

        _check_clusters(clusters, size(responses, 1))

        return new{typeof(responses), typeof(treatments), typeof(clusters)}(
            responses,
            treatments,
            clusters,
        )
    end
end

# Throw if the cluster labels do not fit the `nblocks` blocks of a problem;
# without clusters there is nothing to check.
function _check_clusters(::Nothing, nblocks)
    return nothing
end

function _check_clusters(clusters::AbstractVector, nblocks)
    if length(clusters) != nblocks
        msg = "$(length(clusters)) cluster labels for $nblocks blocks"
        throw(DimensionMismatch(msg))
    end

    missings = count(ismissing, clusters)
    if missings != 0
        msg = "cluster labels contain $missings missing values"
        throw(ArgumentError(msg))
    end

    if length(unique(clusters)) < 2
        msg =
            "need at least two clusters; with one, every " *
            "arrangement has the observed range"
        throw(ArgumentError(msg))
    end

    return nothing
end

function RandomizedTukeyProblem(
    responses::AbstractMatrix{<:Real};
    treatments::AbstractVector=axes(responses, 2),
    clusters::Union{Nothing, AbstractVector}=nothing,
)
    return RandomizedTukeyProblem(responses, treatments, clusters)
end

function RandomizedTukeyProblem(
    table;
    block=nothing,
    treatment=nothing,
    response=nothing,
    cluster=nothing,
)
    (; responses, treatments, clusters) =
        _table_responses(table, block, treatment, response, cluster)

    return RandomizedTukeyProblem(
        responses;
        treatments=treatments,
        clusters=clusters,
    )
end
