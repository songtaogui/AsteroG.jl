"""
    AnalysisCollection

Keyed results of a faceted analysis or regression. Obtain this object from
`analysis(data(table) * mapping(...; col=:panel) * sigmark(...))` or `regmark`.
A declared partition returns a collection even when only one panel is observed.

# Fields
- `keys`: Named tuples identifying mapped panel roles, for example `(col="A",)`.
- `results`: One sample, conditional, or regression result for each key.
- `metadata`: Partition roles and the correction scope. Sample corrections are
  applied within each analysis family, never implicitly across panels.

# Access
Use `collection[(col="A",)]` to retrieve a panel result. `statistical_table`
exports all results with a `partition` column and `panel_col`, `panel_row`, or
other corresponding identity columns. Indexing never recomputes inference.

# Example
```julia
spec = data(table) * mapping(:sex, :mass; col=:species) * sigmark(test=:welch_t)
results = analysis(spec)
statistical_table(results)
```
"""
struct AnalysisCollection <: AbstractStatResult
    keys::Vector{NamedTuple}
    results::Vector{AbstractStatResult}
    metadata::NamedTuple
    function AnalysisCollection(keys, results; metadata=(;))
        length(keys) == length(results) > 0 || throw(ArgumentError("A result collection needs matching nonempty keys and results."))
        length(unique(keys)) == length(keys) || throw(ArgumentError("Partition keys must be unique."))
        new(collect(NamedTuple, keys), collect(AbstractStatResult, results), metadata)
    end
end

Base.length(result::AnalysisCollection) = length(result.results)
function Base.getindex(result::AnalysisCollection, key::NamedTuple)
    index = findfirst(isequal(key), result.keys)
    index === nothing && throw(KeyError(key))
    return result.results[index]
end
Base.show(io::IO, result::AnalysisCollection) = print(io, "AnalysisCollection(", length(result), " partitions)")
function Base.show(io::IO, ::MIME"text/plain", result::AnalysisCollection)
    println(io, "AnalysisCollection: ", length(result), " partitions")
    println(io, "  correction scope: ", get(result.metadata, :adjust_scope, :family))
    limit = get(io, :limit, false) ? min(length(result), 10) : length(result)
    for index in 1:limit
        println(io, "\nPartition ", result.keys[index])
        show(io, MIME"text/plain"(), result.results[index])
    end
    limit < length(result) && print(io, "\n… ", length(result) - limit, " more partitions")
end

function statistical_table(result::AnalysisCollection; component=:all)
    tables = map(result.keys, result.results) do key, family
        table = statistical_table(family; component)
        table.partition = fill(key, nrow(table))
        for role in keys(key)
            table[!, Symbol(:panel_, role)] = fill(key[role], nrow(table))
        end
        table
    end
    return vcat(tables...; cols=:union)
end

function _partition_indices(columns::NamedTuple, count::Int)
    count > 0 || throw(ArgumentError("No observations are available for analysis."))
    for (role, column) in pairs(columns)
        length(column) == count || throw(ArgumentError("Partition $role does not match the observation count."))
        any(ismissing, column) && throw(ArgumentError("Missing partition keys in $role; clean panel identifiers before analysis or drawing."))
    end
    identities = [NamedTuple{keys(columns)}(Tuple(column[index] for column in values(columns))) for index in 1:count]
    partition_keys = unique(identities)
    rows = [findall(isequal(key), identities) for key in partition_keys]
    return partition_keys, rows
end

function _aog_comparison_order(groups, options)
    if groups isa CategoricalArrays.AbstractCategoricalArray && CategoricalArrays.isordered(groups)
        return [key for key in CategoricalArrays.levels(groups) if key in groups]
    end
    get(options, :comparisons, nothing) === :adjacent &&
        throw(ArgumentError("Adjacent comparisons require order or ordered categorical groups; graphical sorting does not define an experimental order."))
    method = get(options, :test, nothing)
    if method isa Symbol && !(method in (:auto, :none)) && _test_adapter(method).kind === :trend
        throw(ArgumentError("Trend tests require order or ordered categorical groups; graphical sorting does not define an experimental order."))
    end
    try
        return sort(unique(groups))
    catch error
        error isa MethodError || rethrow()
        throw(ArgumentError("Specify order explicitly for comparison keys that cannot be sorted."))
    end
end

