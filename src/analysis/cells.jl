"""
    CellResult(rows, columns, observed, backend)

Keyed cell-wise result returned by `compute_cell_stats` with `cld=false`.
`rows` and `columns` preserve original identities, `observed` stores integer counts,
and `backend` retains the HypothesisTestsExtra contingency result with raw/adjusted
p-values and rejection flags. Prefer the computation function over direct construction.
Recipes validate keys and counts before reusing this object.
"""
struct CellAnalysisPlan <: AbstractAnalysisPlan
    test::Symbol
    siglevel::Float64
    cld::Bool
end

struct PreparedCells
    counts::Matrix{Int}
    rows::Vector
    columns::Vector
end

struct CellResult <: AbstractStatResult
    rows::Vector
    columns::Vector
    observed::Matrix{Int}
    backend::HypothesisTestsExtra.ContingencyCellTestResult
    plan::CellAnalysisPlan
end

@doc """
    CellResult

Keyed cell-wise analysis returned by `compute_stats(counts)` or
`compute_cell_stats(counts)`. Fields `rows`, `columns`, and `observed` retain raw
cell identities and counts; `plan` records the method and significance level.
`backend` preserves raw and adjusted p-values from HypothesisTestsExtra.
Reuse this result with any compatible cell recipe without rerunning inference.
""" CellResult

"""
    CellCLDResult(rows, columns, observed, letters, backends)

Keyed component-wise row-proportion result returned for `cld=true`. `letters`
is a matrix aligned with `observed`; `backends` holds one pairwise result per column.
Preserve letter strings verbatim, including spaces. A shared letter means a
comparison was not rejected, not proven equivalence. There is no unique cell p-value;
requesting p-value color channels from this result is invalid.
"""
struct CellCLDResult <: AbstractStatResult
    rows::Vector
    columns::Vector
    observed::Matrix{Int}
    letters::Matrix{String}
    backends::Vector{HypothesisTestsExtra.PostHocTestResult}
    plan::CellAnalysisPlan
end

function _count_table(table, rows, columns)
    ndims(table) == 2 && all(>=(2), size(table)) || throw(ArgumentError("A contingency table needs at least two rows and columns."))
    all(value -> value isa Real && isfinite(value) && value >= 0 && isinteger(value), table) ||
        throw(ArgumentError("Supply nonnegative integer counts, not normalized proportions or measurements."))
    counts = Matrix{Int}(table)
    all(>(0), sum(counts; dims=1)) && all(>(0), sum(counts; dims=2)) ||
        throw(ArgumentError("Empty row/column margins are not testable."))
    length(rows) == size(counts, 1) && length(columns) == size(counts, 2) || throw(ArgumentError("Count table keys do not match its shape."))
    length(unique(rows)) == length(rows) && length(unique(columns)) == length(columns) || throw(ArgumentError("Row and column keys must be unique."))
    any(ismissing, rows) || any(ismissing, columns) ? throw(ArgumentError("Missing cell keys are not supported.")) : nothing
    return counts
end

function _cell_test(test=nothing, siglevel=nothing, cld=nothing; adjust=nothing)
    cld === nothing || cld isa Bool || throw(ArgumentError("cld must be Bool."))
    letters = cld === true
    method = test in (nothing, :auto) ? (letters ? :chisq_bonferroni : :asr_bonferroni) : test
    if adjust !== nothing
        adjust in (:none, :bonferroni, :bh) || throw(ArgumentError("Cell adjustment supports :none, :bonferroni, or :bh."))
        test in (nothing, :auto) && (method = letters ? :chisq : :asr)
        method in (:asr, :chisq, :fisher) || throw(ArgumentError("Specify either a compound cell method or adjust, not both."))
        adjust == :none || (method = Symbol(method, :_, adjust))
    end
    supported = letters ? (:chisq, :chisq_bonferroni, :chisq_bh, :chisq_fdr, :fisher, :fisher_bonferroni, :fisher_bh, :fisher_fdr) :
        (:asr, :asr_bonferroni, :asr_bh, :asr_fdr, :fisher, :fisher_bonferroni, :fisher_bh, :fisher_fdr)
    method isa Symbol && method in supported || throw(ArgumentError("Unsupported cell test: $method (cld=$letters)."))
    return (; test=method, siglevel=_stat_alpha(siglevel), cld=letters)
end

