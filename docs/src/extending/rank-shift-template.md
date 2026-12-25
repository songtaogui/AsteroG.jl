# A Composite Template: Ranked Distributions

The [cell example](bubble-recipe.md) composes layers within one axis. Rank shift goes a level higher: several axes must share identities and agree on display positions. This tutorial explains when a template is more appropriate than a Makie recipe, then leads into [validation](validation.md).

A rank-shift diagram needs three axes, not one unusual scatter plot. Its left
and right distributions can be different recipes; the center connects the same
identities after each side has been ranked. This makes it a useful model for
building complex statistical graphics.

## 1. Prepare observations and identity once

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
table = DataFrame(id=repeat(["A", "B", "C"], inner=8, outer=2),
    condition=repeat(["Before", "After"], inner=24),
    value=[offset + sin(index) + index / 4
        for offset in (0., 2., 4., 4., 1., 3.) for index in 1:8])
prepared = prepare_rankshift(table; id=:id, condition=:condition, value=:value,
    test=:welch_anova, posthoc=:tamhane)
DataFrame(identity=prepared.ids, left_score=prepared.left.scores,
    right_score=prepared.right.scores, left_rank=prepared.left.ranks,
    right_rank=prepared.right.ranks)
```

There are three distinct concepts: original IDs, statistical ranks (ties can share
average ranks), and unique display slots. Keep all three. Joining endpoints by
their sorted row numbers would connect different identities when rankings change.

## 2. Draw the reusable connecting component

```@example lesson
figure, axis, plot = ranklinks(prepared.left.slots, prepared.right.slots;
    change=prepared.left.ranks .- prepared.right.ranks,
    axis=(yreversed=true, xticks=([0, 1], ["Before", "After"]),
        ylabel="Display slot", title="Connections preserve identity"),
    figure=(size=(650, 400),))
save("links.svg", figure)
nothing # hide
```

![Rank connections use original identity order rather than sorted row order](links.svg)

`RankLinks` performs no tests. With ties, supply actual rank changes instead of
letting display-slot differences stand in for improvement.

## 3. Let the template coordinate layout and statistical bodies

```@example lesson
panel = srankshift(table; id=:id, condition=:condition, value=:value,
    test=:welch_anova, posthoc=:tamhane, marks=:cld,
    left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)),
    figure=(size=(1050, 430),))
figure = panel.figure
save("template.svg", figure)
nothing # hide
```

![One template combines a violin, identity links, and a boxplot](template.svg)

The template owns category-slot alignment, reversed rank axes, inward-facing
labels, and result-to-position alignment. Side options choose the visual body;
they cannot independently redefine the shared inference or orientation contract.
The complete rendering recomputes its own preparation from `table`; the earlier
`prepared` object was used to explain and inspect the algorithm, not silently
injected as a reusable template input.

## 4. Embed the template rather than reimplementing it

```@example lesson
figure = Figure(size=(1080, 540))
Label(figure[1, 1], "Distribution changes, without changing identity", fontsize=24)
embedded = srankshift!(figure[2, 1], table; id=:id, condition=:condition, value=:value,
    test=:welch_anova, posthoc=:tamhane,
    left=(recipe=SBoxPlot, options=(color=:steelblue,)),
    right=(recipe=SViolin, options=(color=:orange,)))
save("embedded.svg", figure)
nothing # hide
```

![A statistical template embedded in a larger Makie layout](embedded.svg)

This pattern is reusable for dashboards: accept a layout position, delegate
subplots, return the figure/axes/results, and leave the surrounding layout to the
caller. A one-axis body belongs in a recipe; coordinated axes belong in a template.

## 5. Define what the figure does not test

Both sides compare IDs using raw observations within their condition. Neither
connections nor rank colors test changes between conditions. A paired experiment
or interaction model is a separate question. Document unmatched-ID handling,
tie behavior, condition order, and the scope of each correction family.
