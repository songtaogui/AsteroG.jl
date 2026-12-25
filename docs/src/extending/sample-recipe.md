# A statistical sample recipe with AoG

The [contract](recipe-contract.md) tells us what a statistical recipe must promise. Let us make that concrete with a mean-and-spread body: the geometry is new, but the analysis path is not. This example provides the baseline before we switch to [cell-valued data](bubble-recipe.md).

Suppose you want to show **mean ± one sample standard deviation**, retain individual
observations for inference, and let users select colors and facets with AoG. You do
not need to write a test dispatcher, a bracket renderer, or a categorical scale.
Build the body, supply its boundaries, and declare its visual contract.

This tutorial creates `SMeanSD`, a complete example recipe you can adapt in your own
module. Its intervals describe spread; they are not confidence intervals. Follow
the code blocks in order in one session.

## 1. Declare the inputs and attributes

```@example meansd
using AsteroG, CairoMakie, AoGRecipeUtil, DataFrames, PalmerPenguins, Statistics
import Makie
import AlgebraOfGraphics as AoG

Makie.@recipe SMeanSD (category, response) begin
    statistical_attributes()...
    color = :steelblue
    spread = 1.0
    markersize = 12
end

Makie.convert_arguments(::Type{<:SMeanSD}, category::AbstractVector,
    response::AbstractVector) = (category, response)
Makie.types_for_plot_arguments(::Type{<:SMeanSD}, ::Makie.ConversionTrait) =
    Tuple{AbstractVector,AbstractVector}
nothing # hide
```

`statistical_attributes()` provides `test`, `siglevel`, `posthoc`, `dropmissing`, `result`, comparison roles, orientation,
and annotation styling. `spread` belongs to this body: multiplying it changes the
interval drawn, not the observations tested. The conversion method preserves the
original category identities for statistical preparation. The argument-type declaration
prevents premature dimension conversion of missing-containing vectors;
`prepare_statistics!` cleans them before any native body sees them. Read
`clean_color` instead of the unfiltered attribute so row-aligned styles use the same mask.

Declare the result and annotation capabilities separately from visual styling:

```@example meansd
AsteroG.statistical_spec(::Type{<:SMeanSD}) = StatisticalRecipeSpec(
    result_type=AbstractStatResult, supports=(:bracket, :cld, :overall))
nothing # hide
```

## 2. Derive the body from one shared context

```@example meansd
function Makie.plot!(plot::SMeanSD)
    prepare_statistics!(plot; groups=:category, values=:response)
    Makie.map!(plot, [:stat_context, :stat_anchors, :spread, :clean_color],
        [:body_centers, :body_means, :body_errors, :body_colors, :body_anchors]) do context, anchors, spread, color
        isfinite(spread) && spread >= 0 || throw(ArgumentError("spread must be finite and nonnegative"))
        indices = [findall(isequal(key), context.observation_keys) for key in context.labels]
        samples = [context.y[selected] for selected in indices]
        means = mean.(samples)
        errors = spread .* std.(samples)
        colors = if color isa AbstractVector
            length(color) == length(context.y) || throw(ArgumentError("Supply one color per observation"))
            map(indices) do selected
                all(isequal(color[first(selected)]), color[selected]) ||
                    throw(ArgumentError("A summarized group must have a consistent color"))
                color[first(selected)]
            end
        else
            color
        end
        limits = (minimum(means .- errors), maximum(means .+ errors))
        body_anchors = GroupAnchors(context.labels, anchors.centers, means .+ errors;
            value_limits=limits)
        (anchors.centers, means, errors, colors, body_anchors)
    end
    Makie.map!(plot, [:body_centers, :body_means, :orientation],
        [:body_x, :body_y, :body_direction]) do centers, means, orientation
        orientation == :vertical ? (centers, means, :y) : (means, centers, :x)
    end
    Makie.errorbars!(plot, plot.body_x, plot.body_y, plot.body_errors;
        direction=plot.body_direction, color=plot.body_colors, visible=plot.visible)
    Makie.scatter!(plot, plot.body_x, plot.body_y;
        color=plot.body_colors, markersize=plot.markersize, visible=plot.visible)
    draw_statmarks!(plot; anchors=:body_anchors)
    return plot
end
nothing # hide
```

There are three important decisions here:

1. **One context:** preparation owns inference and original keys. Geometry consumes
   its observations instead of performing an independent group-by.
2. **Body-specific boundaries:** annotations clear `mean + spread × SD`, not an
   assumed boxplot or sample maximum. Positions come from `stat_anchors`, including dodge.
