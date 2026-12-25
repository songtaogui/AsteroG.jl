function _correlation_analysis(spec::StatisticalLayer)
    mapped = _mapped_columns(spec.layer)
    length(mapped.positional) == 2 || throw(ArgumentError("Correlation requires mapping(:x, :y)."))
    any(key -> haskey(mapped.named, key), (:id, :dodge)) && throw(ArgumentError("Correlation uses aligned x-y rows, not id or dodge groups."))
    options = spec.mark.options
    allowed = (:test, :siglevel, :conflevel, :test_options, :dropmissing, :result)
    all(key -> key in allowed, keys(options)) || throw(ArgumentError("Correlation accepts test, siglevel, conflevel, test_options, dropmissing and result only."))
    isempty(mapped.partitions) && return compute_correlation(mapped.positional...; options...)
    identities, selections = _partition_indices(mapped.partitions, mapped.count)
    supplied = get(options, :result, nothing)
    supplied === nothing || supplied isa AnalysisCollection || throw(ArgumentError("Faceted correlation needs an AnalysisCollection, not a broadcast result."))
    results = map(identities, selections) do key, rows
        settings = merge(options, (; result=supplied === nothing ? nothing : supplied[key]))
        result = compute_correlation(mapped.positional[1][rows], mapped.positional[2][rows]; settings...)
        supplied === nothing || return result
        sample = _remap_result_rows(result.analysis, rows)
        CorrelationResult(result.x, result.y, rows[result.rows], sample)
    end
    return AnalysisCollection(identities, results; metadata=(; adjust_scope=:panel, kind=:correlation))
end

function AlgebraOfGraphics.to_entry(recipe::Type{<:SScatter}, layer::AlgebraOfGraphics.ProcessedLayer,
        categorical::AlgebraOfGraphics.Dictionary, continuous::AlgebraOfGraphics.Dictionary)
    entry = invoke(AlgebraOfGraphics.to_entry,
        Tuple{Any,AlgebraOfGraphics.ProcessedLayer,AlgebraOfGraphics.Dictionary,AlgebraOfGraphics.Dictionary}, recipe, layer, categorical, continuous)
    named = _entry_result!(copy(entry.named), layer, categorical, continuous)
    return AlgebraOfGraphics.Entry(recipe, entry.positional, named)
end
