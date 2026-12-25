# Empirical Cumulative Distributions

A density estimate depends on a bandwidth and a histogram on bin edges. When you
want to see the cumulative fraction of observations without either choice, use
`SECDF`. This complements the [density](density.md) and [histogram](histogram.md)
views rather than replacing their different questions.

## Read the Exact Steps

```@example ecdf
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames
observations = [1.,1,2,2,2,3,4,5,8,9]
figure, axis, plot = secdf(observations; test=:none,
    axis=(xlabel="Response", ylabel="Cumulative proportion"),
    figure=(size=(720,440),))
save("ecdf.svg", figure)
nothing # hide
```

![An ECDF with tied observations and exact jumps](ecdf.svg)

Tied values produce one jump with their combined mass. The final cumulative
probability is one. The curve is right-continuous; the vertical segments show
the discontinuities, not observations interpolated between response values.
There is no confidence band unless a separate, explicitly defined construction
is supplied by the user.

## Overlay Descriptive Groups with AoG

```@example ecdf
table = DataFrame(value=[observations; observations .+ 2],
    group=repeat(["Reference","Shifted"],inner=length(observations)))
figure = draw(data(table)*mapping(:value; color=:group)*visual(SECDF;
    test=:none, show_n=false); figure=(size=(760,440),))
save("ecdf-groups.svg", figure)
nothing # hide
```

![Two descriptive ECDFs with AoG color grouping](ecdf-groups.svg)

Each one-column AoG subgroup is a separate one-sample recipe. This overlay does
**not** silently run a between-group distribution test. If you request a
one-sample test with `sigmark`, each subgroup receives its own analysis, just as
with `SDensity`. For overlaid curves, disable repeated count labels or put the
groups in facets.

## Keep the Hypothesis Explicit

```@example ecdf
figure, axis, plot = secdf(observations; test=:one_sample_t, null=3,
    report=:detailed, axis=(xlabel="Response", ylabel="Cumulative proportion"),
    figure=(size=(760,480),))
save("ecdf-reference.svg", figure)
nothing # hide
```

![An ECDF alongside an explicitly requested population-mean test](ecdf-reference.svg)

The test concerns the mean, not whether the displayed staircase resembles a
particular distribution. To compare quantile shapes, continue to [QQ plots](qq.md).

## Detailed Parameter Reference

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.secdf))
start = findfirst("# Arguments",text)
finish = findfirst("# Returns",text)
Markdown.parse(replace(text[first(start):prevind(text,first(finish))],
    r"(?m)^# ([^\n]+)" => s"**\1**"))
```
