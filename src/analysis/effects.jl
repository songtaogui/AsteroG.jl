_regression_derivative(::Val{:lm}, backend, value) = 1.0
_regression_derivative(::Val{:lmm}, backend, value) = 1.0
_ratio_name(result) = throw(ArgumentError("Ratio effects require a supported GLM log or logit link."))
function _diagnostic_values end

"""
    regression_effects(result; scale=:model)

Return coefficient effects with explicitly labelled scales and individual intervals.

# Arguments
- `result::RegressionResult`: An already fitted model; fitting is never repeated.

# Keyword Arguments
- `scale=:model`: Preserve coefficients on the model scale. `:ratio` exponentiates
  coefficients and interval endpoints for log/logit GLMs. Logit-binomial slopes
  are odds ratios; log-link slopes are mean ratios. Intercepts are baseline odds
  or baseline means, not ratios between groups. Other links are rejected.

# Returns
A new DataFrame retaining original inference columns and adding `effect`,
`effect_lower`, `effect_upper`, `effect_name`, `effect_scale`, and `conflevel`.
P-values test the original coefficient against zero (ratio against one).
Conditional effects depend on interactions and covariate coding. These are not
average marginal effects or probability differences.

# Example
```julia
effects = regression_effects(result; scale=:ratio)
```
"""
function regression_effects(result::RegressionResult; scale=:model)
    scale in (:model, :ratio) || throw(ArgumentError("scale must be :model or :ratio."))
    label = scale == :model ? :coefficient : _ratio_name(result)
    transform = scale == :model ? identity : exp
    table = copy(result.coefficients)
    table.effect = transform.(table.estimate)
    table.effect_lower = transform.(table.lower)
    table.effect_upper = transform.(table.upper)
    all(isfinite, table.effect) && all(isfinite, table.effect_lower) && all(isfinite, table.effect_upper) ||
        throw(ArgumentError("Nonfinite transformed effects; use scale=:model."))
    table.effect_name = [scale == :model ? :coefficient : term == "(Intercept)" ?
        (label == :odds_ratio ? :baseline_odds : :baseline_mean) : occursin(" & ", term) ?
        (label == :odds_ratio ? :ratio_of_odds_ratios : :ratio_of_mean_ratios) : label for term in table.term]
    table.effect_scale = fill(scale == :model ? result.metadata.scale : :ratio, nrow(table))
    table.conflevel = fill(result.metadata.conflevel, nrow(table))
    return table
end

"""
    regression_contrast(result, first, second; scale=:response,
                        conflevel=result.metadata.conflevel)

Compare predictions at explicit covariate settings without refitting a model.

# Arguments
- `result::RegressionResult`: Fitted LM, GLM, or fixed-effect LMM result.
- `first`, `second`: Tables with the same number of rows and all required
  predictors. Each row defines one first-minus-second conditional contrast.
  Include the fitted offset column when applicable; vector-only offsets require
  an explicitly named offset at fitting time for this interface.

# Keyword Arguments
- `scale=:response`: Difference of predicted means/probabilities. `:link` uses
  linear predictors. Response-scale uncertainty uses the delta method and the
  full coefficient covariance, including covariance between the two predictions.
- `conflevel`: Individual confidence level in `(0, 1)`.

# Returns
A DataFrame of estimates, standard errors, individual confidence limits,
statistics and unadjusted two-sided p-values. LM uses Student t; GLM/LMM use
asymptotic normal inference. No multiplicity correction is implied. LMM results
are population fixed-effect contrasts, not subject-specific predictions.
Delta-method intervals are not clipped to the response's natural bounds.

# Example
```julia
regression_contrast(result, DataFrame(x=[1.0]), DataFrame(x=[0.0]))
```
"""
function regression_contrast(result::RegressionResult, first, second; scale=:response, conflevel=result.metadata.conflevel)
    conflevel = _stat_alpha(conflevel)
    first_frame, second_frame = DataFrame(first), DataFrame(second)
    nrow(first_frame) == nrow(second_frame) && nrow(first_frame) > 0 || throw(ArgumentError("Contrast tables need the same positive number of rows."))
    first_prediction = predict_regression(result, first_frame; scale)
    second_prediction = predict_regression(result, second_frame; scale)
    first_matrix, second_matrix = _regression_matrix(result, first_frame), _regression_matrix(result, second_frame)
    gradient = if scale == :link
        first_matrix - second_matrix
    else
        first_link = predict_regression(result, first_frame; scale=:link).prediction
        second_link = predict_regression(result, second_frame; scale=:link).prediction
        first_matrix .* _regression_derivative.(Ref(Val(result.model)), Ref(result.backend), first_link) -
            second_matrix .* _regression_derivative.(Ref(Val(result.model)), Ref(result.backend), second_link)
    end
    covariance = StatsAPI.vcov(result.backend)
    errors = sqrt.(max.(vec(sum((gradient * covariance) .* gradient; dims=2)), 0.0))
    estimates = first_prediction.prediction - second_prediction.prediction
    distribution = result.model == :lm ? Distributions.TDist(StatsAPI.dof_residual(result.backend)) : Distributions.Normal()
    critical = Distributions.quantile(distribution, (1 + conflevel) / 2)
    statistics = [error == 0 ? (estimate == 0 ? 0.0 : copysign(Inf, estimate)) : estimate / error for (estimate, error) in zip(estimates, errors)]
    return DataFrame(estimate=estimates, stderr=errors, lower=estimates-critical*errors, upper=estimates+critical*errors,
        statistic=statistics, pvalue=2 .* Distributions.ccdf.(Ref(distribution), abs.(statistics)),
        scale=fill(scale, length(errors)), conflevel=fill(conflevel, length(errors)),
        adjustment=fill(:none, length(errors)), interval=fill(:individual_delta, length(errors)))
