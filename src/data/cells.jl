"""
    CellTable(rows::CategoryDomain, columns::CategoryDomain, counts::AbstractMatrix)

Store raw integer counts with explicit category domains. Matrix dimensions must
match the domains, and counts must be finite nonnegative integers. Unlike inference
inputs, one-cell tables and empty margins are allowed. Usually construct this via
`cell_table(rows, columns, counts)` to aggregate records and preserve category order.
Use `cell_columns` for a complete long-form representation.
"""
struct CellTable
    rows::CategoryDomain
    columns::CategoryDomain
    counts::Matrix{Int}
    function CellTable(rows::CategoryDomain, columns::CategoryDomain, counts::AbstractMatrix)
        size(counts) == (length(rows.keys), length(columns.keys)) || throw(ArgumentError("Cell table shape does not match domains."))
        all(value -> value isa Real && isfinite(value) && value >= 0 && isinteger(value), counts) ||
            throw(ArgumentError("Counts must be finite nonnegative integers."))
        new(rows, columns, Matrix{Int}(counts))
    end
end

"""
    cell_table(rows, columns, counts; row_order=nothing, column_order=nothing)

Aggregate equally sized vectors of row keys, column keys, and raw nonnegative
integer counts into a `CellTable`. Duplicate pairs are summed with checked integer
addition; absent pairs become zero. Category order follows first appearance unless
explicit orders are supplied. Missing keys and invalid counts are rejected.

This is preparation, not inference: one-cell tables and empty margins are allowed
here, though statistical recipes impose stronger requirements. Use `cell_columns`
to recover a complete long-form table in column-major order.

# Example
```julia
table = cell_table([:A, :A, :B], [:x, :x, :y], [2, 3, 4])
table.counts == [5 0; 0 4]
```
"""
function cell_table(rows, columns, counts; row_order=nothing, column_order=nothing)
    length(rows) == length(columns) == length(counts) || throw(ArgumentError("Cell inputs have different lengths."))
    row_domain, column_domain = CategoryDomain(rows; order=row_order), CategoryDomain(columns; order=column_order)
    result = zeros(Int, length(row_domain.keys), length(column_domain.keys))
    for (row, column, value) in zip(rows, columns, counts)
        value isa Real && isfinite(value) && value >= 0 && isinteger(value) || throw(ArgumentError("Supply raw nonnegative integer counts."))
        row_index, column_index = row_domain.indices[row], column_domain.indices[column]
        result[row_index, column_index] = Base.Checked.checked_add(result[row_index, column_index], Int(value))
    end
    return CellTable(row_domain, column_domain, result)
end

"""
    cell_columns(table::CellTable)

Return a Tables.jl-compatible named tuple `(row, column, count)` containing one
entry for every cell, including zeros. Rows vary fastest (column-major matrix
order), and category keys retain their original types. The count vector is a copy;
changing it does not modify `table.counts`.

Use `DataFrame(cell_columns(table))` for a DataFrame or pass the named tuple directly
to AoG `data`. No statistical test or normalization is performed.

# Arguments
- `table::CellTable`: Aggregated raw counts with ordered row and column domains.

# Returns
A named tuple of vectors named `row`, `column`, and `count`. Every combination
of row and column keys is represented, even when its count is zero.

# Example
```julia
table = cell_table([:A, :B], [:x, :y], [3, 5])
columns = cell_columns(table)
length(columns.count) == 4
```
"""
function cell_columns(table::CellTable)
    return (; row=repeat(table.rows.keys; outer=length(table.columns.keys)),
        column=repeat(table.columns.keys; inner=length(table.rows.keys)), count=vec(copy(table.counts)))
end