function _sample_inference(groups, values; dodge=nothing, compare=:groups,
        within=Makie.automatic, result=nothing, onesample=false, id=nothing, aog_order=false, kwargs...)
    dodged = dodge !== nothing && dodge !== Makie.automatic
    onesample && (dodged || id !== nothing) && throw(ArgumentError("Single-sample inference does not accept dodge or paired IDs."))
    if dodged
        dodge isa AbstractVector && length(dodge) == length(groups) || throw(ArgumentError("dodge must have one key per observation."))
        any(ismissing, dodge) && throw(ArgumentError("Missing dodge keys are not supported after preparation."))
        compare in (:groups, :dodge) || throw(ArgumentError("compare must be :groups or :dodge."))
        expected = compare == :groups ? :dodge : :groups
        within === Makie.automatic || within == expected || throw(ArgumentError("Use within=:$expected for compare=:$compare."))
    else
        compare == :groups && within === Makie.automatic || throw(ArgumentError("Conditional comparisons require a dodge mapping."))
    end
    if result !== nothing
        settings = (; id, kwargs...)
        _result_options(get(settings, :test, nothing), get(settings, :siglevel, nothing), result;
            Base.structdiff(settings, (; test=nothing, siglevel=nothing))...)
        if dodged
            result isa ConditionalResult && result.compare == compare || throw(ArgumentError("Conditional result roles do not match."))
            return _check_conditional_result(result, groups, values, dodge)
        end
        result isa AnalysisResult || throw(ArgumentError("An undodged analysis needs an AnalysisResult."))
        return _check_result(result, groups, values)
    end
    onesample && return compute_stats(values; kwargs...)
    options = (; kwargs...)
    if !dodged && aog_order && get(options, :order, nothing) === nothing
        options = merge(options, (; order=_aog_comparison_order(groups, options)))
    end
    return dodged ? _conditional_stats(groups, values, dodge; compare, within, id, aog_order, options...) :
        compute_stats(groups, values; id, options...)
end

function _analyze_partitioned_samples(groups, values, partitions;
        dodge=nothing, id=nothing, result=nothing, dropmissing=true, kwargs...)
    panel_keys, panel_rows = _partition_indices(partitions, length(values))
    partitioned = !isempty(partitions)
    if result isa AnalysisCollection
        partitioned || throw(ArgumentError("A partitioned result needs matching partition mappings."))
        Set(result.keys) == Set(panel_keys) || throw(ArgumentError("Result partition keys do not match the data."))
    elseif partitioned && result !== nothing
        throw(ArgumentError("Faceted analysis needs an AnalysisCollection, not one result broadcast to all panels."))
    end
    id === nothing || length(id) == length(values) || throw(ArgumentError("id must match the observation count."))
    output = AbstractStatResult[]
    for (key, rows) in zip(panel_keys, panel_rows)
        panel_groups = groups === nothing ? fill(:sample, length(rows)) : groups[rows]
        panel_values = values[rows]
        panel_dodge = dodge === nothing ? nothing : dodge[rows]
        panel_id = id === nothing ? nothing : id[rows]
        keep = _observation_mask(panel_groups, panel_values, panel_dodge, dropmissing, (panel_id,))
        any(keep) || throw(ArgumentError("Partition $key has no complete observations."))
        if groups !== nothing && dodge === nothing && length(unique(skipmissing(groups))) > 1 &&
                length(unique(panel_groups[keep])) < 2 && get(kwargs, :test, nothing) != :none
            throw(ArgumentError("Partition $key contains fewer than two comparison groups; it cannot be reinterpreted as a one-sample test."))
        end
        removed = count(!, keep)
        removed == 0 || @warn "Removed $removed observations containing missing values in partition $key."
        stored = result isa AnalysisCollection ? result[key] : result
        family = try
            _sample_inference(_nonmissing_rows(panel_groups, keep), _nonmissing_rows(panel_values, keep);
                dodge=panel_dodge === nothing ? nothing : _nonmissing_rows(panel_dodge, keep),
                id=panel_id === nothing ? nothing : _nonmissing_rows(panel_id, keep), result=stored,
                onesample=groups === nothing, aog_order=true, kwargs...)
        catch error
            error isa ArgumentError || rethrow()
            throw(ArgumentError("Partition $key: $(error.msg)"))
        end
        if stored === nothing
            family = _remap_result_rows(family, rows[keep]; report=(;
                original_count=length(rows), retained_rows=rows[keep], dropped_rows=rows[.!keep]))
        end
        push!(output, family)
    end
    result isa AnalysisCollection && return result
    return partitioned ? AnalysisCollection(panel_keys, output; metadata=(; adjust_scope=:family, roles=keys(partitions))) : only(output)
end
