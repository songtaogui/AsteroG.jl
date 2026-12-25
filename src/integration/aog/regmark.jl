const REGRESSION_OPTIONS = (:model, :family, :link, :contrasts, :weights, :offset,
    :fit_options, :siglevel, :conflevel, :dropmissing, :result, :fit_scope)

"""
    RegMark

Lazy formula-based regression declaration created by `regmark`. It stores a
StatsModels formula and fitting options without reading data or fitting a model.
Multiply an AoG data/mapping layer by this declaration, then consume it with
`analysis` or attach `visual(SRegression)`. This type is not a fitted model.
"""
struct RegMark
    formula::StatsModels.FormulaTerm
    options::NamedTuple
end

"""
    RegressionLayer

An AoG data/mapping layer carrying a lazy `RegMark`. `analysis` returns a
RegressionResult or keyed AnalysisCollection. Adding a regression visual keeps
fitting lazy until `draw` or `draw!`. Categorical color mappings select prediction
curves from a joint model; they never silently split the fitting sample.
"""
struct RegressionLayer <: AlgebraOfGraphics.AbstractAlgebraic
    layer::AlgebraOfGraphics.Layer
    mark::RegMark
    visual::Union{Nothing,AlgebraOfGraphics.Layer}
end

"""
    regmark(formula; model=:lm, fit_scope=:panel, kwargs...) -> RegMark

Declare a regression in an AoG pipeline without fitting it immediately.

# Arguments
- `formula::StatsModels.FormulaTerm`: The model specification. For group-specific
  slopes in a joint model, use `@formula(y ~ x * group)`.

# Keyword Arguments
- `model=:lm`: `:lm` or `:glm` through GLM; `:lmm` through MixedModels. Load the
  corresponding optional package before consuming the declaration.
- `fit_scope=:panel`: Fit independently within row/column/layout facets.
  `:all` fits one model to the complete table and shares it across panels.
  Color does not partition the fit; include its variable in the formula when
  its effects belong in the model. Ambiguous graphical `group` mappings fail.
- `family=nothing`, `link=nothing`: GLM family and link objects. An explicit
  family is required for GLM; an omitted link uses its canonical link.
- `contrasts=Dict()`: Categorical contrast coding for StatsModels.
- `weights=nothing`, `offset=nothing`: Column Symbols or observation vectors.
  Weights must be positive; offsets are available for GLM only.
- `fit_options=(;)`: Backend fitting controls. LMM uses ML by default; request
  REML explicitly with `(REML=true,)`. These are not drawing attributes.
- `siglevel=0.05`, `conflevel=0.95`: Decision and individual confidence levels.
- `dropmissing=true`: Remove missing inputs required by the formula, weights,
  and offsets. Unused columns do not cause removal. Nonfinite inputs fail.
- `result=nothing`: Reuse compatible precomputed model results. Explicit results
  have highest priority; fitting options are ignored with a warning. Otherwise,
  explicit downstream visual fitting options override regmark options with a
  warning. Visual appearance does not alter the fitted model.

# Returns
A `RegMark`; `data * mapping * regmark` creates a `RegressionLayer`. Consume it
with `analysis` for formatted REPL output or attach `visual(SRegression)` for
fitted means and pointwise confidence bands. Wide/pregrouped inputs and
data-changing transformations are not supported by this entry point.

# Example
```julia
using GLM, StatsModels, AlgebraOfGraphics
spec = data(table) * mapping(:x, :y; color=:group) *
    regmark(@formula(y ~ x * group); model=:lm)
result = analysis(spec)
draw(spec * visual(SRegression))
```
"""
function regmark(formula::StatsModels.FormulaTerm; kwargs...)
    unknown = setdiff(keys(kwargs), REGRESSION_OPTIONS)
    isempty(unknown) || throw(ArgumentError("Unsupported regmark options: $(join(unknown, ", "))."))
    return RegMark(formula, (; kwargs...))
end

