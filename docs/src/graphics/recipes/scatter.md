# Statistical Scatter Plots

A scatter plot can show association without implying a regression model.
`SScatter` consumes the [correlation pathway](../../analysis/correlation.md): two
aligned numerical measurements, a joint missing-value mask, and one result per
panel. For fitted means and model contrasts, use [SRegression](regression.md).

## Choose the Report Density

```@example scatter
using AsteroG, CairoMakie
horizontal = collect(1.:24.)
vertical = [index/3 + 1.7sin(index) for index in 1:24]
result = compute_correlation(horizontal,vertical)
figure = Figure(size=(1050,450))
for (column, report) in enumerate((:compact,:detailed))
    axis = Axis(figure[1,column]; xlabel="x",ylabel="y",title=string(report))
    sscatter!(axis,horizontal,vertical; result, report)
end
save("scatter-reports.svg",figure)
nothing # hide
```

![Compact and detailed reports of the same correlation result](scatter-reports.svg)

The correlation estimate, not just its p-value, is central to this report.
Detailed Pearson output includes its individual Fisher-z confidence interval.
Spearman's approximate inference deliberately does not borrow that interval.
`show_n=false` suppresses the complete-pair count; `report=:none` hides the
hypothesis while keeping a requested count.

## Aesthetic Choices Do Not Choose an Analysis

`color`, `marker` and `markersize` control the points. AoG facets define separate
analyses, while color within a panel does not automatically split correlation
families. No smoothing curve is added. If your question is a difference between
group slopes, fit a joint interaction model instead of comparing two correlation
p-values.

Point labels and generic label-repulsion algorithms are outside this recipe.
To add distribution context, use the [marginal template](../marginal-distributions.md),
which keeps one common sample for all three panels.

## Detailed Parameter Reference

```@eval
using AsteroG, Markdown
text = string(Base.Docs.doc(AsteroG.sscatter))
start = findfirst("# Arguments",text)
finish = findfirst("# Returns",text)
Markdown.parse(replace(text[first(start):prevind(text,first(finish))],
    r"(?m)^# ([^\n]+)" => s"**\1**"))
```
