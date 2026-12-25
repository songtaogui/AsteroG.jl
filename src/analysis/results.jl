"""
    StatisticalResults(raw::AbstractStatResult; metadata=(;))

Normalized user-facing view returned by `statistical_results`. `raw` is the keyed
wrapper, `families` is either its conditional families or a one-element vector, and
`metadata` describes recipe-specific keys and positions. The constructor wraps an
existing result without recomputation. Use `statistical_results(plot; format=:table)`
for a DataFrame with method, p-value, and comparison identity fields.

# Arguments
- `raw::AbstractStatResult`: Existing sample, conditional, or cell result.

# Keyword Arguments
- `metadata::NamedTuple=(;)`: Additional layout or provenance information.

# Returns
A structured view containing `raw`, `families`, and `metadata`; no test is run.

# Example
```julia
view = StatisticalResults(compute_stats([1., 2, 4, 6]; null=0))
length(view.families) == 1
```
"""
struct StatisticalResults
    raw::AbstractStatResult
    families::Vector
    metadata::NamedTuple
end

_result_metadata(raw::AbstractStatResult) = hasproperty(raw, :metadata) ? raw.metadata : (;)

StatisticalResults(raw::AbstractStatResult; metadata=(;)) =
    StatisticalResults(raw, raw isa ConditionalResult ? raw.families : raw isa AnalysisCollection ? raw.results : [raw], merge(_result_metadata(raw), metadata))

"""
    statistical_results(plot_or_result; format=:structured, component=:all)

Read sample, cell, or regression results without recomputing inference. `:structured`
returns `StatisticalResults`, `:raw` the backend wrapper, and `:table` a DataFrame.
Cell CLD tables contain pairwise comparisons per component, not fictional per-cell
p-values. Rank-shift panels return named left/right results (or a combined table).
For table export, `component=:overall` or `:comparisons` selects sample hypotheses;
cell-wise results support `:cells`. `:all` includes every hypothesis, including
both the omnibus test and its post-hoc comparisons. Sample tables distinguish
raw and adjusted p-values, effect estimates, intervals and interval scope.
Sample tables also expose `conflevel`, family-level retained `n_obs`, tested
`n1`/`n2` for each comparison, and `n_pairs` for paired comparisons. The latter
counts complete pairs for that comparison, not all observations displayed.
Regression tables support `component=:coefficients` and retain unadjusted
coefficient inference on the model scale. Faceted AnalysisCollection tables add
partition identities and panel-role columns; no cross-panel correction is implied.

# Arguments
- `plot_or_result`: A statistical plot, an analysis result, a structured view,
  or a supported composite template result.

# Keyword Arguments
- `format`: `:structured`, `:raw`, or `:table`. The default returns a structured
  view for an individual plot/result and preserves composite panel structure.
- `component=:all`: Select the complete hypothesis set, `:overall`,
  `:comparisons`, or `:cells` where the result type supports that component.

# Returns
A `StatisticalResults`, raw result object, `DataFrame`, or named collection of
panel results according to the input and selected format. Presentation filters
such as `show_ns=false` never remove hypotheses from this export.

# Example
```julia
result = compute_stats([:A, :A, :A, :B, :B, :B], [1., 2, 4, 3, 5, 7])
table = statistical_results(result; format=:table, component=:comparisons)
```
"""
function statistical_results(plot; format=nothing, component=:all)
    result = if hasproperty(plot, :stat_context)
        context = Makie.to_value(plot.stat_context)
        missing_report = hasproperty(plot, :sample_keep) ? (;
            original_count=length(plot.sample_keep[]), retained_rows=findall(plot.sample_keep[]),
            dropped_rows=findall(!, plot.sample_keep[])) : (;)
        layout = hasproperty(context, :labels) ? (; groups=context.labels, positions=context.positions, dodge=context.dodge) : (;)
        provenance = _result_metadata(context.stats)
        StatisticalResults(context.stats; metadata=merge(provenance, layout, missing_report))
    elseif hasproperty(plot, :cell_context)
        context = Makie.to_value(plot.cell_context)
        StatisticalResults(context.stats; metadata=(; rows=context.rows, columns=context.columns))
    else
        throw(ArgumentError("The plot does not implement AsteroG's statistical recipe protocol."))
    end
    return _format_statistical_results(result, format; component)
end

function _format_statistical_results(result, format; component=:all)
    format === nothing && return result
    format == :structured && return result
    format == :raw && return result.raw
    format == :table && return _statistical_table(result; component)
    throw(ArgumentError("format must be :structured, :raw, or :table."))
end

_statistical_table(result::StatisticalResults; component=:all) = statistical_table(result.raw; component)

