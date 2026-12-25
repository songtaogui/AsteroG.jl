# Mixed Models and Prediction Boundaries

The [joint-model workflow](regression-comparisons.md) still needs a dependence model when the same subject contributes repeated measurements. This chapter adds subject-level random effects and explains what population predictions do—and do not—include. That distinction matters when choosing [regression graphics](../graphics/recipes/regression.md).

Repeated measurements need a model of their dependence. This synthetic example
uses a subject-specific random intercept. It is not a replacement for checking
whether a random slope or another covariance structure suits a real study.

Install and explicitly `using MixedModels` to activate the optional LMM extension.
Loading AsteroG or GLM alone is insufficient. The `@formula` syntax comes from
StatsModels; `(1 | subject)` adds a random intercept, while the fixed terms retain
the meaning introduced in the [formula guide](regression.md). This path supports
Gaussian LMMs, not generalized linear mixed models.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using MixedModels, StatsModels
table = DataFrame(subject=repeat(string.(1:10), inner=8),
    x=repeat(collect(1.:8.), 10),
    y=[3 + 1.5value + 0.8subject + sin(value * subject)
        for subject in 1:10 for value in 1:8])
result = compute_regression(table, @formula(y ~ x + (1 | subject)); model=:lmm)
statistical_table(result)
```

## ML, REML, and coefficient inference

The default is ML (`REML=false`). Set `fit_options=(REML=true,)` explicitly for
REML estimation. Comparing fixed-effect structures through `compare_models`
requires ML fits and an identical random-effect structure. Random-variance
boundary tests are not implemented.

LMM coefficient inference is asymptotic fixed-effect Wald inference, not a
finite-sample degrees-of-freedom approximation. Singular random covariance warns;
optimizer failure and invalid fixed-effect covariance require attention.

## Predictions must say what they predict

```@example lesson
grid = DataFrame(x=[2., 4., 6.])
predict_regression(result, grid)
```

```@example lesson
figure, _, _ = sregression(table.x, table.y; result, predictor=:x,
    axis=(title="Population mean; repeated-subject observations",),
    figure=(size=(800, 450),))
save("population.svg", figure)
nothing # hide
```

![Population fixed-effect LMM curve and mean confidence band](population.svg)

These are population/fixed-effect predictions. The band reflects fixed-effect
uncertainty, not subject random effects or future-observation variation. Conditional
subject predictions and prediction intervals are deliberately not substituted.

For GLM, `scale=:link` returns linear-predictor predictions and `:response`
transforms means and interval bounds through the inverse link. Supply all fixed
predictors in `newdata`; new offsets are required if the fitted model used them.
Invalid/nonfinite transformed intervals fail rather than being drawn misleadingly.

`SRegression` can construct a grid for one predictor, but other varying covariates
must be set with `at` or an explicit `prediction_data` table. It never silently
averages them. GLMM and simultaneous prediction bands are outside the current scope.
