function _prediction_grid(result, predictor, observations; at=(;), npoints=100)
    at isa Makie.Attributes && (at = (; (key => Makie.to_value(at[key]) for key in keys(at))...))
    predictor isa Symbol || throw(ArgumentError("Specify the predictor column with predictor=:column."))
    npoints isa Integer && npoints >= 2 || throw(ArgumentError("npoints must be an integer of at least two."))
    at isa NamedTuple || throw(ArgumentError("at must be a named tuple of fixed covariate values."))
    haskey(at, predictor) && throw(ArgumentError("The plotted predictor cannot also be fixed through at."))
    observed = collect(skipmissing(observations))
    !isempty(observed) && all(value -> value isa Real && isfinite(value), observed) || throw(ArgumentError("Regression plots need a finite numeric predictor."))
    minimum(observed) < maximum(observed) || throw(ArgumentError("The plotted predictor must vary."))
    grid = DataFrame(predictor => collect(range(extrema(observed)...; length=npoints)))
    required = unique(StatsModels.termvars(result.metadata.design))
    predictor in required || throw(ArgumentError("The plotted predictor is not a fixed-effect model predictor."))
    for name in required
        name == predictor && continue
        value = if haskey(at, name)
            at[name]
        else
            levels = unique(result.data[!, name])
            length(levels) == 1 || throw(ArgumentError("Specify at=($name=...,) or prediction_data for covariate $name; AsteroG does not silently average covariates."))
            only(levels)
        end
        value isa AbstractArray && throw(ArgumentError("at values must be scalar; supply prediction_data for a custom grid."))
        grid[!, name] = fill(value, npoints)
    end
    offset = result.metadata.offset_source
    if offset isa Symbol && !(offset in propertynames(grid))
        haskey(at, offset) || throw(ArgumentError("Set the prediction offset column $offset through at or prediction_data."))
        grid[!, offset] = fill(at[offset], npoints)
    end
    return grid
end

function _regression_annotation(result, fields, coefficient; effect_scale=:model, report=:compact, show_n=true)
    _report_mode(report)
    report == :none && return show_n ? "n_obs = $(length(result.rows))" : ""
    fields isa Tuple && all(in((:formula, :equation, :n, :effect, :statistic, :pvalue)), fields) || throw(ArgumentError("Invalid regression label_format."))
    labels = String[]
    :formula in fields && push!(labels, string(result.formula))
    if :equation in fields
        terms = [name == "(Intercept)" ? string(round(estimate; sigdigits=4)) :
            "$(round(estimate; sigdigits=4))·($name)" for (name, estimate) in
            zip(result.coefficients.term, result.coefficients.estimate)]
        response = result.model == :glm ? "linear predictor η" : result.model == :lmm ? "population mean" : "fitted mean"
        push!(labels, "$response = $(join(terms, " + "))")
    end
    show_n && push!(labels, "n_obs = $(length(result.rows))")
    selected_fields = intersect(fields, (:effect, :statistic, :pvalue))
    if !isempty(selected_fields)
        coefficient === nothing && throw(ArgumentError("Select annotation_coefficient explicitly before displaying a coefficient effect or p-value."))
        index = findfirst(isequal(string(coefficient)), result.coefficients.term)
        index === nothing && throw(ArgumentError("Unknown annotation_coefficient; inspect the model coefficient table."))
        row = regression_effects(result; scale=effect_scale)[index, :]
        push!(labels, row.term)
        :effect in fields && push!(labels, "$(replace(string(row.effect_name), "_" => " ")) = $(_report_number(row.effect)), $(_report_number(100row.conflevel))% CI [$(_report_number(row.effect_lower)), $(_report_number(row.effect_upper))] ($(row.effect_scale))")
        :statistic in fields && push!(labels, "$(row.statistic_name)=$(round(row.statistic; sigdigits=4))")
        :pvalue in fields && push!(labels, _pvalue_annotation(row.pvalue))
    end
    report == :detailed && push!(labels, "Individual $(_report_number(100result.metadata.conflevel))% intervals; unadjusted coefficient inference")
    return join(labels, "\n")
end

