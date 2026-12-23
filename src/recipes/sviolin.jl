"""
    sviolin(groups, values; kwargs...)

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
    width = 0.8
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
