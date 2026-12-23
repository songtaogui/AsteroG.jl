
"""
    contingency_layers(table::CellTable; points=(;), labels=(;))

Return independently composable native AoG layers, with subvisual names
`:points` and `:labels`. Counts are already aggregated; no test is implicit.
Marker size maps raw counts into AoG's area-interpolated size scale. Configure that scale explicitly
when a particular area normalization is required.
"""
function contingency_layers(table::CellTable; points=(;), labels=(;))
    columns = cell_columns(table)
    isempty(columns.count) && throw(ArgumentError("A contingency plot needs at least one cell."))
    source = data(columns)
    positions = mapping(:column => AlgebraOfGraphics.sorter(table.columns.keys), :row => AlgebraOfGraphics.sorter(table.rows.keys))
    dots = source * positions * mapping(markersize=:count) * named_layer(:points) * visual(Makie.Scatter; points...)
    text = source * positions * mapping(text=:count => (value -> AlgebraOfGraphics.verbatim(string(value)))) * named_layer(:labels) *
        visual(Makie.Text; merge((; align=(:center, :center)), labels)...)
    return (; points=dots, labels=text)
end

"""
    contingency(table::CellTable; text=true, points=(;), labels=(;))
    contingency(rows, columns, counts; row_order=nothing, column_order=nothing, kwargs...)

Return an AoG composition of count-sized points and optional count labels. The
vector overload first aggregates through `cell_table`. Columns appear on x and
rows on y. No inference is implicit; use `cell_annotations` for keyed statistical
labels or `statbubble` for statistically derived visual channels.

`points` and `labels` are named tuples of native Scatter/Text styling. Set
`text=false` to omit labels. Named subvisuals are `:points` and `:labels`. Call
AoG `draw` to render and configure its MarkerSize scale for the intended area range.
"""
function contingency(table::CellTable; text=true, kwargs...)
    return _contingency(table; text, kwargs...)
end

function _remap_entries(entries, source, target, excluded)
    pairs = [(key == source ? target : key) => value for (key, value) in Base.pairs(entries)
        if key == source || !(key in excluded)]
    return typeof(entries)(AlgebraOfGraphics.dictionary(pairs))
end

function _contingency(table; text=true, points=(;), labels=(;))
    columns = cell_columns(table)
    isempty(columns.count) && throw(ArgumentError("A contingency plot needs at least one cell."))
    operation = AlgebraOfGraphics.transformation() do input
        outputs = AlgebraOfGraphics.ProcessedLayer[]
        for (name, native, attributes, target) in ((:points, Makie.Scatter, points, :markersize),
                (:labels, Makie.Text, merge((; align=(:center, :center)), labels), :text))
            name == :labels && !text && continue
            output = map(input) do positional, named
                counts = named[:cell_count]
                other = (; (key => value for (key, value) in pairs(named) if key != :cell_count)...)
                derived = name == :points ? counts : AlgebraOfGraphics.verbatim.(string.(counts))
                (Tuple(positional), merge(other, (; target => derived)))
            end
            output = AlgebraOfGraphics.ProcessedLayer(output; plottype=native, label=name,
                labels=_remap_entries(input.labels, :cell_count, target, (:cell_count,)),
                scale_mapping=_remap_entries(input.scale_mapping, :cell_count, target, (:cell_count,)),
                attributes=merge(input.attributes, AlgebraOfGraphics.dictionary(pairs(attributes))))
            push!(outputs, output)
        end
        AlgebraOfGraphics.ProcessedLayers(outputs)
    end
    return data(columns) * mapping(:column => AlgebraOfGraphics.sorter(table.columns.keys),
        :row => AlgebraOfGraphics.sorter(table.rows.keys), cell_count=:count) * operation
end

function contingency(rows, columns, counts; row_order=nothing, column_order=nothing, kwargs...)
    return contingency(cell_table(rows, columns, counts; row_order, column_order); kwargs...)
end

"""
    splitcells(; horizontal=:column, vertical=:row, upper=:upper, lower=:lower,
               upper_style=(;), lower_style=(;))

Mapping/visual composition without embedded data. Multiply by `data(table)` and
optional facet mappings. Both halves share AoG's color scale unless mapped to
distinct named scales. Use `subvisual(:upper, ...)` or `subvisual(:lower, ...)`.
"""
function splitcells(; horizontal=:column, vertical=:row, upper=:upper, lower=:lower,
        upper_style=(;), lower_style=(;))
    operation = AlgebraOfGraphics.transformation() do input
        haskey(input.primary, :color) || haskey(input.named, :color) ?
            throw(ArgumentError("splitcells owns its two color mappings; use upper and lower selectors.")) : nothing
        outputs = map(((:upper, :upper_color, upper_style), (:lower, :lower_color, lower_style))) do (name, source, style)
            excluded = (:upper_color, :lower_color)
            AlgebraOfGraphics.ProcessedLayer(input; plottype=SplitTile, label=name,
                primary=_remap_entries(input.primary, source, :color, excluded),
                named=_remap_entries(input.named, source, :color, excluded),
                labels=_remap_entries(input.labels, source, :color, excluded),
                scale_mapping=_remap_entries(input.scale_mapping, source, :color, excluded),
                attributes=merge(input.attributes, AlgebraOfGraphics.dictionary(pairs(merge(style, (; half=name))))))
        end
        AlgebraOfGraphics.ProcessedLayers(collect(outputs))
    end
    return mapping(horizontal, vertical, upper_color=upper, lower_color=lower) * operation
end
