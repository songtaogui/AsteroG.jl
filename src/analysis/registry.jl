"""
    TestAdapter(; kind, run, summarize, alternatives=(:two_sided,), paired=false,
                min_observations=2)

Declare an analysis backend. `kind` is `:onesample`, `:twosample`, `:omnibus`,
`:trend`, or `:correlation`. `run(samples, options)` receives prepared numerical vectors and a
named tuple containing `null`, `conflevel`, `alternative`, and `test_options`.
`summarize(backend, options)` returns a named tuple containing an unadjusted `pvalue`;
optional fields are `statistic`, `statistic_name`, `estimate`, `estimate_name`,
`confint`, and `dof`. Unavailable quantities must be `missing`.
The original backend object is retained. `paired=true` requires explicit IDs.
`min_observations` specifies the required size of each tested sample, after
pairing and missing-value handling. It must be a positive integer.

# Keyword Arguments
- `kind::Symbol`: Required input layout: `:onesample`, `:twosample`,
  `:omnibus`, ordered-group `:trend`, or aligned-measurement `:correlation`.
  Correlation adapters are consumed by compute_correlation, not grouped compute_stats.
- `run`: Callable `(samples, options) -> backend`. Each element of `samples`
  is a cleaned numerical vector; paired samples have already been aligned by ID.
  Correlation adapters receive `[x, y]` after joint row filtering; this is a
  distinct input contract from matching two groups by subject ID.
- `summarize`: Callable `(backend, options) -> NamedTuple`. A finite `pvalue`
  in `[0, 1]` is mandatory. Optional statistic, estimate, degrees of freedom,
  and confidence interval fields use `missing` when unavailable.
- `alternatives::Tuple=(:two_sided,)`: Supported subset of `:two_sided`,
  `:less`, and `:greater`.
- `paired::Bool=false`: Require explicit matched subject IDs. Only
  `:twosample` adapters can require pairing.
- `min_observations::Int=2`: Minimum retained observations per tested sample.

# Returns
A `TestAdapter` ready for `register_test!`. Construction does not run a test.
Name, description, aliases, and statistic metadata are supplied at registration.

# Example
```julia
adapter = TestAdapter(kind=:twosample,
    run=(samples, options) -> UnequalVarianceTTest(samples...),
    summarize=(backend, options) -> (; pvalue=pvalue(backend)))
register_test!(:custom_welch, adapter)
```
"""
struct TestAdapter{Run,Summary}
    kind::Symbol
    run::Run
    summarize::Summary
    alternatives::Tuple
    paired::Bool
    min_observations::Int
    function TestAdapter(; kind, run, summarize, alternatives=(:two_sided,), paired=false, min_observations=2)
        kind in (:onesample, :twosample, :omnibus, :trend, :correlation) || throw(ArgumentError("Unsupported adapter kind."))
        alternatives isa Tuple && !isempty(alternatives) && all(in((:two_sided, :greater, :less)), alternatives) ||
            throw(ArgumentError("Invalid alternatives."))
        paired isa Bool || throw(ArgumentError("paired must be Bool."))
        paired && kind != :twosample && throw(ArgumentError("Only two-sample adapters can require pairing."))
        min_observations isa Integer && !(min_observations isa Bool) && min_observations > 0 || throw(ArgumentError("min_observations must be a positive integer."))
        new{typeof(run),typeof(summarize)}(kind, run, summarize, alternatives, paired, min_observations)
    end
end

"""
    TestInfo

Metadata describing one registered statistical test. `canonical` is the name
used internally and `aliases` contains alternate public symbols. `name` and
`description` are intended for user-facing discovery. `kind` is one of
`:onesample`, `:twosample`, `:omnibus`, `:trend`, or `:correlation`; `data` describes the
response type and `group` describes any grouping requirement. `paired`,
`min_observations`, and `alternatives` state the method's input constraints.
`statistic` names the principal reported statistic when known, `posthoc`
identifies a compatible follow-up family when applicable, and `adapter` is the
executable extension point.

# Example
```julia
info = test_info(:wttest)
info.canonical == :welch_t
info.statistic == :t
```
"""
struct TestInfo
    canonical::Symbol
    aliases::Tuple
    name::String
    description::String
    kind::Symbol
    data::Symbol
    group::Union{Symbol,Nothing}
    min_observations::Int
    paired::Bool
    alternatives::Tuple
    statistic::Any
    posthoc::Union{Symbol,Nothing}
    adapter::TestAdapter
