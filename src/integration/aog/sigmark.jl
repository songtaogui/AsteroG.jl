"""
    SigMark(; kwargs...)

Lazy statistical configuration attached to an AlgebraOfGraphics mapping. A
`SigMark` contains analysis keywords but does not inspect data or execute a test.
Use `sigmark(; kwargs...)` to construct one and `analysis` to consume a complete
`data(...) * mapping(...) * sigmark(...)` expression.
"""
struct SigMark
    options::NamedTuple
end

SigMark(; kwargs...) = SigMark(_analysis_kwargs((; kwargs...)))

"""
    StatisticalLayer

An AoG data/mapping expression carrying a lazy `SigMark` configuration. The
layer is intentionally not a drawable by itself: call `analysis(layer)` to
compute a result, or multiply it by `visual(...)` and draw it. Statistical
attributes supplied by the downstream AsteroG visual take precedence over the
SigMark configuration with a warning; an explicit `result` has highest priority.
"""
struct StatisticalLayer <: AlgebraOfGraphics.AbstractAlgebraic
    layer::AlgebraOfGraphics.Layer
    mark::SigMark
end

"""
    sigmark(; kwargs...) -> SigMark

Create a lazy statistical declaration for an AlgebraOfGraphics pipeline.
`sigmark` stores the same statistical keywords accepted by `compute_stats` and
statistical AsteroG recipes, including `test`, `posthoc`, `comparisons`,
`adjust`, `siglevel`, `conflevel`, `alternative`, `null`, `paired`, `id`,
`order`, `reference`, `test_options`, `dropmissing`, and `result`.

The declaration does not run a test and does not create brackets, labels, or
other graphical elements. Consume it with `analysis`, or attach an AsteroG
statistical visual. Downstream visual statistical keywords override matching
SigMark values with a warning; `result` overrides all inferential settings.

# Keyword Arguments
- `test=:auto`: Primary test identifier or registered alias. Two independent
  numerical groups default to Welch's t-test; multiple groups to Welch ANOVA.
- `posthoc=nothing`: Follow-up method, such as `:tukey`, `:tamhane`, or
  `:dunn_bonferroni`. Requires a compatible primary test.
- `comparisons=nothing`: `:pairwise`, `:adjacent`, `:reference`, or explicit
  group-key pairs. Multiple groups with an elementary two-sample test require
  an explicit family. Adjacent comparisons require an explicit order.
- `reference=nothing`: Reference group for `comparisons=:reference`; defaults
  to the first group in the resolved order.
- `adjust=:auto`: Multiplicity correction; `:holm` for multiple elementary
  comparisons, `:none` for one, or the selected post-hoc method's correction.
- `siglevel=0.05`, `conflevel=0.95`: Rejection threshold and individual CI level.
- `alternative=:two_sided`: `:less` and `:greater` for supporting tests.
- `null=nothing`: Reference for a one-sample test; group differences default
  to zero. A single sample without a reference runs no implicit test.
- `paired=false`, `id=nothing`: Match observations by subject identity, never
  row position. Identity can alternatively be mapped with `id=:subject`.
- `order=nothing`: Complete group ordering; required for trend tests and adjacent
  comparisons unless groups are ordered categorical values. Graphical sorting
  does not establish an experimental order.
- `test_options=(;)`: Backend-specific options as a named tuple.
- `dropmissing=true`: Remove missing required inputs; `false` rejects them.
  This preprocessing setting is retained when using a precomputed result.
- `result=nothing`: Reuse explicit compatible inference rather than computing
  a new test. Other inferential controls are ignored with a warning.
- `compare=:groups`: With dodge, compare category groups within each dodge level;
  `:dodge` compares dodge levels within each category. `within=automatic` selects
  the complementary conditioning role; explicit roles must agree.

Facet mappings produce a keyed AnalysisCollection. Single-sample categorical
color mappings also partition inference; grouped-sample color mappings only style
the plot. Multiplicity correction is within each family, never across facets.
AoG sample comparisons default to sorted comparison keys (ordered categorical
levels are retained), independently of color or panel rendering order. Set
`order` explicitly to choose a different inferential direction. This does not
reorder graphical scales; direct vector analysis retains first-appearance order.

# Returns
A lazy `SigMark`. Multiplication with an AoG layer creates a `StatisticalLayer`.
No backend is executed until an analysis or statistical visual consumes it.

# Example
```julia
spec = data(table) * mapping(:group, :value) *
    sigmark(test=:wttest, comparisons=:reference, reference="Control")
result = analysis(spec)
```
"""
sigmark(; kwargs...) = SigMark(; kwargs...)

Base.:*(layer::AlgebraOfGraphics.Layer, mark::SigMark) = StatisticalLayer(layer, mark)
Base.:*(spec::StatisticalLayer, layer::AlgebraOfGraphics.Layer) = StatisticalLayer(spec.layer * layer, spec.mark)
Base.:*(spec::StatisticalLayer, mark::SigMark) = throw(ArgumentError("Only one sigmark declaration may be attached to an AoG layer."))

function _analysis_mapping(spec::StatisticalLayer)
    mapped = _mapped_columns(spec.layer)
    length(mapped.positional) in (1, 2) || throw(ArgumentError("sigmark requires one response mapping or a group and response mapping."))
    groups = length(mapped.positional) == 1 ? nothing : first(mapped.positional)
    values = last(mapped.positional)
    partitions = mapped.partitions
    if groups === nothing && :color in mapped.primary
        partitions = merge(partitions, (; color=mapped.named[:color]))
    end
    return groups, values, get(mapped.named, :id, nothing), get(mapped.named, :dodge, nothing), partitions
end

