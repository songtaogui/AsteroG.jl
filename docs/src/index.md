```@raw html
---
layout: home
hero:
  name: "AsteroG.jl"
  text: "Ask. Inspect. Visualize."
  tagline: "Reusable inference and expressive statistical graphics in the Makie × AlgebraOfGraphics ecosystem."
  image:
    src: /logo.svg
    alt: AsteroG
  actions:
    - theme: brand
      text: Start with penguins
      link: /tutorials/quickstart
    - theme: alt
      text: Explore the recipe atlas
      link: /graphics/overview
    - theme: alt
      text: Build your own recipe
      link: /extending/recipe-contract
---
```

AsteroG connects **statistical questions, inspectable results, and composable
graphics**. Start with an AoG mapping, declare an analysis, inspect its keyed
results, and choose a visual body without rewriting the statistical question.

![Penguin distributions joined by species identity](tutorials/rankshift.svg)

## Installation

```julia
using Pkg
Pkg.add("AsteroG")
```

## One framework, several ways to see your data

- **Explore before drawing:** `sigmark` and `regmark` declare questions; `analysis`
  returns inspectable results that compatible statistical visuals can reuse.
- **Keep comparisons explicit:** choose tests, follow-ups, contrasts, multiplicity
  families, pairing, and facet/dodge roles independently of appearance.
- **Show more than stars:** distribution bodies, compact letters, cell evidence,
  count bubbles, rank-linked panels, fitted relationships, and coefficient intervals.
- **Extend the same path:** register a test or build a body with the statistical
  protocol and AoGRecipeUtil instead of recreating result handling and annotations.

## Find your path

| You want to… | Start here |
|---|---|
| See the package in action | [Quick start: Palmer penguins](tutorials/quickstart.md) |
| Understand the design | [Why AsteroG?](concepts/why-asterog.md) and [core concepts](concepts/architecture.md) |
| Inspect and reuse inference | [Results](concepts/results.md) and [statistical controls](analysis/controls.md) |
| Discover supported methods | [Test families and searchable catalogue](concepts/test-catalogue.md) |
| Compare samples or fit models | [Sample analysis](analysis/sigmark.md) and [regression](analysis/regression.md) |
| Choose a visual body | [Statistical recipe atlas](graphics/overview.md) |
| Reveal overlapping observations | [Jitter and swarm algorithms](graphics/jitter.md) |
| Add a test or complex recipe | [Register a test](tutorials/register-a-test.md) and [extension architecture](extending/recipe-contract.md) |
| Look up an option | [Cheat sheet](reference/cheatsheet.md) and [API](reference/api.md) |

The tutorials execute their examples and render their figures during the build.
Statistical assumptions and interpretation remain part of your analysis: automatic
selection is a convenience, not an experimental design or assumption check.
