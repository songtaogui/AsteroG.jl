using Test, AsteroG, AlgebraOfGraphics, DataFrames, CategoricalArrays

@testset "Partitioned sample exploration and drawing" begin
    table = DataFrame(panel=repeat(["north", "south"], inner=24),
        category=repeat(repeat(["control", "treated"], inner=12), 2),
        sex=repeat(repeat(["female", "male"], inner=6), 4),
        value=[100panel + 10category + 4sex + observation^1.5
            for panel in 1:2 for category in 1:2 for sex in 1:2 for observation in 1:6])
    for role in (:col, :row, :layout)
        layer = data(table) * mapping(:category, :value; NamedTuple{(role,)}((:panel,))...)
        spec = layer * sigmark(test=:welch_t)
        results = analysis(spec)
        @test results isa AnalysisCollection
        @test length(results) == 2
        @test all(result -> result.counts == [12, 12], results.results)
        @test nrow(statistical_table(results)) == 2
        @test Symbol(:panel_, role) in propertynames(statistical_table(results))
        @test occursin("north", sprint(show, MIME"text/plain"(), results))
        @test_throws KeyError results[NamedTuple{(role,)}(("absent",))]
        figure = draw(spec * visual(SBoxPlot; result=results))
        plots = [plot for entry in figure.grid for plot in entry.axis.scene.plots if plot isa SBoxPlot]
        @test length(plots) == 2
        @test all(plot -> any(result -> statistical_results(plot; format=:raw) === result, results.results), plots)
        direct = draw(layer * visual(SBoxPlot; test=:welch_t))
        for entry in direct.grid, plot in entry.axis.scene.plots
            plot isa SBoxPlot || continue
            @test Set(statistical_results(plot; format=:raw).groups) == Set(table.category)
        end
        @test_throws ArgumentError draw(layer * visual(SBoxPlot; result=first(results.results)))
    end
    for compare in (:groups, :dodge)
        spec = data(table) * mapping(:category, :value; dodge=:sex, color=:sex, col=:panel) * sigmark(; compare)
        results = analysis(spec)
        @test all(result -> result isa ConditionalResult && result.compare == compare, results.results)
        @test nrow(statistical_table(results)) == 4
        figure = draw(spec * visual(SBoxPlot; result=results))
        for entry in figure.grid, plot in entry.axis.scene.plots
            plot isa SBoxPlot || continue
            raw = statistical_results(plot; format=:raw)
            @test raw in results.results
            @test Set(raw.groups) == Set(zip(table.category, table.sex))
            @test all(family -> family.counts == [6, 6], raw.families)
        end
        unpartitioned = data(table[table.panel .== "north", :]) *
            mapping(:category, :value; dodge=:sex) * sigmark(; compare)
        @test analysis(unpartitioned) isa ConditionalResult
    end
    single = data(table) * mapping(:value; col=:panel, color=:sex) * sigmark(null=0)
    results = analysis(single)
    @test length(results) == 4
    figure = draw(single * visual(SDensity; result=results))
    @test sum(count(plot -> plot isa SDensity, entry.axis.scene.plots) for entry in figure.grid) == 4
    incomplete = copy(table)
    allowmissing!(incomplete, :value)
    incomplete.value[2] = missing
    results = @test_logs (:warn, r"Removed 1") analysis(data(incomplete) * mapping(:category, :value; col=:panel) * sigmark())
    @test results[(col="north",)].counts == [11, 12]
    @test results[(col="north",)].metadata.dropped_rows == [2]
    @test_throws ArgumentError analysis(data(incomplete) * mapping(:category, :value; col=:panel) * sigmark(dropmissing=false))
    @test_throws ArgumentError analysis(data(table) * mapping(:category, :value; group=:sex) * sigmark())
    @test_throws ArgumentError analysis(data(table) * mapping([:category], :value) * sigmark())
    @test_throws ArgumentError analysis(data(table) * mapping(:category, :value; col=:category) * sigmark())
    reversed = table[reverse(axes(table, 1)), :]
    spec = data(reversed) * mapping(:category, :value; color=:category, col=:panel) * sigmark(test=:welch_t, alternative=:less)
    explored = analysis(spec)
    drawn = draw(spec * visual(SBoxPlot))
    for entry in drawn.grid, plot in entry.axis.scene.plots
        plot isa SBoxPlot || continue
        result = statistical_results(plot; format=:raw)
        @test result.groups == ["control", "treated"]
        @test only(result.comparisons).estimate ≈ only(first(explored.results).comparisons).estimate
        @test only(result.comparisons).p_value ≈ only(first(explored.results).comparisons).p_value
    end
    paired = copy(table)
    paired.subject = repeat(1:6, 8)
    paired.value .+= sin.(1:nrow(paired))
    paired_spec = data(paired) * mapping(:category, :value; id=:subject => nonnumeric, dodge=:sex, col=:panel) *
        sigmark(test=:paired_t, paired=true)
    paired_results = analysis(paired_spec)
    @test length(paired_results) == 2
    @test all(result -> all(family -> family.counts == [6, 6] && family.plan.paired, result.families), paired_results.results)
    paired_figure = draw(paired_spec * visual(SBoxPlot; result=paired_results))
    @test sum(count(plot -> plot isa SBoxPlot, entry.axis.scene.plots) for entry in paired_figure.grid) == 2
end

@testset "Experimental order is not graphical sorting" begin
    table = DataFrame(category=repeat(["control", "low", "high"], inner=6, outer=2),
        panel=repeat(["north", "south"], inner=18),
        condition=repeat(["first", "second"], inner=3, outer=6),
        value=[10group + sin(observation) + observation for panel in 1:2 for group in 1:3 for observation in 1:6])
    order = ["control", "low", "high"]
    for dodged in (false, true)
        layer = data(table) * mapping(:category, :value; col=:panel,
            (dodged ? (; dodge=:condition) : (;))...)
        @test_throws ArgumentError analysis(layer * sigmark(test=:jtt))
        @test_throws r"Trend tests require order" draw(layer * visual(SBoxPlot; test=:jtt))
        @test_throws ArgumentError analysis(layer * sigmark(test=:welch_t, comparisons=:adjacent))
        @test_throws r"Adjacent comparisons require order" draw(layer * visual(SBoxPlot; test=:welch_t, comparisons=:adjacent))
        ordered = analysis(layer * sigmark(; test=:jtt, order))
        @test length(ordered) == 2
        adjacent = analysis(layer * sigmark(; test=:welch_t, comparisons=:adjacent, order))
        @test nrow(statistical_table(adjacent; component=:comparisons)) == (dodged ? 8 : 4)
    end
    table.category = categorical(table.category; ordered=true)
    levels!(table.category, order)
    layer = data(table) * mapping(:category, :value; col=:panel)
    @test length(analysis(layer * sigmark(test=:jtt))) == 2
    @test nrow(statistical_table(analysis(layer * sigmark(test=:welch_t, comparisons=:adjacent)))) == 4
    figure = draw(layer * visual(SBoxPlot; test=:jtt))
    @test sum(count(plot -> plot isa SBoxPlot, entry.axis.scene.plots) for entry in figure.grid) == 2
end
