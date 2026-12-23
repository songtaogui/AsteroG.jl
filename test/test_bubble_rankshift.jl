using Test, AsteroG, DataFrames, Statistics, AlgebraOfGraphics
import CairoMakie as CM
import SwarmMakie

@testset "Colors and statistical result contracts" begin
    groups = repeat([:first, :second], inner=4)
    values = [1., 2, 3, 2, 5, 6, 7, 6]
    figure, axis, plot = sbarswarm(groups, values; test=:tukey)
    @test plot.swarm_color[] == :black
    original = statistical_results(plot; format=:raw)
    plot.swarm_color = :red
    @test plot.color[] == :steelblue
    @test statistical_results(plot; format=:raw) === original
    swarm = only(filter(child -> child isa SwarmMakie.Beeswarm, plot.plots))
    @test CM.Makie.to_color(swarm.color[]) == CM.Makie.to_color(:red)
    @test AsteroG._contrast_color(:black, :auto, :white) == CM.Makie.to_color(:white)
    @test AsteroG._contrast_color(:white, :auto, :white) == CM.Makie.to_color(:black)
    @test AsteroG._contrast_color((:black, 0), :auto, :white) == CM.Makie.to_color(:black)
    @test AsteroG._contrast_color(:black, :inverse, :white) == CM.Makie.to_color(:white)
    @test AsteroG._stat_label(NaN, false, :stars) == "NA"
    for constructor in (sheatmap, sproportion, ssankey)
        figure, axis, plot = constructor([30 10; 12 33]; test=:asr_bonferroni)
        raw = statistical_results(plot; format=:raw)
        @test raw isa CellResult
        @test nrow(statistical_results(plot; format=:table)) == 4
        @test length(plot.cell_text_colors[]) == length(plot.cell_anchors[].keys)
        plot.colormap = [:black, :white]
        @test statistical_results(plot; format=:raw) === raw
        plot.mark_color = :red
        @test all(==(CM.Makie.to_color(:red)), plot.cell_text_colors[])
    end
    figure, axis, heat = sheatmap([30 10; 12 33]; test=:asr_bonferroni, colormap=[:black, :black])
    @test all(==(CM.Makie.to_color(:white)), heat.cell_text_colors[])
    heat.colormap = [:white, :white]
    @test all(==(CM.Makie.to_color(:black)), heat.cell_text_colors[])
    legacy = DataFrame(group=groups, value=values, panel=fill(:one, 8))
    grouped = AsteroG.get_stats(legacy, SigMarkSpec(method=:wttest, groupby=:panel), Dict(:x=>:group, :y=>:value))
    @test grouped.extra[:grouped]
    @test_throws ArgumentError AsteroG.extract_context(data(legacy) * mapping(:group, :value, col=:panel))
    @test_throws ArgumentError AsteroG.extract_context(data(legacy) * mapping(:group, :value => log))
    _, mapped = AsteroG.extract_context(data(legacy) * mapping(:group => "Group", :value => "Response"))
    @test mapped == Dict(:x => :group, :y => :value)
end

