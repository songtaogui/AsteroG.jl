# SBubble

Draw a count table with independent size, color, shape and text encodings.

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
- `size_by=:count`: Field controlling area; use `:adjusted_p`, `:neglog10_p`, an aligned numeric matrix/vector, or `nothing` for fixed `markersize`.
- `size_range=(0.0, 36.0)`: Minimum/maximum marker diameters. With zero minimum, zero-origin limits and a single shape, area is proportional to the size field.
- `size_limits=automatic`: Field limits, defaulting to zero through the observed maximum (at least 1); values outside explicit limits are clamped.
- `color_by=:adjusted_p`: `:count`, `:adjusted_p`, `:neglog10_p`, an aligned field, or `nothing` for fixed `color`.
- `text_by=:count`: `:count`, `:stars`, `:pvalue`, `:count_stars`, `:cld`, or `:none`. This controls labels instead of shared `marks`/`label_format`.
- `marker_by=nothing`: Fixed shape; use `:row`, `:column`, or an aligned marker field for varying shapes.
- `marker_palette=[:circle, :rect, :utriangle, :diamond, :star5]`: Category shapes, or a key-to-marker dictionary. Too few shapes is an error; no silent recycling.
- `marker=:circle`, `markersize=16`, `color=:steelblue`: Fixed values when the corresponding selector is disabled.
- `colormap=:viridis`: Numeric color palette; other compatible appearance options follow `Makie.scatter` (for example stroke and color limits).
Aligned fields follow the **aggregated column-major cell order**, not raw record order. Different marker shapes or a positive minimum size break exact count-area ratios. For `cld=true`, use `color_by=:count, text_by=:cld`; there is no unique per-cell p-value. For AoG-trained scales and legends use `statbubble`, not `visual(SBubble)`.

## Returns
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `sbubble!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

## Example
```@example sbubble_guide
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sbubble(counts; test=:asr_bh, text_by=:count_stars, size_range=(12, 64), marker=:circle)
save("sbubble.svg", figure)
nothing # hide
```

![Draw a count table with independent size, color, shape and text encodings.](sbubble.svg)
