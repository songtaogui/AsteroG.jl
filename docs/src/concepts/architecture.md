# A Grammar for Data, Questions, Results, and Graphics

The [motivation](why-asterog.md) leaves us with a practical requirement: changing a graphic must not silently change its question. Here we separate the objects that make that promise possible. Follow one declaration through execution and rendering, then learn how to keep its [result](results.md).

The central distinction is between **declaring an analysis**, **executing it**,
and **drawing its result**. Most users need only the public functions in the
following diagram, not an understanding of the source tree.

```mermaid
flowchart TB
    input["Observations + mappings"]

    subgraph declare["1 · Declare the question"]
        samples["sigmark(test, comparisons, …)"]
        models["regmark(formula; model, …)"]
    end

    input --> samples
    input --> models
    samples --> analyze["analysis(spec)"]
    models --> analyze

    subgraph compute["2 · Execute the analysis"]
        prepare["Prepare inputs"] --> plan["Resolve the statistical plan"]
        plan --> execute["Execute inference"]
        execute --> result["Inspectable result"]
    end

    analyze --> prepare
    result --> inspect["Inspect / export"]
    result --> visual["Compatible visual(result = …)"]

    subgraph render["3 · Draw without repeating inference"]
        visual --> graphic["Graphical body + statistical annotations"]
    end
```

The explicit-result route above makes reuse visible. Alternatively, attach a
compatible `visual(...)` directly to the declaration and call `draw`: AsteroG
executes the analysis as part of drawing. In either route, the same statistical
pipeline separates the question from its graphical presentation.

## Data roles are not paint choices

In `mapping(:sex, :body_mass_g; col=:species)`, the positional category identifies
comparison groups, the response supplies observations, and the facet partitions
the analysis. A grouped-sample `color` mapping normally styles observations; it
does not independently define a test family. With dodge, `compare` and `within`
make the comparison direction explicit.

For regression, the **formula** defines the model. Coloring by group draws curves
for that group from the joint model; it does not automatically fit unrelated
models. Use interactions to model different slopes.

## Distinct Input Contracts, One Inspectable Workflow

| Input | Direct computation | AoG declaration |
|---|---|---|
| Samples | `compute_stats(values)` or `compute_stats(groups, values)` | `sigmark(...)` |
| Count cells | `compute_cell_stats(counts)` / matrix `compute_stats` | Dedicated cell recipes and `statbubble` |
| Formula models | `compute_regression(table, formula)` | `regmark(formula; ...)` |
| Aligned measurements | `compute_correlation(x, y)` | `sigmark(test=:pearson)` or another correlation adapter |

`analysis` consumes a lazy sample/correlation/regression declaration. Attaching a visual
consumes it when drawing. Calling `analysis` and subsequently `draw` without
supplying `result` runs two computations: declaration reuse is not result caching.

## The main result structures

| Type | What it retains |
|---|---|
| `AnalysisResult` | Sample keys/counts, plan, overall and comparison records, backend objects |
| `ConditionalResult` | Separate sample families within category/dodge conditions |
| `AnalysisCollection` | Results indexed by facet identity |
| `CellResult` | Observed counts, keys, cell-wise inference and plan |
| `CellCLDResult` | Component-wise pairwise inference and aligned letters |
| `RegressionResult` | Formula, fitted model, coefficient table, retained data and provenance |
| `CorrelationResult` | Jointly retained measurements, original rows and normalized association inference |
| `StatisticalResults` | A common view returned by `statistical_results` |

Construct results through computation functions, not by assembling internal
fields. Their [inspection interfaces](results.md) are the useful starting point.

## Recipes, layers, and templates

A **recipe** draws within an axis (`SBoxPlot`, `SBubble`, `SRegression`). An
**AoG layer** binds data, mappings, transformations, and a visual. A **template**
coordinates multiple axes. `srankshift` returns a `PanelResult`; `sscatterstats`
and `regdiagnostics` return named containers exposing their figure, axes and
analysis/diagnostic data. A template is not an AoG visual.

This distinction keeps a complex figure from becoming one enormous recipe that
also owns statistical dispatch, categorical scales, and layout.

Between results and annotations is a shared [reporting layer](../analysis/reporting.md).
It preserves raw versus adjusted probabilities, interval targets and retained
sample counts. Recipes choose where the report belongs, not what the hypothesis
was. That is why changing a ridge bandwidth or a marginal histogram cannot alter
the analysis result.
