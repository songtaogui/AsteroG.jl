# SSankey

Draw a bipartite contingency flow with statistical labels inside cell ribbons.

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
- `node_gap=0.03`: Separation between adjacent nodes in normalized layout coordinates.
- `node_width=0.04`: Node width in layout coordinates.
- `colormap=:tab10`, `colorrange=automatic`: Ribbon/component colors.
- `node_labels=true`, `node_label_size=12`: Show and size category labels.
- `mark_position=0.15`: Fraction along the ribbon used for its annotation; near-source positions avoid central crossings.
Widths encode raw counts. This is a two-sided contingency layout, not a general directed-graph Sankey engine. Bodies use `Makie.poly`/`Makie.text`, with only the documented controls exposed.

## Returns
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `ssankey!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

## Example
```@example ssankey_guide
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = ssankey(counts; cld=true, test=:chisq_bonferroni)
save("ssankey.svg", figure)
nothing # hide
```

![Draw a bipartite contingency flow with statistical labels inside cell ribbons.](ssankey.svg)
