"""
    analysis_attributes()

Splat into a Makie `@recipe` block to inherit the shared statistics, annotation,
orientation, and visibility attributes. Body-specific attributes stay in the recipe.

Returns documented Makie attributes, not a computed result. The recipe must call
`prepare_statistics!`, draw its body from the prepared positions, and then call
`draw_statmarks!`. The attributes include exclusive `test`/`result`, comparison
roles (`compare`, `within`, `dodge`), presentation (`marks`, `show_ns`, `label_format`),
and mark styling/spacing. Use `sample_body_attributes` for compatible native styling.
"""
function analysis_attributes()
    return Makie.@DocumentedAttributes begin
        "Explicit independent-sample test configuration; mutually exclusive with result."
        test = nothing
        "Significance threshold; nothing uses 0.05 or the supplied result."
        siglevel = nothing
        posthoc = nothing
        comparisons = nothing
        adjust = nothing
        conflevel = nothing
        alternative = nothing
        null = nothing
        paired = nothing
        id = nothing
        order = nothing
        reference = nothing
        test_options = nothing
    end
end

"""
    statistical_attributes(; kind=:samples)

Return the shared Makie attribute declarations for a grouped statistical recipe.
Splat these alongside `sample_body_attributes`, call `prepare_statistics!`, draw
the body from prepared observations, then call `draw_statmarks!`. Primary tests,
post-hoc methods, comparison families and significance levels use the same
`compute_stats` pipeline as independent computation. Use `kind=:onesample` for
single-sample attributes or `kind=:cells` for keyed count-table attributes.
Pass the same kind to preparation and annotation helpers. Display-only changes never
select a new test. See `compute_stats` for statistical keywords and defaults.
"""
function statistical_attributes(; kind=:samples)
    kind == :onesample && return _onesample_attributes()
    kind == :cells && return cell_attributes()
    kind == :samples || throw(ArgumentError("Unsupported statistical input kind: $kind."))
    return Makie.@DocumentedAttributes begin
        "Original statistical group keys supplied by the AoG sigmark bridge; normally leave unset."
        statistical_groups = nothing
        "Original dodge identities, separate from the numerical dodge positions."
        statistical_dodge = nothing
        "Use deterministic comparison order for AoG mappings, independently of color grouping."
        statistical_aog = false
        analysis_attributes()...
        "Remove missing observations and aligned attributes before inference and drawing."
        dropmissing = true
        "Precomputed AnalysisResult; the caller owns its data provenance."
        result = nothing
        "Comparison role: :groups (categories) or :dodge."
        compare = :groups
        "Conditioning role; automatic selects the other role when dodged."
        within = Makie.automatic
        "One dodge/group key per observation."
        dodge = Makie.automatic
        n_dodge = Makie.automatic
        dodge_gap = 0.03
        gap = 0.2
        width = 0.6
        "Native Makie.Bracket attributes, e.g. (style=:curly, width=12, font=:bold)."
        bracket = (;)
        "Reserve data-limit space for measured annotation glyphs. Explicit axis limits still take precedence."
        mark_autolimits = true
        "Extra clearance in pixels for automatic annotation limits."
        mark_padding = 8.0
        "Statistical presentation: :bracket or :cld."
        marks = :auto
        "Overall report density; bracket formatting remains controlled by label_format."
        report = :compact
        "Display retained counts, including complete pairs for paired inference."
        show_n = true
        n_position = (0.02, 0.98)
        n_size = 13
        "Show pairwise comparisons not rejected by the selected test."
        show_ns = true
        "Bracket label format: :stars or :pvalue."
        label_format = :stars
        "Annotation spacing as a fraction of the response extent."
        mark_gap = 0.08
        "Annotation line and text color."
        mark_color = :black
        "Annotation text size."
        mark_size = 16
        "Annotation line width."
        mark_linewidth = 1.5
        "Orientation shared by body and annotations: :vertical or :horizontal."
        orientation = :vertical
        "Visibility shared by body and annotations."
        visible = true
    end
end

