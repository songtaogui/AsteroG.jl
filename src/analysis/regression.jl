"""
    RegressionResult

A fitted formula-based model, its coefficient inference, and its data provenance.
Normally obtain this object with `compute_regression` or `analysis(... * regmark(...))`.

# Fields
- `model`: `:lm`, `:glm`, or `:lmm`.
- `formula`: The requested StatsModels formula, including interactions and random effects.
- `backend`: The fitted GLM or MixedModels object; use its native APIs for diagnostics.
- `coefficients`: A DataFrame of fixed-effect estimates, standard errors, statistics,
  individual confidence intervals, and unadjusted p-values.
- `data`, `rows`: A snapshot of retained observations and their original row indices.
- `metadata`: Missing-row, fitting, confidence-level, and inference-scale information.

LM coefficient inference uses residual Student-t degrees of freedom. GLM and
LMM coefficients use asymptotic normal Wald inference. LMM inference concerns
fixed effects, not random-effect variance components. Coefficient significance
is not evidence of a difference between two independently fitted slopes.

# Example
```julia
using GLM, StatsModels
result = compute_regression(table, @formula(y ~ x * group))
statistical_table(result)
```
"""
struct RegressionResult <: AbstractStatResult
    model::Symbol
    formula::StatsModels.FormulaTerm
    backend::Any
    coefficients::DataFrame
    data::DataFrame
    rows::Vector{Int}
    metadata::NamedTuple
end

function _fit_regression_backend(::Val{model}, formula, table; kwargs...) where {model}
    package = model == :lmm ? "MixedModels" : "GLM"
    throw(ArgumentError("Load $package with `using $package` before fitting model=:$model."))
end

_regression_inverse_link(::Val, backend, value) = value

function _regression_columns(formula)
    return unique(StatsModels.termvars(formula))
end

function _regression_vector(table, argument, name)
    argument === nothing && return nothing
    column = argument isa Symbol ? table[!, argument] : argument
    column isa AbstractVector && length(column) == nrow(table) || throw(ArgumentError("$name must be a column name or one value per observation."))
    return column
end

function _prepare_regression(table, formula; weights=nothing, offset=nothing, dropmissing=true)
    dropmissing isa Bool || throw(ArgumentError("dropmissing must be Bool."))
    frame = DataFrame(table; copycols=true)
    required = _regression_columns(formula)
    isempty(required) && throw(ArgumentError("A regression formula must refer to data columns."))
    all(column -> column in propertynames(frame), required) || throw(ArgumentError("The table is missing columns required by the formula."))
    weight_values = _regression_vector(frame, weights, :weights)
    offset_values = _regression_vector(frame, offset, :offset)
    keep = trues(nrow(frame))
    for column in (eachcol(frame[!, required])..., weight_values, offset_values)
        column === nothing && continue
        keep .&= .!ismissing.(column)
    end
    !dropmissing && !all(keep) && throw(ArgumentError("Missing model inputs found; use dropmissing=true or clean the data."))
    any(keep) || throw(ArgumentError("No complete observations remain for the model."))
    retained = frame[keep, :]
    for name in required
        column = _nonmissing_rows(frame[!, name], keep)
        all(value -> !(value isa Real) || isfinite(value), column) || throw(ArgumentError("Nonfinite model inputs in $name."))
        retained[!, name] = column
    end
    cleaned_weights = weight_values === nothing ? nothing : Float64.(_nonmissing_rows(weight_values, keep))
    cleaned_offset = offset_values === nothing ? nothing : Float64.(_nonmissing_rows(offset_values, keep))
    cleaned_weights === nothing || all(value -> isfinite(value) && value > 0, cleaned_weights) || throw(ArgumentError("Regression weights must be finite and positive."))
    cleaned_offset === nothing || all(isfinite, cleaned_offset) || throw(ArgumentError("Regression offsets must be finite."))
    return retained, findall(keep), findall(!, keep), cleaned_weights, cleaned_offset
end

