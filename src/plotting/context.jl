"""
    SampleContext

Prepared observations and keyed inference returned by `sample_context`. Fields
include `stats`, group `labels`, keyed `positions`, numerical `x`/`y` observations,
`observation_keys`, and dodge indices. Composite observation keys distinguish
(category, dodge) groups. Use `prepare_statistics!` inside reactive recipes so
body positions and statistical anchors consume the same validated context.
"""
struct SampleContext
    stats::Union{AnalysisResult,ConditionalResult}
    labels::Vector
    positions::Dict
    x::Vector{Float64}
    y::Vector{Float64}
    observation_keys::Vector
    dodge::Any
end

"""
    sample_context(groups, values; test=nothing, result=nothing,
                   dodge=Makie.automatic, compare=:groups, within=Makie.automatic)

Prepare a grouped analysis using the same keywords and automatic selection as
`compute_stats`, or pass `result` to override inference options with a warning. Numeric keys retain
their positions; other keys follow `order`, categorical levels, or first occurrence.
This function does not depend on any particular plotting recipe.

Return a `SampleContext` preserving original keys, numerical observations, positions,
and inference. With dodge keys, `compare=:groups` conditions on dodge and
`compare=:dodge` conditions on categories; `within` must name the complementary
role or remain automatic. Each level forms its own independent comparison family.
Matching precomputed conditional results are also supported; provenance remains the
caller's responsibility. Missing/nonfinite observations and inconsistent lengths fail.
"""
function sample_context(groups, values; test=nothing, siglevel=nothing, result=nothing, dodge=Makie.automatic, compare=:groups, within=Makie.automatic, kwargs...)
    dodged = dodge !== Makie.automatic && dodge !== nothing
    if dodged
        dodge isa AbstractVector && length(dodge) == length(groups) || throw(ArgumentError("dodge must have one key per observation."))
        any(ismissing, dodge) && throw(ArgumentError("Missing dodge keys are not supported."))
        compare in (:groups, :dodge) || throw(ArgumentError("compare must be :groups or :dodge."))
        expected = compare == :groups ? :dodge : :groups
        within === Makie.automatic || within == expected || throw(ArgumentError("Use within=:$expected for compare=:$compare."))
    else
        compare == :groups && within === Makie.automatic || throw(ArgumentError("Conditional comparisons require a dodge mapping."))
    end
    stats = _sample_inference(groups, values; test, siglevel, result, dodge, compare, within, kwargs...)
    order = get(kwargs, :order, nothing)
    prepared = _prepare_samples(groups, values; order=compare == :groups ? order : nothing, dropmissing=false)
    labels = prepared.labels
    centers = if all(label -> label isa Real, labels)
        all(isfinite, labels) || throw(ArgumentError("Numeric group positions must be finite."))
        Float64.(labels)
    else
        Float64.(eachindex(labels))
    end
    all(isfinite, centers) && length(unique(centers)) == length(labels) ||
        throw(ArgumentError("Group positions must be finite and distinct after conversion."))
    category_positions = Dict(zip(labels, centers))
    observation_keys = dodged ? collect(zip(groups, dodge)) : collect(groups)
    keys = if dodged
        category_order = Dict(label => index for (index, label) in enumerate(labels))
        sort(unique(observation_keys); by=key -> category_order[key[1]], alg=Base.Sort.MergeSort)
    else
        collect(labels)
    end
    positions = Dict(key => category_positions[dodged ? key[1] : key] for key in keys)
    dodge_indices = if !dodged
        Makie.automatic
    elseif all(key -> key isa Integer && key > 0, dodge)
        Int.(dodge)
    else
        levels = Dict(key => index for (index, key) in enumerate(unique(dodge)))
        [levels[key] for key in dodge]
    end
    observations = prepared.values
    return SampleContext(stats, collect(keys), positions,
        Float64[category_positions[key] for key in groups], observations, observation_keys, dodge_indices)
