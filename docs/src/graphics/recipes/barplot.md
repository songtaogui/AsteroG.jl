# Mean Bars

When the mean is the intended summary, choose a bar and explicitly describe its uncertainty interval. Use [bar + swarm](bar-swarm.md) instead when the underlying observations must remain visible. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Display a mean with an explicitly identified spread/error summary.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
ticks = (xticks=(1:3, unique(groups)), ylabel="Response")
figure, axis, plot = sbarplot(groups, values; result, marks=:cld, error=:sd, color=:steelblue, axis=ticks, figure=(size=(760, 430),))
save("barplot.svg", figure)
nothing # hide
```

![Mean Bars with explicit statistical annotations](barplot.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

The default `error=:sem` shows standard error; `:sd` shows sample standard deviation. Neither is a confidence interval. A bar can hide distributional structure, so prefer `SBarSwarm` when the observations matter.

## AoG and Result Reuse

Use `data(table) * mapping(:group, :response; color=:group) *
visual(SBarPlot; test=:welch_anova, posthoc=:tamhane)` for AoG drawing.
For exploration, insert `sigmark(...)` and consume it with `analysis`. Reuse
its result explicitly when drawing; see [partitions](../../analysis/partitions.md)
for facet and dodge families.
## SD and SEM Answer Different Descriptive Questions

```@example lesson
figure = Figure(size=(1000, 430))
for (index, error) in enumerate((:sd, :sem))
    axis = Axis(figure[1, index]; title="error = $error", xticks=(1:3, unique(groups)), ylabel="Response")
    sbarplot!(axis, groups, values; result, error, marks=:cld, color=(:steelblue, 0.65))
end
save("spread-comparison.svg", figure)
nothing # hide
```

![Sample standard deviations versus standard errors around the same group means](spread-comparison.svg)

SD describes within-group spread; SEM describes estimated uncertainty in the mean.
Neither displayed interval is automatically a confidence interval, and changing
`error` does not recompute the stored test. Name the displayed quantity in a caption.


## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sbarplot))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
