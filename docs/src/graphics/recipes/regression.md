# Regression Curves and Confidence Bands

How should a fitted relationship and its uncertainty appear next to the observations? Bring a [formula-based result](../../analysis/regression.md) to the plot rather than inferring a model from its color groups. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

`SRegression` consumes a fitted `RegressionResult`; its direct plotting method
never refits. The `regmark` bridge fits lazily and provides the result and predictor
identity to the visual.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using GLM, StatsModels
table = DataFrame(x=repeat(collect(1.:12.), 2),
    group=repeat(["A", "B"], inner=12),
    y=[2 + 0.8value + 0.45group * value + sin(value)
        for group in 0:1 for value in 1:12])
spec = data(table) * mapping(:x, :y; color=:group) * regmark(@formula(y ~ x * group))
result = analysis(spec)
interaction = only(filter(term -> occursin(" & ", term), result.coefficients.term))
figure = draw(spec * visual(SRegression; result,
    annotation_coefficient=interaction, label_format=(:effect, :statistic, :pvalue));
    figure=(size=(850, 470),))
save("regression.svg", figure)
nothing # hide
```

![Joint model curves with an explicitly selected slope-difference annotation](regression.svg)

## Predictions Need a Defined Setting

The generated grid spans observed x. Other varying covariates require explicit
`at=(covariate=value,)` or an entire `prediction_data` table. In AoG, mapped color
and panel variables set the corresponding prediction values. Unspecified varying
covariates cause an error rather than being averaged.

The default band is a pointwise mean confidence interval. For unweighted LM,
`prediction_interval=:prediction` instead describes a new independent observation.
That option is rejected for GLM/LMM and weighted models. `prediction_scale=:link` hides
raw response observations because they are on a different scale. LMM curves use
population fixed effects, not conditional subject effects.

## Separate Appearance from Inference

`point_color`/`point_alpha` control observations independently of the fitted line.
`show_band=false` hides the band without changing the model. Use
`label_format=(:equation,)` for numerical coefficients on the model scale, but
prefer concise labels for large models. Coefficient p-values require an explicit
`annotation_coefficient`; the recipe never chooses a favorite slope for you.

`effect_scale=:ratio` transforms supported log/logit GLM coefficient annotations,
not the curve's prediction scale. `show_n` independently controls model-row counts.
The [effects and diagnostics tutorial](../../analysis/regression-effects.md)
compares probability curves, ratio effects, conditional prediction differences,
mean intervals, prediction intervals and model-specific diagnostic panels.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sregression))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