end

"""
    GroupAnchors(groups, centers, upper; value_limits)

Geometry contract between a recipe body and the shared annotation renderer.
`groups` are original statistical keys, `centers` are actual category positions,
and `upper` contains each body's positive-response boundary. `value_limits` is
the response extent used to scale annotation gaps. Coordinates are independent
of orientation: the renderer swaps category/response axes for horizontal plots.
"""
struct GroupAnchors
    groups::Vector
    centers::Vector{Float64}
    upper::Vector{Float64}
    value_limits::Tuple{Float64,Float64}
    function GroupAnchors(groups, centers, upper; value_limits)
        isempty(groups) && throw(ArgumentError("Group anchors cannot be empty."))
        length(groups) == length(centers) == length(upper) ||
            throw(ArgumentError("Anchor keys, centers, and boundaries must have equal lengths."))
        length(unique(groups)) == length(groups) || throw(ArgumentError("Anchor keys must be unique."))
        any(ismissing, groups) && throw(ArgumentError("Anchor keys cannot be missing."))
        center_values, upper_values = Float64.(collect(centers)), Float64.(collect(upper))
        all(isfinite, center_values) && all(isfinite, upper_values) ||
            throw(ArgumentError("Anchor coordinates must be finite."))
        length(unique(center_values)) == length(groups) || throw(ArgumentError("Anchor centers must be distinct."))
        length(value_limits) == 2 || throw(ArgumentError("value_limits must contain two bounds."))
        lower, higher = Float64.(value_limits)
        isfinite(lower) && isfinite(higher) && lower <= higher ||
            throw(ArgumentError("value_limits must be finite and ordered."))
        all(boundary -> lower <= boundary <= higher, upper_values) ||
            throw(ArgumentError("value_limits must contain every upper boundary."))
        new(collect(groups), center_values, upper_values, (lower, higher))
    end
end

"""
    sample_anchors(context::SampleContext)

Return `GroupAnchors` using each undodged group's position and raw sample maximum,
with the full response extent as `value_limits`. This provides conservative
annotation boundaries for bodies contained within the observed sample range.

Dodged contexts raise `ArgumentError`; use the prepared plot's `stat_anchors` node
for correctly positioned dodge groups. Bodies extending beyond observations
(e.g. summary intervals or density tails) should construct their own anchors.
"""
function sample_anchors(context::SampleContext)
    context.dodge === Makie.automatic || throw(ArgumentError("Dodged samples require positioned_samples or the prepared stat_anchors node."))
    centers = [context.positions[group] for group in context.labels]
    upper = [maximum(context.y[context.x .== center]) for center in centers]
    return GroupAnchors(context.labels, centers, upper; value_limits=extrema(context.y))
end

function positioned_samples(context, width, gap, dodge_gap, n_dodge)
    width === Makie.automatic || width isa Real && isfinite(width) && width > 0 || throw(ArgumentError("width must be positive or automatic."))
    0 <= gap < 1 && 0 <= dodge_gap < 1 || throw(ArgumentError("gap and dodge_gap must be in [0, 1)."))
    if context.dodge !== Makie.automatic && n_dodge !== Makie.automatic
        n_dodge isa Integer && n_dodge >= maximum(context.dodge) || throw(ArgumentError("n_dodge is smaller than the observed dodge indices."))
    end
    positions, body_width = Makie.compute_x_and_width(context.x, width, gap, context.dodge, n_dodge, dodge_gap)
    body_width > 0 || throw(ArgumentError("dodge_gap leaves no room for the requested groups."))
    centers = [positions[findfirst(isequal(key), context.observation_keys)] for key in context.labels]
    upper = [maximum(context.y[isequal.(context.observation_keys, Ref(key))]) for key in context.labels]
    anchors = GroupAnchors(context.labels, centers, upper; value_limits=extrema(context.y))
    return positions, body_width, anchors
end
