"""
    sbubble(counts; kwargs...)

Draw a count table with independent size, color, shape and text encodings.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`, independent of `alpha`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit inference controls are ignored with a warning when a result is supplied. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the raw count total, not the number of long-form rows. SProportion instead displays totals beside each bar.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=16`: Annotation text size.
- `alpha=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `size_by=:count`: Field controlling area; use `:adjusted_p`, `:neglog10_p`, an aligned numeric matrix/vector, or `nothing` for fixed `markersize`.
- `size_range=(0.0, 36.0)`: Minimum/maximum marker diameters. With zero minimum, zero-origin limits and a single shape, area is proportional to the size field.
- `size_limits=automatic`: Field limits, defaulting to zero through the observed maximum (at least 1); values outside explicit limits are clamped.
- `color_by=:adjusted_p`: `:count`, `:adjusted_p`, `:neglog10_p`, an aligned field, or `nothing` for fixed `color`.
- `text_by=:count`: `:count`, `:stars`, `:pvalue`, `:count_stars`, `:cld`, or `:none`. This controls labels instead of shared `marks`/`label_format`.
- `marker_by=nothing`: Fixed shape; use `:row`, `:column`, or an aligned marker field for varying shapes.
- `marker_palette=[:circle, :rect, :utriangle, :diamond, :star5]`: Category shapes, or a key-to-marker dictionary. Too few shapes is an error; no silent recycling.
- `marker=:circle`, `markersize=16`, `color=:steelblue`: Fixed values when the corresponding selector is disabled.
- `colormap=:viridis`: Numeric color palette; other compatible appearance options follow `Makie.scatter` (for example stroke and color limits).
Aligned fields follow the **aggregated column-major cell order**, not raw record order. Different marker shapes or a positive minimum size break exact count-area ratios. For `cld=true`, use `color_by=:count, text_by=:cld`; there is no unique per-cell p-value. For AoG-trained scales and legends use `statbubble`, not `visual(SBubble)`.

# Returns
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `sbubble!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sbubble(counts; test=:asr_bh, text_by=:count_stars, size_range=(12, 64), marker=:circle)
```
"""
Makie.@recipe SBubble (rows, columns, counts) begin
    sample_body_attributes(Makie.Scatter)...
    cell_attributes()...
    color = :steelblue
    colormap = :viridis
    marker = :circle
    markersize = 16
    size_by = :count
    size_range = (0.0, 36.0)
    size_limits = Makie.automatic
    color_by = :adjusted_p
    text_by = :count
    marker_by = nothing
    marker_palette = [:circle, :rect, :utriangle, :diamond, :star5]
end

Makie.convert_arguments(::Type{<:SBubble}, rows::AbstractVector, columns::AbstractVector, counts::AbstractVector) = (rows, columns, counts)
Makie.convert_arguments(::Type{<:SBubble}, rows::AbstractVector, columns::AbstractVector, counts::AbstractMatrix) = _matrix_cells(rows, columns, counts)
Makie.convert_arguments(::Type{<:SBubble}, counts::AbstractMatrix) = _matrix_cells(axes(counts, 1), axes(counts, 2), counts)

function _cell_field(context, selector)
    selector == :count && return Float64.(vec(context.counts))
    if selector in (:adjusted_p, :neglog10_p)
        result = context.stats
        result isa CellResult || throw(ArgumentError("CLD has no unique per-cell p-value; use color_by=:count and text_by=:cld."))
        row_indices = [findfirst(isequal(key), result.rows) for key in context.rows]
        column_indices = [findfirst(isequal(key), result.columns) for key in context.columns]
        probabilities = vec(result.backend.adj_pvals_matrix[row_indices, column_indices])
        return selector == :adjusted_p ? probabilities : [-log10(max(probability, floatmin(Float64))) for probability in probabilities]
    elseif selector isa AbstractMatrix
        size(selector) == size(context.counts) || throw(ArgumentError("Cell field matrix shape must match the aggregated count table."))
        return vec(collect(selector))
    elseif selector isa AbstractVector
        length(selector) == length(context.counts) || throw(ArgumentError("Cell field needs one value per aggregated cell in column-major order."))
        return collect(selector)
    end
    throw(ArgumentError("Unsupported cell field: $selector."))
