"""
    CellContext

Prepared cell inference and geometry input, returned by `cell_context`. Fields
are `stats`, `rows`, `columns`, `row_positions`, `column_positions`, and the
aggregated integer `counts` matrix. Consume this shared context downstream of
`prepare_cells!` rather than independently aggregating each visual channel.
Original keys remain available even when category positions are numerical.
"""
struct CellContext
    stats::Union{CellResult,CellCLDResult}
    rows::Vector
    columns::Vector
    row_positions::Vector{Float64}
    column_positions::Vector{Float64}
    counts::Matrix{Int}
end

"""
    cell_attributes()

Return Makie documented attributes for cell inference and annotations. Splat
`cell_attributes()...` inside `Makie.@recipe`, then call `prepare_cells!` before
`draw_cellmarks!`. Attributes include `test`, priority `result`, `show_ns`,
`label_format`, `mark_size`, `mark_color`, `mark_background`, and `visible`.

Automatic text color selects black/white using aligned `cell_fill_colors` and the
background; `:inverse` requests RGB inversion. The body is responsible for exposing
correctly keyed `CellAnchors` and optional fill colors. This function does not test data.
"""
function cell_attributes()
    return Makie.@DocumentedAttributes begin
        test = nothing
        "Significance threshold; nothing uses 0.05 or the supplied result."
        siglevel = nothing
        adjust = nothing
        "Use component-wise row-proportion comparisons and letters instead of cell-wise inference."
        cld = nothing
        result = nothing
        marks = Makie.automatic
        show_ns = false
        label_format = :stars
        "Automatic black/white contrast, :inverse, or an explicit color."
        mark_color = :auto
        "Backdrop used when resolving translucent fills; match the Axis background."
        mark_background = :white
        mark_size = 16
        "Count-table totals, not the number of rows in the long-form table."
        show_n = true
        n_position = (0.02, 0.98)
        n_size = 13
        visible = true
    end
end

"""
    cell_context(rows, columns, observations; test=nothing, result=nothing)

Aggregate long-form raw counts and return a `CellContext` with statistics, ordered
row/column keys, counts, and plotting positions. Select a Symbol `test`, `siglevel`
and `cld`, or supply a precomputed `CellResult`/`CellCLDResult`; inference options are then ignored with a warning.
Defaults are `:asr_bonferroni`, 0.05 and false; `cld=true` defaults to `:chisq_bonferroni`.
Repeated keys aggregate; absent combinations are zero-filled. Numeric keys become
coordinates; other keys use first-appearance positions.

Precomputed results must match keys and observed counts; they are aligned to the
current table rather than assumed to have the same order. Inference requires a
valid table with positive margins. Invalid inputs raise `ArgumentError`.
"""
function cell_context(rows, columns, observations; test=nothing, siglevel=nothing, cld=nothing, adjust=nothing, result=nothing)
    length(rows) == length(columns) == length(observations) || throw(ArgumentError("Cell coordinate/count lengths differ."))
    isempty(rows) && throw(ArgumentError("No cells supplied."))
    all(value -> value isa Real && isfinite(value) && value >= 0 && isinteger(value), observations) ||
        throw(ArgumentError("Cell tests require nonnegative integer counts."))
    table = cell_table(rows, columns, observations)
    row_keys, column_keys, counts = table.rows.keys, table.columns.keys, table.counts
    _count_table(counts, row_keys, column_keys)
    _result_options(test, siglevel, result; cld, adjust)
    stats = if result === nothing
        compute_stats(counts; test, siglevel, cld, adjust, rows=row_keys, columns=column_keys)
    else
        result isa Union{CellResult,CellCLDResult} || throw(ArgumentError("Expected a keyed cell result."))
        Set(result.rows) == Set(row_keys) && Set(result.columns) == Set(column_keys) || throw(ArgumentError("Cell result keys do not match plotted cells."))
        reordered = result.observed[[findfirst(isequal(key), result.rows) for key in row_keys], [findfirst(isequal(key), result.columns) for key in column_keys]]
        reordered == counts || throw(ArgumentError("Cell result counts differ from the plotted counts."))
        result
    end
    function positions(keys)
        all(key -> key isa Real, keys) || return Float64.(eachindex(keys))
        coordinates = Float64.(keys)
        all(isfinite, coordinates) && length(unique(coordinates)) == length(keys) || throw(ArgumentError("Numeric cell coordinates must remain finite and distinct after conversion."))
        return coordinates
    end
    return CellContext(stats, collect(row_keys), collect(column_keys), positions(row_keys), positions(column_keys), counts)
end