function _coefficient_table(backend, model, siglevel, conflevel)
    estimates = Float64.(StatsAPI.coef(backend))
    covariance = Matrix{Float64}(StatsAPI.vcov(backend))
    all(isfinite, estimates) && all(isfinite, covariance) && LinearAlgebra.isposdef(LinearAlgebra.Symmetric(covariance)) ||
        throw(ArgumentError("The fitted fixed-effect covariance is singular or nonfinite; revise the model before inference."))
    errors = sqrt.(LinearAlgebra.diag(covariance))
    dof = model == :lm ? Float64(StatsAPI.dof_residual(backend)) : Inf
    dof > 0 || throw(ArgumentError("The model has no positive residual degrees of freedom."))
    distribution = model == :lm ? Distributions.TDist(dof) : Distributions.Normal()
    critical = Distributions.quantile(distribution, (1 + conflevel) / 2)
    statistics = estimates ./ errors
    probabilities = 2 .* Distributions.ccdf.(Ref(distribution), abs.(statistics))
    return DataFrame(term=String.(StatsAPI.coefnames(backend)), estimate=estimates, stderr=errors,
        statistic=statistics, statistic_name=fill(model == :lm ? :t : :z, length(estimates)),
        dof=fill(dof, length(estimates)), pvalue=probabilities, lower=estimates .- critical .* errors,
        upper=estimates .+ critical .* errors, rejected=probabilities .<= siglevel,
        siglevel=fill(siglevel, length(estimates)), conflevel=fill(conflevel, length(estimates)),
        adjustment=fill(:none, length(estimates)), interval_scope=fill(:individual, length(estimates)))
end

