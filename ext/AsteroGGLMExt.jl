module AsteroGGLMExt

using AsteroG, GLM
import StatsAPI

function AsteroG._fit_regression_backend(::Val{:lm}, formula, table;
        family, link, contrasts, weights, offset, fit_options)
    options = weights === nothing ? (; contrasts) : (; contrasts, wts=weights)
    backend = GLM.lm(formula, table; options..., fit_options...)
    return (; backend, metadata=(; design=backend.mf.f.rhs, reml=false))
end

function AsteroG._fit_regression_backend(::Val{:glm}, formula, table;
        family, link, contrasts, weights, offset, fit_options)
    link = link === nothing ? GLM.canonicallink(family) : link
    options = (; contrasts)
    weights === nothing || (options = merge(options, (; wts=weights)))
    offset === nothing || (options = merge(options, (; offset)))
    backend = GLM.glm(formula, table, family, link; options..., fit_options...)
    backend.model.fit || throw(ArgumentError("The GLM was not fitted; dofit=false is not supported for inference."))
    return (; backend, metadata=(; design=backend.mf.f.rhs, reml=false, link))
end

AsteroG._regression_inverse_link(::Val{:glm}, backend, value) = GLM.linkinv(backend.model.rr.link, value)
AsteroG._regression_derivative(::Val{:glm}, backend, value) = GLM.mueta(backend.model.rr.link, value)

function AsteroG._ratio_name(result::AsteroG.RegressionResult)
    result.model == :glm || throw(ArgumentError("Ratio effects require a GLM."))
    link = result.backend.model.rr.link
    link isa GLM.LogitLink && result.backend.model.rr.d isa GLM.Binomial && return :odds_ratio
    link isa GLM.LogLink && return :mean_ratio
    throw(ArgumentError("Ratio effects support binomial-logit and log-link GLMs only."))
end

function AsteroG._diagnostic_values(::Val{:lm}, backend, kind)
    kind in (:auto, :response, :standardized) || throw(ArgumentError("LM residual must be :response or :standardized."))
    fitted = StatsAPI.predict(backend)
    return fitted, StatsAPI.response(backend) - fitted
end

function AsteroG._diagnostic_values(::Val{:glm}, backend, kind)
    kind == :auto && (kind = :deviance)
    kind in (:deviance, :pearson, :response) || throw(ArgumentError("GLM residual must be :deviance, :pearson, or :response."))
    fitted = StatsAPI.predict(backend)
    response = StatsAPI.response(backend)
    family = backend.model.rr.d
    values = kind == :response ? response - fitted : kind == :pearson ?
        (response-fitted) ./ sqrt.(GLM.glmvar.(Ref(family), fitted)) :
        sign.(response-fitted) .* sqrt.(max.(GLM.devresid.(Ref(family), response, fitted), 0.0))
    return fitted, values
end

end
