# Exploring with `sigmark`

A familiar workflow is to inspect a comparison table before deciding how to draw it. With the [shared controls](controls.md) in place, `sigmark` lets you keep the same data and statistical declaration for both steps. We will also distinguish changing the question from merely changing its annotation.

A `sigmark` is a lazy statistical declaration. It is not a graphical layer that
sprinkles stars onto arbitrary Makie plots. Attach it after the long-form data
and mappings, inspect it with `analysis`, and attach a compatible statistical
visual when ready.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
spec = data(table) * mapping(:group, :response; color=:group) *
    sigmark(test=:welch_anova, posthoc=:tamhane)
result = analysis(spec)
result
```

## Move from exploration to a figure

```@example lesson
figure = draw(spec * visual(SBoxPlot; result, marks=:cld);
    axis=(ylabel="Response",), figure=(size=(760, 430),))
save("sigmark.svg", figure)
nothing # hide
```

![A declared analysis reused in a colored boxplot](sigmark.svg)

Passing `result` prevents a second inference run. Omitting it means `draw` executes
the declaration again. Either route keeps inference controls separate from
`marks=:cld`, colors, or other visual options.

## Direct calls and declarations

```@example lesson
direct = compute_stats(table.group, table.response;
    test=:welch_anova, posthoc=:tamhane)
statistical_table(direct; component=:comparisons)
```

AoG comparisons default to sorted comparison keys, preserving ordered categorical
levels. Native vector calls preserve first appearance unless `order` is supplied.
Use an explicit `order` when effect direction or a reference group matters; do
not depend on incidental input-row order to define a scientific hypothesis.

One response mapping declares a one-sample analysis. Two positional mappings
declare comparison groups and a response. Facets and dodge are covered in
[partitions](partitions.md). Wide/pregrouped inputs and ambiguous `group` mappings
are rejected. Call `analysis` before attaching a visual or a data-changing AoG
transformation; synchronized recipe filtering still handles missing observations.
