# src/geometry.jl

using Statistics
using DataFrames
using AlgebraOfGraphics
using GeometryBasics # For Point2f

"""
    layout_marks(res::StatResult, layer::Layer, spec::SigMarkSpec) -> GeometryData

Main entry point for coordinate calculation. It dispatches to specific layout 
functions based on the `display_type` defined in the specification.
"""
function layout_marks(res::StatResult, layer::Layer, spec::SigMarkSpec)
    df, mapping_dict = extract_context(layer)

    if spec.display_type == Bracket
        return layout_brackets(res, df, mapping_dict, spec)
    elseif spec.display_type == CLD
        return layout_cld(res, df, mapping_dict, spec)
    elseif spec.display_type == AnnotationOnly
        return layout_overall_annotation(res, df, mapping_dict, spec)
    elseif spec.display_type == Cell
        return layout_cell_annotation(res, df, mapping_dict, spec)
    else
        error("Unsupported display_type: $(spec.display_type)")
    end
end

"""
    layout_brackets(res, df, mapping_dict, spec) -> GeometryData

Calculates coordinates for comparison brackets and their associated stars/labels.
Includes a basic stacking algorithm to prevent bracket overlapping.
"""
function layout_brackets(res::StatResult, df::DataFrame, mapping_dict::Dict, spec::SigMarkSpec)
    isnothing(res.comparison_pairs) && return GeometryData([], [], [], :bracket, nothing, Dict{Symbol, Any}())

    haskey(mapping_dict, :x) || error("AsteroG: Bracket layout requires :x mapping.")
    haskey(mapping_dict, :y) || error("AsteroG: Bracket layout requires :y mapping.")

    x_col = mapping_dict[:x]
    y_col = mapping_dict[:y]

    labels_hint = get(res.extra, :group_labels, nothing)
    unique_groups = if labels_hint isa AbstractVector && !isempty(labels_hint)
        collect(labels_hint)
    else
        unique(df[!, x_col])
    end
    
    n_groups = length(unique_groups)
    group_to_x = Dict(grp => i for (i, grp) in enumerate(unique_groups))
    group_to_x_str = Dict(string(grp) => i for (i, grp) in enumerate(unique_groups))

    y_vals = Float64.(df[!, y_col])
    global_y_max = maximum(y_vals)
    global_y_min = minimum(y_vals)
    y_span = max(global_y_max - global_y_min, eps(Float64))
    
    # --- Heuristic: Convert label_size (pts) to data units ---
    # Assume 100 pts is roughly 25% of the y_span for a typical plot
    text_height_data = (spec.label_size / 72.0) * (y_span * 0.15) 
    bracket_gap = y_span * 0.01  # Small gap between bracket and text
    step_margin = y_span * spec.offset # Base margin from data

    # Initialize "Skyline": the current max Y at each X-index
    # We use n_groups * 2 to represent mid-points as well
    skyline = fill(global_y_max, n_groups)
    for grp in unique_groups
        idx = group_to_x[grp]
        grp_data = df[string.(df[!, x_col]) .== string(grp), y_col]
        if !isempty(grp_data)
            skyline[idx] = maximum(Float64.(grp_data))
        end
    end

    x_centers = Float64[]
    y_centers = Float64[]
    labels = String[]
    all_segments = Vector{Point2f}[]
    star_list = string.(get(res.annotations, :stars, String[]))

    # Pre-process intervals
    intervals = []
    for (i, pair) in enumerate(res.comparison_pairs)
        g1, g2 = pair[1], pair[2]
        x1i = get(group_to_x, g1, get(group_to_x_str, string(g1), 0))
        x2i = get(group_to_x, g2, get(group_to_x_str, string(g2), 0))
        (x1i == 0 || x2i == 0) && continue

        x_min, x_max = min(x1i, x2i), max(x1i, x2i)
        label = i <= length(star_list) ? star_list[i] : ""
        push!(intervals, (x_min=x_min, x_max=x_max, label=label, x1=Float64(x1i), x2=Float64(x2i)))
    end

    # Sort intervals by width to keep shorter brackets lower
    sort!(intervals, by = x -> (x.x_max - x.x_min))

    for item in intervals
        # Find the max skyline value in the range [x_min, x_max]
        current_max_y = maximum(skyline[item.x_min:item.x_max])
        
        # Calculate bracket Y (the horizontal line)
        # It must be higher than anything currently in its path
        y_bracket = current_max_y + step_margin
        
        # Calculate where the text will sit (just above the bracket)
        y_text = y_bracket + bracket_gap
        
        # Update skyline for this range: 
        # New height = bracket height + text height + a bit of padding
        new_occupied_y = y_text + text_height_data
        for j in item.x_min:item.x_max
            skyline[j] = new_occupied_y
        end

        # Draw bracket
        tick_height = y_span * 0.02
        push!(all_segments, [
            Point2f(item.x1, y_bracket - tick_height),
            Point2f(item.x1, y_bracket),
            Point2f(item.x2, y_bracket),
            Point2f(item.x2, y_bracket - tick_height)
        ])

        push!(x_centers, (item.x1 + item.x2) / 2)
        push!(y_centers, y_text)
        push!(labels, item.label)
    end

    # Add a hidden point for padding at the very top to prevent clipping
    final_max = maximum(skyline)
    extra_data = Dict{Symbol, Any}(:limit_push => final_max + text_height_data)

    return GeometryData(x_centers, y_centers, labels, :bracket, all_segments, extra_data)