"""
    statistical_recipe_attributes()

Return the shared Makie attributes required by a custom statistical recipe.
Use `statistical_attributes()...` in the recipe declaration, then call
`prepare_statistics!` and `draw_statmarks!` from `Makie.plot!`. This protocol
automatically makes the recipe compatible with `statistical_results(plot)`.
"""
statistical_recipe_attributes(; kwargs...) = statistical_attributes(; kwargs...)

const MANAGED_SAMPLE_ATTRIBUTES = (:width, :gap, :dodge, :n_dodge, :dodge_gap, :orientation, :weights, :space, :model, :transformation)

const ANALYSIS_ATTRIBUTES = (:test, :siglevel, :posthoc, :comparisons, :adjust,
    :conflevel, :alternative, :null, :paired, :id, :order, :reference, :test_options)

"""
    sample_body_attributes(body_type)

Return documented native Makie body attributes, excluding fields managed by the
statistical protocol: width, gap, dodge configuration, orientation, weights, space,
model, and transformation. Use this inside a custom recipe declaration, alongside
`statistical_attributes()...`, to inherit styling without conflicting geometry.

`body_type` is a Makie plot type such as `Makie.BoxPlot`. Pair this helper with
`sample_body_options` when drawing the native child plot.
"""
sample_body_attributes(body_type) = body_attributes(body_type; exclude=MANAGED_SAMPLE_ATTRIBUTES)

"""
    sample_body_options(plot, body_type)

Return native body keyword options as reactive nodes from a statistical parent
plot. The same protocol-managed fields excluded by `sample_body_attributes` are
omitted here; pass computed width, positions, and orientation explicitly.

Use the result as `sample_body_options(plot, Makie.BoxPlot)...` when constructing
the child body. Unlike snapshots obtained by unwrapping attributes, these forwarded
nodes retain style updates without recomputing statistical results.
"""
function sample_body_options(plot, body_type)
    options = body_options(plot, body_type; exclude=MANAGED_SAMPLE_ATTRIBUTES)
    for attribute in OBSERVATION_ATTRIBUTES
        cleaned = Symbol(:clean_, attribute)
        haskey(options, attribute) && hasproperty(plot, cleaned) && (options[attribute] = plot[cleaned])
    end
    return options
end

