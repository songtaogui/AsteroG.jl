# Why AsteroG?

## Statistical graphics should compose like other graphics

AoG separates data, mappings, analyses and visual bodies. That separation makes it
possible to change a color mapping, facet a dataset, or replace a box with a violin
without rewriting the entire figure. Statistical annotations should participate in
that workflow rather than live in a second script of manually positioned labels.

AsteroG adds **keyed inference and geometry-aware annotations** to the Makie/AoG
ecosystem. A group name remains a group name when its position changes. A cell's
p-value remains associated with its row/column keys when a table is reordered.
The body and the test consume the same prepared observations.

## Three responsibilities, three composition levels

1. **Recipe:** one body and its annotations on one axis, such as `SViolin` or `SBubble`.
2. **AoG analysis:** derive statistical fields before scales are trained, such as `statbubble`.
3. **Layout template:** coordinate independent axes by identity, such as `srankshift`.

AoGRecipeUtil supplies reusable recipe contracts, aesthetics, panel merging and
body adapters. AsteroG adds statistical preparation, result inspection and marks.
Makie remains responsible for the scene graph and layout. No package must pretend
to own the entire plotting stack.

## Expressiveness without hidden inference

Change distributions independently on the two sides of a rank-shift panel. Encode
counts by bubble area, evidence by color, and component comparisons by letters.
Show a cell-level post-hoc analysis as a heatmap, proportion chart or flow without
reassociating labels by hand. The [gallery](gallery.md) shows these alternatives.

Statistical choices still need scientific justification. A connected line is not a
paired test, a CLD is not evidence of equivalence, and separate facets do not imply
a joint multiple-testing correction. AsteroG makes the family and result inspectable
instead of deciding a study design from the shape of a plot.
