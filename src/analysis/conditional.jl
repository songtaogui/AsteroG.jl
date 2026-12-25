"""
    ConditionalResult(groups, families, family_keys, compare)

Hold separately analyzed families for a dodged sample layout. `groups` retains
composite (category, dodge) keys, `families` contains `AnalysisResult` objects, and
`family_keys` identifies conditioning levels. `compare` records the compared role.
Each family applies its own correction; this does not jointly control errors across
all families. Normally obtain this through `sample_context` with explicit dodge roles.
"""
struct ConditionalResult <: AbstractStatResult
    groups::Vector
    families::Vector{AnalysisResult}
    family_keys::Vector
    compare::Symbol
end

function _check_conditional_result(result, groups, values, dodge)
    keys = collect(zip(groups, dodge))
    Set(keys) == Set(result.groups) || throw(ArgumentError("Conditional result keys do not match plot data."))
    for family in result.families
        selected = in.(keys, Ref(Set(family.groups)))
        _check_result(family, keys[selected], values[selected])
    end
    return result
end

function _conditional_stats(groups, values, dodge; compare, within, id=nothing, aog_order=false, kwargs...)
    compare in (:groups, :dodge) || throw(ArgumentError("compare must be :groups or :dodge."))
    expected = compare == :groups ? :dodge : :groups
    within === Makie.automatic || within == expected || throw(ArgumentError("Use within=:$expected for compare=:$compare."))
    condition = compare == :groups ? dodge : groups
    comparison = compare == :groups ? groups : dodge
    identities, selections = _partition_indices((; condition), length(values))
    family_keys = [key.condition for key in identities]
    families = AnalysisResult[]
    for (key, rows) in zip(family_keys, selections)
        selected = falses(length(values))
        selected[rows] .= true
        if length(unique(comparison)) > 1 && length(unique(comparison[selected])) < 2 && get(kwargs, :test, nothing) != :none
            throw(ArgumentError("Condition $key has fewer than two comparison groups."))
        end
        options = (; kwargs...)
        if aog_order && get(options, :order, nothing) === nothing
            options = merge(options, (; order=_aog_comparison_order(comparison[selected], options)))
        end
        family = compute_stats(comparison[selected], values[selected]; id=id === nothing ? nothing : id[selected], options...)
        family = _remap_result_rows(family, findall(selected))
        composite = compare == :groups ? [(group, key) for group in family.groups] : [(key, group) for group in family.groups]
        push!(families, _rekey_result(family, composite))
    end
    return ConditionalResult(unique(collect(zip(groups, dodge))), families, collect(family_keys), compare)
end

function Base.show(io::IO, ::MIME"text/plain", result::ConditionalResult)
    println(io, "ConditionalResult: compare=:", result.compare, ", ", length(result.families), " families")
    for (key, family) in zip(result.family_keys, result.families)
        println(io, "\nCondition: ", key)
        show(io, MIME"text/plain"(), family)
    end
end

function _remap_result_rows(result::ConditionalResult, rowmap; report=(;))
    return ConditionalResult(result.groups, [_remap_result_rows(family, rowmap) for family in result.families],
        result.family_keys, result.compare)
end
