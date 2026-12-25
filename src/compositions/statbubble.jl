"""
    statbubble(; test=nothing, siglevel=0.05, cld=false, kwargs...)

Build an AoG analysis that computes keyed cell statistics before training scales.

# Input Mappings
Use `data(table) * mapping(:row, :column, :count, col=:panel) * statbubble(...)`.
The three positional fields contain long-form raw counts. Only `row`, `col`, and
`layout` facet aesthetics may partition the input. Input color/group/marker mappings
are rejected because they would split the contingency family before inference.

# Keyword Arguments
- `test`, `siglevel`, `cld`: Same methods, defaults and inferential meaning as `sbubble`. A separate complete table is tested per facet. Results are computed here, not supplied with `result`.
- `size_by=:count`: `:count`, `:adjusted_p`, `:neglog10_p`, an aligned field, or `nothing`. Derived values train AoG's MarkerSize scale. Configure actual diameters with `scales(MarkerSize=(; sizerange=(0, 36)))`, not SBubble's `size_range`.
- `color_by=:adjusted_p`: Numeric field for AoG color scales; `nothing` uses fixed `color`.
- `text_by=:count`: `:count`, `:stars`, `:pvalue`, `:count_stars`, `:cld`, or `:none`.
- `marker_by=nothing`, `marker_palette=[:circle, :rect, :utriangle, :diamond, :star5]`: Same row/column/aligned shape selection as `sbubble`. Explicit shapes pass through verbatim; no automatic shape legend is created.
- `show_ns=false`: Include nonrejected cell labels when enabled.
- Additional keyword arguments style the generated scatter/text glyphs: for example `colormap`, fixed `color`, `marker`, `markersize`, `alpha`, `mark_color`, `mark_background`, and `mark_size`. See `Makie.scatter` for compatible scatter attributes. Statistical siglevel is not graphical alpha.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the panel's raw count
  total rather than the number of aggregated records. Each facet has its own total.

For component CLDs use `cld=true, color_by=:count, text_by=:cld`; no unique cell
p-value exists. Shared AoG scales are trained after per-facet inference. This gives
automatic color/size legends without computing tests on scaled visual values.

# Returns
An ordinary composable AoG layer. Its generated glyph plot retains the result for
`statistical_results`; the analysis does not render a figure until `draw` is called.

# Example
```julia
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames
table = DataFrame(row=repeat(["A", "B"], 2),
    column=repeat(["X", "Y"], inner=2), count=[42, 16, 18, 38])
draw(data(table) * mapping(:row, :column, :count) *
    statbubble(test=:asr_bh, text_by=:count))
```
"""
function statbubble(; test=nothing, siglevel=nothing, cld=nothing, adjust=nothing, size_by=:count, color_by=:adjusted_p, text_by=:count,
        marker_by=nothing, marker_palette=[:circle, :rect, :utriangle, :diamond, :star5], show_ns=false, kwargs...)
    specification = _cell_test(test, siglevel, cld; adjust)
    return AlgebraOfGraphics.transformation() do input
        allowed = (:row, :col, :layout)
        all(key -> key in allowed, keys(input.primary)) || throw(ArgumentError("statbubble accepts only facet primary mappings; use its color_by/marker_by/size_by options."))
        isempty(input.named) || throw(ArgumentError("statbubble owns visual channel mappings; supply three positional columns and optional facets."))
        output = map(input) do positional, named
            length(positional) == 3 || throw(ArgumentError("statbubble needs row, column and raw count positional mappings."))
            context = cell_context(positional...; specification...)
            cell_rows = repeat(context.rows; outer=length(context.columns))
            cell_columns = repeat(context.columns; inner=length(context.rows))
            derived = (; text=AlgebraOfGraphics.verbatim.(_bubble_labels(context, text_by, show_ns)),
                results=AlgebraOfGraphics.verbatim.(fill(context.stats, length(context.counts))))
            size_by === nothing || (derived = merge(derived, (; markersize=_cell_field(context, size_by))))
            color_by === nothing || (derived = merge(derived, (; color=_cell_field(context, color_by))))
            marker_by === nothing || (derived = merge(derived, (; marker=AlgebraOfGraphics.verbatim.(_bubble_markers(context, marker_by, marker_palette, :circle)))))
            ((cell_rows, cell_columns), derived)
        end
        labels = typeof(input.labels)(AlgebraOfGraphics.dictionary([key => value for (key, value) in pairs(input.labels) if key != 3]))
        size_by === nothing || (labels = merge(labels, AlgebraOfGraphics.dictionary([:markersize => string(size_by)])))
        color_by === nothing || (labels = merge(labels, AlgebraOfGraphics.dictionary([:color => string(color_by)])))
        scale_mapping = typeof(input.scale_mapping)(AlgebraOfGraphics.dictionary([key => value for (key, value) in pairs(input.scale_mapping) if key != 3]))
        return AlgebraOfGraphics.ProcessedLayer(output; plottype=BubbleGlyphs, labels, scale_mapping,
            attributes=merge(input.attributes, AlgebraOfGraphics.dictionary(pairs((; kwargs...)))))
    end
end

"""
    count_bubbles(rows, columns; row_order=nothing, column_order=nothing, kwargs...)

Count one raw record per category pair, then apply the `statbubble` AoG analysis.

# Arguments
`rows` and `columns` are equally sized category vectors, not preaggregated counts.
Remove missing records deliberately before counting when appropriate to the study.

# Keyword Arguments
- `row_order=nothing`, `column_order=nothing`: Explicit key orders; defaults to first appearance. Absent combinations become zero, but empty declared margins are invalid for inference.
- `test`, `siglevel`, `cld`: Cell method, significance threshold and component-wise comparison choice, forwarded to `statbubble`.
- `size_by`, `color_by`, `text_by`, `marker_by`, `marker_palette`: Independent encodings; see `statbubble` for their complete choices and defaults.
- Remaining keywords style the glyphs through `statbubble`. Size/color scales belong in AoG `draw`/`scales`.

# Returns
An AoG layer, ready for `draw`. Counts can represent a contingency or confusion
table but are not automatically classifier accuracy metrics. For faceting, aggregate
a long table and use `statbubble` with facet mappings instead.

# Example
```julia
using AsteroG, CairoMakie, AlgebraOfGraphics
actual = repeat(["A", "B"], inner=10)
predicted = [fill("A", 8); fill("B", 2); fill("A", 3); fill("B", 7)]
draw(count_bubbles(actual, predicted; test=:fisher_bonferroni))
```
"""
function count_bubbles(rows, columns; row_order=nothing, column_order=nothing, kwargs...)
    table = cell_table(rows, columns, ones(Int, length(rows)); row_order, column_order)
    return data(cell_columns(table)) * mapping(:row => AlgebraOfGraphics.sorter(table.rows.keys),
        :column => AlgebraOfGraphics.sorter(table.columns.keys), :count) * statbubble(; kwargs...)
end