end

"""
    layout_cld(res, df, mapping_dict, spec) -> GeometryData

Calculates coordinates for Compact Letter Display (CLD). 
Letters are placed above each group's maximum value.
"""
function layout_cld(res::StatResult, df::DataFrame, mapping_dict::Dict, spec::SigMarkSpec)
    haskey(mapping_dict, :x) || error("AsteroG: CLD layout requires :x mapping.")
    haskey(mapping_dict, :y) || error("AsteroG: CLD layout requires :y mapping.")

    x_col = mapping_dict[:x]
    y_col = mapping_dict[:y]

    unique_groups = unique(df[!, x_col])
    all_y = Float64.(df[!, y_col])
    y_span = maximum(all_y) - minimum(all_y)
    
    # Estimate text height
    text_height_data = (spec.label_size / 72.0) * (y_span * 0.15)
    cld_any = get(res.annotations, :cld, Dict{String, String}())

    x_coords = Float64[]
    y_coords = Float64[]
    labels = String[]

    for (i, grp) in enumerate(unique_groups)
        letter = ""
        if cld_any isa AbstractDict
            letter = string(get(cld_any, string(grp), get(cld_any, Symbol(string(grp)), get(cld_any, grp, ""))))
        end

        if letter != ""
            group_data = df[df[!, x_col] .== grp, y_col]
            y_max = isempty(group_data) ? maximum(all_y) : maximum(Float64.(group_data))

            push!(x_coords, Float64(i))
            push!(y_coords, y_max + y_span * spec.offset)
            push!(labels, letter)
        end
    end
    
    max_y = isempty(y_coords) ? maximum(all_y) : maximum(y_coords)
    return GeometryData(x_coords, y_coords, labels, :text, nothing, Dict{Symbol, Any}(:limit_push => max_y + text_height_data))
end