"""
    sregression(x, y; result, predictor, prediction_data=nothing, at=(;), kwargs...)

Draw observations, a fitted mean curve, and a pointwise confidence band from a
precomputed regression. In AoG, use `data * mapping * regmark * visual(SRegression)`
to fit lazily and supply the original predictor identity automatically.

# Arguments
- `x`, `y`: Aligned numerical observation vectors. Missing observations are
  removed from the displayed points; fitting uses the RegressionResult's data.

# Keyword Arguments
- `result::RegressionResult`: Required fitted model; plotting never refits it.
- `predictor::Symbol`: Predictor column represented by x, supplied by regmark in AoG.
- `prediction_data=nothing`: Explicit predictor grid table. Otherwise generate a
  grid over observed x and fix remaining predictors using `at` or a unique fitted
  value. Unspecified varying covariates cause an error, not implicit averaging.
- `at=(;)`: Scalar covariate values for the generated grid. In AoG, categorical
  color and panel variables set their corresponding values automatically.
- `npoints=100`: Number of generated grid points, at least two.
- `prediction_scale=:response`: `:response` or `:link`; raw observations are hidden
  on link-scale plots. LMM curves are fixed-effect population predictions.
- `prediction_interval=:mean_confidence`: Pointwise mean confidence band.
  `:prediction` is available only for unweighted LM and describes a new observation.
- `effect_scale=:model`: Coefficient annotations use the model scale. `:ratio`
  transforms supported log/logit GLM effects and endpoints; it never changes the
  fitted curve's `prediction_scale` or the original coefficient p-value.
- `report=:compact`, `show_n=true`: Report density and retained model-row count,
  independently of the legacy `:n` label field. `:detailed` adds interval semantics;
  `:none` suppresses model details while retaining requested counts.
- `show_data=true`, `show_band=true`: Show observations and pointwise mean-CI bands.
  Bands are not prediction intervals and do not contain random-effect uncertainty.
- `color=:steelblue`, `linewidth=2.5`, `linestyle=:solid`: Curve appearance.
- `band_alpha=0.18`: Band opacity. `point_color=:gray`, `point_alpha=0.45`,
  `markersize=7`, `marker=:circle` control observation appearance independently.
- `label_format=(:formula, :n)`: Annotation fields; `:equation` shows numerical
  coefficients on the model scale. Also `:effect`, `:statistic`,
  `:pvalue` when `annotation_coefficient` explicitly selects a coefficient name.
- `annotation_coefficient=nothing`: Exact name from the coefficient table; choose
  the interaction coefficient to annotate a two-group slope difference.
- `mark_size=16`, `mark_color=:black`, `show_annotation=true`: Annotation styling.
  AoG draws one model annotation per panel rather than one overlapping label per curve.
- `visible=true`: Toggle the complete plot. Configure axes and figures with
  `axis=(; ...)` and `figure=(; ...)` when using the non-mutating function.

Native curve and point styling correspond to Makie.lines, Makie.band, and
Makie.scatter; only the explicit controls listed here are forwarded. Fitting
controls belong to regmark or compute_regression, not the direct plotting recipe.

# Returns
A Makie figure/axis/plot container. `statistical_results(plot)` retrieves the
stored regression without refitting; styling changes do not execute a model fit.

# Example
```julia
using GLM, StatsModels
model = compute_regression(table, @formula(y ~ x))
sregression(table.x, table.y; result=model, predictor=:x)
```
"""
Makie.@recipe SRegression (x, y) begin
    result = nothing
    predictor = nothing
    prediction_data = nothing
    at = (;)
    npoints = 100
    prediction_scale = :response
    prediction_interval = :mean_confidence
    show_data = true
    show_band = true
    color = :steelblue
    linewidth = 2.5
    linestyle = :solid
    band_alpha = 0.18
    point_color = :gray
    point_alpha = 0.45
    markersize = 7
    marker = :circle
    label_format = (:formula, :n)
    annotation_coefficient = nothing
    mark_size = 16
    mark_color = :black
    show_annotation = true
    show_n = true
    report = :compact
    effect_scale = :model
    visible = true
end

