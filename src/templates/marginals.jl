function _draw_marginal!(axis, values, specification, orientation)
    settings = specification isa Symbol ? (; recipe=specification, options=(;)) : specification
    settings isa NamedTuple && haskey(settings, :recipe) || throw(ArgumentError("A marginal must be a Symbol or (recipe=..., options=(;))."))
    all(key -> key in (:recipe, :options), keys(settings)) || throw(ArgumentError("Unknown marginal specification field."))
    recipe, options = settings.recipe, get(settings, :options, (;))
    options isa NamedTuple || throw(ArgumentError("Marginal options must be a NamedTuple."))
    horizontal = orientation == :horizontal
    if recipe == :histogram
        return Makie.hist!(axis, values; merge((; color=(:steelblue,0.45), strokecolor=:white, strokewidth=0.6), options)..., direction=horizontal ? :y : :x)
    elseif recipe == :density
        return Makie.density!(axis, values; merge((; color=(:steelblue,0.45)), options)..., direction=horizontal ? :x : :y)
    elseif recipe == :ecdf
        points = _ecdf_points(values)
        return Makie.lines!(axis, horizontal ? points : reverse.(points); merge((; color=:steelblue), options)...)
    elseif recipe == :box
        return Makie.boxplot!(axis, ones(length(values)), values; merge((; color=(:steelblue,0.45)), options)..., orientation=orientation)
    elseif recipe == :rug
        points = [horizontal ? Point2f(value,0) : Point2f(0,value) for value in values]
        return Makie.scatter!(axis, points; merge((; color=:steelblue, marker=horizontal ? :vline : :hline), options)...)
    elseif recipe == :none
        return nothing
    elseif applicable(recipe, axis, values, orientation)
        return recipe(axis, values, orientation; options...)
    end
    throw(ArgumentError("Unknown marginal recipe. Use :histogram, :density, :ecdf, :box, :rug, :none or a callback (axis, values, orientation; kwargs...)."))
end

"""
    sscatterstats(x, y; test=:pearson, marginal_x=:histogram,
                  marginal_y=:histogram, kwargs...)

Compose a correlation scatter plot and interchangeable marginal distributions.

# Arguments
- `x`, `y`: Aligned numerical measurements. One joint complete-case mask feeds
  the center, both marginals and correlation inference.

# Keyword Arguments
- `test=:pearson`, `siglevel=0.05`, `conflevel=0.95`, `test_options=(;)`:
  Correlation controls; `:spearman` uses approximate rank-t inference.
- `result=nothing`: Reuse a CorrelationResult for identical retained observations.
- `dropmissing=true`: Drop incomplete x-y pairs, never independently per margin.
- `marginal_x=:histogram`, `marginal_y=:histogram`: Also `:density`, `:ecdf`,
  `:box`, `:rug`, `:none`, or `(recipe=..., options=(;))`. A custom recipe callback
  receives `(axis, values, orientation; options...)` and must not change the sample.
- `scatter=(;)`: SScatter presentation keywords, e.g. `(report=:detailed,)`.
  Statistical options belong to the template, not this nested tuple.
- `axis=(;)`: Central Makie.Axis settings; linked marginal axes hide decorations.
- `figure=(; size=(800,700))`: Makie.Figure settings.
- `marginal_fraction=0.2`: Fraction of layout width/height used by margins, in `(0,0.5)`.

# Returns
A named tuple with `figure`, named `axes`, named `plots`, and the correlation
`result`. This is a single-panel template, not an AoG single-axis visual. Use
`SScatter` for faceted AoG analyses. Margins are descriptive, do not run additional
tests and are not independently filtered. No regression fit is implied.

# Example
```julia
panel = sscatterstats([1.,2,3,4,5], [2.,1,4,3,6];
    marginal_x=(recipe=:histogram, options=(bins=4,)), marginal_y=:density)
```
"""
function sscatterstats(x, y; test=nothing, siglevel=nothing, conflevel=nothing, test_options=nothing,
        result=nothing, dropmissing=true, marginal_x=:histogram, marginal_y=:histogram,
        scatter=(;), axis=(;), figure=(; size=(800,700)), marginal_fraction=0.2)
    0 < marginal_fraction < 0.5 || throw(ArgumentError("marginal_fraction must be between zero and one half."))
    forbidden = (:test, :siglevel, :conflevel, :test_options, :result, :dropmissing)
    any(key -> haskey(scatter, key), forbidden) && throw(ArgumentError("Supply inference options on the template, not in scatter."))
    stats = compute_correlation(x, y; test, siglevel, conflevel, test_options, result, dropmissing)
    for key in (:color, :markersize)
        haskey(scatter, key) && scatter[key] isa AbstractVector && throw(ArgumentError("Template scatter appearance must be scalar; use SScatter for mapped appearance."))
    end
    container = Makie.Figure(; figure...)
    center = Makie.Axis(container[2,1]; axis...)
    top = Makie.Axis(container[1,1])
    right = Makie.Axis(container[2,2])
    center_plot = sscatter!(center, stats.x, stats.y; result=stats, scatter...)
    top_plot = _draw_marginal!(top, stats.x, marginal_x, :horizontal)
    right_plot = _draw_marginal!(right, stats.y, marginal_y, :vertical)
    Makie.linkxaxes!(center, top)
    Makie.linkyaxes!(center, right)
    Makie.hidedecorations!(top)
    Makie.hidedecorations!(right)
    Makie.hidespines!(top)
    Makie.hidespines!(right)
    Makie.rowsize!(container.layout, 1, Makie.Relative(marginal_fraction))
    Makie.colsize!(container.layout, 2, Makie.Relative(marginal_fraction))
    return (; figure=container, axes=(; center, top, right), plots=(; center=center_plot, top=top_plot, right=right_plot), result=stats)
end
