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
    layout_statmarks(result, anchors; marks=:bracket, show_ns=true,
                     label_format=:stars, gap=0.08, orientation=:vertical)

Lay out pairwise annotations using only statistical results and the body's
`GroupAnchors`. All result groups must have exactly one anchor. No source table,
AoG mapping, boxplot assumption, or statistical recomputation is involved.
"""
function layout_statmarks(result::PairwiseResult, anchors::GroupAnchors;
    marks=:bracket, show_ns=true, label_format=:stars, gap=0.08, orientation=:vertical, scale=identity)
    marks in (:bracket, :cld) || throw(ArgumentError("marks must be :bracket or :cld."))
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
    if marks == :cld
        for (index, group) in enumerate(result.groups)
            push!(text_positions, point(center(group), scale(boundary(group)) + step))
            push!(labels, result.backend.cld_letters[index])
        end
    else
        comparisons = sort(result.backend.comparisons; by=comparison -> abs(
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
            push!(labels, _stat_label(comparison.p_value, comparison.rejected, label_format))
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
        if get(kwargs, :marks, :bracket) == :bracket
            shift(point) = orientation == :vertical ? Point2f(point[1], inverse(scale(point[2]) + offset)) : Point2f(inverse(scale(point[1]) + offset), point[2])
            geometry = MarkGeometry(shift.(geometry.segments), shift.(geometry.anchors), geometry.labels, geometry.align)
            offset += 2step * length(geometry.labels)
        end
        push!(geometries, geometry)
    end
    return MarkGeometry(reduce(vcat, getproperty.(geometries, :segments)), reduce(vcat, getproperty.(geometries, :anchors)),
        reduce(vcat, getproperty.(geometries, :labels)), first(geometries).align)
end
