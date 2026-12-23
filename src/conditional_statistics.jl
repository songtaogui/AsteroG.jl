"""
    ConditionalResult(groups, families, family_keys, compare)

Hold independent pairwise families for a dodged sample layout. `groups` retains
composite (category, dodge) keys, `families` contains `PairwiseResult` objects, and
`family_keys` identifies conditioning levels. `compare` records the compared role.
Each family applies its own correction; this does not jointly control errors across
all families. Normally obtain this through `sample_context` with explicit dodge roles.
"""
struct ConditionalResult <: AbstractStatResult
    groups::Vector
    families::Vector{PairwiseResult}
    family_keys::Vector
    compare::Symbol
end

function _conditional_stats(groups, values, dodge; test, alpha, compare, within)
    compare in (:groups, :dodge) || throw(ArgumentError("compare must be :groups or :dodge."))
    expected = compare == :groups ? :dodge : :groups
    within === Makie.automatic || within == expected || throw(ArgumentError("Use within=:$expected for compare=:$compare."))
    condition = compare == :groups ? dodge : groups
    comparison = compare == :groups ? groups : dodge
    family_keys = unique(condition)
    families = PairwiseResult[]
    for key in family_keys
        selected = isequal.(condition, Ref(key))
        family = compute_stats(comparison[selected], values[selected]; test, alpha)
        composite = compare == :groups ? [(group, key) for group in family.groups] : [(key, group) for group in family.groups]
        push!(families, PairwiseResult(composite, family.counts, family.method, family.alpha, family.backend))
    end
    return ConditionalResult(unique(collect(zip(groups, dodge))), families, collect(family_keys), compare)
end
