"""
    sboxplot!(axis, groups, values; kwargs...)

Draw boxplots and keyed independent-sample comparisons.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Fill color, or aligned observation colors.
- `show_outliers=true`: Show points beyond the whiskers; hiding them does not remove them from inference.
- `range=1.5`: Whisker extent in interquartile ranges.
Other compatible attributes follow `Makie.boxplot`, including stroke, median, whisker and outlier styling. AsteroG owns width, gaps, dodge and orientation; weights and coordinate-transform internals are not exposed through this body adapter.

# Returns
Returns the `SBoxPlot` plot added to the existing axis; does not create a figure.
Use `sboxplot!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sboxplot!(axis, groups, values; posthoc=:tamhane, marks=:cld, color=:teal)
```
"""
sboxplot!(axis::Makie.Axis, args...; kwargs...)

"""
    sviolin!(axis, groups, values; kwargs...)

Draw distribution densities with comparisons of the underlying observations.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Violin fill.
- `bandwidth=automatic`: KDE bandwidth; changing it does not change the tested samples.
- `npoints=200`: Density evaluation resolution.
- `show_median=true`: Draw the median indicator.
- `datalimits=extrema`: Density evaluation bounds.
Other compatible options follow `Makie.violin`, including `side`, `boundary`, `scale`, stroke and median styling. AsteroG owns geometry/dodge fields and does not forward weights.

# Returns
Returns the `SViolin` plot added to the existing axis; does not create a figure.
Use `sviolin!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sviolin!(axis, groups, values; marks=:cld, bandwidth=0.45, color=:coral)
```
"""
sviolin!(axis::Makie.Axis, args...; kwargs...)

"""
    serrorbar!(axis, groups, values; kwargs...)

Draw mean points and descriptive SD/SEM intervals with statistical annotations.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Point and interval color; aligned observation colors must be constant within each summarized group.
- `error=:sem`: Standard error of the mean; `:sd` selects sample standard deviation. Neither is a confidence interval.
- `whiskerwidth=10`: Error-bar end-cap width in pixels; use `0` to hide caps.
- `markersize=8`: Mean-point diameter. Aligned observation sizes must be constant within each summarized group.
- `linewidth=1.5`: Interval line width.
Bodies use `Makie.errorbars` and `Makie.scatter`; arbitrary native attributes are not automatically forwarded. Tests receive raw observations, not computed means.

# Returns
Returns the `SErrorBar` plot added to the existing axis; does not create a figure.
Use `serrorbar!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = serrorbar!(axis, groups, values; marks=:cld, error=:sd, color=:coral)
```
"""
serrorbar!(axis::Makie.Axis, args...; kwargs...)

"""
    sbarplot!(axis, groups, values; kwargs...)

Draw group means as bars with descriptive SD or SEM intervals.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Bar fill; per-observation colors must be constant within each summarized group.
- `error=:sem`: Standard error of the mean; use `:sd` for sample standard deviation. Neither is a confidence interval.
- `whiskerwidth=10`: Error-bar end-cap width in pixels; use `0` to hide caps.
- `fillto=automatic`: Bar baseline, forwarded to `Makie.barplot`.
Bodies use `Makie.barplot` and `Makie.errorbars`. Only the listed attributes and shared layout/annotation controls are exposed. Inference always uses raw samples rather than bar heights.

# Returns
Returns the `SBarPlot` plot added to the existing axis; does not create a figure.
Use `sbarplot!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbarplot!(axis, groups, values; marks=:cld, error=:sd, color=:teal)
```
"""
sbarplot!(axis::Makie.Axis, args...; kwargs...)

