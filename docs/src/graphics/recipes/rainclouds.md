# Rainclouds

Do you need the density, compact summary, and individual values together? A raincloud combines them, but it still represents one analysis rather than three separate tests. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Combine distribution shape, a compact summary, and observations.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = srainclouds(groups, values; result, marks=:cld, color=(:teal, 0.65), axis=ticks, figure=(size=(820, 460),))
save("rainclouds.svg", figure)
nothing # hide
```

![Rainclouds with explicit statistical annotations](rainclouds.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Give categories more space before increasing component sizes. A stored result can be reused from boxes or violins; the added density and observations do not define extra hypothesis tests.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SRainClouds; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.
## Decide Whether the Box Adds Information

```@example lesson
figure = Figure(size=(1050, 440))
for (index, plot_boxplots) in enumerate((true, false))
    axis = Axis(figure[1, index]; title="plot_boxplots = $plot_boxplots",
        xticks=(1:3, unique(groups)), ylabel="Response")
    srainclouds!(axis, groups, values; result, plot_boxplots, marks=:cld,
        color=(:teal, 0.5))
end
save("raincloud-components.svg", figure)
nothing # hide
```

![Raincloud distributions with and without embedded box summaries](raincloud-components.svg)

Removing the embedded box simplifies the body, not the result or sample membership.
For dense studies, compare this combined view with a dedicated
[jitter or swarm](../jitter.md) rather than shrinking all components indefinitely.


## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.srainclouds))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
