# AsteroG documentation

Start with the [package introduction](src/index.md), then follow the
[Palmer penguins quick start](src/man/getstarted.md). The [gallery](src/man/gallery.md)
shows alternative ways to present observations and counts.

## Find a topic

- [Quick start](src/man/getstarted.md) and [sample graphics](src/man/samples.md).
- [AoG workflows](src/man/aog.md): mappings, conditional comparisons, and facets.
- [Bubbles](src/man/bubbles.md), [rank shift](src/man/rankshift.md), and
  [statistical interpretation](src/man/statistics.md).
- [Custom sample recipes](src/dev/sample_recipe.md), [cell recipes](src/dev/statistical_recipe.md),
  and [multi-axis templates](src/dev/composite_recipe.md).
- [API reference](src/lib/public.md).

## Read the illustrated site locally

The manual uses DocumenterVitepress. From the AsteroG package folder:

```sh
julia --project=docs -e 'using Pkg; Pkg.resolve(); Pkg.instantiate()'
JULIA_LOAD_PATH='@:@stdlib' ASTEROG_DOCS_MARKDOWN_ONLY=true julia --startup-file=no --project=docs docs/make.jl
npm --prefix docs ci
npm --prefix docs run docs:build
npm --prefix docs run docs:preview
```

The documentation environment uses this checkout of AsteroG and fetches
AoGRecipeUtil and HypothesisTestsExtra from their GitHub repositories.
A compatible system Node.js runs the VitePress stage. The site is written to
`docs/build/1`; the preview command serves it with the correct image routing.

Figures are generated from the example code during the Julia stage. The first
Palmer penguins load may need internet access; subsequent loads use the data cache.
The noninteractive documentation build acknowledges the public dataset's notice
through `DATADEPS_ALWAYS_ACCEPT`, whose value you may set explicitly. Dataset
attribution appears in the quick start. The SVG logo is used directly from
`src/assets/logo.svg`.