"""
    sbeeswarm!(axis, groups, values; kwargs...)

Draw raw observations with swarm offsets and statistical comparisons. SwarmMakie is loaded automatically by AsteroG.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Point color or one color per observation.
- `markersize=6`: Point diameter, scalar or one value per observation.
- `seed=123`: Reproducible random jitter for symbolic algorithms; `nothing` requests fresh randomness.
- `algorithm=:default`: SwarmMakie layout: `:default`, `:wilkinson`, `:none`, `:uniform`, `:pseudorandom`, or `:quasirandom`; also accepts a SwarmMakie algorithm object. Jitter does not guarantee nonoverlap; placement never changes the tested observations.
- `connect_pairs=false`: When enabled, connect complete ID-matched observations for the requested comparisons. Requires paired inference and explicit `id`, even with a supplied result. Links follow actual displayed jitter/swarm positions, never row order; incomplete observations remain visible without invented links.
- `pair_color=(:gray40,0.4)`, `pair_linewidth=1`: Connection appearance, independent of point colors.
- `side=:both`: Draw on both sides of the category center or select a SwarmMakie-supported side.
Placement follows `SwarmMakie.beeswarm`; only the listed body controls are exposed, not arbitrary scatter keywords. Point offsets do not change statistical groups.

# Returns
Returns the `SBeeSwarm` plot added to the existing axis; does not create a figure.
Use `sbeeswarm!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbeeswarm!(axis, groups, values; posthoc=:tamhane, marks=:cld, color=:teal)
```
"""
sbeeswarm!(axis::Makie.Axis, args...; kwargs...)

"""
    sbarswarm!(axis, groups, values; kwargs...)

Combine mean bars, swarm observations and descriptive error intervals. SwarmMakie is loaded automatically by AsteroG.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Bar fill; observation colors must be constant within each summarized group.
- `swarm_color=:black`: Independent point color, scalar or one per observation; it never inherits bar colors.
- `markersize=5`, `side=:both`: Swarm marker size and side.
- `algorithm=:default`: SwarmMakie layout: `:default`, `:wilkinson`, `:none`, `:uniform`, `:pseudorandom`, or `:quasirandom`; also accepts an algorithm object.
- `connect_pairs=false`: When enabled, connect complete ID-matched observations for the requested comparisons. Requires paired inference and explicit `id`, even with a supplied result. Links follow actual displayed jitter/swarm positions, never row order; incomplete observations remain visible without invented links.
- `pair_color=(:gray40,0.4)`, `pair_linewidth=1`: Connection appearance, independent of point colors.
- `seed=123`: Reproducible random jitter for symbolic algorithms; `nothing` requests fresh randomness. Algorithm objects manage their own seed.
- `error=:sem`: Standard error of the mean; `:sd` selects sample standard deviation. Neither is a confidence interval.
- `whiskerwidth=10`: Error-bar end-cap width in pixels; use `0` to hide caps.
- `fillto=automatic`: Bar baseline, forwarded to `Makie.barplot`.
The bodies use `Makie.barplot`, `Makie.errorbars` and `SwarmMakie.beeswarm`. Only the controls listed here and shared statistical/layout controls are forwarded.

# Returns
Returns the `SBarSwarm` plot added to the existing axis; does not create a figure.
Use `sbarswarm!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbarswarm!(axis, groups, values; posthoc=:tamhane, marks=:cld, color=(:teal, 0.55), swarm_color=:black)
```
"""
sbarswarm!(axis::Makie.Axis, args...; kwargs...)

