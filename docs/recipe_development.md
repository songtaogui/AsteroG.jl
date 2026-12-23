# Building statistical recipes

A statistical body can reuse AsteroG's inference and annotation protocols while
choosing its own geometry. Start with the [mean ± SD tutorial](src/dev/sample_recipe.md)
for a complete Makie recipe and its AoGRecipeUtil contract.

For count data, follow [cell dots to SBubble](src/dev/statistical_recipe.md).
For independently ordered axes, follow [the rank-shift template](src/dev/composite_recipe.md).
The [architecture guide](src/dev/architecture.md) explains which layer should own
each responsibility.
