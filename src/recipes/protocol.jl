"""
    statistical_attributes()

Splat into a Makie `@recipe` block to inherit the shared statistics, annotation,
orientation, and visibility attributes. Body-specific attributes stay in the recipe.

Returns documented Makie attributes, not a computed result. The recipe must call
`prepare_statistics!`, draw its body from the prepared positions, and then call
`draw_statmarks!`. The attributes include exclusive `test`/`result`, comparison
roles (`compare`, `within`, `dodge`), presentation (`marks`, `show_ns`, `label_format`),
and mark styling/spacing. Use `sample_body_attributes` for compatible native styling.
"""
function statistical_attributes()
    return Makie.@DocumentedAttributes begin
        "Explicit independent-sample test configuration; mutually exclusive with result."
        test = nothing
        "Significance threshold; nothing uses 0.05 or the supplied result."
        alpha = nothing
        "Remove missing observations and aligned attributes before inference and drawing."
        dropmissing = true
        "Precomputed PairwiseResult; the caller owns its data provenance."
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
        width = 0.8
        "Native Makie.Bracket attributes, e.g. (style=:curly, width=12, font=:bold)."
        bracket = (;)
        "Reserve data-limit space for measured annotation glyphs. Explicit axis limits still take precedence."
        mark_autolimits = true
        "Extra clearance in pixels for automatic annotation limits."
        mark_padding = 8.0
        "Statistical presentation: :bracket or :cld."
        marks = :bracket
        "Show pairwise comparisons not rejected by the selected test."
        show_ns = true
        "Bracket label format: :stars or :pvalue."
        label_format = :stars
        "Annotation spacing as a fraction of the response extent."
        mark_gap = 0.08
        "Annotation line and text color."
        mark_color = :black
        "Annotation text size."
        mark_size = 14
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
statistical_recipe_attributes() = statistical_attributes()

const MANAGED_SAMPLE_ATTRIBUTES = (:width, :gap, :dodge, :n_dodge, :dodge_gap, :orientation, :weights, :space, :model, :transformation, :alpha)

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
    hasproperty(plot, :opacity) && :alpha in Makie.attribute_names(body_type) && (options[:alpha] = plot.opacity)
    for attribute in OBSERVATION_ATTRIBUTES
        cleaned = Symbol(:clean_, attribute)
        haskey(options, attribute) && hasproperty(plot, cleaned) && (options[attribute] = plot[cleaned])
    end
    return options
end

"""
    prepare_statistics!(plot; groups=:groups, values=:values)

Register the shared reactive pipeline. Input node names can be overridden for
recipes with different argument names. Outputs are `stat_context::SampleContext`,
`sample_positions`, `sample_values`, and `stat_anchors::GroupAnchors`. The recipe
body must use these positions (or supply matching custom anchors).
"""
function prepare_statistics!(plot; groups::Symbol=:groups, values::Symbol=:values)
    attributes = filter(attribute -> hasproperty(plot, attribute), collect(OBSERVATION_ATTRIBUTES))
    Makie.map!(plot, [groups, values, :dodge, :dropmissing, attributes...], :sample_keep) do group_values, observations, dodge, drop, appearance...
        _observation_mask(group_values, observations, dodge, drop, appearance)
    end
    for attribute in attributes
        Makie.map!(_filtered_attribute, plot, [attribute, :sample_keep], Symbol(:clean_, attribute))
    end
    previous = Ref{Any}(nothing)
    cached = Ref{Any}(nothing)
    Makie.map!(plot, [groups, values, :sample_keep, :test, :alpha, :result, :dodge, :compare, :within], :stat_context) do group_values, observations, keep, test, alpha, result, dodge, compare, within
        clean_groups = _nonmissing_rows(group_values, keep)
        clean_values = _nonmissing_rows(observations, keep)
        clean_dodge = dodge isa AbstractVector ? _nonmissing_rows(dodge, keep) : dodge
        inputs = (clean_groups, clean_values, clean_dodge, test, alpha, result, compare, within, copy(keep))
        isequal(inputs, previous[]) && return cached[]
        context = sample_context(clean_groups, clean_values; test, alpha, result, dodge=clean_dodge, compare, within)
        removed = count(!, keep)
        removed > 0 && @warn "Removed $removed of $(length(keep)) observations containing missing values before sample inference."
        previous[] = inputs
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
function draw_statmarks!(plot; anchors::Symbol=:stat_anchors)
    Makie.map!(plot, [:stat_context, anchors, :marks, :show_ns, :label_format, :mark_gap, :orientation, :transform_func],
        [:mark_segments, :mark_anchors, :mark_labels, :mark_align]) do context, body_anchors, marks, show_ns, label_format, gap, orientation, transform
        scale = transform isa Tuple ? transform[orientation == :vertical ? 2 : 1] : transform
        geometry = layout_statmarks(context.stats, body_anchors; marks, show_ns, label_format, gap, orientation, scale)
        (geometry.segments, geometry.anchors, geometry.labels, geometry.align)
    end
    Makie.map!(plot, [:mark_segments, :mark_anchors, :mark_labels, :marks, :visible],
        [:bracket_positions, :bracket_labels, :cld_positions, :cld_labels]) do segments, positions, labels, marks, visible
        if visible && marks == :bracket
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
    Makie.map!(plot, [plot[anchor_key], plot.mark_anchors, plot.stat_viewport, plot.transform_func,
        plot.bracket_text_boxes, plot.cld_text_boxes,
        plot.mark_autolimits, plot.mark_padding, plot.native_bracket_width, plot.native_bracket_offset,
        plot.mark_size, plot.visible, plot.orientation, plot.native_bracket_textoffset, plot.native_bracket_rotation, plot.native_bracket_fontsize], :stat_limit_points) do anchors, positions, viewport, transform, bracket_boxes, letter_boxes, enabled, padding, bracket_width, bracket_offset, size, visible, orientation, textoffset, rotation, fontsize
        !enabled || !visible || isempty(positions) ? (return Point2f[]) : nothing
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
        allpoints = vcat(base, positions)
        bounds = map(1:2) do dimension
            lower, upper = extrema(scales[dimension](point[dimension]) for point in allpoints)
            span = max(upper - lower, 0.1 * max(abs(upper), 1))
            extent = max(Float64(widths(viewport)[dimension]), 1)
            fraction = min(pixels[dimension] / extent, 0.4)
            extra = span * fraction / (1 - 2fraction)
            inverse = Makie.inverse_transform(scales[dimension])
            (inverse(lower - extra), inverse(upper + extra))
        end
        [Point2f(bounds[1][1], bounds[2][1]), Point2f(bounds[1][2], bounds[2][2])]
    end
    Makie.scatter!(plot, plot.stat_limit_points; color=:transparent, markersize=0, inspectable=false, visible=plot.visible)
    return plot
end