"""
    srainclouds!(axis, groups, values; kwargs...)

Combine density, raw observations and optional box summaries in a statistical raincloud.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test=:auto`: Two independent numerical groups use Welch t-test; more groups use Welch ANOVA. Explicit methods include `:student_t`, `:welch_t`, `:paired_t`, `:mann_whitney`, `:wilcoxon_signed_rank`, `:anova`, `:welch_anova`, `:kruskal_wallis`, `:jonckheere_terpstra`, and `:none`. See `compute_stats` for input requirements.
- `posthoc=nothing`: Optional follow-up method: `:tukey` for ANOVA, `:tamhane` for Welch ANOVA, or `:dunn_bonferroni`, `:dunn_sidak`, `:nemenyi` for Kruskal-Wallis. No follow-up is implicitly triggered by significance.
- `comparisons`: Explicit key pairs or `:pairwise`, `:adjacent` (next minus previous), `:reference` (other minus reference). Multiple groups with a two-sample test require a comparison family.
- `order`, `reference`: Group order and reference key. Trends require explicit order or ordered categorical groups.
- `adjust=:auto`: Holm for multiple elementary comparisons; post-hoc methods retain their built-in correction. Also accepts `:none`, `:bonferroni`, `:bh` for elementary comparisons.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual confidence level. `alpha` is native graphical transparency.
- `alternative=:two_sided`, `null=0`: Direction (`:greater` or `:less` when supported) and null difference.
- `paired=false`, `id=nothing`: Pair by explicit unique subject IDs, never row order. Incomplete pairs are reported per comparison.
- `test_options=(;)`: Backend-specific named options; unsupported options fail.
- `result=nothing`: Reuse an `AnalysisResult` or compatible conditional result. Faceted AoG layers accept an `AnalysisCollection` keyed by panel identity; one result is never broadcast across facets. Keys and counts are checked; sample-result data provenance remains the caller's responsibility. AoG inference uses sorted comparison keys unless `order` is supplied, preserving ordered categorical levels; graphical color grouping does not select comparison direction.
- `dropmissing=true`: Remove missing required inputs and aligned per-observation attributes using one common mask. `false` rejects missing observations. NaN and Inf always fail.
- `compare=:groups`, `within=automatic`: With dodge, compare groups within each dodge level, or `compare=:dodge` within each group. Each family is corrected independently.
- `marks=:auto`: Comparisons use brackets, an overall hypothesis uses an overall annotation, and no test gives no marks. Explicit choices are `:bracket`, `:overall`, `:cld`, `:none`. CLD requires a complete supported post-hoc family.
- `show_ns=true`, `label_format=:stars`: Filter display only; `:pvalue` shows numeric bracket labels. Shared CLD letters mean nonrejection, not equivalence.

# Layout and Annotation Keywords
- `report=:compact`: Overall report density; `:detailed` includes available effects and interval semantics, `:none` hides the overall report. Brackets and CLD are controlled separately by `marks`.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Retained counts in relative axis coordinates. Paired results distinguish group `n_obs` from comparison-specific `n_pairs`; adjustments are reported per family.
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.6`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=16`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

Use native `alpha` or an alpha-bearing color for transparency; `siglevel` controls inference.

# Body Keywords
- `color=:steelblue`: Body color.
- `markersize=3`: Raw observation point size.
- `side=:left`: Density side, as supported by `Makie.rainclouds`.
- `plot_boxplots=true`: Include the box-summary body.
- `cloud_width=0.6`: Density width relative to the computed sample width.
The body uses `Makie.rainclouds`; only these selected controls are exposed. Box width, nudge and jitter are managed relative to the shared category width so annotations stay aligned. Density smoothing does not redefine the tested observations.

# Returns
Returns the `SRainClouds` plot added to the existing axis; does not create a figure.
Use `srainclouds!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = srainclouds!(axis, groups, values; posthoc=:tamhane, marks=:cld, color=:teal)
```
"""
srainclouds!(axis::Makie.Axis, args...; kwargs...)

"""
    sheatmap!(axis, counts; kwargs...)

Draw counts as a heatmap with cell-level post-hoc labels or component-wise CLDs.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`, independent of `alpha`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit inference controls are ignored with a warning when a result is supplied. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the raw count total, not the number of long-form rows. SProportion instead displays totals beside each bar.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=16`: Annotation text size.
- `alpha=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `colormap=:viridis`: Count-to-color palette.
- `colorrange=automatic`: Limits for count colors; use a common range to compare panels visually.
Compatible native appearance follows `Makie.heatmap`, including interpolation and clipping colors. Inference always uses raw counts, not interpolated colors. Transpose counts and swap keys together to change axis roles.

# Returns
Returns the `SHeatmap` plot added to the existing axis; does not create a figure.
Use `sheatmap!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sheatmap!(axis, counts; cld=true, test=:chisq_bonferroni, colormap=:viridis)
```
"""
sheatmap!(axis::Makie.Axis, args...; kwargs...)