end

function _bubble_anchors(context)
    keys = [(row, column) for column in context.columns for row in context.rows]
    points = [Point2f(row, column) for column in context.column_positions for row in context.row_positions]
    return CellAnchors(keys, points)
end

function _bubble_labels(context, text_by, show_ns)
    anchors = _bubble_anchors(context)
    text_by == :none && return fill("", length(anchors.keys))
    text_by == :count && return string.(vec(context.counts))
    if text_by == :cld
        context.stats isa CellCLDResult || throw(ArgumentError("text_by=:cld requires a CellCLDResult or cld=true."))
        return cell_labels(context.stats, anchors)
    end
    text_by in (:stars, :pvalue, :count_stars) || throw(ArgumentError("Unsupported text_by: $text_by."))
    context.stats isa CellResult || throw(ArgumentError("Use text_by=:cld for CLD results, not stars or p-values."))
    labels = cell_labels(context.stats, anchors; show_ns, label_format=text_by == :pvalue ? :pvalue : :stars)
    text_by != :count_stars && return labels
    return [isempty(label) ? string(count) : string(count, '\n', label) for (count, label) in zip(vec(context.counts), labels)]
end

function _bubble_sizes(values, limits, sizes)
    all(value -> value isa Real && isfinite(value) && value >= 0, values) || throw(ArgumentError("Bubble size values must be finite and nonnegative."))
    length(sizes) == 2 && all(value -> value isa Real && isfinite(value) && value >= 0, sizes) && sizes[1] <= sizes[2] ||
        throw(ArgumentError("size_range must contain two increasing nonnegative sizes."))
    limits = limits === Makie.automatic ? (0.0, max(maximum(values), 1.0)) : limits
    length(limits) == 2 && all(isfinite, limits) && 0 <= limits[1] < limits[2] || throw(ArgumentError("size_limits must be finite, nonnegative and strictly increasing."))
    return [sqrt(sizes[1]^2 + clamp((value - limits[1]) / (limits[2] - limits[1]), 0, 1) * (sizes[2]^2 - sizes[1]^2)) for value in values]
end

function _bubble_markers(context, marker_by, palette, marker)
    marker_by === nothing && return marker
    marker_by in (:row, :column) || return _cell_field(context, marker_by)
    keys = marker_by == :row ? context.rows : context.columns
    mapped = if palette isa AbstractDict
        all(key -> haskey(palette, key), keys) || throw(ArgumentError("marker_palette must contain every category key."))
        [palette[key] for key in keys]
    else
        length(palette) >= length(keys) || throw(ArgumentError("Provide at least one marker per category; markers are not silently recycled."))
        collect(palette[1:length(keys)])
    end
    return marker_by == :row ? repeat(mapped; outer=length(context.columns)) : repeat(mapped; inner=length(context.rows))
end

function Makie.plot!(plot::SBubble)
    prepare_cells!(plot)
    Makie.map!(_bubble_anchors, plot, [:cell_context], :cell_anchors)
    Makie.map!(plot, [:cell_context, :size_by, :size_limits, :size_range, :markersize], :bubble_sizes) do context, selector, limits, sizes, fixed
        selector === nothing ? fixed : _bubble_sizes(_cell_field(context, selector), limits, sizes)
    end
    Makie.map!(plot, [:cell_context, :color_by, :color], :bubble_colors) do context, selector, fixed
        selector === nothing ? fixed : _cell_field(context, selector)
    end
    Makie.map!(_bubble_markers, plot, [:cell_context, :marker_by, :marker_palette, :marker], :bubble_markers)
    Makie.map!(_bubble_labels, plot, [:cell_context, :text_by, :show_ns], :bubble_labels)
    Makie.map!(anchors -> anchors.positions, plot, [:cell_anchors], :bubble_positions)
    options = body_options(plot, Makie.Scatter; exclude=(MANAGED_SAMPLE_ATTRIBUTES..., :color, :markersize, :marker))
    body = Makie.scatter!(plot, plot.bubble_positions; options..., alpha=plot.alpha, color=plot.bubble_colors,
        markersize=plot.bubble_sizes, marker=plot.bubble_markers)
    Makie.add_computation!(body.attributes, Val(:computed_color))
    Makie.map!(plot, [body.computed_color, plot.bubble_sizes, plot.mark_background, plot.cell_anchors], :cell_fill_colors) do colors, sizes, background, anchors
        fills = colors isa AbstractArray ? vec(colors) : fill(colors, length(anchors.keys))
        diameters = sizes isa AbstractArray ? sizes : fill(sizes, length(fills))
        [diameter == 0 ? Makie.to_color(background) : color for (color, diameter) in zip(fills, diameters)]
    end
    draw_cellmarks!(plot; labels=:bubble_labels)
    return plot
