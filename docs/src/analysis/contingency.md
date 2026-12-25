# Counts, Contingency Cells, and Component Comparisons

The preceding chapters compare measured responses. What if each observation is instead a pair of categories and the data become a table of counts? We need different preparation and evidence, not a t-test on cell heights. This chapter connects count-table identities to [heatmaps](../graphics/recipes/heatmap.md), [bubbles](../graphics/recipes/bubble.md), and component comparisons.

Count tables need stable row/column identities and raw nonnegative integer counts.
Percentages, normalized proportions, and missing counts are not valid inference
inputs. Empty row or column margins are not testable.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
result = compute_cell_stats(counts; rows, columns, test=:asr_bh)
statistical_table(result)
```

## Cell evidence is not a component letter display

With `cld=false`, `:asr` uses adjusted standardized residuals and `:fisher`
performs cell-versus-rest Fisher comparisons. Optional `_bonferroni`, `_bh`, or
`_fdr` suffixes adjust across the cell family; bare names are unadjusted.

With `cld=true`, row proportions are compared separately within each column.
Use `:chisq` or `:fisher`, optionally with the same correction suffixes. This
returns `CellCLDResult`: one pairwise family per component, not a unique p-value
for each cell.

```@example lesson
letters = compute_cell_stats(counts; rows, columns, test=:chisq_bonferroni, cld=true)
figure = Figure(size=(1100, 440))
left = Axis(figure[1, 1]; title="Cell evidence", xticks=(1:3, rows), yticks=(1:3, columns),
    limits=(0.5, 3.5, 0.5, 3.5))
right = Axis(figure[1, 2]; title="Component comparisons", xticks=(1:3, rows), yticks=(1:3, columns),
    limits=(0.5, 3.5, 0.5, 3.5))
sbubble!(left, rows, columns, counts; result, text_by=:count_stars,
    size_by=nothing, markersize=65)
sbubble!(right, rows, columns, counts; result=letters,
    color_by=:count, text_by=:cld, size_range=(0., 70.))
save("cell-questions.svg", figure)
nothing # hide
```

![The same counts answering cell-wise and component-wise questions](cell-questions.svg)

The right plot deliberately does not color by a p-value: a component CLD has no
single cell p-value to encode. Shared letters mean nonrejection, not equivalence.
The left markers have a fixed size to fit two-line count/star labels; the right
marker areas encode counts. Their sizes should not be compared across panels.

For ordinary long-form records, `count_bubbles` aggregates counts before invoking
the cell analysis. For AoG-trained scales use `statbubble`; see
[statistical bubbles](../graphics/recipes/bubble.md). A confusion table may use
these encodings, but AsteroG does not thereby compute sensitivity, accuracy, or
other classifier performance metrics.
