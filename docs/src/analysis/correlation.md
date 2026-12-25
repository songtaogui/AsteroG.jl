# Correlation Between Measurements

Sometimes neither measurement is naturally a response variable. You want to
describe association, not fit a conditional mean model. Unlike a
[two-group comparison](two-sample.md), this analysis needs two aligned numerical
columns. Unlike [regression](regression.md), it does not infer a prediction curve.

## Use the Same Declare–Inspect–Draw Workflow

```@example correlation
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames
table = DataFrame(length=collect(1.:24.),
    mass=[0.5index + 2sin(index) for index in 1:24])
spec = data(table) * mapping(:length, :mass) * sigmark(test=:pearson)
result = analysis(spec)
println(statistical_report(result; report=:detailed))
```

```@example correlation
figure = draw(spec * visual(SScatter; report=:detailed);
    axis=(xlabel="Length", ylabel="Mass"), figure=(size=(760,480),))
save("correlation.svg", figure)
nothing # hide
```

![Scatter observations with an explicit Pearson correlation report](correlation.svg)

`test=:pearson` makes the statistical input contract unambiguous: both positional
columns are measurements. A bare `sigmark()` does not guess correlation from two
numerical columns, which could also represent numeric category positions and a
response. On the correlation-specific `compute_correlation` and `SScatter`
interfaces, `:auto` resolves to Pearson.

## Choose the Meaning, Not the More Attractive p-Value

| Method | Estimate | Inference and limitations |
|---|---|---|
| `:pearson` | Linear correlation `r` | Backend t test for zero correlation; Fisher-z individual confidence interval |
| `:spearman` | Rank correlation `rho` | Average ranks for ties; approximate t-reference test; no confidence interval is claimed |

Both built-in adapters require at least four complete measurement pairs and
nonconstant inputs. They expose two-sided zero-correlation tests. Spearman's
p-value is not an exact small-sample or permutation result, especially with ties.
Neither method establishes causation or checks its own sampling assumptions.

```@example correlation
list_tests(kind=:correlation)
```

Correlation uses the same registry, but a distinct `kind=:correlation` input
contract. A custom adapter receives two jointly filtered vectors, not samples
split by category. [Registration](../tutorials/register-a-test.md) still supplies
the executable adapter, metadata and result normalization.

## One Joint Missing-Value Mask

```@example correlation
incomplete = compute_correlation([1.,2,missing,4,5,6], [1.,3,7,5,4,8])
incomplete.rows
```

The third row is absent from both measurements. Its y value is not paired with a
different x value. `show_n` counts retained measurement pairs, and a reused result
must contain the same multiset of x-y pairs; reordering does not create a new
analysis. Nonfinite values are rejected rather than silently treated as missing.

## Facets Define Analyses; Color Does Not

```@example correlation
panels = DataFrame(x=repeat(collect(1.:12.),2),
    y=[group*index/3 + sin(index) for group in 1:2 for index in 1:12],
    panel=repeat(["A","B"],inner=12))
faceted = data(panels) * mapping(:x,:y; col=:panel) * sigmark(test=:spearman)
results = analysis(faceted)
figure = draw(faceted * visual(SScatter; result=results);
    figure=(size=(1000,430),))
save("correlation-facets.svg", figure)
nothing # hide
```

![Independent rank-correlation analyses in two facets](correlation-facets.svg)

The collection retains original row identities and panel keys. No between-panel
correction is implied. Color changes point appearance within a panel; use explicit
facets when you want separate correlations. Subject-ID matching and dodge
comparisons belong to the sample-comparison path, not this interface.

To show the distributions of both measurements beside the scatter, continue to
the [marginal-distribution template](../graphics/marginal-distributions.md).
