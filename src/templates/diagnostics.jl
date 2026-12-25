"""
    regdiagnostics(result; residual=:auto, figure=(; size=(900, 650)), color=:steelblue)

Draw model-specific diagnostics without refitting or testing residual normality.

# Arguments
- `result::RegressionResult`: An unweighted LM or GLM result.

# Keyword Arguments
- `residual=:auto`: LM response residuals or GLM deviance residuals. LM also
  accepts `:standardized`; GLM accepts `:pearson` or `:response`.
- `figure=(; size=(900,650))`: Makie.Figure settings.
- `color=:steelblue`: Point color in all panels.

# Returns
A named tuple containing `figure`, named `axes`, `diagnostics` (the numerical
table), and `result`. LM panels show residual/fitted, standardized residual QQ,
scale-location and Cook's distance. GLM panels show residual/fitted and residual
versus original row, not an unqualified normal-reference QQ diagnostic.
Weighted models and LMM diagnostics are deliberately rejected.

# Example
```julia
panels = regdiagnostics(result)
save("diagnostics.svg", panels.figure)
```
"""
function regdiagnostics(result::RegressionResult; residual=:auto, figure=(; size=(900, 650)), color=:steelblue)
    table = regression_diagnostics(result; residual)
    container = Makie.Figure(; figure...)
    residual_axis = Makie.Axis(container[1, 1]; xlabel="Fitted mean", ylabel="$(first(table.residual_kind)) residual")
    Makie.scatter!(residual_axis, table.fitted, table.residual; color)
    Makie.hlines!(residual_axis, [0.0]; color=:gray40, linestyle=:dash)
    axes = if result.model == :lm
        qq_axis = Makie.Axis(container[1, 2]; xlabel="Normal quantile", ylabel="Standardized residual")
        sqq!(qq_axis, table.standardized; color, test=:none, show_n=false, line=:identity)
        scale_axis = Makie.Axis(container[2, 1]; xlabel="Fitted mean", ylabel="√|standardized residual|")
        Makie.scatter!(scale_axis, table.fitted, sqrt.(abs.(table.standardized)); color)
        influence_axis = Makie.Axis(container[2, 2]; xlabel="Original row", ylabel="Cook's distance")
        Makie.scatter!(influence_axis, table.row, table.cooks_distance; color)
        (; residual=residual_axis, qq=qq_axis, scale=scale_axis, influence=influence_axis)
    else
        row_axis = Makie.Axis(container[1, 2]; xlabel="Original row", ylabel="$(first(table.residual_kind)) residual")
        Makie.scatter!(row_axis, table.row, table.residual; color)
        Makie.hlines!(row_axis, [0.0]; color=:gray40, linestyle=:dash)
        (; residual=residual_axis, row=row_axis)
    end
    return (; figure=container, axes, diagnostics=table, result)
end