@testset "SBubble fields, keys and rendering" begin
    counts = [30 10 20; 12 33 9; 22 17 25]
    rows, columns = [:a, :b, :c], [:x, :y, :z]
    test = :asr_bh
    result = compute_cell_stats(counts; test, rows, columns)
    @test AsteroG._bubble_sizes([0, 1, 4], (0, 4), (0, 20)) == [0, 10, 20]
    @test_throws ArgumentError AsteroG._bubble_sizes([-1, 2], CM.Makie.automatic, (0, 20))
    @test_throws ArgumentError AsteroG._bubble_sizes([1, 2], (1, 1), (0, 20))
    figure, axis, plot = sbubble(rows, columns, counts; result, marker_by=:row,
        marker_palette=[:circle, :rect, :utriangle])
    @test statistical_results(plot; format=:raw) === result
    @test plot.bubble_colors[] == vec(result.backend.adj_pvals_matrix)
    @test plot.bubble_labels[] == string.(vec(counts))
    @test plot.bubble_markers[] == repeat([:circle, :rect, :utriangle], 3)
    @test plot.bubble_sizes[].^2 ≈ 36^2 .* vec(counts) ./ maximum(counts)
    plot.color_by = :count
    plot.text_by = :stars
    @test plot.bubble_colors[] == vec(counts)
    @test statistical_results(plot; format=:raw) === result
    plot.color_by = :neglog10_p
    @test all(isfinite, plot.bubble_colors[])
    mktempdir() do directory
        path = joinpath(directory, "bubble.png")
        CM.save(path, figure)
        @test filesize(path) > 0
    end
    reverse_result = compute_cell_stats(counts[end:-1:1, end:-1:1]; test, rows=reverse(rows), columns=reverse(columns))
    figure, axis, reordered = sbubble(rows, columns, counts; result=reverse_result)
    @test reordered.bubble_colors[] ≈ vec(result.backend.adj_pvals_matrix)
    figure, axis, zero = sbubble([0 20; 30 10]; test)
    @test zero.bubble_sizes[][1] == 0
    @test zero.bubble_labels[][1] == "0"
    zero.color_by = :count
    zero.colormap = [:black, :black]
    @test zero.cell_text_colors[][1] == CM.Makie.to_color(:black)
    @test all(==(CM.Makie.to_color(:white)), zero.cell_text_colors[][2:end])
    CM.Makie.update!(zero; arg1=[4 7; 8 3; 5 6])
    @test length(zero.bubble_labels[]) == 6
    @test length(zero.cell_text_colors[]) == 6
    @test statistical_results(zero; format=:raw).observed == [4 7; 8 3; 5 6]
    figure, axis, cld = sbubble(rows, columns, counts; cld=true, color_by=:count, text_by=:cld)
    @test cld.bubble_labels[] == cell_labels(cld.cell_context[].stats, cld.cell_anchors[])
    @test nrow(statistical_results(cld; format=:table)) == 9
    @test_throws ArgumentError AsteroG._cell_field(cld.cell_context[], :adjusted_p)
    @test_throws ArgumentError AsteroG._bubble_labels(cld.cell_context[], :stars, false)
    @test_throws ArgumentError AsteroG._bubble_markers(plot.cell_context[], :row, [:circle], :circle)
    @test_throws ArgumentError AsteroG._cell_field(plot.cell_context[], ones(2, 2))
end

@testset "AoG statistics precede bubble scales" begin
    table = cell_table([:a,:a,:b,:b], [:x,:y,:x,:y], [30,10,12,33])
    cells = DataFrame(cell_columns(table))
    cells.panel = fill(:first, 4)
    other = copy(cells)
    other.panel .= :second
    other.count .*= 2
    cells = vcat(cells, other)
    grid = draw(data(cells) * mapping(:row, :column, :count, col=:panel) *
        statbubble(test=:asr_bonferroni, color_by=:adjusted_p, marker_by=:column,
            marker_palette=Dict(:x => :circle, :y => :rect)))
    @test length(grid.grid) == 2
    for entry in grid.grid
        plot = only(filter(plot -> plot isa AsteroG.BubbleGlyphs, entry.axis.scene.plots))
        @test statistical_results(plot; format=:raw) isa CellResult
        @test nrow(statistical_results(plot; format=:table)) == 4
        @test Set(plot.marker[]) == Set([:circle, :rect])
    end
    @test_throws ArgumentError draw(data(cells) * mapping(:row, :column, :count, color=:row) * statbubble(test=:asr_bonferroni))
    observed_rows = vcat(fill(:a, 40), fill(:b, 45))
    observed_columns = vcat(fill(:x,30), fill(:y,10), fill(:x,12), fill(:y,33))
    @test draw(count_bubbles(observed_rows, observed_columns; test=:asr_bonferroni)) isa AlgebraOfGraphics.FigureGrid
end

