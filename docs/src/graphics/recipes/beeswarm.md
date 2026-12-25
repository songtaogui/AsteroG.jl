# Beeswarms

Are ties, outliers, or sample sizes hidden by a summary? Show the individual observations first, then use the [algorithm guide](../jitter.md) to choose how to separate them. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Keep every observation visible while showing group comparisons.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = sbeeswarm(groups, values; result, marks=:cld, color=:steelblue, axis=ticks, figure=(size=(760, 430),))
save("beeswarm.svg", figure)
nothing # hide
```

![Beeswarms with explicit statistical annotations](beeswarm.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Swarm support is loaded with AsteroG. See the [jitter guide](../jitter.md) for algorithm comparisons. Marker size and swarm positioning affect separation, not sample membership. Use a larger figure or smaller markers for dense groups; never discard observations merely to improve the swarm.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SBeeSwarm; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sbeeswarm))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
