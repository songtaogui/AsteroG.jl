# Capabilities and Boundaries

AsteroG supports explicit analysis families, not an unrestricted pass-through to
every function in HypothesisTests or HypothesisTestsExtra. A backend function is
available only when its input/result semantics have an adapter.

## Registered sample methods

This list is generated from the package loaded for this documentation build:

```@example lesson
using AsteroG
list_tests()
```

```@example lesson
test_info(:welch_t)
```

The [one-sample](../analysis/one-sample.md), [two-sample](../analysis/two-sample.md),
and [multiple-group](../analysis/multiple-groups.md) chapters explain assumptions
and supported options. One-sample variance, general goodness-of-fit, and time-series
diagnostics are not currently exposed by this sample registry. Do not substitute
a superficially similar location test.

## Other families

| Family | Supported path | Important boundary |
|---|---|---|
| Cells | Residual/Fisher evidence, correction, cell CLD | Counts must form a valid table |
| Regression | LM and GLM, formula-driven inference and prediction | Models are not selected from plot colors |
| Mixed models | Gaussian LMM through MixedModels | Not GLMM; plotted predictions are fixed-effects population predictions |
| Correlation | Pearson and approximate Spearman; registry, sigmark, SScatter | Two-sided zero-correlation tests; no automatic regression curve or exact Spearman inference |
| Model effects | Coefficients, supported ratio effects, explicit prediction contrasts | Conditional settings are explicit; delta contrasts are not average marginal effects |
| Diagnostics | Unweighted LM and GLM tables and panels | No weighted/LMM diagnostic substitution and no automatic residual normality test |
| Distribution views | ECDF, theoretical/sample QQ and grouped ridges | Geometry does not automatically select a goodness-of-fit test |
| Marginal scatter | Interchangeable descriptive margins with one retained sample | Single-panel template; use SScatter for AoG facets |
| AoG partitions | Facets and explicit group/dodge roles | No automatic correction across panels |
| Rank shift | Two condition-specific analyses and identity links | Not a test of rank change |

## Deliberate restrictions

Automatic selection is a documented rule, not an assumption-checking engine.
Default confidence bands on fitted curves are not individual prediction intervals;
the latter require an explicit request and currently support unweighted LM only.
CLD letters are not evidence of equivalence. Missing-row removal is not a remedy
for informative missingness. New inference families need preparation, result, and
presentation contracts; adding a symbol alone is not sufficient.
