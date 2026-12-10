"""
    tidy_matrix(blocks, treatments, responses, clusters=nothing)

Arrange tidy rows, one per block and treatment, into a blocks x treatments
matrix of `Float64`. The three vectors have the same length: row `i` says
that treatment `treatments[i]` had response `responses[i]` in block
`blocks[i]`.

`clusters`, if given, has the same length and labels the cluster of each
row's block.

Returns a named tuple `(; responses, treatments, clusters)`: the matrix,
the treatment names, one per column, and the cluster label of each block,
one per row (`nothing` without `clusters`). Blocks and treatments are in
the order they first appear. A pair that has no row, and a `missing`
response, become `NaN`, which the test rejects.

Throws a `DimensionMismatch` if the vectors differ in length, and an
`ArgumentError` if a block and treatment pair appears more than once or the
rows of a block have different cluster labels.
"""
function tidy_matrix(blocks, treatments, responses, clusters=nothing)
    nrows = length(responses)
    if length(blocks) != nrows || length(treatments) != nrows
        msg =
            "$(length(blocks)) blocks, $(length(treatments)) treatments " *
            "and $nrows responses"
        throw(DimensionMismatch(msg))
    end

    block_index = Dict{eltype(blocks), Int}()
    treatment_index = Dict{eltype(treatments), Int}()
    names = eltype(treatments)[]
    rows = Vector{Int}(undef, nrows)
    cols = Vector{Int}(undef, nrows)

    # a new key gets the next number, so a number past the count is new
    nblocks = 0
    ntreatments = 0

    for i in eachindex(blocks, treatments, responses)
        block = blocks[i]
        treatment = treatments[i]

        row = get!(block_index, block, nblocks + 1)
        if row > nblocks
            nblocks = row
        end

        col = get!(treatment_index, treatment, ntreatments + 1)
        if col > ntreatments
            ntreatments = col
            push!(names, treatment)
        end

        rows[i] = row
        cols[i] = col
    end

    matrix = fill(NaN, nblocks, ntreatments)
    seen = falses(nblocks, ntreatments)

    for i in eachindex(responses)
        row, col = rows[i], cols[i]

        if seen[row, col]
            msg =
                "more than one response for block $(repr(blocks[i])) " *
                "and treatment $(repr(treatments[i])); the test takes one " *
                "response per block and treatment (see \"Blocks that " *
                "are not independent\" in the manual)"
            throw(ArgumentError(msg))
        end

        seen[row, col] = true
        if !ismissing(responses[i])
            matrix[row, col] = responses[i]
        end
    end

    labels = _block_clusters(clusters, blocks, rows, nblocks)

    return (responses=matrix, treatments=names, clusters=labels)
end

# The cluster label of each of the `nblocks` blocks of `tidy_matrix`, from
# the label of each row; `rows` is the block of each row. Without clusters,
# `nothing`.
function _block_clusters(::Nothing, blocks, rows, nblocks)
    return nothing
end

function _block_clusters(clusters::AbstractVector, blocks, rows, nblocks)
    if length(clusters) != length(rows)
        msg = "$(length(clusters)) cluster labels for $(length(rows)) responses"
        throw(DimensionMismatch(msg))
    end

    labels = Vector{eltype(clusters)}(undef, nblocks)
    labelled = falses(nblocks)
    for i in eachindex(clusters)
        row = rows[i]
        if !labelled[row]
            labels[row] = clusters[i]
            labelled[row] = true
        elseif !isequal(labels[row], clusters[i])
            msg =
                "block $(repr(blocks[i])) is in two clusters, " *
                "$(repr(labels[row])) and $(repr(clusters[i]))"
            throw(ArgumentError(msg))
        end
    end

    return labels
end

