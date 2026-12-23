"""
    StatisticalResults(raw::AbstractStatResult; metadata=(;))

Normalized user-facing view returned by `statistical_results`. `raw` is the keyed
wrapper, `families` is either its conditional families or a one-element vector, and
`metadata` describes recipe-specific keys and positions. The constructor wraps an
existing result without recomputation. Use `statistical_results(plot; format=:table)`
for a DataFrame with method, p-value, and comparison identity fields.
"""
struct StatisticalResults
    raw::AbstractStatResult
    families::Vector
    metadata::NamedTuple
end

StatisticalResults(raw::AbstractStatResult; metadata=(;)) =
    StatisticalResults(raw, raw isa ConditionalResult ? raw.families : [raw], metadata)

"""
    statistical_results(plot; format=:structured)

Read a sample or cell recipe's results without recomputing tests. `:structured`
returns `StatisticalResults`, `:raw` the backend wrapper, and `:table` a DataFrame.
Cell CLD tables contain pairwise comparisons per component, not fictional per-cell
p-values. Rank-shift panels return named left/right results (or a combined table).
"""
function statistical_results(plot; format=nothing)
    result = if hasproperty(plot, :stat_context)
        context = Makie.to_value(plot.stat_context)
        missing_report = hasproperty(plot, :sample_keep) ? (;
            original_count=length(plot.sample_keep[]), retained_rows=findall(plot.sample_keep[]),
            dropped_rows=findall(!, plot.sample_keep[])) : (;)
        StatisticalResults(context.stats; metadata=merge((; groups=context.labels, positions=context.positions, dodge=context.dodge), missing_report))
    elseif hasproperty(plot, :cell_context)
        context = Makie.to_value(plot.cell_context)
        StatisticalResults(context.stats; metadata=(; rows=context.rows, columns=context.columns))
    else
        throw(ArgumentError("The plot does not implement AsteroG's statistical recipe protocol."))
    end
    return _format_statistical_results(result, format)
end

function _format_statistical_results(result, format)
    format === nothing && return result
    format == :structured && return result
    format == :raw && return result.raw
    format == :table && return _statistical_table(result)
    throw(ArgumentError("format must be :structured, :raw, or :table."))
end

function _statistical_table(result::StatisticalResults)
    raw = result.raw
    if raw isa ConditionalResult
        tables = map(raw.family_keys, raw.families) do key, family
            table = _statistical_table(StatisticalResults(family))
            table.family = fill(key, nrow(table))
            table
        end
        return vcat(tables...)
    elseif raw isa CellResult
        backend = raw.backend
        return DataFrame(row=repeat(raw.rows; outer=length(raw.columns)),
            column=repeat(raw.columns; inner=length(raw.rows)), count=vec(raw.observed),
            raw_pvalue=vec(backend.pvals_matrix), pvalue=vec(backend.adj_pvals_matrix),
            rejected=vec(backend.sig_matrix), method=fill(backend.method, length(raw.observed)),
            adjustment=fill(backend.adjust_method, length(raw.observed)),
            alpha=fill(backend.alpha, length(raw.observed)),
            label=vec([_stat_label(probability, rejected, :stars) for (probability, rejected) in zip(backend.adj_pvals_matrix, backend.sig_matrix)]))
    elseif raw isa CellCLDResult
        tables = map(eachindex(raw.columns)) do column
            backend = raw.backends[column]
            DataFrame(component=fill(raw.columns[column], length(backend.comparisons)),
                group1=[raw.rows[entry.group1] for entry in backend.comparisons],
                group2=[raw.rows[entry.group2] for entry in backend.comparisons],
                pvalue=[entry.p_value for entry in backend.comparisons],
                rejected=[entry.rejected for entry in backend.comparisons],
                method=fill(backend.method, length(backend.comparisons)),
                alpha=fill(backend.alpha, length(backend.comparisons)))
        end
        return vcat(tables...)
    end
    raw isa PairwiseResult || throw(ArgumentError("Table export currently supports PairwiseResult."))
    DataFrame(group1=[raw.groups[c.group1] for c in raw.backend.comparisons],
        group2=[raw.groups[c.group2] for c in raw.backend.comparisons],
        pvalue=[c.p_value for c in raw.backend.comparisons],
        rejected=[c.rejected for c in raw.backend.comparisons],
        method=fill(raw.method, length(raw.backend.comparisons)),
        alpha=fill(raw.alpha, length(raw.backend.comparisons)),
        label=[_stat_label(c.p_value, c.rejected, :stars) for c in raw.backend.comparisons])
end

"""
    StatisticalRecipeSpec(; result_type=AbstractStatResult, supports=(:pairwise, :cld))

Declare an extension recipe's result type and supported statistical presentations.
`result_type` must subtype `AbstractStatResult`; `supports` is stored as a tuple.
This is metadata, not a test runner or an automatic registration mechanism.
Custom methods of `statistical_spec` may return it; built-in recipes currently
do not implement that declaration hook.
"""
struct StatisticalRecipeSpec
    result_type::Type
    supports::Tuple
    function StatisticalRecipeSpec(; result_type=AbstractStatResult, supports=(:pairwise, :cld))
        result_type <: AbstractStatResult || throw(ArgumentError("result_type must subtype AbstractStatResult."))
        new(result_type, Tuple(supports))
    end
end

"""
    statistical_spec(recipe_type)

Extension hook for declaring a custom recipe's statistical capabilities. Define a
method returning `StatisticalRecipeSpec`, for example with
`result_type=PairwiseResult, supports=(:pairwise, :cld)`.

The generic function intentionally has no built-in methods: calling it for an
unregistered type raises `MethodError`. It does not inspect plots, compute tests,
or automatically register AoG adapters. Use `statistical_results(plot)` to retrieve
computed results and the preparation/drawing protocols to implement a recipe.
"""
function statistical_spec end
