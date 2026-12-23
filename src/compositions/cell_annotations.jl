"""
    cell_annotations(table::CellTable, result::Union{CellResult,CellCLDResult};
                     show_ns=false, label_format=:stars, kwargs...)

Return an AoG text layer named `:statistics`, aligned to a `contingency` composition
(columns on x, rows on y). Validate result keys and raw counts before mapping labels;
inference is not rerun. Cell tests support `:stars` or `:pvalue`, while CLD results
retain their letter strings. `show_ns` controls finite nonrejected cell labels.

Additional keywords style the native Makie Text visual; centered alignment is the
default. Add this layer to the count composition before `draw`. Unlike native cell
recipes, this standalone text layer does not infer contrast from another layer's fill.
"""
function cell_annotations(table::CellTable, result::Union{CellResult,CellCLDResult}; show_ns=false, label_format=:stars, kwargs...)
    columns = cell_columns(table)
    cell_context(columns.row, columns.column, columns.count; result)
    anchors = CellAnchors(collect(zip(columns.row, columns.column)), fill(Point2f(0), length(columns.count)))
    text = cell_labels(result, anchors; show_ns, label_format)
    return data(merge(columns, (; annotation=text))) *
        mapping(:column => AlgebraOfGraphics.sorter(table.columns.keys), :row => AlgebraOfGraphics.sorter(table.rows.keys), text=:annotation => AlgebraOfGraphics.verbatim) *
        named_layer(:statistics) * visual(Makie.Text; merge((; align=(:center, :center)), (; kwargs...))...)
end