"""
    wide_matrix(names, columns)

Arrange a wide table, one column of responses per treatment, into a
blocks x treatments matrix of `Float64`, one row per row of the table.
`names` are the treatment names and `columns` the columns, in the same
order. A `missing` response becomes `NaN`, which the test rejects.

Returns a named tuple `(; responses, treatments)`: the matrix and the
names. Throws a `DimensionMismatch` if the columns differ in length or
`names` and `columns` in number, and an `ArgumentError` if a column is not
numeric.
"""
function wide_matrix(names, columns)
    if length(names) != length(columns)
        msg = "$(length(names)) names for $(length(columns)) columns"
        throw(DimensionMismatch(msg))
    end

    nrows = isempty(columns) ? 0 : length(first(columns))
    matrix = fill(NaN, nrows, length(columns))

    for (j, column) in enumerate(columns)
        if length(column) != nrows
            msg =
                "column $(repr(names[j])) has $(length(column)) rows, " *
                "not $nrows"
            throw(DimensionMismatch(msg))
        end

        if !(nonmissingtype(eltype(column)) <: Real)
            throw(ArgumentError("column $(repr(names[j])) is not numeric"))
        end

        for (i, response) in enumerate(column)
            if !ismissing(response)
                matrix[i, j] = response
            end
        end
    end

    return (responses=matrix, treatments=collect(names))
end

# Arrange a table into a blocks x treatments matrix, the treatment names
# and the cluster of each block, returned as by `tidy_matrix`. `block`,
# `treatment`, `response` and `cluster` are column names or `nothing`; the
# docstring of `RandomizedTukeyProblem` says what each combination means.
function _table_responses(table, block, treatment, response, cluster)
    if table isa AbstractMatrix
        msg =
            "a matrix must have real elements, got $(eltype(table)); " *
            "use NaN for a missing response"
        throw(ArgumentError(msg))
    end

    if !Tables.istable(table)
        msg = "expected a matrix or a Tables.jl table, got $(typeof(table))"
        throw(ArgumentError(msg))
    end

    columns = Tables.columns(table)
    available = collect(Tables.columnnames(columns))
    roles =
        (block=block, treatment=treatment, response=response, cluster=cluster)

    asked = Dict{Symbol, Symbol}()
    for (role, name) in pairs(roles)
        if name !== nothing
            asked[role] = Symbol(name)
            if !(asked[role] in available)
                msg =
                    "no column $(repr(asked[role])) for the $role; " *
                    "columns are $(join(repr.(available), ", "))"
                throw(ArgumentError(msg))
            end
        end
    end

    if treatment === nothing && response === nothing
        return _wide_table(
            columns,
            available,
            get(asked, :block, nothing),
            get(asked, :cluster, nothing),
        )
    end

    roles_asked = length(asked) - haskey(asked, :cluster)
    if roles_asked != 3
        msg =
            "for a tidy table give block, treatment and response; " *
            "for a wide one give none of them (or only block)"
        throw(ArgumentError(msg))
    end

    if length(unique(values(asked))) != length(asked)
        msg =
            "block, treatment, response and cluster must be different " *
            "columns, got $(join(repr.(values(asked)), ", "))"
        throw(ArgumentError(msg))
    end

    clusters = _column(columns, get(asked, :cluster, nothing))

    return tidy_matrix(
        Tables.getcolumn(columns, asked[:block]),
        Tables.getcolumn(columns, asked[:treatment]),
        Tables.getcolumn(columns, asked[:response]),
        clusters,
    )
end

# Every column but `block` and `cluster` is a treatment; either may be
# `nothing`.
function _wide_table(columns, available, block, cluster)
    if block !== nothing && block == cluster
        msg = "block and cluster must be different columns, got $(repr(block))"
        throw(ArgumentError(msg))
    end

    treatments = Symbol[]
    for name in available
        if name != block && name != cluster
            push!(treatments, name)
        end
    end

    data = [Tables.getcolumn(columns, name) for name in treatments]
    (; responses, treatments) = wide_matrix(treatments, data)

    clusters = _column(columns, cluster)

    return (; responses, treatments, clusters)
end

# The column `name` of a table, or `nothing` for no column.
function _column(columns, ::Nothing)
    return nothing
end

function _column(columns, name)
    return collect(Tables.getcolumn(columns, name))
end
