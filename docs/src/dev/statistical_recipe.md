# Build a statistical recipe: SBubble

A statistical recipe needs more than a test call inside `plot!`. It must preserve
keys, expose reusable results, define comparison families, and keep visual changes
separate from inference. SBubble demonstrates each part.

## 1. Prepare a keyed count context

`cell_context(rows, columns, counts; test)` aggregates repeated records, fills
missing combinations with zero, validates integer counts, and computes a cell result.
With `result=...`, it validates and aligns precomputed keys and counts instead.
Changing input order must not associate a p-value with the wrong cell.

`prepare_cells!` registers this operation in a plot's reactive graph. All downstream
encodings consume the same `CellContext`; they do not recompute their own tables.

## 2. Implement the smallest useful body

This executable example uses one fixed fill to isolate the statistical protocol:

```@example customcell
using AsteroG, CairoMakie
import Makie

Makie.@recipe DemoCellDots (rows, columns, counts) begin
    cell_attributes()...
    markersize = 42
end

Makie.convert_arguments(::Type{<:DemoCellDots}, rows::AbstractVector,
    columns::AbstractVector, counts::AbstractVector) = (rows, columns, counts)

function Makie.plot!(plot::DemoCellDots)
    prepare_cells!(plot)
    Makie.map!(plot, [:cell_context], [:dot_positions, :cell_anchors, :cell_fill_colors]) do context
        keys = [(row, column) for column in context.columns for row in context.rows]
        positions = [Point2f(row, column) for column in context.column_positions for row in context.row_positions]
        (positions, CellAnchors(keys, positions), fill(:navy, length(keys)))
    end
    scatter!(plot, plot.dot_positions; color=plot.cell_fill_colors,
        markersize=plot.markersize, visible=plot.visible)
    draw_cellmarks!(plot)
    return plot
end

figure, axis, plot = democelldots([:a,:b,:a,:b], [:x,:x,:y,:y], [30,12,10,33];
    test=:asr_bonferroni, show_ns=true)
save("custom_cell.svg", figure)
nothing # hide
```

![Rendered example: custom cell](custom_cell.svg)

`CellAnchors.keys`, positions, and fill colors share one order. The annotation
renderer does not need to know whether the body is a heatmap, scatter, or ribbon.
Providing `cell_fill_colors` makes contrast explicit; custom bodies without
this node fall back to black instead of searching arbitrary child plots.

## 3. Split visual channels downstream

```text
CellContext
  ├─ size_by   → nonnegative values → area scale → markersize
  ├─ color_by  → count / adjusted p / external field → color
  ├─ marker_by → category key → marker palette
  ├─ text_by   → count / stars / p / CLD → labels
  └─ keys + positions → CellAnchors
```

Implement each channel as a separate transformation of the shared context: select
the numerical field, scale sizes, resolve marker categories, and format labels.
Compose those outputs in the drawing method rather than mixing statistical
inference with graphical choices.

Area mapping interpolates squared sizes before taking a square root. Text reads
results through their keyed protocol. A `CellCLDResult` cannot manufacture a cell
p-value. `draw_cellmarks!(plot; labels=:bubble_labels)` reuses positioning and
contrast while leaving the choice of text to the bubble recipe.

## 4. Derive contrast from the actual body

Scatter/heatmap bodies use their primitive's `computed_color` node, reordered by
cell keys. Changes to colormap, colorrange, or colorscale therefore update label
contrast. Polygon bodies resolve an aligned RGBA vector for both drawing and text.
Keep this Makie integration localized and tested. Alpha compositing uses
`mark_background`, not framebuffer sampling or overlap detection.

## 5. Compute before AoG trains scales

```text
raw row / column / count mappings within one facet
  → aggregate + validate + compute_cell_stats
  → derived count / adjusted_p / text / marker fields
  → AoG scale training and legends
  → BubbleGlyphs (scatter + text, no inference)
```

`statbubble` returns an `AlgebraOfGraphics.transformation`, not a rendered figure.
It preserves row/column labels and scale identities while replacing the count
mapping with visual fields. Users can still facet or combine the returned layer.
Testing after conversion to RGBA would be incorrect.

Input color/marker/group partitions must be rejected or deliberately reconstructed:
after splitting a contingency table, each fragment represents a different test.
The analysis permits only facet primary mappings and derives visual channels
after whole-table inference. See the [rendered AoG example](../man/bubbles.md).

## 6. Check your recipe's invariants

Cover reversed precomputed keys, duplicate aggregation, missing cells, result identity
under style updates, zero-size bubbles, invalid CLD-to-p mappings, independent facets,
and contrast after colormap changes. Render both native and AoG paths. For each
case, check that labels still refer to the same keyed cells and that changing
appearance leaves the statistical result unchanged.
