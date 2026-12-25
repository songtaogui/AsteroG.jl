using Test, AsteroG, AlgebraOfGraphics, DataFrames
import Makie

@testset "Facet and dodge inference boundaries" begin
    table = DataFrame(
        species=repeat(["Adelie", "Chinstrap", "Gentoo"], inner=12),
        sex=repeat(repeat(["female", "male"], inner=6), 3),
        value=[100species + 10sex + observation^1.5
            for species in 1:3 for sex in 1:2 for observation in 1:6])
    for marked in (false, true)
        layer = data(table) * mapping(:sex, :value, col=:species)
        figure = marked ? draw(layer * sigmark(test=:welch_t) * visual(SBoxPlot)) :
            draw(layer * visual(SBoxPlot; test=:welch_t))
        plots = [plot for entry in figure.grid for plot in entry.axis.scene.plots if plot isa SBoxPlot]
        @test length(plots) == 3
        for plot in plots
            result = statistical_results(plot; format=:raw)
            @test result.counts == [6, 6]
            @test result.plan.test == :welch_t
            @test length(result.comparisons) == 1
            @test abs(only(result.comparisons).estimate) ≈ 10
            marked && @test Set(result.groups) == Set(table.sex)
        end
    end
    for (compare, family_count, group_count) in ((:groups, 2, 3), (:dodge, 3, 2))
        figure = draw(data(table) * mapping(:species, :value, dodge=:sex, color=:sex) *
            visual(SBoxPlot; compare))
        plot = only(filter(plot -> plot isa SBoxPlot, only(figure.grid).axis.scene.plots))
        result = statistical_results(plot; format=:raw)
        @test length(result.families) == family_count
        @test all(family -> family.counts == fill(6, group_count), result.families)
    end
end

@testset "Statistical exploration contracts" begin
    table = DataFrame(group=repeat([:control, :treated], inner=5),
        value=[1., 2, 4, 3, 5, 4, 7, 5, 8, 9])
    calls = Ref(0)
    adapter = TestAdapter(kind=:twosample,
        run=(samples, options) -> begin
            calls[] += 1
            AsteroG.HypothesisTests.UnequalVarianceTTest(samples...)
        end,
        summarize=(backend, options) -> (; pvalue=AsteroG.HypothesisTests.pvalue(backend)))
    register_test!(:exploration_test, adapter; aliases=(:explore,),
        display_name="Exploration test", statistic=:t)
    try
        spec = data(table) * mapping(:group, :value) * sigmark(test=:explore)
        @test calls[] == 0
        result = analysis(spec)
        @test calls[] == 1
        @test result.plan.test == :exploration_test
        @test occursin("Comparisons", sprint(show, MIME"text/plain"(), result))
        @test test_info(:explore).adapter === adapter
        @test occursin("Exploration test", sprint(show, MIME"text/plain"(), test_info(:explore)))
        @test :explore in Iterators.flatten(list_tests(kind=:twosample).aliases)
        @test_throws ArgumentError register_test!(:broken_registration, adapter; aliases=(:explore,))
        @test :broken_registration ∉ list_tests().canonical
        @test_throws ArgumentError register_test!(:broken_registration, adapter; aliases=(:auto,))
        @test :broken_registration ∉ list_tests().canonical
        figure = @test_logs (:warn, r"visual keywords override sigmark") draw(spec * visual(SBoxPlot; test=:mann_whitney))
        plotted = only(filter(plot -> plot isa SBoxPlot, only(figure.grid).axis.scene.plots))
        @test statistical_results(plotted; format=:raw).plan.test == :mann_whitney
        @test calls[] == 1
        reused = @test_logs (:warn, r"Explicit result takes precedence") draw(spec * visual(SBoxPlot; result))
        reused_plot = only(filter(plot -> plot isa SBoxPlot, only(reused.grid).axis.scene.plots))
        @test statistical_results(reused_plot; format=:raw) === result
        @test calls[] == 1
        referenced = draw(data(table) * mapping(:group, :value) *
            sigmark(test=:wttest, comparisons=:reference, reference=:control) * visual(SBoxPlot))
        reference_plot = only(filter(plot -> plot isa SBoxPlot, only(referenced.grid).axis.scene.plots))
        reference_result = statistical_results(reference_plot; format=:raw)
        @test Set(reference_result.groups) == Set(table.group)
        comparison = only(reference_result.comparisons)
        @test reference_result.groups[comparison.group2] == :control
        @test comparison.estimate > 0
        @test_throws ArgumentError draw(spec)
        @test_throws ArgumentError sigmark(unknown_option=true)
        @test_throws ArgumentError analysis(data(table) * mapping(:group, :value, col=:group) * sigmark())
        direct = analysis(data(table) * mapping(:group, :value) * sigmark(result=nothing))
        @test direct.plan.test == :welch_t
        one = analysis(data(table) * mapping(:value) * sigmark(null=0))
        @test one.plan.test == :one_sample_t
        transformed = analysis(data(table) * mapping(:group, :value => (value -> 2value)) * sigmark())
        @test only(transformed.comparisons).estimate ≈ 2only(direct.comparisons).estimate
        register_test!(:exploration_test, adapter; overwrite=true, aliases=(:explore_new,))
        @test :explore ∉ Iterators.flatten(list_tests().aliases)
        @test test_info(:explore_new).canonical == :exploration_test
    finally
        unregister_test!(:exploration_test)
    end
    @test :explore_new ∉ Iterators.flatten(list_tests().aliases)

    for (constructor, opacity) in ((sdensity, 0.35), (shistogram, 0.45))
        _, _, plot = constructor(table.value)
        @test Makie.to_value(first(plot.plots).color) == Makie.to_color((:gray, opacity))
        @test plot.summary_mean_color[] == :firebrick
        @test plot.summary_median_color[] == :steelblue
        @test plot.summary_linestyle[] == :dash
        @test plot.mark_size[] == 16
        @test length(plot.summary_positions[]) == 2
        plot.color = Makie.to_color(:purple)
        @test Makie.to_value(first(plot.plots).color) == Makie.to_color(:purple)
        _, _, explicit = constructor(table.value; color=:orange)
        @test Makie.to_value(first(explicit.plots).color) == :orange
    end
end