"""
    prepare_cells!(plot)

Register the reactive `cell_context` node from the plot's `rows`, `columns`,
`counts`, `test`, and `result` inputs; return the same plot. Call once inside a
cell recipe's `Makie.plot!` after inheriting `cell_attributes()`.

Downstream geometry should consume this context and expose `cell_anchors` and,
optionally, `cell_fill_colors` before calling `draw_cellmarks!`. Color and label
style changes must remain downstream so they do not rerun inference.
"""
function prepare_cells!(plot)
    Makie.map!(plot, [:rows, :columns, :counts, :test, :siglevel, :cld, :adjust, :result], :cell_context) do rows, columns, counts, test, siglevel, cld, adjust, result
        cell_context(rows, columns, counts; test, siglevel, cld, adjust, result)
    end
    return plot
end

"""
    draw_cellmarks!(plot; anchors=:cell_anchors, labels=nothing)

Draw keyed Cell labels after `prepare_cells!`. A body may supply aligned
`cell_fill_colors` for automatic contrast and a custom label node via `labels`.
Otherwise labels come from `cell_labels`; legacy bodies without fill colors use
black for automatic contrast. Explicit colors always take precedence.
"""
function draw_cellmarks!(plot; anchors=:cell_anchors, labels=nothing)
    Makie.map!(plot, [:cell_context, anchors, :show_ns, :label_format, :marks], [:cell_positions, :cell_labels]) do context, body_anchors, show_ns, label_format, marks
        _validate_statistical_recipe(plot, context.stats, marks)
        expected = context.stats isa CellCLDResult ? :cld : :cell
        marks === Makie.automatic || marks == expected || throw(ArgumentError("This result requires marks=:$expected; cell-wise rejection flags cannot generate CLD."))
        (body_anchors.positions, cell_labels(context.stats, body_anchors; show_ns, label_format))
    end
    if hasproperty(plot, :cell_fill_colors)
        Makie.map!(plot, [:cell_fill_colors, :mark_color, :mark_background, anchors], :cell_text_colors) do fills, mode, background, body_anchors
            _cell_text_colors(fills, mode, background, length(body_anchors.keys))
        end
    else
        Makie.map!(plot, [:mark_color], :cell_text_colors) do color
            color in (:auto, :inverse) ? :black : color
        end
    end
    Makie.text!(plot, plot.cell_positions; text=plot[isnothing(labels) ? :cell_labels : labels], color=plot.cell_text_colors,
        fontsize=plot.mark_size, align=(:center, :center), visible=plot.visible)
    if !(plot isa SProportion)
        Makie.map!((context, enabled) -> enabled ? "N = $(sum(context.counts)) counts" : "",
            plot, [:cell_context, :show_n], :count_label)
        _panel_text!(plot, plot.n_position; text=plot.count_label, space=:relative,
            align=(:left,:top), fontsize=plot.n_size, color=:black, visible=plot.visible)
    end
    return plot
end

function _matrix_cells(rows, columns, counts)
    size(counts) == (length(rows), length(columns)) || throw(ArgumentError("Matrix shape does not match cell keys."))
    return repeat(collect(rows); outer=length(columns)), repeat(collect(columns); inner=length(rows)), vec(counts)
end

"""
    sheatmap(counts; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `sheatmap!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sheatmap(counts; cld=true, test=:chisq_bonferroni, colormap=:viridis)
```
"""
Makie.@recipe SHeatmap (rows, columns, counts) begin
    sample_body_attributes(Makie.Heatmap)...
    cell_attributes()...
    colormap = :viridis
    colorrange = Makie.automatic
end

"""
    sproportion(counts; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `sproportion!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = sproportion(counts; cld=true, test=:chisq_bonferroni)
```
"""
Makie.@recipe SProportion (rows, columns, counts) begin
    cell_attributes()...
    width = 0.8
    orientation = :vertical
    colormap = :tab10
    colorrange = Makie.automatic
    alpha = 1.0
    color = Makie.automatic
    "Independent data labels: :proportion, :count, or :none; inference uses counts."
    text_by = :proportion
    text_digits = 1
    text_threshold = 0.04
end

"""
    ssankey(counts; kwargs...)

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
Returns a Makie figure/axis/plot object, destructurable as `(figure, axis, plot)`.
Use `ssankey!(axis, ...)` to add to an existing axis. `axis=(; ...)` and
`figure=(; ...)` configure new containers, not the statistical model.
`statistical_results(plot; format=:table)` exports the comparisons without rerunning inference.

# Example
```julia
using AsteroG, CairoMakie
counts = [42 18 10; 16 38 16; 10 20 40]
figure, axis, plot = ssankey(counts; cld=true, test=:chisq_bonferroni)
```
"""
Makie.@recipe SSankey (rows, columns, counts) begin
    cell_attributes()...
    node_gap = 0.03
    node_width = 0.04
    colormap = ["#4477AA", "#66CCEE", "#228833", "#CCBB44", "#EE6677", "#AA3377", "#BBBBBB"]
    colorrange = Makie.automatic
    alpha = 1.0
    node_labels = true
    node_label_size = 12
    "Fraction along each ribbon used for its statistical label; near-source avoids central crossings."
    mark_position = 0.15
