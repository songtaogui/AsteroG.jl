# Are the Slopes Different?

The [regression chapter](regression.md) produced curves for two groups from a single formula. A visible difference between those curves raises a new question: which coefficient or joint hypothesis measures that difference? Here we test the interaction explicitly, rather than comparing separate p-values or judging overlapping bands.

“Significant in A, not significant in B” is not a test that the slopes differ.
Fit a joint model and test the interaction, or compare nested common-slope and
different-slope models on the same observations.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using GLM, StatsModels
table = DataFrame(x=repeat(collect(1.:12.), 2),
    group=repeat(["A", "B"], inner=12),
    y=[2 + 0.8value + 0.45group * value + sin(value)
        for group in 0:1 for value in 1:12])
full = compute_regression(table, @formula(y ~ x * group))
reduced = compute_regression(table, @formula(y ~ x + group))
interaction = only(filter(term -> occursin(" & ", term), full.coefficients.term))
regression_test(full; coefficients=interaction)
```

Read exact coefficient names from the fitted result. Coding conventions determine
which coefficient represents which contrast; do not guess a name in a multi-level
interaction model.

```@example lesson
compare_models(reduced, full)
```

```@example lesson
figure, _, _ = scoefficient(full; show_intercept=false,
    figure=(size=(850, 370),))
save("interaction.svg", figure)
nothing # hide
```

![Interaction and main-effect estimates with individual confidence intervals](interaction.svg)

## General linear hypotheses

`regression_test(result; contrast=matrix, null=...)` tests linear combinations in
coefficient-table order. A vector specifies one contrast; a full-row-rank matrix
specifies a joint hypothesis. Supply either coefficient names or a contrast, not
both. LM uses an F reference; GLM/LMM use asymptotic chi-square Wald inference.

## Model comparisons have boundaries

`compare_models` requires the same model kind, rows, response, weights/offsets,
compatible data, and nested fixed-effect design. Its automatic choice is an
extra-sum-of-squares F test for LM and likelihood-ratio test for GLM/LMM. It does
not refit models to a new shared complete-case sample behind your back. GLM
family/link must match; LMM comparisons have the additional
[ML and random-structure requirements](mixed-models-and-prediction.md).
