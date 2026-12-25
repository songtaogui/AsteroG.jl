"""
    secdf(values; test=:auto, null=nothing, kwargs...)

Draw the exact right-continuous empirical cumulative distribution of a sample.

# Arguments
- `values::AbstractVector`: Numerical observations. Ties are counted together;
  the final cumulative probability is exactly one.

# Statistical Keywords
- `test=:auto`, `null=nothing`: Descriptive by default. Supplying a numeric null
  selects the shared one-sample path; an explicit registered one-sample test is
  also supported. ECDF geometry never selects a distributional null hypothesis.
- `result=nothing`: Reuse a one-sample AnalysisResult instead of fitting a test.
- `siglevel=0.05`, `conflevel=0.95`, `alternative=:two_sided`: Shared decision,
  individual interval and direction controls; `:less` and `:greater` require a
  supporting test. `test_options=(;)` passes backend-specific settings.
- `dropmissing=true`: Remove missing observations; nonfinite values are rejected.
- `marks=:auto`: Show inference when available; `:none` suppresses hypotheses.
- `report=:compact`: `:detailed` includes available effects/intervals; `:none`
  hides inference. `show_ns=true` controls non-rejected hypothesis display.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample count.
- `mark_color=:black`, `mark_size=16`: Report appearance.

# Drawing Keywords
- `color=:steelblue`, `linewidth=2.5`: Step-curve appearance, as in Makie.lines.
- `visible=true`: Toggle curve and annotations. No confidence band is implied.
  Use AoG color/facet mappings for separate samples; each resulting subgroup
  receives its own one-sample analysis, not an implicit cross-group test.

# Returns
A FigureAxisPlot; `statistical_results(plot)` reads the stored analysis.
`secdf!(axis, values; ...)` adds the same recipe to an existing axis.

# Example
```julia
secdf([1., 1, 2, 4, 5]; test=:none)
```
"""
Makie.@recipe SECDF (values,) begin
    _onesample_attributes()...
    color = :steelblue
    linewidth = 2.5
end

"""
    sqq(values; distribution=Normal(), reference_sample=nothing, line=:quartiles, kwargs...)

Compare observed quantiles with a specified theoretical distribution or sample.
The reference distribution is not fitted silently from the plotted observations.

# Arguments
- `values::AbstractVector`: Finite numerical observations; at least two retained.

# Keyword Arguments
- `distribution=Normal()`: Fully specified univariate reference distribution.
- `reference_sample=nothing`: Optional numerical sample replacing the theoretical
  reference. Missing reference entries follow `dropmissing`; its size may differ.
  This changes the geometry only, not the one-sample hypothesis being tested.
- `line=:quartiles`: Line through reference/observed 25th and 75th percentiles.
  `:identity` draws y=x; `:none` omits the line. Degenerate quartiles cannot define
  a quartile line and produce an informative error.
- `test=:auto`, `null=nothing`: No test by default. An explicit registered
  one-sample test or numeric null uses the shared analysis path. A QQ plot does
  not automatically test normality or adjust a test for fitted distribution parameters.
- `result=nothing`: Reuse an existing one-sample result; it overrides test settings.
- `siglevel=0.05`, `conflevel=0.95`, `alternative=:two_sided`, `test_options=(;)`:
  Shared test controls; supported alternatives depend on the selected adapter.
- `dropmissing=true`: Remove missing values, reject nonfinite values.
- `marks=:auto`, `show_ns=true`, `report=:compact`: Inference display; use
  `marks=:none` to suppress it or `report=:detailed` for available effect/CI fields.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Count of plotted sample.
- `color=:steelblue`, `markersize=7`: Makie.scatter point styling.
- `line_color=:gray40`, `linewidth=1.5`: Reference-line styling.
- `mark_color=:black`, `mark_size=16`, `visible=true`: Annotation and visibility.

# Returns
A FigureAxisPlot. `sqq!(axis, values; ...)` adds to an existing axis.
Plotting positions are `(rank - 0.5)/n`; no confidence envelope is implied.

# Example
```julia
sqq([-1.8, -0.9, -0.2, 0.1, 0.7, 1.4]; line=:identity)
```
"""
Makie.@recipe SQQ (values,) begin
    _onesample_attributes()...
    distribution = Distributions.Normal()
    reference_sample = nothing
    line = :quartiles
    color = :steelblue
    markersize = 7
    line_color = :gray40
    linewidth = 1.5
