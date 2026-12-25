# Plotting the Same Analysis

After selecting a body in the [atlas](overview.md), you should not have to relearn statistics for each recipe. Here we reuse one result across geometries and separate statistical choices, mark choices, and body styling. Use this as the common vocabulary for the detailed recipe pages that follow.

A statistical recipe has four responsibilities: prepare aligned observations,
obtain or reuse an analysis, draw its body, and place compatible annotations.
Most users need only `result`, `marks`, and ordinary appearance controls.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
figure, axis, plot = sboxplot(groups, values; result, marks=:bracket,
    label_format=:pvalue, color=:steelblue,
    axis=(xticks=(1:3, unique(groups)),), figure=(size=(760, 430),))
statistical_results(plot; format=:table)
```

## Shared controls, different responsibilities

| Responsibility | Examples |
|---|---|
| Statistical question | `test`, `posthoc`, `comparisons`, `siglevel`, `paired` |
| Result reuse | `result` |
| Annotation selection | `marks`, `label_format`, `show_ns` |
| Report content and counts | `report`, `show_n`, `n_position`, `n_size` where supported |
| Appearance | `color`, `alpha`, `mark_size`, orientation and body options |

Sample recipes support the mark types declared by their statistical contract.
`marks=:auto` selects an applicable representation; `:bracket`, `:overall`, and
`:cld` are explicit choices where the result supports them. CLD needs a complete
compatible post-hoc family. `marks=:none` hides marks but does not disable analysis.

The analogous cell modes represent different analyses: `cld=true` requests
component-wise comparisons, not merely a new label format for cell p-values.
`SBubble` selects displayed text through `text_by`.
`SProportion` likewise separates percentage/count labels from statistical marks.

The [reporting chapter](../analysis/reporting.md) defines what the counts and
interval labels mean. `report=:none` suppresses overall report content, not every
comparison bracket; `show_n` is independent. Sample recipes reserve space for
count summaries, while explicit axis limits remain under user control. Regression
counts describe retained model rows; count-table recipes show raw count totals.

## Geometry and labels

Use horizontal orientation when category names need room. Annotation spacing
and axis limits are graphical decisions. `show_ns=false` hides nonrejections in
the drawing, not the exported table. Separate swarm point colors from summary
colors so observations remain visible.

## Developing a new body

Do not duplicate the test dispatcher. Use `statistical_attributes`,
`prepare_statistics!`, body-specific anchors, and `draw_statmarks!`. The
[recipe contract](../extending/recipe-contract.md) explains this boundary, and the
[mean ± SD walkthrough](../extending/sample-recipe.md) implements it end to end.