@testset "Rank shift identity, ties and composition" begin
    table = DataFrame(id=repeat([:a,:b,:c], inner=4, outer=2), condition=repeat([:before,:after], inner=12),
        value=[1.,2,3,2,4,5,6,5,7,8,9,8,8,9,10,9,4,5,6,5,1,2,3,2])
    test = :tukey
    prepared = prepare_rankshift(table; id=:id, condition=:condition, value=:value, test)
    @test prepared.left.slots == [3,2,1]
    @test prepared.right.slots == [1,2,3]
    column_table = (; id=table.id, condition=table.condition, value=table.value)
    @test prepare_rankshift(column_table; id=:id, condition=:condition, value=:value, test).left.slots == prepared.left.slots
    @test AsteroG._rank_summary([2,2,1], true).ranks == [1.5,1.5,3]
    @test AsteroG._rank_summary([2,2,1], true).slots == [1,2,3]
    @test AsteroG._rank_summary([-0.0, 0.0], true).slots == [1,2]
    @test AsteroG._rank_summary([-0.0, 0.0], true).ranks == [1.5,1.5]
    reversed = prepare_rankshift(table; id=:id, condition=:condition, value=:value, test, id_order=[:c,:b,:a])
    @test reversed.left.slots == [1,2,3]
    incomplete = filter(row -> !(row.id == :a && row.condition == :after), table)
    @test_throws ArgumentError prepare_rankshift(incomplete; id=:id, condition=:condition, value=:value, test)
    intersection = prepare_rankshift(incomplete; id=:id, condition=:condition, value=:value, test, matching=:intersection)
    @test intersection.ids == [:b,:c]
    @test intersection.dropped.left == [:a]
    @test_throws ArgumentError prepare_rankshift(table; id=:id, condition=:condition, value=:value, test, summary=values -> NaN)
    for recipe in (SBoxPlot, SViolin, SBarPlot, SBarSwarm, SBeeSwarm, SErrorBar, SRainClouds)
        panel = srankshift(table; id=:id, condition=:condition, value=:value, test,
            left=(; recipe, options=(;)), right=(recipe=SBoxPlot, options=(;)))
        @test panel.prepared.left.result.groups == [:a,:b,:c]
        @test panel.plots.left.orientation[] == :horizontal
        @test panel.axes.left.yaxisposition[] == :right
        @test panel.axes.right.yaxisposition[] == :left
        @test !panel.axes.left.leftspinevisible[] && panel.axes.left.rightspinevisible[]
        @test panel.axes.right.leftspinevisible[] && !panel.axes.right.rightspinevisible[]
        @test panel.axes.left.yticks[][2] == string.(prepared.ids[prepared.left.order])
        @test panel.axes.right.yticks[][2] == string.(prepared.ids[prepared.right.order])
        @test all(gap -> gap.x == 8, panel.axes.left.layoutobservables.gridcontent[].parent.addedcolgaps)
        @test statistical_results(panel; format=:raw).left === panel.prepared.left.result
        @test nrow(statistical_results(panel; format=:table)) == 6
        @test panel.plots.links.change[] == [2,0,-2]
        mktempdir() do directory
            path = joinpath(directory, "rankshift.png")
            CM.save(path, panel.figure)
            @test filesize(path) > 0
        end
    end
    figure = CM.Figure()
    panel = srankshift!(figure[2,1], table; id=:id, condition=:condition, value=:value, test)
    @test panel.figure === figure
    custom = srankshift(table; id=:id, condition=:condition, value=:value, test,
        left_axis=(yaxisposition=:left, xgridvisible=true),
        right_axis=(rightspinevisible=true,), panel_gap=0)
    @test custom.axes.left.yaxisposition[] == :left
    @test custom.axes.left.leftspinevisible[] && !custom.axes.left.rightspinevisible[]
    @test custom.axes.left.xgridvisible[]
    @test custom.axes.right.rightspinevisible[]
    @test all(gap -> gap.x == 0, custom.axes.left.layoutobservables.gridcontent[].parent.addedcolgaps)
    for gap in (-1, Inf, NaN, :invalid)
        @test_throws ArgumentError srankshift(table; id=:id, condition=:condition, value=:value, test, panel_gap=gap)
    end
    @test_throws ArgumentError srankshift(table; id=:id, condition=:condition, value=:value, test,
        left=(recipe=SBoxPlot, options=(orientation=:vertical,)))
    @test_throws ArgumentError srankshift(table; id=:id, condition=:condition, value=:value, test, right_axis=(xscale=log10,))
end
