# Statistical Decisions and Shared Controls

Having [found a method](../concepts/test-catalogue.md), you still need to specify the hypothesis, its direction, and any follow-up comparisons. These decisions belong to the analysis rather than the geometry. Learn their shared vocabulary here, then use [sigmark](sigmark.md) to try them without repeatedly rebuilding a figure.

Start with the question, not the annotation. These controls describe the sample
analysis; cell and regression paths share the philosophy but have their own
applicable keywords.

| Control | Meaning | Typical choice |
|---|---|---|
| `test` | Primary hypothesis test | `:welch_t`, `:welch_anova`, `:none` |
| `posthoc` | Compatible follow-up method | `:tamhane` after Welch ANOVA |
| `comparisons` | Family of group pairs | `:pairwise`, `:reference`, explicit pairs |
| `adjust` | Supported multiplicity adjustment | `:holm` for repeated two-sample tests |
| `siglevel` | Rejection threshold | `0.05` |
| `conflevel` | Confidence level where intervals exist | `0.95` |
| `alternative` | Direction of the alternative | `:two_sided`, `:less`, `:greater` |
| `null` | Reference value for a one-sample question | `0.0` |
| `paired`, `id` | Matching design and observation identity | `true`, subject IDs |
| `order`, `reference` | Comparison direction and reference group | Explicit category keys |
| `test_options` | Adapter-specific backend options | A named tuple |

## What `:auto` means

Automatic selection uses input kind and explicit controls, not preliminary
normality/variance testing. For numerical independent samples it selects Welch
methods; matched numerical samples use a paired t-test. Ordered categorical
responses select supported rank/sign methods. A one-sample input **without a
null** defaults to no test. Supplying a compatible `posthoc` can determine the
primary omnibus family. Consult the executed `result.plan`, not an assumption
about what the default ought to have selected.

## A complete analysis is more than a primary p-value

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
groups = repeat(["Control", "Low", "High"], inner=12)
values = [offset + sin(index) + index / 5 for offset in (0., 1.2, 3.) for index in 1:12]
table = DataFrame(group=groups, response=values)
result = compute_stats(groups, values; test=:welch_anova,
    posthoc=:tamhane, siglevel=0.05, conflevel=0.95)
statistical_table(result)
```

Post-hoc methods may implement their own correction. Do not stack an additional
adjustment on top without checking the supported contract. Confidence intervals
may be individual or unavailable even when adjusted p-values are supplied; read
the exported interval scope rather than treating every interval as simultaneous.

## Priority is not silent ambiguity

1. An explicit compatible `result` has highest priority.
2. Explicit statistical controls in the visual override declaration controls.
3. Declaration controls override defaults.

Conflicting or ignored controls emit warnings. Reusing a result does not disable
data/result validation. `alpha` remains visual opacity; use **`siglevel`** for
statistical decisions.

`show_ns=false`, bracket positions, colors, and label formats do not remove
hypotheses from the exported analysis. They change the presentation.

For detailed method assumptions and the backend's cell/post-hoc implementations,
see [HypothesisTestsExtra](https://songtaogui.github.io/HypothesisTestsExtra.jl/dev/).
Only the methods exposed by the [capability reference](../reference/capabilities.md)
are currently available through AsteroG's corresponding interfaces.

Next, [Reports, Sample Sizes, and Uncertainty](reporting.md) explains how these
choices should be communicated. In particular, p-value adjustment does not turn
an individual interval into a simultaneous one, and a paired test's count need
not equal the number of visible observations.