end

const CellRecipes = Union{SHeatmap,SProportion,SSankey}
Makie.convert_arguments(::Type{<:CellRecipes}, rows::AbstractVector, columns::AbstractVector, counts::AbstractVector) = (rows, columns, counts)
Makie.convert_arguments(::Type{<:CellRecipes}, rows::AbstractVector, columns::AbstractVector, counts::AbstractMatrix) = _matrix_cells(rows, columns, counts)
Makie.convert_arguments(::Type{<:CellRecipes}, counts::AbstractMatrix) = _matrix_cells(axes(counts, 1), axes(counts, 2), counts)

function Makie.plot!(plot::SHeatmap)
    prepare_cells!(plot)
    Makie.map!(plot, [:cell_context], [:heat_x, :heat_y, :heat_values, :cell_anchors]) do context
        row_order, column_order = sortperm(context.row_positions), sortperm(context.column_positions)
        keys = [(row, column) for row in context.rows for column in context.columns]
        points = [Point2f(row, column) for row in context.row_positions for column in context.column_positions]
        (context.row_positions[row_order], context.column_positions[column_order], Float64.(context.counts[row_order, column_order]), CellAnchors(keys, points))
    end
    body = Makie.heatmap!(plot, plot.heat_x, plot.heat_y, plot.heat_values; sample_body_options(plot, Makie.Heatmap)...)
    Makie.add_computation!(body.attributes, Val(:computed_color))
    Makie.map!(plot, [body.computed_color, plot.cell_context], :cell_fill_colors) do colors, context
        row_indices = invperm(sortperm(context.row_positions))
        column_indices = invperm(sortperm(context.column_positions))
        [colors[row_indices[row], column_indices[column]] for row in eachindex(context.rows) for column in eachindex(context.columns)]
    end
    draw_cellmarks!(plot)
    return plot
end

function _proportion_geometry(context, width, orientation)
    width isa Real && isfinite(width) && width > 0 || throw(ArgumentError("width must be positive."))
    orientation in (:vertical, :horizontal) || throw(ArgumentError("Unsupported orientation."))
    polygons = Vector{Point2f}[]
    colors = Int[]
    keys = Tuple{Any,Any}[]
    points = Point2f[]
    totals = vec(sum(context.counts; dims=2))
    point(category, response) = orientation == :vertical ? Point2f(category, response) : Point2f(response, category)
    for row in eachindex(context.rows)
        lower = 0.0
        center = context.row_positions[row]
        for column in eachindex(context.columns)
            upper = lower + context.counts[row, column] / totals[row]
            if upper > lower
                push!(polygons, [point(center - width/2, lower), point(center + width/2, lower), point(center + width/2, upper), point(center - width/2, upper)])
                push!(colors, column)
                push!(keys, (context.rows[row], context.columns[column]))
                push!(points, point(center, (lower + upper)/2))
            end
            lower = upper
        end
    end
    return polygons, colors, CellAnchors(keys, points)
end

function Makie.plot!(plot::SProportion)
    prepare_cells!(plot)
    Makie.map!(_proportion_geometry, plot, [:cell_context, :width, :orientation], [:cell_polygons, :cell_colors, :cell_anchors])
    Makie.map!(plot, [:columns, :color, :cell_context, :cell_colors], :proportion_colors) do columns, color, context, indices
        color === Makie.automatic && return indices
        color isa AbstractVector || return color
        length(color) == length(columns) || throw(ArgumentError("Map one color per cell observation."))
        palette = map(context.columns) do key
            selected = findall(isequal(key), columns)
            first_color = color[first(selected)]
            all(isequal(first_color), color[selected]) || throw(ArgumentError("Each component must have a consistent color."))
            first_color
        end
        palette[indices]
    end
    _polygon_cellcolors!(plot, :proportion_colors)
    Makie.poly!(plot, plot.cell_polygons; color=plot.cell_fill_colors, visible=plot.visible)
    Makie.map!(plot, [:cell_context, :cell_anchors, :text_by, :text_digits, :text_threshold, :show_ns, :label_format], :proportion_labels) do context, anchors, by, digits, threshold, show_ns, format
        by in (:proportion, :count, :none) || throw(ArgumentError("text_by must be :proportion, :count, or :none."))
        digits isa Integer && 0 <= digits <= 8 || throw(ArgumentError("text_digits must be between 0 and 8."))
        threshold isa Real && isfinite(threshold) && 0 <= threshold <= 1 || throw(ArgumentError("text_threshold must be between 0 and 1."))
        marks = cell_labels(context.stats, anchors; show_ns, label_format=format)
        map(anchors.keys, marks) do key, mark
            row = findfirst(isequal(key[1]), context.rows)
            column = findfirst(isequal(key[2]), context.columns)
            count = context.counts[row, column]
            proportion = count / sum(context.counts[row, :])
            label = by == :none || proportion < threshold ? "" : by == :count ? string(count) : digits == 0 ? "$(round(Int,100proportion))%" : "$(round(100proportion; digits))%"
            join(filter(!isempty, [label, mark]), "\n")
        end
    end
    draw_cellmarks!(plot; labels=:proportion_labels)
    Makie.map!(plot, [:cell_context, :orientation, :show_n], [:count_positions, :count_labels]) do context, orientation, enabled
        enabled isa Bool || throw(ArgumentError("show_n must be Bool."))
        points = [orientation == :vertical ? Point2f(position, 1.04) : Point2f(1.04, position) for position in context.row_positions]
        points, enabled ? ["N = $(sum(context.counts[row, :]))" for row in eachindex(context.rows)] : fill("", length(points))
    end
    Makie.text!(plot, plot.count_positions; text=plot.count_labels, fontsize=plot.n_size,
        align=(:center, :center), color=:black, visible=plot.visible)
    return plot
