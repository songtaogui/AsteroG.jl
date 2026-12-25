# Building Figures from Existing Components

A [rank-shift template](rank-shift.md) is one example of a figure assembled from reusable parts. When no ready-made template matches your question, start by composing existing layers and panels before writing a new recipe. Keep statistical identity explicit while adding the graphical context your reader needs.

Not every expressive graphic needs a new statistical method. Reuse geometry and
align identities before positions.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
figure = Figure(size=(1000, 370))
links = Axis(figure[1, 1]; title="Identity connections", yreversed=true)
ranklinks!(links, [1, 2, 3], [3, 1, 2])
tiles = Axis(figure[1, 2]; title="Two fields per cell", aspect=DataAspect())
splittile!(tiles, [1, 2, 1, 2], [1, 1, 2, 2]; half=:upper,
    color=[:teal, :coral, :teal, :coral])
splittile!(tiles, [1, 2, 1, 2], [1, 1, 2, 2]; half=:lower,
    color=[:gold, :steelblue, :steelblue, :gold])
save("components.svg", figure)
nothing # hide
```

![Reusable rank connections and split-cell geometry](components.svg)

`RankLinks` connects aligned slot vectors; supply actual rank changes when ties
make rank differences differ from slot differences. `SplitTile` draws one triangle
per cell. Neither performs statistical inference. `splitcells` composes two
fields through AoG; keep category domains aligned when constructing overlays.

## Conditions with Side Metrics

```@example lesson
panel = criteria_panel(["A", "B", "C"], ["Coverage", "Budget", "Quality"],
    Bool[1 0 1; 1 1 0; 0 1 1]; metrics=(score=[0.9, 0.8, 0.7],),
    figure=(size=(850, 400),))
figure = panel.figure
save("criteria.svg", figure)
nothing # hide
```

![Explicit Boolean conditions aligned with a numerical side metric](criteria.svg)

`prepare_criteria` validates a Boolean condition matrix. Evaluate thresholds
yourself before passing it; the template must not invent what “good enough” means.
`metric_rows` aligns side metrics by identity rather than accidental row order.
This descriptive `PanelResult` has no implicit statistical analysis.

For annotated count layers, `cell_annotations`, `contingency_layers`, and
`contingency` separate body and label construction. Their full contracts are in
the [API reference](../reference/api.md). For a complete multi-axis
statistical example, use [rank shift](rank-shift.md).
