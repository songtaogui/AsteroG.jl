"""
    sboxplot!(axis, groups, values; kwargs...)

Draw boxplots and keyed independent-sample comparisons.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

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
plot = sboxplot!(axis, groups, values; marks=:cld, color=:teal)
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
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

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
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

# Body Keywords
- `color=:steelblue`: Point and interval color; aligned observation colors must be constant within each summarized group.
- `error=:sem`: Standard error of the mean; `:sd` selects sample standard deviation. Neither is a confidence interval.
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
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

# Body Keywords
- `color=:steelblue`: Bar fill; per-observation colors must be constant within each summarized group.
- `error=:sem`: Standard error of the mean; use `:sd` for sample standard deviation. Neither is a confidence interval.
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

Draw raw observations with swarm offsets and statistical comparisons. Load SwarmMakie first.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

# Body Keywords
- `color=:steelblue`: Point color or one color per observation.
- `markersize=6`: Point diameter, scalar or one value per observation.
- `algorithm=:default`: Swarm placement algorithm, forwarded to SwarmMakie.
- `side=:both`: Draw on both sides of the category center or select a SwarmMakie-supported side.
Placement follows `SwarmMakie.beeswarm`; only the listed body controls are exposed, not arbitrary scatter keywords. Point offsets do not change statistical groups.

# Returns
Returns the `SBeeSwarm` plot added to the existing axis; does not create a figure.
Use `sbeeswarm!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie, SwarmMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbeeswarm!(axis, groups, values; marks=:cld, color=:teal)
```
"""
sbeeswarm!(axis::Makie.Axis, args...; kwargs...)