Makie.convert_arguments(::Type{<:SRegression}, x::AbstractVector, y::AbstractVector) = (x, y)
Makie.types_for_plot_arguments(::Type{<:SRegression}, ::Makie.ConversionTrait) = Tuple{AbstractVector,AbstractVector}
statistical_spec(::Type{<:SRegression}) = StatisticalRecipeSpec(result_type=RegressionResult, supports=())

function Makie.plot!(plot::SRegression)
    Makie.map!(plot, [:x, :y, :result, :predictor, :prediction_data, :at, :npoints, :prediction_scale, :prediction_interval],
        [:stat_context, :observed_x, :observed_y, :fitted_x, :fitted_y, :fitted_lower, :fitted_upper]) do x, y, result, predictor, data, at, npoints, scale, interval
        result isa RegressionResult || throw(ArgumentError("SRegression requires a RegressionResult; use regmark or compute_regression."))
        length(x) == length(y) || throw(ArgumentError("Observed x and y must have equal lengths."))
        keep = .!ismissing.(x) .& .!ismissing.(y)
        observed_x, observed_y = _nonmissing_rows(x, keep), _nonmissing_rows(y, keep)
        all(value -> value isa Real && isfinite(value), observed_x) && all(value -> value isa Real && isfinite(value), observed_y) ||
            throw(ArgumentError("Regression observations must be finite numeric values."))
        grid = data === nothing ? _prediction_grid(result, predictor, observed_x; at, npoints) : DataFrame(data)
        predictor isa Symbol && predictor in propertynames(grid) || throw(ArgumentError("prediction_data must contain the predictor column."))
        sort!(grid, predictor)
        predicted = predict_regression(result, grid; scale, interval)
        ((; stats=result), Float64.(observed_x), Float64.(observed_y), Float64.(grid[!, predictor]),
            predicted.prediction, predicted.lower, predicted.upper)
    end
    Makie.map!((visible, show, scale) -> visible && show && scale == :response,
        plot, [:visible, :show_data, :prediction_scale], :points_visible)
    Makie.map!((visible, show) -> visible && show, plot, [:visible, :show_band], :band_visible)
    Makie.band!(plot, plot.fitted_x, plot.fitted_lower, plot.fitted_upper;
        color=plot.color, alpha=plot.band_alpha, visible=plot.band_visible)
    Makie.scatter!(plot, plot.observed_x, plot.observed_y; color=plot.point_color,
        alpha=plot.point_alpha, markersize=plot.markersize, marker=plot.marker, visible=plot.points_visible)
    Makie.lines!(plot, plot.fitted_x, plot.fitted_y; color=plot.color, linewidth=plot.linewidth,
        linestyle=plot.linestyle, visible=plot.visible)
    Makie.map!(plot, [:result, :label_format, :annotation_coefficient, :show_annotation, :effect_scale, :report, :show_n], :regression_label) do result, fields, coefficient, show, effect_scale, report, show_n
        show ? _regression_annotation(result, fields, coefficient; effect_scale, report, show_n) : ""
    end
    _panel_text!(plot, Point2f(0.02, 0.98); text=plot.regression_label, space=:relative,
        align=(:left, :top), fontsize=plot.mark_size, color=plot.mark_color, visible=plot.visible)
    return plot
end

