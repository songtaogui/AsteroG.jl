"""
    RankShiftData

Prepared output of `prepare_rankshift`. `ids` stores retained object identities;
`conditions` fixes the two-sided order. `left` and `right` contain raw groups and
values, keyed results, summary scores, stable order, unique slots, and tied average
ranks. `dropped` records unmatched IDs when intersection matching is requested.
Do not substitute slots or tied ranks for identity when joining results.
"""
struct RankShiftData
    ids::Vector
    conditions::Tuple
    left::NamedTuple
    right::NamedTuple
    dropped::NamedTuple
end

function _rank_summary(scores, decreasing)
    order = sortperm(scores; lt=<, rev=decreasing, alg=Base.Sort.MergeSort)
    slots = invperm(order)
    ranks = Vector{Float64}(undef, length(scores))
    first_slot = 1
    while first_slot <= length(order)
        last_slot = first_slot
        while last_slot < length(order) && scores[order[first_slot]] == scores[order[last_slot + 1]]
            last_slot += 1
        end
        rank = (first_slot + last_slot) / 2
        for slot in first_slot:last_slot
            ranks[order[slot]] = rank
        end
        first_slot = last_slot + 1
    end
    return (; order, slots, ranks)
end

"""
    prepare_rankshift(table; id, condition, value, test=:auto, siglevel=0.05, conditions=nothing,
                      summary=mean, decreasing=true, matching=:strict, id_order=nothing)

Validate and prepare two ranked distributions from a Tables.jl-compatible table. Each condition independently
compares IDs using raw observations and the selected analysis options and `siglevel`. Ranking uses `summary`
only; it does not change the tested observations. At least two IDs with two
observations each are needed on both sides.

`matching=:strict` requires identical ID sets; `:intersection` explicitly drops
unmatched IDs and records them in `dropped`. Tied scores receive average ranks;
display slots use stable `id_order` (first occurrence by default). Condition order
is explicit or first occurrence. No between-condition or rank-change test occurs.

# Keyword Arguments
`id`, `condition`, and `value` are required Symbol column selectors. `conditions`
sets the two side keys; `summary=mean` supplies scores; `decreasing=true` ranks larger
scores first. `matching=:strict` or `:intersection` controls unmatched IDs and
`id_order` supplies stable tie order. See `srankshift` for all method choices and
their interpretation. This preparation function is strict about missing values.

# Returns
`RankShiftData` with retained IDs, the two conditions, per-side observations,
scores, average ranks, distinct display slots, keyed results, and dropped IDs.

# Example
```julia
using DataFrames
table = DataFrame(id=repeat(["A", "B"], inner=3, outer=2),
    condition=repeat(["Before", "After"], inner=6),
    value=[1., 2, 3, 4, 5, 6, 5, 6, 7, 2, 3, 4])
prepared = prepare_rankshift(table; id=:id, condition=:condition, value=:value,
    posthoc=:tamhane, siglevel=0.05)
```
"""
function prepare_rankshift(table; id::Symbol, condition::Symbol, value::Symbol, test=nothing, siglevel=nothing,
        conditions=nothing, summary=mean, decreasing=true, matching=:strict, id_order=nothing, kwargs...)
    options = (; test, siglevel, kwargs...)
    Tables.istable(table) || throw(ArgumentError("Supply a Tables.jl-compatible table."))
    columns = Tables.columntable(table)
    all(column -> column in propertynames(columns), (id, condition, value)) || throw(ArgumentError("id, condition and value must name table columns."))
    identifiers, condition_values, observations = (collect(getproperty(columns, column)) for column in (id, condition, value))
    length(identifiers) == length(condition_values) == length(observations) || throw(ArgumentError("Rank-shift columns must have equal lengths."))
    any(ismissing, identifiers) || any(ismissing, condition_values) ? throw(ArgumentError("Filter missing ID/condition values explicitly.")) : nothing
    all(observation -> observation isa Real && isfinite(observation), observations) || throw(ArgumentError("Observations must be finite real values."))
    levels = conditions === nothing ? unique(condition_values) : collect(conditions)
    length(levels) == 2 && length(unique(levels)) == 2 && Set(levels) == Set(condition_values) || throw(ArgumentError("Exactly two observed conditions are required; conditions must list both."))
    matching in (:strict, :intersection) || throw(ArgumentError("matching must be :strict or :intersection."))
    masks = [isequal.(condition_values, Ref(level)) for level in levels]
    left_ids, right_ids = [unique(identifiers[mask]) for mask in masks]
    matching == :strict && Set(left_ids) != Set(right_ids) && throw(ArgumentError("ID sets differ; use matching=:intersection explicitly to drop unmatched IDs."))
    common = intersect(left_ids, right_ids)
    ids = id_order === nothing ? [key for key in unique(identifiers) if key in common] : collect(id_order)
    Set(ids) == Set(common) && length(unique(ids)) == length(ids) || throw(ArgumentError("id_order must contain every retained ID exactly once."))
    length(ids) >= 2 || throw(ArgumentError("At least two shared IDs are required."))
    sides = map(masks) do mask
        selected = mask .& in.(identifiers, Ref(Set(ids)))
        groups, values = collect(identifiers[selected]), Float64.(observations[selected])
        result = compute_stats(groups, values; options...)
        scores = [summary(values[isequal.(groups, Ref(key))]) for key in ids]
        all(score -> score isa Real && isfinite(score), scores) || throw(ArgumentError("summary must return one finite real value per ID."))
        ranks = _rank_summary(scores, decreasing)
        merge((; groups, values, result, scores=Float64.(scores)), ranks)
    end
    dropped = (; left=setdiff(left_ids, ids), right=setdiff(right_ids, ids))
    return RankShiftData(ids, Tuple(levels), sides[1], sides[2], dropped)
