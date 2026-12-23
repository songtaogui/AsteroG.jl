# src/inference/tests/contingency.jl

# using DataFrames
# using Statistics
# using HypothesisTests
# using HypothesisTestsExtra

# export test_contingency_overall, test_contingency_row, test_contingency_cell

"""
    test_contingency_overall(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)

Build a contingency table from categorical record columns and run a legacy overall
test. Each valid record contributes one count; the current adapter does not
forward `spec.freq_col` to the backend. Return a `StatResult` describing the table-wide
hypothesis, not a p-value for each cell.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_contingency_overall(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)
    table = _build_contingency_table(data, row_col, col_col)
    n_rows, n_cols = size(table)

    # Validate degenerate tables early for clearer package-level errors.
    (n_rows == 0 || n_cols == 0) && error("AsteroG: Contingency table is empty after filtering invalid values.")
    sum(table) == 0 && error("AsteroG: Contingency table has zero total count.")
    (n_rows < 2 || n_cols < 2) && error("AsteroG: Contingency analysis requires at least a 2x2 table.")

    haskey(TESTS, spec.method) || error("AsteroG: Method :$(spec.method) not found for contingency.")
    info = TESTS[spec.method]

    validate_test_interface(info; method=spec.method)

    if spec.method == :fisher && (n_rows > 2 || n_cols > 2)
        error("AsteroG: :fisher only supports 2x2 tables. Use :chisq or :fisherrxc.")
    end

    obj = info.func(data, row_col, col_col)
    p = pvalue(obj)
    stat_val = extract_stat(obj, info)

    return StatResult(
        info.name,
        p,
        Dict(:stars => String[p_to_stars(p, spec.show_ns)]),
        nothing,
        Dict(:statistic => stat_val, :method => spec.method, :n_rows => n_rows, :n_cols => n_cols, :sample_size => sum(table)),
        nothing
    )
end



"""
    test_contingency_row(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)

Run legacy row-wise contingency post-hoc comparisons from categorical record
columns. Each record contributes one count; `spec.freq_col` is not forwarded. Return a
`StatResult` with row-pair comparisons and associated backend metadata. The input
columns describe categories, not a pre-normalized matrix of proportions.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_contingency_row(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)
    haskey(TESTS, spec.method) || error("AsteroG: Method :$(spec.method) not found for contingency.")
    info = TESTS[spec.method]
    ph = isnothing(info.posthoc) ? :chisq : info.posthoc
    return run_contingency_row_posthoc(data, row_col, col_col, spec, ph)
end

"""
    test_contingency_cell(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)

Run legacy cell-wise contingency post-hoc inference from categorical record
columns, counting records rather than forwarding `spec.freq_col`. Return a `StatResult` carrying
cell p-values and backend metadata for cell annotations. Cell rejection flags
must not be converted into a row-wise compact letter display.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_contingency_cell(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec)
    return run_contingency_cell_posthoc(data, row_col, col_col, spec, :asr)
end
