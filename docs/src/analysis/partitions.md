# Facets, Dodge, and Conditional Questions

Researchers often split a figure by species, site, or time window and use side-by-side groups for sex or treatment. They usually want a separate comparison inside each panel, not one test after pooling every panel. Building on [comparison families](comparison-families.md), this chapter shows how layout roles define separate analyses, how to inspect their keyed results, and how to draw exactly those results.

Facets partition observations. Within a panel, category and dodge roles determine
the comparison family. “Facet > axis > dodge” is useful for understanding layout,
but it is not a universal statistical rule: you can choose which role is compared.

```text
panel (row / col / layout)
  ├── compare=:groups → category comparisons within each dodge level
  └── compare=:dodge  → dodge comparisons within each category
```

## One result per panel

For penguins, `mapping(:sex, :body_mass_g; col=:species)` with
`sigmark(test=:welch_t)` requests a female–male comparison independently for each
species. The formula below uses small synthetic site/treatment data so we can
then add a dodge role without introducing missing biological records.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
table = DataFrame(panel=repeat(["North", "South"], inner=24),
    group=repeat(["Control", "Treatment"], inner=12, outer=2),
    sex=repeat(["Female", "Male"], inner=6, outer=4),
    value=[site + 2group + sex + sin(index) + index / 3
        for site in 1:2 for group in 1:2 for sex in 1:2 for index in 1:6])
spec = data(table) * mapping(:group, :value; col=:panel) * sigmark(test=:welch_t)
results = analysis(spec)
results[(col="North",)]
```

```@example lesson
statistical_table(results)
```

The collection's keys identify panels; table columns preserve those identities
when exporting results. `analysis` and drawing use the same partition rules.
Facet comparisons do not compare North against South; that would require making
site the comparison variable in a different declaration.

Do not pass one panel's result to every facet. Supply the keyed collection so the
drawing path selects the corresponding result by original panel identity.

## Compare the two possible directions

```@example lesson
figure = Figure(size=(1100, 780))
for (index, direction) in enumerate((:groups, :dodge))
    spec = data(table) * mapping(:group, :value; dodge=:sex, color=:sex, col=:panel) *
        sigmark(test=:welch_t, compare=direction)
    results = analysis(spec)
    draw!(figure[index, 1], spec * visual(SBoxPlot; result=results);
        axis=(title="compare = $(direction)",))
end
save("directions.svg", figure)
nothing # hide
```

![Category-within-dodge and dodge-within-category comparisons](directions.svg)

`within=automatic` chooses the complementary role. If specified explicitly,
`within=:dodge` accompanies `compare=:groups`, and `within=:groups` accompanies
`compare=:dodge`.

The returned `ConditionalResult` stores each family separately. Its table has a
family column; a faceted collection adds panel identity columns. Corrections are
within each family, **not jointly across the figure**.

## What color does

For grouped sample recipes, color is a graphical choice. For a one-sample mapping,
categorical color partitions the analysis into separate distributions. For
regression, color selects curves from the model and does not split fitting.
Read these rules as contracts for distinct input kinds, not as one generic group-by.

Missing panel identifiers, ambiguous graphical `group`, wide/pregrouped input,
and insufficient comparison groups cause errors rather than silent sample pooling.
