# SHeatmap

Draw counts as a heatmap with cell-level post-hoc labels or component-wise CLDs.

## Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

## Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, independent of `opacity`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit `test`, `alpha`, and `cld` cannot accompany a result. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

## Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

## Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=14`: Annotation text size.
- `opacity=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

## Body Keywords
- `colormap=:viridis`: Count-to-color palette.
- `colorrange=automatic`: Limits for count colors; use a common range to compare panels visually.
Compatible native appearance follows `Makie.heatmap`, including interpolation and clipping colors. Inference always uses raw counts, not interpolated colors. Transpose counts and swap keys together to change axis roles.

## Returns
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `sheatmap!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

## Example
```@example sheatmap_guide
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sheatmap(counts; cld=true, test=:chisq_bonferroni, colormap=:viridis)
save("sheatmap.svg", figure)
nothing # hide
```

![Draw counts as a heatmap with cell-level post-hoc labels or component-wise CLDs.](sheatmap.svg)

## Cell evidence versus component comparisons

The left panel asks which cells depart from independence. The right panel compares
row proportions within each column/component. Both color the same raw count table;
changing the inferential question changes the labels, not the counts.

```@example sheatmap_questions
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure = Figure(size=(960, 400))
cell_axis = Axis(figure[1, 1]; title="Cell post-hoc · adjusted residuals",
    xlabel="Row group", ylabel="Component")
sheatmap!(cell_axis, counts; test=:asr_bh, show_ns=true)
cld_axis = Axis(figure[1, 2]; title="Row proportions · component CLDs",
    xlabel="Row group", ylabel="Component")
sheatmap!(cld_axis, counts; test=:chisq_bonferroni, cld=true)
save("cell_questions.svg", figure)
nothing # hide
```

![Two distinct inferential questions on identical counts](cell_questions.svg)
