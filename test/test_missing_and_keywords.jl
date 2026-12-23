import CairoMakie, SwarmMakie
using CairoMakie: BoxPlot, Scatter, save
using AlgebraOfGraphics

@testset "Symbol statistics and automatic missing handling" begin
    groups = repeat([1, 2], inner=4)
    values = Union{Missing,Float64}[1, 2, 3, missing, 4, 5, 6, 7]
    complete = coalesce.(values, 2.5)
    stats = compute_stats(groups, complete; test=:tukey, alpha=0.01)
    @test stats.alpha == 0.01
    backend = AsteroG.HypothesisTestsExtra.PostHocPar([complete[1:4], complete[5:8]]; method=:tukey, alpha=0.01)
    @test getproperty.(stats.backend.comparisons, :p_value) == getproperty.(backend.comparisons, :p_value)
    @test_throws ArgumentError compute_stats(groups, complete; test=:asr)
    @test_throws ArgumentError sample_context(groups, complete; result=stats, alpha=0.05)
    counts = [42 18 10; 16 38 16; 10 20 40]
    @test compute_cell_stats(counts; test=:asr_bh) isa CellResult
    @test compute_cell_stats(counts; test=:chisq_bonferroni, cld=true) isa CellCLDResult
    @test_throws ArgumentError compute_cell_stats(counts; test=:tukey)
    @test_throws ArgumentError compute_cell_stats(counts; test=:asr, cld=true)
    @test_throws ArgumentError compute_cell_stats(counts; cld=:yes)
    for recipe in (sboxplot, sviolin, sbarplot, serrorbar, sbeeswarm, sbarswarm, srainclouds)
        figure, axis, plot = recipe(groups, values; test=:tamhane)
        @test plot.stat_context[].stats.counts == [3, 4]
        @test eltype(plot.sample_values[]) <: Real
        @test plot.sample_keep[] == [true, true, true, false, true, true, true, true]
        @test_throws r"Missing observations found" recipe(groups, values; dropmissing=false)
        _, _, complete_plot = recipe(groups, Vector{Union{Missing,Float64}}(complete); dropmissing=false)
        @test length(complete_plot.sample_values[]) == 8
    end
    _, _, plot = sbarswarm(groups, values; swarm_color=fill(:black, 8), markersize=fill(5, 8))
    @test length(plot.clean_swarm_color[]) == 7
    @test length(plot.clean_markersize[]) == 7
    @test statistical_results(plot).metadata.dropped_rows == [4]
    @test statistical_results(plot).metadata.retained_rows == [1, 2, 3, 5, 6, 7, 8]
    original = plot.stat_context[].stats
    plot.swarm_color = fill(:red, 8)
    @test plot.stat_context[].stats === original
    CairoMakie.Makie.update!(plot; arg1=repeat([1, 2], inner=5),
        arg2=Union{Missing,Float64}[1, 2, 3, 4, missing, 5, 6, 7, 8, 9],
        swarm_color=fill(:black, 10), markersize=fill(5, 10))
    @test plot.stat_context[].stats.counts == [4, 5]
    @test length(plot.clean_markersize[]) == 9
    colored = Union{Missing,Symbol}[:red, :red, :red, :red, :blue, :blue, :blue, missing]
    _, _, styled = sboxplot(groups, values; color=colored)
    @test styled.stat_context[].stats.counts == [3, 3]
    @test length(styled.clean_color[]) == 6
    _, _, intervals = serrorbar(groups, values; markersize=fill(9, 8))
    @test intervals.summary_markersize[] == [9, 9]
    _, _, cells = sbubble(counts; alpha=0.01, opacity=0.4)
    @test cells.cell_context[].stats.backend.alpha == 0.01
    @test cells.cell_context[].counts == counts
    @test_throws r"ArgumentError" sboxplot(groups, fill(missing, 8))
    @test_throws r"finite" sboxplot(groups, [NaN; complete[2:end]])
    @test_throws r"finite" sboxplot(groups, [Inf; complete[2:end]])
    @test_throws r"dropmissing must be Bool" sboxplot(groups, values; dropmissing=:drop)
    @test_throws r"nonnegative integer counts" sbubble([1 missing; 3 4])
end

@testset "Post-mapping synchronized cleaning" begin
    table = DataFrame(group=repeat(["A", "B"], inner=4),
        value=Union{Missing,Float64}[1, 2, 3, missing, 4, 5, 6, 7])
    layer = data(table) * mapclean(:group, :value, color=:group)
    @test draw(layer * visual(SBoxPlot; test=:tukey)) !== nothing
    @test draw(layer * visual(BoxPlot)) !== nothing
    rendered = draw(layer * visual(SBoxPlot; test=:tukey, alpha=0.01))
    sample = only(filter(plot -> plot isa SBoxPlot, only(rendered.grid).axis.scene.plots))
    @test sample.stat_context[].stats.alpha == 0.01
    mktempdir() do directory
        path = joinpath(directory, "mapped-missing.svg")
        save(path, rendered.figure)
        @test filesize(path) > 1000
    end
    @test AlgebraOfGraphics._get(SBoxPlot, AlgebraOfGraphics.dictionary([:alpha => 0.01]),
        AlgebraOfGraphics.MixedArguments(), :alpha, 1.0) == 1.0
    @test AlgebraOfGraphics._get(SProportion, AlgebraOfGraphics.dictionary([:alpha => 0.01, :opacity => 0.4]),
        AlgebraOfGraphics.MixedArguments(), :alpha, 1.0) == 0.4
    @test ismissing(table.value[4])
    table.panel = Union{Missing,String}["one", "one", "one", missing, "one", "one", "one", "one"]
    @test draw(data(table) * mapclean(:group, :value, col=:panel) * visual(SViolin)) !== nothing
    @test draw(data(table) * mapclean(:group, :value => (value -> value + 1)) * visual(SBoxPlot)) !== nothing
    @test draw(mapclean([1, 1, 1, 2, 2, 2], Union{Missing,Float64}[1, 2, missing, 3, 4, 5]) * visual(Scatter)) !== nothing
    @test_throws r"mapclean supports long-form" draw(data(table) * mapclean(:group, [:value, :value]) * visual(Scatter))
    @test_throws ArgumentError draw(data(DataFrame(group=[1,2], value=[missing,missing])) * mapclean(:group, :value) * visual(Scatter))
end

@testset "Symbol-only statistical settings" begin
    @test !isdefined(AsteroG, :TestSpec)
    @test !isdefined(AsteroG, :CellTestSpec)
    @test !isdefined(AsteroG, :CellCLDSpec)
    groups = repeat([:A, :B], inner=3)
    values = [1., 2, 3, 4, 5, 6]
    for invalid in ("tukey", (; method=:tukey), 1)
        @test_throws ArgumentError compute_stats(groups, values; test=invalid)
        @test_throws ArgumentError compute_cell_stats([30 10; 10 30]; test=invalid)
    end
    @test_throws MethodError compute_stats(groups, values, :tukey)
end
