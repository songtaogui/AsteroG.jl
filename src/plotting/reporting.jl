_report_number(value) = replace(string(round(value; sigdigits=4)), r"\.0$" => "")

function _report_mode(mode)
    mode in (:compact, :detailed, :none) || throw(ArgumentError("report must be :compact, :detailed, or :none."))
    return mode
end

function _record_report(record; report=:compact, conflevel=0.95, fields=nothing)
    _report_mode(report) == :none && return ""
    fields = fields === nothing ? (report == :detailed || (!ismissing(record.estimate_name) && record.estimate_name in (:r, :rho)) ? (:estimate, :statistic, :pvalue) : (:statistic, :pvalue)) : fields
    parts = String[]
    method = try
        test_info(record.method).name
    catch
        string(record.method)
    end
    push!(parts, string(method))
    if :statistic in fields && !ismissing(record.statistic)
        degrees = ismissing(record.dof) ? "" : "(" * (record.dof isa Tuple ? join(_report_number.(record.dof), ", ") : _report_number(record.dof)) * ")"
        name = ismissing(record.statistic_name) ? "statistic" : get(Dict(:chisq=>"χ²", :Z=>"z", :positive_count=>"positive count"), record.statistic_name, string(record.statistic_name))
        push!(parts, "$name$degrees = $(_report_number(record.statistic))")
    end
    probability = format_pvalue(record.p_value)
    label = record.adjustment == :none ? "p" : "p_adj"
    :pvalue in fields && push!(parts, "$label $(startswith(probability, "<") ? probability : "= $probability")")
    text = join(parts, ", ")
    if :estimate in fields && !ismissing(record.estimate)
        name = ismissing(record.estimate_name) ? "estimate" : replace(string(record.estimate_name), "_" => " ")
        text *= "\n$name = $(_report_number(record.estimate))"
    end
    if report == :detailed
        if !ismissing(record.confint)
            scope = record.interval_scope == :individual ? "individual" : "method-specific"
            text *= "\n$(_report_number(100conflevel))% CI [$(join(_report_number.(record.confint), ", "))] ($scope)"
        end
        record.adjustment == :none || (text *= "\nAdjustment: $(record.adjustment)")
    end
    return text
end

function _sample_count_label(result::AnalysisResult)
    prefix = result.plan.paired ? "n_obs" : "n"
    text = length(result.groups) == 1 ? "$prefix = $(only(result.counts))" :
        _wrap_report_items(["$(group): $prefix = $count" for (group, count) in zip(result.groups, result.counts)])
    if result.plan.paired
        pairs = ["$(result.groups[entry.group1])–$(result.groups[entry.group2]): n_pairs = $(first(entry.counts))" for entry in result.metadata.pair_samples]
        isempty(pairs) || (text *= "\n" * _wrap_report_items(pairs))
    end
    return text
end

function _wrap_report_items(items; width=56)
    lines = String[]
    current = ""
    for item in items
        if !isempty(current) && length(current)+length(item)+2 > width
            push!(lines,current)
            current = ""
        end
        current *= (isempty(current) ? "" : "; ") * item
    end
    isempty(current) || push!(lines,current)
    return join(lines,"\n")
end

_sample_count_label(result::ConditionalResult) = join(_sample_count_label.(result.families), "\n")

"""
    statistical_report(result; report=:compact, show_n=true)

Format an existing analysis as plain text without rerunning inference. The same
formatter supplies statistical plot annotations and detailed REPL hypotheses.

# Arguments
- `result::AnalysisResult`: A keyed sample analysis, including descriptive results.
- `result::ConditionalResult`: Independently corrected conditional families.
- `result::RegressionResult`: Model identity and observation count; detailed mode
  adds coefficient inference on the original model scale.
- `result::CorrelationResult`: Association results and complete-measurement counts.
- `result::CellResult` or `CellCLDResult`: Raw count totals and cell/comparison
  semantics; detailed mode includes the numerical result table.
- `result::AnalysisCollection`: Reports each facet separately, with no implied
  correction between facets.

# Keyword Arguments
- `report=:compact`: Method, statistic, degrees of freedom when available, and
  p-value. `:detailed` also includes available effects, confidence intervals and
  adjustment methods; `:none` suppresses hypotheses but not requested counts.
- `show_n=true`: Show retained observations per group. Paired analyses additionally
  show the actual complete-pair count for each comparison, never an inferred count.

# Returns
A string. `p_adj` identifies adjusted probabilities; individual confidence
intervals are not presented as simultaneous intervals. Missing backend quantities
are omitted, not reconstructed. Display does not filter the stored hypotheses.

# Example
```julia
result = compute_stats([1., 2, 3, 5]; null=0)
statistical_report(result; report=:detailed)
```
"""
function statistical_report(result::AnalysisResult; report=:compact, show_n=true)
    _report_mode(report)
    lines = show_n ? [_sample_count_label(result)] : String[]
    for record in vcat(result.overall, result.comparisons)
        report == :none && continue
        prefix = record.group1 == 0 ? "" : "$(result.groups[record.group1]) vs $(result.groups[record.group2]): "
        level = record.interval_scope == :backend ? 1-result.plan.siglevel : result.plan.conflevel
        push!(lines, prefix * _record_report(record; report, conflevel=level))
    end
    return join(lines, "\n")
