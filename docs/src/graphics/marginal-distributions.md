# Scatter Plots with Marginal Distributions

After inspecting a [scatter plot](recipes/scatter.md), you may want to see whether
its association is accompanied by skewness, clusters, or a restricted range.
`sscatterstats` combines the center with two descriptive marginals. It is a
multi-axis template, not a single-axis Makie recipe pretending to own a layout.

## Start with Histograms

```@example margins
using AsteroG, CairoMakie
horizontal = collect(1.:30.)
vertical = [index/3 + 2sin(index) for index in 1:30]
panel = sscatterstats(horizontal,vertical;
    scatter=(report=:detailed,),
    axis=(xlabel="Length",ylabel="Mass"))
save("marginal-histograms.svg",panel.figure)
nothing # hide
```

![A correlation scatter with the default histogram marginals](marginal-histograms.svg)

The template computes or reuses one `CorrelationResult`. The central plot and
both margins use its retained x-y pairs. A missing x value removes that row from
the y marginal too. Otherwise the three panels would describe different samples
while appearing to belong to one analysis.

## Replace Either Margin Independently

```@example margins
panel = sscatterstats(horizontal,vertical;
    marginal_x=(recipe=:density,options=(color=(:teal,0.4),)),
    marginal_y=(recipe=:box,options=(color=(:coral,0.5),)),
    axis=(xlabel="Length",ylabel="Mass"))
save("marginal-density-box.svg",panel.figure)
nothing # hide
```

![A density above the scatter and a boxplot on its right](marginal-density-box.svg)

Built-in choices are `:histogram`, `:density`, `:ecdf`, `:box`, `:rug`, and
`:none`. Supply `(recipe=..., options=(;))` for body-specific options, such as
histogram `bins`. Marginal directions are managed by the template so both axes
remain aligned with the central measurements.

```@example margins
panel = sscatterstats(horizontal,vertical;
    marginal_x=:ecdf,marginal_y=:rug,
    axis=(xlabel="Length",ylabel="Mass"))
save("marginal-ecdf-rug.svg",panel.figure)
nothing # hide
```

![ECDF and rug alternatives with unchanged correlation inference](marginal-ecdf-rug.svg)

The marginals are descriptive. They do not run extra one-sample tests, fit another
regression, or apply a new missing-value mask. Central statistical controls belong
on `sscatterstats`, while `scatter=(;)` contains presentation controls only.

## A Small Extension Contract

A custom marginal is a callback with the signature:

```@example margins
function marginal_histogram!(axis, values, orientation; bins=10, color=(:teal,0.4))
    hist!(axis,values; bins,color,direction=orientation == :horizontal ? :y : :x)
end
panel = sscatterstats(horizontal,vertical;
    marginal_x=(recipe=marginal_histogram!,options=(bins=8,)),marginal_y=:rug)
save("marginal-callback.svg",panel.figure)
nothing # hide
```

![A user-defined marginal callback sharing the template's retained sample](marginal-callback.svg)

Here `orientation=:horizontal` means that the values lie along x (top margin);
`:vertical` means they lie along y (right margin). This is a role contract, not a
promise that every Makie function accepts identical arguments. Wrap the native
function when necessary, and do not silently filter the supplied values.

The return value contains `figure`, named `axes`, named `plots`, and `result`.
For faceted correlation use AoG with `SScatter`; this template deliberately
supports a single panel rather than silently changing facet inference semantics.
This distinction is the same one used by the [rank-shift template](rank-shift.md):
analysis, single-axis bodies, and multi-axis orchestration have different jobs.

## Detailed Parameter Reference

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sscatterstats))
start = findfirst("# Arguments",text)
finish = findfirst("# Returns",text)
Markdown.parse(replace(text[first(start):prevind(text,first(finish))],
    r"(?m)^# ([^\n]+)" => s"**\1**"))
```