function _analysis_kwargs(options)
    allowed = (:test, :posthoc, :comparisons, :adjust, :siglevel, :conflevel,
        :alternative, :null, :paired, :id, :order, :reference, :test_options,
        :dropmissing, :result, :compare, :within)
    unknown = setdiff(collect(keys(options)), collect(allowed))
    isempty(unknown) || throw(ArgumentError("Unsupported sigmark keyword(s): $(join(string.(unknown), ", "))."))
    return options
end

"""
    analysis(spec::StatisticalLayer)

Consume a lazy AoG `sigmark` declaration. Mapping transformations are evaluated
before synchronized missing-value handling, and the resulting vectors use the
same `compute_stats` pipeline as direct vector and DataFrame calls.

# Arguments
- `spec::StatisticalLayer`: `data(table) * mapping(:group, :response) *
  sigmark(...)`, or a single `mapping(:response)` for one-sample inference.
  With `test=:pearson`, `:spearman`, or a registered correlation adapter, the two
  positional columns instead represent aligned x-y measurements. Facets still
  partition analyses; color does not silently define separate correlations.

# Behavior
Facet mappings produce an `AnalysisCollection` keyed by panel identity. Within
each panel, `compare=:groups` conditions on dodge, while `compare=:dodge`
conditions on the category axis. A color mapping partitions single-sample
analyses, but is only a style mapping for grouped sample recipes. Corrections
are applied separately within each comparison family, not across panels.
Wide, pregrouped, and ambiguous graphical `group` mappings are rejected.
Do not attach data-changing AoG transformations before calling `analysis`.

# Returns
An `AnalysisResult`, `ConditionalResult`, or faceted `AnalysisCollection`, with
formatted REPL summaries and retained backend objects.
An explicitly supplied non-`nothing` `result` is reused without rerunning a test.

# Example
```julia
result = data(table) * mapping(:group, :value) *
    sigmark(posthoc=:tamhane) |> analysis
```
"""
function analysis(spec::StatisticalLayer)
    spec.layer.transformation === identity || throw(ArgumentError("Call analysis on data * mapping * sigmark before attaching visual or other AoG transformations."))
    supplied = get(spec.mark.options, :result, nothing)
    (_correlation_method(get(spec.mark.options, :test, nothing)) || supplied isa CorrelationResult ||
        supplied isa AnalysisCollection && all(result -> result isa CorrelationResult, supplied.results)) && return _correlation_analysis(spec)
    groups, values, mapped_id, dodge, partitions = _analysis_mapping(spec)
    options = _analysis_kwargs(spec.mark.options)
    haskey(options, :id) && mapped_id !== nothing && throw(ArgumentError("Specify subject identity either as mapping id=:column or sigmark(id=...)."))
    options = mapped_id === nothing ? options : merge(options, (; id=mapped_id))
    return _analyze_partitioned_samples(groups, values, partitions; dodge, options...)
end

function _sigmark_transform(mark::SigMark)
    return function (input::AlgebraOfGraphics.ProcessedLayer)
        applicable(statistical_spec, input.plottype) || throw(ArgumentError("sigmark requires an AsteroG statistical visual for drawing; use analysis(spec) for exploration."))
        named = copy(input.named)
        attrs = merge(AlgebraOfGraphics.NamedArguments((__asterog_sigmark=mark.options,)),
            AlgebraOfGraphics.NamedArguments(mark.options))
        AlgebraOfGraphics.ProcessedLayer(input; named, attributes=merge(attrs, input.attributes))
    end
end

function _resolve_sigmark_transform(mark::SigMark)
    return function (input::AlgebraOfGraphics.ProcessedLayer)
        options = get(input.attributes, :__asterog_sigmark, nothing)
        options === nothing && return input
        attrs = copy(input.attributes)
        delete!(attrs, :__asterog_sigmark)
        stats_keys = (:test, :posthoc, :comparisons, :adjust, :siglevel, :conflevel,
            :alternative, :null, :paired, :id, :order, :reference, :test_options,
            :dropmissing, :result, :compare, :within)
        conflicts = Symbol[]
        for key in stats_keys
            haskey(options, key) && haskey(attrs, key) && !isequal(options[key], attrs[key]) && push!(conflicts, key)
        end
        isempty(conflicts) || @warn "Statistical visual keywords override sigmark settings for: $(join(string.(conflicts), ", "))."
        result = get(attrs, :result, nothing)
        if result === nothing && get(options, :result, nothing) !== nothing
            result = options.result
            attrs[:result] = result
        end
        if result !== nothing
            ignored = filter(key -> !(key in (:result, :dropmissing, :compare, :within)) && haskey(attrs, key) && attrs[key] !== nothing, stats_keys)
            isempty(ignored) || @warn "Explicit result takes precedence; statistical settings are ignored: $(join(string.(ignored), ", "))."
            for key in stats_keys
                key in (:result, :dropmissing, :compare, :within) || (haskey(attrs, key) && delete!(attrs, key))
            end
        end
        return AlgebraOfGraphics.ProcessedLayer(input; attributes=attrs)
    end
end

function _drawable_layer(spec::StatisticalLayer)
    visual = spec.layer
    with_mark = AlgebraOfGraphics.Layer(transformation=_sigmark_transform(spec.mark))
    resolved = visual * with_mark
    return resolved * AlgebraOfGraphics.Layer(transformation=_resolve_sigmark_transform(spec.mark))
end

function AlgebraOfGraphics.draw(spec::StatisticalLayer; kwargs...)
    return AlgebraOfGraphics.draw(_drawable_layer(spec); kwargs...)
end

function AlgebraOfGraphics.draw!(figure, spec::StatisticalLayer; kwargs...)
    return AlgebraOfGraphics.draw!(figure, _drawable_layer(spec); kwargs...)
end
