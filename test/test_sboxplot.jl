using Test
using AsteroG
using DataFrames
import CairoMakie
using CairoMakie: save
using AlgebraOfGraphics: data, mapping, visual, draw

@testset "Recipe-first statistics" begin
    groups = repeat(["control", "low", "high"], inner=6)
    values = vcat([1.0, 2, 3, 2, 1, 3], [4.0, 5, 6, 5, 4, 6], [8.0, 9, 10, 9, 8, 10])
    spec = :tukey
    result = compute_stats(groups, values; posthoc=spec)

    @test result.groups == ["control", "low", "high"]
    @test StatisticalRecipeSpec(result_type=AnalysisResult).result_type == AnalysisResult
    @test result.counts == [6, 6, 6]
    @test length(result.comparisons) == 3
    @test length(result.cld_letters) == 3
    @test all(comparison -> 0 <= comparison.p_value <= 1, result.comparisons)
    table = DataFrame(treatment=groups, response=values)
    from_table = compute_stats(table; response=:response, compare=:treatment, posthoc=spec)
    @test [entry.p_value for entry in from_table.comparisons] ==
        [entry.p_value for entry in result.comparisons]
    for method in (:tamhane, :dunn_bonferroni, :dunn_sidak, :nemenyi)
        alternative = compute_stats(groups, values; posthoc=method)
        @test length(alternative.comparisons) == 3
    end

    @test compute_stats(groups, values; test=:auto).plan.test == :welch_anova
    @test_throws ArgumentError compute_stats(groups, values; posthoc=:tukey, siglevel=1)
    @test_throws ArgumentError compute_stats(groups, values[2:end]; posthoc=spec)
    @test_throws ArgumentError compute_stats([1, 1], [1.0, 2.0]; posthoc=spec)
    @test_throws ArgumentError compute_stats([1, 2, 2], [1.0, 2.0, 3.0]; posthoc=spec)
    @test_throws ArgumentError compute_stats([1, 1, 2, 2], [1.0, missing, 2.0, 3.0]; posthoc=spec)
    @test_throws ArgumentError compute_stats([1, 1, 2, 2], [1.0, Inf, 2.0, 3.0]; posthoc=spec)
    @test_throws ArgumentError compute_stats(table; response=:absent, compare=:treatment, posthoc=spec)

    context = sample_context(groups, values; result)
    @test context.stats === result
    bracket = layout_statmarks(result, sample_anchors(context); label_format=:pvalue)
    @test length(bracket.labels) == 3
    @test length(bracket.segments) == 18
    @test all(point -> point[2] > maximum(values), bracket.anchors)
    cld = layout_statmarks(result, sample_anchors(context); marks=:cld)
    @test length(cld.labels) == 3
    @test isempty(cld.segments)
    reverse_context = sample_context(reverse(groups), reverse(values); result)
    reverse_cld = layout_statmarks(result, sample_anchors(reverse_context); marks=:cld)
    @test first(reverse_cld.anchors)[1] == 3
    @test reverse_cld.labels == cld.labels
    @test_logs (:warn, r"Explicit result takes precedence") sample_context(groups, values; posthoc=spec, result)
    @test sample_context(groups, values).stats.plan.test == :welch_anova
    @test_throws ArgumentError sample_context(replace(groups, "high" => "other"), values; result)
    @test_throws ArgumentError layout_statmarks(result, sample_anchors(context); marks=:unknown)
    @test_throws ArgumentError layout_statmarks(result, sample_anchors(context); gap=0)

    figure, axis, statistical_plot = sboxplot(groups, values; result)
    structured = statistical_results(statistical_plot)
    @test structured isa StatisticalResults
    @test structured.raw === result
    @test statistical_results(statistical_plot; format=:raw) === result
    @test nrow(statistical_results(statistical_plot; format=:table, component=:comparisons)) == 3

    numeric = repeat([30, 10, 20], inner=6)
    numeric_context = sample_context(numeric, values; posthoc=spec)
    @test numeric_context.x == numeric
    identical_values = repeat([1.0, 2, 3, 2, 1, 3], 3)
    identical_context = sample_context(groups, identical_values; posthoc=spec)
    hidden = layout_statmarks(identical_context.stats, sample_anchors(identical_context); show_ns=false)
    @test isempty(hidden.labels)
    @test isempty(hidden.segments)

    @testset "Makie composition and updates" begin
        figure, axis, plot = sboxplot(groups, values; result, axis=(xticks=(1:3, unique(groups)),))
        @test length(plot.plots) == 5
        @test occursin("n =", plot.sample_count_label[])
        original_stats = plot.stat_context[].stats
        plot.marks = :cld
        @test length(plot.mark_labels[]) == 3
        @test isempty(plot.mark_segments[])
        @test plot.stat_context[].stats === original_stats
        live_figure, live_axis, live_plot = sboxplot(groups, values; posthoc=spec)
        initial_stats = live_plot.stat_context[].stats
        CairoMakie.Makie.update!(live_plot, groups, values .+ 1)
        @test live_plot.stat_context[].stats !== initial_stats
        @test live_plot.sample_values[] == values .+ 1
        plot.mark_color = :red
        plot.show_outliers = false
        @test plot.stat_context[].stats === original_stats
        mktempdir() do directory
            filename = joinpath(directory, "sboxplot.png")
            save(filename, figure)
            @test filesize(filename) > 0
        end
    end

    @testset "AoG positions and facets" begin
        layer = data(table) * mapping(:treatment, :response) * visual(SBoxPlot; posthoc=spec)
        grid = draw(layer)
        @test !isnothing(grid)
        recipe_plots = filter(plot -> plot isa SBoxPlot, only(grid.grid).axis.scene.plots)
        @test length(recipe_plots) == 1
        @test only(recipe_plots).stat_context[].stats.counts == [6, 6, 6]
        faceted = vcat(table, table)
        faceted.panel = repeat(["first", "second"], inner=nrow(table))
        facet_grid = draw(data(faceted) * mapping(:treatment, :response, col=:panel) * visual(SBoxPlot; posthoc=spec))
        @test !isnothing(facet_grid)
        @test length(facet_grid.grid) == 2
        for entry in facet_grid.grid
            facet_plots = filter(plot -> plot isa SBoxPlot, entry.axis.scene.plots)
            @test length(facet_plots) == 1
            @test only(facet_plots).stat_context[].stats.counts == [6, 6, 6]
        end
        mktempdir() do directory
            filename = joinpath(directory, "facets.png")
            save(filename, facet_grid)
            @test filesize(filename) > 0
        end
    end
end
