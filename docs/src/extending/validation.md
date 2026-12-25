# Validate an Extension

A new recipe can look convincing while testing the wrong rows or attaching a result to the wrong group. After building [sample](sample-recipe.md), [cell](bubble-recipe.md), and [multi-panel](rank-shift-template.md) extensions, use these checks to verify their contracts, not just their appearance.

A convincing picture is not enough. Check the result, its identity alignment, and
the rendered geometry separately.

## Numerical and identity checks

- Compare the adapter's output with a direct call to its backend on fixed data.
- Verify group order, reversed explicit contrasts, one-sided alternatives, and nulls.
- Check paired IDs: duplicates, missing partners, reordered observations, and exclusions.
- Verify exactly which comparisons enter each multiplicity family.
- Reject incompatible reused results instead of relabeling them to fit the picture.
- Include insufficient groups, all-missing inputs, invalid counts, and nonfinite values.

## Rendering checks

- Exercise direct input, AoG input, facets, dodge, and horizontal orientation.
- Use long category labels and both stars and numerical p-values.
- Save a real SVG/PNG with legends; constructing a scene alone does not test export.
- Check that automatic limits clear annotations without changing explicit user limits.
- Change body styling and verify that the same result is retained when appropriate.
- Align all row-wise attributes with the observation mask, including color and subject ID.

## Contract checks

`AoGRecipeUtil.validate_recipe` checks the declared recipe/input interface. It does
not validate distributional assumptions, scientific interpretation, or every AoG
processing route. Add small integration examples for the exact workflows promised
by your extension. Keep dependency-version-sensitive adapters isolated from numerical
test runners and ordinary geometry.

## Documentation checks

Write one complete example that runs in a fresh Julia session. State supported
tests, defaults, result precedence, missing-data rules, and unsupported combinations.
For intervals, name the estimand and whether the interval is SD, SEM, a confidence
interval, or a prediction interval. Render the example during the documentation build
so API and tutorial drift becomes a build error rather than a reader's surprise.