"""
    prepare_statistics!(plot; kind=:samples, groups=:groups, values=:values)

Register the shared reactive pipeline. Input node names can be overridden for
recipes with different argument names. Outputs are `stat_context::SampleContext`,
`sample_positions`, `sample_values`, and `stat_anchors::GroupAnchors`. The recipe
body must use these positions (or supply matching custom anchors).
"""
function prepare_statistics!(plot; kind=:samples, groups::Symbol=:groups, values::Symbol=:values)
    kind == :onesample && return _prepare_univariate_statistics!(plot; values)
    kind == :cells && return prepare_cells!(plot)
    kind == :samples || throw(ArgumentError("Unsupported statistical input kind: $kind."))
    attributes = filter(attribute -> hasproperty(plot, attribute), collect(OBSERVATION_ATTRIBUTES))
    Makie.map!(plot, [groups, values, :dodge, :dropmissing, :id, attributes...], :sample_keep) do group_values, observations, dodge, drop, id, appearance...
        _observation_mask(group_values, observations, dodge, drop, (id, appearance...))
    end
    for attribute in attributes
        Makie.map!(_filtered_attribute, plot, [attribute, :sample_keep], Symbol(:clean_, attribute))
    end
    previous = Ref{Any}(nothing)
    cached = Ref{Any}(nothing)
    Makie.map!(plot, [groups, values, :statistical_groups, :statistical_dodge, :statistical_aog, :sample_keep, :result, :dodge, :compare, :within, ANALYSIS_ATTRIBUTES...], :stat_context) do group_values, observations, statistical_groups, statistical_dodge, aog_order, keep, result, dodge, compare, within, analysis_values...
        clean_groups = _nonmissing_rows(group_values, keep)
        keys = statistical_groups === nothing ? clean_groups : _nonmissing_rows(statistical_groups, keep)
        clean_values = _nonmissing_rows(observations, keep)
        clean_dodge = dodge isa AbstractVector ? _nonmissing_rows(dodge, keep) : dodge
        dodge_keys = statistical_dodge === nothing ? clean_dodge : _nonmissing_rows(statistical_dodge, keep)
        options = NamedTuple{ANALYSIS_ATTRIBUTES}(analysis_values)
        options.id === nothing || (options = merge(options, (; id=_nonmissing_rows(options.id, keep))))
        inputs = (clean_groups, keys, clean_values, clean_dodge, dodge_keys, aog_order, options, result, compare, within, copy(keep))
        isequal(inputs, previous[]) && return cached[]
        context = sample_context(keys, clean_values; options..., result, dodge=dodge_keys, compare, within, aog_order)
        if statistical_groups !== nothing
            centers = Dict(zip(keys, clean_groups))
            positions = Dict(key => centers[clean_dodge isa AbstractVector ? first(key) : key] for key in context.labels)
            context = SampleContext(context.stats, context.labels, positions, Float64.(clean_groups), context.y, context.observation_keys,
                statistical_dodge === nothing ? context.dodge : Int.(clean_dodge))
        end
        removed = count(!, keep)
        removed > 0 && @warn "Removed $removed of $(length(keep)) observations containing missing values before sample inference."
        if result === nothing && removed > 0
            report = (; original_count=length(keep), retained_rows=findall(keep), dropped_rows=findall(!, keep))
            stats = _remap_result_rows(context.stats, findall(keep); report)
            context = SampleContext(stats, context.labels, context.positions, context.x, context.y, context.observation_keys, context.dodge)
        end
        previous[] = (deepcopy(clean_groups), deepcopy(keys), deepcopy(clean_values),
            deepcopy(clean_dodge), deepcopy(dodge_keys), aog_order, deepcopy(options), result, compare, within, copy(keep))
        cached[] = context
        return context
    end
    Makie.map!(plot, [:stat_context, :width, :gap, :dodge_gap, :n_dodge], [:sample_positions, :sample_values, :sample_width, :stat_anchors]) do context, width, gap, dodge_gap, n_dodge
        positions, body_width, anchors = positioned_samples(context, width, gap, dodge_gap, n_dodge)
        (positions, context.y, body_width, anchors)
    end
    return plot
end

"""
    draw_statmarks!(plot; anchors=:stat_anchors)

Attach shared lines/text after preparing statistics and drawing the recipe body.
For custom body extents or positions, register a reactive `GroupAnchors` output
and pass its node name as `anchors`. Geometry changes never rerun the test.
Outputs `mark_segments`, `mark_anchors`, `mark_labels`, and `mark_align` are
available for inspection. Call once per recipe instance.
"""
function draw_statmarks!(plot; kind=:samples, anchors::Symbol=:stat_anchors, overall_in_panel=false)
    kind == :onesample && return _draw_univariate_annotation!(plot)
    kind == :cells && return draw_cellmarks!(plot; anchors=anchors == :stat_anchors ? :cell_anchors : anchors)
    kind == :samples || throw(ArgumentError("Unsupported statistical input kind: $kind."))
    Makie.map!(plot, [:stat_context, anchors, :marks, :show_ns, :label_format, :mark_gap, :orientation, :transform_func, :report],
        [:mark_segments, :mark_anchors, :mark_labels, :mark_align]) do context, body_anchors, marks, show_ns, label_format, gap, orientation, transform, report
        scale = transform isa Tuple ? transform[orientation == :vertical ? 2 : 1] : transform
        _validate_statistical_recipe(plot, context.stats, marks)
        geometry = layout_statmarks(context.stats, body_anchors; marks, show_ns, label_format, gap, orientation, scale, report)
        if overall_in_panel && context.stats isa AnalysisResult && (marks == :overall || marks == :auto && isempty(context.stats.comparisons))
            geometry = MarkGeometry(Point2f[], Point2f[], String[], geometry.align)
        end
        (geometry.segments, geometry.anchors, geometry.labels, geometry.align)
    end
    Makie.map!(plot, [:mark_segments, :mark_anchors, :mark_labels, :marks, :visible],
        [:bracket_positions, :bracket_labels, :cld_positions, :cld_labels]) do segments, positions, labels, marks, visible
        if visible && !isempty(segments)
            pairs = [(segments[index + 1], segments[index + 3]) for index in 1:6:length(segments)]
            return pairs, labels, Point2f[], String[]
        elseif visible
            return Tuple{Point2f,Point2f}[], String[], positions, labels
        end
        (Tuple{Point2f,Point2f}[], String[], Point2f[], String[])
    end
    options = _native_bracket_options!(plot)
    _draw_native_bracket!(plot, options)
    letters = Makie.text!(plot, plot.cld_positions; text=plot.cld_labels, color=plot.mark_color,
        fontsize=plot.mark_size, align=plot.mark_align, visible=plot.visible)
    _draw_sample_counts!(plot; overall_in_panel)
    _annotation_limits!(plot, letters, anchors)
    return plot
