# Build on the Protocol, Not Around It

If [composition](../graphics/composition.md) is no longer enough, a new recipe should still reuse cleaning, inference, and annotations. We first identify those responsibilities and the AoGRecipeUtil contract, then implement them in a [sample recipe](sample-recipe.md).

A statistical recipe has two contracts. The **statistical contract** identifies
observations, comparison keys, result types, and annotation capabilities. The
**visual contract** identifies input roles, aesthetics, grouping, and legends.
AsteroG supplies the first; AoGRecipeUtil helps express the second.

## Choose the right extension point

| What changes? | Extension point | Worked example |
|---|---|---|
| Numerical hypothesis | `TestAdapter` | [Register a test](../tutorials/register-a-test.md) |
| Distribution/summary body | Makie recipe + statistical protocol | [Mean and SD](sample-recipe.md) |
| Mapping of cell statistics to visual channels | Cell preparation + AoG layers | [Bubble composition](bubble-recipe.md) |
| Multiple coordinated axes | Preparation + layout template | [Rank shift](rank-shift-template.md) |

Do not create a new test adapter just to change a marker. Do not make an axis-owning
template pretend to be a single-axis Makie recipe. Small, explicit boundaries make
extensions reusable.

## Statistical preparation and rendering

For grouped sample bodies, declare `statistical_attributes()...`, call
`prepare_statistics!`, derive geometry from the prepared context, and call
`draw_statmarks!`. The shared path handles statistical options, reusable results,
missing-row alignment, and annotation layout. `statistical_spec` describes the
supported result types and marks; it is metadata, not a replacement for preparation.

For count cells, use `cell_attributes`, `prepare_cells!`, and `draw_cellmarks!`.
Cell results have different semantics from independent samples: one count table
defines the family, and per-cell evidence must not be calculated from arbitrary
graphical slices. See the bubble walkthrough before implementing a new cell body.

## The AoGRecipeUtil contract

`RecipeContract` describes positional `InputRole`s, aesthetic mappings, defaults,
partition behavior, legend delegation, and supported update categories. A contract
does not infer the correct scientific hypothesis. In particular, `partition=:panel`
can keep comparison groups together for a statistical recipe; `compare` and `within`
still define which groups are tested.

Keep aesthetic orientation and statistical identity separate. An AoG category can
have a display coordinate of 2 without its scientific identity being the number 2.
Changing orientation must swap body coordinates and annotation geometry together.

## Compatibility is a promise to test

The built-in recipes also integrate original keys and facet results with AoG's
processing path. A minimal custom contract does not automatically implement every
built-in adapter. State which workflows your extension supports, test direct use
first, then color, dodge, facets, and precomputed keyed results independently.
The [validation checklist](validation.md) makes this contract concrete.
