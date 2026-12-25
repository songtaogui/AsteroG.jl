# Compare Exactly the Groups You Mean

The [multi-group chapter](multiple-groups.md) asks an overall question and then locates differences. Sometimes your design already names the important comparisons: each dose against control, neighboring doses, or a monotone trend. Specify that intent here before repeating it within [facets and dodge groups](partitions.md).

The family of hypotheses is part of the analysis. “All pairs,” “each dose against
control,” and “neighboring doses” are different families even on the same figure.

| `comparisons` | Meaning |
|---|---|
| `:pairwise` | Every unordered group pair |
| `:reference` | Each selected group compared through the reference family |
| `:adjacent` | Neighbors in an explicit experimental order |
| `[("Control", "High")]` | Explicit key pairs, in the requested direction |
| `:none` | No pairwise family |

## A reference family

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_t,
    comparisons=:reference, reference="Control", adjust=:holm,
    order=["Control", "Low", "High"])
statistical_table(result; component=:comparisons)
```

```@example lesson
figure, _, _ = sboxplot(groups, values; result, label_format=:pvalue,
    axis=(xticks=(1:3, unique(groups)), title="A control-reference family"),
    figure=(size=(750, 440),))
save("reference-family.svg", figure)
nothing # hide
```

![Only the selected reference comparisons are annotated](reference-family.svg)

This is a family of two-sample Welch tests, not Welch ANOVA followed by Tamhane.
The adjustment is applied to the requested family. Adding or removing hypotheses
can therefore change adjusted p-values.

## Adjacent comparisons and ordered trends

### See which brackets belong to each question

```@example lesson
figure = Figure(size=(1140, 450))
for (index, comparisons) in enumerate((:pairwise, :reference, :adjacent))
    selected = compute_stats(groups, values; test=:welch_t, comparisons,
        order=["Control", "Low", "High"],
        reference=comparisons == :reference ? "Control" : nothing, adjust=:holm)
    axis = Axis(figure[1, index]; title=string(comparisons),
        xticks=(1:3, ["Control", "Low", "High"]), ylabel="Response")
    sboxplot!(axis, groups, values; result=selected, label_format=:pvalue)
end
save("comparison-families.svg", figure)
nothing # hide
```

![All pairs, comparisons against control, and neighboring-group comparisons](comparison-families.svg)

Changing the family changes both the displayed pairs and the set over which
Holm adjustment operates. It is not merely a bracket-hiding option.

```@example lesson
adjacent = compute_stats(groups, values; test=:welch_t,
    comparisons=:adjacent, order=["Control", "Low", "High"], adjust=:holm)
trend = compute_stats(groups, values; test=:jonckheere_terpstra,
    order=["Control", "Low", "High"], alternative=:greater)
statistical_table(trend)
```

An ordered trend is a single question about ordered groups; it is not the same
as a collection of neighboring comparisons. AsteroG requires explicit `order`
or ordered categorical groups for both use cases. Alphabetical plot sorting
does not establish a dose order. An ordinal **response** is another concept:
its levels describe measurement order, not which groups are adjacent.

## An Ordered Categorical Response

Declare the measurement order instead of assigning arbitrary distances to labels:

```@example lesson
using CategoricalArrays
severity = categorical(["mild", "mild", "moderate", "mild", "moderate", "severe",
    "moderate", "severe", "severe", "moderate", "severe", "severe"]; ordered=true)
levels!(severity, ["mild", "moderate", "severe"])
ordinal_result = compute_stats(repeat(["A", "B"], inner=6), severity; test=:auto)
statistical_table(ordinal_result)
```

For these two independent ordered-response groups, automatic selection uses a
rank-based comparison. It does not treat “severe minus mild” as a numerical
distance. Always inspect the chosen method and distinguish response ordering from
an ordered treatment trend.

Duplicate/reversed-duplicate pairs and self-comparisons are rejected. Inspect
the result table to verify direction and correction before choosing bracket labels.
