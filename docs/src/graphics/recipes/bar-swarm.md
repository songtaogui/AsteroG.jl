# Bars and Swarms

A mean bar alone hides the data supporting it. Add individually visible observations and choose their placement independently of the bar color. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Combine a mean summary with visible individual observations.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = sbarswarm(groups, values; result, marks=:cld, color=(:steelblue, 0.55), axis=ticks, figure=(size=(760, 430),))
save("bar-swarm.svg", figure)
nothing # hide
```

![Bars and Swarms with explicit statistical annotations](bar-swarm.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Swarm points default to black independently of the bar color. Set `swarm_color` to change only those points. This is deliberate: a common bar/scatter color can hide the observations. The error definition is a body control, not a change to the statistical family.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SBarSwarm; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sbarswarm))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
