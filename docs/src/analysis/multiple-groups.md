# Several Groups: Omnibus Tests and Follow-Up Questions

When a study adds a third treatment, repeating the [two-group workflow](two-sample.md) indiscriminately changes the family of hypotheses. Here we separate an overall question from follow-up comparisons and show where post-hoc correction belongs. If only selected pairs matter, continue to [planned comparison families](comparison-families.md).

An omnibus test asks whether a set of groups differs. It does not identify which
pairs differ. A post-hoc method supplies follow-up comparisons under a compatible
family of assumptions.

| Primary method | Explicit supported follow-up |
|---|---|
| `:anova` | `:tukey` |
| `:welch_anova` | `:tamhane` |
| `:kruskal_wallis` | `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` |

## Compare the full result with the display

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
statistical_table(result)
```

```@example lesson
figure = Figure(size=(1100, 430))
for (index, mode) in enumerate((:overall, :bracket, :cld))
    axis = Axis(figure[1, index]; title=string(mode), xticks=(1:3, unique(groups)))
    sboxplot!(axis, groups, values; result, marks=mode, color=:steelblue)
end
save("annotations.svg", figure)
nothing # hide
```

![Overall, bracket, and CLD presentations of one analysis](annotations.svg)

Requesting a post-hoc method explicitly computes that family; the renderer does
not silently decide whether it should exist based on the overall p-value. Use
`component=:overall` and `:comparisons` to inspect the two layers separately.

## Read letters carefully

Groups sharing a letter have a comparison that was **not rejected**. This is not
proof of equivalence, nor evidence that the groups came from the same population.
CLD requires a complete supported post-hoc family. A selected handful of pairs
cannot be turned into a trustworthy complete letter display.

For a scientific question involving only selected pairs, use
[comparison families](comparison-families.md), not a post-hoc method name in
the `test` keyword.
