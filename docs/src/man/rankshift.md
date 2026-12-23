# Rank shift

## Two distributions, two visual languages

A rank-shift template combines independently selectable sample bodies with an
identity-preserving connection panel. Here a boxplot on the left and a summary bar
on the right share the same statistical specification:

```@example ranks
using AsteroG, CairoMakie, DataFrames, Statistics
table = DataFrame(
    id=repeat(["A", "B", "C"], inner=4, outer=2),
    condition=repeat(["Before", "After"], inner=12),
    value=[1.,2,3,2, 4,5,6,5, 7,8,9,8, 8,9,10,9, 4,5,6,5, 1,2,3,2])
panel = srankshift(table; id=:id, condition=:condition, value=:value,
    test=:tukey, marks=:cld,
    left=(recipe=SBoxPlot, options=(color=:steelblue,)),
    right=(recipe=SBarPlot, options=(color=:orange,)),
    figure=(size=(1000, 480),))
save("rankshift.svg", panel.figure)
nothing # hide
```

![Rendered example: rankshift](rankshift.svg)

## What is tested?

The test compares IDs **within each condition**, using the original observations.
Left and right are separate multiplicity families. Connections describe changes in
rank; they do **not** test rank changes or between-condition differences.

Ranking uses the selected summary (mean by default). Ties receive average ranks,
but each ID gets a unique display slot with stable tie order. Link colors use rank
changes, not artificial slot differences. Smaller rank numbers mean better rank.

## Select and style each body

The category axes face the connection panel: the left distribution has its y axis
and labels on the **right**, while the right distribution has them on the **left**.
Each link meets the corresponding label row on both sides. A small `panel_gap=8`
keeps the connections close to the labels without drawing through text. Longer
labels receive their own layout space rather than being overlaid on the links.

Use `panel_gap=0` for no extra gap, or increase it for more breathing room.
`left_axis=(yaxisposition=:left,)` moves the left labels outward if required;
explicit `leftspinevisible` and `rightspinevisible` options override the default
primary spine. Axis position changes appearance, not ranking or inference.

Supported bodies are `SBoxPlot`, `SViolin`, `SBeeSwarm`, `SBarPlot`, `SBarSwarm`,
`SErrorBar`, and `SRainClouds`; swarm bodies require `using SwarmMakie`.
Each side accepts `(recipe=..., options=(; ...))`. The template owns statistical
configuration, orientation, and rank-axis alignment; side options cannot override
those contracts. Use `shared_scale=false` when response ranges should be independent.

## Inspect and embed

`prepare_rankshift` accepts Tables.jl-compatible tables and returns `RankShiftData`
without drawing. Missing IDs are rejected by default; `matching=:intersection`
explicitly restricts the comparison and records dropped IDs in prepared data.
Use `statistical_results(panel; format=:table)` to export original ID-keyed results.

`srankshift` creates a figure; `srankshift!` prepares and embeds a template in a Makie
layout position. Both return `PanelResult` with `figure`, `axes`, `plots`, and
`prepared`. Change ordinary styling through those handles; rebuild after structural
data changes. This is a multi-axis template, not a single-axis AoG visual.

See [Building a composite template](../dev/composite_recipe.md) for the separation
between preparation, link geometry, result rekeying, and layout.

## Complete parameter reference

### Arguments
- `table`: Tables.jl-compatible long-form observations, with exactly two conditions.
- `id`, `condition`, `value`: Required Symbol column selectors. Each retained ID needs at least two finite observations in each condition; at least two shared IDs are required. Missing values must be filtered explicitly before preparation.

### Statistical Keywords
- `test=:tamhane`, `alpha=0.05`: Shared method and significance threshold. Supported methods are `:tamhane`, `:tukey`, `:dunn_bonferroni`, `:dunn_sidak`, and `:nemenyi`. Each side independently compares IDs using raw observations. No between-condition, paired, or rank-change test is performed.
- `marks=:cld`: Compact letters or `:bracket` pairwise annotations on both sides.
- `label_format=:stars`, `show_ns=true`: Bracket label format (`:stars`/`:pvalue`) and inclusion of nonrejected comparisons.

### Ranking Keywords
- `conditions=nothing`: The two condition keys in left/right order; defaults to first appearance.
- `summary=mean`: Function producing one finite score per ID from its observations; used only for ordering, never as test input.
- `decreasing=true`: Larger scores receive better (smaller) ranks; `false` reverses this rule.
- `matching=:strict`: Require identical ID sets; `:intersection` explicitly retains shared IDs and records exclusions.
- `id_order=nothing`: Stable tie order containing each retained ID once. Defaults to first appearance. Scores tied in rank receive average ranks but distinct display slots.

### Body and Layout Keywords
- `left=(recipe=SBoxPlot, options=(;))`, `right=(recipe=SBoxPlot, options=(;))`: Independently select `SBoxPlot`, `SViolin`, `SBeeSwarm`, `SBarPlot`, `SBarSwarm`, `SErrorBar`, or `SRainClouds`. Swarms require SwarmMakie. Options configure the body, not shared tests, alpha, marks, orientation or grouping.
- `shared_scale=true`: Link response-axis limits. Both response scales must agree; use `false` for independent scales.
- `axis=(;)`: Makie.Axis options shared by distribution axes. `left_axis=(;)` and `right_axis=(;)` override them by side.
- `link_axis=(;)`: Connection-axis options. Category labels face inward by default: left axis on the right, right axis on the left.
- `link_style=(;)`: `ranklinks` appearance, including increase/decrease/unchanged colors, line width and visual alpha. Connections are keyed by ID; color uses actual average-rank change, not tie-breaking slots.
- `panel_widths=(1, 0.6, 1)`: Positive relative widths for left, connections and right.
- `panel_gap=8`: Nonnegative gap in layout pixels. Use zero for the closest label/link placement.
- `figure=(;)`: Figure options for the nonmutating constructor, e.g. `(size=(1000, 450),)`.

### Returns
A `PanelResult` containing `figure`, `axes`, `plots`, and prepared keyed ranks/results.
Use `statistical_results(panel; format=:table)` to retrieve both independent families
with side/condition columns. This is a layout template, not an AoG `visual`.
`srankshift!(position, table; ...)` embeds it in an existing layout. Rebuild after
structural data changes; ordinary styles remain editable through plot handles.

### Example
```julia
using AsteroG, CairoMakie, DataFrames
table = DataFrame(id=repeat(["A", "B"], inner=4, outer=2),
    condition=repeat(["Before", "After"], inner=8),
    value=[1., 2, 3, 2, 5, 6, 7, 6, 7, 8, 9, 8, 2, 3, 4, 3])
panel = srankshift(table; id=:id, condition=:condition, value=:value,
    test=:tamhane, left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)))
```
