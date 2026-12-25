# Statistical Heatmaps

Which count-table cells have unusually high or low evidence relative to the chosen model? Begin with the [cell analysis](../../analysis/contingency.md), then choose how counts and labels should share the same cell. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

The fill represents observed counts, while labels represent cell evidence. `mark_color=:auto` selects black/white contrast; `:inverse` requests RGB inversion. The contrast choice changes readability, not inference.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sheatmap(rows, columns, counts; test=:asr_bh,
    axis=(xticks=(1:3, rows), yticks=(1:3, columns), xlabel="Treatment", ylabel="Component"),
    figure=(size=(820, 470),))
save("heatmap.svg", figure)
nothing # hide
```

![Statistical Heatmaps for a keyed count table](heatmap.svg)

## Inspect the Comparisons

```@example lesson
statistical_results(plot; format=:table)
```

## Counts and Keys

Supply raw nonnegative integer counts, not percentages. Matrix rows and columns
carry statistical identities; a reordered table must move its keys with its counts.
Missing cells are not silently treated as missing observations to drop.

## Contrast-Aware Labels versus Component Letters

```@example lesson
figure = Figure(size=(1120, 400))
for (index, mark_color) in enumerate((:auto, :inverse))
    axis = Axis(figure[1, index]; title="mark_color = $mark_color",
        xticks=(1:3, rows), yticks=(1:3, columns))
    sheatmap!(axis, rows, columns, counts; test=:asr_bh, mark_color)
end
save("label-contrast.svg", figure)
figure, _, _ = sheatmap(rows, columns, counts; cld=true, test=:chisq_bonferroni,
    axis=(title="Component comparisons: compact letters",
        xticks=(1:3, rows), yticks=(1:3, columns)), figure=(size=(780, 460),))
save("component-letters.svg", figure)
nothing # hide
```

![Black/white contrast selection versus RGB-inverted labels](label-contrast.svg)

![A different analysis: compact letters for component comparisons](component-letters.svg)

The first pair changes only label appearance. `:auto` chooses black or white;
RGB inversion is an option, not a guarantee of better readability. The last
figure deliberately changes the statistical question to component comparisons;
letters belong to the corresponding comparison family, not to one global
equivalence ranking of every cell.

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sheatmap))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