end

function _sankey_geometry(context, gap, node_width, mark_position)
    row_count, column_count = size(context.counts)
    0 <= gap < 1 / max(row_count, column_count) || throw(ArgumentError("node_gap leaves no room for nodes."))
    0 < node_width < 0.5 || throw(ArgumentError("node_width must be between zero and 0.5."))
    mark_position isa Real && isfinite(mark_position) && 0 <= mark_position <= 1 || throw(ArgumentError("mark_position must be between zero and one."))
    total = sum(context.counts)
    scale = (1 - gap * (max(row_count, column_count) - 1)) / total
    row_sums, column_sums = vec(sum(context.counts; dims=2)), vec(sum(context.counts; dims=1))
    row_start = cumsum(vcat(0., row_sums[1:end-1] .* scale .+ gap))
    column_start = cumsum(vcat(0., column_sums[1:end-1] .* scale .+ gap))
    row_cursor, column_cursor = copy(row_start), copy(column_start)
    polygons = Vector{Point2f}[]
    colors = Int[]
    keys = Tuple{Any,Any}[]
    points = Point2f[]
    for row in 1:row_count, column in 1:column_count
        thickness = context.counts[row, column] * scale
        thickness == 0 && continue
        left, right = row_cursor[row], column_cursor[column]
        path = collect(range(0., 1.; length=32))
        low = [Point2f(node_width + fraction*(1 - 2node_width), left + (right - left)*(3fraction^2 - 2fraction^3)) for fraction in path]
        high = [point + Point2f(0, thickness) for point in reverse(low)]
        push!(polygons, vcat(low, high))
        push!(colors, row)
        push!(keys, (context.rows[row], context.columns[column]))
        interpolation = 3mark_position^2 - 2mark_position^3
        push!(points, Point2f(node_width + mark_position*(1 - 2node_width), left + (right - left)*interpolation + thickness/2))
        row_cursor[row] += thickness
        column_cursor[column] += thickness
    end
    nodes = Rect2f[]
    for row in 1:row_count
        push!(nodes, Rect2f(0, row_start[row], node_width, row_sums[row]*scale))
    end
    for column in 1:column_count
        push!(nodes, Rect2f(1-node_width, column_start[column], node_width, column_sums[column]*scale))
    end
    return polygons, colors, nodes, CellAnchors(keys, points)
end

function Makie.plot!(plot::SSankey)
    prepare_cells!(plot)
    Makie.map!(_sankey_geometry, plot, [:cell_context, :node_gap, :node_width, :mark_position], [:cell_polygons, :cell_colors, :sankey_nodes, :cell_anchors])
    _polygon_cellcolors!(plot, :cell_colors)
    Makie.poly!(plot, plot.cell_polygons; color=plot.cell_fill_colors, visible=plot.visible)
    Makie.poly!(plot, plot.sankey_nodes; color=:gray40, visible=plot.visible)
    Makie.map!(plot, [:cell_context, :sankey_nodes, :node_labels], [:node_text, :node_positions]) do context, nodes, enabled
        labels = enabled ? string.(vcat(context.rows, context.columns)) : fill("", length(nodes))
        points = [Point2f(origin(node)[1] + widths(node)[1]/2, origin(node)[2] + widths(node)[2]/2) for node in nodes]
        (labels, points)
    end
    Makie.text!(plot, plot.node_positions; text=plot.node_text, color=:white, fontsize=plot.node_label_size, align=(:center, :center), visible=plot.visible)
    draw_cellmarks!(plot)
    return plot
end
