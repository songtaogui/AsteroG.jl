abstract type AbstractAnalysisPlan end

"""
    AnalysisPlan

Resolved intent returned as `result.plan`. `requested_test` preserves `:auto`;
`test` records the actual method. `pairs` indexes result group keys in subtraction
order. `adjust` applies to the entire requested family, before display filtering.
Plans contain no plotting coordinates and are constructed internally.
"""
struct AnalysisPlan <: AbstractAnalysisPlan
    requested_test::Symbol
    test::Symbol
    posthoc::Symbol
    pairs::Vector{Tuple{Int,Int}}
    adjust::Symbol
    siglevel::Float64
    conflevel::Float64
    alternative::Symbol
    null::Float64
    paired::Bool
    test_options::NamedTuple
end

struct PreparedSamples
    groups::Vector
    values::Vector{Float64}
    labels::Vector
    ids::Union{Nothing,Vector}
    rows::Vector{Int}
    report::NamedTuple
    ordinal::Bool
    ordered_groups::Bool
end

function _prepare_samples(groups, values; id=nothing, order=nothing, dropmissing=true)
    dropmissing isa Bool || throw(ArgumentError("dropmissing must be Bool."))
    length(groups) == length(values) || throw(ArgumentError("groups and values must have equal lengths."))
    id === nothing || (id isa AbstractVector && length(id) == length(values)) ||
        throw(ArgumentError("id must contain one subject key per observation."))
    if id !== nothing
        identities = [(group, subject) for (group, subject) in zip(groups, id) if !ismissing(group) && !ismissing(subject)]
        length(unique(identities)) == length(identities) || throw(ArgumentError("Subject IDs must be unique within each group, including missing responses."))
    end
    keep = .!ismissing.(groups) .& .!ismissing.(values)
    id === nothing || (keep .&= .!ismissing.(id))
    !dropmissing && !all(keep) && throw(ArgumentError("Missing observations found; use dropmissing=true."))
    any(keep) || throw(ArgumentError("No observations supplied after missing-value handling."))
    ordinal = values isa CategoricalArrays.AbstractCategoricalArray && CategoricalArrays.isordered(values)
    ordered_groups = groups isa CategoricalArrays.AbstractCategoricalArray && CategoricalArrays.isordered(groups)
    cleaned = collect(skipmissing(values[keep]))
    if ordinal
        codes = Dict(key => index for (index, key) in enumerate(CategoricalArrays.levels(values)))
        cleaned = [codes[value] for value in cleaned]
    end
    all(value -> value isa Real && isfinite(value), cleaned) ||
        throw(ArgumentError("Observations must be finite real numbers or ordered categorical values."))
    keys = collect(skipmissing(groups[keep]))
    all(key -> !(key isa Real) || isfinite(key), keys) || throw(ArgumentError("Numeric group keys must be finite."))
    labels = order !== nothing ? collect(order) : ordered_groups ?
        [key for key in CategoricalArrays.levels(groups) if key in keys] : unique(keys)
    length(unique(labels)) == length(labels) && Set(labels) == Set(keys) ||
        throw(ArgumentError("order must contain every observed group exactly once."))
    ids = id === nothing ? nothing : collect(skipmissing(id[keep]))
    if ids !== nothing
        identity_keys = collect(zip(keys, ids))
        length(unique(identity_keys)) == length(identity_keys) ||
            throw(ArgumentError("Subject IDs must be unique within each group."))
    end
    report = (; original_count=length(values), retained_rows=findall(keep), dropped_rows=findall(!, keep),
        response_levels=ordinal ? collect(CategoricalArrays.levels(values)) : nothing)
    return PreparedSamples(keys, Float64.(cleaned), labels, ids, findall(keep), report, ordinal, ordered_groups || order !== nothing)
end

