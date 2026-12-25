const UNIVARIATE_BODY_MANAGED = (:weights, :space, :model, :transformation, :color, :cycle)

function _univariate_body_options(plot, body_type)
    options = body_options(plot, body_type; exclude=UNIVARIATE_BODY_MANAGED)
    options[:color] = plot.color
    return options
end

function _onesample_attributes()
    return Makie.@DocumentedAttributes begin
        analysis_attributes()...
        result = nothing
        dropmissing = true
        mark_color = :black
        mark_size = 16
        label_format = (:estimate, :statistic, :pvalue)
        marks = :auto
        show_ns = true
        report = :compact
        show_n = true
        n_position = (0.02, 0.98)
        n_size = 13
        visible = true
    end
end

function _univariate_attributes()
    return Makie.@DocumentedAttributes begin
        _onesample_attributes()...
        summaries = (:mean, :median)
        summary_mean_color = :firebrick
        summary_median_color = :steelblue
        summary_linestyle = :dash
        summary_linewidth = 2.0
    end
end

"""
    sdensity(values; test=:auto, null=nothing, summaries=(:mean, :median), kwargs...)

Draw a density estimate with optional one-sample inference and summary lines.

# Arguments
- `values::AbstractVector`: Numerical observations. Missing entries are removed
  together before estimating the density and running inference.

# Keyword Arguments
- `report=:compact`: Shared report; `:detailed` adds available intervals and correction semantics, `:none` hides inference. `label_format` independently selects estimate/statistic/p-value fields.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample count and relative-position styling. Counts remain visible when inference is hidden.
- `test=:auto`: No hypothesis test unless `null` is supplied; then use a one-sample
  t-test. Explicit methods include `:one_sample_t`, `:sign`, and `:none`.
- `null`: Required reference for an explicit one-sample test.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual CI level.
- `alternative=:two_sided`: Also `:less` or `:greater` for supported methods.
- `dropmissing=true`: Remove missing observations; reject nonfinite values.
- `result=nothing`: Reuse a one-sample `AnalysisResult`; additional inference options are ignored with a warning.
- `summaries=(:mean, :median)`: Select any subset of these vertical summary lines.
- `summary_mean_color=:firebrick`, `summary_median_color=:steelblue`, `summary_linestyle=:dash`, `summary_linewidth=2.0`: Mean and median reference-line appearance.
- `marks=:auto`: Show the overall annotation; `:none` hides it without changing inference.
- `label_format=(:estimate, :statistic, :pvalue)`: Available quantities to annotate.
- `mark_color=:black`, `mark_size=16`, `show_ns=true`: Annotation appearance.
- `color=(:gray, 0.35)`: Density fill; an explicit color overrides the gray default.
- `direction=:x`: Distribute values along x; `:y` uses horizontal summary lines.
- `test_options=(;)`: Adapter-specific test options, separate from plotting options.

Other attributes, including `bandwidth`, `npoints`, `color` and `alpha`, follow
`Makie.density`. The density bandwidth never changes the hypothesis test.

# Returns
A Makie figure/axis/plot container. `statistical_results(plot; format=:raw)`
retrieves the stored `AnalysisResult` without rerunning inference.

# Example
```julia
sdensity([1., 2, 3, 5, 6]; test=:one_sample_t, null=0, color=(:teal, 0.5))
```
"""
Makie.@recipe SDensity (values,) begin
    color = Makie.to_color((:gray, 0.35))
    _univariate_attributes()...
    body_attributes(Makie.Density; exclude=UNIVARIATE_BODY_MANAGED)...
end

