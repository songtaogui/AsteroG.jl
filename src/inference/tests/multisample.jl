# src/inference/tests/multisample.jl

# using DataFrames
# using Statistics
# using HypothesisTests
# using HypothesisTestsExtra

# export test_multisample_overall, test_multisample_pairwise

"""
    test_multisample_overall(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)

Run a legacy omnibus multi-sample or trend analysis using response column `dv`
and grouping column `iv`. The registered method defines the callable interface
and minimum group requirements. Return a `StatResult` for the overall hypothesis;
an omnibus rejection alone does not identify which groups differ.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_multisample_overall(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)
    haskey(TESTS, spec.method) || error("AsteroG: Method :$(spec.method) not registered.")
    info = TESTS[spec.method]
    info.cate in [:multisample, :trend] || error("AsteroG: Method :$(spec.method) is not multi-sample/trend.")

    validate_test_interface(info; method=spec.method)

    obj = info.func(data, iv, dv)
    p = pvalue(obj)
    stat_val = extract_stat(obj, info)

    return StatResult(
        test_name = info.name,
        pvalue = p,
        annotations = Dict(:stars => String[p_to_stars(p, spec.show_ns)]),
        comparison_pairs = nothing,
        extra = Dict(:statistic => stat_val, :n_groups => length(unique(data[!, iv])), :method => spec.method),
        cell_payload = nothing
    )
end



"""
    test_multisample_pairwise(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)

Run legacy pairwise/post-hoc inference for response column `dv` and group column
`iv`, using the method and post-hoc configuration in `spec`. Return a `StatResult`
with comparison pairs and annotation metadata rather than a recipe-first
`PairwiseResult`. Select the follow-up and correction explicitly for reproducible work.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_multisample_pairwise(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)
    haskey(TESTS, spec.method) || error("AsteroG: Method :$(spec.method) not registered.")
    info = TESTS[spec.method]
    isnothing(info.posthoc) && error("AsteroG: Method :$(spec.method) has no post-hoc support.")
    return run_multisample_posthoc(data, dv, iv, spec, info.posthoc)
end