end

function _native_bracket_options!(plot)
    defaults = Makie.default_theme(Makie.parent_scene(plot), Makie.Bracket)
    options = Dict{Symbol,Any}()
    for key in Makie.attribute_names(Makie.Bracket)
        key in (:text, :space) && continue
        output = Symbol("native_bracket_", key)
        fallback = Makie.to_value(defaults[key])
        Makie.map!(plot, [:bracket, :mark_color, :mark_size, :mark_linewidth, :orientation], output) do attributes, color, size, linewidth, orientation
            attributes isa Union{NamedTuple,Makie.Attributes} || throw(ArgumentError("bracket must contain native Makie.Bracket attributes."))
            all(name -> name in Makie.attribute_names(Makie.Bracket) && !(name in (:text, :space)), keys(attributes)) ||
                throw(ArgumentError("Unknown or reserved bracket attribute; text and space are managed by AsteroG."))
            default = key in (:color, :textcolor) ? color : key == :fontsize ? size : key == :linewidth ? linewidth :
                key == :orientation ? (orientation == :vertical ? :up : :down) : key == :rotation ? 0.0 : key == :style ? :square : key == :width ? 6.0 : fallback
            Ref{Any}(haskey(attributes, key) ? Makie.to_value(attributes[key]) : default)
        end
        options[key] = plot[output]
    end
    return options
end

function _draw_native_bracket!(plot, options)
    Makie.add_input!(plot.attributes, :bracket_text_boxes, Makie.Rect3d[])
    names = collect(keys(options))
    inputs = vcat([plot.bracket_positions, plot.bracket_labels], [options[name] for name in names])
    Makie.map!(plot, inputs, :native_bracket_settings) do positions, labels, attributes...
        Ref{Any}((; positions, labels, options=(; zip(names, attributes)...)))
    end
    body = Ref{Any}(nothing)
    count = Ref(0)
    Makie.on(plot, plot.native_bracket_settings; update=true) do settings
        if body[] !== nothing && count[] != length(settings.positions)
            previous = body[]
            filter!(child -> child !== previous, plot.plots)
            delete!(Makie.parent_scene(plot), previous)
            body[] = nothing
        end
        if isempty(settings.positions)
            plot.bracket_text_boxes = Makie.Rect3d[]
        else
            if body[] === nothing
                body[] = Makie.bracket!(plot, settings.positions; text=settings.labels, settings.options...)
            else
                Makie.update!(body[], settings.positions; text=settings.labels, settings.options...)
            end
            plot.bracket_text_boxes = Makie.register_raw_string_boundingboxes!(body[].plots[end])[]
        end
        count[] = length(settings.positions)
    end
    return plot
end

