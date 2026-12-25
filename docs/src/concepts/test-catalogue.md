# Find the Right Test Before Drawing

You can now [inspect and reuse a result](results.md). But which analysis should
produce that result? A reference value, two independent groups, repeated measurements,
and an ordered dose response are different questions. No plotting geometry can
decide which study design you have.

This chapter maps those questions to AsteroG's analysis families, then shows how
to discover the methods installed in your session. The next chapter uses that
same discovery mechanism to add a deliberately imaginary test of our own.

## Backends supply methods; AsteroG supplies the path

[HypothesisTests.jl](https://juliastats.org/HypothesisTests.jl/stable/) implements
many established tests. AsteroG uses its sample tests through adapters, rather
than asking every plotting recipe to understand each backend object.
[HypothesisTestsExtra.jl](https://songtaogui.github.io/HypothesisTestsExtra.jl/dev/)
provides additional grouped, post-hoc, ordered-trend, and cell-analysis tools used
by AsteroG. Consult those packages for the methods' assumptions and backend details.

AsteroG coordinates data preparation, identities, comparisons, correction,
inspectable results, and graphical annotations. **Backend availability is not
the same as AsteroG support:** a method needs a suitable preparation and result
contract before it can participate safely in this workflow.

| Scientific question | AsteroG path | Where to learn it |
|---|---|---|
| Does one population differ from a reference? | One-sample t, sign, signed-rank | [One sample](../analysis/one-sample.md) |
| Do independent or matched samples differ? | Student/Welch t, Mann–Whitney, paired t/sign/signed-rank | [Two samples](../analysis/two-sample.md) |
| Is there evidence of a difference among several groups? | ANOVA, Welch ANOVA, Kruskal–Wallis; explicit compatible post-hoc methods | [Multiple groups](../analysis/multiple-groups.md) |
| Which planned pairs, or which ordered trend? | Explicit comparison families; Jonckheere–Terpstra | [Families and trends](../analysis/comparison-families.md) |
| Which cells or components differ in a count table? | Cell residual/Fisher evidence and component CLD | [Count tables](../analysis/contingency.md) |
| How does a response depend on predictors? | Formula-based LM/GLM and Gaussian LMM, via optional backends | [Regression](../analysis/regression.md) |
| Are two numerical measurements associated? | Pearson or approximate Spearman correlation with aligned rows | [Correlation](../analysis/correlation.md) |

## A Searchable Test Catalogue

`list_tests()` returns a DataFrame, not a vector of symbols. There is one row per
canonical method. Aliases stay in a separate tuple-valued column so they do not
look like additional tests. Here is a compact view of the live catalogue:

```@example catalogue
using AsteroG, DataFrames
catalogue = list_tests()
select(catalogue, :name, :canonical, :aliases, :kind, :paired)
```

Keep the full table when you need descriptions, response/group contracts,
statistic labels, minimum retained observations per sample, alternatives, and
compatible post-hoc metadata. The `posthoc` column is a suggested compatible
method, not an exhaustive list and not a request to execute a follow-up.

The `data` field describes the registered adapter's response contract. Supported
ordered categorical responses can be converted to ranks during preparation;
see [ordered responses](../analysis/comparison-families.md) rather than assuming
that a `:numeric` backend contract means arbitrary numeric coding is appropriate.

```@example catalogue
list_tests(kind=:twosample, group=:categorical, data=:numeric)
```

For associations, use `list_tests(kind=:correlation)`. These adapters receive
aligned x-y measurements through `compute_correlation` or an explicit correlation
`sigmark`; they are not two independent samples split by a category column.

The filters are combined with AND; omitted filters are unrestricted. Use
`group=:none` for tests without a grouping variable, and `group=:ordered` for
ordered-group methods. An unmatched combination returns an empty table with
the same columns. These are metadata searches, not automatic assumption checks.

For another field, ordinary DataFrames operations are enough:

```@example catalogue
filter(:paired => identity, list_tests(kind=:twosample))
```

## From a row to an executable method

Use `canonical` or one of its aliases as `test`. `test_info` retrieves the richer
metadata object and adapter behind the row:

```@example catalogue
test_info(:wttest)
```

An alias changes spelling, not assumptions or numerical behavior. Prefer the
canonical name in shared analysis scripts when it makes the method clearer.
The catalogue covers **registered sample methods**; cell analyses and regression
models have distinct contracts and are documented in their own chapters.

## What if my method is missing?

First check [capabilities and boundaries](../reference/capabilities.md), then
decide whether the method fits an existing sample contract. A time-series test
that requires ordered dependent observations cannot safely be disguised as an
ordinary independent-sample callback.

If it does fit, a `TestAdapter` supplies execution and result normalization;
`register_test!` supplies identity and discoverable metadata. In
[Register Your First Test](../tutorials/register-a-test.md), we will register a
comically optimistic callback, discover it here, run it with `sigmark`, draw it,
and unregister it. Its intentionally wrong inference makes the boundary between
framework guarantees and statistical validity particularly clear.