function _comparison_pairs(labels, comparisons, reference)
    comparisons in (nothing, :none) && return Tuple{Int,Int}[]
    if comparisons === :pairwise
        pairs = [(first, second) for first in 1:length(labels) for second in first+1:length(labels)]
    elseif comparisons === :adjacent
        pairs = [(index + 1, index) for index in 1:length(labels)-1]
    elseif comparisons === :reference
        reference = reference === nothing ? first(labels) : reference
        base = findfirst(isequal(reference), labels)
        base === nothing && throw(ArgumentError("Unknown reference group: $reference."))
        pairs = [(index, base) for index in eachindex(labels) if index != base]
    elseif comparisons isa AbstractVector
        pairs = Tuple{Int,Int}[]
        for pair in comparisons
            pair isa Tuple && length(pair) == 2 || throw(ArgumentError("Each comparison must be a two-element tuple of group keys."))
            first_index, second_index = (findfirst(isequal(key), labels) for key in pair)
            first_index === nothing || second_index === nothing ? throw(ArgumentError("Unknown comparison group in $pair.")) : nothing
            push!(pairs, (first_index, second_index))
        end
    else
        throw(ArgumentError("comparisons must be :pairwise, :adjacent, :reference, :none, or explicit key pairs."))
    end
    isempty(pairs) && throw(ArgumentError("The comparison family is empty."))
    all(pair -> pair[1] != pair[2], pairs) || throw(ArgumentError("Self-comparisons are not allowed."))
    normalized = [minmax(pair...) for pair in pairs]
    length(unique(normalized)) == length(pairs) || throw(ArgumentError("Duplicate or reversed duplicate comparisons are not allowed."))
    return pairs
end

const POSTHOC_METHODS = (:tukey, :tamhane, :dunn_bonferroni, :dunn_sidak, :nemenyi)

