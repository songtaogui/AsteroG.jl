# Contingency Flows

How are counts distributed between two category sets? Flows make that correspondence visible; their width describes counts, not a time transition or a causal effect. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Flow widths show counts between the two category sets. These data are a contingency table, not necessarily longitudinal transitions or causal pathways. Statistical labels describe the selected cell analysis.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = ssankey(rows, columns, counts; test=:asr_bh,
    colormap=["#4C78A8", "#72B7B2", "#E69F80"], node_width=0.10,
    figure=(size=(820, 470),))
hidedecorations!(axis)
hidespines!(axis)
save("sankey.svg", figure)
nothing # hide
```

![Contingency Flows for a keyed count table](sankey.svg)

Here a blue–teal–coral palette distinguishes source categories, wider nodes make
their labels legible, and hidden coordinate axes avoid suggesting that the
layout coordinates are measured quantities. `colormap` and `node_width` are
display controls; the matrix and its cell analysis are unchanged. The recipe's
default muted palette is also available by omitting `colormap`.

## Inspect the Comparisons

```@example lesson
statistical_results(plot; format=:table)
```

## Counts and Keys

Supply raw nonnegative integer counts, not percentages. Matrix rows and columns
carry statistical identities; a reordered table must move its keys with its counts.
Missing cells are not silently treated as missing observations to drop.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.ssankey))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