3. **Color consistency:** AoG may supply one color per observation. A summary needs
   one color per group, so validate consistency before reducing it.

The calculation nodes preserve reactive styling. Changing `spread` moves the error
bars and their annotation anchors; changing `color` changes appearance. Neither
belongs in the upstream statistical computation.

## 3. Draw the recipe directly

```@example meansd
penguins = DataFrame(PalmerPenguins.load())
mass = dropmissing(penguins, [:species, :body_mass_g])
species = unique(mass.species)
figure, axis, plot = smeansd(mass.species, mass.body_mass_g;
    test=:welch_anova, posthoc=:tamhane, marks=:cld, color=:teal,
    axis=(xticks=(1:length(species), species), ylabel="Body mass (g)",
        title="A custom mean ± SD body"), figure=(size=(760, 440),))
original_result = statistical_results(plot; format=:raw)
Makie.update!(plot; spread=1.25)
@assert statistical_results(plot; format=:raw) === original_result
save("custom_mean_sd.svg", figure)
nothing # hide
```

![Custom penguin sample summary with statistical marks](custom_mean_sd.svg)

The displayed interval is now ±1.25 SD. The result identity check demonstrates that
this style/geometry update did not rerun the test. `statistical_results(plot)` works
because the recipe implements the shared preparation protocol.

## 4. Describe the AoG contract with AoGRecipeUtil

```@example meansd
AoGRecipeUtil.recipe_contract(::Type{<:SMeanSD}) = RecipeContract(
    inputs=(InputRole(:category; kind=:coordinate), InputRole(:response)),
    aesthetics=Dict(
        1 => :orientation => (; vertical=:x, horizontal=:y),
        2 => :orientation => (; vertical=:y, horizontal=:x),
        :color => :color,
        :dodge => :orientation => (; vertical=:dodge_x, horizontal=:dodge_y)),
    defaults=(; orientation=:vertical), partition=:panel,
    legend=Makie.Scatter, updates=(:style, :values, :length))

AoG.aesthetic_mapping(::Type{<:SMeanSD}, ::AoG.Normal, ::AoG.Normal) = recipe_aesthetics(SMeanSD)
AoG.mandatory_attributes(::Type{<:SMeanSD}) = recipe_defaults(SMeanSD)
AoG.mergeable(::Type{<:SMeanSD}, primary) = recipe_mergeable(SMeanSD)
AoG.legend_elements(::Type{<:SMeanSD}, attributes, scales::AoG.MixedArguments) =
    recipe_legend(SMeanSD, attributes, scales)

@assert validate_recipe(SMeanSD, mass.species, mass.body_mass_g)
nothing # hide
```

The contract names inputs, maps them to aesthetics, defines the default orientation,
and delegates legend appearance to a native scatter marker. `partition=:panel` lets
AoG combine color groups before the statistical recipe sees them. Otherwise, testing
each color partition separately could leave only one comparison group.

Panel merging is **not** a definition of the comparison family: AsteroG's explicit
`compare`/`within` roles still determine that. `validate_recipe` checks the declared
interface and supplied input structure; it does not establish statistical assumptions.

## 5. Use mappings, colors, and facets

```@example meansd
mass_by_sex = dropmissing(penguins, [:species, :sex, :body_mass_g])
chart = AoG.data(mass_by_sex) *
    AoG.mapping(:species => "Species", :body_mass_g => "Body mass (g)",
        color=:species, col=:sex => "Sex") *
    AoG.visual(SMeanSD; test=:welch_anova, posthoc=:tamhane, marks=:cld)
grid = AoG.draw(chart; figure=(size=(1000, 440),))
save("custom_mean_sd_aog.svg", grid.figure)
nothing # hide
```

![The custom recipe using AoG colors, legends, and facets](custom_mean_sd_aog.svg)

Your body now participates in AoG without owning its scales or figure layout.
Each facet compares species within one sex. To extend the visual further, choose
which responsibility changes: a new body belongs here, a derived p-value channel
belongs in an [analysis](bubble-recipe.md), and independent axes belong in a
[template](rank-shift-template.md).


## Scope of this minimal extension

This example demonstrates a body, preparation, annotation anchors, and an AoG
contract. Its executed examples cover direct input and per-facet inference.
It does not implement the built-in original-key bridge for attaching a separately
computed `AnalysisCollection` to arbitrary custom visuals. If you extend that
workflow, test key identity after categorical scale processing rather than treating
display coordinates as original labels.
