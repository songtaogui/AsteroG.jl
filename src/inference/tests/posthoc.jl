# src/inference/tests/posthoc.jl

# using DataFrames
# using Statistics
# using HypothesisTestsExtra

function _validate_posthoc_choice(method::Symbol, correction::Symbol)
    # Validate correction compatibility to fail early with clear errors.
    if method in [:tukey, :tamhane, :dunn, :dunn_bonferroni, :dunn_sidak, :nemenyi, :chisq, :fisher, :asr, :fisher_1vsall]
        correction == :none || error("AsteroG: Post-hoc method :$method does not use `correction`. Set `correction=:none`.")
        return true
    end

    if method in [:bonferroni, :sidak]
        correction in [:none, :bonferroni, :sidak] || error("AsteroG: Unsupported correction :$correction for post-hoc :$method.")
        return true
    end

    if method in [:lsd, :scheffe, :snk, :duncan]
        correction == :none || error("AsteroG: Post-hoc method :$method does not support extra `correction`.")
        return true
    end

    error("AsteroG: Unsupported post-hoc method :$method.")
end

"""
    run_multisample_posthoc(data, dv, iv, spec, default_posthoc)

Execute multi-sample post-hoc workflow and convert to `StatResult`.
"""
function run_multisample_posthoc(data::DataFrame, dv::Symbol, iv::Symbol, spec::SigMarkSpec, default_posthoc::Union{Symbol, Nothing})
    groups = _extract_groups(data, dv, iv)
    labels = _get_group_labels(data, iv, dv)
    needs_cld = spec.display_type == CLD

    # Use explicit spec.posthoc first, then fallback to registry default.
    method = isnothing(spec.posthoc) ? default_posthoc : spec.posthoc
    isnothing(method) && error("AsteroG: No post-hoc method configured. Set `spec.posthoc` or registry `posthoc`.")

    _validate_posthoc_choice(method, spec.correction)

    res = if method in [:tukey, :bonferroni, :lsd, :scheffe, :sidak, :snk, :duncan, :tamhane]
        PostHocPar(groups; method=method, alpha=spec.alpha, cld=needs_cld, row_labels=labels)
    elseif method in [:dunn, :dunn_bonferroni, :dunn_sidak, :nemenyi]
        PostHocNonPar(groups; method=method, alpha=spec.alpha, cld=needs_cld, row_labels=labels)
    else
        error("AsteroG: Unsupported multi-sample post-hoc method :$method.")
    end

    return _posthoc_to_statresult(res, spec; test_name="Post-hoc ($(res.method))")
end

"""
    run_contingency_row_posthoc(data, row_col, col_col, spec, method)

Execute row-wise contingency post-hoc and convert to `StatResult`.
"""
function run_contingency_row_posthoc(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec, method::Symbol)
    table = _build_contingency_table(data, row_col, col_col)
    labels = _get_group_labels(data, row_col)
    needs_cld = spec.display_type == CLD

    if !(method in [:chisq, :fisher])
        error("AsteroG: Unsupported contingency row post-hoc method :$method.")
    end

    res = PostHocContingencyRow(
        table;
        method = method,
        adjustment = spec.correction,
        cld = needs_cld,
        alpha = spec.alpha,
        row_labels = labels
    )

    return _posthoc_to_statresult(res, spec; test_name="Row Post-hoc ($(res.method))")
end

"""
    run_contingency_cell_posthoc(data, row_col, col_col, spec, method)

Execute cell-wise contingency post-hoc and return cell payload in `StatResult`.
"""
function run_contingency_cell_posthoc(data::DataFrame, row_col::Symbol, col_col::Symbol, spec::SigMarkSpec, method::Symbol)
    table = _build_contingency_table(data, row_col, col_col)
    row_labels = _get_group_labels(data, row_col)
    col_labels = _get_group_labels(data, col_col)

    if !(method in [:asr, :fisher_1vsall])
        error("AsteroG: Unsupported contingency cell post-hoc method :$method.")
    end

    res = PostHocContingencyCell(
        table;
        method = method,
        adjustment = spec.correction,
        alpha = spec.alpha,
        row_labels = row_labels,
        col_labels = col_labels
    )

    payload_df = DataFrame(res)

    # Normalize potential column aliases to a stable schema used by geometry.
    if :p_value ∉ names(payload_df)
        if :p in names(payload_df)
            rename!(payload_df, :p => :p_value)
        elseif :adj_p in names(payload_df)
            rename!(payload_df, :adj_p => :p_value)
        end
    end

    return StatResult(
        "Cell Analysis ($(method))",
        NaN,
        Dict{Symbol, Any}(:method => :cell, :stars => String[]),
        nothing,
        Dict(:adjustment => spec.correction, :alpha => spec.alpha, :method => method),
        payload_df
    )
end

"""
    _posthoc_to_statresult(res, spec; test_name)

Convert a `PostHocTestResult` to the internal `StatResult` format.
"""
function _posthoc_to_statresult(res::PostHocTestResult, spec::SigMarkSpec; test_name::String="Post-hoc")
    pairs = Tuple{String, String}[]
    p_values = Float64[]

    for c in res.comparisons
        l1 = get(res.label_map, c.group1, string(c.group1))
        l2 = get(res.label_map, c.group2, string(c.group2))
        push!(pairs, (l1, l2))
        push!(p_values, c.p_value)
    end

    annotations = Dict{Symbol, Any}(:stars => [p_to_stars(p, spec.show_ns) for p in p_values])

    if res.use_cld && !isempty(res.cld_letters)
        # Normalize CLD keys to String so geometry lookup is stable across data types.
        cld_map = Dict{String, String}()
        for (idx, letter) in res.cld_letters
            cld_map[string(get(res.label_map, idx, idx))] = letter
        end
        annotations[:cld] = cld_map
    end

    return StatResult(
        test_name,
        p_values,
        annotations,
        pairs,
        Dict(:alpha => res.alpha, :method => res.method),
        nothing
    )
end
