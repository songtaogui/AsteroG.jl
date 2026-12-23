# Themes and appearance

AsteroG uses a classic-style presentation inspired by ggplot2's `theme_classic`:
white backgrounds, black text and axis lines, no major or minor grids, visible
major ticks, bottom and left spines, and frameless legends. Data colors remain
independent of the theme. This is a Makie theme, not a pixel-for-pixel ggplot2 replica.

## Defaults and their scope

`using AsteroG` applies `theme_asterog()` with `Makie.update_theme!` once when the
module loads. The theme affects **new figures throughout the Julia session**,
including native Makie and AoG plots, not just AsteroG recipes. It does not restyle
existing figures. Unrelated theme settings are retained, but the classic settings
listed above replace previous values. Apply your preferred theme **after** loading
AsteroG if you do not want those defaults.

Rank shift uses inward-facing category axes: its left panel shows the right spine,
and its right panel shows the left spine. The middle panel has no decorations.
See [Rank shift](rankshift.md) for label placement and spacing options.

## Customize one figure

Axis keywords take precedence over defaults. In AoG, pass them to `draw`:

```julia
draw(chart; axis=(ygridvisible=true, topspinevisible=true))
```

For native recipes, use `axis=(...)` on the nonmutating plotting call, or set
attributes on the returned axis. For a temporary theme, use `with_theme`:

```@example themes
using AsteroG, CairoMakie, DataFrames, PalmerPenguins
penguins = DataFrame(PalmerPenguins.load())
mass = dropmissing(penguins, [:species, :body_mass_g])
species = unique(mass.species)
figure = with_theme(theme_asterog(fontsize=17, Axis=(ygridvisible=true,))) do
    figure, axis, plot = sboxplot(mass.species, mass.body_mass_g;
        test=:tamhane, marks=:cld, color=:teal,
        axis=(xticks=(1:length(species), species), ylabel="Body mass (g)",
            title="Classic styling with an optional response grid"),
        figure=(size=(780, 460),))
    figure
end
save("theme_override.svg", figure)
nothing # hide
```

![A temporary theme override retains the classic spines and adds a response grid](theme_override.svg)

After the block returns, the prior session theme is restored. Theme changes affect
presentation only; they do not change observations, comparison families, or tests.

## Set or restore session defaults

```julia
set_theme!(theme_asterog(fontsize=18))
set_theme!(theme_asterog(Axis=(xticklabelsize=14,)))
```

Each call sets a fresh theme; nested overrides retain unspecified classic settings.
Use `update_theme!(Axis=(ygridvisible=true,))` to change only selected settings in
the active theme. Restore Makie's own defaults with `set_theme!()`, or choose another
Makie theme with `set_theme!(theme_minimal())`. These calls affect subsequent figures.