"""
    sproportion!(axis, counts; kwargs...)

Draw row-normalized stacked proportions while testing the original count table.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`, independent of `alpha`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit inference controls are ignored with a warning when a result is supplied. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the raw count total, not the number of long-form rows. SProportion instead displays totals beside each bar.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=16`: Annotation text size.
- `alpha=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `width=0.8`: Stacked-bar width.
- `text_by=:proportion`: Data labels independent of significance marks; `:count` displays raw cell counts and `:none` hides data labels.
- `text_digits=1`, `text_threshold=0.04`: Percentage precision and minimum within-row fraction for data labels. Statistical marks are not filtered by this threshold. Row totals form the denominator; inference always uses original counts.
- `show_n=true`, `n_size=13`: Display each row total as `N`, not the number of table records.
- `orientation=:vertical`: Use `:horizontal` to swap axes.
- `colormap=:tab10`, `colorrange=automatic`: Component color scale.
- `color=automatic`: Use component colors by default; an explicit scalar or aligned cell colors overrides them.
Zero-height cells omit their labels. The body is built from `Makie.poly`; arbitrary polygon keywords are not forwarded. `cld=true` is useful for comparing each component across rows without mistaking displayed proportions for inference counts.

# Returns
Returns the `SProportion` plot added to the existing axis; does not create a figure.
Use `sproportion!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sproportion!(axis, counts; cld=true, test=:chisq_bonferroni)
```
"""
sproportion!(axis::Makie.Axis, args...; kwargs...)

"""
    ssankey!(axis, counts; kwargs...)

Draw a bipartite contingency flow with statistical labels inside cell ribbons.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`, independent of `alpha`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit inference controls are ignored with a warning when a result is supplied. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the raw count total, not the number of long-form rows. SProportion instead displays totals beside each bar.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=16`: Annotation text size.
- `alpha=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `node_gap=0.03`: Separation between adjacent nodes in normalized layout coordinates.
- `node_width=0.04`: Node width in layout coordinates.
- `colormap`: Muted qualitative ribbon palette by default (blue, cyan, green, gold, rose, purple, gray); use a color vector or Makie colormap name to override. `colorrange=automatic` controls its mapping.
- `node_labels=true`, `node_label_size=12`: Show and size category labels.
- `mark_position=0.15`: Fraction along the ribbon used for its annotation; near-source positions avoid central crossings.
Widths encode raw counts. This is a two-sided contingency layout, not a general directed-graph Sankey engine. Bodies use `Makie.poly`/`Makie.text`, with only the documented controls exposed.

# Returns
Returns the `SSankey` plot added to the existing axis; does not create a figure.
Use `ssankey!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure = Figure()
axis = Axis(figure[1, 1])
plot = ssankey!(axis, counts; cld=true, test=:chisq_bonferroni)
```
"""
ssankey!(axis::Makie.Axis, args...; kwargs...)

"""
    sbubble!(axis, counts; kwargs...)

Draw a count table with independent size, color, shape and text encodings.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys.
- `rows, columns, counts`: Alternatively supply row/column keys and a matching matrix, or three aligned long-form vectors. Repeated cells aggregate; absent combinations become zero. Rows map to x and columns to y for heatmaps/bubbles.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`, independent of `alpha`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit inference controls are ignored with a warning when a result is supplied. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `show_n=true`, `n_position=(0.02,0.98)`, `n_size=13`: Display the raw count total, not the number of long-form rows. SProportion instead displays totals beside each bar.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=16`: Annotation text size.
- `alpha=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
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

# Returns
Returns the `SBubble` plot added to the existing axis; does not create a figure.
Use `sbubble!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbubble!(axis, counts; test=:asr_bh, text_by=:count_stars, size_range=(12, 64), marker=:circle)
```
"""
sbubble!(axis::Makie.Axis, args...; kwargs...)

