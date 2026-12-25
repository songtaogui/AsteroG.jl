# Statistical Bubbles

Do you need counts and statistical evidence in different visual channels? Bubble size, color, shape, and text can separate them, provided the reader can tell which quantity each channel represents. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

Bubble size, color, shape, and text are independent channels. `_by` selects a field to encode; fixed `color` and `marker` style the geometry when the corresponding selector is disabled.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sbubble(rows, columns, counts; test=:asr_bh, text_by=:count, size_range=(0., 70.),
    axis=(xticks=(1:3, rows), yticks=(1:3, columns), limits=(0.5, 3.5, 0.5, 3.5)),
    figure=(size=(820, 470),))
save("bubble.svg", figure)
nothing # hide
```

![Statistical Bubbles for a keyed count table](bubble.svg)

## Inspect the Comparisons

```@example lesson
statistical_results(plot; format=:table)
```

## Counts and Keys

Supply raw nonnegative integer counts, not percentages. Matrix rows and columns
carry statistical identities; a reordered table must move its keys with its counts.
Missing cells are not silently treated as missing observations to drop.

## Swap the Encodings

```@example lesson
figure = Figure(size=(1100, 460))
left = Axis(figure[1, 1]; title="Count color, p-value text", xticks=(1:3, rows), yticks=(1:3, columns),
    limits=(0.5, 3.5, 0.5, 3.5))
right = Axis(figure[1, 2]; title="Component CLD, fixed squares", xticks=(1:3, rows), yticks=(1:3, columns),
    limits=(0.5, 3.5, 0.5, 3.5))
sbubble!(left, rows, columns, counts; test=:asr_bh,
    color_by=:count, text_by=:pvalue, size_by=nothing, markersize=80)
sbubble!(right, rows, columns, counts; test=:chisq_bonferroni, cld=true,
    color_by=:count, text_by=:cld, size_by=nothing, markersize=55, marker=:rect)
save("bubble-variants.svg", figure)
nothing # hide
```

![Independent bubble encodings and component-wise letters](bubble-variants.svg)

Use `marker_by=:row` or `:column` to assign shapes; `marker_palette` must have
enough shapes. Different shapes or a positive minimum diameter break exact area
comparability. With a zero minimum, zero-origin limits, and one shape, area follows
the size field. Do not interpret marker diameter as count.

## AoG-Trained Scales and Raw Records

Use `statbubble` rather than `visual(SBubble)` when AoG must train statistical
color and size scales. The transform computes statistics before scale training.
`count_bubbles(row_keys, column_keys)` first aggregates raw observations. Missing
raw identities need an explicit policy before aggregation.

```@example lesson
records = DataFrame(row=repeat(rows, inner=3), column=repeat(columns, 3),
    count=vec(permutedims(counts)))
layer = data(records) * mapping(:row, :column, :count) *
    statbubble(test=:asr_bh, text_by=:count)
figure = draw(layer, scales(MarkerSize=(; sizerange=(20, 60)));
    figure=(size=(880, 440),), legend=(patchsize=(62, 62),))
save("bubble-aog.svg", figure)
nothing # hide
```

![Statistical bubble scales and legends trained by AoG](bubble-aog.svg)

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sbubble))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
