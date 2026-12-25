"""
    sridge(groups, values; bandwidth=nothing, normalization=:peak, overlap=0.8, kwargs...)

Draw grouped Gaussian density ridges with inference on the original observations.

# Arguments
- `groups`: One category per observation; numeric keys preserve their coordinates.
- `values`: Finite numerical responses aligned with groups.

# Statistical Keywords
- `test=:auto`: Welch t for two independent groups, Welch ANOVA for more groups.
  Explicit registered tests and `:none` use the same pipeline as compute_stats.
- `posthoc=nothing`: Optional compatible follow-up, e.g. `:tamhane` after Welch
  ANOVA, `:tukey` after ANOVA, or `:dunn_bonferroni` after Kruskal-Wallis.
- `comparisons`, `order`, `reference`: Explicit pairs or `:pairwise`, `:adjacent`,
  `:reference`; reference comparisons use other-minus-reference order.
- `adjust=:auto`: Holm for multiple elementary comparisons; built-in post-hoc
  adjustments are retained. `:none`, `:bonferroni`, and `:bh` are also supported.
- `siglevel=0.05`, `conflevel=0.95`, `alternative=:two_sided`, `null=0`:
  Decision threshold, individual interval level, supported direction and null.
- `paired=false`, `id=nothing`: Explicit ID-based pairing when supported.
- `result=nothing`, `test_options=(;)`: Reuse a result or pass adapter options.
- `dropmissing=true`: Remove missing required inputs and aligned appearance data.
- `compare=:groups`, `within=automatic`, `dodge=automatic`: Conditional families
  follow the shared sample protocol. Each family is corrected independently.

# Drawing Keywords
- `orientation=:horizontal`: Responses on x, groups on y; `:vertical` swaps axes.
- `bandwidth=nothing`: Common Silverman-style pooled bandwidth; a positive number
  sets the same Gaussian bandwidth for every ridge. No per-group silent defaults.
- `npoints=256`: Common density grid size, at least 32. Grid extends three
  bandwidths beyond the observed range. Tail truncation affects drawing only.
- `normalization=:peak`: Each ridge has the same maximum height; `:density` uses
  one common density-to-height scale, preserving relative density heights.
- `overlap=0.8`: Height relative to minimum group-center spacing; positive.
- `quantiles=(0.5,)`: Within-ridge quantile segments; `()` disables them.
- `color=(:steelblue,0.5)`: Fill, scalar or one consistent color per observation
  group. `strokecolor=:white`, `strokewidth=1`, `quantile_color=:gray25` style edges.
- `marks=:auto`: Overall report or requested comparison brackets; `:cld` requires
  a complete compatible post-hoc family. `:none` hides statistical marks.
- `report=:compact`, `show_ns=true`, `label_format=:stars`: Overall report and
  comparison labels; numeric brackets use `label_format=:pvalue`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample counts.
- `mark_color=:black`, `mark_size=16`, `mark_gap=0.08`, `mark_linewidth=1.5`:
  Statistical annotation styling. `bracket=(;)` accepts native bracket options.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`, `n_dodge=automatic`: Group/dodge layout.
- `mark_autolimits=true`, `mark_padding=8`, `visible=true`: Limits and visibility.

# Returns
A FigureAxisPlot. `sridge!` adds to an existing Axis. The density grid, bandwidth,
and normalization never change the observations or tests. Native bodies use
Makie.poly and Makie.linesegments; only the listed appearance controls are exposed.

# Example
```julia
sridge(repeat([1,2,3], inner=4), [1.,2,3,4, 2,3,4,6, 4,5,7,8];
    posthoc=:tamhane, marks=:cld, quantiles=(0.25,0.5,0.75))
```
"""
Makie.@recipe SRidge (groups, values) begin
    statistical_attributes()...
    orientation = :horizontal
    bandwidth = nothing
    npoints = 256
    normalization = :peak
    overlap = 0.8
    quantiles = (0.5,)
    color = (:steelblue, 0.5)
    strokecolor = :white
    strokewidth = 1.0
    quantile_color = :gray25
