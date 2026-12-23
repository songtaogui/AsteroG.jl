# Bubbles and contingency tables

## Separate count, evidence, and text

The `_by` suffix names a **field-selection rule**, not a rendered attribute.
`color_by=:adjusted_p` chooses what to encode; `color=:teal` specifies an actual
fixed color when `color_by=nothing`. Likewise `size_by=:count` selects a field,
while native `markersize` specifies a diameter. `text_by=:count` formats cell
content rather than supplying arbitrary text. Keeping these concepts separate
also avoids suggesting that AoG input color mappings should split the count table.
See the [complete SBubble reference](../recipes/sbubble.md) for all channel choices.

Bubble size can encode abundance while color encodes adjusted p-values. Text need
not duplicate either channel. This example uses raw counts as labels:

```@example bubbles
using AsteroG, CairoMakie, DataFrames, AlgebraOfGraphics
counts = [30 10 20; 12 33 9; 22 17 25]
rows = ["control", "low", "high"]
columns = ["one", "two", "three"]
test = :asr_bh
figure, axis, plot = sbubble(rows, columns, counts; test,
    size_by=:count, color_by=:adjusted_p, text_by=:count, size_range=(0, 54),
    axis=(xticks=(1:3, rows), yticks=(1:3, columns), limits=(0.5, 3.5, 0.5, 3.5)))
Colorbar(figure[1, 2], first(plot.plots); label="Adjusted p")
save("bubbles.svg", figure)
nothing # hide
```

![Rendered example: bubbles](bubbles.svg)

Rows map to **x** and columns to **y**, matching `SHeatmap`. To place matrix rows on
the vertical axis, swap the keys and pass `permutedims(counts)`, not just new tick
labels. Keep statistical interpretation consistent with that orientation.

| Keyword | Accepted channels |
| :--- | :--- |
| `size_by` | `:count`, complete cell vector/matrix, `nothing` |
| `color_by` | `:count`, `:adjusted_p`, `:neglog10_p`, vector/matrix, `nothing` |
| `text_by` | `:count`, `:pvalue`, `:stars`, `:cld`, `:count_stars`, `:none` |
| `marker` | Makie marker such as `:circle`, `:rect`, `:utriangle`, `:star5` |
| `marker_by` | `:row`, `:column`, complete cell vector/matrix, `nothing` |

`nothing` delegates to ordinary `markersize`, `color`, or `marker` styling.
Custom vectors follow **column-major order of the aggregated matrix**, not input
record order; matrices must match its shape. Repeated cells are summed and absent
combinations are filled with zero.

## Area, not diameter

Native `sbubble` defaults to `size_range=(0, 36)` with limits from zero to the
maximum count. For a single shape this makes area proportional to count. A nonzero
minimum size changes that ratio. Values outside explicit `size_limits` are clipped
for display only; counts and inference remain unchanged.

Different shapes at the same marker size need not have equal filled area. Use one
shape for strict area comparisons, or retain numeric labels as a second channel.
Zero counts have no bubble by default but can still have text and remain in the test.

## Shape as a categorical channel

```@example bubbles
figure, axis, plot = sbubble(rows, columns, counts; test, color_by=:count, text_by=:stars,
    marker_by=:column,
    marker_palette=Dict("one"=>:circle, "two"=>:rect, "three"=>:utriangle),
    size_range=(20, 60), axis=(title="Shape identifies the component",
        xticks=(1:3, rows), yticks=(1:3, columns), limits=(0.5, 3.5, 0.5, 3.5)))
save("bubble_shapes.svg", figure)
nothing # hide
```

![Bubble shapes identify components independently of count colors](bubble_shapes.svg)

Dictionaries must cover every key; vector palettes must be long enough and do not
silently cycle. For CLDs use `test=:chisq_bonferroni, cld=true, color_by=:count, text_by=:cld`.
A `CellCLDResult` has no unique p-value per cell, so it cannot supply `:adjusted_p`.

## AoG: infer before scale training

```@example bubbles
long = DataFrame(AsteroG.cell_columns(cell_table(
    repeat(rows; outer=3), repeat(columns; inner=3), vec(counts))))
grid = draw(data(long) * mapping(:row, :column, :count) *
    statbubble(; test, color_by=:adjusted_p, text_by=:count),
    scales(MarkerSize=(; sizerange=(26, 48)));
    legend=(patchsize=(50, 50), rowgap=4))
save("aog_bubbles.svg", grid.figure)
nothing # hide
```

![Rendered example: aog bubbles](aog_bubbles.svg)

Use `statbubble` rather than `visual(SBubble)` when derived p-values should train
AoG's color scale. Add `col=:panel`, `row=:panel`, or `layout=:panel` for independent
facet-wise tests. Do not split the input table with color, marker, or group mappings;
select visual channels in the analysis instead.

AoG trains a global marker-size scale and interpolates area. This is not the same
promise as native zero-origin area proportionality; defaults need not hide zeros.
Here the minimum size is 26 to fit count labels, deliberately sacrificing absolute
area ratios. Explicit marker palettes pass through verbatim without an automatic
shape legend. The enlarged legend patches prevent large marker samples overlapping.

Automatic text contrast cannot fit long labels inside tiny points. Consider
`text_by=:none`, larger bubbles, smaller text, or explicit `mark_color`.

## Count raw records

```julia
draw(count_bubbles(actual_labels, predicted_labels; test=:asr_bonferroni,
    row_order=classes, column_order=classes))
```

Each record contributes one count. Specify matching class orders for confusion
tables. The inference remains a contingency-table analysis, **not a test of
accuracy, recall, or superiority of one classifier**. First understand the general
bubble layer, then add domain-specific counting and interpretation.
