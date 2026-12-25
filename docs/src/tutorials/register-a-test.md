# The Suspiciously Optimistic Test

The [test catalogue](../concepts/test-catalogue.md) showed how AsteroG connects
several statistical families to one inspectable workflow. Suppose your field
needs a method that is not in that catalogue. How would it become discoverable,
usable in `sigmark`, and available to a statistical recipe without modifying
every plot type?

We will follow the entire lifecycle: define a backend adapter, register its
metadata, find it in `list_tests`, analyze data, reuse the result in a plot, and
finally unregister it. To keep the plumbing separate from genuine statistical
methodology, our example is intentionally absurd.

*Congratulations: everything is significant. Unfortunately, our test is imaginary.*

This optional tutorial teaches registration, not statistical methodology. The
adapter below fabricates a small p-value regardless of the observations. It is
not valid inference and must never be used for a scientific conclusion.

## 1. Give the adapter a backend and a summary

An adapter receives already prepared sample vectors. `run` returns the backend
object to retain; `summarize` converts it into the fields AsteroG understands.
Unavailable quantities should be `missing`, not invented.

```@example lesson
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, Statistics
adapter = TestAdapter(
    kind=:twosample,
    min_observations=2,
    run=(samples, options) -> (; sizes=length.(samples), fabricated_p=0.0001),
    summarize=(backend, options) -> (;
        pvalue=backend.fabricated_p, statistic=missing,
        estimate=missing, confint=missing),
)
```

The `pvalue` field is required, finite, and between zero and one. This checks a
schema, not whether the number has a defensible sampling distribution.

## 2. Register, discover, execute, and clean up

Use a clearly artificial name. Registration changes process-wide state, so a
`finally` block removes it even if the demonstration fails.

```@example lesson
register_test!(:demo_always_significant, adapter;
    aliases=(:demo_optimist,), display_name="Imaginary optimistic test",
    description="Demonstration only: fabricated p-values, never valid inference.")
try
    catalogue = list_tests(kind=:twosample)
    println(catalogue[catalogue.canonical .== :demo_always_significant, :])
    println(test_info(:demo_optimist))
    data_table = DataFrame(group=repeat(["A", "B"], inner=6),
        value=repeat([1., 2, 3, 4, 5, 6], 2))
    spec = data(data_table) * mapping(:group, :value) *
        sigmark(test=:demo_always_significant)
    result = analysis(spec)
    show(stdout, MIME"text/plain"(), statistical_table(result))
    figure = draw(spec * visual(SBoxPlot; result, label_format=:pvalue);
        axis=(title="Demonstration only — fabricated p-values",),
        figure=(size=(750, 430),))
    save("imaginary.svg", figure)
finally
    unregister_test!(:demo_always_significant)
end
nothing # hide
```

![Identical samples annotated by an explicitly fabricated demonstration test](imaginary.svg)

The two groups are identical. The fake test still prints a tiny p-value. This is
the point: a plotting framework can enforce contracts, but cannot certify the
scientific meaning of a callback supplied by a user.

## 3. Replace the fiction with a real adapter

For a real extension, delegate to an established backend and honor the requested
alternative and confidence level. For example, AsteroG's built-in Welch adapter
already handles the details; inspect it through `test_info(:welch_t)`. Do not
register a partial replacement that silently ignores directional alternatives.

The adapter contract supports `:onesample`, `:twosample`, `:omnibus`, and `:trend`.
Declare `paired=true` only for a paired two-sample adapter; AsteroG then requires
subject IDs. Add aliases and descriptive metadata with `register_test!`, discover
methods with `list_tests`, and compare a genuine adapter against its backend in
[validation tests](../extending/validation.md).

Registration extends sample inference. It is not the regression-model extension
mechanism and does not automatically implement a cell-wise analysis.

Now return to real methods with [shared statistical controls](../analysis/controls.md).
The same execution path works for both examples; only a defensible backend can
make its statistical conclusions meaningful.
