"""
    sscatter(x, y; test=:pearson, result=nothing, kwargs...)

Draw numerical measurements with a correlation report, not an implicit regression.

# Arguments
- `x`, `y`: Aligned numeric vectors. A common complete-case mask is used for both.

# Keyword Arguments
- `test=:pearson`: `:spearman` uses average ranks and asymptotic t inference;
  custom registered correlation adapters are accepted. `:auto` means Pearson.
- `result=nothing`: A CorrelationResult for identical retained measurements;
  overrides explicit inference settings with a warning.
- `siglevel=0.05`, `conflevel=0.95`, `test_options=(;)`: Decision threshold,
  individual confidence level, and adapter options. Built-ins test zero correlation.
- `dropmissing=true`: Remove incomplete pairs and aligned missing point colors or
  sizes. Nonfinite measurements are rejected. At least four pairs are required
  for the built-in methods. `show_n` counts retained pairs, not x/y separately.
- `report=:compact`: `:detailed` includes the correlation estimate and available
  interval; `:none` hides inference. `show_n=true` independently controls counts.
- `show_ns=true`: Hide non-rejected hypotheses when false; does not alter results.
- `mark_position=(0.02,0.98)`, `mark_size=15`, `mark_color=:black`: Report position
  in relative axis coordinates, size and color.
- `color=(:steelblue,0.65)`, `markersize=7`, `marker=:circle`: Makie.scatter styling.
- `visible=true`: Toggle observations and report.

# Returns
A FigureAxisPlot; `sscatter!` adds to an existing Axis. AoG facets define independent
analyses; color is appearance, not an implicit correlation grouping. Use explicit
facets to fit separate correlations. No smoothing curve or causal claim is added.

# Example
```julia
sscatter([1.,2,3,4,5], [2.,1,4,3,6]; test=:spearman, report=:detailed)
```
"""
Makie.@recipe SScatter (x, y) begin
    test = nothing
    result = nothing
    siglevel = nothing
    conflevel = nothing
    test_options = nothing
    dropmissing = true
    report = :compact
    show_n = true
    show_ns = true
    mark_position = (0.02, 0.98)
    mark_size = 15
    mark_color = :black
    color = (:steelblue, 0.65)
    markersize = 7
    marker = :circle
    visible = true
end

function Makie.plot!(plot::SScatter)
    Makie.map!(plot, [:x, :y, :color, :markersize, :dropmissing], :scatter_keep) do horizontal, vertical, color, size, drop
        _observation_mask(horizontal, vertical, nothing, drop, (color, size))
    end
    for (source, target) in ((:x, :scatter_x), (:y, :scatter_y), (:color, :scatter_color), (:markersize, :scatter_size))
        Makie.map!(_filtered_attribute, plot, [source, :scatter_keep], target)
    end
    previous = Ref{Any}(nothing)
    cached = Ref{Any}(nothing)
    Makie.map!(plot, [:scatter_x, :scatter_y, :test, :result, :siglevel, :conflevel, :test_options, :scatter_keep], :stat_context) do horizontal, vertical, test, result, siglevel, conflevel, options, keep
        inputs = (horizontal, vertical, test, result, siglevel, conflevel, options, keep)
        isequal(previous[], inputs) && return cached[]
        stats = compute_correlation(horizontal, vertical; test, result, siglevel, conflevel, test_options=options, dropmissing=false)
        if result === nothing
            sample = _remap_result_rows(stats.analysis, findall(keep); report=(; original_count=length(keep), retained_rows=findall(keep), dropped_rows=findall(!, keep)))
            stats = CorrelationResult(stats.x, stats.y, findall(keep), sample)
        end
        previous[] = (copy(horizontal), copy(vertical), test, result, siglevel, conflevel, deepcopy(options), copy(keep))
        cached[] = (; stats)
        return cached[]
    end
    Makie.scatter!(plot, plot.scatter_x, plot.scatter_y; color=plot.scatter_color, markersize=plot.scatter_size, marker=plot.marker, visible=plot.visible)
    Makie.map!(plot, [:stat_context, :report, :show_n, :show_ns], :correlation_label) do context, report, show_n, show_ns
        _report_mode(report)
        mode = !show_ns && !only(context.stats.analysis.overall).rejected ? :none : report
        statistical_report(context.stats; report=mode, show_n)
    end
    _panel_text!(plot, plot.mark_position; text=plot.correlation_label, space=:relative,
        fontsize=plot.mark_size, color=plot.mark_color, align=(:left, :top), visible=plot.visible)
    return plot
end

Makie.convert_arguments(::Type{<:SScatter}, horizontal::AbstractVector, vertical::AbstractVector) = (horizontal, vertical)
Makie.types_for_plot_arguments(::Type{<:SScatter}, ::Makie.ConversionTrait) = Tuple{AbstractVector,AbstractVector}
statistical_spec(::Type{<:SScatter}) = StatisticalRecipeSpec(result_type=CorrelationResult, supports=())
AoGRecipeUtil.recipe_contract(::Type{<:SScatter}) = RecipeContract(
    inputs=(InputRole(:x), InputRole(:y)), aesthetics=Dict(1 => :x, 2 => :y, :color => :color, :markersize => :markersize),
    defaults=(;), partition=:panel, legend=Makie.Scatter, updates=(:style, :values, :length))
AlgebraOfGraphics.aesthetic_mapping(recipe::Type{<:SScatter}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) = recipe_aesthetics(recipe_contract(recipe))
AlgebraOfGraphics.mergeable(recipe::Type{<:SScatter}, primary) = recipe_mergeable(recipe)
AlgebraOfGraphics.legend_elements(::Type{<:SScatter}, attributes, scales::AlgebraOfGraphics.MixedArguments) = AlgebraOfGraphics.legend_elements(Makie.Scatter, attributes, scales)
@doc (@doc sscatter) sscatter!(axis::Makie.Axis, horizontal::AbstractVector, vertical::AbstractVector; kwargs...)
