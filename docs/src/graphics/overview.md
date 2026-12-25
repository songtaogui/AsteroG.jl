# Choose a Statistical Graphic

You have seen how to declare questions and inspect results. Now choose which view communicates the observations and evidence most clearly. This atlas links scientific display goals to recipes; the [shared interface](shared-interface.md) then explains which controls transfer from one body to another.

Choose the question first, then the geometry. A different body should reveal
another aspect of the same observations, not quietly create another hypothesis.

## A Visual Tour

### Distributions and individuals

![Penguin raincloud distributions](../tutorials/rainclouds.svg)

[Rainclouds](recipes/rainclouds.md) keep observations visible alongside distribution
summaries. For point-placement alternatives, compare [jitter and swarm layouts](jitter.md).

### Counts and evidence

![Count and evidence channels](recipes/bubble-variants.svg)

[Bubbles](recipes/bubble.md) give counts and statistical evidence separate channels;
the same cell analysis can support several honest encodings.

### Fitted relationships

![Penguin regression relationships](../tutorials/regression.svg)

[Regression](recipes/regression.md) uses a formula and one model to ask about
different relationships, rather than fitting a model merely because colors differ.

### Coordinated panels

![Linked species ranks](../tutorials/rankshift.svg)

[Rank shift](rank-shift.md) changes distribution bodies without losing group identity.
The links show rank correspondence, not a test of a change in rank.

### Density shape and association context

![Ridgeline height normalization alternatives](recipes/ridge-normalization.svg)

[Ridges](recipes/ridge.md) separate density scaling from statistical evidence.
For an association between measurements, [scatter plots with marginals](marginal-distributions.md)
keep the central relationship and both distributions tied to one retained sample.

## Choose by Question

| Your question or display goal | Start here |
|---|---|
| One distribution against an explicit reference | [Density](recipes/density.md), [histogram](recipes/histogram.md) |
| Cumulative proportions or quantile shape | [ECDF](recipes/ecdf.md), [QQ](recipes/qq.md) |
| Group distributions and comparisons | [Boxplot](recipes/boxplot.md), [violin](recipes/violin.md) |
| Many distributions on parallel baselines | [Ridges](recipes/ridge.md) |
| Individual observations matter | [Beeswarm](recipes/beeswarm.md), [rainclouds](recipes/rainclouds.md) |
| A summary with visible observations | [Bar + swarm](recipes/bar-swarm.md) |
| Compact mean/spread summaries | [Mean bars](recipes/barplot.md), [error bars](recipes/errorbar.md) |
| Cell-wise evidence or component CLD | [Heatmap](recipes/heatmap.md), [proportions](recipes/proportion.md) |
| Counts, effects of channel choices, and text | [Statistical bubbles](recipes/bubble.md) |
| Count flows between two category sets | [Sankey](recipes/sankey.md) |
| A fitted relationship and mean uncertainty | [Regression](recipes/regression.md) |
| Fixed-effect estimates and intervals | [Coefficients](recipes/coefficient.md) |
| Association without an implied response model | [Statistical scatter](recipes/scatter.md), [marginals](marginal-distributions.md) |
| Model assumptions and influential observations | [Model diagnostics](../analysis/regression-effects.md) |
| Identities across two ranked distributions | [Rank shift](rank-shift.md) |
| Conditions, split cells, and aligned panels | [Composition](composition.md) |

## One analysis, several honest views

Start with the [shared statistical interface](shared-interface.md). It separates
observations, results, body geometry, and marks. Native Makie calls are useful
for precise axis/layout control; AoG layers add mappings, scales, and facets.
Multi-axis templates are a different abstraction from a single-axis visual.

Each recipe page includes an executed example, a rendered result, important
variations, and a detailed parameter reference from the installed source
docstring. The [quick start](../tutorials/quickstart.md) provides a real-data gallery.
