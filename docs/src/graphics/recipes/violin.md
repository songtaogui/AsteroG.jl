# Violins

Could similar boxplots conceal different distribution shapes? A violin adds a density estimate; its width and bandwidth control the picture rather than the statistical question. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Show distribution shape rather than only quartiles.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = sviolin(groups, values; result, marks=:cld, color=(:teal, 0.6), axis=ticks, figure=(size=(760, 430),))
save("violin.svg", figure)
nothing # hide
```

![Violins with explicit statistical annotations](violin.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Density bandwidth and normalization are body choices; inference still sees individual observations. Compare the same stored result with a boxplot. For many small groups, add observations with a supported combined body rather than interpreting a smooth silhouette as abundant data.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SViolin; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.
## Give Shape Enough Room

```@example lesson
figure = Figure(size=(1100, 420))
for (index, width) in enumerate((0.35, 0.6, 0.9))
    axis = Axis(figure[1, index]; title="width = $width", xticks=(1:3, unique(groups)), ylabel="Response")
    sviolin!(axis, groups, values; result, width, marks=:cld, color=(:teal, 0.55))
end
save("violin-widths.svg", figure)
nothing # hide
```

![Narrow, default, and broad violin allocations](violin-widths.svg)

This varies available category width, not sample size, density bandwidth, or
inference. The default is a compromise for readable inter-category spacing;
facets and dodge may call for a larger figure instead of broader bodies.


## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sviolin))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
