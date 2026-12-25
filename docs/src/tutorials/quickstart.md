# Quick Start — A Small Tour with Real Results

Start with a question, inspect the analysis, and then choose a graphic. This tour
uses Palmer penguins for real observations and explicitly labels hypothetical
references. It illustrates associations, not causal effects or a complete
biological analysis.

## 1. Meet the penguins

Install the packages used below in your plotting environment. Swarm bodies are
available directly with AsteroG; regression requires explicitly loading the
optional `GLM` backend and the `StatsModels` formula interface.

```@example tour
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
using PalmerPenguins, GLM, StatsModels
penguins = DataFrame(PalmerPenguins.load())
first(penguins, 5)
```

The dataset is distributed by [PalmerPenguins.jl](https://github.com/devmotion/PalmerPenguins.jl)
and documented by the [palmerpenguins project](https://allisonhorst.github.io/palmerpenguins/).
It contains observations collected by Kristen Gorman and Palmer Station LTER;
the dataset package credits Allison Horst, Alison Hill, and Kristen Gorman.
The first load may download the dataset. Data use is subject to its CC0 dedication.

## 2. Compare species: declare, inspect, draw

```@example tour
spec = data(penguins) *
    mapping(:species, :body_mass_g; color=:species) *
    sigmark(test=:welch_anova, posthoc=:tamhane)
result = analysis(spec)
result
```

```@example tour
figure = draw(spec * visual(SBoxPlot; result, marks=:cld);
    axis=(xlabel="Species", ylabel="Body mass (g)", title="One analysis, explicit follow-up"),
    figure=(size=(820, 450),))
save("species.svg", figure)
nothing # hide
```

![Penguin species boxplots with Tamhane compact letters](species.svg)

The recipe drops missing values in its inputs. `posthoc` is distinct from the
primary `test`. Shared letters mean a pairwise comparison was not rejected, not
that the species are equivalent. Passing `result` reuses the inspected analysis.

## 3. Change the geometry, not the question

```@example tour
figure = draw(spec * visual(SRainClouds; result, marks=:cld);
    axis=(xlabel="Species", ylabel="Body mass (g)"),
    figure=(size=(900, 470),))
save("rainclouds.svg", figure)
nothing # hide
```

![The same result reused with individual observations and raincloud distributions](rainclouds.svg)

The inference still uses individual body masses. It is not rerun on violin
densities, box summaries, or displayed jitter positions.

## 4. One question per species panel

Here sex is the comparison group and species is the facet. Remove missing panel
or group identities explicitly; leave missing responses to synchronized analysis
filtering. This is not a blanket removal of rows with any missing column.

```@example tour
sex_data = dropmissing(penguins, [:species, :sex])
sex_spec = data(sex_data) * mapping(:sex, :body_mass_g; col=:species, color=:sex) *
    sigmark(test=:welch_t)
sex_results = analysis(sex_spec)
statistical_table(sex_results)
```

```@example tour
figure = draw(sex_spec * visual(SBoxPlot; result=sex_results, label_format=:pvalue);
    axis=(xlabel="Sex", ylabel="Body mass (g)"), figure=(size=(1100, 430),))
save("facets.svg", figure)
nothing # hide
```

![Three sex comparisons partitioned by penguin species](facets.svg)

There are three independent panel analyses. No across-panel multiplicity
correction is added implicitly. Retrieve a panel with, for example,
`sex_results[(col="Adelie",)]`.

## 5. Describe one distribution and an explicit reference

```@example tour
adelie = penguins[penguins.species .== "Adelie", :]
figure, _, _ = sdensity(adelie.body_mass_g; test=:one_sample_t, null=3700.,
    axis=(xlabel="Body mass (g)", title="Adelie: hypothetical reference = 3700 g"),
    figure=(size=(800, 420),))
save("density.svg", figure)
nothing # hide
```

![Adelie density with default mean and median guides and a hypothetical reference test](density.svg)

The reference is an illustration, not an established biological benchmark.
Without `null`, `test=:auto` is descriptive-only for one sample. Mean/median
guides are descriptive summaries and remain available without a test.

## 6. Let count and evidence use different channels

```@example tour
observed = dropmissing(penguins, [:species, :island])
figure = draw(count_bubbles(observed.species, observed.island;
    test=:asr_bh, text_by=:count), scales(MarkerSize=(; sizerange=(24, 62)));
    axis=(xlabel="Species", ylabel="Island", title="Observed counts and cell evidence"),
    figure=(size=(900, 460),), legend=(patchsize=(64, 64),))
save("counts.svg", figure)
nothing # hide
```

![Species-island counts encoded by marker size and text, with adjusted cell p-values in color](counts.svg)

The positive minimum marker size keeps labels readable, but means the areas
are not exact zero-origin count ratios. The species/island pattern describes this
sample; it is not a habitat-preference experiment.

## 7. Compare fitted relationships through one joint model

```@example tour
regression_data = dropmissing(penguins, [:species])
reg_spec = data(regression_data) * mapping(:bill_length_mm, :body_mass_g; color=:species) *
    regmark(@formula(body_mass_g ~ bill_length_mm * species))
model = analysis(reg_spec)
statistical_table(model)
```

```@example tour
figure = draw(reg_spec * visual(SRegression; result=model, label_format=(:n,));
    axis=(xlabel="Bill length (mm)", ylabel="Body mass (g)"),
    figure=(size=(900, 480),))
save("regression.svg", figure)
nothing # hide
```

![Species-specific fitted relationships from a joint interaction model](regression.svg)

Color selects curves, not independent model fits. To test slope differences,
use [interaction contrasts or nested models](../analysis/regression-comparisons.md).
The bands are pointwise fitted-mean confidence intervals, not prediction intervals.

## 8. Connect identities across rankings

```@example tour
bills = dropmissing(penguins, [:species, :sex, :bill_depth_mm])
panel = srankshift(bills; id=:species, condition=:sex, value=:bill_depth_mm,
    conditions=["female", "male"], test=:welch_anova, posthoc=:tamhane, marks=:cld,
    left=(recipe=SViolin, options=(color=:teal,)),
    right=(recipe=SBoxPlot, options=(color=:coral,)),
    axis=(xlabel="Bill depth (mm)",), figure=(size=(1100, 470),))
figure = panel.figure
save("rankshift.svg", figure)
nothing # hide
```

![Species distributions connected by identity across female and male rankings](rankshift.svg)

Each side tests species within its condition. Connections do not test changes in
rank or between-sex differences. The left category axis faces inward so labels
meet the connection panel.

## 9. Inspect Cumulative Distributions Without Binning

```@example tour
figure = draw(data(penguins)*mapclean(:body_mass_g; col=:species)*
    visual(SECDF; test=:none);
    axis=(xlabel="Body mass (g)",ylabel="Cumulative proportion"),
    figure=(size=(1050,380),))
save("penguin-ecdf.svg",figure)
nothing # hide
```

![Species-specific empirical cumulative distributions](penguin-ecdf.svg)

Each panel is descriptive and reports its retained sample count. An ECDF does
not automatically imply a goodness-of-fit test. [QQ plots](../graphics/recipes/qq.md)
offer a complementary view of matching quantiles.

## 10. Put Group Distributions on Parallel Baselines

```@example tour
figure = draw(data(penguins)*mapping(:species,:body_mass_g; color=:species)*
    sigmark(posthoc=:tamhane)*visual(SRidge; marks=:cld);
    axis=(xlabel="Body mass (g)",ylabel="Species"),figure=(size=(850,500),))
save("penguin-ridges.svg",figure)
nothing # hide
```

![Penguin body-mass ridges using the shared group-comparison pathway](penguin-ridges.svg)

Bandwidth, ridge height normalization and overlap change the picture, not the
tested observations. Shared CLD letters still mean nonrejection, not equivalence.

## 11. Add Distribution Context to an Association

```@example tour
association = sscatterstats(penguins.bill_length_mm,penguins.body_mass_g;
    marginal_x=:histogram,marginal_y=:density,
    axis=(xlabel="Bill length (mm)",ylabel="Body mass (g)"))
save("penguin-marginals.svg",association.figure)
println(statistical_report(association.result; report=:detailed))
```

![Pooled penguin measurements with one jointly retained sample for all panels](penguin-marginals.svg)

This is a pooled correlation, not a species-adjusted relationship or a causal
effect. For group-specific association use [faceted SScatter](../analysis/correlation.md);
for adjusted predictions use the regression formula. The center and both margins
use the same complete x-y rows, rather than silently using different samples.

## Choose your next step

- Understand [data, questions, and results](../concepts/architecture.md).
- Learn the meaning of [reports, counts, and intervals](../analysis/reporting.md).
- Compare [GLM probabilities, ratio effects, and diagnostics](../analysis/regression-effects.md).
- Refine [comparison families](../analysis/comparison-families.md) or [dodge roles](../analysis/partitions.md).
- Browse the [recipe atlas](../graphics/overview.md).
- Add a [custom test](register-a-test.md) or [statistical body](../extending/sample-recipe.md).
- Keep the [cheat sheet](../reference/cheatsheet.md) nearby.
