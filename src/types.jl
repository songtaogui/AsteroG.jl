# src/types.jl

import Base: show

"""
    SigDisplayType

Enum specifying the visual representation of significance.
- `Bracket`: Lines connecting comparison pairs with stars/p-values.
- `CLD`: Compact Letter Display (e.g., 'a', 'b', 'ab') for post-hoc grouping.
- `AnnotationOnly`: Overall test result displayed as text (e.g., in a plot corner).
- `Cell`: Cell-level annotations for contingency post-hoc results.
"""
@enum SigDisplayType begin
    Bracket
    CLD
    AnnotationOnly
    Cell
end

"""
    Bracket

`SigDisplayType` value selecting legacy pairwise brackets with significance labels.
Use `SigMarkSpec(display_type=Bracket)` with a compatible pairwise analysis. For
recipe-first plots, the corresponding attribute is `marks=:bracket`; the enum is
not a test method and does not choose a multiplicity correction.
"""
Bracket

"""
    CLD

`SigDisplayType` value selecting a legacy compact letter display. Shared letters
represent nonrejected pairwise comparisons, not evidence of equivalence. Use it in
`SigMarkSpec(display_type=CLD)`; recipe-first sample plots instead accept
`marks=:cld`, while cell proportions require a `cld=true` analysis.
"""
CLD

"""
    AnnotationOnly

`SigDisplayType` value selecting legacy text-only result annotations rather than
pairwise brackets. Use `SigMarkSpec(display_type=AnnotationOnly, scope=:overall)`
when an omnibus analysis is intended. Selecting a text style alone does not change
the statistical scope or justify a test for the experimental design.
"""
AnnotationOnly

"""
    Cell

`SigDisplayType` value selecting cell-level annotations in the legacy contingency
workflow. It describes presentation, not a data table or test specification.
For new code, prefer `test` and `cld` keywords with `sheatmap`, `sbubble`, or other
cell recipes, which retain keyed results and raw-count validation.
"""
Cell

"""
    SigMarkSpec(; kwargs...)

Legacy significance configuration used by `get_stats` and `dispatch_test`.
`compare` selects a mapping role; `groupby` conditions analyses; `mu` requests a
one-sample reference. `method`, `scope`, `alpha`, `correction`, and `posthoc`
configure dispatch. `display_type` selects `Bracket`, `CLD`, `AnnotationOnly`, or
`Cell`; `show_ns`, `offset`, `label_size`, `line_width`, and `color` style marks.

This interface does not forward arbitrary backend keywords or infer pairing.
The current contingency adapters count records rather than forwarding `freq_col`.
Prefer `test` keywords with recipe-first functions for new code.
"""
Base.@kwdef struct SigMarkSpec
    compare::Symbol = :x
    groupby::Union{Symbol, Vector{Symbol}, Nothing} = nothing
    mu::Union{Float64, Nothing} = nothing
    method::Symbol = :auto
    alpha::Float64 = 0.05
    scope::Symbol = :pairwise
    display_type::SigDisplayType = Bracket
    correction::Symbol = :none
    posthoc::Union{Symbol, Nothing} = nothing
    offset::Float64 = 0.05
    label_size::Int = 12
    show_ns::Bool = true
    freq_col::Union{Symbol, Nothing} = nothing
    strict::Bool = false
    line_width::Float64 = 1.5
    color::Union{Symbol, String, Tuple} = :black
    overall_align::Symbol = :left   # :left | :center | :right
end



"""
    StatResult(; test_name="Undef", pvalue=NaN, annotations=...,
               comparison_pairs=nothing, extra=Dict(), cell_payload=nothing)

Legacy inference container with scalar or vector p-values, annotation dictionaries,
optional comparison pairs, extra backend metadata, and optional cell payload.
The keyword constructor normalizes p-values to Float64 and `:stars` to strings.
The default represents unavailable data, not a nonsignificant finding. This is
distinct from recipe-first `AbstractStatResult` wrappers and `StatisticalResults`.
"""
struct StatResult
    test_name::String
    pvalue::Union{Float64, Vector{Float64}}
    annotations::Dict{Symbol, Any}
    comparison_pairs::Union{Vector{Tuple{Any, Any}}, Nothing}
    extra::Dict{Symbol, Any}
    cell_payload::Union{DataFrame, Nothing}
end

function StatResult(;
    test_name = "Undef",
    pvalue = NaN,
    annotations = Dict{Symbol, Any}(:stars => String["N/A"], :label => "No Data"),
    comparison_pairs = nothing,
    extra = Dict{Symbol, Any}(),
    cell_payload = nothing
)
    # Normalize pvalue contract: scalar or Vector{Float64}.
    pnorm = if pvalue isa AbstractVector
        Float64.(collect(pvalue))
    else
        Float64(pvalue)
    end

    # Normalize annotation contract: :stars should always be Vector{String}.
    anns = Dict{Symbol, Any}(annotations)
    stars_raw = get(anns, :stars, String[])
    if stars_raw isa AbstractVector
        anns[:stars] = string.(collect(stars_raw))
    else
        anns[:stars] = String[string(stars_raw)]
    end

    return StatResult(test_name, pnorm, anns, comparison_pairs, Dict{Symbol, Any}(extra), cell_payload)
