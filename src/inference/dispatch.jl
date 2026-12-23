# src/inference/dispatch.jl

using DataFrames
using Statistics
using AlgebraOfGraphics
using HypothesisTests
using HypothesisTestsExtra

include("registry.jl")
include("registered_tests.jl")
include("helpers.jl")
include("tests/posthoc.jl")
include("tests/onesample.jl")
include("tests/twosample.jl")
include("tests/multisample.jl")
include("tests/contingency.jl")

# # registry
# export TestInfo, list_tests, test_info
# export register_test!, unregister_test!, update_test!
# export get_posthoc_tests, get_test_categories
# export has_test, validate_testinfo, validate_registry!

# # tests
# export test_onesample
# export test_twosample
# export test_multisample_overall, test_multisample_pairwise
# export test_contingency_overall, test_contingency_row, test_contingency_cell

# # dispatch
# export dispatch_test, get_stats

"""
    get_stats(df::AbstractDataFrame, spec::SigMarkSpec, mapping_dict::Dict{Symbol})

Legacy inference entry point resolving response (`:y`), category (`:x`), and
conditioning columns from plotting metadata. Plain selectors or labeled selectors
must name existing columns. Dispatch each requested subgroup separately and return
a `StatResult`; conditional results are retained in its subgroup metadata.

This is not the recipe-first API and does not reconstruct arbitrary AoG transforms
or facet semantics. Prefer `compute_stats` / `compute_cell_stats` for explicit keyed
results, and the statistical recipes for new plotting workflows.
"""
function get_stats(df::AbstractDataFrame, spec::SigMarkSpec, mapping_dict::Dict{Symbol, <:Any})
    raw_dv = get(mapping_dict, :y, nothing)
    isnothing(raw_dv) && error("AsteroG: Mapping must contain :y for statistical testing.")
    dv = _resolve_col(raw_dv)
    dfnms = Set(Symbol.(names(df)))
    dv in dfnms || error("AsteroG: Dependent variable column :$dv not found in data.")

    raw_iv = get(mapping_dict, spec.compare, nothing)
    iv = isnothing(raw_iv) ? nothing : _resolve_col(raw_iv)
    (!isnothing(iv) && !(iv in dfnms)) && error("AsteroG: Comparison column :$iv (from compare=:$(spec.compare)) not found in data.")

    group_cols = _extract_group_cols(spec, mapping_dict)
    for gc in group_cols
        gc in propertynames(df) || error("AsteroG: Grouping column :$gc not found in data.")
    end

    if isempty(group_cols)
        return dispatch_test(DataFrame(df), dv, iv, spec)
    end

    gdf = groupby(df, group_cols)
    subgroup_results = StatResult[]
    subgroup_keys = Any[]
    failures = NamedTuple[]

    for sub_df in gdf
        if nrow(sub_df) > 0
            key_nt = NamedTuple{Tuple(group_cols)}(Tuple(sub_df[1, column] for column in group_cols))
            try
                push!(subgroup_results, dispatch_test(DataFrame(sub_df), dv, iv, spec))
                push!(subgroup_keys, key_nt)
            catch e
                msg = sprint(showerror, e)
                push!(failures, (group = key_nt, error = msg))
                if spec.strict
                    error("AsteroG: Statistical test failed for subgroup $(key_nt): $(msg)")
                else
                    @warn "AsteroG: Statistical test failed for subgroup $(key_nt): $msg"
                end
            end
        end
    end

    isempty(subgroup_results) && error("AsteroG: No valid statistical results generated across groups.")

    # Preserve each subgroup result without collapsing pairwise vectors.
    stars_nested = Vector{Vector{String}}()
    for r in subgroup_results
        push!(stars_nested, string.(get(r.annotations, :stars, String[])))
    end

    result = StatResult(
        test_name = "Grouped($(subgroup_results[1].test_name))",
        pvalue = Float64[],
        annotations = Dict{Symbol, Any}(
            :stars => String[],
            :grouped_stars => stars_nested
        ),
        comparison_pairs = nothing,
        extra = Dict(
            :grouped => true,
            :group_cols => group_cols,
            :subgroup_keys => subgroup_keys,
            :subgroup_results => subgroup_results,
            :failures => failures,
            :partial_success => !isempty(failures)
        ),
        cell_payload = nothing
    )

    return result
