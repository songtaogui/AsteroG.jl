"""
    MarkGeometry(segments, anchors, labels, align)

Geometry returned by `layout_statmarks`: line-segment endpoints, text positions,
text labels, and alignment. Coordinates already reflect the requested orientation
and response-scale-aware spacing. This object contains no statistical computation;
render it downstream of a keyed result and `GroupAnchors`. Body bounds and group
identity must agree before annotations are laid out.
"""
struct MarkGeometry
    segments::Vector{Point2f}
    anchors::Vector{Point2f}
    labels::Vector{String}
    align::Tuple{Symbol,Symbol}
end

"""
    layout_statmarks(result, anchors; marks=:auto, show_ns=true,
                     label_format=:stars, gap=0.08, orientation=:vertical, scale=identity)

Lay out pairwise annotations using only statistical results and the body's
`GroupAnchors`. All result groups must have exactly one anchor. No source table,
AoG mapping, boxplot assumption, or statistical recomputation is involved.

# Arguments
- `result::Union{AnalysisResult,ConditionalResult}`: Previously computed
  hypotheses with original statistical group keys.
- `anchors::GroupAnchors`: Matching group keys, body centers, upper extents,
  and response limits supplied by a recipe body.

# Keyword Arguments
- `marks=:auto`: Select brackets when comparisons exist, otherwise overall
  labels when available. Explicit choices are `:bracket`, `:cld`, `:overall`,
  and `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`: Include non-rejected hypotheses in the geometry.
- `label_format=:stars`: Use significance stars or `:pvalue` labels.
- `gap=0.08`: Positive spacing as a fraction of the transformed response span.
- `orientation=:vertical`: `:horizontal` swaps category and response axes.
- `scale=identity`: Increasing, invertible Makie response-scale transform;
  spacing is calculated in transformed coordinates.

# Returns
A `MarkGeometry` containing line endpoints, text positions, labels, and text
alignment. Hiding hypotheses never changes statistical adjustment families.

# Example
```julia
context = sample_context([:A, :A, :A, :B, :B, :B], [1., 2, 4, 3, 5, 7])
geometry = layout_statmarks(context.stats, sample_anchors(context); label_format=:pvalue)
```
"""
function layout_statmarks(result::AnalysisResult, anchors::GroupAnchors;
    marks=:auto, show_ns=true, label_format=:stars, gap=0.08, orientation=:vertical, scale=identity, report=:compact)
    _report_mode(report)
    marks == :auto && (marks = !isempty(result.comparisons) ? :bracket : !isempty(result.overall) ? :overall : :none)
    marks in (:bracket, :cld, :overall, :none) || throw(ArgumentError("marks must be :auto, :bracket, :cld, :overall, or :none."))
    marks == :bracket && isempty(result.comparisons) && throw(ArgumentError("Brackets require comparisons; request comparisons or use marks=:overall."))
    marks == :cld && isempty(result.cld_letters) && throw(ArgumentError("CLD requires a complete supported post-hoc family."))
    marks == :overall && isempty(result.overall) && throw(ArgumentError("No overall hypothesis is available."))
    label_format in (:stars, :pvalue) || throw(ArgumentError("label_format must be :stars or :pvalue."))
    orientation in (:vertical, :horizontal) || throw(ArgumentError("orientation must be :vertical or :horizontal."))
    gap isa Real && isfinite(gap) && gap > 0 || throw(ArgumentError("mark_gap must be positive and finite."))
    Set(anchors.groups) == Set(result.groups) || throw(ArgumentError("Anchor keys must match the statistical result groups."))
    indices = Dict(group => index for (index, group) in enumerate(anchors.groups))
    center(group) = anchors.centers[indices[group]]
    boundary(group) = anchors.upper[indices[group]]
    inverse = Makie.inverse_transform(scale)
    point(category, response) = orientation == :vertical ? Point2f(category, inverse(response)) : Point2f(inverse(response), category)
    lower, upper = scale.(anchors.value_limits)
    isfinite(lower) && isfinite(upper) && lower <= upper || throw(ArgumentError("Annotation layout requires a finite increasing response scale."))
    step = max(upper - lower, max(abs(upper), 1.0) * 0.1) * gap
    segments = Point2f[]
    text_positions = Point2f[]
    labels = String[]
    if marks == :overall
        for (index, record) in enumerate(result.overall)
            !show_ns && !record.rejected && continue
            push!(text_positions, point(mean(anchors.centers), upper + index * step))
            push!(labels, _record_report(record; report, conflevel=result.plan.conflevel))
        end
    elseif marks == :cld
        for (index, group) in enumerate(result.groups)
            push!(text_positions, point(center(group), scale(boundary(group)) + step))
            push!(labels, result.cld_letters[index])
        end
    elseif marks == :bracket
        comparisons = sort(result.comparisons; by=comparison -> abs(
            center(result.groups[comparison.group1]) - center(result.groups[comparison.group2])))
        height = upper
        for comparison in comparisons
            !show_ns && !comparison.rejected && continue
            left = center(result.groups[comparison.group1])
            right = center(result.groups[comparison.group2])
            height += 2step
            append!(segments, [point(left, height - step / 3), point(left, height),
                point(left, height), point(right, height),
                point(right, height), point(right, height - step / 3)])
            push!(text_positions, point((left + right) / 2, height + step / 4))
            label = _stat_label(comparison.p_value, comparison.rejected, label_format)
            if label_format == :pvalue
                prefix = comparison.adjustment == :none ? "p" : "p_adj"
                label = "$prefix $(startswith(label, "<") ? label : "= $label")"
            end
            push!(labels, label)
        end
    end
    alignment = orientation == :vertical ? (:center, :bottom) : (:left, :center)
    return MarkGeometry(segments, text_positions, labels, alignment)
end

function layout_statmarks(result::ConditionalResult, anchors::GroupAnchors; kwargs...)
    geometries = MarkGeometry[]
    scale = get(kwargs, :scale, identity)
    inverse = Makie.inverse_transform(scale)
    orientation = get(kwargs, :orientation, :vertical)
    lower, upper = scale.(anchors.value_limits)
    step = max(upper-lower, max(abs(upper), 1.0)*0.1) * get(kwargs, :gap, 0.08)
    offset = 0.0
    for family in result.families
        selected = [findfirst(isequal(key), anchors.groups) for key in family.groups]
        any(isnothing, selected) && throw(ArgumentError("Conditional family is missing a body anchor."))
        subset = GroupAnchors(anchors.groups[selected], anchors.centers[selected], anchors.upper[selected]; value_limits=anchors.value_limits)
        geometry = layout_statmarks(family, subset; kwargs...)
        if !isempty(geometry.segments)
            shift(point) = orientation == :vertical ? Point2f(point[1], inverse(scale(point[2]) + offset)) : Point2f(inverse(scale(point[1]) + offset), point[2])
            geometry = MarkGeometry(shift.(geometry.segments), shift.(geometry.anchors), geometry.labels, geometry.align)
            offset += 2step * length(geometry.labels)
        end
        push!(geometries, geometry)
    end
    return MarkGeometry(reduce(vcat, getproperty.(geometries, :segments)), reduce(vcat, getproperty.(geometries, :anchors)),
        reduce(vcat, getproperty.(geometries, :labels)), first(geometries).align)
end
