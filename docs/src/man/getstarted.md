# Quick start: Palmer penguins

Make four different statistical graphics from the same familiar dataset: a sample
comparison, a faceted distribution, a count-table view, and a rank-shift composition.
After the short installation on the [homepage](../index.md), run the blocks below in order.

## 1. Load the observations

```@example penguins
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, PalmerPenguins

penguins = DataFrame(PalmerPenguins.load())
mass = penguins
first(mass, 5)
```

The Palmer penguins dataset contains observations from three species and three
islands in the Palmer Archipelago. It is provided by Allison Horst, Alison Hill,
and Kristen Gorman, with data collected by Kristen Gorman and Palmer Station LTER.
`PalmerPenguins.load()` downloads the CC0 data once and reuses its cache.
Sample recipes automatically remove missing observations in their own inputs.
Use `mapclean` when mapped facets or aesthetics also contain missing values.

These figures illustrate exploratory comparisons. Species, sex, island, and sampling
design are related; a plotted association is not a causal effect or a complete
biological analysis. See [the dataset documentation](https://allisonhorst.github.io/palmerpenguins/)
for provenance and the underlying study.

## 2. Compare body mass by species

```@example penguins
sample_test = :tamhane
chart = data(mass) *
    mapping(:species => "Species", :body_mass_g => "Body mass (g)", color=:species) *
    visual(SBoxPlot; test=sample_test, marks=:cld)

grid = draw(chart;
    axis=(title="Body mass across penguin species",),
    figure=(size=(760, 440),))
save("penguin_mass.svg", grid.figure)
nothing # hide
```

![Penguin body-mass distributions with species comparisons](penguin_mass.svg)

`test=:tamhane` selects an independent-sample comparison directly. The Tamhane method
allows unequal variances; the test receives the individual body masses, not the
boxplot summaries. `marks=:cld` places compact letters above each body. Groups
sharing a letter have a comparison that was not rejected, not proven equivalence.

AoG's `data * mapping * visual` structure keeps the data selectors separate from
the visual body. Replace `SBoxPlot` with `SViolin` to change the geometry.

## 3. Give each sex its own comparison family

```@example penguins
mass_by_sex = penguins
chart = data(mass_by_sex) *
    mapclean(:species => "Species", :body_mass_g => "Body mass (g)",
        color=:species, col=:sex => "Sex") *
    visual(SViolin; test=sample_test, marks=:cld)

grid = draw(chart; figure=(size=(1000, 440),))
save("penguin_facets.svg", grid.figure)
nothing # hide
```

![Faceted penguin violin plots with independent comparison families](penguin_facets.svg)

Each facet compares species within one sex. The two facets do not test female versus
male differences, and their corrections are separate. To compare sexes within
species, use the explicit conditional mapping in [AoG workflows](aog.md).

## 4. Show counts and cell evidence independently

```@example penguins
observed = dropmissing(penguins, [:species, :island])
chart = count_bubbles(observed.species, observed.island;
    test=:asr_bh, text_by=:count)

grid = draw(chart, scales(MarkerSize=(; sizerange=(24, 64)));
    axis=(title="Species and islands in the observed sample",
        xlabel="Species", ylabel="Island"),
    figure=(size=(860, 480),),
    legend=(patchsize=(66, 66), rowgap=4))
save("penguin_counts.svg", grid.figure)
nothing # hide
```

![Species-by-island count bubbles with adjusted cell p-values](penguin_counts.svg)

Each record contributes one count. Size encodes count, color encodes the adjusted
cell p-value, and text retains the count. This AoG size scale uses a positive minimum
to fit labels, so zero counts can still have visible markers; do not interpret these
areas as exact zero-origin count ratios. Use native `sbubble` when that proportionality
is essential. The species/island pattern reflects this observed sample, including
its absent combinations; the cell test is not a test of habitat preference.

## 5. Connect ranked distributions

```@example penguins
bills = dropmissing(penguins, [:species, :sex, :bill_depth_mm])
panel = srankshift(bills; id=:species, condition=:sex, value=:bill_depth_mm,
    conditions=["female", "male"], test=sample_test,
    left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)),
    axis=(xlabel="Bill depth (mm)",), figure=(size=(1060, 450),))
save("penguin_rankshift.svg", panel.figure)
nothing # hide
```

![Penguin bill-depth distributions ranked separately by sex](penguin_rankshift.svg)

The species are ranked by mean bill depth on each side; each side still tests its
raw observations. Connections preserve species identity when ranks change. The
comparison families are **within sex**, not between sexes, and the lines do not
provide a test of rank change. Left and right bodies are selectable independently.

## Inspect the result, not only the labels

```@example penguins
first(statistical_results(panel; format=:table), 6)
```

The exported table uses original species keys rather than display slots. Continue
with [sample styling](samples.md), [bubble channels](bubbles.md), or the
[gallery](gallery.md). To make your own body, follow the
[mean ± SD recipe tutorial](../dev/sample_recipe.md).