"""
    statistical_table(result::AbstractStatResult; component=:all)

Export an analysis result as a DataFrame without recomputing it. This is the
table-export extension hook used by `statistical_results(plot; format=:table)`.
Define a method for a new `AbstractStatResult` subtype to support both direct
queries and custom recipes without editing AsteroG's result dispatcher. Preserve
stable statistical keys, distinguish unavailable values with `missing`, and
reject unsupported component selections instead of silently discarding results.
Built-in sample components are `:overall`, `:comparisons` and `:all`.

# Example
```julia
result = compute_stats([1., 2, 4, 5]; null=0)
table = statistical_table(result; component=:overall)
```
"""
function statistical_table(raw::AbstractStatResult; component=:all)
    if raw isa ConditionalResult
        tables = map(raw.family_keys, raw.families) do key, family
            table = _statistical_table(StatisticalResults(family); component)
            table.family = fill(key, nrow(table))
            table
        end
        return vcat(tables...)
    elseif raw isa CellResult
        component in (:all, :cells) || throw(ArgumentError("Cell results support component=:cells or :all."))
        backend = raw.backend
        return DataFrame(row=repeat(raw.rows; outer=length(raw.columns)),
            column=repeat(raw.columns; inner=length(raw.rows)), count=vec(raw.observed),
            raw_pvalue=vec(backend.pvals_matrix), pvalue=vec(backend.adj_pvals_matrix),
            rejected=vec(backend.sig_matrix), method=fill(backend.method, length(raw.observed)),
            adjustment=fill(backend.adjust_method, length(raw.observed)),
            siglevel=fill(backend.alpha, length(raw.observed)),
            label=vec([_stat_label(probability, rejected, :stars) for (probability, rejected) in zip(backend.adj_pvals_matrix, backend.sig_matrix)]))
    elseif raw isa CellCLDResult
        component in (:all, :comparisons) || throw(ArgumentError("Cell CLD results support component=:comparisons or :all."))
        tables = map(eachindex(raw.columns)) do column
            backend = raw.backends[column]
            DataFrame(component=fill(raw.columns[column], length(backend.comparisons)),
                group1=[raw.rows[entry.group1] for entry in backend.comparisons],
                group2=[raw.rows[entry.group2] for entry in backend.comparisons],
                pvalue=[entry.p_value for entry in backend.comparisons],
                rejected=[entry.rejected for entry in backend.comparisons],
                method=fill(backend.method, length(backend.comparisons)),
                siglevel=fill(backend.alpha, length(backend.comparisons)))
        end
        return vcat(tables...)
    end
    raw isa AnalysisResult || throw(ArgumentError("Unsupported result type."))
    component in (:all, :overall, :comparisons) || throw(ArgumentError("component must be :all, :overall, or :comparisons."))
    table = DataFrame(component=Symbol[], group1=Any[], group2=Any[], method=Symbol[],
        raw_pvalue=Union{Missing,Float64}[], pvalue=Float64[], rejected=Bool[],
        adjustment=Symbol[], siglevel=Float64[], statistic=Any[], statistic_name=Any[],
        estimate=Any[], estimate_name=Any[], confint=Any[], dof=Any[], interval_scope=Symbol[],
        conflevel=Float64[], n_obs=Int[], n1=Union{Missing,Int}[], n2=Union{Missing,Int}[], n_pairs=Union{Missing,Int}[])
    for (kind, records) in ((:overall, raw.overall), (:comparisons, raw.comparisons))
        component in (:all, kind) || continue
        for record in records
            samples = record.group1 == 0 ? nothing : findfirst(entry -> entry.group1 == record.group1 && entry.group2 == record.group2, raw.metadata.pair_samples)
            counts = samples === nothing ? nothing : raw.metadata.pair_samples[samples].counts
            push!(table, (kind, record.group1 == 0 ? missing : raw.groups[record.group1],
                record.group2 == 0 ? missing : raw.groups[record.group2], record.method,
                record.raw_pvalue, record.p_value, record.rejected, record.adjustment, raw.plan.siglevel,
                record.statistic, record.statistic_name, record.estimate, record.estimate_name,
                record.confint, record.dof, record.interval_scope,
                record.interval_scope == :backend ? 1-raw.plan.siglevel : raw.plan.conflevel, sum(raw.counts),
                counts === nothing ? missing : counts[1], counts === nothing ? missing : counts[2],
                raw.plan.paired && counts !== nothing ? counts[1] : missing))
        end
    end
    return table
end

function statistical_results(result::AbstractStatResult; format=nothing, component=:all)
    metadata = hasproperty(result, :metadata) ? result.metadata : (;)
    return _format_statistical_results(StatisticalResults(result; metadata), format; component)
end

"""
    StatisticalRecipeSpec(; result_type=AbstractStatResult, supports=(:bracket, :cld, :overall))

Declare an extension recipe's result type and supported statistical presentations.
`result_type` must subtype `AbstractStatResult`; `supports` is stored as a tuple.
This is metadata, not a test runner or an automatic registration mechanism.
Custom methods of `statistical_spec` may return it. Built-in recipes declare their
capabilities through this hook; shared annotation preparation checks declarations.
"""
struct StatisticalRecipeSpec
    result_type::Type
    supports::Tuple
    function StatisticalRecipeSpec(; result_type=AbstractStatResult, supports=(:bracket, :cld, :overall))
        result_type <: AbstractStatResult || throw(ArgumentError("result_type must subtype AbstractStatResult."))
        new(result_type, Tuple(supports))
    end
end

"""
    statistical_spec(recipe_type)

Extension hook for declaring a custom recipe's statistical capabilities. Define a
method returning `StatisticalRecipeSpec`, for example with
`result_type=AnalysisResult, supports=(:bracket, :cld)`.

Built-in sample, single-sample and cell recipes implement this hook. Optional
custom declarations are checked by the shared annotation preparation protocol.
It does not compute tests or register AoG adapters. Use `statistical_results(plot)`
to retrieve results and the preparation/drawing protocols to implement a recipe.
"""
function statistical_spec end

function _validate_statistical_recipe(plot, result, marks)
    applicable(statistical_spec, typeof(plot)) || return
    spec = statistical_spec(typeof(plot))
    result isa spec.result_type || throw(ArgumentError("The recipe does not support this statistical result type."))
    marks in (:auto, :none, Makie.automatic) || marks in spec.supports ||
        throw(ArgumentError("The recipe does not support marks=$marks."))
end
