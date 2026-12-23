# src/inference/tests/onesample.jl

# using DataFrames
# using Statistics
# using HypothesisTests

# export test_onesample

"""
    test_onesample(data::DataFrame, dv::Symbol, spec::SigMarkSpec)

Run a legacy one-sample test against `spec.mu`, which must be provided. `:auto`
selects `:ttest1`; other methods must belong to the one-sample registry category.
An absent response column fails; an input with no valid responses returns an empty
`StatResult`. The backend receives the DataFrame and response selector.

This adapter uses `SigMarkSpec` and the legacy registry. For new recipes, prefer
explicit `test` keywords and their computation functions. Backend errors
are not evidence of a valid result; handle missing data and study design explicitly.
"""
function test_onesample(data::DataFrame, dv::Symbol, spec::SigMarkSpec)
    isnothing(spec.mu) && error("AsteroG: One-sample tests require `mu` in SigMarkSpec.")

    method = spec.method == :auto ? :ttest1 : spec.method
    haskey(TESTS, method) || error("AsteroG: Unknown method :$method.")

    info = TESTS[method]
    info.cate == :onesample || error("AsteroG: Method :$method is not a one-sample test.")

    validate_test_interface(info; method=method)

    hasproperty(data, dv) || error("AsteroG: Column :$dv not found in data.")

    # Quick pre-check to preserve existing empty-data behavior.
    valid_mask = _is_valid_value.(data[!, dv])
    if !any(valid_mask)
        return StatResult()
    end

    return _execute_onesample(info, data, dv, spec.mu, spec)
end



function _execute_onesample(info::TestInfo, data::DataFrame, dv::Symbol, mu::Real, spec::SigMarkSpec)
    # Execute via unified DataFrame-based API.
    res = info.func(data, dv, mu)

    stat_val = extract_stat(res, info)
    stat_name = isnan(stat_val) ? :unknown : (info.stat isa Symbol ? info.stat : :stat)

    extra = Dict{Symbol, Any}(
        :mu => mu,
        :statistic => stat_val,
        :statistic_name => stat_name
    )

    p_val = pvalue(res)
    ci = try
        confint(res, level = 1 - spec.alpha)
    catch
        (NaN, NaN)
    end
    extra[:confint] = ci

    return StatResult(
        info.name,
        p_val,
        Dict(:stars => String[p_to_stars(p_val, spec.show_ns)], :label => "p=$(round(p_val, digits=4))"),
        nothing,
        extra,
        nothing
    )
end
