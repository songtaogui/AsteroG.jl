function _stat_alpha(alpha)
    level = alpha === nothing ? 0.05 : alpha
    level isa Real && isfinite(level) && 0 < level < 1 ||
        throw(ArgumentError("alpha must be between 0 and 1."))
    return Float64(level)
end

function _sample_test(test=nothing, alpha=nothing)
    method = test === nothing ? :tamhane : test
    method isa Symbol && method in (:tukey, :tamhane, :dunn_bonferroni, :dunn_sidak, :nemenyi) ||
        throw(ArgumentError("Unsupported independent-sample method: $method."))
    return (; test=method, alpha=_stat_alpha(alpha))
end

function _result_options(test, alpha, result; cld=nothing)
    result === nothing && return
    test === nothing && alpha === nothing && cld === nothing ||
        throw(ArgumentError("With result, omit test, alpha and cld; the result already defines inference."))
end

"""
    AbstractStatResult

Abstract parent of recipe-first statistical result wrappers. Concrete results
include `PairwiseResult`, `ConditionalResult`, `CellResult`, and `CellCLDResult`.
These retain original keys and backend inference rather than just formatted labels.
The legacy `StatResult` uses a separate interface. Extension declarations may
name a subtype through `StatisticalRecipeSpec(result_type=...)`.
"""
abstract type AbstractStatResult end

function _stat_label(probability, rejected, label_format)
    isfinite(probability) || return "NA"
    label_format == :pvalue && return format_pvalue(probability)
    rejected || return "ns"
    stars = p_to_stars(probability, false)
    return isempty(stars) ? "p=$(format_pvalue(probability))" : stars
end

"""
    PairwiseResult(groups, counts, method, alpha, backend)

Keyed all-pairs sample result produced by `compute_stats`. `groups` preserves
original keys, `counts` stores sample sizes, `method` and `alpha` record the test and significance threshold, and
`backend` retains comparisons and CLDs without reordering their indices. Prefer
computation over direct construction. Reusing it validates keys and counts but
not observation identity; the caller is responsible for data provenance.
"""
struct PairwiseResult <: AbstractStatResult
    groups::Vector
    counts::Vector{Int}
    method::Symbol
    alpha::Float64
    backend::HypothesisTestsExtra.PostHocTestResult
end

function _stat_samples(groups::AbstractVector, values::AbstractVector)
    length(groups) == length(values) || throw(ArgumentError("groups and values must have equal lengths."))
    isempty(groups) && throw(ArgumentError("No observations supplied."))
    any(ismissing, groups) && throw(ArgumentError("Missing group keys are not supported; filter explicitly."))
    all(value -> value isa Real && isfinite(value), values) ||
        throw(ArgumentError("Observations must be finite real numbers; filter missing values explicitly."))
    labels = unique(groups)
    length(labels) >= 2 || throw(ArgumentError("At least two comparison groups are required."))
    samples = [Float64[values[index] for index in eachindex(groups, values) if isequal(groups[index], label)] for label in labels]
    all(sample -> length(sample) >= 2, samples) ||
        throw(ArgumentError("Each comparison group needs at least two observations."))
    return labels, samples
end

"""
    compute_stats(groups, values; test=:tamhane, alpha=0.05)
    compute_stats(table; response, compare, test=:tamhane, alpha=0.05)

Test raw observations independently of Makie/AoG. The entire input is one
comparison family. Missing/nonfinite data are rejected, not silently dropped.
CLD letters are computed once, so changing display does not rerun the test.

Return `PairwiseResult` with original group keys, sample counts, method, alpha,
and backend comparisons. Require at least two groups and two observations per
group. The table overload accepts an AbstractDataFrame and symbol column selectors.
Degenerate data producing invalid p-values raise `ArgumentError`. This is not a
paired or repeated-measures interface; those designs need an explicit analysis.

# Keyword Arguments
- `test=:tamhane`: `:tamhane`, `:tukey`, `:dunn_bonferroni`, `:dunn_sidak`, or `:nemenyi`. Parametric Tamhane allows unequal variances; Tukey assumes equal variances. The other methods use ranks. No automatic assumption testing selects a method.
- `alpha=0.05`: Significance threshold in `(0, 1)`; multiplicity handling belongs to the selected method.
- `response`, `compare`: Required Symbol column selectors for the DataFrame overload.

# Example
```julia
result = compute_stats([:A, :A, :A, :B, :B, :B],
    [1., 2, 3, 4, 5, 6]; test=:tukey, alpha=0.05)
```
"""
function compute_stats(groups::AbstractVector, values::AbstractVector; test=:tamhane, alpha=nothing)
    options = _sample_test(test, alpha)
    labels, samples = _stat_samples(groups, values)
    engine = options.test in (:tukey, :tamhane) ? HypothesisTestsExtra.PostHocPar : HypothesisTestsExtra.PostHocNonPar
    backend = engine(samples; method=options.test, alpha=options.alpha, cld=true,
        row_labels=string.(eachindex(labels)))
    all(comparison -> isfinite(comparison.p_value) && 0 <= comparison.p_value <= 1, backend.comparisons) ||
        throw(ArgumentError("The selected test produced invalid p-values; check for degenerate samples."))
    return PairwiseResult(collect(labels), length.(samples), options.test, options.alpha, backend)
end

function compute_stats(table::AbstractDataFrame; response::Symbol, compare::Symbol, test=:tamhane, alpha=nothing)
    all(column -> column in propertynames(table), (response, compare)) ||
        throw(ArgumentError("response and compare must name existing columns."))
    return compute_stats(table[!, compare], table[!, response]; test, alpha)
end

function _check_result(result::PairwiseResult, groups, values)
    labels, samples = _stat_samples(groups, values)
    length(labels) == length(result.groups) || throw(ArgumentError("Result group set does not match plot data."))
    for (label, sample) in zip(labels, samples)
        index = findfirst(key -> isequal(key, label), result.groups)
        isnothing(index) && throw(ArgumentError("Result is missing group $(repr(label))."))
        result.counts[index] == length(sample) || throw(ArgumentError("Result sample counts do not match plot data."))
    end
    return result
end
