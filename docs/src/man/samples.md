# Samples and annotations

Choose a body to show the observations, then choose how to communicate the same
statistical comparisons. AsteroG separates those decisions so a summary chart does
not silently replace the observations supplied to the test.

## Choose a sample body

| Function / AoG visual | What the body shows |
| :--- | :--- |
| `sboxplot` / `SBoxPlot` | Median, quartiles, whiskers, and optional outliers |
| `sviolin` / `SViolin` | Estimated distribution density |
| `sbeeswarm` / `SBeeSwarm` | Individual observations with nonoverlapping offsets |
| `srainclouds` / `SRainClouds` | Density and observation summaries |
| `sbarplot` / `SBarPlot` | Mean with SD/SEM intervals |
| `sbarswarm` / `SBarSwarm` | Mean bars, intervals, and raw swarm observations |
| `serrorbar` / `SErrorBar` | Mean points with SD/SEM intervals |

Load `SwarmMakie` for beeswarms and bar swarms. SD describes sample spread;
SEM is a standard error, not a confidence interval. See the [gallery](gallery.md)
for four bodies applied to one result.

Each body has a complete illustrated parameter reference:
[SBoxPlot](../recipes/sboxplot.md), [SViolin](../recipes/sviolin.md),
[SBeeSwarm](../recipes/sbeeswarm.md), [SBarSwarm](../recipes/sbarswarm.md),
[SBarPlot](../recipes/sbarplot.md), [SErrorBar](../recipes/serrorbar.md), and
[SRainClouds](../recipes/srainclouds.md). Count recipes are documented separately:
[SHeatmap](../recipes/sheatmap.md), [SProportion](../recipes/sproportion.md),
[SSankey](../recipes/ssankey.md), and [SBubble](../recipes/sbubble.md).

## Use Makie directly

```@example samples
using AsteroG, CairoMakie, DataFrames, PalmerPenguins
penguins = DataFrame(PalmerPenguins.load())
mass = dropmissing(penguins, [:species, :body_mass_g])
species = unique(mass.species)
result = compute_stats(mass.species, mass.body_mass_g; test=:tamhane)
figure, axis, plot = sboxplot(mass.species, mass.body_mass_g; result,
    marks=:bracket, label_format=:pvalue, show_ns=false, color=:steelblue,
    axis=(xticks=(1:length(species), species), ylabel="Body mass (g)"),
    figure=(size=(760, 470),))
save("sample_brackets.svg", figure)
nothing # hide
```

![Direct Makie boxplots with numerical pairwise annotations](sample_brackets.svg)

Numeric group keys are direct positions; other keys use first-appearance order.
Set categorical ticks explicitly for native Makie calls. AoG manages categorical
scales and legends for you.

## Switch presentation without changing inference

Choose `test` and `alpha`, or supply `result` without them; omitting all uses the default test. `marks=:bracket` shows pairwise connections;
`marks=:cld` shows compact letters. `label_format=:pvalue` or `:stars` selects bracket
text. `show_ns=false` hides nonrejected brackets according to the chosen alpha.
`mark_gap`, `mark_size`, `mark_color`, and `bracket=(; ...)` style the annotations.

```julia
figure, axis, plot = sviolin(mass.species, mass.body_mass_g; result, marks=:cld)
statistical_results(plot; format=:table)
```

Result reuse validates category keys and observation counts, not the identity of
every measurement. Keep the result with the data it describes. Changing a density
bandwidth or a fill color does not justify reusing a result for different observations.

## Independent bar and point colors

```julia
using SwarmMakie
sbarswarm(mass.species, mass.body_mass_g; result,
    color=:coral, swarm_color=:black, error=:sem)
```

`color` controls bars, while `swarm_color` independently controls observations and
defaults to black. `sbeeswarm` uses its own `color` for the points. This distinction
keeps observations visible even when a bar uses a strong fill.

## Orientation, scales, and updates

Use `orientation=:horizontal` to swap category and response axes. A Makie response
axis scale changes presentation, not inference. An AoG mapping transformation changes
the values supplied to the recipe and therefore to the test.

For data updates, use `Makie.update!(plot, new_groups, new_values)` to update related
arguments together. Update or replace precomputed results when changing observations.
Explicit axis limits take precedence over annotation headroom; choose limits that
leave room for labels. See [Statistical semantics](statistics.md) for family definitions.
