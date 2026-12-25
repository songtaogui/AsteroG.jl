function _mapped_vector(value, role)
    value isa AbstractArray && ndims(value) == 0 && only(value) isa AbstractVector ||
        throw(ArgumentError("$role requires a single long-form column; wide and pregrouped mappings are not supported."))
    column = only(value)
    any(entry -> entry isa AbstractArray, column) && throw(ArgumentError("Nested observation vectors are not supported for $role."))
    return _statistical_keys(column)
end

_statistical_keys(column::CategoricalArrays.AbstractCategoricalArray) = column
_statistical_keys(column) = AlgebraOfGraphics.unwrap.(column)

function _mapped_columns(layer)
    layer.data === AlgebraOfGraphics.Pregrouped() && throw(ArgumentError("Pregrouped input is not supported for statistical exploration."))
    haskey(layer.named, :group) && throw(ArgumentError("The graphical group mapping is ambiguous for inference; use a positional comparison, dodge, or id mapping."))
    mapped = AlgebraOfGraphics.process_mappings(layer)
    positional = [_mapped_vector(value, index) for (index, value) in enumerate(mapped.positional)]
    named = Dict(key => _mapped_vector(value, key) for (key, value) in pairs(merge(mapped.primary, mapped.named)))
    count = isempty(positional) ? (isempty(named) ? 0 : length(first(values(named)))) : length(first(positional))
    all(column -> length(column) == count, positional) && all(column -> length(column) == count, values(named)) ||
        throw(ArgumentError("All mapped columns must have the same observation count."))
    roles = Tuple(role for role in (:row, :col, :layout) if haskey(named, role))
    partitions = NamedTuple{roles}(Tuple(named[role] for role in roles))
    return (; positional, named, partitions, count, primary=Tuple(keys(mapped.primary)))
end

function _entry_partition(layer, categorical, continuous; univariate=false)
    roles = Tuple(role for role in (:row, :col, :layout, :color) if
        haskey(layer.primary, role) && (role != :color || univariate))
    identities = map(roles) do role
        value = layer.primary[role]
        identity = value isa AbstractVector ? only(unique(value)) : value
        if role != :color
            aesthetic = AlgebraOfGraphics.hardcoded_mapping(role)
            scale = AlgebraOfGraphics.get_scale(role, aesthetic, layer.scale_mapping, categorical, continuous)
            if scale !== nothing
                index = findfirst(isequal(identity), AlgebraOfGraphics.plotvalues(scale))
                index === nothing && throw(ArgumentError("Cannot recover the original $role panel identity."))
                identity = AlgebraOfGraphics.datavalues(scale)[index]
            end
        end
        AlgebraOfGraphics.unwrap(identity)
    end
    key = NamedTuple{roles}(identities)
    any(ismissing, values(key)) && throw(ArgumentError("Missing panel identifiers must be cleaned before plotting."))
    return key
end

function _entry_result!(named, layer, categorical, continuous; univariate=false)
    result = get(named, :result, nothing)
    key = _entry_partition(layer, categorical, continuous; univariate)
    if result isa AnalysisCollection
        haskey_result = key in result.keys
        haskey_result || throw(ArgumentError("No precomputed result for partition $key."))
        named[:result] = result[key]
    elseif !isempty(key) && result !== nothing
        throw(ArgumentError("Faceted plotting requires an AnalysisCollection; a single result cannot be broadcast to panels."))
    end
    return named
end
