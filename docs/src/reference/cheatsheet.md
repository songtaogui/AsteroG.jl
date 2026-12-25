# Cheat Sheet

Use this as a reminder after the [quick start](../tutorials/quickstart.md).
These snippets are independent patterns; substitute your own table and columns.

## Sample inference

```julia
compute_stats(values; test=:one_sample_t, null=0.)
compute_stats(groups, values; test=:welch_t)
compute_stats(groups, values; test=:welch_anova, posthoc=:tamhane)
compute_stats(groups, values; test=:mann_whitney, comparisons=:pairwise, adjust=:holm)
compute_stats(groups, values; comparisons=:reference, reference="Control")
```

Use `order` for scientific ordering, `id` for subject identity, and `siglevel` for
the decision threshold. `alpha` is not the significance keyword.

## Declare, inspect, then draw

```julia
spec = data(table) * mapping(:group, :response) * sigmark(test=:welch_t)
result = analysis(spec)
statistical_table(result)
draw(spec * visual(SBoxPlot; result, label_format=:pvalue))
```

`result` takes precedence over visual statistical keywords; explicit visual
keywords override a `sigmark` declaration with a warning. Presentation options
belong in the visual, not in `sigmark`.

## Partition without pooling

```julia
data(table) * mapping(:sex, :mass; col=:species) * sigmark(test=:welch_t) |> analysis
data(table) * mapping(:group, :response; dodge=:treatment) *
    sigmark(compare=:dodge) |> analysis
```

## Models and effects

```julia
spec = data(table) * mapping(:x, :y; color=:group) * regmark(@formula(y ~ x * group))
model = analysis(spec)
draw(spec * visual(SRegression; result=model))
scoefficient(model)
```

An interaction tests a difference in slopes. Two separate p-values do not.
Use `regression_test` for coefficient/contrast tests and `compare_models` for
supported nested-model comparisons.

## Choose a body

| Question | Body |
|---|---|
| One distribution | `SDensity`, `SHistogram`, `SECDF`, `SQQ` |
| Group distributions | `SBoxPlot`, `SViolin`, `SBeeSwarm`, `SRainClouds`, `SRidge` |
| Summaries plus observations | `SBarSwarm` |
| Mean summaries | `SBarPlot`, `SErrorBar` |
| Count-table evidence | `SHeatmap`, `SBubble`, `SProportion`, `SSankey` |
| Model predictions/effects | `SRegression`, `SCoefficient` |
| Two ranked distribution panels | `srankshift` |
| Correlation and marginals | `SScatter`, `sscatterstats` |
| Fitted-model diagnostics | `regression_diagnostics`, `regdiagnostics` |

## Useful controls

| Goal | Control |
|---|---|
| Numerical labels | `label_format=:pvalue` |
| Omit non-rejected comparisons | `show_ns=false` |
| Compact letters | `marks=:cld` plus a compatible explicit `posthoc` |
| Keep missing handling strict | `dropmissing=false` |
| Clean ordinary AoG layers | `data(table) * mapclean(:group, :response) * visual(BoxPlot)` |
| Classic axes and readable text | `set_theme!(theme_asterog())` |
| Inspect available tests | `list_tests()`, `test_info(:welch_t)` |
| Filter the test catalogue | `list_tests(kind=:twosample, group=:categorical, data=:numeric)` |
| Reproducible jitter | `visual(SBeeSwarm; algorithm=:uniform, seed=23)` |
| Density-shaped point placement | `visual(SBarSwarm; algorithm=:quasirandom, swarm_color=:black)` |
| Concise/detailed numerical report | `statistical_report(result; report=:detailed)` |
| Hide sample counts | `show_n=false` |
| Connect matched observations | `paired=true, id=subjects, connect_pairs=true` on swarm recipes |
| Percentages inside normalized bars | `sproportion(counts; text_by=:proportion, text_digits=1)` |
| Odds/mean ratio coefficients | `regression_effects(model; scale=:ratio)` or `scoefficient(model; effect_scale=:ratio)` |
| Conditional probability difference | `regression_contrast(model, first_table, second_table)` |
| New-observation LM intervals | `predict_regression(model, grid; interval=:prediction)` |
| Correlation exploration | `data(table) * mapping(:x,:y) * sigmark(test=:pearson) |> analysis` |

See [statistical controls](../analysis/controls.md) for defaults and validation rules.