"""
    sregression!(axis, x, y; result, predictor, prediction_data=nothing, at=(;), kwargs...)

Add a fitted regression and its observations to an existing Makie axis.

# Arguments
- `axis`: Target Makie Axis.
- `x`, `y`: Aligned numeric observations; missing displayed pairs are removed.

# Keyword Arguments
- `result`: Required RegressionResult; never refitted by this recipe.
- `predictor`: Name of the fixed-effect predictor plotted on x.
- `prediction_data=nothing`: Explicit prediction grid, or generate one with
  `npoints=100` over x. Fix other varying predictors through scalar `at=(;)`
  values; they are not averaged automatically.
- `prediction_scale=:response`: `:link` hides raw response points. LMM uses
  population fixed-effect means. Bands default to pointwise mean confidence
  intervals, not random-effect uncertainty.
- `prediction_interval=:mean_confidence`: Use `:prediction` for a new independent
  observation from an unweighted LM. Other model/weight combinations reject that
  interval rather than silently replacing it with a mean confidence interval.
- `effect_scale=:model`: Annotation coefficients stay on their model scale.
  `:ratio` transforms supported log/logit GLM effects and interval endpoints;
  it does not change prediction scale. Intercepts are baseline odds/means,
  interactions are ratios of ratios, and ordinary slopes are conditional ratios.
- `report=:compact`, `show_n=true`: Shared report density and retained model-row
  count. `:detailed` adds interval semantics; `:none` hides details but preserves
  requested counts. The count is not an LMM subject count or binomial trial total.
- `show_data=true`, `show_band=true`, `visible=true`: Visibility controls.
- `color=:steelblue`, `linewidth=2.5`, `linestyle=:solid`, `band_alpha=0.18`:
  Curve and band styling corresponding to Makie.lines and Makie.band.
- `point_color=:gray`, `point_alpha=0.45`, `markersize=7`, `marker=:circle`:
  Observation styling corresponding to Makie.scatter.
- `label_format=(:formula, :n)`: Also allow `:equation` for numerical model-scale
  coefficients, or `:effect`, `:statistic`, `:pvalue`
  after selecting an exact `annotation_coefficient` name. Defaults never select
  an arbitrary slope or coefficient p-value for the user.
- `mark_size=16`, `mark_color=:black`, `show_annotation=true`: Annotation controls.

# Returns
The added SRegression plot. Read inference with `statistical_results(plot)`.

# Example
```julia
sregression!(axis, table.x, table.y; result=model, predictor=:x, color=:teal)
```
"""
sregression!(axis::Makie.Axis, x::AbstractVector, y::AbstractVector; kwargs...)

function _selected_coefficients(result, terms, show_intercept)
    result isa RegressionResult || throw(ArgumentError("SCoefficient requires a RegressionResult."))
    selected = terms === nothing ? result.coefficients.term : string.(collect(terms))
    show_intercept || (selected = filter(!=("(Intercept)"), selected))
    isempty(selected) && throw(ArgumentError("No coefficients were selected."))
    length(unique(selected)) == length(selected) || throw(ArgumentError("Coefficient names must be unique."))
    indices = [findfirst(isequal(name), result.coefficients.term) for name in selected]
    any(isnothing, indices) && throw(ArgumentError("Unknown coefficient; inspect result.coefficients.term."))
    return result.coefficients[Int.(indices), :]
end

"""
    scoefficient(result; terms=nothing, show_intercept=true, kwargs...)

Draw fixed-effect estimates and individual confidence intervals as a coefficient
plot. GLM coefficients are on the link scale; LMM coefficients are fixed effects.

# Arguments
- `result::RegressionResult`: Model fitted by compute_regression or regmark.

# Keyword Arguments
- `terms=nothing`: Ordered coefficient-name vector; defaults to all coefficients.
- `show_intercept=true`: Include the intercept if selected.
- `effect_scale=:model`: Original coefficients; `:ratio` transforms log/logit GLM
  effects and interval endpoints. Logit-binomial slopes are odds ratios and
  log-link slopes are mean ratios. Intercepts are baseline odds/means; interactions
  are ratios of ratios. Conditional interpretations depend on formula coding.
- `color=:steelblue`, `markersize=10`, `linewidth=2`, `whiskerwidth=10`:
  Point and interval styling, following Makie.scatter and Makie.rangebars.
- `reference=automatic`, `reference_color=:gray`: Dashed null reference, zero on
  the model scale and one for ratio effects. An explicit number overrides it.
- `visible=true`: Toggle all plot elements.
- `axis=(;)`, `figure=(;)`: Container settings for the non-mutating constructor.
  Its default y ticks display coefficient names in the requested order.

Intervals retain the fitted model's conflevel and are individual, not simultaneous.
Selection is display-only: it does not refit the model or adjust p-values.

# Returns
A Makie figure/axis/plot container. statistical_results returns the full model,
including coefficients hidden by display selection.

# Example
```julia
scoefficient(result; show_intercept=false, color=:teal)
```
"""
Makie.@recipe SCoefficient (regression,) begin
    terms = nothing
    show_intercept = true
    color = :steelblue
    markersize = 10
    linewidth = 2
    whiskerwidth = 10
    reference = Makie.automatic
    effect_scale = :model
    reference_color = :gray
    visible = true
