"""
    AnalysisResult

Keyed output of the unified sample pipeline. `groups` and `counts` describe
prepared observations; `plan` records resolved options. `overall` and
`comparisons` contain normalized hypotheses; `backends` retains original test
objects. `metadata` records retained rows and per-comparison samples.
`cld_letters` is populated only for a complete supported post-hoc family.
An unadjusted confidence interval is not a simultaneous interval merely because
its associated p-value was adjusted. Inspect each record's `interval_scope`.

# Fields
- `groups`, `counts`: Ordered statistical keys and retained sample sizes.
- `plan::AnalysisPlan`: Resolved method, alternatives, correction, and thresholds.
- `overall`, `comparisons`: Normalized hypothesis records, including raw and
  adjusted p-values, estimates, statistics, and confidence intervals if available.
- `cld_letters`: Letters for a supported complete post-hoc family, otherwise empty.
- `backends`: Original backend result objects, retained for further inspection.
- `metadata`: Retained/dropped row indices and per-comparison pairing provenance.

# Display
REPL display separates overall hypotheses from comparisons and labels adjusted
p-values. An asterisk denotes rejection at `plan.siglevel`; it is not a measure
of effect size. Programmatic table export uses `statistical_results`.

# Example
```julia
result = compute_stats([:A, :A, :A, :B, :B, :B], [1., 2, 4, 3, 5, 7])
result.plan.test
statistical_results(result; format=:table)
```
"""
struct AnalysisResult <: AbstractStatResult
    groups::Vector
    counts::Vector{Int}
    plan::AnalysisPlan
    overall::Vector{NamedTuple}
    comparisons::Vector{NamedTuple}
    cld_letters::Dict{Int,String}
    backends::Vector
    metadata::NamedTuple
end

function _show_record(record, groups; conflevel=0.95)
    left = record.group1 == 0 ? "overall" : string(groups[record.group1], " vs ", groups[record.group2])
    return string(left, ": ", replace(_record_report(record; report=:detailed, conflevel), "\n"=>"\n      "), record.rejected ? " *" : "")
end

function Base.show(io::IO, ::MIME"text/plain", result::AnalysisResult)
    plan = result.plan
    println(io, "AnalysisResult")
    if plan.requested_test == :auto
        println(io, "  test: ", plan.test, " (selected automatically)")
    elseif plan.requested_test != plan.test
        println(io, "  test: ", plan.test, " (requested as :", plan.requested_test, ")")
    else
        println(io, "  test: ", plan.test)
    end
    plan.posthoc == :none || println(io, "  posthoc: ", plan.posthoc)
    println(io, "  alternative: ", plan.alternative,
        plan.paired ? " | paired by subject ID" : length(result.groups) == 1 ? " | one sample" : " | independent")
    println(io, "  groups: ", join(string.(result.groups), ", "), " | n = ", join(string.(result.counts), ", "))
    println(io, "  siglevel: ", plan.siglevel, " | adjustment: ", plan.adjust,
        " | individual CI level: ", plan.conflevel)
    dropped = length(result.metadata.dropped_rows)
    dropped == 0 || println(io, "  missing rows dropped: ", dropped)
    if isempty(result.overall) && isempty(result.comparisons)
        println(io, "  hypotheses: none")
    else
        if !isempty(result.overall)
            println(io, "  Overall")
            for record in result.overall
                println(io, "    ", _show_record(record, result.groups; conflevel=plan.conflevel))
            end
        end
        if !isempty(result.comparisons)
            println(io, "  Comparisons")
            for record in result.comparisons
                println(io, "    ", _show_record(record, result.groups; conflevel=record.interval_scope == :backend ? 1-plan.siglevel : plan.conflevel))
            end
        end
    end
end

function Base.show(io::IO, result::AnalysisResult)
    print(io, "AnalysisResult(test=:", result.plan.test, ", groups=", length(result.groups),
        ", hypotheses=", length(result.overall) + length(result.comparisons), ")")
end

