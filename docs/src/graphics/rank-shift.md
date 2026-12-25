# Rank Shifts and Coordinated Panels

Single-axis recipes show one distribution family well. To compare how named groups reorder across two conditions, we need two distribution panels and an identity-preserving connector. This chapter builds on the [shared interface](shared-interface.md) but introduces a multi-axis template, not another single-axis visual.

A rank-shift figure connects the same identities across two separately ranked
distributions. It is a multi-axis template, not a special inference method.
`summary` controls ranking; each side's tests still use raw observations.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
table = DataFrame(item=repeat(["A", "B", "C"], inner=10, outer=2),
    condition=repeat(["Before", "After"], inner=30),
    value=[offset + sin(index) + index / 4
        for offset in (1., 3., 5., 5., 2., 4.) for index in 1:10])
panel = srankshift(table; id=:item, condition=:condition, value=:value,
    conditions=["Before", "After"], test=:welch_anova, posthoc=:tamhane, marks=:cld,
    left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)), figure=(size=(1100, 470),))
figure = panel.figure
save("rankshift.svg", figure)
nothing # hide
```

![Identity-preserving connections between independently selectable distribution bodies](rankshift.svg)

## Ranking and Inference Are Separate

- `summary=mean` produces the ranking score; it does not replace test inputs.
- `decreasing=true` gives larger scores better (smaller) ranks.
- Tied scores receive average ranks but distinct drawing slots.
- `id_order` controls stable identity/tie ordering.
- `matching=:strict` requires matching identity sets. `:intersection` explicitly
  drops unmatched IDs and records them.
- `shared_scale=true` links response scales; disable only with a clear reason.

Clean missing ID/condition/value columns before preparation. The supported left
and right bodies are boxes, violins, beeswarms, mean bars, bars with swarms, error
bars, and rainclouds. Swarm bodies are available without an extra package load.

## What the Lines Do Not Test

The two sides have separate within-condition comparison families. A line is not
a test of rank change, a paired test, or a between-condition comparison. The
left y-axis and its labels face the connection panel to preserve readable identity
alignment.

```@example lesson
statistical_results(panel; format=:table)
```

`panel.axes` and `panel.plots` expose layout handles. Ordinary styles can be
changed through these handles; structural changes should rebuild the template.
See the [composite tutorial](../extending/rank-shift-template.md) to build a
related layout without making a monolithic recipe.

## Detailed Parameter Reference

The template owns statistical preparation, rank ordering, and panel alignment.
Use side options for appearance, not to override shared analysis decisions.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.srankshift))
start = findfirst("# Arguments", text)
finish = findfirst("# Example", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