Base.:*(layer::AlgebraOfGraphics.Layer, mark::RegMark) = RegressionLayer(layer, mark, nothing)
function Base.:*(spec::RegressionLayer, visual::AlgebraOfGraphics.Layer)
    spec.visual === nothing || throw(ArgumentError("Attach one regression visual to a regmark declaration."))
    return RegressionLayer(spec.layer, spec.mark, visual)
end
Base.:*(spec::RegressionLayer, ::Union{RegMark,SigMark}) = throw(ArgumentError("A layer may contain only one statistical declaration."))
Base.:*(spec::StatisticalLayer, ::RegMark) = throw(ArgumentError("Do not combine sigmark and regmark on one layer."))

function _regression_input(spec::RegressionLayer)
    spec.layer.transformation === identity || throw(ArgumentError("Place regmark after plain data/mapping, without data-changing transformations."))
    spec.layer.data isa AlgebraOfGraphics.Columns || throw(ArgumentError("regmark requires a long-form table supplied through data(table)."))
    mapped = _mapped_columns(spec.layer)
    haskey(mapped.named, :dodge) && throw(ArgumentError("Regression does not infer a fit from dodge; express group effects in the formula."))
    return DataFrame(spec.layer.data.columns), mapped
end

function _regression_analysis(spec::RegressionLayer, options)
    table, mapped = _regression_input(spec)
    scope = get(options, :fit_scope, :panel)
    scope in (:panel, :all) || throw(ArgumentError("fit_scope must be :panel or :all."))
    partitions = scope == :all ? (;) : mapped.partitions
    panel_keys, panel_rows = _partition_indices(partitions, nrow(table))
    stored = get(options, :result, nothing)
    settings = Base.structdiff(options, (; fit_scope=nothing, result=nothing))
    if stored !== nothing
        !isempty(settings) && @warn "Explicit regression result takes precedence; fitting options are ignored."
        settings = (; dropmissing=get(settings, :dropmissing, true))
    end
    if !isempty(partitions)
        stored === nothing || stored isa AnalysisCollection || throw(ArgumentError("Panel fits require an AnalysisCollection."))
        stored === nothing || Set(stored.keys) == Set(panel_keys) || throw(ArgumentError("Model partitions do not match the mapped panels."))
    else
        stored isa AnalysisCollection && throw(ArgumentError("A global fit requires one RegressionResult, not a collection."))
    end
    results = AbstractStatResult[]
    for (key, rows) in zip(panel_keys, panel_rows)
        local_settings = settings
        for option in (:weights, :offset)
            value = get(settings, option, nothing)
            value isa AbstractVector || continue
            length(value) == nrow(table) || throw(ArgumentError("$option does not match the full table."))
            local_settings = merge(local_settings, NamedTuple{(option,)}((value[rows],)))
        end
        result = compute_regression(table[rows, :], spec.mark.formula; local_settings...,
            result=stored isa AnalysisCollection ? stored[key] : stored)
        if stored === nothing
            result = RegressionResult(result.model, result.formula, result.backend, result.coefficients,
                result.data, rows[result.rows], merge(result.metadata, (;
                    local_rows=result.rows, partition=key, fit_scope=scope,
                    dropped_rows=rows[result.metadata.dropped_rows])))
        end
        push!(results, result)
    end
    stored !== nothing && return stored
    return isempty(partitions) ? only(results) : AnalysisCollection(panel_keys, results;
        metadata=(; fit_scope=scope, adjust_scope=:none, roles=keys(partitions)))
end