function _normalize_test(summary, method, plan; group1=0, group2=0, adjustment=:none)
    summary isa NamedTuple && haskey(summary, :pvalue) || throw(ArgumentError("Adapter summary must supply pvalue."))
    probability = summary.pvalue
    probability isa Real && isfinite(probability) && 0 <= probability <= 1 ||
        throw(ArgumentError("Test :$method returned an invalid p-value; inspect sample degeneracy."))
    for field in (:statistic, :estimate)
        value = get(summary, field, missing)
        ismissing(value) || value isa Real && !isnan(value) || throw(ArgumentError("Adapter field $field must be real or missing."))
    end
    interval = get(summary, :confint, missing)
    ismissing(interval) || interval isa Tuple && length(interval) == 2 && all(value -> value isa Real && !isnan(value), interval) && interval[1] <= interval[2] ||
        throw(ArgumentError("Adapter confint must be an ordered two-element tuple or missing."))
    return (; group1, group2, method, raw_pvalue=Float64(probability), p_value=Float64(probability),
        rejected=probability < plan.siglevel, adjustment,
        statistic=get(summary, :statistic, missing), statistic_name=get(summary, :statistic_name, missing),
        estimate=get(summary, :estimate, missing), estimate_name=get(summary, :estimate_name, missing),
        confint=get(summary, :confint, missing), dof=get(summary, :dof, missing), interval_scope=:individual)
end

function _adjust_family(probabilities, method)
    method != :holm && return HypothesisTestsExtra.adjust_pvalues(Float64.(probabilities), method)
    permutation = sortperm(probabilities)
    adjusted = similar(probabilities, Float64)
    previous = 0.0
    for (rank, index) in enumerate(permutation)
        previous = max(previous, min(1.0, (length(probabilities) - rank + 1) * probabilities[index]))
        adjusted[index] = previous
    end
    return adjusted
end

function _run_adapter(adapter, samples, plan)
    all(sample -> length(sample) >= adapter.min_observations, samples) ||
        throw(ArgumentError("Each tested sample needs at least $(adapter.min_observations) observations."))
    options = (; null=plan.null, conflevel=plan.conflevel, alternative=plan.alternative, test_options=plan.test_options)
    backend = adapter.run(samples, options)
    return backend, adapter.summarize(backend, options)
end

function _paired_samples(input, first_index, second_index)
    first_rows = findall(isequal(input.labels[first_index]), input.groups)
    second_rows = findall(isequal(input.labels[second_index]), input.groups)
    second_ids = Dict(input.ids[index] => index for index in second_rows)
    first_rows = [index for index in first_rows if haskey(second_ids, input.ids[index])]
    second_rows = [second_ids[input.ids[index]] for index in first_rows]
    return [input.values[first_rows], input.values[second_rows]], (input.rows[first_rows], input.rows[second_rows])
end

