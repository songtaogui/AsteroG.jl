# Ridgeline Distributions

When many [violins](violin.md) feel crowded, ridges place group distributions on
parallel baselines. Their overlap and density scaling are visual choices. The
statistical question remains a comparison of the original observations, using
the same result protocol as the other grouped recipes.

## A Common Grid, Explicit Bandwidth, Reusable Result

```@example ridges
using AsteroG, CairoMakie, DataFrames, Statistics
groups = repeat(["A","B","C"],inner=24)
measurements = [2group + group*sin(index) + index/10
    for group in 1:3 for index in 1:24]
result = compute_stats(groups,measurements; posthoc=:tamhane)
figure = Figure(size=(1050,520))
for (column, normalization) in enumerate((:peak,:density))
    axis = Axis(figure[1,column]; xlabel="Response", yticks=(1:3,["A","B","C"]),
        title=string(normalization))
    sridge!(axis,groups,measurements; result, marks=:cld, bandwidth=0.65,
        normalization, quantiles=(0.25,0.5,0.75), color=(:teal,0.55))
end
save("ridge-normalization.svg",figure)
nothing # hide
```

![Equal peak heights versus a common density-height scale](ridge-normalization.svg)

`normalization=:peak` makes each ridge equally high. `:density` applies one common
height scale, preserving differences in peak density. Neither is a sample-size
encoding. Counts are reported separately.

The default bandwidth is a pooled Silverman-style estimate; an explicit positive
number sets the same Gaussian bandwidth for every group. All ridges share a grid.
The displayed grid extends three bandwidths beyond the observed range, but this
tail truncation does not remove observations from inference.

## Overlap Changes Layout, Not Evidence

```@example ridges
figure = Figure(size=(1050,470))
for (column, overlap) in enumerate((0.55,1.2))
    axis = Axis(figure[1,column]; xlabel="Response",yticks=(1:3,["A","B","C"]),
        title="overlap = $overlap")
    sridge!(axis,groups,measurements; test=:none, overlap,
        show_n=false, quantiles=(), color=(:steelblue,0.5))
end
save("ridge-overlap.svg",figure)
nothing # hide
```

![Small and large ridge overlap with the same measurements](ridge-overlap.svg)

An overall test is reported in the panel summary rather than in a long label to
the right of the distributions. Complete compatible post-hoc families can use
CLD. Letters sit outside the common density range; shared letters indicate
nonrejection, not equivalence. A few explicitly chosen brackets can be useful,
but all-pair brackets become difficult to read with many ridges.

```@example ridges
figure, axis, plot = sridge(groups,measurements;
    axis=(xlabel="Response",yticks=(1:3,["A","B","C"])),
    figure=(size=(800,480),))
save("ridge-overall.svg",figure)
nothing # hide
```

![The default overall test stays in the panel summary instead of widening the response axis](ridge-overall.svg)

## Use the Ordinary AoG Mapping

```@example ridges
using AlgebraOfGraphics
table = DataFrame(group=groups,response=measurements)
figure = draw(data(table)*mapping(:group,:response; color=:group)*
    sigmark(posthoc=:tamhane)*visual(SRidge; marks=:cld);
    figure=(size=(820,500),))
save("ridge-aog.svg",figure)
nothing # hide
```

![Ridgeline groups with AoG scales and the shared statistical declaration](ridge-aog.svg)

Orientation defaults to horizontal responses. Explicit `orientation=:vertical`
swaps axes. Category order and group/dodge comparisons continue to follow the
[shared grouping rules](../../analysis/partitions.md), not the KDE peak order.

## Detailed Parameter Reference

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sridge))
start = findfirst("# Arguments",text)
finish = findfirst("# Returns",text)
Markdown.parse(replace(text[first(start):prevind(text,first(finish))],
    r"(?m)^# ([^\n]+)" => s"**\1**"))
```
