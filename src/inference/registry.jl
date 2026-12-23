# src/inference/registry.jl

# using HypothesisTests
# using HypothesisTestsExtra
# using DataFrames

"""
    TestInfo

Metadata for a registered statistical test method.

Fields:
- `name`: Human-readable test name.
- `desc`: Brief description of the test.
- `func`: Callable constructor/executor from HypothesisTests/HypothesisTestsExtra.
- `cate`: Test category (`:onesample`, `:twosample`, `:multisample`, `:contingency`, `:trend`).
- `data`: Required data type (`:numeric`, `:categorical`, `:binary`, `:ordered`).
- `group`: Group variable requirement (`Symbol` or `nothing`).
- `mingroup`: Minimum number of groups required.
- `stat`: Preferred statistic field name(s) on test object, e.g. `:t`, `:F`, `[:stat, :ω]`, or `nothing`.
- `posthoc`: Default post-hoc method symbol, or `nothing` if unsupported.
"""
Base.@kwdef struct TestInfo
    name::String
    desc::String
    func::Union{Function, Type}
    cate::Symbol
    data::Symbol
    group::Union{Symbol, Nothing}
    mingroup::Int
    stat::Union{Symbol, Vector{Symbol}, Nothing} = nothing
    posthoc::Union{Symbol, Nothing} = nothing
end

function Base.show(io::IO, info::TestInfo)
    # Compact single-line form (used in arrays, logs, etc.)
    print(io, "TestInfo(")
    print(io, "name=\"", info.name, "\", ")
    print(io, "cate=:", info.cate, ", ")
    print(io, "data=:", info.data, ", ")
    print(io, "group=", isnothing(info.group) ? "nothing" : ":" * String(info.group), ", ")
    print(io, "mingroup=", info.mingroup, ", ")
    print(io, "stat=", repr(info.stat), ", ")
    print(io, "posthoc=", isnothing(info.posthoc) ? "nothing" : ":" * String(info.posthoc))
    print(io, ")")
end

function Base.show(io::IO, ::MIME"text/plain", info::TestInfo)
    # Pretty multi-line form for REPL display
    println(io, "TestInfo")
    println(io, "  Name      : ", info.name)
    println(io, "  Category  : :", info.cate)
    println(io, "  Data Type : :", info.data)
    println(io, "  Group     : ", isnothing(info.group) ? "nothing" : ":" * String(info.group))
    println(io, "  MinGroups : ", info.mingroup)
    println(io, "  Stat Key  : ", repr(info.stat))
    println(io, "  PostHoc   : ", isnothing(info.posthoc) ? "nothing" : ":" * String(info.posthoc))
    println(io, "  Function  : ", info.func)
    print(io,   "  Desc      : ", info.desc)
end

function _expected_test_signature(info::TestInfo)
    # Enforce a unified callable API for all registered tests.
    if info.cate == :onesample
        return Tuple{DataFrame, Symbol, Real}
    elseif info.cate in [:twosample, :multisample, :contingency, :trend]
        return Tuple{DataFrame, Symbol, Symbol}
    else
        error("AsteroG: Unsupported category :$(info.cate).")
    end
end

"""
    extract_stat(test_obj, info::TestInfo)

Extract a statistic value from `test_obj` according to `info.stat`.

Returns `NaN` if no configured statistic is found.
"""
function extract_stat(test_obj, info::TestInfo)
    if isnothing(info.stat)
        return NaN
    end
    keys = info.stat isa Symbol ? [info.stat] : info.stat
    for k in keys
        if hasproperty(test_obj, k)
            return getproperty(test_obj, k)
        end
    end
    return NaN
end

function _has_valid_test_interface(info::TestInfo)
    sig = _expected_test_signature(info)
    return hasmethod(info.func, sig)
end

function validate_test_interface(info::TestInfo; method::Union{Symbol, Nothing}=nothing)
    _has_valid_test_interface(info) && return true

    m = isnothing(method) ? "" : " for method :$method"
    sig = _expected_test_signature(info)
    error("AsteroG: Function interface mismatch$m. Required signature: $(sig).")
end


