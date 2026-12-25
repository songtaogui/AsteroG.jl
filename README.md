<p align="center">
  <img src="docs/src/assets/logo.svg" alt="AsteroG logo" width="150">
</p>

# AsteroG.jl

**Explicit statistics. Composable graphics.**

[![Julia 1.12+][julia-badge]](Project.toml) [![Version 0.1.0][version-badge]](Project.toml) [![Documentation][docs-badge]](docs/src/index.md) [![Makie][makie-badge]](docs/src/graphics/overview.md) [![AlgebraOfGraphics][aog-badge]](docs/src/analysis/sigmark.md)

[![CI][ci-badge]](https://github.com/songtaogui/AsteroG.jl/actions/workflows/CI.yml) [![Coverage][coverage-badge]](https://codecov.io/gh/songtaogui/AsteroG.jl)

[ci-badge]: https://img.shields.io/github/actions/workflow/status/songtaogui/AsteroG.jl/CI.yml?branch=main&style=flat-square&label=CI
[coverage-badge]: https://img.shields.io/codecov/c/github/songtaogui/AsteroG.jl/main?style=flat-square&logo=codecov

[julia-badge]: https://img.shields.io/badge/Julia-1.12%2B-7B61A8?style=flat-square&logo=julia&logoColor=white
[version-badge]: https://img.shields.io/badge/version-0.1.0-475569?style=flat-square
[docs-badge]: https://img.shields.io/badge/docs-user_guide-087F8C?style=flat-square
[makie-badge]: https://img.shields.io/badge/Makie-statistical_graphics-2563EB?style=flat-square
[aog-badge]: https://img.shields.io/badge/AlgebraOfGraphics-composable-0F766E?style=flat-square

AsteroG is a Julia package for **statistical graphics built on Makie and
AlgebraOfGraphics**. Compare distributions, annotate counts, and connect ranked
groups without manually aligning test results with plotted categories.

## Why AsteroG?

A statistical figure involves more than drawing a distribution and placing a star
above it. The test, the comparison family, the category order, and the annotation
positions must all describe the same data. AsteroG keeps those responsibilities
connected while letting you change the visual representation.

Choose a test explicitly, choose a body that communicates your data, and retrieve
the keyed result when you need a table. Use Makie directly for precise layouts or
AoG mappings for colors, legends, and facets.

## Main features

- **Sample comparisons:** boxplots, violins, beeswarms, rainclouds, mean bars, and
  error bars with brackets or compact letter displays (CLDs).
- **Distribution views:** ECDFs, QQ plots and ridgelines, with explicit separation
  between descriptive geometry and hypothesis testing.
- **Professional reporting:** retained observation/pair/count totals, distinct raw
  and adjusted p-values, and labelled effects and uncertainty intervals.
- **Models and association:** GLM probability curves, conditional effects,
  model-specific diagnostics, correlation scatter plots and interchangeable marginals.
- **Count graphics:** heatmaps, stacked proportions, bubbles, and bipartite flows
  with cell-wise tests or component-wise proportion comparisons.
- **Independent visual channels:** map bubble size, color, shape, and text to
  different quantities; style bar fills and swarm points independently.
- **Multi-panel figures:** compare ranked distributions with `srankshift`, selecting
  a different body for each side, or align conditions and metrics with `criteria_panel`.
- **AoG composition:** combine mappings, colors, conditional comparisons, and facets;
  compute derived bubble channels before training their scales.
- **Reusable inference:** compute results once, render them in different ways, and
  export comparison tables with original category identities.
- **Your own recipes:** reuse statistical preparation and annotation protocols,
  with AoGRecipeUtil contracts for AoG integration.
- **Classic presentation:** white backgrounds, no grids, and clean axis lines by
  default, with ordinary Makie theme overrides for your own style.

## Installation

```julia
using Pkg
Pkg.add("AsteroG")
```

## Quick start: Palmer penguins

Load the penguin observations and compare
body-mass distributions by species:

```julia
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, PalmerPenguins

penguins = DataFrame(PalmerPenguins.load())
mass = penguins

chart = data(mass) *
    mapping(:species => "Species", :body_mass_g => "Body mass (g)", color=:species) *
    visual(SBoxPlot; test=:tamhane, marks=:cld)

grid = draw(chart;
    axis=(title="Body mass across penguin species",),
    figure=(size=(760, 440),))
save("penguin-mass.svg", grid.figure)
```

The test uses individual observations, not boxplot summaries. Shared CLD letters
mean a comparison was not rejected; they do not establish equivalence. These
observational data illustrate a plotting workflow, not a causal experiment.

Sample recipes default to `dropmissing=true`: they remove missing inputs once for
both inference and drawing, and report the removed rows. Use `mapclean` instead
of AoG `mapping` when mapped categories or facets also contain missing values.
Count-table inputs remain strict; a missing count is not interpreted as zero.

### Change the question and the geometry

Show species-by-island counts, using bubble area for abundance and color for
adjusted cell p-values:

```julia
observed = dropmissing(penguins, [:species, :island])
grid = draw(count_bubbles(observed.species, observed.island;
    test=:asr_bh, text_by=:count);
    axis=(title="Species and islands in the observed sample",
        xlabel="Species", ylabel="Island"))
```

Or connect species rankings between female and male bill-depth distributions:

```julia
bills = dropmissing(penguins, [:species, :sex, :bill_depth_mm])
panel = srankshift(bills; id=:species, condition=:sex, value=:bill_depth_mm,
    conditions=["female", "male"], test=:tamhane,
    left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)))
```

Rank-shift statistics compare species **within each sex**; the connections describe
rank changes and do not test differences between sexes. Explore the
[illustrated quick start](docs/src/man/getstarted.md) and [gallery](docs/src/man/gallery.md)
for complete examples and rendered results.

## Build your own visual language

A custom statistical body can reuse `prepare_statistics!` and `draw_statmarks!`.
An AoGRecipeUtil `RecipeContract` describes its aesthetic mappings, panel grouping,
and legend behavior. A multi-axis template can then compose those bodies without
reimplementing inference.

Follow the worked examples:

1. [Mean ± SD: write a statistical body and connect it to AoG](docs/src/extending/sample-recipe.md).
2. [Cell dots to SBubble: separate inference from visual channels](docs/src/extending/bubble-recipe.md).
3. [Rank shift: prepare identities and assemble a three-axis template](docs/src/extending/rank-shift-template.md).

## Learn more

- [Themes and appearance](docs/src/graphics/appearance.md): session-wide defaults, overrides,
  and restoring Makie's own theme.
- [User guide](docs/src/index.md): motivation, features, and a guided reading path.
- [Sample graphics](docs/src/graphics/overview.md): bodies, marks, colors, and reusable results.
- [AoG workflows](docs/src/analysis/sigmark.md): mappings, facets, and comparison families.
- [Statistical semantics](docs/src/analysis/controls.md): assumptions and interpretation.
- [API reference](docs/src/reference/api.md): function signatures and contracts.