end

const ANALYSIS_TESTS = Dict{Symbol,TestAdapter}()
const TEST_ALIASES = Dict{Symbol,Symbol}()
const TEST_INFO = Dict{Symbol,TestInfo}()

_canonical_test(name::Symbol) = get(TEST_ALIASES, name, name)

"""
    register_test!(name, adapter; overwrite=false, aliases=(), display_name, description,
                   data=:numeric, group=nothing, statistic=nothing, posthoc=nothing)

Register a `TestAdapter` for `compute_stats` and all compatible recipes.
`name` must be a unique non-reserved symbol. `aliases` is a tuple of alternate
symbols, each of which must also be unique. With `overwrite=true`, an existing
canonical registration is replaced and its old aliases are removed. Aliases
cannot shadow another canonical name. Registration never executes a test.

# Keyword Arguments
- `overwrite::Bool=false`: Replace an existing registration with the same
  canonical name.
- `aliases::Tuple=()`: Alternate symbols accepted by `test=` and `test_info`.
- `display_name::AbstractString=string(name)`: Human-readable method name.
- `description::AbstractString`: Concise description of the null hypothesis
  and method assumptions.
- `data::Symbol=:numeric`: Response data contract, such as `:numeric` or
  `:categorical`.
- `group::Union{Symbol,Nothing}=nothing`: Grouping-variable contract.
- `statistic`: Name of the principal statistic, for example `:t` or `:U`.
- `posthoc::Union{Symbol,Nothing}=nothing`: Compatible follow-up family, if
  the method supports one.

Registered methods share the built-in pipeline's sample validation,
comparison selection, multiplicity adjustment, and result export.

# Returns
The registered `TestAdapter`. Metadata are available through `test_info(name)`.

# Example
```julia
adapter = TestAdapter(kind=:twosample,
    run=(samples, options) -> UnequalVarianceTTest(samples...),
    summarize=(backend, options) -> (; pvalue=pvalue(backend)))
register_test!(:custom_welch, adapter; aliases=(:my_welch,),
    display_name="Custom Welch test", statistic=:t)
test_info(:my_welch)
```
"""
function register_test!(name::Symbol, adapter::TestAdapter; overwrite=false, aliases=(), display_name=string(name), description="User-registered statistical test.", data=:numeric, group=nothing, statistic=nothing, posthoc=nothing)
    name in (:auto, :none) && throw(ArgumentError("The method name :$name is reserved."))
    overwrite isa Bool || throw(ArgumentError("overwrite must be Bool."))
    aliases isa Tuple || throw(ArgumentError("aliases must be a tuple of Symbols."))
    all(alias -> alias isa Symbol && alias ∉ (:auto, :none), aliases) || throw(ArgumentError("aliases must contain valid Symbols."))
    length(unique(aliases)) == length(aliases) || throw(ArgumentError("aliases must be unique."))
    name ∈ aliases && throw(ArgumentError("A canonical name cannot also be its own alias."))
    haskey(ANALYSIS_TESTS, name) && !overwrite && throw(ArgumentError("Test :$name is already registered."))
    haskey(TEST_ALIASES, name) && TEST_ALIASES[name] != name && throw(ArgumentError("Test :$name conflicts with an existing alias."))
    for alias in aliases
        haskey(ANALYSIS_TESTS, alias) && alias != name && throw(ArgumentError("Alias :$alias conflicts with a registered test."))
        haskey(TEST_ALIASES, alias) && TEST_ALIASES[alias] != name && throw(ArgumentError("Alias :$alias is already assigned to another test."))
    end
    info = TestInfo(name, aliases, string(display_name), string(description), adapter.kind,
        data, group, adapter.min_observations, adapter.paired, adapter.alternatives, statistic, posthoc, adapter)
    if overwrite && haskey(ANALYSIS_TESTS, name)
        for alias in collect(keys(TEST_ALIASES))
            TEST_ALIASES[alias] == name && delete!(TEST_ALIASES, alias)
        end
    end
    ANALYSIS_TESTS[name] = adapter
    for alias in aliases
        TEST_ALIASES[alias] = name
    end
    TEST_ALIASES[name] = name
    TEST_INFO[name] = info
    return adapter
end

