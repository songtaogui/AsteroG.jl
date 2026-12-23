# AlgebraOfGraphics workflows

AoG describes **which columns play which visual roles**; AsteroG provides bodies
that compute explicit comparisons and draw their annotations. AoGRecipeUtil supplies
contracts for making your own bodies participate in the same system.

## Data × mapping × visual

```julia
chart = data(table) *
    mapping(:group, :response, color=:group) *
    visual(SBoxPlot; test=:tamhane, marks=:cld)
draw(chart)
```

`data` supplies observations, `mapping` declares selectors, and `visual` chooses a
body and its attributes. Mapping a group to color does not mean running a separate
one-group test for each color: the sample adapter combines the groups within a
panel before constructing the requested comparison families.

Replace `mapping` with [`mapclean`](missing.md) for missing mapped values, especially
facets and categorical aesthetics. Plain sample recipes also clean their own
observation inputs by default, but that occurs after AoG has processed mappings.

Use `test` in AoG sample visuals. AoG trains category positions before invoking the
recipe, so an externally computed result keyed by original strings is not a substitute
for those mapped positions. Use native Makie calls to reuse original-keyed results.

## Compare sexes within each species

The [quick start](getstarted.md) compares species within sex facets. Change the
question explicitly with dodge and conditioning roles:

```@example aog
using AsteroG, CairoMakie, AlgebraOfGraphics, DataFrames, PalmerPenguins
penguins = DataFrame(PalmerPenguins.load())
mass = dropmissing(penguins, [:species, :sex, :body_mass_g])
chart = data(mass) *
    mapping(:species => "Species", :body_mass_g => "Body mass (g)",
        color=:sex => "Sex", dodge=:sex) *
    visual(SBoxPlot; test=:tamhane,
        compare=:dodge, within=:groups, marks=:bracket, show_ns=false)
grid = draw(chart;
    axis=(title="Sex comparisons within each species",),
    figure=(size=(840, 480),))
save("penguin_dodge.svg", grid.figure)
nothing # hide
```

![Explicit comparisons between sexes within each penguin species](penguin_dodge.svg)

`compare=:dodge` compares the sex levels and `within=:groups` forms one family per
species. Reverse the roles to compare species within each sex. Facets provide an
additional separation: their results are independent families, not joint corrections.
A color or a visual offset is not sufficient to specify a statistical design.

## Facet, overlay, or compose axes?

- Use `col`, `row`, or `layout` mappings for repeated panels of the same visual.
- Use AoG `+` to overlay layers on shared axes.
- Use a Makie `GridLayout` or an AsteroG template for different bodies with independent
  axes and category orders.

For example, `srankshift` needs independent category orders on its left and right;
it is a template, not a visual that can be placed inside `visual(...)`.

## Derive statistical channels before scales

When a test creates the field you want to color by, use an analysis:

```julia
chart = data(count_table) * mapping(:row, :column, :count, col=:panel) *
    statbubble(; test=:asr_bh, color_by=:adjusted_p)
draw(chart)
```

`statbubble` aggregates and tests each complete facet before AoG trains color and
size scales. Input color/marker/group mappings would split the count table too early,
so select those channels through `statbubble` keywords instead. The resulting colorbar
then describes computed p-values rather than the original counts.

## Mapping transforms versus axis scales

`mapping(:response => log10)` sends transformed observations to the recipe and test.
An axis scale such as `axis=(yscale=log10,)` changes display coordinates without
changing the observations tested. Choose deliberately and label the axis accordingly.

To integrate your own body, continue with the [AoGRecipeUtil contract tutorial](../dev/sample_recipe.md).