function _execute_analysis(input::PreparedSamples, plan::AnalysisPlan)
    indices = [findall(isequal(key), input.groups) for key in input.labels]
    samples = [input.values[selected] for selected in indices]
    counts = length.(samples)
    overall, comparisons, backends = NamedTuple[], NamedTuple[], Any[]
    letters = Dict{Int,String}()
    pair_rows = NamedTuple[]
    if plan.test != :none
        adapter = _test_adapter(plan.test)
        if adapter.kind != :twosample
            backend, summary = _run_adapter(adapter, samples, plan)
            push!(backends, backend)
            push!(overall, _normalize_test(summary, plan.test, plan))
        end
        if adapter.kind == :twosample
            for (first_index, second_index) in plan.pairs
                selected, rows = plan.paired ? _paired_samples(input, first_index, second_index) :
                    ([samples[first_index], samples[second_index]], (input.rows[indices[first_index]], input.rows[indices[second_index]]))
                backend, summary = _run_adapter(adapter, selected, plan)
                push!(backends, backend)
                push!(comparisons, _normalize_test(summary, plan.test, plan; group1=first_index, group2=second_index))
                push!(pair_rows, (; group1=first_index, group2=second_index, rows, counts=length.(selected)))
            end
            adjusted = _adjust_family([entry.p_value for entry in comparisons], plan.adjust)
            comparisons = NamedTuple[merge(entry, (; p_value=probability, rejected=probability < plan.siglevel, adjustment=plan.adjust))
                for (entry, probability) in zip(comparisons, adjusted)]
        elseif plan.posthoc != :none
            engine = plan.posthoc in (:tukey, :tamhane) ? HypothesisTestsExtra.PostHocPar : HypothesisTestsExtra.PostHocNonPar
            canonical_pairs = [minmax(pair...) for pair in plan.pairs]
            complete = length(canonical_pairs) == length(samples) * (length(samples) - 1) ÷ 2
            backend = engine(samples; method=plan.posthoc, alpha=plan.siglevel, pairs=canonical_pairs,
                cld=complete, row_labels=string.(eachindex(samples)))
            push!(backends, backend)
            lookup = Dict((entry.group1, entry.group2) => entry for entry in backend.comparisons)
            for (first_index, second_index) in plan.pairs
                entry = lookup[minmax(first_index, second_index)]
                direction = first_index < second_index ? 1 : -1
                interval = isfinite(entry.lower_ci) && isfinite(entry.upper_ci) ?
                    (direction == 1 ? (entry.lower_ci, entry.upper_ci) : (-entry.upper_ci, -entry.lower_ci)) : missing
                normalized = _normalize_test((; pvalue=entry.p_value, statistic=entry.statistic,
                    estimate=direction * entry.diff, estimate_name=plan.posthoc in (:tukey, :tamhane) ? :mean_difference : :rank_difference,
                    confint=interval), plan.posthoc, plan; group1=first_index, group2=second_index, adjustment=:builtin)
                push!(comparisons, merge(normalized, (; raw_pvalue=missing, rejected=entry.rejected, interval_scope=:backend)))
                push!(pair_rows, (; group1=first_index, group2=second_index,
                    rows=(input.rows[indices[first_index]], input.rows[indices[second_index]]), counts=[counts[first_index], counts[second_index]]))
            end
            complete && (letters = copy(backend.cld_letters))
        end
    end
    metadata = merge(input.report, (; pair_samples=pair_rows, ordinal=input.ordinal,
        interval_note="Post-hoc interval levels follow the backend significance level; individual intervals use conflevel."))
    return AnalysisResult(copy(input.labels), counts, plan, overall, comparisons, letters, backends, metadata)
end

