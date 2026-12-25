# Statistical Reports, Sample Sizes, and Uncertainty

A plot can be numerically correct and still tell the wrong story. Does its `n`
count rows, subjects, complete pairs, or trials? Is the displayed p-value adjusted?
Does a shaded band describe a fitted mean or a future observation?

After choosing the [statistical controls](controls.md), answer these questions
before choosing a label format. AsteroG separates **numerical results**, **report
content**, and **graphical placement**. Changing a report must not change the test.

## Start with the Result, Not the Stars

```@example reporting
using AsteroG, CairoMakie, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=8)
values = [1 + 0.9group + 0.7sin(index) + index/5
    for group in 0:2 for index in 1:8]
result = compute_stats(groups, values; test=:welch_t,
    comparisons=:reference, reference="Control",
    order=["Control", "Low", "High"], adjust=:holm)
println(statistical_report(result; report=:detailed))
```

The report names the method and statistic, includes available degrees of freedom,
and distinguishes `p` from `p_adj`. Small probabilities use a threshold such as
`p <0.001`, never a rounded `p = 0`. An unavailable effect or interval is omitted,
not manufactured from the p-value.

For programmatic work, keep the numerical table rather than parsing this text:

```@example reporting
table = statistical_table(result)
select(table, :group1, :group2, :raw_pvalue, :pvalue, :adjustment,
    :conflevel, :interval_scope, :n_obs, :n1, :n2, :n_pairs)
```

`n_obs` is the number of retained observations in the analysis family. `n1` and
`n2` describe the samples actually used by that comparison. `n_pairs` is populated
only for paired comparisons. Thus a family containing three groups can have a
larger `n_obs` than the observations used in any one comparison.

## Three Controls with Different Jobs

| Control | Question it answers |
|---|---|
| `report=:compact`, `:detailed`, `:none` | How much overall report content should appear? |
| `marks=:bracket`, `:cld`, `:overall`, `:none` | Which supported statistical geometry should be drawn? |
| `label_format=:stars` or `:pvalue` on grouped plots | How should a comparison be labelled? |
| `show_n=true` | Should retained sample/count information appear? |
| `show_ns=false` | Should non-rejected hypotheses be hidden from the picture? |

`report=:none` is not a request to discard comparisons or suppress every bracket.
Use `marks=:none` for that. On one-sample plots, the tuple `label_format` selects
estimate/statistic/p-value fields; on regression plots, it selects model fields.
There is no single overloaded label option that pretends these are the same objects.

```@example reporting
figure = Figure(size=(1000, 470))
left = Axis(figure[1,1]; title="Adjusted comparison labels",
    xticks=(1:3, ["Control","Low","High"]))
right = Axis(figure[1,2]; title="Same analysis, descriptive presentation",
    xticks=(1:3, ["Control","Low","High"]))
sboxplot!(left, groups, values; result, label_format=:pvalue, color=:steelblue)
sboxplot!(right, groups, values; result, marks=:none,
    report=:none, show_n=false, color=(:teal,0.55))
save("report-levels.svg", figure)
nothing # hide
```

![The same result with and without statistical presentation](report-levels.svg)

Both plots retain the complete result. Neither hiding marks nor changing colors
reruns inference, reduces the correction family, or changes the exported table.

## What Exactly Does n Mean?

| Analysis | Count shown or retained |
|---|---|
| One sample | Nonmissing observations used in the analysis |
| Independent groups | Retained observations in each group |
| Paired groups | Group-level `n_obs` plus complete `n_pairs` for each requested comparison |
| Correlation | Complete x-y measurement pairs after joint filtering |
| Regression | Model rows retained after formula/weight/offset filtering (`n_obs`) |
| Contingency table | Sum of original counts (`N`), not the number of aggregated records |
| Proportion bars | Original count total for each bar |

An LMM observation count is **not** the number of subjects. A binomial model-row
count is **not** necessarily its number of trials. AsteroG does not relabel either
quantity as an effective sample size. For repeated-measure designs, report the
study's subject/cluster counts separately when they are scientifically relevant.

### Incomplete Pairs Are a Particularly Important Case

```@example reporting
paired_groups = [fill("Before", 5); fill("After", 4)]
subjects = [1,2,3,4,5, 1,2,3,4]
measurements = [1.,2,4,3,5, 2,4,5,5]
paired_result = compute_stats(paired_groups, measurements;
    paired=true, id=subjects, order=["Before","After"])
println(statistical_report(paired_result))
```

Five observations are available before treatment, four after, but only four
complete pairs enter the paired test. A plot may honestly show all nine points
while testing those four pairs. [Paired connecting lines](two-sample.md) draw only
the real matches; they never connect the fifth observation to an arbitrary row.

Grouped recipes reserve annotation room for their count summary and statistical
marks. `n_position`, `n_size`, and `show_n` control the count display. Explicit axis
limits remain your decision; extremely small panels may need a shorter report or
larger figure rather than more information squeezed into the same area.

## Correction Families and Confidence Intervals Are Separate

Three distinctions must survive both table export and graphical formatting:

1. **Raw versus adjusted probability.** Elementary comparisons store both. Some
   post-hoc backends provide only their method-specific adjusted probability;
   AsteroG does not invent a raw value.
2. **Family scope.** Group/dodge families and facets are corrected independently.
   Drawing multiple panels does not silently create a study-wide correction.
3. **Interval scope.** Adjusting p-values with Holm or BH does not turn ordinary
   individual confidence intervals into simultaneous intervals. Post-hoc intervals
   retain their method-specific meaning and confidence level.

The `interval_scope` field preserves this distinction. For post-hoc results it
can be `:backend`: consult the selected method rather than assuming all post-hoc
intervals use the same construction. The reported level follows the backend's
significance level; ordinary individual intervals use `conflevel`.

## A Band Must Name Its Target

| Quantity | Meaning |
|---|---|
| Coefficient interval | Uncertainty in a model coefficient or explicitly transformed effect |
| Mean confidence band | Pointwise uncertainty in the fitted mean/probability at stated covariates |
| Prediction interval | Uncertainty for a new independent observation; currently unweighted LM only |
| SD or SEM error bars | Descriptive spread or standard error; neither is automatically a confidence interval |
| QQ reference line | A geometric comparison, not an acceptance region or confidence envelope |

[Regression effects and intervals](regression-effects.md) applies these distinctions
to probabilities, odds ratios, conditional differences, and diagnostics. Before
moving there, remember the simplest rule: **a formatting option never supplies a
missing statistical assumption**.
