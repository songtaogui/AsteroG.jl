# Missing Observations and Statistical Identity

Before interpreting an exploratory result, ask which observations actually entered it. Real tables often contain incomplete responses or subject IDs; separately cleaning vectors can destroy their alignment. This chapter explains the preparation shared by [sigmark](sigmark.md) and sample recipes before we turn to specific test families.

`dropmissing=true` is the default for sample recipes. The important word is
**synchronized**: removing a missing response must also remove its group, subject
ID, and row-aligned appearance values. Filtering each vector independently is wrong.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = ["A", "A", "A", "A", "B", "B", "B", "B"]
values = Union{Missing,Float64}[1, 2, missing, 4, 3, 4, 5, 7]
result = compute_stats(groups, values; test=:welch_t)
result.metadata
```

## Strict mode

Use `dropmissing=false` when incomplete observations should be an error. Missing
is not the same as `NaN` or `Inf`; nonfinite numerical observations are rejected,
not silently treated as missing.

## Ordinary AoG visuals

`mapclean` combines mapping with a synchronized post-mapping cleaning transform.
It can therefore help native Makie bodies that do not accept missing-containing
vectors. Use it for drawing, not before `analysis`, which expects plain mappings.

```@example lesson
table = DataFrame(group=groups, value=values)
figure = draw(data(table) * mapclean(:group, :value) * visual(BoxPlot);
    figure=(size=(680, 380),))
save("mapclean.svg", figure)
nothing # hide
```

![Native boxplots after synchronized mapped-value cleaning](mapclean.svg)

## Different inputs need different policies

- **Facets:** missing panel identities must be cleaned explicitly before analysis.
  Do not quietly merge them into a biological group.
- **Paired designs:** complete observations still need matching subject IDs;
  equal vector lengths alone do not establish pairing.
- **Regression:** complete cases are determined by formula columns, weights,
  and offsets. Missing values in unrelated columns do not remove observations.
- **Counts:** missing counts are not zero counts. Count-table recipes do not
  delete cells or normalize counts before inference.
- **Rank-shift templates:** clean required ID/condition/value columns explicitly
  before preparation; matching policy is a separate choice.

Inspect retained/dropped row metadata where available. Report sample exclusions
with the analysis rather than interpreting fewer plotted points as a purely
cosmetic change.
