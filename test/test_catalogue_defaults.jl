using Test, AsteroG, DataFrames
import CairoMakie

@testset "Discoverable test catalogue" begin
    catalogue = list_tests()
    @test catalogue isa DataFrame
    @test issorted(catalogue.canonical)
    @test allunique(catalogue.canonical)
    @test Set(catalogue.canonical) == Set(keys(AsteroG.TEST_INFO))
    @test :wttest in only(catalogue[catalogue.canonical .== :welch_t, :aliases])
    @test all(==(:twosample), list_tests(kind=:twosample).kind)
    @test all(==(:categorical), list_tests(group=:categorical).group)
    @test all(isnothing, list_tests(group=:none).group)
    @test list_tests(group=:ordered).canonical == [:jonckheere_terpstra]
    @test isempty(list_tests(kind=:onesample, group=:ordered))
    @test eltype.(eachcol(list_tests(kind=:unknown))) == eltype.(eachcol(catalogue))
    @test_throws ArgumentError list_tests(kind="twosample")
    @test_throws ArgumentError list_tests(group=1)
    @test_throws ArgumentError list_tests(data=[])
    catalogue.name .= "Changed locally"
    @test test_info(:welch_t).name != "Changed locally"
end

@testset "Core swarm and graphical defaults" begin
    groups = repeat(["A", "B"], inner=8)
    values = [offset + sin(index) + index / 3 for offset in (0., 2.) for index in 1:8]
    @test Base.get_extension(AsteroG, :AsteroGSwarmMakieExt) === nothing
    for algorithm in (:default, :none, :wilkinson, :uniform, :pseudorandom, :quasirandom)
        figure, axis, plot = sbeeswarm(groups, values; algorithm)
        @test plot.seed[] == 123
        @test plot.width[] == 0.6
        @test any(child -> child isa AsteroG.SwarmMakie.Beeswarm, plot.plots)
        @test statistical_results(plot; format=:raw) isa AnalysisResult
        plot.seed = 456
        @test plot.seed[] == 456
    end
    _, _, histogram = shistogram(values)
    @test histogram.strokewidth[] == 0.8
    _, _, histogram = shistogram(values; strokewidth=0)
    @test histogram.strokewidth[] == 0
    for recipe in (sboxplot, sviolin, srainclouds, sbarplot, sbarswarm)
        _, _, plot = recipe(groups, values)
        @test plot.width[] == 0.6
    end
end