function _analysis_plan(input; test=nothing, posthoc=nothing, comparisons=nothing, adjust=nothing,
        siglevel=nothing, conflevel=nothing, alternative=nothing, null=nothing,
        paired=nothing, reference=nothing, test_options=nothing, onesample=false)
    requested = test === nothing ? :auto : test
    requested isa Symbol || throw(ArgumentError("test must be a Symbol."))
    requested = _canonical_test(requested)
    requested in POSTHOC_METHODS && throw(ArgumentError("Use posthoc=:$requested with an explicit or automatic primary test."))
    paired === nothing || paired isa Bool || throw(ArgumentError("paired must be Bool."))
    paired = paired === nothing ? false : paired
    paired && input.ids === nothing && throw(ArgumentError("Paired analysis requires explicit id keys."))
    !paired && input.ids !== nothing && throw(ArgumentError("id requires paired=true."))
    method = if requested != :auto
        requested
    elseif onesample
        null === nothing ? :none : input.ordinal ? :sign : :one_sample_t
    elseif posthoc in POSTHOC_METHODS
        posthoc == :tukey ? :anova : posthoc == :tamhane ? :welch_anova : :kruskal_wallis
    elseif (length(input.labels) == 2 || (comparisons !== nothing && comparisons != :none)) && posthoc in (nothing, :none)
        paired ? (input.ordinal ? :paired_sign : :paired_t) : input.ordinal ? :mann_whitney : :welch_t
    else
        paired && throw(ArgumentError("Repeated-measures omnibus analysis is not implemented; select a paired test and comparisons."))
        input.ordinal ? :kruskal_wallis : :welch_anova
    end
    posthoc = posthoc === nothing ? :none : posthoc
    posthoc isa Symbol || throw(ArgumentError("posthoc must be a Symbol."))
    method === :none && (posthoc != :none || comparisons !== nothing || paired || null !== nothing || reference !== nothing) &&
        throw(ArgumentError("test=:none cannot accompany inferential options."))
    adapter = method === :none ? nothing : _test_adapter(method)
    input.ordinal && method in (:welch_t, :student_t, :paired_t, :one_sample_t, :anova, :welch_anova,
        :wilcoxon_signed_rank, :one_sample_signed_rank) && throw(ArgumentError("This test requires numerical distances, not ordinal level codes."))
    if adapter !== nothing
        adapter.kind == :correlation && throw(ArgumentError("Use compute_correlation(x, y) for a correlation test; grouped samples are a different input contract."))
        onesample == (adapter.kind == :onesample) || throw(ArgumentError("Test :$method does not match this input kind."))
        paired == adapter.paired || throw(ArgumentError("Test :$method requires paired=$(adapter.paired)."))
        !onesample && length(input.labels) < 2 && throw(ArgumentError("At least two comparison groups are required."))
        adapter.kind === :trend && !input.ordered_groups && throw(ArgumentError("Trend tests require order or ordered categorical groups."))
    end
    alternative = alternative === nothing ? :two_sided : alternative
    alternative in (:two_sided, :greater, :less) || throw(ArgumentError("Invalid alternative."))
    adapter === nothing || alternative in adapter.alternatives || throw(ArgumentError("Unsupported alternative for :$method."))
    test_options = test_options === nothing ? (;) : test_options
    test_options isa NamedTuple || throw(ArgumentError("test_options must be a NamedTuple."))
    null === nothing && onesample && method != :none && throw(ArgumentError("One-sample tests require an explicit null reference."))
    null = null === nothing ? 0.0 : null
    null isa Real && !(null isa Bool) && isfinite(null) || throw(ArgumentError("null must be finite and real."))
    input.ordinal && !onesample && null != 0 && throw(ArgumentError("Ordinal group comparisons require a zero null difference."))
    conflevel = conflevel === nothing ? (posthoc == :none ? 0.95 : 1 - _stat_alpha(siglevel)) : conflevel
    conflevel isa Real && !(conflevel isa Bool) && isfinite(conflevel) && 0 < conflevel < 1 || throw(ArgumentError("conflevel must be between 0 and 1."))
    if posthoc != :none
        conflevel == 1 - _stat_alpha(siglevel) || throw(ArgumentError("Post-hoc intervals follow 1-siglevel; use a matching conflevel."))
        allowed = method == :anova ? (:tukey,) : method == :welch_anova ? (:tamhane,) : method == :kruskal_wallis ? (:dunn_bonferroni, :dunn_sidak, :nemenyi) : ()
        posthoc === :auto && !isempty(allowed) && (posthoc = first(allowed))
        posthoc in allowed || throw(ArgumentError("posthoc=:$posthoc is incompatible with test=:$method."))
        alternative == :two_sided && null == 0 || throw(ArgumentError("Post-hoc analysis requires a two-sided zero-difference hypothesis."))
        comparisons === nothing && (comparisons = :pairwise)
        comparisons === :none && throw(ArgumentError("posthoc requires comparisons."))
    elseif adapter !== nothing && adapter.kind == :twosample
        comparisons === nothing && length(input.labels) == 2 && (comparisons = :pairwise)
        comparisons in (nothing, :none) && throw(ArgumentError("Specify comparisons for a two-sample test on multiple groups."))
    elseif comparisons !== nothing && comparisons != :none
        throw(ArgumentError("Comparisons require a two-sample test or posthoc."))
    end
    reference !== nothing && comparisons !== :reference && throw(ArgumentError("reference requires comparisons=:reference."))
    comparisons === :adjacent && !input.ordered_groups && throw(ArgumentError("Adjacent comparisons require order or ordered categorical groups."))
    pairs = _comparison_pairs(input.labels, comparisons, reference)
    correction = adjust === nothing || adjust === :auto ? (posthoc != :none ? :builtin : length(pairs) > 1 ? :holm : :none) : adjust
    correction in (:none, :holm, :bonferroni, :bh, :builtin) || throw(ArgumentError("Unsupported adjustment."))
    posthoc != :none ? correction == :builtin || throw(ArgumentError("Post-hoc correction is built in; omit adjust.")) :
        correction != :builtin || throw(ArgumentError("This test has no built-in correction."))
    isempty(pairs) && correction != :none && throw(ArgumentError("No comparison family to adjust."))
    return AnalysisPlan(requested, method, posthoc, pairs, correction, _stat_alpha(siglevel), Float64(conflevel),
        alternative, Float64(null), paired, test_options)
end