"""
    analysis(spec::RegressionLayer)

Fit a lazy regmark declaration and return its regression results without drawing.
Formula columns, not visual colors, determine the statistical model. By default,
facet mappings produce an AnalysisCollection of independent panel fits; set
`fit_scope=:all` in regmark to fit one shared model. Coefficient tables retain
unadjusted p-values, explicit inference scales, and row provenance.

# Arguments
- `spec`: `data(table) * mapping(...) * regmark(formula; kwargs...)` before visual.

# Returns
A RegressionResult or AnalysisCollection. Explicit compatible results are reused.

# Example
```julia
result = data(table) * mapping(:x, :y; col=:site) *
    regmark(@formula(y ~ x)) |> analysis
```
"""
function analysis(spec::RegressionLayer)
    spec.visual === nothing || throw(ArgumentError("Call analysis before attaching visual."))
    return _regression_analysis(spec, spec.mark.options)
end

function _plain_regression_selector(selector)
    selector isa Symbol && return selector
    selector isa Pair && last(selector) isa AbstractString && return _plain_regression_selector(first(selector))
    throw(ArgumentError("Regression plotting requires plain column selectors (optional labels are allowed); express transformations in the model formula."))
end

function _regression_drawable(spec::RegressionLayer)
    spec.visual === nothing && throw(ArgumentError("Attach visual(SRegression), or use analysis for exploration."))
    _regression_input(spec)
    length(spec.layer.positional) == 2 || throw(ArgumentError("Regression drawing needs mapping(:predictor, :response)."))
    predictor, response = _plain_regression_selector.(spec.layer.positional)
    spec.mark.formula.lhs isa StatsModels.Term && spec.mark.formula.lhs.sym == response ||
        throw(ArgumentError("Regression drawing requires a plain formula response matching the mapped response."))
    color_column = haskey(spec.layer.named, :color) ? _plain_regression_selector(spec.layer.named[:color]) : nothing
    panel_columns = (; (role => _plain_regression_selector(spec.layer.named[role])
        for role in (:row, :col, :layout) if haskey(spec.layer.named, role))...)
    for role in keys(spec.layer.named)
        role in (:row, :col, :layout, :color) || throw(ArgumentError("Regression drawing currently supports facet and categorical color mappings only."))
    end
    bridge = AlgebraOfGraphics.Layer(transformation=function(input)
        input.plottype <: SRegression || throw(ArgumentError("regmark drawing requires visual(SRegression)."))
        attributes = copy(input.attributes)
        overrides = (; (key => attributes[key] for key in REGRESSION_OPTIONS if haskey(attributes, key))...)
        conflicts = [key for key in keys(overrides) if haskey(spec.mark.options, key) && !isequal(overrides[key], spec.mark.options[key])]
        isempty(conflicts) || @warn "Regression visual options override regmark settings for: $(join(conflicts, ", "))."
        options = merge(spec.mark.options, overrides)
        if get(options, :result, nothing) === nothing && get(spec.mark.options, :result, nothing) !== nothing
            options = merge(options, (; result=spec.mark.options.result))
        end
        models = _regression_analysis(spec, options)
        for key in REGRESSION_OPTIONS
            haskey(attributes, key) && delete!(attributes, key)
        end
        AlgebraOfGraphics.set!(attributes, :regression_models, models)
        AlgebraOfGraphics.set!(attributes, :regression_predictor, predictor)
        AlgebraOfGraphics.set!(attributes, :regression_color_column, color_column)
        AlgebraOfGraphics.set!(attributes, :regression_panel_columns, panel_columns)
        AlgebraOfGraphics.set!(attributes, :regression_annotated, Set{Any}())
        return AlgebraOfGraphics.ProcessedLayer(input; attributes)
    end)
    table = DataFrame(spec.layer.data.columns)
    rows = AlgebraOfGraphics.mapping(regression_row=AlgebraOfGraphics.direct(collect(1:nrow(table))) => AlgebraOfGraphics.verbatim)
    return spec.layer * rows * spec.visual * bridge
end

AlgebraOfGraphics.draw(spec::RegressionLayer; kwargs...) = AlgebraOfGraphics.draw(_regression_drawable(spec); kwargs...)
AlgebraOfGraphics.draw!(figure, spec::RegressionLayer; kwargs...) = AlgebraOfGraphics.draw!(figure, _regression_drawable(spec); kwargs...)