"""
    shistogram(values; test=:auto, null=nothing, summaries=(:mean, :median), kwargs...)

Draw a histogram with optional one-sample inference and mean/median lines.
Inference uses the observations, never the bin counts.

Bins have thin dark borders by default (`strokecolor=:gray30`,
`strokewidth=0.8`). Set `strokewidth=0` for a deliberate borderless display.

# Arguments
- `values::AbstractVector`: Numerical observations. Missing entries are removed
  before both binning and inference; NaN and Inf are rejected.

# Keyword Arguments
- `report=:compact`: Shared report; `:detailed` adds available intervals and correction semantics, `:none` hides inference. `label_format` independently selects estimate/statistic/p-value fields.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample count and relative-position styling. Counts remain visible when inference is hidden.
- `test=:auto`: Without `null`, no implicit test; with a numerical reference,
  select a one-sample t-test. Explicit choices include `:one_sample_t`, `:sign`,
  `:one_sample_signed_rank`, and `:none`.
- `null=nothing`: Reference location required by explicit one-sample tests.
- `siglevel=0.05`: Rejection threshold, independent of visual `alpha`.
- `conflevel=0.95`: Confidence level for supported individual intervals.
- `alternative=:two_sided`: Also `:less` and `:greater` where supported.
- `test_options=(;)`: Adapter-specific options, not histogram parameters.
- `result=nothing`: Reuse a compatible one-sample `AnalysisResult`.
- `dropmissing=true`: Remove missing observations; `false` rejects them.
- `summaries=(:mean, :median)`: Unique subset of `:mean` and `:median`; `()`
  hides both lines without changing inference.
- `summary_mean_color=:firebrick`: Mean reference-line color.
- `summary_median_color=:steelblue`: Median reference-line color.
- `summary_linestyle=:dash`, `summary_linewidth=2.0`: Reference-line styling.
- `marks=:auto`: Show available inference; `:none` hides it; `:overall`
  requires a test result.
- `label_format=(:estimate, :statistic, :pvalue)`: Quantities shown in the label.
- `show_ns=true`: Show results that do not reject the null hypothesis.
- `mark_color=:black`, `mark_size=16`: Annotation color and font size.
- `color=(:gray, 0.45)`: Default histogram fill; explicit colors are retained.
- `strokecolor=:gray30`, `strokewidth=0.8`: Thin bin borders; set the width to zero to hide them.
- `direction=:y`: Vertical bars; `:x` uses horizontal bars and summary lines.
- `bins=15`, `normalization=:none`: Native histogram binning and scaling.
  Other visual attributes, including `alpha` and stroke styling, follow
  `Makie.hist`. These options never change the observations used for inference.

# Returns
A Makie figure/axis/plot container. Retrieve the retained analysis with
`statistical_results(plot; format=:raw)` without recomputing it.

# Example
```julia
shistogram([1., 2, 3, 5, 6]; bins=4, test=:one_sample_t, null=0)
```
"""
Makie.@recipe SHistogram (values,) begin
    color = Makie.to_color((:gray, 0.45))
    _univariate_attributes()...
    body_attributes(Makie.Hist; exclude=UNIVARIATE_BODY_MANAGED)...
    strokecolor = :gray30
    strokewidth = 0.8
end

const UnivariateRecipes = Union{SDensity,SHistogram}
Makie.boundingbox(plot::UnivariateRecipes, space::Symbol=:data) = Makie.boundingbox(first(plot.plots), space)
Makie.data_limits(plot::UnivariateRecipes) = Makie.data_limits(first(plot.plots))

"""
    sdensity!(axis, values; kwargs...)

Add a single-sample density plot to an existing Makie axis.

# Arguments
- `axis::Makie.Axis`: Target axis.
- `values::AbstractVector`: Numerical observations; NaN and Inf are rejected.

# Keyword Arguments
- `report=:compact`: Shared report; `:detailed` adds available intervals and correction semantics, `:none` hides inference. `label_format` independently selects estimate/statistic/p-value fields.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample count and relative-position styling. Counts remain visible when inference is hidden.
- `test=:auto`: No test without `null`; otherwise a one-sample t-test.
  Explicit choices include `:one_sample_t`, `:sign`, `:one_sample_signed_rank`,
  and `:none`.
- `null=nothing`: Reference location required for explicit one-sample tests.
- `siglevel=0.05`, `conflevel=0.95`: Rejection threshold and individual CI level.
- `alternative=:two_sided`: Also `:less` or `:greater` for supporting methods.
- `test_options=(;)`: Method-specific options passed to the test adapter.
- `result=nothing`: Reuse a compatible one-sample `AnalysisResult`.
- `dropmissing=true`: Remove missing observations before density and inference;
  `false` rejects missing inputs.
- `summaries=(:mean, :median)`: Unique subset of these lines; `()` hides both.
- `summary_mean_color=:firebrick`, `summary_median_color=:steelblue`: Line colors.
- `summary_linestyle=:dash`, `summary_linewidth=2.0`: Summary-line appearance.
- `marks=:auto`: Show available inference; `:none` hides it; `:overall` requires it.
- `label_format=(:estimate, :statistic, :pvalue)`: Displayed statistical quantities.
- `show_ns=true`: Show non-rejected tests as well as rejected tests.
- `mark_color=:black`, `mark_size=16`: Statistical text color and size.
- `color=(:gray, 0.35)`: Density fill, overridden by explicit colors.
- `direction=:x`: Values along x; `:y` rotates the density and summary lines.
Native `Makie.density` attributes such as `bandwidth`, `npoints`, `alpha`, and
stroke styling are forwarded. Density smoothing never changes inference.

# Returns
The created `SDensity` plot, not a new figure. Access the retained analysis
with `statistical_results(plot; format=:raw)` without rerunning it.

# Example
```julia
sdensity!(axis, [1., 2, 4, 5]; null=0, summaries=(:mean,))
```
"""
sdensity!(axis::Makie.Axis, args...; kwargs...)

