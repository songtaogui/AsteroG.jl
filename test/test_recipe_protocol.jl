using Test
using AsteroG
using DataFrames
import CairoMakie
using CairoMakie: save
using AlgebraOfGraphics: data, mapping, visual, draw

include("../examples/custom_recipe.jl")
using .StatisticalRecipeExample

@testset "Statistical recipe protocol" begin
    groups = repeat(["control", "low", "high"], inner=6)
    values = vcat([1., 2, 3, 2, 1, 3], [4., 5, 6, 5, 4, 6], [8., 9, 10, 9, 8, 10])
    posthoc = :tukey
    context = sample_context(groups, values; posthoc)
    result = context.stats
    anchors = sample_anchors(context)

    @testset "Explicit geometry contract" begin
        @test anchors.centers == [1, 2, 3]
        @test anchors.upper == [3, 6, 10]
        @test anchors.value_limits == (1., 10.)
        custom = GroupAnchors(reverse(result.groups), [10, 20, 30], [12, 8, 4]; value_limits=(0, 12))
        geometry = layout_statmarks(result, custom; marks=:cld)
        @test first(geometry.anchors)[1] == 30
        @test geometry.labels == layout_statmarks(result, anchors; marks=:cld).labels
        @test all(index -> geometry.anchors[index][2] > reverse(custom.upper)[index], eachindex(result.groups))
        for marks in (:cld, :bracket)
            vertical = layout_statmarks(result, custom; marks)
            horizontal = layout_statmarks(result, custom; marks, orientation=:horizontal)
            @test horizontal.anchors == reverse.(vertical.anchors)
            @test horizontal.segments == reverse.(vertical.segments)
            @test horizontal.align == (:left, :center)
            @test vertical.align == (:center, :bottom)
        end
        @test_throws ArgumentError GroupAnchors([:one, :one], [1, 2], [3, 4]; value_limits=(0, 4))
        @test_throws ArgumentError GroupAnchors([:one, :two], [1, 1], [3, 4]; value_limits=(0, 4))
        @test_throws ArgumentError GroupAnchors([:one], [Inf], [3]; value_limits=(0, 4))
        @test_throws ArgumentError GroupAnchors([:one], [1], [3]; value_limits=(0, 2))
        @test_throws ArgumentError GroupAnchors([:one], [1, 2], [3]; value_limits=(0, 4))
        missing_group = GroupAnchors([:other], [1], [3]; value_limits=(0, 4))
        @test_throws ArgumentError layout_statmarks(result, missing_group)
        @test_throws ArgumentError layout_statmarks(result, anchors; orientation=:diagonal)
        flat = GroupAnchors(result.groups, (1, 2, 3), (5, 5, 5); value_limits=(5, 5))
        @test all(point -> point[2] > 5, layout_statmarks(result, flat).anchors)
    end

    @testset "Reusable built-in recipes" begin
        for constructor in (sboxplot, sviolin)
            figure, axis, plot = constructor(groups, values; result, marks=:cld)
            @test plot.stat_context[].stats === result
            @test length(plot.plots) == 4
            original_positions = copy(plot.mark_anchors[])
            plot.orientation = :horizontal
            @test plot.mark_anchors[] == reverse.(original_positions)
            @test plot.stat_context[].stats === result
            @test plot.mark_align[] == (:left, :center)
            plot.mark_gap = 0.2
            @test plot.stat_context[].stats === result
            @test all(index -> plot.mark_anchors[][index][1] > original_positions[index][2], eachindex(original_positions))
            plot.visible = false
            @test all(child -> !child.visible[], filter(child -> !(child isa CairoMakie.Makie.Bracket), plot.plots))
            @test isempty(plot.bracket_positions[])
            plot.visible = true
            mktempdir() do directory
                filename = joinpath(directory, "horizontal.png")
                save(filename, figure)
                @test filesize(filename) > 0
            end
        end
        figure, axis, violin = sviolin(groups, values; posthoc)
        original_stats = violin.stat_context[].stats
        violin.bandwidth = 0.5
        @test violin.stat_context[].stats === original_stats
        @test first(violin.plots).datalimits[] === extrema
        CairoMakie.Makie.update!(violin, groups, values .+ 2)
        @test violin.stat_context[].stats !== original_stats
        @test violin.stat_anchors[].upper == anchors.upper .+ 2
    end

    @testset "External recipe without core registration" begin
        figure, axis, plot = smeansd(groups, values; result, marks=:cld)
        @test plot.stat_context[].stats === result
        @test length(plot.plots) == 5
        initial_positions = copy(plot.mark_anchors[])
        plot.spread = 3.0
        @test plot.stat_context[].stats === result
        @test all(plot.body_anchors[].upper .> anchors.upper)
        @test all(index -> plot.mark_anchors[][index][2] > initial_positions[index][2], eachindex(initial_positions))
        @test all(index -> plot.mark_anchors[][index][2] > plot.body_anchors[].upper[index], eachindex(initial_positions))
        plot.orientation = :horizontal
        @test plot.mark_align[] == (:left, :center)
        @test plot.body_direction[] == :x
        @test plot.stat_context[].stats === result
        mktempdir() do directory
            filename = joinpath(directory, "custom.png")
            save(filename, figure)
            @test filesize(filename) > 0
        end
    end

    @testset "AoG opt-in and comparison families" begin
        table = DataFrame(treatment=groups, response=values)
        faceted = vcat(table, table[table.treatment .!= "high", :])
        faceted.panel = vcat(fill("complete", 18), fill("partial", 12))
        for recipe in (SBoxPlot, SViolin, SMeanSD), orientation in (:vertical, :horizontal)
            grid = draw(data(faceted) * mapping(:treatment, :response, col=:panel) * visual(recipe; posthoc, orientation))
            @test length(grid.grid) == 2
            families = [only(filter(plot -> plot isa recipe, entry.axis.scene.plots)).stat_context[].stats for entry in grid.grid]
            @test sort(vec(length.(getproperty.(families, :groups)))) == [2, 3]
            @test all(family -> all(==(6), family.counts), families)
        end
    end
end
