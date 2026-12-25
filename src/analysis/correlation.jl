"""
    CorrelationResult

A keyed association result with jointly retained numerical `x` and `y`, original
`rows`, and a normalized `analysis::AnalysisResult`. Obtain it with
`compute_correlation` or `data * mapping(:x,:y) * sigmark(test=:pearson) |> analysis`.

# Semantics
Pearson inference uses the backend correlation test and Fisher-z confidence
interval. Spearman uses average ranks with an asymptotic t reference; no exact
small-sample inference or confidence interval is claimed. Association is not a
regression coefficient, causal effect, or difference between independent groups.

# Example
```julia
result = compute_correlation([1.,2,3,4,5], [2.,1,4,3,6])
statistical_table(result)
```
"""
struct CorrelationResult <: AbstractStatResult
    x::Vector{Float64}
    y::Vector{Float64}
    rows::Vector{Int}
    analysis::AnalysisResult
end

_result_metadata(result::CorrelationResult) = result.analysis.metadata

function _average_ranks(values)
    order = sortperm(values)
    ranks = zeros(Float64, length(values))
    start = 1
    while start <= length(order)
        stop = start
        while stop < length(order) && values[order[stop+1]] == values[order[start]]
            stop += 1
        end
        ranks[order[start:stop]] .= (start+stop)/2
        start = stop+1
    end
    return ranks
end

for method in (:pearson, :spearman)
    register_test!(method, TestAdapter(kind=:correlation, min_observations=4,
        alternatives=(:two_sided,), run=(samples, options) -> begin
            _no_test_options(options)
            transformed = method == :pearson ? samples : _average_ranks.(samples)
            HypothesisTests.CorrelationTest(transformed...)
        end, summarize=(backend, options) -> (;
            pvalue=pvalue(backend), statistic=backend.t, statistic_name=:t,
            estimate=backend.r, estimate_name=method == :pearson ? :r : :rho,
            dof=backend.n-2, confint=method == :pearson ? Tuple(confint(backend, options.conflevel)) : missing));
        display_name=method == :pearson ? "Pearson correlation" : "Spearman correlation (asymptotic)",
        description=method == :pearson ? "Tests zero linear correlation between aligned numerical measurements." : "Tests zero rank correlation using average ranks and an asymptotic t reference.",
        data=:numeric, group=nothing, statistic=:t)
end

function _correlation_method(method)
    method isa Symbol || return false
    haskey(TEST_INFO, get(TEST_ALIASES, method, method)) || return false
    return test_info(method).kind == :correlation
end

"""
    compute_correlation(x, y; test=:pearson, siglevel=0.05, conflevel=0.95,
                        dropmissing=true, result=nothing)

Analyze association between two aligned measurements through the test registry.

# Arguments
- `x`, `y`: Equal-length numerical vectors. Complete x-y pairs are retained with
  a common mask; NaN, Inf and constant inputs are rejected.

# Keyword Arguments
- `test=:pearson`: Also `:spearman` (average ranks, approximate t inference), or
  a registered `kind=:correlation` adapter. `:auto` explicitly resolves to Pearson,
  not a normality-test-driven selection. At least four complete pairs are required
  by the built-in methods. The null correlation is zero and tests are two-sided.
- `siglevel=0.05`, `conflevel=0.95`: Decision and individual confidence levels.
- `dropmissing=true`: Remove incomplete measurement pairs; false rejects them.
- `test_options=(;)`: Custom adapter options; built-in methods accept none.
- `result=nothing`: Reuse a CorrelationResult with identical retained x/y data.
  Explicit inference settings are ignored with a warning.

# Returns
A CorrelationResult compatible with statistical_table, statistical_report and
statistical_results. Pearson intervals use Fisher's z; Spearman intervals are
unavailable rather than reusing Pearson intervals. There is no implicit correction
across facets or fitted smoothing curve. Neither test establishes causality.

# Example
```julia
compute_correlation([1.,2,3,4,5], [2.,1,4,3,6]; test=:spearman)
```
"""
function compute_correlation(x, y; test=nothing, siglevel=nothing, conflevel=nothing,
        dropmissing=true, result=nothing, test_options=nothing)
    length(x) == length(y) || throw(ArgumentError("x and y must have equal lengths."))
    dropmissing isa Bool || throw(ArgumentError("dropmissing must be Bool."))
    keep = .!ismissing.(x) .& .!ismissing.(y)
    dropmissing || all(keep) || throw(ArgumentError("Missing measurement pairs; use dropmissing=true."))
    all(value -> value isa Real, x[keep]) && all(value -> value isa Real, y[keep]) || throw(ArgumentError("Measurements must be numeric."))
    clean_x, clean_y = Float64.(collect(skipmissing(x[keep]))), Float64.(collect(skipmissing(y[keep])))
    all(isfinite, clean_x) && all(isfinite, clean_y) || throw(ArgumentError("Measurements must be finite."))
    if result !== nothing
        _result_options(test, siglevel, result; conflevel, test_options)
        result isa CorrelationResult && isequal(sort(collect(zip(clean_x,clean_y))), sort(collect(zip(result.x,result.y)))) || throw(ArgumentError("Correlation result data do not match the plotted measurement pairs."))
        return result
    end
    length(clean_x) > 1 && std(clean_x) > 0 && std(clean_y) > 0 || throw(ArgumentError("Correlation requires nonconstant complete measurements."))
    selected = test in (nothing, :auto) ? :pearson : test
    _correlation_method(selected) || throw(ArgumentError("Select a registered correlation test."))
    canonical = test_info(selected).canonical
    adapter = _test_adapter(canonical)
    :two_sided in adapter.alternatives || throw(ArgumentError("The correlation interface requires an adapter supporting two-sided inference."))
    test_options === nothing || test_options isa NamedTuple || throw(ArgumentError("test_options must be a NamedTuple."))
    plan = AnalysisPlan(test === nothing ? :auto : test, canonical, :none, Tuple{Int,Int}[], :none,
        _stat_alpha(siglevel), _stat_alpha(conflevel === nothing ? 0.95 : conflevel), :two_sided,
        0.0, false, test_options === nothing ? (;) : test_options)
    backend, summary = _run_adapter(adapter, [clean_x, clean_y], plan)
    normalized = _normalize_test(summary, canonical, plan)
    rows = findall(keep)
    metadata = (; original_count=length(x), retained_rows=rows, dropped_rows=findall(!, keep), pair_samples=NamedTuple[],
        inference=canonical == :spearman ? :asymptotic_rank_t : :backend, interval_note="Individual correlation interval when provided by the adapter.")
    sample = AnalysisResult([:association], [length(rows)], plan, [normalized], NamedTuple[], Dict{Int,String}(), [backend], metadata)
    return CorrelationResult(clean_x, clean_y, rows, sample)
end

statistical_table(result::CorrelationResult; kwargs...) = statistical_table(result.analysis; kwargs...)
statistical_report(result::CorrelationResult; kwargs...) = statistical_report(result.analysis; kwargs...)
Base.show(io::IO, result::CorrelationResult) = print(io, "CorrelationResult(:", result.analysis.plan.test, ", n=", length(result.x), ")")
Base.show(io::IO, ::MIME"text/plain", result::CorrelationResult) = print(io, statistical_report(result; report=:detailed))
