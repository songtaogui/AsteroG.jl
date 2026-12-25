# Results You Can Inspect, Keep, and Reuse

The [architecture](architecture.md) separates a question from its picture. Suppose you want both a boxplot and a violin in a report: how can you verify that their annotations describe the same analysis? This chapter shows what to inspect and preserve before we [choose a test](test-catalogue.md).

Compute once when you want several graphics to represent exactly the same
analysis. A result is an inspectable object, not merely the strings drawn above
a plot.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
result
```

## Read the result before the stars

`result.plan` records the selected method and controls. `result.overall` and
`result.comparisons` separate the omnibus question from pairwise questions.
`result.backends` retains the underlying objects. Do not infer a backend's
meaning from its display label alone.

```@example lesson
statistical_table(result; component=:comparisons)
```

The table exposes effect estimates, raw/adjusted p-values, and available interval
information. A missing interval is not a zero-width interval. `component=:all`
also includes the overall hypothesis when present.

## Reuse across compatible geometries

```@example lesson
figure = Figure(size=(1000, 420))
left = Axis(figure[1, 1]; title="Boxes", xticks=(1:3, unique(groups)))
right = Axis(figure[1, 2]; title="Violins", xticks=(1:3, unique(groups)))
box = sboxplot!(left, groups, values; result, marks=:cld, color=:steelblue)
sviolin!(right, groups, values; result, marks=:cld, color=(:teal, 0.6))
@assert statistical_results(box; format=:raw) === result
save("reused.svg", figure)
nothing # hide
```

![One stored analysis rendered as boxes and violins](reused.svg)

`statistical_results(plot)` returns a structured view; `format=:raw` returns the
stored result, and `format=:table` exports its records without recomputation.

## Facets have keyed results

`AnalysisCollection` uses identities such as `(col="Adelie",)` rather than axis
positions. A collection stays a collection even if only one declared panel is
observed. See [partitions](../analysis/partitions.md) for a runnable example.

## Reuse has a validation boundary

Sample-result reuse checks group keys and counts. It does **not** prove that new
observations with the same counts equal the old observations. Keep the original
data and result together. Cell reuse validates observed counts and keys;
regression reuse validates formula inputs, retained rows, weights, and offsets.
Correlation reuse checks the multiset of complete x-y measurement pairs, so
reordering is allowed but changing partners is not.

## Keep objects; export records; preserve provenance

Keeping `result` in a Julia variable is sufficient for reuse in a session. For
portable reporting, export `statistical_table(result)` through your table-writing
tool of choice. Also preserve the input data, parameters/formula, and project
environment. A coefficient CSV is not a fitted model and cannot replace one for
prediction. AsteroG does not promise version-stable serialization of backend
objects across Julia/package upgrades.

With the result lifecycle in place, the next question is which method should
produce it. Continue to [Find the Right Test](test-catalogue.md) for the supported
families, their backends, and the searchable registry.

When preparing a report or figure, also read [Reports, Sample Sizes, and
Uncertainty](../analysis/reporting.md). It explains how the same numerical result
becomes a concise REPL report, a typed result table, and a graphical annotation
without confusing raw/adjusted p-values, observation/pair counts, or interval targets.