end

function _ecdf_points(values)
    sorted = sort(values)
    points = Point2f[]
    previous = 0.0
    for value in unique(sorted)
        probability = searchsortedlast(sorted, value) / length(sorted)
        append!(points, [Point2f(value, previous), Point2f(value, probability)])
        previous = probability
    end
    return points
end

function Makie.plot!(plot::SECDF)
    prepare_statistics!(plot; kind=:onesample)
    Makie.map!(_ecdf_points, plot, [:sample_values], :ecdf_points)
    Makie.lines!(plot, plot.ecdf_points; color=plot.color, linewidth=plot.linewidth, visible=plot.visible)
    return draw_statmarks!(plot; kind=:onesample)
end

function _qq_geometry(values, distribution, reference, line, drop)
    length(values) >= 2 || throw(ArgumentError("QQ plots require at least two observations."))
    line in (:quartiles, :identity, :none) || throw(ArgumentError("line must be :quartiles, :identity, or :none."))
    probabilities = ((1:length(values)) .- 0.5) ./ length(values)
    reference_values = if reference === nothing
        distribution isa Distributions.UnivariateDistribution || throw(ArgumentError("distribution must be univariate."))
        nothing
    else
        prepared = _prepare_samples(fill(:reference, length(reference)), reference; dropmissing=drop)
        prepared.values
    end
    reference_quantile(probability) = reference_values === nothing ? Distributions.quantile(distribution, probability) : Statistics.quantile(reference_values, probability)
    horizontal = reference_quantile.(probabilities)
    all(isfinite, horizontal) || throw(ArgumentError("Reference quantiles must be finite."))
    points = Point2f.(horizontal, sort(values))
    endpoints = Float64[extrema(horizontal)...]
    reference_line = if line == :none
        Point2f[]
    elseif line == :identity
        Point2f.(endpoints, endpoints)
    else
        quartiles = reference_quantile.([0.25, 0.75])
        spread = quartiles[2] - quartiles[1]
        isfinite(spread) && spread > 0 || throw(ArgumentError("Reference quartiles are degenerate; use line=:identity or :none."))
        observed = Statistics.quantile(values, [0.25, 0.75])
        slope = (observed[2] - observed[1]) / spread
        Point2f.(endpoints, observed[1] .+ slope .* (endpoints .- quartiles[1]))
    end
    return points, reference_line
end

function Makie.plot!(plot::SQQ)
    prepare_statistics!(plot; kind=:onesample)
    Makie.map!(_qq_geometry, plot, [:sample_values, :distribution, :reference_sample, :line, :dropmissing], [:qq_points, :qq_line])
    Makie.scatter!(plot, plot.qq_points; color=plot.color, markersize=plot.markersize, visible=plot.visible)
    Makie.lines!(plot, plot.qq_line; color=plot.line_color, linewidth=plot.linewidth, visible=plot.visible)
    return draw_statmarks!(plot; kind=:onesample)
end

const QuantileRecipes = Union{SECDF,SQQ}
Makie.convert_arguments(::Type{<:QuantileRecipes}, values::AbstractVector) = (values,)
Makie.types_for_plot_arguments(::Type{<:QuantileRecipes}, ::Makie.ConversionTrait) = Tuple{AbstractVector}
statistical_spec(::Type{<:QuantileRecipes}) = StatisticalRecipeSpec(result_type=AnalysisResult, supports=(:overall,))
AoGRecipeUtil.recipe_contract(::Type{<:QuantileRecipes}) = RecipeContract(
    inputs=(InputRole(:values),), aesthetics=Dict(1 => :x, :color => :color),
    defaults=(;), partition=:preserve, legend=Makie.Lines, updates=(:style, :values, :length))
AlgebraOfGraphics.aesthetic_mapping(recipe::Type{<:QuantileRecipes}, ::AlgebraOfGraphics.Normal) = recipe_aesthetics(recipe_contract(recipe))
AlgebraOfGraphics.legend_elements(::Type{<:QuantileRecipes}, attributes, scales::AlgebraOfGraphics.MixedArguments) =
    AlgebraOfGraphics.legend_elements(Makie.Lines, attributes, scales)

@doc (@doc secdf) secdf!(axis::Makie.Axis, values::AbstractVector; kwargs...)
@doc (@doc sqq) sqq!(axis::Makie.Axis, values::AbstractVector; kwargs...)