"""
    compute_regression(table, formula; model=:lm, family=nothing, link=nothing,
        contrasts=Dict(), weights=nothing, offset=nothing, fit_options=(;),
        siglevel=0.05, conflevel=0.95, dropmissing=true, result=nothing)

Fit a formula-based regression independently of plotting and retain its inference.

# Arguments
- `table`: A Tables-compatible long-form data table.
- `formula::StatsModels.FormulaTerm`: Response and predictor specification, such as
  `@formula(y ~ x * group)` or `@formula(y ~ x + (1 | subject))`.

# Keyword Arguments
- `model=:lm`: Ordinary/weighted linear regression. `:glm` requires an explicit
  `family`; `:lmm` fits a Gaussian linear mixed model. Load GLM for LM/GLM or
  MixedModels for LMM. Unsupported model kinds are rejected, not guessed.
- `family=nothing`, `link=nothing`: GLM distribution and link objects. A missing
  link uses the family's canonical link. These options are invalid for LM/LMM.
- `contrasts=Dict()`: StatsModels categorical contrast coding.
- `weights=nothing`: A column Symbol or positive finite observation weights.
- `offset=nothing`: A column Symbol or finite GLM linear-predictor offsets.
- `fit_options=(;)`: Backend fitting options. LMM defaults to `REML=false` and
  `progress=false`; use `fit_options=(REML=true,)` explicitly for REML estimation.
- `siglevel=0.05`, `conflevel=0.95`: Coefficient decision and individual CI levels.
  Coefficient p-values are unadjusted; GLM/LMM use asymptotic Wald inference.
- `dropmissing=true`: Drop rows missing any formula, weight, or offset input.
  Missing values in unused columns do not remove observations. Nonfinite numerical
  inputs, singular fixed effects, and invalid weights are rejected.
- `result=nothing`: Reuse a compatible RegressionResult instead of refitting.
  The formula, required data values, and retained rows must agree. Fit options
  are ignored; the supplied result retains its original inference settings.

# Returns
A `RegressionResult` retaining the backend, a data snapshot, and row provenance.
Use `statistical_table` for coefficients, `regression_test` for linear contrasts,
and `predict_regression` for mean-response confidence intervals.

# Example
```julia
using GLM, StatsModels
result = compute_regression(table, @formula(y ~ x * group); model=:lm)
statistical_table(result)
```
"""
function compute_regression(table, formula::StatsModels.FormulaTerm; model=nothing,
        family=nothing, link=nothing, contrasts=Dict{Symbol,Any}(), weights=nothing,
        offset=nothing, fit_options=(;), siglevel=nothing, conflevel=nothing,
        dropmissing=true, result=nothing)
    if result !== nothing
        result isa RegressionResult || throw(ArgumentError("result must be a RegressionResult."))
        if any(value -> value !== nothing, (model, family, link, weights, offset, siglevel, conflevel)) ||
                !isequal(fit_options, (;)) || !isempty(contrasts)
            @warn "Explicit regression result takes precedence; fitting options are ignored."
        end
        string(formula) == string(result.formula) || throw(ArgumentError("The supplied model uses a different formula."))
        retained, rows, _, saved_weights, saved_offset = _prepare_regression(table, formula; weights=result.metadata.weights_source,
            offset=result.metadata.offset_source, dropmissing)
        rows == get(result.metadata, :local_rows, result.rows) && all(name -> isequal(retained[!, name], result.data[!, name]), _regression_columns(formula)) ||
            throw(ArgumentError("Precomputed regression data do not match; refit the model."))
        isequal(saved_weights, result.metadata.weights) && isequal(saved_offset, result.metadata.offset) ||
            throw(ArgumentError("Precomputed regression weights or offsets do not match."))
        return result
    end
    model = model === nothing ? :lm : model
    siglevel = _stat_alpha(siglevel)
    conflevel = _stat_alpha(conflevel === nothing ? 0.95 : conflevel)
    model in (:lm, :glm, :lmm) || throw(ArgumentError("model must be :lm, :glm, or :lmm."))
    fit_options isa NamedTuple || throw(ArgumentError("fit_options must be a named tuple."))
    isempty(intersect(keys(fit_options), (:weights, :wts, :offset, :contrasts, :family, :link))) ||
        throw(ArgumentError("Use the named regression controls instead of duplicating them in fit_options."))
    model == :glm || (family === nothing && link === nothing && offset === nothing) ||
        throw(ArgumentError("family, link, and offset are only available for model=:glm."))
    model != :glm || family !== nothing || throw(ArgumentError("Specify a distribution family for model=:glm."))
    retained, rows, dropped, weight_values, offset_values = _prepare_regression(table, formula; weights, offset, dropmissing)
    isempty(dropped) || @warn "Removed $(length(dropped)) observations containing missing model inputs."
    fit = _fit_regression_backend(Val(model), formula, retained; family, link, contrasts,
        weights=weight_values, offset=offset_values, fit_options)
    coefficients = _coefficient_table(fit.backend, model, siglevel, conflevel)
    metadata = merge((; siglevel, conflevel, dropped_rows=dropped, original_count=nrow(DataFrame(table)),
        weights=weight_values, offset=offset_values, weights_source=deepcopy(weights), offset_source=deepcopy(offset),
        scale=model == :glm ? :link : :response, family, link, fit_options), fit.metadata)
    return RegressionResult(model, formula, fit.backend, coefficients, retained, rows, metadata)
end

function statistical_table(result::RegressionResult; component=:all)
    component in (:all, :coefficients) || throw(ArgumentError("Regression results support component=:coefficients or :all."))
    table = copy(result.coefficients)
    table.n_obs = fill(length(result.rows), nrow(table))
    return table
end

Base.show(io::IO, result::RegressionResult) = print(io, "RegressionResult(:", result.model, ", n=", length(result.rows), ")")
function Base.show(io::IO, ::MIME"text/plain", result::RegressionResult)
    println(io, "RegressionResult: ", result.model, " | n = ", length(result.rows))
    println(io, "  ", result.formula)
    println(io, "  coefficient scale: ", result.metadata.scale, " | individual CI: ", result.metadata.conflevel,
        " | unadjusted p-values")
    result.model == :lmm && println(io, "  fixed-effect asymptotic Wald inference | REML = ", result.metadata.reml)
    isempty(result.metadata.dropped_rows) || println(io, "  missing rows dropped: ", length(result.metadata.dropped_rows))
    show(io, MIME"text/plain"(), result.coefficients)
end

function _regression_matrix(result, table)
    matrix = Matrix{Float64}(StatsModels.modelcols(result.metadata.design, Tables.columntable(table)))
    size(matrix, 2) == nrow(result.coefficients) || throw(ArgumentError("Prediction design does not match fitted coefficients."))
    all(isfinite, matrix) || throw(ArgumentError("Prediction design contains nonfinite values."))
    return matrix
