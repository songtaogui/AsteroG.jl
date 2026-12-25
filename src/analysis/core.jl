"""
    AbstractStatResult

Parent of keyed analysis results. Results contain statistical identities, not
plot coordinates. Use `compute_stats` to compute and `statistical_results` to
inspect results without running an analysis again.
"""
abstract type AbstractStatResult end

function _stat_alpha(level)
    level = level === nothing ? 0.05 : level
    level isa Real && !(level isa Bool) && isfinite(level) && 0 < level < 1 ||
        throw(ArgumentError("siglevel must be between 0 and 1."))
    return Float64(level)
end

function _result_options(test, siglevel, result; cld=nothing, kwargs...)
    result === nothing && return
    settings = (; test, siglevel, cld, kwargs...)
    ignored = [key for (key, value) in pairs(settings) if value !== nothing]
    isempty(ignored) || @warn "Explicit result takes precedence; statistical settings are ignored: $(join(string.(ignored), ", "))."
    return nothing
end

function _stat_label(probability, rejected, label_format)
    isfinite(probability) || return "NA"
    label_format == :pvalue && return format_pvalue(probability)
    rejected || return "ns"
    stars = p_to_stars(probability, false)
    return isempty(stars) ? "p=$(format_pvalue(probability))" : stars
end

function _pvalue_annotation(probability)
    formatted = format_pvalue(probability)
    return startswith(formatted, "<") ? "p$formatted" : "p=$formatted"
end

include("registry.jl")
include("plan.jl")
include("execute.jl")