"""
    sbarswarm!(axis, groups, values; kwargs...)

Combine mean bars, swarm observations and descriptive error intervals. Load SwarmMakie first.

# Arguments
- `groups::AbstractVector`: Group keys, one per observation. Numeric keys are coordinates; other keys use first-appearance order.
- `values::AbstractVector`: Raw observations aligned with `groups`. Retained values must be finite real numbers. At least two groups and two observations per compared group are required.

# Statistical Keywords
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

# Body Keywords
- `color=:steelblue`: Bar fill; observation colors must be constant within each summarized group.
- `swarm_color=:black`: Independent point color, scalar or one per observation; it never inherits bar colors.
- `markersize=5`, `algorithm=:default`, `side=:both`: Swarm size and placement.
- `error=:sem`: Standard error of the mean; `:sd` selects sample standard deviation. Neither is a confidence interval.
- `fillto=automatic`: Bar baseline, forwarded to `Makie.barplot`.
The bodies use `Makie.barplot`, `Makie.errorbars` and `SwarmMakie.beeswarm`. Only the controls listed here and shared statistical/layout controls are forwarded.

# Returns
Returns the `SBarSwarm` plot added to the existing axis; does not create a figure.
Use `sbarswarm!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie, SwarmMakie
groups = repeat([1, 2, 3], inner=8)
values = [1.1, 1.8, 2.0, 2.4, 1.5, 2.2, 1.7, 2.6,
    2.4, 3.1, 2.8, 3.6, 3.2, 2.6, 3.8, 3.4,
    4.0, 4.8, 4.2, 5.1, 4.5, 5.3, 4.7, 5.0]
figure = Figure()
axis = Axis(figure[1, 1])
plot = sbarswarm!(axis, groups, values; marks=:cld, color=(:teal, 0.55), swarm_color=:black)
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
- `test::Symbol=:tamhane`: Independent-sample post-hoc method. See **Supported Methods** below.
- `alpha=0.05`: Significance threshold in `(0, 1)`, not visual transparency. Internally `nothing` means use the default or the supplied result's threshold.
- `result=nothing`: Reuse a keyed `PairwiseResult` for undodged input instead of computing inference. Do not also specify `test` or `alpha`. Keys and counts are checked, not observation identity; provenance remains the caller's responsibility.
- `dropmissing::Bool=true`: Remove rows containing missing groups, values, dodge keys, or supported per-observation style values, using one common mask before testing and drawing. Warn when deleting rows and narrow union element types. `false` rejects missing observations. NaN/Inf are errors in either mode.
- `compare=:groups`: Compare `:groups` or `:dodge`. The latter requires dodge keys.
- `within=automatic`: With dodge, condition on the other role; each level defines a separate multiple-comparison family. Explicit roles must agree with the comparison. Facets also define separate families; there is no figure-wide correction.
- `marks=:bracket`: `:bracket` for pairwise comparisons or `:cld` for compact letters. Shared letters indicate nonrejection, not equivalence.
- `show_ns=true`: Include nonrejected pairwise comparisons in bracket labels.
- `label_format=:stars`: Bracket labels use `:stars` or `:pvalue`. Decisions follow the selected test/alpha; stars use conventional p-value thresholds.

# Supported Methods
- `:tamhane` (default): Tamhane's T2, allowing unequal variances.
- `:tukey`: Tukey's HSD for an equal-variance parametric comparison.
- `:dunn_bonferroni`: Rank-based Dunn comparisons with Bonferroni adjustment.
- `:dunn_sidak`: Rank-based Dunn comparisons with Sidak adjustment.
- `:nemenyi`: Rank-based Nemenyi comparisons.

Methods describe independent samples, not paired or repeated measurements. No automatic normality test or automatic method selection is performed.

# Layout and Annotation Keywords
- `orientation=:vertical`: Use `:horizontal` to swap category and response axes.
- `dodge=automatic`: Optional one subgroup key per observation. `n_dodge=automatic` infers the number of dodge slots.
- `width=0.8`, `gap=0.2`, `dodge_gap=0.03`: Category/body width and gaps; shared positions align the body and marks.
- `mark_color=:black`, `mark_size=14`, `mark_linewidth=1.5`: Annotation color, text size, and bracket line width.
- `mark_gap=0.08`: Positive annotation spacing relative to the response extent.
- `bracket=(;)`: Native `Makie.bracket` options, for example `(style=:curly, width=12)`. Text and space are managed by AsteroG.
- `mark_autolimits=true`, `mark_padding=8`: Reserve space for annotation glyphs, with extra pixel clearance. Explicit axis limits take precedence.
- `visible=true`: Show/hide body and marks together.

For transparency use an alpha-bearing color such as `color=(:steelblue, 0.5)`; statistical `alpha` is never forwarded as body opacity.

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
plot = srainclouds!(axis, groups, values; marks=:cld, color=:teal)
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
- `alpha=0.05`: Significance threshold in `(0, 1)`, independent of `opacity`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit `test`, `alpha`, and `cld` cannot accompany a result. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=14`: Annotation text size.
- `opacity=1.0`: Body transparency, separate from the significance threshold.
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
- `alpha=0.05`: Significance threshold in `(0, 1)`, independent of `opacity`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit `test`, `alpha`, and `cld` cannot accompany a result. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=14`: Annotation text size.
- `opacity=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `width=0.8`: Stacked-bar width.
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
- `alpha=0.05`: Significance threshold in `(0, 1)`, independent of `opacity`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit `test`, `alpha`, and `cld` cannot accompany a result. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=14`: Annotation text size.
- `opacity=1.0`: Body transparency, separate from the significance threshold.
- `visible=true`: Body and annotation visibility.

# Body Keywords
- `node_gap=0.03`: Separation between adjacent nodes in normalized layout coordinates.
- `node_width=0.04`: Node width in layout coordinates.
- `colormap=:tab10`, `colorrange=automatic`: Ribbon/component colors.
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
- `alpha=0.05`: Significance threshold in `(0, 1)`, independent of `opacity`. Internally `nothing` inherits a supplied result's threshold.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `result=nothing`: Reuse a `CellResult` or `CellCLDResult`. Explicit `test`, `alpha`, and `cld` cannot accompany a result. Keys and observed counts must match; reordered keys are aligned.
- `marks=automatic`: Infer cell labels or CLDs from the result (`:cell` and `:cld` respectively). Incompatible mark types are rejected. SBubble instead chooses text with `text_by`.
- `show_ns=false`: Hide nonrejected cell labels unless enabled; does not alter inference.
- `label_format=:stars`: Cell labels use `:stars` or `:pvalue`; component CLDs use letters. SBubble uses `text_by` instead.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

# Annotation and Appearance Keywords
- `mark_color=:auto`: Choose black/white contrast against actual cell fills. `:inverse` requests RGB inversion; any explicit Makie color fixes the text color.
- `mark_background=:white`: Backdrop used when compositing translucent colors; match the axis background.
- `mark_size=14`: Annotation text size.
- `opacity=1.0`: Body transparency, separate from the significance threshold.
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

Mutating form of [`bubbleglyphs`](@ref). Draw precomputed bubble positions, sizes, colors, and text. This is the rendering
body used by `statbubble`, not a raw-count statistical recipe. Coordinate vectors
must align with the visual fields; `text` supplies the labels.

Add the body and its annotations to `axis` (or Makie's current axis when omitted)
and return the created `BubbleGlyphs` plot, not a new figure. Inputs and plot attributes
follow the nonmutating function; figure/axis creation options belong on the
container rather than this call. Explicitly passing an axis is recommended in
multi-panel figures. Changing styling does not redefine the statistical family.
"""
bubbleglyphs!(axis::Makie.Axis, args...; kwargs...)
