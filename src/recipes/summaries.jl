"""
    serrorbar(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = serrorbar(groups, values; marks=:cld, error=:sd, color=:coral)
```
"""
Makie.@recipe SErrorBar (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    error = :sem
    markersize = 8
    linewidth = 1.5
    whiskerwidth = 10
end

function prepare_summary!(plot; include_samples=true)
    Makie.map!(plot, [:stat_context, :stat_anchors, :sample_positions, :error, :clean_color, :orientation],
        [:summary_positions, :summary_means, :summary_errors, :summary_colors, :summary_x, :summary_y, :summary_direction, :summary_anchors]) do context, anchors, positions, error, color, orientation
        error in (:sem, :sd) || throw(ArgumentError("error must be :sem or :sd; these are not confidence intervals."))
        selected = [findall(isequal(key), context.observation_keys) for key in context.labels]
        samples = [context.y[indices] for indices in selected]
        means = mean.(samples)
        errors = error == :sem ? std.(samples) ./ sqrt.(length.(samples)) : std.(samples)
        colors = if color isa AbstractVector
            length(color) == length(context.y) || throw(ArgumentError("Provide one color per observation."))
            map(selected) do indices
                all(isequal(color[first(indices)]), color[indices]) || throw(ArgumentError("A summarized group must have one consistent color; map dodge to separate subgroups."))
                color[first(indices)]
            end
        else
            color
        end
        upper = include_samples ? max.(anchors.upper, means .+ errors) : means .+ errors
        lower = include_samples ? min(minimum(context.y), minimum(means .- errors)) : minimum(means .- errors)
        bounds = (lower, maximum(upper))
        body_anchors = GroupAnchors(context.labels, anchors.centers, upper; value_limits=bounds)
        horizontal = orientation == :horizontal
        (anchors.centers, means, errors, colors, horizontal ? means : anchors.centers, horizontal ? anchors.centers : means,
            horizontal ? :x : :y, body_anchors)
    end
    return plot
end

Makie.convert_arguments(::Type{<:SErrorBar}, groups::AbstractVector, values::AbstractVector) = (groups, values)

"""
    sbarplot(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sbarplot(groups, values; marks=:cld, error=:sd, color=:teal)
```
"""
Makie.@recipe SBarPlot (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    error = :sem
    fillto = Makie.automatic
    whiskerwidth = 10
end

Makie.convert_arguments(::Type{<:SBarPlot}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function Makie.plot!(plot::SBarPlot)
    prepare_statistics!(plot)
    prepare_summary!(plot; include_samples=false)
    Makie.barplot!(plot, plot.summary_positions, plot.summary_means; color=plot.summary_colors,
        width=plot.sample_width, gap=0, fillto=plot.fillto, direction=plot.summary_direction, visible=plot.visible)
    Makie.errorbars!(plot, plot.summary_x, plot.summary_y, plot.summary_errors;
        direction=plot.summary_direction, color=:black, whiskerwidth=plot.whiskerwidth, visible=plot.visible)
    draw_statmarks!(plot; anchors=:summary_anchors)
    return plot
end

function Makie.plot!(plot::SErrorBar)
    prepare_statistics!(plot)
    prepare_summary!(plot; include_samples=false)
    Makie.map!(plot, [:stat_context, :clean_markersize], :summary_markersize) do context, sizes
        sizes isa AbstractVector || return sizes
        map(context.labels) do key
            selected = sizes[findall(isequal(key), context.observation_keys)]
            all(isequal(first(selected)), selected) || throw(ArgumentError("Mean markers require a consistent markersize within each group."))
            first(selected)
        end
    end
    Makie.errorbars!(plot, plot.summary_x, plot.summary_y, plot.summary_errors;
        direction=plot.summary_direction, color=plot.summary_colors, linewidth=plot.linewidth,
        whiskerwidth=plot.whiskerwidth, visible=plot.visible)
    Makie.scatter!(plot, plot.summary_x, plot.summary_y; color=plot.summary_colors, markersize=plot.summary_markersize, visible=plot.visible)
    draw_statmarks!(plot; anchors=:summary_anchors)
    return plot
end

"""
    srainclouds(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = srainclouds(groups, values; posthoc=:tamhane, marks=:cld, color=:teal)
```
"""
Makie.@recipe SRainClouds (groups, values) begin
    statistical_attributes()...
    color = :steelblue
    markersize = 3
    side = :left
    plot_boxplots = true
    cloud_width = 0.6
end

Makie.convert_arguments(::Type{<:SRainClouds}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function Makie.plot!(plot::SRainClouds)
    prepare_statistics!(plot)
    Makie.map!(plot, [:sample_positions, :sample_values, :sample_width, :clean_color, :clean_markersize, :side, :plot_boxplots, :cloud_width, :orientation], :raincloud_settings) do positions, values, width, color, markersize, side, plot_boxplots, cloud_width, orientation
        (; positions, values, width, color, markersize, side, plot_boxplots, cloud_width, orientation)
    end
    body = Ref{Any}(nothing)
    Makie.on(plot, plot.raincloud_settings; update=true) do settings
        if body[] !== nothing
            previous = body[]
            filter!(child -> child !== previous, plot.plots)
            delete!(Makie.parent_scene(plot), previous)
        end
        body[] = Makie.rainclouds!(plot, settings.positions, settings.values;
            color=settings.color, markersize=settings.markersize, side=settings.side, plot_boxplots=settings.plot_boxplots,
            cloud_width=settings.cloud_width * settings.width, boxplot_width=0.15settings.width,
            boxplot_nudge=0., side_nudge=0.2settings.width, jitter_width=0.2settings.width,
            violin_limits=extrema, gap=0, orientation=settings.orientation)
        Makie.foreach_plot(body[]) do child
            child.visible = plot.visible[]
        end
    end
    Makie.on(plot, plot.visible) do visible
        Makie.foreach_plot(body[]) do child
            child.visible = visible
        end
    end
    draw_statmarks!(plot)
    return plot
end