"""
    validate_registry!()

Run `validate_testinfo` on every entry in the legacy inference registry and return
`true` if all entries pass. The first invalid entry raises an error, and permitted
but incomplete statistic metadata may emit warnings.

Despite the exclamation mark, this is a validation pass, not a repair operation.
It checks metadata and callable interfaces without executing analyses or proving
backend algorithm correctness. Use it after installing custom registry entries.
"""
function validate_registry!()
    for (method, info) in TESTS
        validate_testinfo(info; method=method)
    end
    return true
end

"""
    validate_testinfo(info::TestInfo; method=nothing)

Validate category, minimum group count, backend callable interface, and supported
default post-hoc strategy. Return `true` on success; invalid entries raise errors.
The optional method symbol adds context to diagnostics. Missing statistic metadata
is permitted but warns because extraction will return NaN.

This checks interface compatibility, not mathematical correctness or suitability
for a study. `register_test!` and `update_test!` call it before mutating the registry.
"""
function validate_testinfo(info::TestInfo; method::Union{Symbol, Nothing}=nothing)
    # Validate registry metadata and provide actionable error messages.
    valid_categories = Set([:onesample, :twosample, :multisample, :contingency, :trend])
    info.cate in valid_categories || error("AsteroG: Invalid test category :$(info.cate).")

    info.mingroup >= 1 || error("AsteroG: `mingroup` must be >= 1.")

    validate_test_interface(info; method=method)

    if info.cate in [:onesample, :twosample, :multisample, :trend] && isnothing(info.stat)
        m = isnothing(method) ? "" : " for method :$method"
        @warn "AsteroG: `stat` is nothing$m. This is allowed but statistic extraction will return NaN."
    end

    if info.cate in [:multisample, :contingency] && !isnothing(info.posthoc)
        valid_posthoc = Set([
            :tukey, :bonferroni, :lsd, :scheffe, :sidak, :snk, :duncan, :tamhane,
            :dunn, :dunn_bonferroni, :dunn_sidak, :nemenyi,
            :chisq, :fisher, :asr, :fisher_1vsall
        ])
        info.posthoc in valid_posthoc || error("AsteroG: Unsupported post-hoc method :$(info.posthoc).")
    end

    return true
end

"""
    register_test!(method::Symbol, info::TestInfo; overwrite=false)

Validate and register a legacy test method, returning its symbol. An existing
method raises an error unless `overwrite=true`. Metadata and the backend callable
interface are validated before the global registry is changed.

This affects subsequent legacy dispatch in the current Julia process; it does not
extend the supported method sets of sample or cell tests. Use
`unregister_test!` to remove an entry and keep custom registry changes scoped in tests.
"""
function register_test!(method::Symbol, info::TestInfo; overwrite::Bool=false)
    if !overwrite && haskey(TESTS, method)
        error("Method :$method already exists. Use `overwrite=true` to replace it.")
    end

    validate_testinfo(info; method=method)
    TESTS[method] = info
    return method
end


"""
    unregister_test!(method::Symbol)

Remove an existing method from the legacy inference registry and return its
symbol. An unknown method raises an error rather than silently succeeding. This
mutates process-wide registry state and affects future dispatches, not previously
computed results.

For temporary extensions, save any previous `TestInfo` before replacing it and
restore it using `register_test!`; do not remove built-in methods accidentally.
"""
function unregister_test!(method::Symbol)
    haskey(TESTS, method) || error("Cannot remove unknown method :$method")
    delete!(TESTS, method)
    return method
end