"""
    shistogram!(axis, values; kwargs...)

Add a single-sample histogram to an existing Makie axis. Statistical tests use
the retained observations, not histogram bins.

# Arguments
- `axis::Makie.Axis`: Target axis.
- `values::AbstractVector`: Numerical observations; NaN and Inf are rejected.

# Keyword Arguments
- `report=:compact`: Shared report; `:detailed` adds available intervals and correction semantics, `:none` hides inference. `label_format` independently selects estimate/statistic/p-value fields.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained sample count and relative-position styling. Counts remain visible when inference is hidden.
- `test=:auto`: No test without `null`; otherwise a one-sample t-test.
  Explicit choices include `:one_sample_t`, `:sign`, `:one_sample_signed_rank`,
  and `:none`.
- `null=nothing`: Reference location required for explicit one-sample tests.
- `siglevel=0.05`, `conflevel=0.95`: Rejection threshold and individual CI level.
- `alternative=:two_sided`: Also `:less` or `:greater` for supporting methods.
- `test_options=(;)`: Method-specific options passed to the test adapter.
- `result=nothing`: Reuse a compatible one-sample `AnalysisResult`.
- `dropmissing=true`: Remove missing observations before binning and inference;
  `false` rejects missing inputs.
- `summaries=(:mean, :median)`: Unique subset of these lines; `()` hides both.
- `summary_mean_color=:firebrick`, `summary_median_color=:steelblue`: Line colors.
- `summary_linestyle=:dash`, `summary_linewidth=2.0`: Summary-line appearance.
- `marks=:auto`: Show available inference; `:none` hides it; `:overall` requires it.
- `label_format=(:estimate, :statistic, :pvalue)`: Displayed statistical quantities.
- `show_ns=true`: Show non-rejected tests as well as rejected tests.
- `mark_color=:black`, `mark_size=16`: Statistical text color and size.
- `color=(:gray, 0.45)`: Histogram fill, overridden by explicit colors.
- `strokecolor=:gray30`, `strokewidth=0.8`: Thin bin borders; set the width to zero to hide them.
- `direction=:y`: Vertical bars; `:x` rotates bars and reference lines.
- `bins=15`, `normalization=:none`: Native binning and scaling controls.
Other visual attributes, including `alpha` and stroke styling, follow
`Makie.hist`. Binning never changes the observations used in the test.

# Returns
The created `SHistogram` plot, not a new figure. Access the retained analysis
with `statistical_results(plot; format=:raw)` without rerunning it.

# Example
```julia
shistogram!(axis, [1., 2, 4, 5]; bins=4, null=0)
```
"""
shistogram!(axis::Makie.Axis, args...; kwargs...)
Makie.types_for_plot_arguments(::Type{<:UnivariateRecipes}, ::Makie.ConversionTrait) = Tuple{AbstractVector}
Makie.convert_arguments(::Type{<:UnivariateRecipes}, values::AbstractVector) = (values,)

function _prepare_univariate_statistics!(plot; values::Symbol=:values)
    Makie.map!(plot, [values, :dropmissing], :sample_keep) do values, drop
        _observation_mask(fill(:sample, length(values)), values, nothing, drop, ())
    end
    Makie.map!(_nonmissing_rows, plot, [values, :sample_keep], :sample_values)
    Makie.map!(plot, [:sample_values, :sample_keep, :result, ANALYSIS_ATTRIBUTES...], :stat_context) do values, keep, result, options...
        all(value -> value isa Real && isfinite(value), values) || throw(ArgumentError("One-sample recipes require finite numerical observations."))
        settings = NamedTuple{ANALYSIS_ATTRIBUTES}(options)
        _result_options(nothing, nothing, result; settings...)
        active = (; (key => value for (key, value) in pairs(settings) if value !== nothing)...)
        stats = if result === nothing
            computed = compute_stats(values; active...)
            if !all(keep)
                @warn "Removed $(count(!, keep)) of $(length(keep)) observations containing missing values before one-sample inference."
                report = (; original_count=length(keep), retained_rows=findall(keep), dropped_rows=findall(!, keep))
                computed = _remap_result_rows(computed, findall(keep); report)
            end
            computed
        else
            result isa AnalysisResult && length(result.groups) == 1 || throw(ArgumentError("A single-sample result is required."))
            _check_result(result, fill(:sample, length(values)), values)
        end
        return (; stats)
    end
    return plot
end

