# A Cell Recipe: From Counts to Evidence to Bubbles

The [sample recipe](sample-recipe.md) starts from individual observations. A keyed cell table needs different preparation and anchors, while retaining the same separation of result and geometry. We will build a cell badge and connect that small component to the richer bubble composition.

The interesting part of a statistical bubble is not the circle. It is keeping
**one count table, one analysis family, and several visual channels** synchronized.
This walkthrough uses public preparation and composition APIs rather than copying
the private implementation of `SBubble`.

## 1. Start with a table, not a cloud of unrelated tests

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
result = compute_cell_stats(counts; rows, columns, test=:asr_bh)
statistical_table(result)
```

Each row/column key identifies a cell. The adjusted residual asks whether its count
is unexpected under independence for this table. Benjamini–Hochberg adjustment
applies to this cell family. It does not turn observational counts into an experiment.

## 2. Separate statistical and graphical choices

```@example lesson
figure, axis, plot = sbubble(rows, columns, counts; result,
    size_by=:count, color_by=:adjusted_p, text_by=:count,
    marker=:rect, size_range=(0, 54),
    axis=(title="Counts and adjusted evidence", xticks=(1:3, rows), yticks=(1:3, columns),
        limits=(0.5, 3.5, 0.5, 3.5)), figure=(size=(760, 460),))
save("channels.svg", figure)
nothing # hide
```

![Square bubbles separate count size from adjusted evidence](channels.svg)

With a single marker shape and a zero-origin size scale, area can represent count.
Changing marker shapes changes perceived area; treat shape as a categorical cue,
not a second quantitative scale. The `*_by` options select derived fields, whereas
native style attributes and AoG aesthetics control their rendering.

## 3. Build a small counting wrapper

Suppose a table contains one row per observation rather than precomputed counts.
The wrapper should count once, retain keys, and delegate the statistical visual.
AsteroG already exposes that boundary through `count_bubbles`:

```@example lesson
observations = DataFrame(treatment=repeat(["A", "B"], inner=12),
    outcome=vcat(fill("yes", 9), fill("no", 3), fill("yes", 4), fill("no", 8)))
function outcome_bubbles(table; treatment, outcome, kwargs...)
    count_bubbles(table[!, treatment], table[!, outcome]; kwargs...)
end
figure = draw(outcome_bubbles(observations; treatment=:treatment, outcome=:outcome,
    test=:asr_bh, text_by=:count),
    scales(MarkerSize=(; ticks=[3, 6, 9], sizerange=(30, 60)));
    figure=(size=(800, 430),), axis=(title="A reusable count-to-layer wrapper",),
    legend=(patchsize=(62, 62),))
save("wrapper.svg", figure)
nothing # hide
```

![An observation-level wrapper delegates counting and cell inference](wrapper.svg)

This is an AoG layer-producing function, not a new numerical test. The caller can
still choose scales, axes, and figure layout. For already counted long tables,
use `data(records) * mapping(:row, :column, :count) * statbubble(...)` instead.

## 4. Implement a Minimal Native Cell Body

If the geometry cannot be expressed by the current bubble channels, declare a
Makie recipe with `cell_attributes()...`, prepare its rows/columns/counts with
`prepare_cells!`, derive the new geometry from the cell context, and render labels
with `draw_cellmarks!`. This is the cell analogue of the
[sample recipe](sample-recipe.md). Do not call `compute_cell_stats` independently
inside each visual cell: that would change the inferential family.

Here is a deliberately small native body: equally sized badges with cell evidence
inside. Geometry is new; inference, label selection, contrast-aware text, and
result retrieval are reused. Long-form inputs keep the conversion method simple.

```@example lesson
import Makie

Makie.@recipe SCellBadge (rows, columns, counts) begin
    cell_attributes()...
    color = :lightgray
    markersize = 64
end

Makie.convert_arguments(::Type{<:SCellBadge}, rows::AbstractVector,
    columns::AbstractVector, counts::AbstractVector) = (rows, columns, counts)
Makie.types_for_plot_arguments(::Type{<:SCellBadge}, ::Makie.ConversionTrait) =
    Tuple{AbstractVector,AbstractVector,AbstractVector}
AsteroG.statistical_spec(::Type{<:SCellBadge}) =
    StatisticalRecipeSpec(supports=(:cell, :cld))

function Makie.plot!(plot::SCellBadge)
    prepare_cells!(plot)
    Makie.map!(plot, [:cell_context, :color],
        [:badge_positions, :cell_anchors, :cell_fill_colors]) do context, color
        keys = [(row, column) for column in context.columns for row in context.rows]
        points = [Point2f(row, column)
            for column in context.column_positions for row in context.row_positions]
        (points, CellAnchors(keys, points), fill(Makie.to_color(color), length(keys)))
    end
    Makie.scatter!(plot, plot.badge_positions; marker=:rect,
        color=plot.color, markersize=plot.markersize, visible=plot.visible)
    draw_cellmarks!(plot)
    return plot
end

figure, _, badge = scellbadge(repeat(rows; outer=3), repeat(columns; inner=3), vec(counts);
    result, show_ns=true, color=:lightgray,
    axis=(xticks=(1:3, rows), yticks=(1:3, columns), limits=(0.5, 3.5, 0.5, 3.5),
        title="A new body, the same cell analysis"), figure=(size=(760, 460),))
@assert statistical_results(badge; format=:raw) === result
save("custom-cell.svg", figure)
nothing # hide
```

![A custom cell badge recipe reuses prepared evidence and annotation rendering](custom-cell.svg)

The order of `keys`, positions, and fill colors is identical. That alignment is
what lets automatic text contrast and keyed labels work. This minimal body accepts
a scalar fill; a numerical color field would additionally need its mapped RGBA
colors passed to `cell_fill_colors`. An AoG adapter is a separate contract, just
as it was for the sample recipe; use `statbubble` when you need the existing
scale-training integration rather than writing another adapter.

## 5. Keep cell post-hoc displays honest

For `cld=true`, select `color_by=:count, text_by=:cld`. Letters summarize a family
of comparisons; there is no single per-cell p-value representing that CLD result.
The [contingency tutorial](../analysis/contingency.md) shows this distinction with
rendered examples. Test zero counts, empty margins, key reordering, and reused
results before exposing a new cell composition as a public API.
