# Clusters of blocks (#130): every block of a cluster gets the same
# arrangement of the treatments in a trial.

using Random

@testset "clusters" begin
    responses = rand(Xoshiro(130), 9, 4)
    labels = ["c", "a", "a", "b", "c", "b", "b", "a", "c"]
    trials = 5_000

    plain = tukey(Xoshiro(1), responses; trials=trials)
    clustered = tukey(Xoshiro(1), responses; trials=trials, clusters=labels)

    @testset "every block its own cluster is the test without clusters" begin
        for singletons in (1:9, ["b$i" for i in 9:-1:1])
            @test tukey(
                Xoshiro(1),
                responses;
                trials=trials,
                clusters=singletons,
            ) == plain
        end
    end

    @testset "the means are those of the blocks" begin
        for (r, s) in zip(clustered, plain)
            @test (r.treatment1, r.treatment2) == (s.treatment1, s.treatment2)
            @test isapprox(r.mean1, s.mean1)
            @test isapprox(r.mean2, s.mean2)
            @test isapprox(r.difference, s.difference)
        end
    end

    @testset "the labels only say which blocks go together" begin
        renamed = replace(labels, "a" => 1, "b" => 2, "c" => 3)
        @test tukey(Xoshiro(1), responses; trials=trials, clusters=renamed) ==
              clustered
    end

    @testset "it is the test without clusters on the sums" begin
        sums = reduce(
            vcat,
            [sum(responses[labels .== l, :]; dims=1) for l in unique(labels)],
        )
        on_sums = tukey(Xoshiro(1), sums ./ 3; trials=trials)
        @test [r.pvalue for r in clustered] == [r.pvalue for r in on_sums]
    end

    # clusters of unequal sizes, so that sums and means of clusters differ
    @testset "exact enumeration, clusters of $sizes blocks" for sizes in (
        (1, 3, 2),
        (2, 2, 2, 1),
    )
        x = rand(Xoshiro(sum(sizes)), sum(sizes), 3)
        groups = reduce(vcat, [fill(c, n) for (c, n) in enumerate(sizes)])
        exact = exact_clustered_pvalues(x, groups)
        trials = 50_000
        results = tukey(Xoshiro(2), x; trials=trials, clusters=groups)
        for (r, p) in zip(results, exact)
            @test abs(r.pvalue - p) <= tolerance(p, trials)
        end
    end

    @testset "the exact p-values are those of the sums" begin
        x = rand(Xoshiro(7), 6, 3)
        groups = [1, 2, 2, 2, 3, 3]
        sums = reduce(vcat, [sum(x[groups .== c, :]; dims=1) for c in 1:3])
        @test isapprox(exact_clustered_pvalues(x, groups), exact_pvalues(sums))
    end

    @testset "tables" begin
        names = ["A", "B", "C", "D"]
        expected = tukey(
            Xoshiro(1),
            responses;
            trials=trials,
            treatments=Symbol.(names),
            clusters=labels,
        )

        wide = (
            id=1:9,
            group=labels,
            A=responses[:, 1],
            B=responses[:, 2],
            C=responses[:, 3],
            D=responses[:, 4],
        )
        @test tukey(
            Xoshiro(1),
            wide;
            trials=trials,
            block=:id,
            cluster=:group,
        ) == expected
        no_id = Base.structdiff(wide, NamedTuple{(:id,)})
        @test tukey(Xoshiro(1), no_id; trials=trials, cluster="group") ==
              expected

        tidy = (
            block=repeat(1:9, 4),
            treatment=repeat(names, inner=9),
            response=vec(responses),
            group=repeat(labels, 4),
        )
        r = tukey(
            Xoshiro(1),
            tidy;
            trials=trials,
            block=:block,
            treatment=:treatment,
            response=:response,
            cluster=:group,
        )
        @test [x.pvalue for x in r] == [x.pvalue for x in expected]
    end

    @testset "errors" begin
        @test_throws r"at least two clusters" RandomizedTukeyProblem(
            responses;
            clusters=fill("a", 9),
        )
        @test_throws DimensionMismatch RandomizedTukeyProblem(
            responses;
            clusters=labels[1:8],
        )
        @test_throws r"1 missing" RandomizedTukeyProblem(
            responses;
            clusters=[missing; labels[2:end]],
        )

        tidy = (
            b=[1, 1, 2, 2],
            t=["A", "B", "A", "B"],
            r=[1.0, 2.0, 3.0, 4.0],
            c=["x", "y", "y", "y"],
        )
        @test_throws r"block 1 is in two clusters" RandomizedTukeyProblem(
            tidy;
            block=:b,
            treatment=:t,
            response=:r,
            cluster=:c,
        )
        @test_throws r"must be different columns" RandomizedTukeyProblem(
            tidy;
            block=:b,
            treatment=:t,
            response=:r,
            cluster=:b,
        )
        @test_throws r"no column :nope for the cluster" RandomizedTukeyProblem(
            tidy;
            block=:b,
            treatment=:t,
            response=:r,
            cluster=:nope,
        )
        wide = (c=["x", "y"], A=[1.0, 2.0], B=[3.0, 4.0])
        @test_throws r"block and cluster must be" RandomizedTukeyProblem(
            wide;
            block=:c,
            cluster=:c,
        )
    end
end