end

function _ridge_geometry(context, centers, values, bandwidth, npoints, normalization, overlap, quantiles, orientation, color)
    npoints isa Integer && npoints >= 32 || throw(ArgumentError("npoints must be an integer of at least 32."))
    normalization in (:peak, :density) || throw(ArgumentError("normalization must be :peak or :density."))
    overlap isa Real && isfinite(overlap) && overlap > 0 || throw(ArgumentError("overlap must be positive."))
    all(probability -> probability isa Real && isfinite(probability) && 0 < probability < 1, quantiles) || throw(ArgumentError("quantiles must be inside (0,1)."))
    selected_bandwidth = bandwidth === nothing ? 1.06 * std(values) * length(values)^(-0.2) : bandwidth
    selected_bandwidth isa Real && isfinite(selected_bandwidth) && selected_bandwidth > 0 || throw(ArgumentError("A positive finite bandwidth is required; supply one for constant samples."))
    grid = range(minimum(values)-3selected_bandwidth, maximum(values)+3selected_bandwidth; length=npoints)
    indices = [findall(isequal(key), context.observation_keys) for key in context.labels]
    density(sample, value) = mean(Distributions.pdf.(Ref(Distributions.Normal(0, selected_bandwidth)), value .- sample))
    heights = [[density(values[rows], value) for value in grid] for rows in indices]
    locations = [centers[first(rows)] for rows in indices]
    spacing = length(locations) > 1 ? minimum(diff(sort(unique(locations)))) : 1.0
    common_max = maximum(maximum, heights)
    point(category, response) = orientation == :horizontal ? Point2f(response, category) : Point2f(category, response)
    polygons, colors, segments = Vector{Point2f}[], Makie.RGBAf[], Point2f[]
    for (rows, center, height) in zip(indices, locations, heights)
        factor = overlap * spacing / (normalization == :peak ? maximum(height) : common_max)
        vertices = Point2f[point(center, first(grid))]
        append!(vertices, [point(center+factor*level, value) for (value, level) in zip(grid, height)])
        push!(vertices, point(center, last(grid)))
        push!(polygons, vertices)
        fill = color isa AbstractVector ? color[first(rows)] : color
        color isa AbstractVector && !all(isequal(fill), color[rows]) && throw(ArgumentError("Ridge fill colors must be constant within each group."))
        push!(colors, Makie.to_color(fill))
        for probability in quantiles
            value = Statistics.quantile(values[rows], probability)
            append!(segments, [point(center, value), point(center+factor*density(values[rows], value), value)])
        end
    end
    anchors = GroupAnchors(context.labels, locations, fill(last(grid), length(locations)); value_limits=(first(grid),last(grid)))
    return polygons, colors, segments, anchors
end

function Makie.plot!(plot::SRidge)
    prepare_statistics!(plot)
    Makie.map!(_ridge_geometry, plot, [:stat_context, :sample_positions, :sample_values, :bandwidth, :npoints, :normalization, :overlap, :quantiles, :orientation, :clean_color], [:ridge_polygons, :ridge_colors, :ridge_quantiles, :ridge_anchors])
    Makie.poly!(plot, plot.ridge_polygons; color=plot.ridge_colors, strokecolor=plot.strokecolor, strokewidth=plot.strokewidth, visible=plot.visible)
    Makie.linesegments!(plot, plot.ridge_quantiles; color=plot.quantile_color, linewidth=1.2, visible=plot.visible)
    return draw_statmarks!(plot; anchors=:ridge_anchors, overall_in_panel=true)
end

Makie.convert_arguments(::Type{<:SRidge}, groups::AbstractVector, values::AbstractVector) = (groups, values)
@doc (@doc sridge) sridge!(axis::Makie.Axis, groups::AbstractVector, values::AbstractVector; kwargs...)
