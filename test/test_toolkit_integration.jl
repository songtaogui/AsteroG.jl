using Test
using AsteroG
using AoGRecipeUtil
import CairoMakie as CM
import AlgebraOfGraphics as AoG
using DataFrames

include(joinpath(pkgdir(AoGRecipeUtil), "examples", "custom_recipe.jl"))
using .CustomAoGRecipeExample

@testset "General recipe toolkit" begin
    @testset "Contracts and external opt-in" begin
        @test !isdefined(AoGRecipeUtil, :HypothesisTestsExtra)
        @test validate_recipe(SplitTile)
        @test validate_recipe(OffsetDots, [1, 2], [3., 4.])
        @test recipe_mergeable(OffsetDots) == false
        @test recipe_mergeable(SBoxPlot)
        @test recipe_contract(SErrorBar).legend == CM.Makie.Scatter
        @test recipe_aesthetics(SplitTile)[1] == AoG.AesX
        @test recipe_aesthetics(SBoxPlot)[:dodge].first == :orientation
        @test occursin("preserve", describe_recipe(SplitTile))
        @test recipe_contract(SplitTile) isa AoGRecipeUtil.RecipeContract
        @test !isdefined(AsteroG, :RecipeTools)
        @test isempty(intersect(Set(names(AsteroG)), Set(names(AoGRecipeUtil))))
    end

    @testset "Domains and counts without inference" begin
        table = cell_table([:first, :first, :second], [:one, :one, :two], [2, 3, 4]; row_order=[:second, :first])
        @test table.counts == [0 4; 5 0]
        @test cell_columns(table).row == [:second, :first, :second, :first]
        @test cell_columns(table).count == [0, 5, 4, 0]
        @test cell_table([:only], [:only], [0]).counts == zeros(Int, 1, 1)
        @test_throws ArgumentError cell_table([1], [1], [-1])
        @test_throws ArgumentError cell_table([1], [1], [0.5])
        @test_throws OverflowError cell_table([1, 1], [1, 1], [typemax(Int), 1])
        @test_throws ArgumentError cell_table([missing], [1], [1])
        @test_throws ArgumentError compute_cell_stats(zeros(Int, 1, 1); test=:asr_bonferroni)
    end

    @testset "Pure geometry and responsive native recipe" begin
        upper = AsteroG._split_geometry([1], [2], 1., 1., :upper)
        lower = AsteroG._split_geometry([1], [2], 1., 1., :lower)
        @test upper[1] == CM.Point2f[(0.5, 1.5), (0.5, 2.5), (1.5, 2.5)]
        @test lower[1] == CM.Point2f[(0.5, 1.5), (1.5, 2.5), (1.5, 1.5)]
        @test_throws ArgumentError AsteroG._split_geometry([1], [2], 1., 1., :both)
        @test_throws ArgumentError AsteroG._split_geometry([1], [2], 0., 1., :upper)
        figure, axis, plot = splittile([1, 2], [1, 2]; color=[:red, :blue])
        @test length(plot.tile_polygons[]) == 2
        plot.width = 0.6
        @test isapprox(first(plot.tile_polygons[][1])[1], 0.7)
        plot.half = :lower
        @test plot.tile_polygons[][1][3][2] == 0.5
        CM.Makie.update!(plot, [1, 2, 3], [1, 2, 3]; color=:green)
        @test length(plot.tile_polygons[]) == 3
        @test CM.Makie.to_color(first(plot.plots).color[]) == CM.Makie.to_color(:green)
        plot.visible = false
        @test first(plot.plots).visible[] == false
        plot.visible = true
        mktempdir() do directory
            path = joinpath(directory, "triangles.png")
            CM.save(path, figure)
            @test filesize(path) > 0
        end
    end

    @testset "Native AoG layers and subvisual" begin
        table = cell_table([:second, :first, :second, :first], [:one, :one, :two, :two], [30, 10, 12, 33]; row_order=[:second, :first])
        layers = contingency_layers(table)
        @test layers.points isa AoG.Layer
        @test layers.labels isa AoG.Layer
        @test contingency(table) isa AoG.Layer
        processed = AoG.ProcessedLayers(contingency(table)).layers
        @test Set(layer.label for layer in processed) == Set([:points, :labels])
        @test all(layer -> !haskey(layer.named, :cell_count), processed)
        point_layer = only(filter(layer -> layer.label == :points, processed))
        @test sort(vcat(point_layer.named[:markersize]...)) == sort(vec(table.counts))
        grid = AoG.draw(contingency(table) * AoG.subvisual(:points, color=:red) * AoG.subvisual(:labels, fontsize=18))
        axis = only(grid.grid).axis
        native_points = only(filter(plot -> plot isa CM.Makie.Scatter, axis.scene.plots))
        @test CM.Makie.to_color(native_points.color[]) == CM.Makie.to_color(:red)
        @test any(plot -> plot isa CM.Makie.Text && plot.fontsize[] == 18, axis.scene.plots)
        result = compute_cell_stats(table.counts; test=:asr_bonferroni, rows=table.rows.keys, columns=table.columns.keys)
        @test cell_annotations(table, result) isa AoG.Layer
        @test_throws ArgumentError cell_annotations(CellTable(table.rows, table.columns, table.counts .+ 1), result)
        annotated = AoG.draw(contingency(table; text=false) + cell_annotations(table, result; show_ns=true))
        @test length(annotated.grid) == 1
        cells = DataFrame(column=repeat(["one", "two"], inner=2), row=repeat(["first", "second"], outer=2),
            upper=["A", "B", "A", "A"], lower=["B", "A", "B", "B"])
        spec = AoG.data(cells) * splitcells() * AoG.subvisual(:upper, strokewidth=2, strokecolor=:black)
        processed_split = AoG.ProcessedLayers(spec).layers
        @test Set(layer.label for layer in processed_split) == Set([:upper, :lower])
        @test all(layer -> !haskey(layer.primary, :upper_color) && !haskey(layer.primary, :lower_color), processed_split)
        separate_scales = AoG.ProcessedLayers(AoG.data(cells) * splitcells(
            upper=:upper => AoG.scale(:UpperAllele), lower=:lower => AoG.scale(:LowerAllele))).layers
        @test Set(layer.scale_mapping[:color] for layer in separate_scales) == Set([:UpperAllele, :LowerAllele])
        split_grid = AoG.draw(spec)
        tile_plots = filter(plot -> plot isa SplitTile, only(split_grid.grid).axis.scene.plots)
        @test !isempty(tile_plots)
        @test all(plot -> plot.strokewidth[] == 2, filter(plot -> plot.half[] == :upper, tile_plots))
        @test Set(plot.half[] for plot in tile_plots) == Set([:upper, :lower])
        faceted = vcat(cells, cells[1:2, :])
        faceted.panel = vcat(fill("complete", 4), fill("partial", 2))
        facet_grid = AoG.draw(AoG.data(faceted) * AoG.mapping(col=:panel) * splitcells())
        @test length(facet_grid.grid) == 2
        external = AoG.draw(AoG.data(DataFrame(group=["one", "two"], value=[1., 2.], color=["a", "b"])) *
            AoG.mapping(:group, :value, color=:color) * AoG.visual(OffsetDots))
        @test length(external.grid) == 1
        mktempdir() do directory
            for (name, result) in (("counts", grid), ("annotation", annotated), ("split", split_grid), ("facets", facet_grid), ("external", external))
                path = joinpath(directory, "$name.png")
                CM.save(path, result)
                @test filesize(path) > 0
            end
        end
    end

    @testset "Keyed multi-panel template" begin
        prepared = prepare_criteria([:first, :second], [:one, :two], Bool[1 0; 0 1];
            row_order=[:second, :first], metrics=(; score=[20., 10.]), metric_rows=[:second, :first])
        @test prepared.values == Bool[0 1; 1 0]
        @test prepared.metrics.score == [20., 10.]
        @test_throws ArgumentError prepare_criteria([:first], [:one], [1;;])
        @test_throws ArgumentError prepare_criteria([:first], [:one], Bool[1;;]; metrics=(; score=[1]), metric_rows=[:other])
        @test_throws ArgumentError prepare_criteria([:first], [:one], Bool[1;;]; metrics=(; score=[NaN]))
        result = criteria_panel([:first, :second], [:one, :two], Bool[1 0; 0 1];
            row_order=[:second, :first], metrics=(; score=[10., 20.], other=[-2., 3.]))
        @test result isa PanelResult
        @test keys(result.axes.metrics) == (:score, :other)
        @test result.prepared.metrics.score == [20., 10.]
        @test result.axes.conditions.yreversed[]
        @test result.axes.metrics.score.yreversed[]
        @test result.axes.metrics.score.yticks[] == result.axes.conditions.yticks[]
        result.plots.metrics.score.color = :orange
        @test CM.Makie.to_color(result.plots.metrics.score.color[]) == CM.Makie.to_color(:orange)
        CM.scatter!(result.axes.conditions, [1.], [1.]; color=:red)
        @test isempty(criteria_panel([:only], [:only], Bool[1;;]).axes.metrics)
        @test_throws ArgumentError criteria_panel([:only], [:only], Bool[1;;]; metric_axis=(; yscale=log10))
        mktempdir() do directory
            path = joinpath(directory, "criteria.png")
            CM.save(path, result.figure)
            @test filesize(path) > 0
        end
    end
end
