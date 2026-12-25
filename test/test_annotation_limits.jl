using Test, AsteroG, CairoMakie, DataFrames, GLM, StatsModels
using AlgebraOfGraphics

@testset "Panel annotation limits and error-bar caps" begin
    groups = repeat([1, 2, 3], inner=6)
    values = repeat([1., 2, 3, 2, 1, 3], 3) .+ repeat([0, 3, 6], inner=6)

    @testset "Relative text never supplies data coordinates" begin
        for orientation in (:vertical, :horizontal)
            figure, axis, plot = sboxplot(groups, values; test=:none,
                marks=:none, mark_autolimits=false, orientation)
            body_limits = Makie.data_limits(first(plot.plots))
            @test Makie.data_limits(plot) == body_limits
            @test Makie.boundingbox(plot) == Makie.boundingbox(first(plot.plots))
            panel = only(filter(child -> child isa AsteroG.PanelText, plot.plots))
            @test !Makie.isfinite_rect(Makie.data_limits(panel))
            original_result = plot.stat_context[].stats
            plot.n_position = Point2f(-10, 20)
            plot.n_size = 30
            @test Makie.data_limits(plot) == body_limits
            plot.show_n = false
            @test Makie.data_limits(plot) == body_limits
            @test plot.stat_context[].stats === original_result
        end

        figure, axis, plot = sboxplot(groups, values; posthoc=:tamhane,
            marks=:bracket, label_format=:pvalue, figure=(size=(1000, 600),))
        limits = Makie.data_limits(plot)
        @test limits.origin[1] >= 0.7
        @test limits.origin[1] + limits.widths[1] / 2 ≈ 2 atol=1e-5
        @test limits.origin[2] + limits.widths[2] > maximum(last, plot.mark_anchors[])
        @test !isempty(plot.bracket_labels[])
        mktempdir() do directory
            save(joinpath(directory, "brackets.png"), figure)
            @test filesize(joinpath(directory, "brackets.png")) > 0
        end
        Makie.xlims!(axis, 0.5, 3.5)
        Makie.ylims!(axis, 0, 20)
        @test axis.finallimits[].origin ≈ Point2f(0.5, 0)
        @test axis.finallimits[].widths ≈ Vec2f(3, 20)

        for recipe in (sheatmap, sbubble)
            figure, axis, plot = recipe([30 10; 12 33])
            @test Makie.data_limits(plot).origin[1] >= 0.5
            @test Makie.data_limits(plot).origin[2] >= 0.5
        end

        horizontal = collect(101.:112.)
        vertical = 200 .+ [1., 3, 2, 4, 6, 4, 8, 7, 9, 8, 11, 10]
        figure, axis, plot = sscatter(horizontal, vertical)
        limits = Makie.data_limits(plot)
        @test limits.origin[1:2] ≈ [101, 201]
        plot.report = :detailed
        plot.mark_position = Point2f(-20, -30)
        @test Makie.data_limits(plot) == limits

        table = DataFrame(x=horizontal, y=vertical)
        result = compute_regression(table, @formula(y~x))
        figure, axis, plot = sregression(horizontal, vertical; result, predictor=:x)
        @test Makie.data_limits(plot).origin[1] >= 100
        @test Makie.data_limits(plot).origin[2] > 190

        figure, axis, plot = sboxplot(groups, values; posthoc=:tamhane,
            axis=(yscale=log10,))
        @test Makie.data_limits(plot).origin[2] > 0
        table = DataFrame(group=groups, value=values, panel=repeat(["A", "B"], 9))
        @test draw(data(table) * mapping(:group, :value; col=:panel) *
            visual(SBoxPlot, posthoc=:tamhane)) !== nothing
    end

    @testset "Error bars have configurable end caps" begin
        for recipe in (sbarplot, serrorbar, sbarswarm), orientation in (:vertical, :horizontal)
            figure, axis, plot = recipe(groups, values; test=:none, orientation)
            errors = only(filter(child -> child isa Makie.Errorbars, plot.plots))
            @test plot.whiskerwidth[] == 10
            @test errors.whiskerwidth[] == 10
            @test errors.direction[] == (orientation == :vertical ? :y : :x)
            plot.whiskerwidth = 18
            @test errors.whiskerwidth[] == 18
            plot.whiskerwidth = 0
            @test errors.whiskerwidth[] == 0
            @test !errors.whisker_visible[]
        end
    end
end
