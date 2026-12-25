# Mean Intervals

Would a compact point-and-interval view communicate group means better than filled bars? Choose the spread measure explicitly and keep it distinct from inferential confidence intervals. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Show mean points and SD/SEM intervals without a filled bar.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = serrorbar(groups, values; result, marks=:cld, error=:sd, color=:teal, axis=ticks, figure=(size=(760, 430),))
save("errorbar.svg", figure)
nothing # hide
```

![Mean Intervals with explicit statistical annotations](errorbar.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Switch `error=:sd` to `:sem` to change the descriptive interval, not the analysis. Marker and line sizes control legibility. The annotation anchors follow the displayed summary extent, rather than assuming a boxplot maximum.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SErrorBar; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.serrorbar))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
