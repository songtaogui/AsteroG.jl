"""
    theme_asterog(; kwargs...) -> Makie.Theme

Construct AsteroG's classic-style theme: white figure and axis backgrounds, black
text and axis lines, no major or minor grid, visible major ticks, bottom and left
spines, and frameless legends. Colors assigned to data are not changed.
Keyword arguments override theme entries, including nested `Axis` settings.

Loading AsteroG applies this theme with `Makie.update_theme!` to the session's
defaults for newly created figures, including ordinary Makie and AoG plots.
Existing figures are unchanged. Apply another theme after loading AsteroG to
override these defaults, or call `Makie.set_theme!()` to restore Makie's defaults.
Use `Makie.with_theme` for a temporary override without changing later figures.
Rank-shift templates place the left panel's primary spine on its right side so
both category axes face the connection panel.

```julia
using AsteroG, CairoMakie
set_theme!(theme_asterog(fontsize=18, Axis=(xticklabelsize=14,)))
with_theme(theme_asterog(Axis=(ygridvisible=true,))) do
    scatter(1:3, [2, 1, 4])
end
```
"""
function theme_asterog(; kwargs...)
    defaults = Makie.Theme(
        backgroundcolor=:white,
        textcolor=:black,
        Axis=(
            backgroundcolor=:white,
            xgridvisible=false, ygridvisible=false,
            xminorgridvisible=false, yminorgridvisible=false,
            leftspinevisible=true, rightspinevisible=false,
            bottomspinevisible=true, topspinevisible=false,
            leftspinecolor=:black, rightspinecolor=:black,
            bottomspinecolor=:black, topspinecolor=:black,
            xticksvisible=true, yticksvisible=true,
            xminorticksvisible=false, yminorticksvisible=false,
            xtickcolor=:black, ytickcolor=:black,
        ),
        Legend=(framevisible=false,),
    )
    return merge(Makie.Theme(; kwargs...), defaults)
end

function __init__()
    Makie.update_theme!(theme_asterog())
end
