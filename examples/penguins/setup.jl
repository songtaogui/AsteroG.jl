using Pkg

Pkg.activate(@__DIR__)
workspace = normpath(joinpath(@__DIR__, "..", "..", ".."))
Pkg.develop([
    PackageSpec(path=joinpath(workspace, "AoGRecipeUtil")),
    PackageSpec(path=joinpath(workspace, "HypothesisTestsExtra")),
    PackageSpec(path=joinpath(workspace, "AsteroG")),
])
Pkg.add(["PalmerPenguins", "DataFrames", "CairoMakie", "AlgebraOfGraphics", "SwarmMakie", "CSV"])
Pkg.instantiate()