"""
    ranklinks!(axis,left_slots, right_slots; kwargs...)

Connect corresponding IDs between two ranked lists without performing inference.

# Arguments
`left_slots` and `right_slots` are nonempty equally sized vectors. Each contains
unique finite positive display positions, in the same ID order on both sides.

# Keyword Arguments
- `change=nothing`: One actual rank difference per ID. Positive means improvement (smaller rank). Defaults to left minus right display slots; supply average-rank changes when ties are present.
- `color=automatic`: Classify by change, or supply a fixed color / one color per ID.
- `increase_color=:seagreen`, `decrease_color=:indianred`, `unchanged_color=:gray55`: Classification colors.
- `linewidth=1.5`, `alpha=0.8`: Native line width and opacity. This nonstatistical component uses native visual alpha.
- `visible=true`: Link visibility.
The body uses `Makie.linesegments`; only the listed style controls are exposed.
Endpoints lie at x=0 and x=1. Use a reversed rank y axis if rank one belongs on top.

# Returns
The plot added to the supplied axis; no new figure is created. `ranklinks!(axis, ...)` adds to an existing axis;
`srankshift` combines this component with statistical distribution panels.

# Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = ranklinks([1, 2, 3], [3, 1, 2]; axis=(yreversed=true,))
```
"""
ranklinks!(axis::Makie.Axis, args...; kwargs...)

"""
    splittile!(axis,category_x, category_y; kwargs...)

Draw one triangular half of each rectangular cell without performing inference.

# Arguments
`category_x` and `category_y` are aligned coordinate vectors. Numeric coordinates
must be finite; categorical coordinates use first-appearance order. Direct overlays
must share category domains; AoG coordinates are managed by its scales.

# Keyword Arguments
- `width=1.0`, `height=1.0`: Positive finite cell dimensions in data coordinates.
- `half=:upper`: `:upper` or `:lower` triangle along the lower-left to upper-right diagonal.
- `color`: Fixed or mapped polygon fill, using native `Makie.poly` defaults.
- `visible=true`: Visibility.
Compatible native `Makie.poly` appearance attributes are forwarded, including
stroke, colormap and colorrange. Space/model/transformation internals are excluded.

# Returns
The plot added to the supplied axis; no new figure is created. Use `splittile!` for an existing axis or `splitcells`
for an AoG composition mapping two fields into complementary halves.

# Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = splittile([1, 2], [1, 1]; half=:upper, color=:teal)
splittile!(axis, [1, 2], [1, 1]; half=:lower, color=:coral)
```
"""
splittile!(axis::Makie.Axis, args...; kwargs...)

"""
    bubbleglyphs!(axis, horizontal, vertical; kwargs...)
    bubbleglyphs!(horizontal, vertical; kwargs...)

Draw precomputed bubble positions, sizes, colors, and text. This is the rendering
body used by `statbubble`, not a raw-count statistical recipe. Coordinate vectors
must align with the visual fields; `text` supplies the labels.

# Arguments
- `axis::Makie.Axis`: Target axis; omitting it uses Makie's current axis.
- `horizontal`, `vertical`: Aligned coordinate vectors for bubble centers.

# Keyword Arguments
- `color`, `marker`, `markersize`: Fill, marker shape, and marker size following
  `Makie.scatter`; each can be a scalar or an aligned vector.
- `text=""`: A label or an aligned vector of labels.
- `mark_color=:auto`: Automatic black/white contrast, `:inverse`, or an explicit
  text color.
- `mark_background=:white`: Background used to resolve translucent fills.
- `mark_size=16`: Label font size in pixels.
- `results=nothing`: Precomputed statistical information retained for extraction;
  this rendering body never performs a test.
- `alpha=1.0`, `visible=true`: Opacity and visibility of the body.
Other native `Makie.scatter` appearance attributes are forwarded, except
protocol-managed geometry fields. Changing styling does not redefine inference.

# Returns
The `BubbleGlyphs` plot added to the existing axis; no new figure is created.

# Example
```julia
using AsteroG, CairoMakie
figure = Figure()
axis = Axis(figure[1, 1])
bubbleglyphs!(axis, [1., 2.], [1., 1.]; markersize=[20., 30.],
    color=:steelblue, text=["12", "25"])
```
"""
bubbleglyphs!(axis::Makie.Axis, args...; kwargs...)
