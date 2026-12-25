# Component Proportions

Do the components within each category differ across rows? Proportions make composition visible, while cell-level CLD can summarize compatible component comparisons. This page applies the [shared plotting interface](../shared-interface.md), then documents the controls specific to this body.

The body shows proportions, but tests still receive raw counts. With `cld=true`, letters compare row proportions separately within each component. They are not a cell-wise residual test.

## A Complete Example

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
rows = ["Control", "Low", "High"]
columns = ["Type I", "Type II", "Type III"]
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sproportion(rows, columns, counts; cld=true, test=:chisq_bonferroni,
    axis=(xticks=(1:3, rows), ylabel="Proportion", xlabel="Treatment"),
    figure=(size=(820, 470),))
save("proportion.svg", figure)
nothing # hide
```

![Component Proportions for a keyed count table](proportion.svg)

## Inspect the Comparisons

```@example lesson
statistical_results(plot; format=:table)
```

## Counts and Keys

Supply raw nonnegative integer counts, not percentages. Matrix rows and columns
carry statistical identities; a reordered table must move its keys with its counts.
Missing cells are not silently treated as missing observations to drop.

## Data Labels and Evidence Are Independent

`text_by=:proportion` displays percentages within each bar. Every matrix row is
normalized by its own original total: this is the 100% stacked, or fill, view.
The total above the bar is `N`, not the number of cells or long-form rows.

```@example lesson
figure = Figure(size=(1100,460))
for (position, text_by) in enumerate((:proportion,:count,:none))
    axis = Axis(figure[1,position]; title=string(text_by),
        xticks=(1:3,rows),ylabel="Proportion")
    sproportion!(axis,rows,columns,counts; cld=true,test=:chisq_bonferroni,
        text_by,text_digits=0,text_threshold=0.1)
end
save("proportion-labels.svg",figure)
nothing # hide
```

![Percentage, count and evidence-only labels on the same normalized bars](proportion-labels.svg)

`text_digits` controls percentage precision. `text_threshold` hides data labels
in small fractions without removing their counts from testing or suppressing
their statistical marks. In a labelled cell, the data value and the significance
mark/CLD occupy separate lines with the same contrast-aware color. `text_by=:none`
does not turn off evidence. This separation follows the
[common reporting contract](../../analysis/reporting.md).

## Detailed Parameter Reference

The following reference is taken from the installed recipe docstring. It includes
recipe-specific controls and the relevant native Makie body interface. The runnable
example above supplies an explicit, compatible analysis.

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sproportion))
start = findfirst("# Arguments", text)
finish = findfirst("# Returns", text)
@assert start !== nothing && finish !== nothing && first(start) < first(finish) "Recipe parameter documentation is missing"
section = text[first(start):prevind(text, first(finish))]
Markdown.parse(replace(section, r"(?m)^# ([^\n]+)" => s"**\1**"))
```
