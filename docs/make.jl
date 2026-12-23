using Documenter
using DocumenterVitepress
using AsteroG
using CairoMakie
using DataFrames
using Statistics
using SwarmMakie

get!(ENV, "DATADEPS_ALWAYS_ACCEPT", "true")

html_validation = get(ENV, "ASTEROG_DOCS_HTML", "false") == "true"
markdown_only = get(ENV, "ASTEROG_DOCS_MARKDOWN_ONLY", "false") == "true"
repository = get(ENV, "ASTEROG_DOCS_REPO", "github.com/songtaogui/AsteroG.jl")
documentation_format = html_validation ? Documenter.HTML(prettyurls=false) :
    DocumenterVitepress.MarkdownVitepress(repo=repository, devbranch="main", devurl="dev",
        description="Composable statistical graphics with Makie and AlgebraOfGraphics.",
        build_vitepress=!markdown_only)

makedocs(
    sitename="AsteroG",
    modules=[AsteroG],
    remotes=nothing,
    build=get(ENV, "ASTEROG_DOCS_BUILD", joinpath(@__DIR__, "build")),
    format=documentation_format,
    pages=[
        "Home" => "index.md",
        "Start here" => [
            "Quick start: Palmer penguins" => "man/getstarted.md",
            "Why AsteroG?" => "man/motivation.md",
            "Features and gallery" => "man/gallery.md",
        ],
        "Statistical foundations" => [
            "Statistical semantics" => "man/statistics.md",
            "Missing observations" => "man/missing.md",
        ],
        "Recipe catalog" => [
            "Samples and annotations" => "man/samples.md",
            "Boxplots" => "recipes/sboxplot.md",
            "Violins" => "recipes/sviolin.md",
            "Beeswarms" => "recipes/sbeeswarm.md",
            "Bars and swarms" => "recipes/sbarswarm.md",
            "Mean bars" => "recipes/sbarplot.md",
            "Mean intervals" => "recipes/serrorbar.md",
            "Rainclouds" => "recipes/srainclouds.md",
            "Statistical heatmaps" => "recipes/sheatmap.md",
            "Component proportions" => "recipes/sproportion.md",
            "Contingency flows" => "recipes/ssankey.md",
            "Statistical bubbles" => "recipes/sbubble.md",
            "Bubbles with AoG" => "man/bubbles.md",
            "Rank shift" => "man/rankshift.md",
            "Drawing components" => "man/components.md",
        ],
        "Composition and appearance" => [
            "AlgebraOfGraphics workflows" => "man/aog.md",
            "Themes and appearance" => "man/themes.md",
        ],
        "Build your own recipes" => [
            "Extension architecture" => "dev/architecture.md",
            "A sample recipe with AoG" => "dev/sample_recipe.md",
            "Statistical recipes: SBubble" => "dev/statistical_recipe.md",
            "Composite templates: rank shift" => "dev/composite_recipe.md",
        ],
        "API" => "lib/public.md",
    ],
    checkdocs=:exports,
    warnonly=false,
)

if !html_validation && !markdown_only && get(ENV, "ASTEROG_DOCS_DEPLOY", "false") == "true"
    DocumenterVitepress.deploydocs(; repo=repository, target=joinpath(@__DIR__, "build"),
        branch="gh-pages", devbranch="main", push_preview=false)
end