"""
    compute_cell_stats(counts; test=nothing, siglevel=0.05, cld=false,
                       adjust=nothing, rows=axes(counts, 1), columns=axes(counts, 2))

Compute keyed cell inference from raw counts without drawing.

# Arguments
- `counts::AbstractMatrix`: Raw nonnegative integer counts, with at least two rows and columns and positive margins. A matrix alone uses integer keys. For long-form records, aggregate with `cell_table` or use `cell_context` before plotting.

Missing counts are not zero. Count recipes do not automatically delete missing observations or normalize inference inputs. Supply counts, not proportions or percentages.

# Statistical Keywords
- `test::Symbol`: Defaults to `:asr_bonferroni` for cell tests or `:chisq_bonferroni` when `cld=true`. Supported choices are listed below.
- `siglevel=0.05`: Significance threshold in `(0, 1)`. This computation function has no graphical transparency parameter.
- `cld=false`: `false` tests individual cells; `true` compares row proportions separately within each column/component and produces compact letters. These are different inferential questions, not interchangeable label formats.
- `adjust=nothing`: Use the selected method's correction. Alternatively choose `:none`, `:bonferroni`, or `:bh` with a bare method name. Do not combine an explicit adjustment with a compound method suffix.
- `rows`, `columns`: Unique nonmissing keys matching the matrix dimensions. Defaults to integer axis keys. Keys are retained in the result; rows map to x and columns to y in heatmaps/bubbles.

# Supported Methods
For `cld=false`, use `:asr` (adjusted standardized residuals) or `:fisher` (cell-versus-rest Fisher comparisons), optionally with `_bonferroni`, `_bh`, or `_fdr` suffixes. Bare names are unadjusted; `_bh` and `_fdr` denote Benjamini-Hochberg adjustment across cells.

For `cld=true`, use `:chisq` or `:fisher`, optionally with `_bonferroni`, `_bh`, or `_fdr`. Row proportions are compared separately for each column; correction is within each component's pairwise family, not across the figure. Shared letters mean nonrejection, not equivalence. Such results do not provide one unique p-value per cell.

This function computes a new result without drawing. Pass it as `result` to a
compatible cell recipe for reuse. Annotation controls such as `marks`, `show_ns`,
`label_format`, and `mark_color` belong to that recipe, not this computation.

# Returns
`CellResult` for cell tests or `CellCLDResult` for component-wise row comparisons.
Both retain original keys and observed counts for later validation and alignment.

# Example
```julia
compute_cell_stats([42 18; 16 38]; test=:chisq_bonferroni, cld=true)
```
"""
function compute_cell_stats(table::AbstractMatrix; kwargs...)
    return compute_stats(table; kwargs...)
end

function compute_stats(table::AbstractMatrix; rows=collect(axes(table, 1)), columns=collect(axes(table, 2)), kwargs...)
    input = PreparedCells(_count_table(table, rows, columns), collect(rows), collect(columns))
    plan = _analysis_plan(input; kwargs...)
    return _execute_analysis(input, plan)
end

function _analysis_plan(input::PreparedCells; test=nothing, siglevel=nothing, cld=nothing, adjust=nothing)
    options = _cell_test(test, siglevel, cld; adjust)
    return CellAnalysisPlan(options.test, options.siglevel, options.cld)
end

function _execute_analysis(input::PreparedCells, options::CellAnalysisPlan)
    counts, rows, columns = input.counts, input.rows, input.columns
    if !options.cld
        backend = HypothesisTestsExtra.PostHocContingencyCell(counts; method=options.test, alpha=options.siglevel,
            row_labels=string.(eachindex(rows)), col_labels=string.(eachindex(columns)))
        return CellResult(collect(rows), collect(columns), counts, backend, options)
    else
        totals = vec(sum(counts; dims=2))
        backends = HypothesisTestsExtra.PostHocTestResult[]
        letters = Matrix{String}(undef, size(counts))
        for column in axes(counts, 2)
            backend = HypothesisTestsExtra.PostHocContingencyRow(hcat(counts[:, column], totals .- counts[:, column]);
                method=options.test, alpha=options.siglevel, cld=true, row_labels=string.(eachindex(rows)))
            push!(backends, backend)
            for row in axes(counts, 1)
                letters[row, column] = backend.cld_letters[row]
            end
        end
        return CellCLDResult(collect(rows), collect(columns), counts, letters, backends, options)
    end
end

"""
    CellAnchors(keys, positions)

Describe only the cells drawn by a body. `keys` contains unique `(row, column)`
pairs; `positions` contains equally many finite points convertible to `Point2f`.
Zero-width cells may be omitted. Annotation lookup follows identity rather than
assuming matrix order. Align optional `cell_fill_colors` with these anchors for
automatic contrast; invalid lengths, duplicate keys, or nonfinite points fail.
"""
struct CellAnchors
    keys::Vector
    positions::Vector{Point2f}
    function CellAnchors(keys, positions)
        length(keys) == length(positions) || throw(ArgumentError("Cell keys and positions must have equal lengths."))
        length(unique(keys)) == length(keys) || throw(ArgumentError("Cell anchor keys must be unique."))
        points = Point2f.(positions)
        all(point -> all(isfinite, point), points) || throw(ArgumentError("Cell positions must be finite."))
        new(collect(keys), points)
    end
end

"""
    cell_labels(result::Union{CellResult,CellCLDResult}, anchors::CellAnchors;
                show_ns=false, label_format=:stars)

Return one label per anchor, aligned by `(row, column)` keys rather than matrix
position. For cell tests, `label_format` is `:stars` or `:pvalue`; `show_ns=false`
hides finite nonrejected comparisons. Undefined p-values remain `"NA"`.
For component-wise CLDs, return the backend letter strings verbatim, including spaces.

All anchor keys must occur in the result. This function neither draws nor reruns
inference. Use it when a custom geometry omits zero-width cells or reorders cells.
"""
function cell_labels(result::Union{CellResult,CellCLDResult}, anchors::CellAnchors; show_ns=false, label_format=:stars)
    label_format in (:stars, :pvalue) || throw(ArgumentError("label_format must be :stars or :pvalue."))
    row_indices = Dict(key => index for (index, key) in enumerate(result.rows))
    column_indices = Dict(key => index for (index, key) in enumerate(result.columns))
    return map(anchors.keys) do key
        length(key) == 2 && haskey(row_indices, key[1]) && haskey(column_indices, key[2]) || throw(ArgumentError("Unknown cell key: $key."))
        row, column = row_indices[key[1]], column_indices[key[2]]
        if result isa CellCLDResult
            result.letters[row, column]
        else
            probability = result.backend.adj_pvals_matrix[row, column]
            rejected = result.backend.sig_matrix[row, column]
            !isfinite(probability) ? "NA" : !show_ns && !rejected ? "" : _stat_label(probability, rejected, label_format)
        end
    end
end