end

"""
    GeometryData(x, y, labels, geom_type, segments, extra)

Legacy annotation geometry carrying x/y positions, labels, a geometry symbol,
optional line segments, and extra layout metadata. Coordinates and labels are
prepared from a legacy `StatResult` before conversion to AoG layers. New recipes
use `GroupAnchors`/`MarkGeometry` or `CellAnchors` instead. This container does not
validate a statistical design or compute p-values.
"""
struct GeometryData
    x::Vector{Float64}
    y::Vector{Float64}
    labels::Vector{String}
    geom_type::Symbol
    segments::Union{Nothing, Vector{Vector{Point2f}}}
    extra::Dict{Symbol, Any}
end

# Compact, user-facing display in REPL
function show(io::IO, spec::SigMarkSpec)
    print(io, "SigMarkSpec(")
    print(io, "compare=", spec.compare)
    print(io, ", groupby=", spec.groupby)
    print(io, ", mu=", spec.mu)
    print(io, ", method=", spec.method)
    print(io, ", alpha=", spec.alpha)
    print(io, ", scope=", spec.scope)
    print(io, ", display_type=", spec.display_type)
    print(io, ", correction=", spec.correction)
    print(io, ", posthoc=", spec.posthoc)
    print(io, ", offset=", spec.offset)
    print(io, ", label_size=", spec.label_size)
    print(io, ", show_ns=", spec.show_ns)
    print(io, ", freq_col=", spec.freq_col)
    print(io, ", strict=", spec.strict)
    print(io, ", line_width=", spec.line_width)
    print(io, ", color=", spec.color)
    print(io, ", overall_align=", spec.overall_align)
    print(io, ")")
end

# Pretty text/plain display (used by REPL)
function show(io::IO, ::MIME"text/plain", spec::SigMarkSpec)
    println(io, "SigMarkSpec")
    println(io, "  compare       : ", spec.compare)
    println(io, "  groupby       : ", spec.groupby)
    println(io, "  mu            : ", spec.mu)
    println(io, "  method        : ", spec.method)
    println(io, "  alpha         : ", spec.alpha)
    println(io, "  scope         : ", spec.scope)
    println(io, "  display_type  : ", spec.display_type)
    println(io, "  correction    : ", spec.correction)
    println(io, "  posthoc       : ", spec.posthoc)
    println(io, "  offset        : ", spec.offset)
    println(io, "  label_size    : ", spec.label_size)
    println(io, "  show_ns       : ", spec.show_ns)
    println(io, "  freq_col      : ", spec.freq_col)
    println(io, "  strict        : ", spec.strict)
    println(io, "  line_width    : ", spec.line_width)
    print(io,   "  color         : ", spec.color)
    print(io,   "  overall_align : ", spec.overall_align)

end

function show(io::IO, res::StatResult)
    np = res.pvalue isa AbstractVector ? length(res.pvalue) : 1
    npairs = isnothing(res.comparison_pairs) ? 0 : length(res.comparison_pairs)
    has_cell = !isnothing(res.cell_payload)

    print(io, "StatResult(")
    print(io, "test_name=\"", res.test_name, "\"")
    print(io, ", pvalue=", res.pvalue)
    print(io, ", stars=", get(res.annotations, :stars, String[]))
    print(io, ", n_pairs=", npairs)
    print(io, ", n_pvalues=", np)
    print(io, ", cell_payload=", has_cell ? "yes" : "no")
    print(io, ")")
end

function show(io::IO, ::MIME"text/plain", res::StatResult)
    np = res.pvalue isa AbstractVector ? length(res.pvalue) : 1
    npairs = isnothing(res.comparison_pairs) ? 0 : length(res.comparison_pairs)

    println(io, "StatResult")
    println(io, "  test_name    : ", res.test_name)
    println(io, "  pvalue       : ", res.pvalue)
    println(io, "  stars        : ", get(res.annotations, :stars, String[]))
    println(io, "  n_pairs      : ", npairs)
    println(io, "  n_pvalues    : ", np)
    println(io, "  extra_keys   : ", collect(keys(res.extra)))
    if isnothing(res.cell_payload)
        print(io, "  cell_payload : nothing")
    else
        print(io, "  cell_payload : DataFrame(", nrow(res.cell_payload), "×", ncol(res.cell_payload), ")")
    end
end

function show(io::IO, geo::GeometryData)
    nseg = isnothing(geo.segments) ? 0 : length(geo.segments)
    print(io, "GeometryData(")
    print(io, "geom_type=", geo.geom_type)
    print(io, ", n_points=", length(geo.x))
    print(io, ", n_labels=", length(geo.labels))
    print(io, ", n_segments=", nseg)
    print(io, ")")
end

function show(io::IO, ::MIME"text/plain", geo::GeometryData)
    nseg = isnothing(geo.segments) ? 0 : length(geo.segments)
    println(io, "GeometryData")
    println(io, "  geom_type  : ", geo.geom_type)
    println(io, "  n_points   : ", length(geo.x))
    println(io, "  n_labels   : ", length(geo.labels))
    println(io, "  n_segments : ", nseg)
    print(io,   "  extra_keys : ", collect(keys(geo.extra)))
end