"""
    unregister_test!(name)

Remove a registered analysis adapter and return it. Unknown names fail.
This affects future analysis calls only; already computed results remain valid.
For temporary methods, unregister in a `finally` block. Removing a method does
not invalidate existing plot geometry or reinterpret stored p-values.

# Arguments
- `name::Symbol`: A canonical name or any alias for the registered method.

# Returns
The removed `TestAdapter`. Its metadata and all aliases are removed together.

# Example
```julia
adapter = test_info(:welch_t).adapter
register_test!(:temporary_welch, adapter; aliases=(:temporary_alias,))
unregister_test!(:temporary_alias)
```
"""
function unregister_test!(name::Symbol)
    canonical = _canonical_test(name)
    result = pop!(ANALYSIS_TESTS, canonical)
    pop!(TEST_INFO, canonical, nothing)
    for alias in collect(keys(TEST_ALIASES))
        TEST_ALIASES[alias] == canonical && delete!(TEST_ALIASES, alias)
    end
    return result
end

"""
    list_tests(; kind=nothing, group=nothing, data=nothing) -> DataFrame

Inspect the registered sample-test catalogue without running statistical tests.
Each row represents one canonical method; aliases are metadata, not extra tests.
Cell tests and regression models have separate interfaces and are not listed here.

# Keyword Arguments
- `kind::Union{Symbol,Nothing}=nothing`: Filter the input family, such as
  `:onesample`, `:twosample`, `:omnibus`, or `:trend`.
- `group::Union{Symbol,Nothing}=nothing`: Filter the grouping contract, such as
  `:categorical` or `:ordered`. Use `:none` for tests without a grouping variable.
- `data::Union{Symbol,Nothing}=nothing`: Filter the response contract, currently
  `:numeric` for built-in methods. Custom registrations can declare other labels.

Filters are combined with AND. `nothing` means unrestricted. Unknown labels or
incompatible combinations return an empty table with the same column schema.
Filters must be symbols or `nothing`; strings are rejected to catch input errors.
Metadata describes requirements, not an automatic check of scientific assumptions.

# Returns
A fresh `DataFrame`, sorted by `canonical`, with columns `name`, `canonical`,
`aliases` (tuples of symbols), `description`, `kind`, `data`, `group`, `statistic`,
`min_observations` (per sample after cleaning/pairing), `paired`, `alternatives`,
and `posthoc` (a suggested compatible method, not the complete option set).
`group` and `posthoc` use `nothing` when absent. Modifying the table does not
register or unregister methods. Use `test_info(symbol)` to inspect the adapter.

# Example
```julia
catalogue = list_tests(kind=:twosample, group=:categorical, data=:numeric)
select(catalogue, :canonical, :aliases, :name, :paired)
list_tests(group=:none)
test_info(:wttest)
```
"""
function list_tests(; kind=nothing, group=nothing, data=nothing)
    for (label, value) in ((:kind, kind), (:group, group), (:data, data))
        value === nothing || value isa Symbol || throw(ArgumentError("$label must be a Symbol or nothing."))
    end
    catalogue = DataFrame(name=String[], canonical=Symbol[], aliases=Tuple[],
        description=String[], kind=Symbol[], data=Symbol[], group=Union{Symbol,Nothing}[],
        statistic=Any[], min_observations=Int[], paired=Bool[], alternatives=Tuple[],
        posthoc=Union{Symbol,Nothing}[])
    for canonical in sort!(collect(keys(TEST_INFO)))
        info = TEST_INFO[canonical]
        kind === nothing || info.kind == kind || continue
        group === nothing || something(info.group, :none) == group || continue
        data === nothing || info.data == data || continue
        push!(catalogue, (info.name, info.canonical, info.aliases, info.description,
            info.kind, info.data, info.group, info.statistic, info.min_observations,
            info.paired, info.alternatives, info.posthoc))
    end
    return catalogue
end

"""
    test_info(name::Symbol) -> TestInfo

Return user-facing metadata and the executable adapter for a registered test.
Canonical names and aliases are both accepted. Unknown names fail before any
backend executes. The returned adapter is shared by vector, table, and recipe
entry points; its execution hooks do not replace checking whether a method's
assumptions match the study design.

# Example
```julia
info = test_info(:wttest)
println(info.name, ": ", info.description)
```
"""
function test_info(name::Symbol)
    canonical = _canonical_test(name)
    haskey(TEST_INFO, canonical) || throw(ArgumentError("Unknown test :$name. Use list_tests()."))
    return TEST_INFO[canonical]
