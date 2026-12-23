# src/integration.jl

using AlgebraOfGraphics
using AlgebraOfGraphics: Layer, ProcessedLayer, mapping
using DataFrames
using Tables

function sigmark(; kwargs...)
    return SigMarkSpec(; kwargs...)
end

function Base.:*(layer::Layer, spec::SigMarkSpec)
    return apply_sigmark(layer, spec)
end

function _materialize_df(raw)
    df = if raw isa AbstractDataFrame
            raw
        elseif raw isa AlgebraOfGraphics.Columns
            # AoG Columns usually wrap DataFrameColumns; unwrap to the parent DataFrame.
            cols = getfield(raw, :columns)
            if cols isa DataFrames.DataFrameColumns
                parent(cols)
            else
                DataFrame(cols)
            end
        elseif Tables.istable(raw)
            DataFrame(raw)
        else
            throw(ArgumentError("Unsupported layer.data type: $(typeof(raw))"))
        end

    # Normalize column names to Symbol to match mapping_dict keys.
    # rename!(df, Symbol.(names(df)))
    return df
end


# Normalize AoG mapping payloads to real column symbols when possible.
function _normalize_mapping_value(v)
    if v isa Symbol
        return v
    elseif v isa AbstractString
        return Symbol(v)
    elseif v isa Pair
        last(v) isa AbstractString || throw(ArgumentError("Legacy sigmark supports only plain columns or string labels, not transformed mappings; use a statistical recipe such as SBoxPlot."))
        return _normalize_mapping_value(first(v))
    elseif hasproperty(v, :column)
        c = getproperty(v, :column)
        return c isa Symbol ? c : Symbol(c)
    else
        return v
    end
end

function extract_context(layer::Layer)
    any(key -> key in (:row, :col, :layout, :layout_x, :layout_y), keys(layer.named)) &&
        throw(ArgumentError("Legacy sigmark does not support facets; use a statistical recipe so each facet defines its own comparison family."))
    raw_df = hasproperty(layer, :data) ? getproperty(layer, :data) : nothing
    isnothing(raw_df) && error("AsteroG: Layer has no `data` field. Please provide a data-backed layer.")
    df = _materialize_df(raw_df)

    mapping_dict = Dict{Symbol,Any}()
    length(layer.positional) == 2 || throw(ArgumentError("Legacy sigmark requires two positional column mappings."))
    for (aesthetic, column) in zip((:x, :y), layer.positional)
        mapping_dict[aesthetic] = _normalize_mapping_value(column)
    end
    for (aesthetic, column) in pairs(layer.named)
        mapping_dict[aesthetic] = _normalize_mapping_value(column)
    end
    df_name_syms = Set(propertynames(df))
    for (aes, col) in mapping_dict
        col isa Symbol || throw(ArgumentError("Legacy sigmark requires plain column mappings; use a statistical recipe for transformations."))
        col in df_name_syms || throw(ArgumentError("AsteroG: Mapping for :$(aes) resolved to absent column :$(col)."))
    end

    return df, mapping_dict
end


function apply_sigmark(layer::Layer, spec::SigMarkSpec)
    # 1. Extract context
    df, mapping_dict = extract_context(layer)

    # 2. Run statistical inference from dispatch module
    stat_results = get_stats(df, spec, mapping_dict)

    # 3. Compute geometry coordinates
    geo_data = layout_marks(stat_results, layer, spec)

    # 4. Convert geometry to AOG layers and merge with original layer
    sig_layer = to_aog_layer(geo_data, spec)
    return layer + sig_layer
end

function to_aog_layer(geo::GeometryData, spec::SigMarkSpec)
    # Determine horizontal alignment
    # Brackets and CLD are usually centered, Overall follows spec
    h_align = if get(geo.extra, :overall, false)
        spec.overall_align # Uses :left, :center, or :right from spec
    else
        :center
    end
    
    text_align = (h_align, :bottom)
    
    if geo.geom_type == :text || geo.geom_type == :bracket
        main_text = data((x = geo.x, y = geo.y)) *
                    mapping(:x, :y) *
                    visual(Text,
                            text = geo.labels,
                            align = text_align,
                            fontsize = spec.label_size,
                            color = spec.color)
        
        limit_y = get(geo.extra, :limit_push, isempty(geo.y) ? 0.0 : maximum(geo.y))
        padding_layer = data((x = isempty(geo.x) ? [1.0] : [geo.x[1]], y = [limit_y])) *
                        mapping(:x, :y) *
                        visual(Scatter, markersize = 0, color = (:white, 0.0))

        if geo.geom_type == :text
            return main_text + padding_layer
        else
            x_line = Float64[]
            y_line = Float64[]
            for seg in geo.segments
                for p in seg
                    push!(x_line, Float64(p[1]))
                    push!(y_line, Float64(p[2]))
                end
                push!(x_line, NaN) # Break line
                push!(y_line, NaN)
            end

            line_layer = data((x = x_line, y = y_line)) *
                         mapping(:x, :y) *
                         visual(Lines, color = spec.color, linewidth = spec.line_width)
            
            return line_layer + main_text + padding_layer
        end
    else
        return Layer()
    end
end