function _univariate_marks!(plot)
    Makie.map!(plot, [:sample_values, :summaries], :summary_positions) do values, summaries
        summaries isa Tuple && all(in((:mean, :median)), summaries) && length(unique(summaries)) == length(summaries) ||
            throw(ArgumentError("summaries must contain unique :mean and/or :median entries."))
        [name == :mean ? mean(values) : median(values) for name in summaries]
    end
    Makie.map!(plot, [:summary_positions, :direction], [:summary_x, :summary_y]) do positions, direction
        direction in (:x, :y) || throw(ArgumentError("direction must be :x or :y."))
        horizontal_values = plot isa SDensity ? direction == :x : direction == :y
        horizontal_values ? (positions, Float64[]) : (Float64[], positions)
    end
    Makie.map!(plot, [:summary_positions, :summaries, :direction],
        [:summary_mean_x, :summary_mean_y, :summary_median_x, :summary_median_y]) do positions, summaries, direction
        mean_position = isempty(findall(isequal(:mean), summaries)) ? Float64[] : [positions[findfirst(isequal(:mean), summaries)]]
        median_position = isempty(findall(isequal(:median), summaries)) ? Float64[] : [positions[findfirst(isequal(:median), summaries)]]
        horizontal = plot isa SDensity ? direction == :x : direction == :y
        horizontal ? (mean_position, Float64[], median_position, Float64[]) :
            (Float64[], mean_position, Float64[], median_position)
    end
    sentinel(values) = isempty(values) ? [NaN] : values
    Makie.map!(sentinel, plot, [:summary_mean_x], :summary_mean_x_lines)
    Makie.map!(sentinel, plot, [:summary_mean_y], :summary_mean_y_lines)
    Makie.map!(sentinel, plot, [:summary_median_x], :summary_median_x_lines)
    Makie.map!(sentinel, plot, [:summary_median_y], :summary_median_y_lines)
    Makie.vlines!(plot, plot.summary_mean_x_lines; color=plot.summary_mean_color, linestyle=plot.summary_linestyle, linewidth=plot.summary_linewidth, visible=plot.visible)
    Makie.hlines!(plot, plot.summary_mean_y_lines; color=plot.summary_mean_color, linestyle=plot.summary_linestyle, linewidth=plot.summary_linewidth, visible=plot.visible)
    Makie.vlines!(plot, plot.summary_median_x_lines; color=plot.summary_median_color, linestyle=plot.summary_linestyle, linewidth=plot.summary_linewidth, visible=plot.visible)
    Makie.hlines!(plot, plot.summary_median_y_lines; color=plot.summary_median_color, linestyle=plot.summary_linestyle, linewidth=plot.summary_linewidth, visible=plot.visible)
    return draw_statmarks!(plot; kind=:onesample)
end

function _draw_univariate_annotation!(plot)
    Makie.map!(plot, [:stat_context, :marks, :label_format, :show_ns, :report], :analysis_label) do context, marks, fields, show_ns, report
        _report_mode(report)
        _validate_statistical_recipe(plot, context.stats, marks)
        marks in (:auto, :overall, :none) || throw(ArgumentError("Single-sample plots support :auto, :overall, or :none marks."))
        fields isa Tuple && all(in((:estimate, :statistic, :pvalue)), fields) || throw(ArgumentError("Invalid label_format fields."))
        marks == :none && return ""
        if isempty(context.stats.overall)
            marks == :overall && throw(ArgumentError("No overall hypothesis is available; supply test and null or use marks=:auto."))
            return ""
        end
        record = only(context.stats.overall)
        !show_ns && !record.rejected && return ""
        return _record_report(record; report, conflevel=context.stats.plan.conflevel, fields)
    end
    _panel_text!(plot, Point2f(0.98, 0.98); text=plot.analysis_label, space=:relative,
        align=(:right, :top), fontsize=plot.mark_size, color=plot.mark_color, visible=plot.visible)
    return _draw_sample_counts!(plot)
end

function Makie.plot!(plot::SDensity)
    prepare_statistics!(plot; kind=:onesample)
    Makie.density!(plot, plot.sample_values; _univariate_body_options(plot, Makie.Density)...)
    return _univariate_marks!(plot)
end

function Makie.plot!(plot::SHistogram)
    prepare_statistics!(plot; kind=:onesample)
    Makie.hist!(plot, plot.sample_values; _univariate_body_options(plot, Makie.Hist)...)
    return _univariate_marks!(plot)
end

AoGRecipeUtil.recipe_contract(::Type{<:UnivariateRecipes}) = RecipeContract(
    inputs=(InputRole(:values),), aesthetics=Dict(1 => :x, :color => :color),
    defaults=(;), partition=:preserve, legend=Makie.Poly, updates=(:style, :values, :length),
    notes="Each AoG subgroup is a separate one-sample analysis; binning and density bandwidth are display-only.")
AlgebraOfGraphics.aesthetic_mapping(recipe::Type{<:UnivariateRecipes}, ::AlgebraOfGraphics.Normal) = recipe_aesthetics(recipe_contract(recipe))
AlgebraOfGraphics.legend_elements(::Type{<:UnivariateRecipes}, attributes, scales::AlgebraOfGraphics.MixedArguments) =
    AlgebraOfGraphics.legend_elements(Makie.Poly, attributes, scales)