end

"""
    dispatch_test(data::DataFrame, dv::Symbol, iv::Union{Symbol,Nothing},
                  spec::SigMarkSpec)

Dispatch the legacy inference configuration to a registered one-, two-, multi-sample,
or contingency adapter and return its `StatResult`. `dv` names the dependent
variable; `iv` names the group variable or is `nothing` for a one-sample test.
The legacy `:auto` method uses dispatcher selection rules; explicit methods avoid
relying on that convenience policy.

Unknown methods, invalid categories, or missing required group information fail.
This interface is distinct from `compute_stats`, which requires an explicit
independent all-pairs `test` and returns a keyed `PairwiseResult`.
"""
function dispatch_test(data::DataFrame, dv::Symbol, iv::Union{Symbol, Nothing}, spec::SigMarkSpec)
    if !isnothing(spec.mu)
        return test_onesample(data, dv, spec)
    end

    isnothing(iv) && error("AsteroG: Missing comparison variable for compare=:$(spec.compare). Check mapping and compare setting.")

    method = spec.method == :auto ? _auto_select_method(data, dv, iv) : spec.method
    haskey(TESTS, method) || error("AsteroG: Unknown method :$method.")
    info = TESTS[method]

    spec2 = SigMarkSpec(
        compare = spec.compare,
        groupby = spec.groupby,
        mu = spec.mu,
        method = method,
        alpha = spec.alpha,
        scope = spec.scope,
        display_type = spec.display_type,
        correction = spec.correction,
        posthoc = spec.posthoc,
        offset = spec.offset,
        label_size = spec.label_size,
        show_ns = spec.show_ns,
        freq_col = spec.freq_col,
        strict = spec.strict,
        line_width = spec.line_width,
        color = spec.color,
        overall_align = spec.overall_align
    )

    if info.cate == :onesample
        return test_onesample(data, dv, spec2)
    elseif info.cate == :twosample
        return test_twosample(data, dv, iv, spec2)
    elseif info.cate == :multisample
        return spec.scope == :overall ? test_multisample_overall(data, dv, iv, spec2) :
                                        test_multisample_pairwise(data, dv, iv, spec2)
    elseif info.cate == :contingency
        if spec.scope == :overall
            return test_contingency_overall(data, iv, dv, spec2)
        elseif spec.scope == :pairwise
            return test_contingency_row(data, iv, dv, spec2)
        elseif spec.scope == :cell
            return test_contingency_cell(data, iv, dv, spec2)
        else
            error("AsteroG: Unsupported scope :$(spec.scope) for contingency.")
        end
    elseif info.cate == :trend
        return test_multisample_overall(data, dv, iv, spec2)
    end

    error("AsteroG: Unsupported category :$(info.cate) for method :$method")
end


"""
    _auto_select_method(data, dv, iv)

Heuristic auto-selection:
- numeric DV, 2 groups -> `:wttest`
- numeric DV, >2 groups -> `:anova`
- non-numeric DV -> `:chisq`
"""
function _auto_select_method(data::DataFrame, dv::Symbol, iv::Symbol)
    dv_data = data[!, dv]
    iv_data = data[!, iv]

    valid_mask = _is_valid_value.(dv_data) .& _is_valid_value.(iv_data)
    clean_dv = dv_data[valid_mask]
    clean_iv = iv_data[valid_mask]

    isempty(clean_dv) && error("AsteroG: No valid data found for auto-selection.")

    # Use value-wise checks because eltype may still include Missing after filtering.
    dv_is_num = all(x -> x isa Number, clean_dv)
    n_groups = length(unique(clean_iv))

    n_groups < 2 && error("AsteroG: Need at least 2 groups in :$iv.")

    if dv_is_num
        return n_groups == 2 ? :wttest : :anova
    else
        return :chisq
    end
end
