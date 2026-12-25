"""
    sbeeswarm(groups, values; kwargs...)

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
- `seed=123`: Reproducible seed for symbolic `:uniform` and `:pseudorandom` algorithms. Use `nothing` for fresh random jitter.
- `algorithm=:default`: SwarmMakie layout: `:default`, `:wilkinson`, `:none`, `:uniform`, `:pseudorandom`, or `:quasirandom`; also accepts a SwarmMakie algorithm object. Jitter does not guarantee nonoverlap; placement never changes the tested observations.
- `connect_pairs=false`: When enabled, connect complete ID-matched observations for the requested comparisons. Requires paired inference and explicit `id`, even with a supplied result. Links follow actual displayed jitter/swarm positions, never row order; incomplete observations remain visible without invented links.
- `pair_color=(:gray40,0.4)`, `pair_linewidth=1`: Connection appearance, independent of point colors.
- `side=:both`: Draw on both sides of the category center or select a SwarmMakie-supported side.
Placement follows `SwarmMakie.beeswarm`; only the listed body controls are exposed, not arbitrary scatter keywords. Point offsets do not change statistical groups.

# Returns
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sbeeswarm(groups, values; posthoc=:tamhane, marks=:cld, color=:teal)
```
"""
Makie.@recipe SBeeSwarm (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    markersize = 6
    algorithm = :default
    seed = 123
    side = :both
    connect_pairs = false
    pair_color = (:gray40, 0.4)
    pair_linewidth = 1.0
end

"""
    sbarswarm(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sbarswarm(groups, values; posthoc=:tamhane, marks=:cld, color=(:teal, 0.55), swarm_color=:black)
```
"""
Makie.@recipe SBarSwarm (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    swarm_color = :black
    markersize = 5
    algorithm = :default
    seed = 123
    side = :both
    error = :sem
    fillto = Makie.automatic
    whiskerwidth = 10
    connect_pairs = false
    pair_color = (:gray40, 0.4)
    pair_linewidth = 1.0
end

Makie.convert_arguments(::Type{<:Union{SBeeSwarm,SBarSwarm}}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function _swarm_body!(plot::Union{SBeeSwarm,SBarSwarm})
    Makie.map!(plot, [:orientation], :swarm_direction) do orientation
        orientation == :vertical ? :y : :x
    end
    swarm = SwarmMakie.beeswarm!(plot, plot.sample_positions, plot.sample_values;
        direction=plot.swarm_direction,
        color=plot isa SBarSwarm ? plot.clean_swarm_color : plot.clean_color,
        markersize=plot.clean_markersize, algorithm=plot.algorithm, seed=plot.seed,
        side=plot.side, width=plot.sample_width, gap=0, visible=plot.visible)
    _draw_pair_connections!(plot, swarm)
    return plot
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
        direction=plot.summary_direction, color=:black, whiskerwidth=plot.whiskerwidth, visible=plot.visible)
    draw_statmarks!(plot; anchors=:summary_anchors)
    return plot
end