end

function _rankshift_body(config)
    config isa NamedTuple && haskey(config, :recipe) || throw(ArgumentError("A side must be (recipe=SBoxPlot, options=(;))."))
    all(key -> key in (:recipe, :options), keys(config)) || throw(ArgumentError("Side configuration accepts only recipe and options."))
    options = get(config, :options, (;))
    options isa NamedTuple || throw(ArgumentError("Side options must be a NamedTuple."))
    recipe = config.recipe
    recipe in (SBoxPlot, SViolin, SBeeSwarm, SBarPlot, SBarSwarm, SErrorBar, SRainClouds) ||
        throw(ArgumentError("Unsupported rank-shift body; use a supported statistical sample recipe."))
    reserved = (ANALYSIS_ATTRIBUTES..., :result, :orientation, :dodge, :n_dodge, :compare, :within, :marks, :label_format, :show_ns)
    any(key -> key in reserved, keys(options)) && throw(ArgumentError("Side options cannot override shared statistics, marks, orientation or grouping."))
    return recipe, options
end

function _draw_rank_side!(axis, prepared, side, config, marks, label_format, show_ns)
    recipe, options = _rankshift_body(config)
    slots = Dict(zip(prepared.ids, side.slots))
    groups = [slots[key] for key in side.groups]
    result = _rekey_result(side.result, [slots[key] for key in side.result.groups])
    return Makie.plotfunc!(recipe)(axis, groups, side.values; options..., result,
        orientation=:horizontal, marks, label_format, show_ns)
end