function _annotation_limits!(plot, letters, anchor_key)
    Makie.register_raw_string_boundingboxes!(letters)
    Makie.map!(identity, plot, [letters.raw_string_boundingboxes], :cld_text_boxes)
    Makie.add_input!(plot.attributes, :stat_viewport, Makie.viewport(Makie.parent_scene(plot)))
    if hasproperty(plot, :ridge_polygons)
        Makie.map!(polygons -> reduce(vcat, polygons), plot, [:ridge_polygons], :extra_body_limits)
    else
        Makie.add_input!(plot.attributes, :extra_body_limits, Point2f[])
    end
    Makie.map!(plot, [plot[anchor_key], plot.mark_anchors, plot.stat_viewport, plot.transform_func,
        plot.bracket_text_boxes, plot.cld_text_boxes,
        plot.mark_autolimits, plot.mark_padding, plot.native_bracket_width, plot.native_bracket_offset,
        plot.mark_size, plot.visible, plot.orientation, plot.native_bracket_textoffset, plot.native_bracket_rotation, plot.native_bracket_fontsize,
        plot.count_text_boxes, plot.sample_count_label, plot.n_position, plot.extra_body_limits], :stat_limit_points) do anchors, positions, viewport, transform, bracket_boxes, letter_boxes, enabled, padding, bracket_width, bracket_offset, size, visible, orientation, textoffset, rotation, fontsize, count_boxes, count_label, count_position, extra_body
        !enabled || !visible || (isempty(positions) && isempty(count_label)) ? (return Point2f[]) : nothing
        padding isa Real && isfinite(padding) && padding >= 0 || throw(ArgumentError("mark_padding must be finite and nonnegative."))
        boxes = vcat(bracket_boxes, letter_boxes)
        glyph_width = isempty(boxes) ? size : maximum(box -> widths(box)[1], boxes)
        glyph_height = isempty(boxes) ? size : maximum(box -> widths(box)[2], boxes)
        maxabs(value) = value isa Number ? abs(value) : maximum(abs, value; init=0)
        actual_offset = textoffset === Makie.automatic ? 0.75maxabs(fontsize) : maxabs(textoffset)
        clearance = maxabs(bracket_width) + maxabs(bracket_offset) + actual_offset + padding
        if rotation != 0
            glyph_width = glyph_height = hypot(glyph_width, glyph_height)
        end
        pixels = (glyph_width + clearance, glyph_height + clearance)
        scales = transform isa Tuple ? transform : (transform, transform)
        base = [orientation == :vertical ? Point2f(center, anchors.value_limits[1]) : Point2f(anchors.value_limits[1], center) for center in anchors.centers]
        tops = [orientation == :vertical ? Point2f(center, anchors.value_limits[2]) : Point2f(anchors.value_limits[2], center) for center in anchors.centers]
        allpoints = vcat(base, tops, positions, extra_body)
        bounds = map(1:2) do dimension
            lower, upper = extrema(scales[dimension](point[dimension]) for point in allpoints)
            span = max(upper - lower, 0.1 * max(abs(upper), 1))
            extent = max(Float64(widths(viewport)[dimension]), 1)
            fraction = min(pixels[dimension] / extent, 0.4)
            extra = span * fraction / (1 - 2fraction)
            if dimension == (orientation == :vertical ? 1 : 2)
                glyph_extent = dimension == 1 ? glyph_width : glyph_height
                fraction = min((glyph_extent / 2 + clearance) / extent, 0.4)
                extra = maximum(positions; init=0.0) do point
                    coordinate = scales[dimension](point[dimension])
                    distance = min(coordinate - lower, upper - coordinate)
                    max(0.0, (span * fraction - distance) / (1 - 2fraction))
                end
            end
            lower -= extra
            upper += extra
            if dimension == 2 && !isempty(count_label) && !isempty(count_boxes) && count_position[2] > 0.5
                height = maximum(box -> widths(box)[2], count_boxes)
                reserved = min((height+padding) / extent + max(0,1-count_position[2]), 0.45)
                upper += (upper-lower)*reserved/(1-reserved)
            end
            inverse = Makie.inverse_transform(scales[dimension])
            (inverse(lower), inverse(upper))
        end
        [Point2f(bounds[1][1], bounds[2][1]), Point2f(bounds[1][2], bounds[2][2])]
    end
    Makie.scatter!(plot, plot.stat_limit_points; color=:transparent, markersize=0, inspectable=false, visible=plot.visible)
    return plot
end
