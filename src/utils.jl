# src/utils.jl

"""
    format_pvalue(p::Float64; digits::Int=3, threshold::Float64=0.001) -> String

Formats a p-value into a human-readable string. 
If p is below the threshold, it returns "< [threshold]".

# Examples
```julia
format_pvalue(0.0421) # "0.042"
format_pvalue(0.0002) # "< 0.001"
```
"""
function format_pvalue(p::Real; digits::Int=3, threshold::Float64=0.001)
    pf = Float64(p)
    if !isfinite(pf)
        return "N/A"
    elseif pf < threshold
        # Return without leading space for better concatenation
        return "<$threshold" 
    else
        return string(round(pf, digits=digits))
    end
end

"""
    p_to_stars(p::Real, show_ns::Bool=true; alpha_levels::Dict{Float64, String}) -> String

Converts a numerical p-value into significance stars based on provided levels.
Default levels:
- p ≤ 0.001: ***
- p ≤ 0.01:  **
- p ≤ 0.05:  *

Nonfinite values return `"NA"`, even when nonsignificant labels are hidden.
"""
function p_to_stars(
    p::Real,
    show_ns::Bool=true;
    alpha_levels::Dict{Float64, String} = Dict(0.001 => "***", 0.01 => "**", 0.05 => "*")
)
    isfinite(p) || return "NA"
    sorted_thresholds = sort(collect(keys(alpha_levels)))
    for t in sorted_thresholds
        if p <= t
            return alpha_levels[t]
        end
    end
    return show_ns ? "ns" : ""
end