"""
    srankshift(table; id, condition, value, test=:auto, siglevel=0.05, kwargs...)

Connect two ranked distributions with independently selectable statistical bodies.

# Arguments
- `table`: Tables.jl-compatible long-form observations, with exactly two conditions.
- `id`, `condition`, `value`: Required Symbol column selectors. Each retained ID needs at least two finite observations in each condition; at least two shared IDs are required. Missing values must be filtered explicitly before preparation.

# Statistical Keywords
- `test=:auto`, `siglevel=0.05`: Shared primary test and threshold. `posthoc`, `comparisons`, `adjust`, `reference`, `alternative`, and `conflevel` have the same meaning as in `compute_stats`. Each side independently analyzes raw observations; no between-condition, paired, or rank-change test is performed.
- `marks=:auto`: Overall annotations or pairwise brackets according to the results. Explicit `:cld` requires a complete supported post-hoc family. Both sides use the same display mode.
- `label_format=:stars`, `show_ns=true`: Bracket label format (`:stars`/`:pvalue`) and inclusion of nonrejected comparisons.

# Ranking Keywords
- `conditions=nothing`: The two condition keys in left/right order; defaults to first appearance.
- `summary=mean`: Function producing one finite score per ID from its observations; used only for ordering, never as test input.
- `decreasing=true`: Larger scores receive better (smaller) ranks; `false` reverses this rule.
- `matching=:strict`: Require identical ID sets; `:intersection` explicitly retains shared IDs and records exclusions.
- `id_order=nothing`: Stable tie order containing each retained ID once. Defaults to first appearance. Scores tied in rank receive average ranks but distinct display slots.

# Body and Layout Keywords
- `left=(recipe=SBoxPlot, options=(;))`, `right=(recipe=SBoxPlot, options=(;))`: Independently select `SBoxPlot`, `SViolin`, `SBeeSwarm`, `SBarPlot`, `SBarSwarm`, `SErrorBar`, or `SRainClouds`. SwarmMakie is loaded automatically. Options configure the body, not shared analysis options, marks, orientation or grouping.
- `shared_scale=true`: Link response-axis limits. Both response scales must agree; use `false` for independent scales.
- `axis=(;)`: Makie.Axis options shared by distribution axes. `left_axis=(;)` and `right_axis=(;)` override them by side.
- `link_axis=(;)`: Connection-axis options. Category labels face inward by default: left axis on the right, right axis on the left.
- `link_style=(;)`: `ranklinks` appearance, including increase/decrease/unchanged colors, line width and visual alpha. Connections are keyed by ID; color uses actual average-rank change, not tie-breaking slots.
- `panel_widths=(1, 0.6, 1)`: Positive relative widths for left, connections and right.
- `panel_gap=8`: Nonnegative gap in layout pixels. Use zero for the closest label/link placement.
- `figure=(;)`: Figure options for the nonmutating constructor, e.g. `(size=(1000, 450),)`.

# Returns
A `PanelResult` containing `figure`, `axes`, `plots`, and prepared keyed ranks/results.
Use `statistical_results(panel; format=:table)` to retrieve both independent families
with side/condition columns. This is a layout template, not an AoG `visual`.
`srankshift!(position, table; ...)` embeds it in an existing layout. Rebuild after
structural data changes; ordinary styles remain editable through plot handles.

# Example
```julia
using AsteroG, CairoMakie, DataFrames
table = DataFrame(id=repeat(["A", "B"], inner=4, outer=2),
    condition=repeat(["Before", "After"], inner=8),
    value=[1., 2, 3, 2, 5, 6, 7, 6, 7, 8, 9, 8, 2, 3, 4, 3])
panel = srankshift(table; id=:id, condition=:condition, value=:value,
    posthoc=:tamhane, left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)))
```
"""
function srankshift(table; figure=(;), kwargs...)
    figure_object = Makie.Figure(; figure...)
    return srankshift!(figure_object[1, 1], table; kwargs...)
end

