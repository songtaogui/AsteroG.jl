# Quantile–Quantile Comparisons

An [ECDF](ecdf.md) asks what fraction lies below a value. A QQ plot instead asks
which values occur at matching cumulative probabilities. Its reference line is
a visual aid, not a statistical acceptance boundary.

## Specify the Reference and the Line

```@example qq
using AsteroG, CairoMakie, Distributions
observations = [2 + 1.5quantile(Normal(),(index-0.5)/40) + 0.15sin(index)
    for index in 1:40]
figure = Figure(size=(1000,430))
for (column, line, title) in ((1,:identity,"Identity line"),
        (2,:quartiles,"Quartile line"))
    axis = Axis(figure[1,column]; xlabel="Standard-normal quantile",
        ylabel="Observed quantile", title)
    sqq!(axis,observations; line)
end
save("qq-lines.svg",figure)
nothing # hide
```

![Identity and quartile reference lines answer different visual questions](qq-lines.svg)

The identity line compares location and scale with the specified reference. The
quartile line passes through the 25th and 75th percentile pairs, making departures
in shape easier to inspect despite different locations or scales. The points do
not change when the line changes. A degenerate reference interquartile range
cannot define a quartile line; choose `line=:identity` or `:none` instead.

The default reference is a fully specified standard normal. AsteroG does not
silently fit its parameters, then reuse a goodness-of-fit calibration for known
parameters. No normality test is automatically attached.

## Compare Two Samples Geometrically

```@example qq
reference = [quantile(Normal(),(index-0.5)/60) for index in 1:60]
figure, axis, plot = sqq(observations; reference_sample=reference,
    axis=(xlabel="Reference-sample quantile",ylabel="Observed quantile"),
    figure=(size=(720,440),))
save("qq-samples.svg",figure)
nothing # hide
```

![Samples of different sizes compared at common plotting probabilities](qq-samples.svg)

The reference sample may have a different size. Its quantiles are evaluated at
the plotted sample's `(rank - 0.5)/n` probabilities. `reference_sample` controls
geometry only; it does not change an explicitly requested one-sample hypothesis
into a two-sample test. The displayed `n` counts the plotted sample, not both
vectors combined.

For model residuals, prefer [model-specific diagnostics](../../analysis/regression-effects.md)
over passing arbitrary residuals to a normality test. A residual's definition
depends on the fitted model.

## Detailed Parameter Reference

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sqq))
start = findfirst("# Arguments",text)
finish = findfirst("# Returns",text)
Markdown.parse(replace(text[first(start):prevind(text,first(finish))],
    r"(?m)^# ([^\n]+)" => s"**\1**"))
```
