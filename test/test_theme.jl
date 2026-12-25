using Test, AsteroG, DataFrames, AlgebraOfGraphics
import CairoMakie as CM

@testset "Classic theme and user overrides" begin
    figure = CM.Figure()
    axis = CM.Axis(figure[1, 1])
    @test !axis.xgridvisible[] && !axis.ygridvisible[]
    @test !axis.xminorgridvisible[] && !axis.yminorgridvisible[]
    @test axis.leftspinevisible[] && axis.bottomspinevisible[]
    @test !axis.rightspinevisible[] && !axis.topspinevisible[]
    @test axis.xticksvisible[] && axis.yticksvisible[]
    @test CM.Makie.to_color(axis.backgroundcolor[]) == CM.Makie.to_color(:white)
    groups = repeat([:a, :b], inner=4)
    values = [1., 2, 3, 2, 5, 6, 7, 6]
    table = DataFrame(group=groups, value=values)
    chart = data(table) * mapping(:group, :value) * visual(SBoxPlot; posthoc=:tukey)
    grid = draw(chart)
    @test !only(grid.grid).axis.xgridvisible[]
    @test !only(grid.grid).axis.topspinevisible[]
    CM.with_theme(theme_asterog(Axis=(ygridvisible=true,), fontsize=19)) do
        figure, axis, plot = sboxplot(groups, values; posthoc=:tukey)
        @test axis.ygridvisible[]
        @test !axis.xgridvisible[]
        @test !axis.topspinevisible[]
        original = statistical_results(plot; format=:raw)
        axis.ygridvisible = false
        @test statistical_results(plot; format=:raw) === original
        custom = draw(chart; axis=(xgridvisible=true,))
        @test only(custom.grid).axis.xgridvisible[]
    end
    @test !CM.Axis(CM.Figure()[1, 1]).ygridvisible[]
    CM.with_theme(CM.Theme(Axis=(xgridvisible=true, topspinevisible=true))) do
        _, axis, _ = sboxplot(groups, values; posthoc=:tukey)
        @test axis.xgridvisible[] && axis.topspinevisible[]
    end
end
