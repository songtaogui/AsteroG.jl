"""
    format_pvalue(p::Real; digits=3, threshold=0.001) -> String

Format a probability for display without modifying the underlying inference.

# Arguments
- `p::Real`: Probability to format. Nonfinite values are rendered as `"N/A"`.

# Keyword Arguments
- `digits::Int=3`: Number of decimal places used for rounding ordinary values.
- `threshold::Float64=0.001`: Values below this threshold are represented by
  an inequality rather than rounded to zero.

# Returns
A `String` without a leading `p=` prefix. Trailing zeros are not padded.

# Example
```julia
format_pvalue(0.0421) == "0.042"
format_pvalue(0.0002) == "<0.001"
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

# Arguments
- `p::Real`: Probability to classify for display.
- `show_ns::Bool=true`: Return `"ns"` when no threshold is met; `false`
  returns the empty string instead.

# Keyword Arguments
- `alpha_levels::Dict{Float64,String}`: Threshold-to-label dictionary. The
  smallest threshold greater than or equal to `p` supplies the label.

# Returns
A `String`. These display thresholds do not change a test's rejection decision
or its multiplicity correction.

# Example
```julia
p_to_stars(0.004) == "**"
p_to_stars(0.2, false) == ""
```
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