end

statistical_report(result::ConditionalResult; kwargs...) = join(
    ["Condition $key\n$(statistical_report(family; kwargs...))" for (key, family) in zip(result.family_keys, result.families)], "\n\n")

statistical_report(result::StatisticalResults; kwargs...) = statistical_report(result.raw; kwargs...)

statistical_report(result::AnalysisCollection; kwargs...) = join(
    ["Partition $key\n$(statistical_report(family; kwargs...))" for (key, family) in zip(result.keys, result.results)], "\n\n")

function statistical_report(result::RegressionResult; report=:compact, show_n=true)
    _report_mode(report)
    lines = show_n ? ["n_obs = $(length(result.rows))"] : String[]
    report == :none && return join(lines, "\n")
    push!(lines, "$(result.model): $(result.formula)", "Coefficient scale: $(result.metadata.scale); unadjusted inference")
    if report == :detailed
        for row in eachrow(result.coefficients)
            record = (; method=:wald, statistic=row.statistic, statistic_name=row.statistic_name,
                dof=isfinite(row.dof) ? row.dof : missing, estimate=row.estimate, estimate_name=:coefficient,
                p_value=row.pvalue, adjustment=:none, confint=(row.lower,row.upper), interval_scope=:individual)
            push!(lines, "$(row.term): " * _record_report(record; report, conflevel=result.metadata.conflevel))
        end
    end
    result.model == :lmm && push!(lines, "Population fixed effects; n_obs is not the subject count.")
    return join(lines, "\n")
end

function statistical_report(result::Union{CellResult,CellCLDResult}; report=:compact, show_n=true)
    _report_mode(report)
    lines = show_n ? ["N = $(sum(result.observed)) counts; row totals = $(join(vec(sum(result.observed; dims=2)), ", "))"] : String[]
    report == :none && return join(lines, "\n")
    push!(lines, string(result.plan.test), result isa CellCLDResult ? "Component-wise comparisons; letters indicate nonrejection, not equivalence." : "Cell-wise hypotheses; inspect raw and adjusted probabilities in statistical_table.")
    report == :detailed && push!(lines, sprint(show, MIME"text/plain"(), statistical_table(result)))
    return join(lines, "\n")
end

function _draw_sample_counts!(plot; overall_in_panel=false)
    Makie.map!(plot, [:stat_context, :show_n, :report, :marks, :show_ns], :sample_count_label) do context, enabled, report, marks, show_ns
        enabled isa Bool || throw(ArgumentError("show_n must be Bool."))
        _report_mode(report)
        text = enabled ? _sample_count_label(context.stats) : ""
        families = context.stats isa ConditionalResult ? context.stats.families : [context.stats]
        adjustments = unique([record.adjustment == :builtin ? family.plan.posthoc : record.adjustment
            for family in families for record in family.comparisons if record.adjustment != :none])
        if report != :none && !isempty(adjustments)
            text *= (isempty(text) ? "" : "\n") * "Adjustment: $(join(string.(adjustments), ", ")) (within family)"
        end
        if overall_in_panel && context.stats isa AnalysisResult && (marks == :overall || marks == :auto && isempty(context.stats.comparisons))
            for record in context.stats.overall
                report == :none && continue
                !show_ns && !record.rejected && continue
                text *= (isempty(text) ? "" : "\n") * _record_report(record; report, conflevel=context.stats.plan.conflevel)
            end
        end
        return text
    end
    text = _panel_text!(plot, plot.n_position; text=plot.sample_count_label, space=:relative,
        align=(:left, :top), fontsize=plot.n_size, color=plot.mark_color, visible=plot.visible)
    Makie.register_raw_string_boundingboxes!(text)
    Makie.map!(identity, plot, [text.raw_string_boundingboxes], :count_text_boxes)
    return plot
end