end

"""
    predict_regression(result, newdata; scale=:response, conflevel=result.metadata.conflevel,
                       offset=nothing, prediction_kind=:population)

Predict the fitted mean with pointwise confidence intervals, without refitting.

# Arguments
- `result::RegressionResult`: A model from `compute_regression` or `analysis`.
- `newdata`: A table containing all fixed-effect predictor columns at explicit
  values. Categorical values must be compatible with the fitted schema.

# Keyword Arguments
- `scale=:response`: Return predictions on the response scale; `:link` returns
  the linear predictor. GLM response intervals transform the link-scale limits.
- `conflevel`: Pointwise confidence level, defaulting to the model's level.
- `offset=nothing`: Required new offsets when the fitted GLM used offsets; a
  fitted offset column is read from newdata when available.
- `prediction_kind=:population`: LMM predictions use only fixed effects. Bands
  reflect fixed-effect uncertainty, not random effects or future-observation
  uncertainty. Conditional LMM predictions are not implemented.
- `interval=:mean_confidence`: Pointwise confidence interval for the fitted mean.
  `:prediction` adds residual variance for a new independent observation and is
  supported only for unweighted LM. GLM/LMM prediction intervals are rejected,
  never replaced with mean intervals. `stderr_link` remains the mean standard error.

# Returns
A DataFrame with `prediction`, `stderr_link`, `lower`, `upper`, `scale`, and
`interval` identifying the selected interval. No unspecified covariates are filled automatically.

# Example
```julia
predictions = predict_regression(result, DataFrame(x=0:0.1:1, group=fill("A", 11)))
```
"""
function predict_regression(result::RegressionResult, newdata; scale=:response,
        conflevel=result.metadata.conflevel, offset=nothing, prediction_kind=:population, interval=:mean_confidence)
    scale in (:response, :link) || throw(ArgumentError("scale must be :response or :link."))
    prediction_kind == :population || throw(ArgumentError("Only population/fixed-effect mean predictions are supported."))
    interval in (:mean_confidence, :prediction) || throw(ArgumentError("interval must be :mean_confidence or :prediction."))
    interval == :prediction && !(result.model == :lm && result.metadata.weights === nothing) &&
        throw(ArgumentError("Prediction intervals currently require an unweighted LM."))
    conflevel = _stat_alpha(conflevel)
    frame = DataFrame(newdata)
    matrix = _regression_matrix(result, frame)
    linear = matrix * result.coefficients.estimate
    if result.metadata.offset !== nothing
        source = offset === nothing ? result.metadata.offset_source : offset
        source isa AbstractVector && offset === nothing && throw(ArgumentError("Supply new offsets explicitly for prediction."))
        offsets = _regression_vector(frame, source, :offset)
        offsets === nothing && throw(ArgumentError("New offsets are required."))
        all(value -> value isa Real && isfinite(value), offsets) || throw(ArgumentError("Prediction offsets must be finite."))
        linear .+= offsets
    elseif offset !== nothing
        throw(ArgumentError("This model was not fitted with offsets."))
    end
    covariance = StatsAPI.vcov(result.backend)
    errors = sqrt.(max.(vec(sum((matrix * covariance) .* matrix; dims=2)), 0.0))
    distribution = result.model == :lm ? Distributions.TDist(StatsAPI.dof_residual(result.backend)) : Distributions.Normal()
    critical = Distributions.quantile(distribution, (1 + conflevel) / 2)
    interval_errors = interval == :prediction ? sqrt.(errors.^2 .+ StatsAPI.deviance(result.backend) / StatsAPI.dof_residual(result.backend)) : errors
    lower = linear .- critical .* interval_errors
    upper = linear .+ critical .* interval_errors
    transform = scale == :link ? identity : value -> _regression_inverse_link(Val(result.model), result.backend, value)
    bounds1, bounds2 = transform.(lower), transform.(upper)
    predictions = transform.(linear)
    all(isfinite, predictions) && all(isfinite, bounds1) && all(isfinite, bounds2) || throw(ArgumentError("Nonfinite transformed predictions; revise the prediction grid or link."))
    all((min.(bounds1, bounds2) .<= predictions) .& (predictions .<= max.(bounds1, bounds2))) ||
        throw(ArgumentError("Confidence limits cross the inverse link's valid domain; use link-scale intervals."))
    return DataFrame(prediction=predictions, stderr_link=errors, lower=min.(bounds1, bounds2), upper=max.(bounds1, bounds2),
        scale=fill(scale, nrow(frame)), interval=fill(interval, nrow(frame)))
