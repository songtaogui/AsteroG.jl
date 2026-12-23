```@raw html
---
layout: home
hero:
  name: "AsteroG.jl"
  text: "Statistical graphics that compose."
  tagline: "Keyed inference, expressive recipes, and the Makie × AlgebraOfGraphics ecosystem."
  image:
    src: /logo.svg
    alt: AsteroG
  actions:
    - theme: brand
      text: Quick start
      link: /man/getstarted
    - theme: alt
      text: Explore the gallery
      link: /man/gallery
    - theme: alt
      text: Build a recipe
      link: /dev/architecture
---
```

AsteroG connects **observations, statistical comparisons, and visual geometry**.
Use AoG mappings and facets, choose a distribution or count-table body, and inspect
the same keyed results that generated the annotations.

![Penguin distributions connected by species rank](man/penguin_rankshift.svg)

## Installation

```julia
using Pkg
Pkg.add("AsteroG")
```

Use HypothesisTestsExtra 0.4. For swarm bodies, also install and load `SwarmMakie`.
The [quick start](man/getstarted.md) uses Palmer penguins to demonstrate distributions,
facets, count bubbles and connected ranks.

## Explore AsteroG

- [Why statistical graphics belong in AoG](man/motivation.md): preserve mappings, scales and comparison identities.
- [Features and gallery](man/gallery.md): distributions, cells, flows and multi-axis compositions.
- [Statistical semantics](man/statistics.md): select tests, define families and interpret letters.
- [Missing observations](man/missing.md): automatic sample cleaning and `mapclean`.
- [Recipe catalog](man/samples.md): detailed controls and rendered examples for every statistical body.
- [Build your own recipes](dev/architecture.md): reusable bodies, analyses and layout templates.
- [Themes](man/themes.md) and [API reference](lib/public.md).
