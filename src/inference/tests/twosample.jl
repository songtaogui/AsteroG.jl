# src/inference/tests/twosample.jl

# using Statistics
# using HypothesisTests
# using DataFrames

# export test_twosample

"""
    test_twosample(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)

Run a registered legacy two-sample method. `dv` selects observations and `iv`
selects groups; exactly two valid groups are required. Return a pairwise-style
`StatResult` with one `comparison_pairs` entry for bracket rendering. Unknown
methods and methods outside the two-sample category fail.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_twosample(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec)
    haskey(TESTS, spec.method) || error("AsteroG: Method :$(spec.method) not registered.")
    info = TESTS[spec.method]
    info.cate == :twosample || error("AsteroG: Method :$(spec.method) is not a two-sample test.")

    validate_test_interface(info; method=spec.method)

    labels = _get_group_labels(data, iv, dv)
    length(labels) == 2 || error("AsteroG: Two-sample test requires exactly 2 groups, found $(length(labels)).")

    obj = info.func(data, iv, dv)
    p = pvalue(obj)
    stat_val = extract_stat(obj, info)

    ci = try
        confint(obj, level = 1 - spec.alpha)
    catch
        (NaN, NaN)
    end

    return StatResult(
        info.name,
        p,
        Dict(:stars => String[p_to_stars(p, spec.show_ns)]),
        [(labels[1], labels[2])],
        Dict(
            :statistic => stat_val,
            :statistic_name => info.stat,
            :method => spec.method,
            :confint => ci,
            :group_labels => labels
        ),
        nothing
    )
end