"""
    compute_stats(groups, values; kwargs...)
    compute_stats(values; null=nothing, kwargs...)
    compute_stats(table; response, compare=nothing, id=nothing, kwargs...)

Prepare observations, resolve an analysis plan and execute registered backends
without creating a plot. Vector and table inputs share the same pipeline.

# Arguments
- `groups::AbstractVector`: One group key per observation, for grouped analysis.
- `values::AbstractVector`: Numerical observations or supported ordered
  categorical responses. A single-vector call declares one-sample analysis.
- `table::AbstractDataFrame`: Tabular input; `response` names the observation
  column, `compare` optionally names the grouping column, and `id` optionally
  names the subject-identity column. Without `compare`, perform one-sample analysis.

# Keyword Arguments
- `test=:auto`: Two independent numerical groups use `:welch_t`; multiple
  groups use `:welch_anova`. Ordered responses use `:mann_whitney` or
  `:kruskal_wallis`. One sample without `null` performs no test.
- `posthoc=nothing`: Explicit follow-up method: ANOVA supports `:tukey`, Welch
  ANOVA `:tamhane`, and Kruskal-Wallis `:dunn_bonferroni`, `:dunn_sidak`,
  `:nemenyi`. `:auto` selects the first compatible method.
- `comparisons`: `:pairwise`, `:adjacent` (next minus previous), `:reference`
  (each other group minus reference), or explicit `(first, second)` key pairs.
  Multiple groups with a two-sample test require an explicit comparison family.
- `reference`: Reference key; defaults to the first ordered group.
- `adjust=:auto`: Holm for multiple elementary comparisons, no adjustment for
  one comparison, or the backend's built-in post-hoc correction. Also accepts
  `:none`, `:bonferroni`, `:bh`. Built-in correction cannot be overridden.
- `siglevel=0.05`, `conflevel=0.95`: Decision threshold and individual CI level.
- `alternative=:two_sided`: Also `:greater` or `:less` when supported.
- `null`: Explicit single-sample reference; group differences default to zero.
- `paired=false`, `id=nothing`: Pair by unique subject IDs, never row position.
  Incomplete pairs are omitted separately for each requested comparison and
  recorded in `metadata.pair_samples`.
- `order`: All observed group keys exactly once. Required for a trend unless
  the grouping vector is an ordered categorical array.
- `dropmissing=true`: Remove missing required inputs; reject NaN and Inf.
- `test_options=(;)`: Adapter-specific options; built-in adapters reject unknown
  options rather than silently ignoring them.

# Returns
An `AnalysisResult` retaining normalized hypotheses, raw backends, resolved
options and data provenance. P-value filtering for display never changes inference.

# Examples
```julia
result = compute_stats([:A, :A, :A, :B, :B, :B], [1., 2, 3, 4, 6, 7];
    test=:welch_t, alternative=:less)
one = compute_stats([1., 2, 4, 5]; test=:one_sample_t, null=0)
```
"""
function compute_stats(groups::AbstractVector, values::AbstractVector;
        id=nothing, order=nothing, dropmissing=true, kwargs...)
    haskey(kwargs, :onesample) && throw(ArgumentError("Use the one-vector overload for one-sample analysis."))
    input = _prepare_samples(groups, values; id, order, dropmissing)
    plan = _analysis_plan(input; kwargs...)
    return _execute_analysis(input, plan)
end

function compute_stats(values::AbstractVector; dropmissing=true, kwargs...)
    haskey(kwargs, :onesample) && throw(ArgumentError("The input overload determines the analysis kind."))
    input = _prepare_samples(fill(:sample, length(values)), values; dropmissing)
    plan = _analysis_plan(input; onesample=true, kwargs...)
    return _execute_analysis(input, plan)
end

function compute_stats(table::AbstractDataFrame; response::Symbol, compare=nothing, id=nothing, kwargs...)
    selectors = filter(!isnothing, (response, compare, id))
    all(selector -> selector isa Symbol && selector in propertynames(table), selectors) ||
        throw(ArgumentError("response, compare and id must name existing columns."))
    if compare === nothing
        id === nothing || throw(ArgumentError("Single-sample input does not accept id."))
        return compute_stats(table[!, response]; kwargs...)
    end
    return compute_stats(table[!, compare], table[!, response]; id=id === nothing ? nothing : table[!, id], kwargs...)
end

function _check_result(result::AnalysisResult, groups, values)
    input = _prepare_samples(groups, values; dropmissing=false)
    Set(input.labels) == Set(result.groups) || throw(ArgumentError("Result group set does not match plot data."))
    for (index, key) in enumerate(result.groups)
        count(isequal(key), input.groups) == result.counts[index] || throw(ArgumentError("Result sample counts do not match plot data."))
    end
    return result
end

function _rekey_result(result::AnalysisResult, keys)
    return AnalysisResult(collect(keys), result.counts, result.plan, result.overall, result.comparisons,
        result.cld_letters, result.backends, result.metadata)
end

function _remap_result_rows(result::AnalysisResult, rowmap; report=(;))
    pairs = [merge(entry, (; rows=map(rows -> rowmap[rows], entry.rows))) for entry in result.metadata.pair_samples]
    metadata = merge(result.metadata, (; retained_rows=rowmap[result.metadata.retained_rows],
        dropped_rows=rowmap[result.metadata.dropped_rows], pair_samples=pairs), report)
    return AnalysisResult(result.groups, result.counts, result.plan, result.overall, result.comparisons,
        result.cld_letters, result.backends, metadata)
end
