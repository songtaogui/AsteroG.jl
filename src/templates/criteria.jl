"""
    PanelResult(figure, axes, plots, prepared)

Accessible output of a multi-axis template, with the owning Makie `figure`, named
`axes`, named `plots`, and validated `prepared` data. It is neither a Makie plot
nor an AoG layer. Modify ordinary styles through the handles; structural changes
require rebuilding the template. `statistical_results` supports rank-shift panels;
criteria panels intentionally carry no implicit statistical analysis.
"""
struct PanelResult{Axes,Plots,Prepared}
    figure::Makie.Figure
    axes::Axes
    plots::Plots
    prepared::Prepared
end

"""
    prepare_criteria(rows, conditions, values; row_order=nothing,
                     metrics=(;), metric_rows=rows)

Validate and align a Boolean condition matrix without plotting. Matrix dimensions
must match unique row and condition keys; thresholds must be evaluated explicitly
before calling. `row_order` reorders existing rows but cannot introduce new ones.

`metrics` is a named tuple of finite numerical vectors keyed by `metric_rows`, whose
set must exactly match the condition rows. Return a named tuple containing row and
condition category domains, the reordered Boolean matrix, and aligned metrics.
Invalid shapes, duplicate keys, non-Boolean conditions, and nonfinite metrics raise
`ArgumentError`. Pass the same inputs to `criteria_panel` to draw an aligned layout.
"""
function prepare_criteria(rows, conditions, values; row_order=nothing, metrics=(;), metric_rows=rows)
    metrics isa NamedTuple || throw(ArgumentError("metrics must be a NamedTuple of named vectors."))
    length(unique(rows)) == length(rows) || throw(ArgumentError("Condition row keys must be unique."))
    length(unique(conditions)) == length(conditions) || throw(ArgumentError("Condition names must be unique."))
    size(values) == (length(rows), length(conditions)) || throw(ArgumentError("Condition matrix shape does not match its keys."))
    !isempty(rows) && !isempty(conditions) || throw(ArgumentError("Conditions cannot be empty."))
    all(value -> value isa Bool, values) || throw(ArgumentError("Conditions must be Bool; evaluate thresholds explicitly before plotting."))
    row_domain = CategoryDomain(rows; order=row_order)
    length(row_domain.keys) == length(rows) || throw(ArgumentError("Condition order cannot introduce rows without data."))
    condition_domain = CategoryDomain(conditions)
    row_indices = Dict(key => index for (index, key) in enumerate(rows))
    permutation = [row_indices[key] for key in row_domain.keys]
    metric_domain = CategoryDomain(metric_rows)
    length(metric_domain.keys) == length(metric_rows) || throw(ArgumentError("Metric row keys must be unique."))
    Set(metric_domain.keys) == Set(row_domain.keys) || throw(ArgumentError("Metrics must have exactly the condition row keys."))
    metric_indices = [metric_domain.indices[key] for key in row_domain.keys]
    aligned_metrics = map(metrics) do observations
        observations isa AbstractVector && length(observations) == length(metric_rows) || throw(ArgumentError("Each metric needs one value per metric row."))
        all(value -> value isa Real && isfinite(value), observations) || throw(ArgumentError("Metrics must be finite real values."))
        Float64.(observations[metric_indices])
    end
    return (; rows=row_domain, conditions=condition_domain, values=Bool.(values[permutation, :]), metrics=aligned_metrics)
end

"""
    criteria_panel(rows, conditions, values; metrics=(;), metric_rows=rows,
                   row_order=nothing, figure=(;), axis=(;), metric_axis=(;),
                   condition_style=(;), metric_style=(;))

Draw aligned conditions and side metrics with shared row identity and independent
horizontal scales. Returns a `PanelResult` with named axes and plots. Structural
data changes require rebuilding the template; ordinary Axis/Plot styling remains
available through the returned handles. It never runs an implicit statistical test.

# Arguments
- `rows`, `conditions`: Unique row and condition keys.
- `values`: Boolean matrix with one row per item and one column per condition. Evaluate thresholds explicitly before calling.

# Keyword Arguments
- `metrics=(;)`: Named tuple of finite numerical vectors, one per side panel.
- `metric_rows=rows`: Metric row keys; values are aligned by identity rather than current row position.
- `row_order=nothing`: Explicit order containing all existing row keys.
- `figure=(;)`: Native `Makie.Figure` options.
- `axis=(;)`, `metric_axis=(;)`: Native `Makie.Axis` options for conditions and metrics. Row ticks, reversed y direction, y scale and limits are reserved for alignment.
- `condition_style=(;)`: Native `Makie.heatmap` appearance; defaults to gray/blue Boolean fills.
- `metric_style=(;)`: Native `Makie.barplot` styling for metric panels.

# Example
```julia
using AsteroG, CairoMakie
panel = criteria_panel(["A", "B", "C"], ["Coverage", "Budget"],
    Bool[1 0; 1 1; 0 1]; metrics=(quality=[0.9, 0.8, 0.7],),
    metric_style=(color=:teal,))
```
"""
function criteria_panel(rows, conditions, values; metrics=(;), metric_rows=rows, row_order=nothing,
        figure=(;), axis=(;), metric_axis=(;), condition_style=(;), metric_style=(;))
    prepared = prepare_criteria(rows, conditions, values; metrics, metric_rows, row_order)
    reserved = (:yticks, :yreversed, :yscale, :limits)
    any(key -> key in reserved, keys(axis)) && throw(ArgumentError("Row alignment owns yticks, yreversed, yscale and limits."))
    any(key -> key in reserved, keys(metric_axis)) && throw(ArgumentError("Metric axes must preserve the shared row coordinates."))
    figure_object = Makie.Figure(; figure...)
    row_count = length(prepared.rows.keys)
    condition_axis = Makie.Axis(figure_object[1, 1]; merge((; xticks=category_ticks(prepared.conditions)), axis,
        (; yticks=category_ticks(prepared.rows), yreversed=true))...)
    condition_plot = Makie.heatmap!(condition_axis, 0.5:1:(length(prepared.conditions.keys) + 0.5), 0.5:1:(row_count + 0.5),
        Float64.(permutedims(prepared.values)); merge((; colormap=[:gray90, :steelblue], colorrange=(0, 1)), condition_style)...)
    Makie.ylims!(condition_axis, row_count + 0.5, 0.5)
    metric_axes = map(collect(enumerate(keys(prepared.metrics)))) do (index, name)
        metric = Makie.Axis(figure_object[1, index + 1]; merge((; title=string(name)), metric_axis,
            (; yticks=category_ticks(prepared.rows), yreversed=true))...)
        Makie.linkyaxes!(condition_axis, metric)
        Makie.hideydecorations!(metric; grid=false)
        metric
    end
    metric_plots = map(metric_axes, collect(Base.values(prepared.metrics))) do metric, observations
        Makie.barplot!(metric, 1:row_count, observations; merge((; color=:steelblue), metric_style, (; direction=:x))...)
    end
    names = keys(prepared.metrics)
    axes = (; conditions=condition_axis, metrics=NamedTuple{names}(Tuple(metric_axes)))
    plots = (; conditions=condition_plot, metrics=NamedTuple{names}(Tuple(metric_plots)))
    return PanelResult(figure_object, axes, plots, prepared)
end
