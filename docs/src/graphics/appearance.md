# Themes, Legibility, and Honest Encodings

Once a [composition](composition.md) answers the right question, its spacing, contrast, and labels determine whether readers can understand it. This chapter explains the defaults and the choices worth checking at the final output size. Styling never substitutes for validating the analysis.

`theme_asterog()` provides classic-style axes and readable defaults without
requiring every figure to repeat the same appearance settings. Apply it locally
with `with_theme` when the surrounding application owns its global theme.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
figure = with_theme(theme_asterog()) do
    draw(data(table) * mapping(:group, :response; color=:group) *
        visual(SBoxPlot; test=:welch_anova, posthoc=:tamhane, marks=:cld, mark_size=20);
        axis=(xlabel="Treatment", ylabel="Response"), figure=(size=(780, 450),))
end
save("theme.svg", figure)
nothing # hide
```

![Classic-style axes with readable comparison labels](theme.svg)

## Separate Meanings Before Choosing Colors

`siglevel` sets statistical rejection; `alpha` sets visual opacity. `SBarSwarm`
keeps points black unless `swarm_color` changes them. Cell text uses `mark_color`
independently of fill; `:auto` selects contrast-aware black/white, while `:inverse`
requests RGB inversion. Match `mark_background` to the axis background when
using translucent cell colors.

## Be Deliberate About Encodings

### Defaults are a starting point, not a publication guarantee

Grouped sample bodies use `width=0.6` before category/dodge gaps; raincloud
components scale with that allocation. Histograms use thin dark bin borders.
Swarm points remain independent of bar fills, and Sankey ribbons use a muted
qualitative palette. These choices reduce visual crowding without altering
statistics. They cannot determine the font size required by your journal or
the number of annotations that fit a final printed panel.

Keep sufficient room for labels, check contrast at final size, and use a
qualitative palette for categories rather than implying an unmeasured order.
The [jitter guide](jitter.md), [boxplot annotation comparison](recipes/boxplot.md),
and [heatmap contrast examples](recipes/heatmap.md) show those choices directly.

Use one shape and zero-origin size scaling when count-proportional area matters.
Multiple shapes help distinguish categories but weaken exact area comparisons.
Add text or direct labels when color alone is insufficient. Keep panel scales
consistent unless independent scaling is a deliberate, disclosed choice.

Increase figure space before crowding annotations into small fonts. Explicit axis
limits can override annotation clearance; inspect the exported figure, not only
the interactive canvas. Makie's axis/layout controls remain available through
ordinary `axis` and `figure` options.
