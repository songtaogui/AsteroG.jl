# Troubleshooting

## A statistical option is rejected

Check `test_info(test)` and the relevant family chapter. `test` selects a primary
method; `posthoc` selects a compatible follow-up. For example, use
`test=:welch_anova, posthoc=:tamhane`, not `test=:tamhane`. Use `siglevel`, not
visual `alpha`, for the significance threshold.

## The result differs after adding a facet or dodge

A facet defines a separate analysis partition. Dodge can be a condition or a
comparison role according to `compare`. Inspect `analysis(spec)` and its keyed
tables before drawing. See [partitioned analyses](../analysis/partitions.md).

## A precomputed result does not match the plot

Inspect original category keys, order, partitions, and cleaned observations. Do
not rewrite labels on a result to suppress a mismatch. The highest-priority
`result` argument is intended for deliberate reuse, not automatic refitting.

## Missing data still cause an error

Statistical recipes clean their statistical inputs; ordinary Makie recipes do not
inherit that behavior. Facet/group identifiers and formula variables have distinct
roles. See [missing observations](../analysis/missing-data.md) before applying a
whole-table `dropmissing`, which may remove rows for irrelevant columns.

## A curve needs values for other predictors

Specify prediction covariates through `at`. AsteroG does not silently substitute
averages for omitted covariates. Confirm that factor levels and model columns match
the fitted data. See [prediction](../analysis/mixed-models-and-prediction.md).

## Labels are clipped or too crowded

Increase figure dimensions, allow automatic limits, or show fewer comparisons.
Explicit axis limits take precedence over automatic annotation clearance. Inspect
the exported result and consider a table rather than dozens of brackets.

## A package fails to precompile

Restart Julia after changing environments or dependencies, then instantiate the
intended project in a fresh session. A dependency already loaded in another version
cannot be replaced by activating a project. Diagnose backend/package loading errors
separately from statistical recipe errors; do not edit dependency source files to
suppress a missing attribute or cache error.
