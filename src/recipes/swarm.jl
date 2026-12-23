"""
    sbeeswarm(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sbeeswarm(groups, values; marks=:cld, color=:teal)
```
"""
Makie.@recipe SBeeSwarm (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    markersize = 6
    algorithm = :default
    side = :both
end

"""
    sbarswarm(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sbarswarm(groups, values; marks=:cld, color=(:teal, 0.55), swarm_color=:black)
```
"""
Makie.@recipe SBarSwarm (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    swarm_color = :black
    markersize = 5
    algorithm = :default
    side = :both
    error = :sem
    fillto = Makie.automatic
end

Makie.convert_arguments(::Type{<:Union{SBeeSwarm,SBarSwarm}}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function draw_swarm_body! end

function _swarm_body!(plot)
    applicable(draw_swarm_body!, plot) || throw(ArgumentError("Load SwarmMakie (using SwarmMakie) before using SBeeSwarm or SBarSwarm."))
    return draw_swarm_body!(plot)
end

function Makie.plot!(plot::SBeeSwarm)
    prepare_statistics!(plot)
    _swarm_body!(plot)
    draw_statmarks!(plot)
    return plot
end

function Makie.plot!(plot::SBarSwarm)
    prepare_statistics!(plot)
    prepare_summary!(plot)
    Makie.barplot!(plot, plot.summary_positions, plot.summary_means; color=plot.summary_colors,
        width=plot.sample_width, gap=0, fillto=plot.fillto, direction=plot.summary_direction, visible=plot.visible)
    _swarm_body!(plot)
    Makie.errorbars!(plot, plot.summary_x, plot.summary_y, plot.summary_errors;
        direction=plot.summary_direction, color=:black, visible=plot.visible)
    draw_statmarks!(plot; anchors=:summary_anchors)
    return plot
end