end

_test_adapter(name::Symbol) = test_info(name).adapter

function Base.show(io::IO, info::TestInfo)
    print(io, "TestInfo(:", info.canonical, ", ", repr(info.name), ")")
end

function Base.show(io::IO, ::MIME"text/plain", info::TestInfo)
    println(io, info.name, " (:", info.canonical, ")")
    isempty(info.aliases) || println(io, "  aliases: ", join(string.(info.aliases), ", "))
    println(io, "  ", info.description)
    println(io, "  kind: ", info.kind, " | data: ", info.data,
        " | group: ", something(info.group, :none))
    println(io, "  statistic: ", something(info.statistic, :unspecified),
        " | paired: ", info.paired, " | minimum n: ", info.min_observations)
    println(io, "  alternatives: ", join(string.(info.alternatives), ", "))
    info.posthoc === nothing || println(io, "  posthoc: ", info.posthoc)
end

_tail(alternative) = alternative == :two_sided ? :both : alternative == :greater ? :right : :left

function _no_test_options(options)
    isempty(options.test_options) || throw(ArgumentError("This test does not accept test_options."))
end

function _t_summary(backend, options)
    interval = confint(backend; level=options.conflevel, tail=_tail(options.alternative))
    return (; pvalue=pvalue(backend; tail=_tail(options.alternative)), statistic=backend.t,
        statistic_name=:t, estimate=backend.xbar, estimate_name=:mean_difference,
        confint=Tuple(interval), dof=backend.df)
end

_rank_summary_test(backend, options) = (; pvalue=pvalue(backend; tail=_tail(options.alternative)))

for (name, constructor, paired) in ((:welch_t, UnequalVarianceTTest, false),
        (:student_t, EqualVarianceTTest, false), (:paired_t, OneSampleTTest, true))
    register_test!(name, TestAdapter(; kind=:twosample, paired,
        alternatives=(:two_sided, :greater, :less),
        run=(samples, options) -> begin
            _no_test_options(options)
            constructor(samples[1], samples[2], options.null)
        end, summarize=_t_summary))
end

register_test!(:one_sample_t, TestAdapter(kind=:onesample,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        OneSampleTTest(only(samples), options.null)
    end, summarize=(backend, options) -> merge(_t_summary(backend, options), (; estimate_name=:mean))))

register_test!(:mann_whitney, TestAdapter(kind=:twosample, min_observations=1,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        options.null == 0 || throw(ArgumentError("Mann-Whitney currently requires null=0."))
        MannWhitneyUTest(samples...)
    end, summarize=(backend, options) -> merge(_rank_summary_test(backend, options),
        (; statistic=backend.U, statistic_name=:U))))

register_test!(:wilcoxon_signed_rank, TestAdapter(kind=:twosample, paired=true, min_observations=1,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        SignedRankTest(samples[1] .- samples[2] .- options.null)
    end, summarize=(backend, options) -> merge(_rank_summary_test(backend, options),
        (; statistic=backend.W, statistic_name=:W))))

register_test!(:sign, TestAdapter(kind=:onesample, min_observations=1,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        SignTest(only(samples), options.null)
    end, summarize=(backend, options) -> merge(_rank_summary_test(backend, options),
        (; statistic=backend.x, statistic_name=:positive_count))))

register_test!(:paired_sign, TestAdapter(kind=:twosample, paired=true, min_observations=1,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        SignTest(samples[1] .- samples[2], options.null)
    end, summarize=(backend, options) -> merge(_rank_summary_test(backend, options),
        (; statistic=backend.x, statistic_name=:positive_count))))

register_test!(:one_sample_signed_rank, TestAdapter(kind=:onesample, min_observations=1,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        SignedRankTest(only(samples) .- options.null)
    end, summarize=(backend, options) -> merge(_rank_summary_test(backend, options),
        (; statistic=backend.W, statistic_name=:W))))

