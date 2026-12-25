module AsteroGMixedModelsExt

using AsteroG, MixedModels
import StatsModels
import StatsAPI

function AsteroG._fit_regression_backend(::Val{:lmm}, formula, table;
        family, link, contrasts, weights, offset, fit_options)
    options = merge((; REML=false, progress=false), fit_options)
    weights === nothing || (options = merge(options, (; weights)))
    backend = StatsAPI.fit(MixedModels.LinearMixedModel, formula, table; contrasts, options...)
    status = backend.optsum.returnvalue
    status in (:FAILURE, :INVALID_ARGS, :OUT_OF_MEMORY, :FORCED_STOP, :MAXEVAL_REACHED, :MAXTIME_REACHED) &&
        throw(ArgumentError("LMM optimization did not converge: $status."))
    MixedModels.issingular(backend) && @warn "Singular random-effect covariance; interpret this LMM with care."
    terms = backend.formula.rhs isa Tuple ? backend.formula.rhs : (backend.formula.rhs,)
    design = only(filter(term -> term isa StatsModels.MatrixTerm, terms))
    String.(StatsModels.coefnames(design)) == String.(StatsAPI.coefnames(backend)) ||
        throw(ArgumentError("The mixed-model fixed-effect design does not match coefficient order."))
    return (; backend, metadata=(; design, reml=options.REML, optimizer_status=status,
        random_structure=string(filter(term -> !(term isa StatsModels.MatrixTerm), terms))))
end

end