"""
    srankshift!(position, table; id, condition, value, test=:auto, siglevel=0.05, kwargs...)

Embed two ranked distributions in an existing Makie layout position and connect them with independently selectable statistical bodies.

# Arguments
- `table`: Tables.jl-compatible long-form observations, with exactly two conditions.
- `id`, `condition`, `value`: Required Symbol column selectors. Each retained ID needs at least two finite observations in each condition; at least two shared IDs are required. Missing values must be filtered explicitly before preparation.

# Statistical Keywords
- `test=:auto`, `siglevel=0.05`: Shared primary test and threshold. `posthoc`, `comparisons`, `adjust`, `reference`, `alternative`, and `conflevel` have the same meaning as in `compute_stats`. Each side independently analyzes raw observations; no between-condition, paired, or rank-change test is performed.
- `marks=:auto`: Overall annotations or pairwise brackets according to the results. Explicit `:cld` requires a complete supported post-hoc family. Both sides use the same display mode.
- `label_format=:stars`, `show_ns=true`: Bracket label format (`:stars`/`:pvalue`) and inclusion of nonrejected comparisons.

# Ranking Keywords
- `conditions=nothing`: The two condition keys in left/right order; defaults to first appearance.
- `summary=mean`: Function producing one finite score per ID from its observations; used only for ordering, never as test input.
- `decreasing=true`: Larger scores receive better (smaller) ranks; `false` reverses this rule.
- `matching=:strict`: Require identical ID sets; `:intersection` explicitly retains shared IDs and records exclusions.
- `id_order=nothing`: Stable tie order containing each retained ID once. Defaults to first appearance. Scores tied in rank receive average ranks but distinct display slots.

# Body and Layout Keywords
- `left=(recipe=SBoxPlot, options=(;))`, `right=(recipe=SBoxPlot, options=(;))`: Independently select `SBoxPlot`, `SViolin`, `SBeeSwarm`, `SBarPlot`, `SBarSwarm`, `SErrorBar`, or `SRainClouds`. SwarmMakie is loaded automatically. Options configure the body, not shared analysis options, marks, orientation or grouping.
- `shared_scale=true`: Link response-axis limits. Both response scales must agree; use `false` for independent scales.
- `axis=(;)`: Makie.Axis options shared by distribution axes. `left_axis=(;)` and `right_axis=(;)` override them by side.
- `link_axis=(;)`: Connection-axis options. Category labels face inward by default: left axis on the right, right axis on the left.
- `link_style=(;)`: `ranklinks` appearance, including increase/decrease/unchanged colors, line width and visual alpha. Connections are keyed by ID; color uses actual average-rank change, not tie-breaking slots.
- `panel_widths=(1, 0.6, 1)`: Positive relative widths for left, connections and right.
- `panel_gap=8`: Nonnegative gap in layout pixels. Use zero for the closest label/link placement.
- `figure=(;)`: Figure options for the nonmutating constructor, e.g. `(size=(1000, 450),)`.

# Returns
A `PanelResult` containing `figure`, `axes`, `plots`, and prepared keyed ranks/results.
Use `statistical_results(panel; format=:table)` to retrieve both independent families
with side/condition columns. This is a layout template, not an AoG `visual`.
`srankshift!(position, table; ...)` embeds it in an existing layout. Rebuild after
structural data changes; ordinary styles remain editable through plot handles.

# Example
```julia
using AsteroG, CairoMakie, DataFrames
table = DataFrame(id=repeat(["A", "B"], inner=4, outer=2),
    condition=repeat(["Before", "After"], inner=8),
    value=[1., 2, 3, 2, 5, 6, 7, 6, 7, 8, 9, 8, 2, 3, 4, 3])
panel = srankshift(table; id=:id, condition=:condition, value=:value,
    posthoc=:tamhane, left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)))
```
"""
function srankshift!(position, table; id, condition, value, test=nothing, siglevel=nothing, conditions=nothing,
        posthoc=nothing, comparisons=nothing, adjust=nothing, reference=nothing, alternative=nothing, conflevel=nothing,
        summary=mean, decreasing=true, matching=:strict, id_order=nothing,
        left=(recipe=SBoxPlot, options=(;)), right=(recipe=SBoxPlot, options=(;)),
        marks=:auto, label_format=:stars, show_ns=true, shared_scale=true,
        axis=(;), left_axis=(;), right_axis=(;), link_axis=(;), link_style=(;), panel_widths=(1, 0.6, 1), panel_gap=8)
    prepared = prepare_rankshift(table; id, condition, value, test, siglevel, posthoc, comparisons, adjust, reference,
        alternative, conflevel, conditions, summary, decreasing, matching, id_order)
    _rankshift_body(left)
    _rankshift_body(right)
    marks in (:auto, :cld, :bracket, :overall, :none) || throw(ArgumentError("Unsupported statistical marks."))
    label_format in (:stars, :pvalue) || throw(ArgumentError("label_format must be :stars or :pvalue."))
    length(panel_widths) == 3 && all(width -> width isa Real && isfinite(width) && width > 0, panel_widths) || throw(ArgumentError("panel_widths needs three positive finite numbers."))
    panel_gap isa Real && isfinite(panel_gap) && panel_gap >= 0 || throw(ArgumentError("panel_gap must be finite and nonnegative."))
    reserved = (:yticks, :yscale, :yreversed, :limits, :aspect, :autolimitaspect)
    any(settings -> any(key -> key in reserved, keys(settings)), (axis, left_axis, right_axis, link_axis)) &&
        throw(ArgumentError("Rank alignment owns y ticks, scale, limits and aspect; use x limits on returned axes."))
    any(key -> key in (:change, :left_slots, :right_slots), keys(link_style)) && throw(ArgumentError("Link endpoints and changes are managed by the template."))
    left_settings = merge((; yaxisposition=:right), axis, left_axis)
    right_settings = merge((; yaxisposition=:left), axis, right_axis)
    left_settings = merge((; leftspinevisible=left_settings.yaxisposition == :left,
        rightspinevisible=left_settings.yaxisposition == :right), left_settings)
    right_settings = merge((; leftspinevisible=right_settings.yaxisposition == :left,
        rightspinevisible=right_settings.yaxisposition == :right), right_settings)
    shared_scale && get(left_settings, :xscale, identity) != get(right_settings, :xscale, identity) && throw(ArgumentError("Shared response axes require identical xscale functions."))
    figure_object = Makie.get_figure(position)
    figure_object isa Makie.Figure || throw(ArgumentError("position must belong to a Figure."))
    layout = Makie.GridLayout(position)
    count = length(prepared.ids)
    ticks(side) = (1:count, string.(prepared.ids[side.order]))
    left_plot_axis = Makie.Axis(layout[1, 1]; merge((; title=string(prepared.conditions[1])), left_settings,
        (; yticks=ticks(prepared.left), yreversed=true))...)
    middle_axis = Makie.Axis(layout[1, 2]; merge((; title="Rank change"), link_axis,
        (; yticks=(1:count, string.(1:count)), yreversed=true))...)
    right_plot_axis = Makie.Axis(layout[1, 3]; merge((; title=string(prepared.conditions[2])), right_settings,
        (; yticks=ticks(prepared.right), yreversed=true))...)
    Makie.colgap!(layout, panel_gap)
    left_plot = _draw_rank_side!(left_plot_axis, prepared, prepared.left, left, marks, label_format, show_ns)
    right_plot = _draw_rank_side!(right_plot_axis, prepared, prepared.right, right, marks, label_format, show_ns)
    middle_plot = ranklinks!(middle_axis, prepared.left.slots, prepared.right.slots;
        link_style..., change=prepared.left.ranks .- prepared.right.ranks)
    Makie.linkyaxes!(left_plot_axis, middle_axis, right_plot_axis)
    Makie.ylims!(middle_axis, count + 0.5, 0.5)
    Makie.xlims!(middle_axis, 0, 1)
    Makie.hidedecorations!(middle_axis)
    Makie.hidespines!(middle_axis)
    shared_scale && Makie.linkxaxes!(left_plot_axis, right_plot_axis)
    for (index, width) in enumerate(panel_widths)
        Makie.colsize!(layout, index, Makie.Relative(width / sum(panel_widths)))
    end
    axes = (; left=left_plot_axis, links=middle_axis, right=right_plot_axis)
    plots = (; left=left_plot, links=middle_plot, right=right_plot)
    return PanelResult(figure_object, axes, plots, prepared)
end

function statistical_results(panel::PanelResult; format=nothing, component=:all)
    prepared = panel.prepared
    prepared isa RankShiftData || throw(ArgumentError("This panel has no statistical result protocol."))
    results = map((:left, :right), prepared.conditions) do side, condition
        raw = getproperty(prepared, side).result
        StatisticalResults(raw; metadata=(; side, condition, family=:within_condition))
    end
    if format == :table
        tables = map(results) do result
            table = _statistical_table(result; component)
            table.side = fill(result.metadata.side, nrow(table))
            table.condition = fill(result.metadata.condition, nrow(table))
            table
        end
        return vcat(tables...)
    end
    return (; left=_format_statistical_results(results[1], format), right=_format_statistical_results(results[2], format))
end
