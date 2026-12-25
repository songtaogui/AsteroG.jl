const OBSERVATION_ATTRIBUTES = (:color, :swarm_color, :markersize, :strokecolor, :strokewidth)

function _nonmissing_rows(values, keep)
    selected = values[keep]
    selected isa CategoricalArrays.AbstractCategoricalArray && return selected
    return any(ismissing, selected) ? selected : collect(skipmissing(selected))
end

function _observation_mask(groups, values, dodge, drop, attributes)
    drop isa Bool || throw(ArgumentError("dropmissing must be Bool."))
    length(groups) == length(values) || throw(ArgumentError("groups and values must have equal lengths."))
    keep = .!ismissing.(groups) .& .!ismissing.(values)
    if dodge !== Makie.automatic && dodge !== nothing
        dodge isa AbstractVector && length(dodge) == length(keep) || throw(ArgumentError("dodge must have one key per observation."))
        keep .&= .!ismissing.(dodge)
    end
    for attribute in attributes
        if attribute isa AbstractVector
            length(attribute) == length(keep) || throw(ArgumentError("Per-observation attributes must match the original observation count."))
            keep .&= .!ismissing.(attribute)
        elseif ismissing(attribute)
            throw(ArgumentError("A scalar appearance attribute cannot be missing."))
        end
    end
    !drop && !all(keep) && throw(ArgumentError("Missing observations found; use dropmissing=true or clean the input explicitly."))
    return keep
end

function _filtered_attribute(attribute, keep)
    attribute isa AbstractVector || return attribute
    length(attribute) == length(keep) || throw(ArgumentError("Per-observation attributes must match the original observation count."))
    return _nonmissing_rows(attribute, keep)
end

"""
    mapclean(args...; kwargs...)

Create an AoG mapping followed by synchronized removal of missing mapped values.

# Arguments
Selectors and named aesthetics follow `mapping`, including labels, transformations,
color, dodge, and facets. Use a long-form table or aligned direct vectors, not
wide or pregrouped data.

# Behavior
Mapping functions execute **before** cleaning and must accept their inputs.
Missing categorical groups/facets are removed. Missing positional or row-aligned
named values remove that observation from all channels. Element types are narrowed;
`NaN` and infinity are not removed. Empty groups are omitted; wholly empty output
raises `ArgumentError`. A warning summarizes removed mapped records. Place this
operation before analyses such as `statbubble` or `density`.

# Returns
An ordinary AoG layer. The original table is unchanged. Additional mappings in the
same layer are also cleaned. Different layers may retain different observations.

# Example
```julia
using AsteroG, AlgebraOfGraphics, CairoMakie, DataFrames
table = DataFrame(group=repeat(["A", "B"], inner=4),
    value=Union{Missing,Float64}[1, 2, missing, 3, 5, 6, 7, 6])
draw(data(table) * mapclean(:group, :value, color=:group) *
    visual(SViolin; posthoc=:tamhane))
```
"""
function mapclean(args...; kwargs...)
    cleaner = AlgebraOfGraphics.transformation() do input
        dimensions = AlgebraOfGraphics.shape(input)
        length(dimensions) <= 1 || throw(ArgumentError("mapclean supports long-form mappings, not wide or pregrouped arrays."))
        groups = AlgebraOfGraphics.ProcessedLayer[]
        removed = 0
        total = 0
        for index in CartesianIndices(dimensions)
            group = AlgebraOfGraphics.slice(input, index)
            isempty(group.positional) && throw(ArgumentError("mapclean needs positional observation mappings."))
            observations = length(first(group.positional))
            all(column -> column isa AbstractVector && length(column) == observations &&
                !any(value -> value isa AbstractArray, column), group.positional) ||
                throw(ArgumentError("mapclean needs aligned, nonnested observation vectors."))
            total += observations
            keep = trues(observations)
            any(ismissing, values(group.primary)) && (keep .= false)
            for column in group.positional
                keep .&= .!ismissing.(column)
            end
            for column in values(group.named)
                if column isa AbstractVector
                    length(column) == observations || throw(ArgumentError("Mapped vectors must have equal lengths."))
                    keep .&= .!ismissing.(column)
                elseif ismissing(column)
                    keep .= false
                end
            end
            removed += count(!, keep)
            any(keep) || continue
            positional = map(column -> _nonmissing_rows(column, keep), group.positional)
            named = map(column -> column isa AbstractVector ? _nonmissing_rows(column, keep) : column, group.named)
            push!(groups, AlgebraOfGraphics.ProcessedLayer(group; positional, named))
        end
        isempty(groups) && throw(ArgumentError("No mapped observations remain after removing missing values."))
        removed > 0 && @warn "mapclean removed $removed of $total mapped observations containing missing values."
        positional = [[group.positional[index] for group in groups] for index in eachindex(first(groups).positional)]
        regroup(field) = AlgebraOfGraphics.dictionary([key => [getproperty(group, field)[key] for group in groups]
            for key in keys(getproperty(first(groups), field))])
        return AlgebraOfGraphics.ProcessedLayer(input; positional, primary=regroup(:primary), named=regroup(:named), labels=regroup(:labels))
    end
    return AlgebraOfGraphics.mapping(args...; kwargs...) * cleaner
end
