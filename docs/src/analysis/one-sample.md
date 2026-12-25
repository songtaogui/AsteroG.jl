# One Sample: Compare with a Reference

Start with the simplest design after [preparing observations](missing-data.md): one measured variable and a meaningful reference. We will choose between mean- and location-based questions, inspect the result, and draw it without confusing smoothing or binning with inference. The [next chapter](two-sample.md) replaces the fixed reference with another sample.

Choose a reference that has a scientific meaning. A one-sample test asks about a
population relative to that reference; it does not compare histogram bins.

| Method | Question | Important distinction |
|---|---|---|
| `:one_sample_t` | Mean versus `null` | Requires numerical distances |
| `:sign` | Signs around a reference / median question | Does not use distance magnitudes |
| `:one_sample_signed_rank` | Symmetric location around a reference | Signed-rank assumptions differ from the sign test |

## Declare an explicit null

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
values = [8.2, 9.1, 10.4, 10.8, 11.0, 11.7, 12.8, 14.1, 16.0]
result = compute_stats(values; test=:one_sample_t, null=10., alternative=:greater)
statistical_table(result)
```

```@example lesson
figure, _, plot = sdensity(values; result,
    axis=(title="Hypothetical reference: 10 units", xlabel="Measurement"),
    figure=(size=(760, 420),))
save("one-sample.svg", figure)
nothing # hide
```

![Density, mean and median lines, and an explicit one-sample test](one-sample.svg)

The red and blue dashed lines are the mean and median. They are descriptive
summaries, not confidence limits or the null reference. Density bandwidth changes
the smooth curve, not the observations passed to the test.

## The same question through AoG

```@example lesson
table = DataFrame(value=values)
analysis(data(table) * mapping(:value) * sigmark(test=:sign, null=10.))
```

Without `null`, `test=:auto` performs no one-sample inference. This is useful for
descriptive plots. `marks=:none` hides an annotation; `test=:none` disables the
test itself. These are not interchangeable.

See [density](../graphics/recipes/density.md) and
[histogram](../graphics/recipes/histogram.md) for presentation choices. The sample
registry currently does not expose generic variance or goodness-of-fit tests.
