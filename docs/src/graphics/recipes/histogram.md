# Histogram

How do bin choices change your view of the same sample? Keep the one-sample analysis fixed while inspecting frequency, shape, and the position of mean and median. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Bin observations for display, but test the original observations.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
figure, axis, plot = shistogram(values; test=:sign, null=2., bins=9, figure=(size=(760, 420),))
save("histogram.svg", figure)
nothing # hide
```

![Histogram with explicit statistical annotations](histogram.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Compare `bins=6` with `bins=18`: binning changes the shape, not the test. Use `summaries=(:mean,)` to retain only the mean guide. `test=:none` makes the plot descriptive; `marks=:none` merely hides available inference.

## See the Effect of Binning

```@example lesson
result = compute_stats(values; test=:sign, null=2.)
figure = Figure(size=(1100, 400))
for (index, bins) in enumerate((6, 12, 24))
    axis = Axis(figure[1, index]; title="$bins bins", xlabel="Response", ylabel="Count")
    shistogram!(axis, values; result, bins)
end
save("bin-comparison.svg", figure)
nothing # hide
```

![Different bin counts with identical observations and one-sample inference](bin-comparison.svg)

Each panel retains the same test. Thin dark borders (`strokewidth=0.8`,
`strokecolor=:gray30`) separate neighboring bins by default. Set `strokewidth=0`
when a borderless display is deliberate. Mean and median guides are dashed red
and blue; a guide is a descriptive statistic, not another hypothesis test.

## AoG and Result Reuse

Use `data(table) * mapping(:response) * sigmark(null=...)` for exploration,
then attach `visual(SHistogram)`. Categorical color partitions one-sample
analyses; facets partition by panel identity.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.shistogram))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