"""
    layout_overall_annotation(res, df, mapping_dict, spec) -> GeometryData

Calculates position for a single overall test result (e.g., "p < 0.001").
Usually placed in the top-right or top-left corner.
"""
function layout_overall_annotation(res::StatResult, df::DataFrame, mapping_dict::Dict, spec::SigMarkSpec)
    haskey(mapping_dict, :x) || error("AsteroG: Overall annotation requires :x mapping.")
    haskey(mapping_dict, :y) || error("AsteroG: Overall annotation requires :y mapping.")

    y_col = mapping_dict[:y]
    x_col = mapping_dict[:x]

    x_groups = unique(df[!, x_col])
    # x_pos = length(x_groups)
    x_max = length(x_groups)
    x_min = 1
    x_pos = spec.overall_align == :left ? x_min :
            spec.overall_align == :right ? x_max :
            median(x_min:x_max)
    y_vals = Float64.(df[!, y_col])
    y_max = maximum(y_vals)
    y_span = y_max - minimum(y_vals)
    text_height_data = (spec.label_size / 72.0) * (y_span * 0.15)
    y_pos = y_max + y_span * 0.08

    label = ""
    if get(res.extra, :grouped, false)
        sub_results = get(res.extra, :subgroup_results, StatResult[])
        sub_keys = get(res.extra, :subgroup_keys, Any[])
        chunks = String[]
        for i in eachindex(sub_results)
            r = sub_results[i]
            k = i <= length(sub_keys) ? sub_keys[i] : "(unknown)"
            pv = r.pvalue isa AbstractVector ? (isempty(r.pvalue) ? NaN : first(r.pvalue)) : r.pvalue
            
            # Format p-value string
            p_str = format_pvalue(pv)
            p_prefix = startswith(p_str, "<") ? "p" : "p="
            
            stars_list = get(r.annotations, :stars, String[])
            st = isempty(stars_list) ? "" : first(stars_list)
            
            push!(chunks, "$(k): $(p_prefix)$(p_str) $(st)")
        end
        label = "$(res.test_name): " * join(chunks, " | ")
    else
        # Handle single or multiple p-values
        p_vals = res.pvalue isa AbstractVector ? res.pvalue : [res.pvalue]
        stars_list = get(res.annotations, :stars, String[])
        
        formatted_parts = String[]
        for i in eachindex(p_vals)
            p_str = format_pvalue(p_vals[i])
            p_prefix = startswith(p_str, "<") ? "p" : "p="
            st = i <= length(stars_list) ? stars_list[i] : ""
            # Combine p-value and stars with a comma if stars exist
            combined = isempty(st) || st == "ns" ? "$(p_prefix)$(p_str)" : "$(p_prefix)$(p_str), $(st)"
            push!(formatted_parts, combined)
        end
        
        p_label = join(formatted_parts, "; ")
        label = strip("$(res.test_name): $(p_label)")
    end

    return GeometryData(
        [Float64(x_pos)], [y_pos], [label], :text, nothing, 
        Dict{Symbol, Any}(:overall => true, :limit_push => y_pos + text_height_data)
    )
end

function layout_cell_annotation(res::StatResult, df::DataFrame, mapping_dict::Dict, spec::SigMarkSpec)
    haskey(mapping_dict, :x) || error("AsteroG: Cell annotation requires :x mapping.")
    haskey(mapping_dict, :y) || error("AsteroG: Cell annotation requires :y mapping.")

    payload = res.cell_payload
    isnothing(payload) && return GeometryData(Float64[], Float64[], String[], :text, nothing, Dict{Symbol, Any}())
    nrow(payload) == 0 && return GeometryData(Float64[], Float64[], String[], :text, nothing, Dict{Symbol, Any}())

    x_col = mapping_dict[:x]
    y_col = mapping_dict[:y]

    unique_groups = unique(df[!, x_col])
    group_to_x = Dict(grp => i for (i, grp) in enumerate(unique_groups))

    y_vals = Float64.(df[!, y_col])
    global_y_max = maximum(y_vals)
    global_y_min = minimum(y_vals)
    y_span = max(global_y_max - global_y_min, eps(Float64))
    y_offset = max(y_span * spec.offset, eps(Float64))

    x_coords = Float64[]
    y_coords = Float64[]
    labels = String[]

    # Flexible schema adaptation for p-value column names.
    p_col = if :p_value in names(payload)
        :p_value
    elseif :p in names(payload)
        :p
    elseif :adj_p in names(payload)
        :adj_p
    else
        nothing
    end

    if :row_label in names(payload) && :col_label in names(payload) && !isnothing(p_col)
        for grp in unique_groups
            group_rows = payload[string.(payload[!, :row_label]) .== string(grp), :]
            nrow(group_rows) == 0 && continue

            sig_rows = group_rows[Float64.(group_rows[!, p_col]) .<= spec.alpha, :]
            nrow(sig_rows) == 0 && continue

            txt = join(
                ["$(r.col_label):$(p_to_stars(Float64(r[p_col]), spec.show_ns)) (p=$(format_pvalue(Float64(r[p_col]))))" for r in eachrow(sig_rows)],
                ", "
            )
            local_data = df[df[!, x_col] .== grp, y_col]
            local_max = isempty(local_data) ? global_y_max : maximum(Float64.(local_data))

            push!(x_coords, Float64(group_to_x[grp]))
            push!(y_coords, local_max + y_offset)
            push!(labels, txt)
        end
    else
        x_mid = Float64(length(unique_groups) + 1) / 2
        push!(x_coords, x_mid)
        push!(y_coords, global_y_max + y_offset)
        push!(labels, "Cell analysis completed")
    end

    return GeometryData(x_coords, y_coords, labels, :text, nothing, Dict{Symbol, Any}())
end
