# Plotting development environment

From the repository root, initialize this environment once:

```sh
julia --startup-file=no --project=dev -e 'using Pkg; Pkg.instantiate()'
```

Start a fresh Julia process for interactive development:

```sh
JULIA_LOAD_PATH='@:@stdlib' julia --startup-file=no --project=dev
```

This environment loads the working copy of AsteroG and resolves CairoMakie and
Makie together. AsteroG itself remains independent of the rendering backend.
The restricted load path prevents accidental imports from the global environment.
Restart Julia after changing environments or dependency versions; already loaded
modules cannot be replaced by activating another project.

Run the complete test suite and the formula-regression example from the repository
root:

```sh
JULIA_LOAD_PATH='@:@stdlib' julia --startup-file=no --project=dev test/runtests.jl
JULIA_LOAD_PATH='@:@stdlib' julia --startup-file=no --project=dev examples/partitioned_regression.jl
```

The example prints per-panel tests and model coefficients, then saves comparison,
regression, and coefficient figures in a temporary directory. Set
`ASTEROG_EXAMPLE_OUTPUT` to choose an output directory. GLM and MixedModels are
included here for testing; they remain optional backends for AsteroG users.

To work on the sibling utility packages too, explicitly opt into local sources:

```julia
using Pkg
Pkg.develop([
    PackageSpec(path="../AoGRecipeUtil"),
    PackageSpec(path="../HypothesisTestsExtra"),
])
```

The paths above assume Julia was started from the AsteroG repository root.
`Pkg.develop` changes this environment's source declarations; do not commit
machine-specific paths. Keep its source declarations and manifest synchronized
with `Pkg.resolve()`. The repository ignores manifests, so each checkout resolves
its own compatible dependency versions.
