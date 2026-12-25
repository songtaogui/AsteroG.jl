using Documenter
using DocumenterVitepress
using AsteroG
using CairoMakie
using DataFrames
using Statistics

CairoMakie.activate!()
set_theme!(theme_asterog())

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
    pages=include("pages.jl"),
    checkdocs=:exports,
    warnonly=false,
)

if !html_validation && !markdown_only && get(ENV, "ASTEROG_DOCS_DEPLOY", "false") == "true"
    DocumenterVitepress.deploydocs(; repo=repository, target=joinpath(@__DIR__, "build"),
        branch="gh-pages", devbranch="main", push_preview=false)
end
