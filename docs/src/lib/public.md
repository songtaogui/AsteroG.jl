# API reference

The reference below is generated from source docstrings, including mutating plotting
functions and developer hooks. The user guide explains workflow choices; these
entries describe callable contracts and returned objects.

```@autodocs
Modules = [AsteroG, AsteroG.Presets]
Order = [:module, :type, :function, :constant]
Private = false
```

## Presentation presets

These names are accessed through the exported `Presets` module rather than imported
into the top-level namespace. They construct configurations, not computed results.

```@docs
AsteroG.Presets.nature
AsteroG.Presets.clinical
AsteroG.Presets.biostatistics
```

## [Makie.Linestyle](@id Makie.Linestyle)

Inherited native attributes reference this Makie type; it is not an AsteroG type.
`Makie.Linestyle([0, 3, 6, 11, 16])` alternates line and gap intervals using increasing
boundaries. Prefer `linestyle=:solid`, `:dash`, or `:dot` for ordinary use.
