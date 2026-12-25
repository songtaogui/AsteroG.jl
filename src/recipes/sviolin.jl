"""
    sviolin(groups, values; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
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
figure, axis, plot = sviolin(groups, values; marks=:cld, bandwidth=0.45, color=:coral)
```
"""
Makie.@recipe SViolin (groups, values) begin
    sample_body_attributes(Makie.Violin)...
    statistical_attributes()...
    color = :steelblue
    width = 0.6
    bandwidth = Makie.automatic
    npoints = 200
    show_median = true
    datalimits = extrema
end

Makie.convert_arguments(::Type{<:SViolin}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function Makie.plot!(plot::SViolin)
    prepare_statistics!(plot)
    body = Makie.violin!(plot, plot.sample_positions, plot.sample_values;
        sample_body_options(plot, Makie.Violin)..., width=plot.sample_width, gap=0, orientation=plot.orientation)
    Makie.map!(plot, [plot.stat_anchors, body.specs], :violin_anchors) do anchors, specs
        upper = copy(anchors.upper)
        lower = anchors.value_limits[1]
        for spec in specs
            isempty(spec.kde.x) && continue
            index = findfirst(center -> isapprox(center, spec.x), anchors.centers)
            isnothing(index) && throw(ArgumentError("Violin geometry no longer matches statistical group positions."))
            upper[index] = max(upper[index], maximum(spec.kde.x))
            lower = min(lower, minimum(spec.kde.x))
        end
        GroupAnchors(anchors.groups, anchors.centers, upper; value_limits=(lower, maximum(upper)))
    end
    draw_statmarks!(plot; anchors=:violin_anchors)
    return plot
end
