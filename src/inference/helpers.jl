# src/inference/helpers.jl

# using DataFrames
# using Statistics

"""
    _is_valid_value(x)

Return `true` if a value is valid for inference.

Invalid values include `missing`, `nothing`, and `NaN`.
"""
@inline function _is_valid_value(x)
    ismissing(x) && return false
    isnothing(x) && return false
    x isa Number && isnan(x) && return false
    return true
end

"""
    _resolve_col(mapping_val)

Resolve an AlgebraOfGraphics mapping value to a `Symbol` column name.
"""
function _resolve_col(mapping_val)
    if mapping_val isa Symbol
        return mapping_val
    elseif mapping_val isa AbstractString
        return Symbol(mapping_val)
    elseif mapping_val isa Pair
        return _resolve_col(first(mapping_val))
    elseif hasproperty(mapping_val, :column)
        return Symbol(getproperty(mapping_val, :column))
    else
        error("AsteroG: Unsupported mapping value type $(typeof(mapping_val)). Please use Symbol/String/Pair or a mapping object with `.column`.")
    end
end


"""
    _get_clean_data(col)

Return cleaned values from a vector using `_is_valid_value`.
"""
function _get_clean_data(col::AbstractVector)
    cleaned = [x for x in col if _is_valid_value(x)]
    if isempty(cleaned)
        return Float64[]
    end
    if !all(x -> x isa Number, cleaned)
        error("AsteroG: One-sample tests require numeric data after removing missing/invalid values.")
    end
    return Float64.(cleaned)
end

"""
    _extract_groups(df, dv, iv)

Extract grouped numeric vectors by `iv`, aligned with valid `(dv, iv)` rows.
Group order is sorted by group key.
"""
function _extract_groups(df::AbstractDataFrame, dv::Symbol, iv::Symbol)
    valid_mask = _is_valid_value.(df[!, dv]) .& _is_valid_value.(df[!, iv])
    clean_df = df[valid_mask, :]

    if nrow(clean_df) == 0
        return Vector{Vector{Float64}}()
    end

    unique_groups = sort(unique(clean_df[!, iv]))
    result = Vector{Vector{Float64}}()

    for grp in unique_groups
        vals = clean_df[clean_df[!, iv] .== grp, dv]
        # Validate numeric DV explicitly to provide readable errors.
        if !all(x -> x isa Number, vals)
            error("AsteroG: Dependent variable :$dv must be numeric for method requiring numeric data.")
        end
        push!(result, Float64.(vals))
    end

    return result
end


"""
    _get_group_labels(df, iv, dv=nothing)

Return sorted string labels of groups in `iv`.
If `dv` is provided, labels are computed on rows valid for both `(dv, iv)`.
"""
function _get_group_labels(df::AbstractDataFrame, iv::Symbol, dv::Union{Symbol, Nothing}=nothing)
    valid_mask = isnothing(dv) ? _is_valid_value.(df[!, iv]) :
                                 (_is_valid_value.(df[!, iv]) .& _is_valid_value.(df[!, dv]))

    clean_iv_data = df[valid_mask, iv]
    sorted_vals = sort(unique(clean_iv_data))
    return String[string(v) for v in sorted_vals]
end


"""
    _build_contingency_table(df, row_col, col_col)

Build an `Int` contingency matrix from two categorical columns.
Rows and columns are sorted by category value.
"""
function _build_contingency_table(df::AbstractDataFrame, row_col::Symbol, col_col::Symbol)
    valid_mask = _is_valid_value.(df[!, row_col]) .& _is_valid_value.(df[!, col_col])
    clean_df = df[valid_mask, :]

    if nrow(clean_df) == 0
        return Matrix{Int}(undef, 0, 0)
    end

    rows = sort(unique(clean_df[!, row_col]))
    cols = sort(unique(clean_df[!, col_col]))

    row_map = Dict(r => i for (i, r) in enumerate(rows))
    col_map = Dict(c => i for (i, c) in enumerate(cols))

    mat = zeros(Int, length(rows), length(cols))

    for row in eachrow(clean_df)
        r_idx = row_map[row[row_col]]
        c_idx = col_map[row[col_col]]
        mat[r_idx, c_idx] += 1
    end

    return mat
end

"""
    _extract_group_cols(spec, mapping_dict)

Collect explicit and implicit grouping columns from `SigMarkSpec` and AOG mapping.
"""
function _extract_group_cols(spec, mapping_dict::Dict{Symbol, <:Any})
    group_cols = Symbol[]

    if !isnothing(spec.groupby)
        if spec.groupby isa Symbol
            push!(group_cols, spec.groupby)
        elseif spec.groupby isa AbstractVector
            append!(group_cols, [_resolve_col(v) for v in spec.groupby])
        else
            push!(group_cols, _resolve_col(spec.groupby))
        end
    end

    # Include common facet/group aesthetics that split statistical context.
    for facet_key in [:layout_x, :layout_y, :row, :col]
        if haskey(mapping_dict, facet_key)
            push!(group_cols, _resolve_col(mapping_dict[facet_key]))
        end
    end

    return unique(group_cols)
end