end

"""
    bubbleglyphs(horizontal, vertical; kwargs...)

Draw precomputed bubble positions, sizes, colors, and text. This is the rendering
body used by `statbubble`, not a raw-count statistical recipe. Coordinate vectors
must align with the visual fields; `text` supplies the labels.

Native scatter attributes control `color`, `markersize`, and `marker`; `mark_color`
and `mark_background` control text contrast. The `results` attribute retains the
inference supplied by the AoG analysis, but this body never runs a test itself.
Prefer `sbubble` for direct statistical plotting or `statbubble` for AoG. Returns
Makie's figure/axis/plot result; its bang variant accepts an existing axis.
"""
Makie.@recipe BubbleGlyphs (horizontal, vertical) begin
    sample_body_attributes(Makie.Scatter)...
    alpha = 1.0
    visible = true
    text = ""
    mark_color = :auto
    mark_background = :white
    mark_size = 16
    results = nothing
    show_n = true
    n_position = (0.02, 0.98)
    n_size = 13
end

Makie.convert_arguments(::Type{<:BubbleGlyphs}, horizontal::AbstractVector, vertical::AbstractVector) = (horizontal, vertical)

function Makie.plot!(plot::BubbleGlyphs)
    body = Makie.scatter!(plot, plot.horizontal, plot.vertical; sample_body_options(plot, Makie.Scatter)...)
    Makie.add_computation!(body.attributes, Val(:computed_color))
    Makie.map!(plot, [body.computed_color, plot.markersize, plot.mark_color, plot.mark_background, plot.horizontal], :text_colors) do colors, sizes, mode, background, horizontal
        fills = colors isa AbstractArray ? vec(colors) : fill(colors, length(horizontal))
        diameters = sizes isa AbstractArray ? sizes : fill(sizes, length(horizontal))
        fills = [diameter == 0 ? Makie.to_color(background) : color for (color, diameter) in zip(fills, diameters)]
        _cell_text_colors(fills, mode, background, length(horizontal))
    end
    Makie.text!(plot, plot.horizontal, plot.vertical; text=plot.text, color=plot.text_colors,
        fontsize=plot.mark_size, align=(:center, :center), visible=plot.visible)
    Makie.map!(plot, [:results, :show_n], :count_label) do results, enabled
        !enabled || results === nothing || isempty(results) ? "" : "N = $(sum(first(results).observed)) counts"
    end
    _panel_text!(plot, plot.n_position; text=plot.count_label, space=:relative,
        align=(:left,:top), fontsize=plot.n_size, color=:black, visible=plot.visible)
    return plot
end

AlgebraOfGraphics.aesthetic_mapping(::Type{BubbleGlyphs}, horizontal::AlgebraOfGraphics.Normal, vertical::AlgebraOfGraphics.Normal) =
    AlgebraOfGraphics.aesthetic_mapping(Makie.Scatter, horizontal, vertical)
AlgebraOfGraphics.mergeable(::Type{BubbleGlyphs}, primary) = false
AlgebraOfGraphics.legend_elements(::Type{BubbleGlyphs}, attributes, scales::AlgebraOfGraphics.MixedArguments) =
    AlgebraOfGraphics.legend_elements(Makie.Scatter, attributes, scales)

function statistical_results(plot::BubbleGlyphs; format=nothing)
    results = Makie.to_value(plot.results)
    results === nothing && throw(ArgumentError("No cell result attached to these glyphs."))
    raw = first(results)
    return _format_statistical_results(StatisticalResults(raw; metadata=(; rows=raw.rows, columns=raw.columns)), format)
end
