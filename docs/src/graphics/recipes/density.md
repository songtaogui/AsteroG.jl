# Density

How does a smooth distribution relate to a reference value? Start with the one-sample result, then vary smoothing and summary lines without changing that test. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

A smoothed distribution with an explicit reference question.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
figure, axis, plot = sdensity(values; test=:one_sample_t, null=2., figure=(size=(760, 420),))
save("density.svg", figure)
nothing # hide
```

![Density with explicit statistical annotations](density.svg)

## Read the Result

```@example lesson
statistical_results(plot; format=:table)
```

## Useful Variations

Change `bandwidth` to study smoothing while keeping the test fixed. Use `summaries=(:median,)` for only the median, or `summaries=()` for no guides. `direction=:y` draws the distribution along y. The default gray body and red/blue dashed guides separate summaries from the density.

## AoG and Result Reuse

Use `data(table) * mapping(:response) * sigmark(null=...)` for exploration,
then attach `visual(SDensity)`. Categorical color partitions one-sample
analyses; facets partition by panel identity.
## Smoothing Does Not Change the Test

```@example lesson
result = compute_stats(values; test=:sign, null=2.)
figure = Figure(size=(1100, 400))
for (index, bandwidth) in enumerate((0.2, 0.6, 1.2))
    axis = Axis(figure[1, index]; title="bandwidth = $bandwidth", xlabel="Response", ylabel="Density")
    sdensity!(axis, values; result, bandwidth)
end
save("bandwidth-comparison.svg", figure)
nothing # hide
```

![Three density bandwidths with the same test and summary lines](bandwidth-comparison.svg)

Small bandwidths expose local detail but can make a small sample look excessively
structured; large bandwidths smooth that detail away. The repeated statistical
annotation is intentional: no hypothesis is tested on the smoothed curve.


## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sdensity))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