end

Makie.convert_arguments(::Type{<:SCoefficient}, result::RegressionResult) = (result,)
statistical_spec(::Type{<:SCoefficient}) = StatisticalRecipeSpec(result_type=RegressionResult, supports=())

function Makie.plot!(plot::SCoefficient)
    Makie.map!(plot, [:regression, :terms, :show_intercept, :effect_scale],
        [:stat_context, :coefficient_positions, :coefficient_estimates, :coefficient_lower, :coefficient_upper]) do result, terms, show, scale
        table = _selected_coefficients(result, terms, show)
        effects = regression_effects(result; scale)
        selected = [findfirst(isequal(term), effects.term) for term in table.term]
        ((; stats=result), Float64.(1:nrow(table)), effects.effect[selected], effects.effect_lower[selected], effects.effect_upper[selected])
    end
    Makie.map!((reference, scale) -> reference === Makie.automatic ? (scale == :ratio ? 1.0 : 0.0) : reference,
        plot, [:reference, :effect_scale], :effect_reference)
    Makie.vlines!(plot, plot.effect_reference; color=plot.reference_color, linestyle=:dash, visible=plot.visible)
    Makie.rangebars!(plot, plot.coefficient_positions, plot.coefficient_lower, plot.coefficient_upper;
        direction=:x, color=plot.color, linewidth=plot.linewidth, whiskerwidth=plot.whiskerwidth, visible=plot.visible)
    Makie.scatter!(plot, plot.coefficient_estimates, plot.coefficient_positions;
        color=plot.color, markersize=plot.markersize, visible=plot.visible)
    return plot
end

function scoefficient(result::RegressionResult; terms=nothing, show_intercept=true, effect_scale=:model, axis=(;), figure=(;), kwargs...)
    table = _selected_coefficients(result, terms, show_intercept)
    container = Makie.Figure(; figure...)
    defaults = (; yticks=(1:nrow(table), table.term), yreversed=true,
        xlabel=effect_scale == :ratio ? replace(string(_ratio_name(result)), "_" => " ") : result.metadata.scale == :link ? "Coefficient (link scale)" : "Coefficient")
    target = Makie.Axis(container[1, 1]; merge(defaults, axis)...)
    plot = scoefficient!(target, result; terms, show_intercept, effect_scale, kwargs...)
    return Makie.FigureAxisPlot(container, target, plot)
end

"""
    scoefficient!(axis, result; terms=nothing, show_intercept=true, kwargs...)

Add fixed-effect coefficient estimates and individual confidence intervals to an
existing axis without refitting the model.

# Arguments
- `axis`: Target Makie Axis; set its y ticks to the selected coefficient names.
- `result::RegressionResult`: The fitted LM, GLM, or LMM result.

# Keyword Arguments
- `terms=nothing`: Ordered vector of exact coefficient names; defaults to all.
- `show_intercept=true`: Include the intercept if selected.
- `effect_scale=:model`: Keep model-scale coefficients or select `:ratio` for
  supported log/logit GLM effects. Intervals are transformed on the same scale;
  original coefficient p-values are retained. Intercepts represent baseline
  odds/means and interaction terms represent ratios of ratios.
- `color=:steelblue`, `markersize=10`: Point appearance, following Makie.scatter.
- `linewidth=2`, `whiskerwidth=10`: Interval appearance, following Makie.rangebars.
- `reference=automatic`, `reference_color=:gray`: Null reference at zero on the
  model scale or one for ratio effects; an explicit value overrides it.
- `visible=true`: Toggle points, intervals, and the reference line together.

GLM estimates use the requested effect scale and LMM estimates concern fixed effects.
Intervals retain the model's individual conflevel; displayed subsets do not
change inference, refit coefficients, or apply multiplicity adjustments.

# Returns
The added SCoefficient plot; statistical_results retrieves the complete model.

# Example
```julia
axis.yticks = (1:2, result.coefficients.term[1:2])
scoefficient!(axis, result; terms=result.coefficients.term[1:2])
```
"""
scoefficient!(axis::Makie.Axis, result::RegressionResult; kwargs...)
