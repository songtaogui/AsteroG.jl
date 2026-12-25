# Coefficient Plots

A fitted curve is useful for prediction, but which terms account for the model relationship? Coefficient intervals expose those terms on their modeling scale and complement the [regression curve](regression.md). This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

`SCoefficient` shows fixed-effect estimates with the fitted model's individual
confidence intervals. Term selection is display-only: it neither refits the
model nor adjusts p-values for the displayed subset.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using GLM, StatsModels
table = DataFrame(x=repeat(collect(1.:12.), 2),
    group=repeat(["A", "B"], inner=12),
    y=[2 + 0.8value + 0.45group * value + sin(value)
        for group in 0:1 for value in 1:12])
result = compute_regression(table, @formula(y ~ x * group))
figure, axis, plot = scoefficient(result; show_intercept=false,
    figure=(size=(850, 370),))
save("coefficients.svg", figure)
nothing # hide
```

![Selected fixed-effect estimates and individual confidence intervals](coefficients.svg)

## Make Scale and Selection Explicit

Use `terms` for an ordered vector of exact coefficient names. `reference=0.0`
sets the default dashed reference line. GLM coefficients stay on the link scale;
there is no implicit exponentiation into odds ratios. LMM coefficients are fixed
effects, not random-effect variances.

The non-mutating `scoefficient` constructor supplies coefficient-name y ticks.
When adding `scoefficient!` to an existing axis, configure that axis's ticks for
the selected terms yourself. `statistical_results(plot)` returns the complete
model, not merely the displayed coefficient subset.

```@example lesson
statistical_results(plot; format=:table)
```

## Model Scale or Ratio Scale?

For supported log/logit GLMs, `effect_scale=:ratio` transforms estimates and both
interval endpoints together, and changes the default reference from zero to one.
This does not change coefficient p-values. Intercepts represent baseline odds or
means; interaction terms represent ratios of ratios, not ordinary group effects.
The [effects tutorial](../../analysis/regression-effects.md) gives a complete
binary-response example alongside the corresponding probability curve.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.scoefficient))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