end

"""
    compare_models(reduced, full; test=:auto, siglevel=full.metadata.siglevel)

Compare nested models fitted to the same observations and response.

# Arguments
- `reduced`, `full`: RegressionResult objects with the same model kind. The full
  fixed-effect design must contain the reduced design and add identifiable terms.

# Keyword Arguments
- `test=:auto`: Use an extra-sum-of-squares F test for LM and a likelihood-ratio
  chi-square test for GLM/LMM. Explicit choices are `:f` (LM) and `:lr`.
- `siglevel`: Rejection threshold, defaulting to the full model's threshold.

# Restrictions
Rows, responses, weights, offsets, and shared formula-column values must match.
GLM families and links must match. LMM comparisons require ML fits (`REML=false`)
and identical random-effect structures; testing variance components on their
boundary is not implemented. Non-nested or rank-deficient comparisons fail.
No model is silently refitted on a different complete-case sample.

# Returns
A named tuple with test name, statistic, degrees of freedom, unadjusted p-value,
and rejection decision. Use an interaction model as the full model to test
whether group-specific slopes improve on a common-slope model.

# Example
```julia
reduced = compute_regression(table, @formula(y ~ x + group))
full = compute_regression(table, @formula(y ~ x * group))
compare_models(reduced, full)
```
"""
function compare_models(reduced::RegressionResult, full::RegressionResult; test=:auto,
        siglevel=full.metadata.siglevel)
    siglevel = _stat_alpha(siglevel)
    reduced.model == full.model || throw(ArgumentError("Model kinds must match."))
    reduced.rows == full.rows || throw(ArgumentError("Models must use the same retained rows."))
    string(reduced.formula.lhs) == string(full.formula.lhs) || throw(ArgumentError("Model responses must match."))
    shared = intersect(_regression_columns(reduced.formula), _regression_columns(full.formula))
    all(name -> isequal(reduced.data[!, name], full.data[!, name]), shared) || throw(ArgumentError("Models were fitted to different data."))
    isequal(reduced.metadata.weights, full.metadata.weights) && isequal(reduced.metadata.offset, full.metadata.offset) ||
        throw(ArgumentError("Models must use identical weights and offsets."))
    if full.model == :glm
        isequal(reduced.metadata.family, full.metadata.family) && isequal(reduced.metadata.link, full.metadata.link) ||
            throw(ArgumentError("GLM distributions and links must match."))
    elseif full.model == :lmm
        !reduced.metadata.reml && !full.metadata.reml || throw(ArgumentError("Fixed-effect LMM comparisons require ML fits, not REML."))
        reduced.metadata.random_structure == full.metadata.random_structure || throw(ArgumentError("LMM comparisons require the same random-effect structure."))
    end
    smaller = _regression_matrix(reduced, reduced.data)
    larger = _regression_matrix(full, full.data)
    difference = size(larger, 2) - size(smaller, 2)
    difference > 0 && LinearAlgebra.rank(hcat(larger, smaller)) == LinearAlgebra.rank(larger) ||
        throw(ArgumentError("The full model must add terms to a nested reduced fixed-effect design."))
    selected = test == :auto ? (full.model == :lm ? :f : :lr) : test
    if selected == :f
        full.model == :lm || throw(ArgumentError("Extra-sum-of-squares F tests are supported for LM only."))
        residual = StatsAPI.dof_residual(full.backend)
        improvement = StatsAPI.deviance(reduced.backend) - StatsAPI.deviance(full.backend)
        improvement >= -sqrt(eps()) * max(1.0, StatsAPI.deviance(reduced.backend)) || throw(ArgumentError("The full model has a worse fit; check optimization."))
        statistic = max(improvement, 0.0) / difference / (StatsAPI.deviance(full.backend) / residual)
        dof = (difference, residual)
        probability = Distributions.ccdf(Distributions.FDist(dof...), statistic)
    elseif selected == :lr
        statistic = 2 * (StatsAPI.loglikelihood(full.backend) - StatsAPI.loglikelihood(reduced.backend))
        statistic >= -1e-6 || throw(ArgumentError("The full model has a lower likelihood; check optimization."))
        statistic = max(statistic, 0.0)
        dof = difference
        probability = Distributions.ccdf(Distributions.Chisq(dof), statistic)
    else
        throw(ArgumentError("test must be :auto, :f, or :lr."))
    end
    return (; test=selected, statistic, dof, pvalue=probability,
        rejected=probability <= siglevel, siglevel, adjustment=:none)
