# Formula-Based Regression with `regmark`

A group comparison is not enough when the response changes with a continuous predictor or several covariates. We now move from sample and cell questions to a model formula, while keeping the declare–inspect–draw workflow. Learn how one fitted model generates curves here before [testing slope differences](regression-comparisons.md).

The formula defines a model; the mapping defines how to show it. `regmark` keeps
that model declaration lazy until `analysis` or drawing consumes it.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using GLM, StatsModels
table = DataFrame(x=repeat(collect(1.:12.), 2),
    group=repeat(["A", "B"], inner=12),
    y=[2 + 0.8value + 0.45group * value + sin(value)
        for group in 0:1 for value in 1:12])
spec = data(table) * mapping(:x, :y; color=:group) *
    regmark(@formula(y ~ x * group); model=:lm)
result = analysis(spec)
statistical_table(result)
```

```@example lesson
figure = draw(spec * visual(SRegression; result);
    figure=(size=(800, 450),))
save("joint-model.svg", figure)
nothing # hide
```

![Two group-specific curves from one interaction model](joint-model.svg)

## Explicit model choice

### Load only the backend you need

GLM and MixedModels are **optional Julia package extensions** of AsteroG, not a
promise that every modeling backend is present in your environment. Install the
required package in your active environment and explicitly load it before fitting:

```julia
using AsteroG, GLM, StatsModels       # activates LM and GLM support
# or, for Gaussian mixed models:
using AsteroG, MixedModels, StatsModels
```

For example, `using Pkg; Pkg.add("GLM")` installs the LM/GLM backend if it is not
already present. Load MixedModels analogously for LMM. A dependency may have
already loaded GLM transitively, but explicit loading makes the intended backend
clear without relying on that detail. A formula alone does not activate a backend.
Unlike these modeling extensions, SwarmMakie is a normal
dependency and does not require an extra user-side load for swarm recipes.

| Model | Backend | Required choices |
|---|---|---|
| `:lm` | GLM | Numerical response and formula; optional weights/contrasts |
| `:glm` | GLM | Explicit distribution family; optional link, weights, offset |
| `:lmm` | MixedModels | Gaussian mixed-model formula; ML/REML choice |

Load `GLM` or `MixedModels` before using the corresponding backend. There is no
automatic model-family selection. `contrasts` configures categorical coding;
`fit_options` carries supported backend fitting controls.

## Read a formula as a scientific model

Formula names refer to columns of the **input table**, not axis labels or the
positional order of `mapping`. The left side is the response; the right side
describes model terms. The intercept is included by default.

| Formula | Meaning |
|---|---|
| `@formula(y ~ x)` | One numerical predictor and an intercept |
| `@formula(y ~ x + group)` | Group offsets with one common x slope |
| `@formula(y ~ x * group)` | `x + group + x & group`: group-specific offsets and slopes |
| `@formula(y ~ x & group)` | Interaction term without automatically adding both main effects |
| `@formula(y ~ 0 + x)` | No intercept; use only when justified by the model |
| `@formula(y ~ x + (1 | subject))` | LMM with a subject-specific random intercept; requires MixedModels |

A numeric column is a numeric predictor even if its values happen to be 1, 2,
and 3. Use strings or categorical columns for categorical effects; use
`contrasts` when an explicit coding/reference scheme is important. In an
interaction model, the x coefficient is the reference group's slope and the
interaction coefficient describes its difference from another group's slope
under that coding. Always inspect coefficient names before requesting a test.

For additional varying predictors, supply `at` when constructing prediction
curves; AsteroG does not silently fix them at their means. Offsets and weights
are explicit fitting inputs, not graphical aesthetics. For the broader formula
language and categorical coding, consult the
[StatsModels formula guide](https://juliastats.org/StatsModels.jl/stable/formula/).

### The same mapping, two different questions

```@example lesson
figure = Figure(size=(1100, 430))
for (index, formula) in enumerate((@formula(y ~ x + group), @formula(y ~ x * group)))
    model_spec = data(table) * mapping(:x, :y; color=:group) * regmark(formula; model=:lm)
    draw!(figure[1, index], model_spec * visual(SRegression);
        axis=(title=index == 1 ? "Common slope: x + group" : "Different slopes: x * group",))
end
save("formula-comparison.svg", figure)
nothing # hide
```

![A common-slope model and an interaction model applied to identical observations](formula-comparison.svg)

The mapping is identical; only the formula changes the modeled relationship.
The [slope-comparison chapter](regression-comparisons.md) tests that change rather
than deciding from the appearance of these curves.

## Fitting scope and missing observations

`fit_scope=:panel` fits each row/column/layout facet independently. `:all` fits
one model across the table and shares it across panels. A color mapping alone
never partitions the fit. Put the group and its interaction in the formula when
those effects belong in the model.

Missing rows are removed jointly across formula inputs, weights, and offsets.
The result retains a data snapshot and original row indices. Reusing it with
incompatible formula inputs fails rather than silently refitting.

## A binary-response GLM

```@example lesson
using Distributions
binary = DataFrame(x=collect(range(-2., 2.; length=60)),
    y=Float64[mod(index, 5) < (index / 60 * 3 + 0.5) for index in 1:60])
glm_result = compute_regression(binary, @formula(y ~ x);
    model=:glm, family=Binomial())
statistical_table(glm_result)
```

```@example lesson
figure, _, _ = sregression(binary.x, binary.y; result=glm_result, predictor=:x,
    axis=(xlabel="Predictor", ylabel="Response probability", title="A binomial GLM"),
    figure=(size=(800, 440),))
save("binomial.svg", figure)
nothing # hide
```

![Binomial observations with a fitted probability curve and mean confidence band](binomial.svg)

These are synthetic illustration data. An omitted GLM link uses the family's
canonical link. Coefficients remain on the link scale; prediction can return
response or link scale. Individual coefficient p-values are unadjusted.

Next: interpret [probabilities, effects, intervals and diagnostics](regression-effects.md),
[test slope differences](regression-comparisons.md), or configure
[regression graphics](../graphics/recipes/regression.md).
