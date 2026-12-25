# Boxplots

How do locations and spreads differ across groups? Begin with compact summaries, then decide whether brackets or compact letters best communicate your comparison family. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Summarize group distributions while retaining raw observations for inference.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = sboxplot(groups, values; result, marks=:bracket, label_format=:pvalue, color=:steelblue, axis=ticks, figure=(size=(760, 430),))
save("boxplot.svg", figure)
nothing # hide
```

![Boxplots with explicit statistical annotations](boxplot.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Use `marks=:cld` for a complete supported post-hoc family, or `marks=:overall` for its primary question. `orientation=:horizontal` swaps category/response directions. Outlier visibility and box width follow the native body controls and do not change the observations tested.

## One Result, Three Annotations

```@example lesson
figure = Figure(size=(1150, 440))
for (index, marks) in enumerate((:overall, :bracket, :cld))
    axis = Axis(figure[1, index]; title="marks = $marks",
        xticks=(1:3, unique(groups)), ylabel="Response", limits=(0.5, 3.5, -1., 11.))
    sboxplot!(axis, groups, values; result, marks, color=(:steelblue, 0.7))
end
save("mark-comparison.svg", figure)
nothing # hide
```

![Overall, pairwise bracket, and compact-letter views of one analysis](mark-comparison.svg)

The overall label reports the primary hypothesis; brackets show pairwise
follow-ups; CLD compresses the complete follow-up family. Shared letters mean
nonrejection, not equality. Fixed limits make the bodies directly comparable
across all three panels. `width=0.6` leaves more space between category bodies;
use a wider value deliberately when a sparse panel needs it.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SBoxPlot; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sboxplot))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
