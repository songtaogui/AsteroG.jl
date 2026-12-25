using Test
using AsteroG
using DataFrames
import CairoMakie
import SwarmMakie
import HypothesisTestsExtra
using AlgebraOfGraphics: data, mapping, visual, draw

@testset "Cell and grouped recipe protocols" begin
    counts = [30 10 15; 12 33 10; 20 18 17]
    row_keys = ["control", "low", "high"]
    column_keys = [:first, :second, :third]

    @testset "Keyed cell inference and component CLD" begin
        @test AsteroG._stat_label(0.03, false, :stars) == "ns"
        @test AsteroG._stat_label(0.08, true, :stars) == "p=$(format_pvalue(0.08))"
        @test AsteroG._stat_label(0.03, true, :stars) == "*"
        result = compute_cell_stats(counts; test=:asr_bonferroni, rows=row_keys, columns=column_keys)
        reference = HypothesisTestsExtra.PostHocContingencyCell(counts; method=:asr_bonferroni)
        @test result isa AbstractStatResult
        @test result.backend.adj_pvals_matrix == reference.adj_pvals_matrix
        @test result.backend.sig_matrix == reference.sig_matrix
        anchors = CellAnchors([(row_keys[2], column_keys[1]), (row_keys[1], column_keys[2])], [(7., 2.), (5., 3.)])
        labels = cell_labels(result, anchors; show_ns=true, label_format=:pvalue)
        @test labels == [format_pvalue(reference.adj_pvals_matrix[2,1]), format_pvalue(reference.adj_pvals_matrix[1,2])]
        cld = compute_cell_stats(counts; cld=true, rows=row_keys, columns=column_keys)
        @test size(cld.letters) == size(counts)
        @test length(cld.backends) == 3
        @test cell_labels(cld, anchors) == [cld.letters[2,1], cld.letters[1,2]]
        @test_throws ArgumentError compute_cell_stats(counts; test=:tukey)
        @test_throws ArgumentError compute_cell_stats(counts ./ sum(counts); test=:asr_bonferroni)
        @test_throws ArgumentError compute_cell_stats([0 0; 1 2]; test=:asr_bonferroni)
        @test_throws ArgumentError compute_cell_stats([-1 2; 3 4]; test=:asr_bonferroni)
        @test_throws ArgumentError cell_labels(result, CellAnchors([(:absent, :first)], [(1., 2.)]))
        rows, columns, amounts = AsteroG._matrix_cells(reverse(row_keys), column_keys, reverse(counts; dims=1))
        context = cell_context(rows, columns, amounts; result)
        @test context.stats === result
        @test_throws ArgumentError cell_context(rows, columns, amounts .+ 1; result)
    end

    groups = repeat([1, 2], inner=12)
    dodge = repeat(["before", "after"], inner=6, outer=2)
    values = vcat(collect(1.:6.), collect(4.:9.), collect(8.:13.), collect(12.:17.))
    colors = [key == "before" ? :steelblue : :orange for key in dodge]
    posthoc = :tukey

    @testset "Conditional families use actual dodge geometry" begin
        figure, axis, plot = sboxplot(groups, values; posthoc, dodge, compare=:dodge, within=:groups, color=colors)
        context = plot.stat_context[]
        @test context.stats isa ConditionalResult
        @test length(context.stats.families) == 2
        @test all(family -> family.counts == [6,6], context.stats.families)
        expected, expected_width = CairoMakie.Makie.compute_x_and_width(Float64.(groups), 0.6, 0.2,
            repeat([1,2], inner=6, outer=2), CairoMakie.Makie.automatic, 0.03)
        @test plot.sample_positions[] == expected
        @test plot.sample_width[] == expected_width
        @test length(plot.bracket_positions[]) == 2
        @test plot.stat_anchors[].centers == unique(expected)
        original = plot.stat_context[].stats
        plot.width = 0.9
        @test plot.stat_context[].stats === original
        @test plot.stat_anchors[].centers != unique(expected)
        CairoMakie.Makie.update!(plot; bracket=(style=:curly, width=12., textoffset=20., fontsize=22.))
        native = only(filter(child -> child isa CairoMakie.Makie.Bracket, plot.plots))
        @test native.style[] == :curly
        @test native.width[] == 12
        @test native.fontsize[] == 22
        CairoMakie.Makie.update!(plot; bracket=(;))
        @test native.textoffset[] === CairoMakie.Makie.automatic
        @test native.style[] == :square
        @test plot.stat_context[].stats === original
        @test !isempty(plot.stat_limit_points[])
        plot.marks = :cld
        @test isempty(plot.bracket_positions[])
        @test length(plot.cld_labels[]) == 4
        CairoMakie.Makie.update!(plot; compare=:groups, within=:dodge)
        @test plot.stat_context[].stats.compare == :groups
    end

    @testset "Native rendering, scales and headroom" begin
        for constructor in (sboxplot, sviolin, sbeeswarm, sbarswarm, serrorbar, srainclouds)
            for orientation in (:vertical, :horizontal)
                axis_options = orientation == :vertical ? (; yscale=log10) : (; xscale=log10)
                figure, axis, plot = constructor(groups, values; posthoc, dodge, compare=:dodge, color=colors,
                    orientation, axis=axis_options, bracket=(style=:square, fontsize=20.))
                @test length(plot.mark_labels[]) == 2
                @test all(point -> all(isfinite, point), plot.stat_limit_points[])
                @test length(filter(child -> child isa CairoMakie.Makie.Bracket, plot.plots)) == 1
                mktempdir() do directory
                    path = joinpath(directory, "samples.png")
                    CairoMakie.save(path, figure)
                    @test filesize(path) > 0
                end
            end
        end
        figure, axis, rain = srainclouds(groups, values; posthoc, dodge, compare=:dodge, color=colors)
        CairoMakie.Makie.update!(rain, groups, values .+ 2)
        @test rain.sample_values[] == values .+ 2
        @test length(filter(child -> child isa CairoMakie.Makie.RainClouds, rain.plots)) == 1
        rain.visible = false
        rain.visible = true
        @test rain.visible[]
    end

    @testset "Cell bodies support both result contracts" begin
        for constructor in (sheatmap, sproportion, ssankey), cld in (false, true)
            result = compute_cell_stats(counts; cld, rows=row_keys, columns=column_keys)
            figure, axis, plot = constructor(row_keys, column_keys, counts; result, show_ns=true)
            @test plot.cell_context[].stats === result
            @test length(plot.cell_labels[]) == length(counts)
            @test plot.cell_labels[] == cell_labels(result, plot.cell_anchors[]; show_ns=true)
            mktempdir() do directory
                path = joinpath(directory, "cells.png")
                CairoMakie.save(path, figure)
                @test filesize(path) > 0
            end
        end
        figure, axis, plot = sproportion([0 20; 30 10]; test=:asr_bonferroni)
        @test length(plot.cell_anchors[].keys) == 3
        @test maximum(point[2] for polygon in plot.cell_polygons[] for point in polygon) == 1
        figure, axis, flow = ssankey(counts; test=:asr_bonferroni)
        original = flow.cell_context[].stats
        @test all(point -> point[1] < 0.25, flow.cell_anchors[].positions)
        flow.mark_position = 0.5
        @test all(point -> point[1] == 0.5, flow.cell_anchors[].positions)
        @test flow.cell_context[].stats === original
    end

    @testset "AoG color, dodge, orientation and facets" begin
        table = DataFrame(category=groups, treatment=dodge, value=values)
        table.panel = fill("first", nrow(table))
        duplicate = copy(table)
        duplicate.panel .= "second"
        table = vcat(table, duplicate)
        for recipe in (SBoxPlot, SViolin, SBeeSwarm, SBarSwarm, SErrorBar, SRainClouds)
            grid = draw(data(table) * mapping(:category => string, :value, color=:treatment, dodge=:treatment, col=:panel) *
                visual(recipe; posthoc, compare=:dodge, within=:groups))
            @test length(grid.grid) == 2
            for entry in grid.grid
                plot = only(filter(plot -> plot isa recipe, entry.axis.scene.plots))
                @test length(plot.stat_context[].stats.families) == 2
                @test length(plot.stat_anchors[].centers) == 4
            end
        end
        rows, columns, amounts = AsteroG._matrix_cells(row_keys, column_keys, counts)
        cells = DataFrame(group=rows, component=columns, count=amounts)
        heat = draw(data(cells) * mapping(:group, :component, :count) * visual(SHeatmap; test=:asr_bonferroni))
        @test size(only(heat.grid).axis.scene.plots[1].cell_context[].counts) == (3,3)
        proportions = draw(data(cells) * mapping(:group, :component, :count, color=:component) * visual(SProportion; cld=true))
        @test !isnothing(proportions)
    end
end
