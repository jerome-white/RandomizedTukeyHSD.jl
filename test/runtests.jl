using Test
using RandomizedTukeyHSD

include("helpers.jl")

@testset "RandomizedTukeyHSD" begin
    include("aqua.jl")
    include("randomized_tukey.jl")
    include("summation.jl")
    include("streams.jl")
    include("shuffle.jl")
    include("reference.jl")
    include("clusters.jl")
    include("threads.jl")
    include("tables.jl")
    include("input.jl")
    include("table_input.jl")
    include("solve.jl")
    include("pvalue.jl")
    include("target.jl")
    include("monitor.jl")
end
