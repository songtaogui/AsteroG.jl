# Probabilities, Effects, and Model Diagnostics

The [regression chapter](regression.md) explains formulas and fitting scope. Once
a model is fitted, the next question is not “which p-value should I print?” but
“which quantity answers my question?” This chapter applies the
[reporting semantics](reporting.md) to a binary-response model, then distinguishes
uncertainty in a mean from uncertainty in a future observation.

## Fit Once; Interpret on the Appropriate Scale

GLM remains an optional backend. Load it explicitly; these examples do not add
a second fitting path or a logistic-regression-specific mark.

```@example effects
using AsteroG, CairoMakie, DataFrames, GLM, StatsModels, Distributions
table = DataFrame(dose=repeat([-2.,-1,0,1,2], inner=8),
    response=Float64[0,0,0,0,0,0,0,1,
        0,0,0,0,0,1,1,1, 0,0,0,0,1,1,1,1,
        0,0,0,1,1,1,1,1, 0,1,1,1,1,1,1,1])
model = compute_regression(table, @formula(response ~ dose);
    model=:glm, family=Binomial())
select(regression_effects(model; scale=:ratio),
    :term, :effect, :effect_lower, :effect_upper, :effect_name, :pvalue)
```

With a binomial-logit model, the dose slope becomes an **odds ratio**. The
exponentiated intercept is **baseline odds**, not an odds ratio between groups.
Log-link models instead produce mean ratios. Interaction coefficients produce
ratios of ratios, with interpretations conditional on formula coding.

Do not call every exponentiated GLM coefficient an odds ratio. Unsupported links
are rejected by `scale=:ratio`. Original estimates and inference remain in the
result; `regression_effects` returns an additional, labelled view.

```@example effects
figure = Figure(size=(1050, 450))
probability_axis = Axis(figure[1,1]; xlabel="Dose", ylabel="Response probability",
    title="Response scale")
effect_axis = Axis(figure[1,2]; xlabel="Odds ratio", title="Conditional coefficient effect",
    yticks=([1], ["Dose"]), xscale=log10)
sregression!(probability_axis, table.dose, table.response;
    result=model, predictor=:dose, label_format=(:formula,), show_n=true)
scoefficient!(effect_axis, model; terms=["dose"], effect_scale=:ratio)
save("probability-and-effect.svg", figure)
nothing # hide
```

![A probability curve and an odds-ratio coefficient interval](probability-and-effect.svg)

The left band transforms the link-scale mean confidence limits to the response
scale. It is not a band containing 95% of individual binary outcomes. The right
interval transforms coefficient limits, with a null reference at **one**, not zero.

## State the Covariates Before Comparing Predictions

An odds ratio is not a probability difference. To ask how much predicted
probability changes between two stated doses, use paired rows of prediction data:

```@example effects
contrast = regression_contrast(model,
    DataFrame(dose=[1.0]), DataFrame(dose=[0.0]))
contrast
```

Each result is **first minus second**. The response-scale standard error uses the
delta method and the full coefficient covariance, including dependence between
the two predictions. It is not obtained by treating two confidence intervals as
independent, and it is not automatically an average marginal effect.

For models with additional predictors, put every required covariate in both
tables. Include the fitted offset column where applicable. `scale=:link` instead
compares linear predictors. The intervals are individual and the two-sided
p-values are unadjusted; displaying several contrasts does not define a correction
policy for the study.

Approximate delta intervals are not clipped to the natural bounds of a probability
difference. If approximation quality is questionable, do not interpret clipping
as a statistical remedy.

## Mean Confidence Versus Prediction Intervals

```@example effects
continuous = DataFrame(time=collect(1.:16.),
    response=[2 + 0.6index + sin(index) for index in 1:16])
linear = compute_regression(continuous, @formula(response ~ time))
figure = Figure(size=(1000, 430))
for (column, interval, title) in ((1,:mean_confidence,"Fitted mean"),
        (2,:prediction,"New independent observation"))
    axis = Axis(figure[1,column]; xlabel="Time", ylabel="Response", title)
    sregression!(axis, continuous.time, continuous.response; result=linear,
        predictor=:time, prediction_interval=interval)
end
save("interval-targets.svg", figure)
nothing # hide
```

![Mean confidence bands and wider new-observation prediction intervals](interval-targets.svg)

The second band includes residual variance. It is implemented for **unweighted
LM only**; requesting this interval for a GLM, weighted model, or LMM raises an
error. `predict_regression(...; interval=:prediction)` exposes the same numerical
result without plotting. `stderr_link` still identifies the mean standard error,
and the `interval` column records which limits were requested.

## Diagnose the Fitted Model, Not a Newly Fitted Copy

```@example effects
diagnostics = regression_diagnostics(linear)
first(diagnostics, 4)
```

```@example effects
panels = regdiagnostics(linear)
save("linear-diagnostics.svg", panels.figure)
nothing # hide
```

![LM residual, quantile, scale-location and influence diagnostics](linear-diagnostics.svg)

LM diagnostics include response or internally standardized residuals, leverage,
and Cook's distance. The QQ panel uses standardized residuals; it does not run an
automatic normality test.

```@example effects
panels = regdiagnostics(model; residual=:pearson)
save("glm-diagnostics.svg", panels.figure)
nothing # hide
```

![GLM Pearson residuals against fitted means and original row identity](glm-diagnostics.svg)

GLM defaults to deviance residuals and also accepts Pearson or response residuals.
It deliberately does not reuse an unqualified normal-reference four-panel LM
diagnostic. Original row indices are retained; the row panel is not a time-series
analysis. Weighted-model and LMM diagnostics are not yet supported: marginal,
conditional and weighted residual meanings must not be silently interchanged.

Next, [correlation](correlation.md) addresses a different question: association
between measurements without specifying a response model. For a slope difference,
continue using [joint model terms and contrasts](regression-comparisons.md), not
the significance of two separately fitted slopes.
