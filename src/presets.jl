# src/presets.jl

"""
    Presets

Named constructors for legacy `SigMarkSpec` presentation configurations:
`Presets.nature`, `Presets.clinical`, and `Presets.biostatistics`. These return
configuration objects; they do not execute tests or certify compliance with any
journal's reporting rules. Prefer explicit `test` and recipe attributes for
new recipe-first workflows. Preset names describe styling intentions, not study design.
"""
module Presets

using ..AsteroG: SigMarkSpec, SigDisplayType, Bracket, AnnotationOnly, CLD

"""
    nature(; kwargs...) -> SigMarkSpec

A preset following Nature-style formatting:
- Uses stars for significance (***, **, *).
- Pairwise comparisons with brackets.
- Standard alpha = 0.05.

Returns a legacy `SigMarkSpec` with automatic method selection and visible
nonsignificant comparisons. Additional configuration keywords are forwarded to
the constructor. This preset does not run inference or establish compliance with
a journal's submission requirements; use explicit methods for reproducible analyses.
"""
function nature(; kwargs...)
    return SigMarkSpec(;
        method = :auto,
        alpha = 0.05,
        display_type = Bracket,
        show_ns = true,
        offset = 0.05,
        label_size = 11,
        kwargs...
    )
end

"""
    clinical(; kwargs...) -> SigMarkSpec

A preset for clinical or pharmaceutical reports:
- Shows exact p-values instead of stars.
- Often uses overall annotations for omnibus tests.
- Higher vertical offset for clarity.

Returns `SigMarkSpec(method=:anova, display_type=AnnotationOnly, ...)`, not a test
result. Additional constructor keywords are forwarded. Annotation style alone does
not select an omnibus scope: request `scope=:overall` when that is the intended
analysis. Check the experimental design instead of inferring it from this preset name.
"""
function clinical(; kwargs...)
    return SigMarkSpec(;
        method = :anova,
        alpha = 0.05,
        display_type = AnnotationOnly,
        show_ns = true,
        offset = 0.1,
        label_size = 10,
        kwargs...
    )
end

"""
    biostatistics(; kwargs...) -> SigMarkSpec

A preset optimized for CLD (Compact Letter Display):
- Ideal for many-group comparisons (e.g., agricultural trials).
- Focuses on "a, b, ab" grouping.

Returns a legacy `SigMarkSpec` with pairwise scope, automatic method selection,
and hidden nonsignificant bracket labels. Additional constructor keywords are
forwarded. Shared letters indicate nonrejected comparisons, not equivalence;
preserve backend strings verbatim, including spaces. No inference runs here.
"""
function biostatistics(; kwargs...)
    return SigMarkSpec(;
        method = :auto,
        alpha = 0.05,
        display_type = CLD,
        scope = :pairwise,
        show_ns = false,
        kwargs...
    )
end

end # module Presets