"""
    update_test!(method::Symbol; kwargs...)

Construct and validate a replacement `TestInfo` for an existing legacy method,
then return and register the new metadata. Recognized keywords correspond to
`TestInfo` fields; omitted fields retain their old values. Unknown methods fail.

For example, `update_test!(:anova; posthoc=:lsd)` changes a default follow-up
strategy process-wide. This does not recompute existing results or alter the
independent method whitelist used by the recipe-first `test` interface.
"""
function update_test!(method::Symbol; kwargs...)
    old = get(TESTS, method, nothing)
    isnothing(old) && error("Unknown method :$method")

    new = TestInfo(
        name = get(kwargs, :name, old.name),
        desc = get(kwargs, :desc, old.desc),
        func = get(kwargs, :func, old.func),
        cate = get(kwargs, :cate, old.cate),
        data = get(kwargs, :data, old.data),
        group = get(kwargs, :group, old.group),
        mingroup = get(kwargs, :mingroup, old.mingroup),
        stat = get(kwargs, :stat, old.stat),
        posthoc = get(kwargs, :posthoc, old.posthoc),
    )

    validate_testinfo(new; method=method)
    TESTS[method] = new
    return new
end


"""
    list_tests(; category=nothing)

Return a DataFrame of registered methods, with columns `Category`, `Method`,
`Name`, `MinGroups`, and `PostHoc`. Set `category` to a category symbol to filter
the registry, or leave it as `nothing` for all entries. This is metadata discovery,
not inference or a recommendation that every method fits a particular dataset.

Use `test_info(method)` for full metadata, including the callable backend.
For example, `list_tests(category=:multisample)` lists multi-group entries.
"""
function list_tests(; category::Union{Symbol, Nothing}=nothing)
    methods = Symbol[]
    names = String[]
    descriptions = String[]
    categories = Symbol[]
    min_groups = Int[]
    posthoc_methods = Union{Symbol, Nothing}[]

    for (method, info) in TESTS
        if !isnothing(category) && info.cate != category
            continue
        end
        push!(methods, method)
        push!(names, info.name)
        push!(descriptions, info.desc)
        push!(categories, info.cate)
        push!(min_groups, info.mingroup)
        push!(posthoc_methods, info.posthoc)
    end

    df = DataFrame(
        Category = categories,
        Method = methods,
        Name = names,
        # Description = descriptions,
        MinGroups = min_groups,
        PostHoc = posthoc_methods
    )
    sort!(df, [:Category, :Name])
    return df
end

"""
    test_info(method::Symbol)

Return the registered `TestInfo` describing a legacy method: backend callable,
category, data requirements, minimum groups, statistic fields, and default post-hoc
strategy. Unknown symbols raise an error listing available methods.

This is metadata access only; it does not execute or validate a statistical design.
Use `list_tests()` to discover symbols and `update_test!` to replace metadata
through validation rather than modifying internal registry storage.
"""
function test_info(method::Symbol)
    if !haskey(TESTS, method)
        available = join(string.(":", sort(collect(keys(TESTS)))), ", ")
        error("Unknown test method :$method. Available methods: $available")
    end
    return TESTS[method]
end

"""
    has_test(method::Symbol)

Return whether `method` exists in the legacy inference registry. This lookup has
no side effects and does not validate a dataset or execute the test. It is useful
before requesting `test_info`, which throws for unknown methods.

A registered legacy method is not necessarily accepted by the narrower sample or cell test interfaces. For example, `has_test(:anova)` checks registry
availability, not support for an all-pairs sample recipe.
"""
has_test(method::Symbol) = haskey(TESTS, method)

"""
    get_test_categories()

Return a sorted vector of unique category symbols currently represented in the
legacy registry, such as `:onesample`, `:twosample`, and `:contingency`. Categories
reflect registered metadata and can change after registration or removal.

Use the returned symbols with `list_tests(category=...)` to browse methods. This
function does not select a test for data, and does not change the registry.
"""
function get_test_categories()
    categories = Set{Symbol}()
    for info in values(TESTS)
        push!(categories, info.cate)
    end
    return sort(collect(categories))
end

"""
    get_posthoc_tests()

Return sorted method symbols whose registry entries specify a non-`nothing`
default post-hoc strategy. These are parent methods with a configured follow-up,
not necessarily the symbols of the follow-up tests themselves.

Inspect `test_info(method).posthoc` to retrieve each strategy. The function only
reads registry metadata; no omnibus or post-hoc tests are performed.
"""
function get_posthoc_tests()
    methods = Symbol[]
    for (method, info) in TESTS
        if !isnothing(info.posthoc)
            push!(methods, method)
        end
    end
    return sort(methods)
end