end

"""
    regression_diagnostics(result; residual=:auto)

Extract model-appropriate diagnostic quantities from a fitted model.

# Arguments
- `result::RegressionResult`: Unweighted LM or GLM. Weighted and mixed models
  are rejected rather than assigned ordinary independent-observation diagnostics.

# Keyword Arguments
- `residual=:auto`: Raw residuals for LM and deviance residuals for GLM.
  LM also supports `:standardized`; GLM supports `:pearson` and `:response`.

# Returns
A DataFrame with original `row`, `fitted`, `residual`, and `residual_kind`.
LM adds leverage, internally standardized residuals and Cook's distance.
GLM residuals are diagnostic summaries, not assumed independent normal samples;
no normality test is run. No model is refitted and no observations are removed.

# Example
```julia
diagnostics = regression_diagnostics(result; residual=:auto)
```
"""
function regression_diagnostics(result::RegressionResult; residual=:auto)
    result.model in (:lm, :glm) || throw(ArgumentError("Diagnostics currently support LM and GLM, not LMM."))
    result.metadata.weights === nothing || throw(ArgumentError("Weighted-model diagnostics are not yet supported."))
    fitted, values = _diagnostic_values(Val(result.model), result.backend, residual)
    kind = residual == :auto ? (result.model == :lm ? :response : :deviance) : residual
    table = DataFrame(; row=copy(result.rows), fitted, residual=values, residual_kind=fill(kind, length(values)))
    if result.model == :lm
        matrix = _regression_matrix(result, result.data)
        factors = Matrix(LinearAlgebra.qr(matrix).Q)[:, 1:size(matrix, 2)]
        leverage = vec(sum(abs2, factors; dims=2))
        all(value -> value < 1 - eps(Float64), leverage) || throw(ArgumentError("Unit-leverage observations do not have finite standardized diagnostics."))
        variance = StatsAPI.deviance(result.backend) / StatsAPI.dof_residual(result.backend)
        variance > 0 || throw(ArgumentError("A positive residual variance is required."))
        raw = last(_diagnostic_values(Val(:lm), result.backend, :response))
        table.leverage = leverage
        table.standardized = raw ./ sqrt.(variance .* (1 .- leverage))
        table.cooks_distance = table.standardized.^2 .* leverage ./ (size(matrix, 2) .* (1 .- leverage))
        kind == :standardized && (table.residual = copy(table.standardized))
    end
    all(isfinite, table.fitted) && all(isfinite, table.residual) || throw(ArgumentError("Nonfinite diagnostic values."))
    return table
end