for (name, constructor) in ((:anova, OneWayANOVATest), (:welch_anova, HypothesisTestsExtra.WelchANOVATest),
        (:kruskal_wallis, KruskalWallisTest))
    register_test!(name, TestAdapter(kind=:omnibus, min_observations=name == :welch_anova ? 2 : 1, run=(samples, options) -> begin
        _no_test_options(options)
        options.null == 0 || throw(ArgumentError("Omnibus tests do not accept a nonzero null."))
        name == :welch_anova ? constructor(samples) : constructor(samples...)
    end, summarize=(backend, options) -> begin
        statistic, statistic_name, degrees = if name == :welch_anova
            (backend.F, :F, (backend.df1, backend.df2))
        elseif name == :kruskal_wallis
            (backend.H, :H, backend.df)
        else
            (HypothesisTests.teststatistic(backend), :F, dof(backend))
        end
        (; pvalue=pvalue(backend), statistic, statistic_name, dof=degrees)
    end))
end

register_test!(:jonckheere_terpstra, TestAdapter(kind=:trend,
    alternatives=(:two_sided, :greater, :less), run=(samples, options) -> begin
        _no_test_options(options)
        options.null == 0 || throw(ArgumentError("Trend tests do not accept a nonzero null."))
        HypothesisTestsExtra.JonckheereTerpstraTest(samples)
    end, summarize=(backend, options) -> (; pvalue=pvalue(backend; tail=_tail(options.alternative)),
        statistic=backend.Z, statistic_name=:Z)))

const _BUILTIN_TEST_ALIASES = (
    :one_sample_t => :ttest1,
    :student_t => :ttest,
    :welch_t => :wttest,
    :one_sample_signed_rank => :signrank,
    :mann_whitney => :mwu,
    :welch_anova => :wanova,
    :kruskal_wallis => :kruskal,
    :jonckheere_terpstra => :jtt,
)
for (canonical, alias) in _BUILTIN_TEST_ALIASES
    TEST_ALIASES[alias] = canonical
    info = TEST_INFO[canonical]
    TEST_INFO[canonical] = TestInfo(info.canonical, (info.aliases..., alias), info.name, info.description,
        info.kind, info.data, info.group, info.min_observations, info.paired, info.alternatives,
        info.statistic, info.posthoc, info.adapter)
end

const _BUILTIN_TEST_METADATA = Dict(
    :one_sample_t => ("One-sample t-test", "Tests whether a population mean differs from a reference value.", :numeric, nothing, :t),
    :student_t => ("Student's two-sample t-test", "Compares means of two independent groups under equal variances.", :numeric, :categorical, :t),
    :welch_t => ("Welch's two-sample t-test", "Compares means of two independent groups without equal-variance assumption.", :numeric, :categorical, :t),
    :paired_t => ("Paired t-test", "Tests the mean difference of two matched samples.", :numeric, :categorical, :t),
    :mann_whitney => ("Mann-Whitney U test", "Compares two independent samples using ranks.", :numeric, :categorical, :U),
    :wilcoxon_signed_rank => ("Wilcoxon signed-rank test", "Tests paired differences using signed ranks.", :numeric, :categorical, :W),
    :sign => ("One-sample sign test", "Tests a population median against a reference value.", :numeric, nothing, :positive_count),
    :paired_sign => ("Paired sign test", "Tests the direction of matched-sample differences.", :numeric, :categorical, :positive_count),
    :one_sample_signed_rank => ("One-sample Wilcoxon signed-rank test", "Tests symmetric location around a reference value.", :numeric, nothing, :W),
    :anova => ("One-way ANOVA", "Tests equality of means across independent groups.", :numeric, :categorical, :F),
    :welch_anova => ("Welch's ANOVA", "Tests equality of means without equal-variance assumption.", :numeric, :categorical, :F),
    :kruskal_wallis => ("Kruskal-Wallis test", "Tests distributional location differences across independent groups.", :numeric, :categorical, :H),
    :jonckheere_terpstra => ("Jonckheere-Terpstra trend test", "Tests an ordered trend across independent groups.", :numeric, :ordered, :Z),
)
for (canonical, metadata) in _BUILTIN_TEST_METADATA
    info = TEST_INFO[canonical]
    posthoc = canonical == :anova ? :tukey : canonical == :welch_anova ? :tamhane :
        canonical == :kruskal_wallis ? :dunn_bonferroni : nothing
    TEST_INFO[canonical] = TestInfo(info.canonical, info.aliases, metadata[1], metadata[2], info.kind,
        metadata[3], metadata[4], info.min_observations, info.paired, info.alternatives,
        metadata[5], posthoc, info.adapter)
end
