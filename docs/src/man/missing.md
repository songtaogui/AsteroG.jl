# Missing observations

## Sample recipes: clean once, then draw and test

All seven sample recipes default to `dropmissing=true`. One shared mask removes
observations with missing group keys, responses, dodge keys, or supported aligned
style values (`color`, `swarm_color`, `markersize`, `strokecolor`, `strokewidth`, where
the recipe exposes them). Both inference and the body consume the retained rows.
Unrelated table columns have no effect. Input arrays/tables are not mutated.

```@example missing_samples
using AsteroG, CairoMakie
groups = repeat([1, 2], inner=5)
values = Union{Missing,Float64}[1, 2, missing, 3, 2.5, 4, 6, 5, missing, 7]
figure, axis, plot = sviolin(groups, values; test=:tamhane, marks=:cld,
    color=:teal, axis=(title="One cleaned sample for inference and geometry",))
save("missing_samples.svg", figure)
statistical_results(plot).metadata
```

![Violin plot after synchronized missing removal](missing_samples.svg)

Removal emits a warning. Structured result metadata records `original_count`,
`retained_rows` and `dropped_rows`. These indices refer to the **recipe input**,
not necessarily original table rows after AoG grouping or transformation.
Arrays such as `Union{Missing, Float64}` are narrowed even when they contain no
missing entries. `dropmissing=false` instead raises an error if a row is missing.

Removing rows can leave too few groups or observations; that remains an error.
Neither mode removes NaN or infinity. Cleaning is not imputation, and complete-case
analysis can be biased when missingness is informative.

## `mapclean`: clean after mappings, before analyses

Use `mapclean` instead of `mapping` when missing values occur in AoG categories,
facets or other mapped channels, or when drawing a native Makie body:

```@example mapped_missing
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames
table = DataFrame(group=repeat(["A", "B"], inner=5),
    response=Union{Missing,Float64}[1, 2, missing, 3, 2.5, 4, 6, 5, missing, 7],
    panel=Union{Missing,String}["Observed", "Observed", missing, "Observed", "Observed",
        "Observed", "Observed", "Observed", "Observed", "Observed"])
chart = data(table) * mapclean(:group, :response, color=:group, col=:panel) *
    visual(SBoxPlot; test=:tamhane, marks=:cld)
grid = draw(chart)
save("mapped_missing.svg", grid.figure)
nothing # hide
```

![AoG mappings cleaned before statistical plotting](mapped_missing.svg)

`mapclean` is an ordinary AoG layer: native mapping first, synchronized filtering
second. It handles long-form mappings and aligned vectors, not wide/nested or
pregrouped array mappings. Empty groups are omitted; entirely empty output is an
error. Additional mappings on the same layer participate in cleaning.

**Mapping transformations run first.** For example, `:value => (value -> value + 1)`
can propagate missing and be cleaned afterwards, but a transformation that throws
on missing will still throw. `mapclean` cannot protect arbitrary user functions
before they execute. Put it before analyses such as `density` or `statbubble`.

## Scope and deliberate boundaries

- Recipe cleaning cannot undo AoG scale/group processing that has already happened.
  Use `mapclean` for missing mapped aesthetics and facets.
- `compute_stats` and low-level contexts remain strict; automatic deletion belongs
  to the sample plotting pipeline, with diagnostics available on the plot.
- Count recipes stay strict: a missing count is not a zero. Clean raw records
  explicitly before counting when that is appropriate for the scientific question.
- Rank-shift preparation requires complete ID/condition/value inputs. Filter those
  columns deliberately; `matching=:intersection` handles absent IDs across sides,
  not missing measurements.
- Different layers can retain different observations. If you need a shared cohort
  across several outcomes or panels, define it explicitly before composing layers.
