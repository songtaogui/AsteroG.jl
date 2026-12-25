# Why Statistical Graphics Need More Than Stars

A boxplot describes observations. A bracket asks a question about them. The two
are related, but they are not the same operation. Changing a box to a violin
should not change the observations tested; moving a group along an axis should
not silently reverse a one-sided hypothesis.

AsteroG connects statistical questions to **reusable results and composable
graphics**. It gives Makie recipes a shared statistical protocol and integrates
that protocol into AlgebraOfGraphics (AoG).

## The problem with a disconnected workflow

Consider an analysis written separately from its plot. The test might drop a
different set of missing rows, use a different group order, or apply a correction
to a different family of comparisons. A figure can look convincing while
answering a question that its author did not intend.

AsteroG makes these choices inspectable. You can declare a question with `sigmark`,
read the result with `analysis`, and pass that result to a compatible statistical
visual. The annotations are no longer the only record of the analysis.

## What each package contributes

| Layer | Responsibility |
|---|---|
| Statistical backend | Numerical tests, model fitting, and method-specific inference |
| AsteroG | Statistical roles, preparation, result contracts, recipes, and templates |
| AlgebraOfGraphics | Data mappings, scales, visual grouping, facets, and legends |
| AoGRecipeUtil | Contracts and reusable utilities for recipe integration |
| Makie / CairoMakie | Reactive geometry, axes, layout, rendering, and export |

This division lets you replace a visual body without replacing the analysis, or
register a new sample test without rebuilding every compatible recipe.

## Explicit does not mean verbose

`test=:welch_t` names a method. `comparisons=:reference` names a comparison family.
`paired=true, id=...` declares matching. `regmark(@formula(y ~ x * group))`
expresses a joint model with an interaction. These are short declarations of
scientific intent, not decorative plot attributes.

## What AsteroG does not promise

An automatic method selector does not assess independence, remove confounding,
or establish causality. An adjusted p-value does not measure effect size. A shared
CLD letter does not prove equivalence. Treat AsteroG as a transparent interface
to an analysis you can defend, not a machine for producing stars.

Start with [the analysis lifecycle](architecture.md), or try the
[penguin quick start](../tutorials/quickstart.md).