end

"""
    regression_test(result; coefficients=nothing, contrast=nothing, null=0)

Test a fixed-effect linear hypothesis on an already fitted regression.

# Arguments
- `result::RegressionResult`: Fitted model with a finite fixed-effect covariance.

# Keyword Arguments
- `coefficients`: One exact coefficient name or a vector of names from
  `result.coefficients.term`. Selected coefficients are jointly tested against zero.
- `contrast`: Alternatively, a vector or full-row-rank matrix defining linear
  combinations in coefficient-table order. Specify exactly one selection method.
- `null=0`: Null value or one null value per contrast row.

# Returns
A named tuple with the Wald statistic, p-value, degrees of freedom, decision,
and contrast estimates. LM uses an F reference distribution; GLM/LMM use an
asymptotic chi-square reference. These are unadjusted tests. For a two-group
slope difference, test the interaction coefficient, not the significance of
each group's fitted slope separately. Random-effect variance tests are excluded.

# Example
```julia
regression_test(result; coefficients="x & group: B")
```
"""
function regression_test(result::RegressionResult; coefficients=nothing, contrast=nothing, null=0)
    (coefficients === nothing) != (contrast === nothing) || throw(ArgumentError("Specify exactly one of coefficients or contrast."))
    count = nrow(result.coefficients)
    matrix = if coefficients !== nothing
        selected = coefficients isa Union{Symbol,AbstractString} ? [string(coefficients)] : string.(coefficients)
        isempty(selected) && throw(ArgumentError("Select at least one coefficient."))
        indices = [findfirst(isequal(name), result.coefficients.term) for name in selected]
        any(isnothing, indices) && throw(ArgumentError("Unknown coefficient; inspect result.coefficients.term."))
        Matrix{Float64}(LinearAlgebra.I, count, count)[Int.(indices), :]
    else
        contrast isa AbstractVector ? reshape(Float64.(contrast), 1, :) : Matrix{Float64}(contrast)
    end
    size(matrix, 2) == count && size(matrix, 1) > 0 && all(isfinite, matrix) || throw(ArgumentError("Invalid contrast dimensions or values."))
    LinearAlgebra.rank(matrix) == size(matrix, 1) || throw(ArgumentError("Contrast rows must be linearly independent."))
    targets = null isa Real ? fill(Float64(null), size(matrix, 1)) : Float64.(null)
    length(targets) == size(matrix, 1) && all(isfinite, targets) || throw(ArgumentError("null must match the contrast rows."))
    estimates = matrix * result.coefficients.estimate
    difference = estimates - targets
    covariance = matrix * StatsAPI.vcov(result.backend) * transpose(matrix)
    statistic = LinearAlgebra.dot(difference, covariance \ difference)
    degrees = size(matrix, 1)
    if result.model == :lm
        statistic /= degrees
        dof = (degrees, StatsAPI.dof_residual(result.backend))
        probability = Distributions.ccdf(Distributions.FDist(dof...), statistic)
        name = :F
    else
        dof = degrees
        probability = Distributions.ccdf(Distributions.Chisq(degrees), statistic)
        name = :chisq
    end
    return (; test=:wald, statistic, statistic_name=name, dof, pvalue=probability,
        rejected=probability <= result.metadata.siglevel, estimate=estimates,
        null=targets, adjustment=:none, scale=result.metadata.scale)
end
