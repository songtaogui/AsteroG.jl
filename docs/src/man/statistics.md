# Statistical semantics

## Define the family before choosing the geometry

| Input | Configuration | Comparison family |
| :--- | :--- | :--- |
| Group keys + observations | `test=:tamhane, alpha=0.05` | All pairs of groups in the input |
| Categories + dodge + observations | `compare`, `within` | One family per conditioning level |
| Integer count table | `test=:asr_bonferroni` | Cell post-hoc comparisons within the table |
| Integer count table | `cld=true, test=:chisq_bonferroni` | Pairwise row proportions within each component |
| Rank shift | One `test=:tamhane, alpha=0.05` | IDs compared separately on each side |

Select `test` and `alpha`, or provide `result` without either keyword. Omitting all three uses the documented default test. The drawing layer does not apply another
multiplicity correction. Correcting two panels separately does not provide joint
error control across their combined comparisons.

## Data transformations are not axis transformations

- `mapping(:value => log10)` changes the observations supplied to the test.
- `axis=(yscale=log10,)` changes display coordinates, not the observations.
- Sample recipes remove missing rows by default, but reject NaN/Inf; see [Missing observations](missing.md).
- Zero cells are allowed, but zero row/column margins are invalid for cell inference.
- Sample inference requires at least two groups and two finite observations per group.

## Retrieve results without recomputation

`statistical_results(plot)` returns `StatisticalResults` with `raw`, `families`, and
`metadata`. Use `format=:raw` for the underlying wrapper or `format=:table` for a
DataFrame. Sample tables retain group keys, p-values, rejection flags, method, and
alpha; cell tables additionally retain coordinates, counts, raw p-values, and the
adjustment method.

Cell CLD tables contain **pairwise comparisons per component**, not invented
per-cell p-values. Preserve backend letter strings such as `"a b"` verbatim.
Undefined p-values display as `NA`; they are not nonsignificant results.

Rank-shift structured/raw output is `(left=..., right=...)`. Tabular output includes
`side` and `condition`, with original IDs rather than display slots.

## Readable labels inside cells

`mark_color=:auto` selects black or white from the fill color. Use `:inverse` for
literal RGB inversion, or supply a color / vector aligned with visible anchors.
`mark_background` defaults to white; set it to the actual background for translucent
fills or dark themes. Contrast is computed from colors, not screen pixels: crossing
ribbons, very small bubbles, and complex backgrounds can require manual styling.
The [gallery](gallery.md) shows the same counts using different cell geometries.

## Choose the question before the label

Sample methods are `:tamhane` (default), `:tukey`, `:dunn_bonferroni`,
`:dunn_sidak` and `:nemenyi`. Use `marks=:cld` to summarize the same pairwise family
with letters rather than brackets. This changes presentation, not the test.

For counts, `cld=false` tests cells with `:asr` or `:fisher`. Suffixes
`_bonferroni`, `_bh` and `_fdr` specify adjustment; bare names are unadjusted.
`cld=true` asks a different question: compare row proportions separately within
each component using `:chisq` or `:fisher` with the same adjustment suffixes.
The default is `:chisq_bonferroni`. There is no single cell p-value for this family,
so a bubble CLD should use `color_by=:count, text_by=:cld`.

```julia
counts = [42 18 10; 16 38 16; 10 20 40]
sheatmap(counts; test=:asr_bh, alpha=0.05)
sproportion(counts; cld=true, test=:chisq_bonferroni, alpha=0.05)
```

`alpha` always denotes the inferential threshold. Cell recipes use `opacity` for
visual transparency; sample recipes accept alpha-bearing colors such as
`color=(:teal, 0.5)`. Star labels use conventional p-value cutoffs rather than
rescaling their thresholds with alpha; use numeric p-values to avoid ambiguity.

See the [HypothesisTestsExtra manual](https://songtaogui.github.io/HypothesisTestsExtra.jl/dev/)
for method definitions, assumptions and adjustment semantics. AsteroG validates the
method against the recipe's question and forwards inference to that backend; it
does not implement another competing statistical engine.
