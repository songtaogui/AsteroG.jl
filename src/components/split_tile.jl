"""
    splittile(category_x, category_y; kwargs...)

Draw one triangular half of each rectangular cell without performing inference.

# Arguments
`category_x` and `category_y` are aligned coordinate vectors. Numeric coordinates
must be finite; categorical coordinates use first-appearance order. Direct overlays
must share category domains; AoG coordinates are managed by its scales.

# Keyword Arguments
- `width=1.0`, `height=1.0`: Positive finite cell dimensions in data coordinates.
- `half=:upper`: `:upper` or `:lower` triangle along the lower-left to upper-right diagonal.
- `color`: Fixed or mapped polygon fill, using native `Makie.poly` defaults.
- `visible=true`: Visibility.
Compatible native `Makie.poly` appearance attributes are forwarded, including
stroke, colormap and colorrange. Space/model/transformation internals are excluded.

# Returns
Makie's figure/axis/plot result. Use `splittile!` for an existing axis or `splitcells`
for an AoG composition mapping two fields into complementary halves.

# Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = splittile([1, 2], [1, 1]; half=:upper, color=:teal)
splittile!(axis, [1, 2], [1, 1]; half=:lower, color=:coral)
```
"""
Makie.@recipe SplitTile (category_x, category_y) begin
    body_attributes(Makie.Poly; exclude=(:space, :model, :transformation))...
    width = 1.0
    height = 1.0
    half = :upper
    visible = true
end

Makie.convert_arguments(::Type{<:SplitTile}, horizontal::AbstractVector, vertical::AbstractVector) = (horizontal, vertical)

function _tile_coordinates(values)
    if all(value -> value isa Real, values)
        all(isfinite, values) || throw(ArgumentError("Tile coordinates must be finite."))
        return Float64.(values)
    end
    domain = CategoryDomain(values)
    return category_positions(domain, values)
end

function _split_geometry(horizontal, vertical, width, height, half)
    length(horizontal) == length(vertical) || throw(ArgumentError("Tile coordinate lengths differ."))
    all(value -> value isa Real && isfinite(value) && value > 0, (width, height)) || throw(ArgumentError("Tile width and height must be finite and positive."))
    half in (:upper, :lower) || throw(ArgumentError("half must be :upper or :lower."))
    horizontal_positions, vertical_positions = _tile_coordinates(horizontal), _tile_coordinates(vertical)
    return map(horizontal_positions, vertical_positions) do center_x, center_y
        lower_left = Point2f(center_x - width/2, center_y - height/2)
        upper_left = Point2f(center_x - width/2, center_y + height/2)
        lower_right = Point2f(center_x + width/2, center_y - height/2)
        upper_right = Point2f(center_x + width/2, center_y + height/2)
        half == :upper ? [lower_left, upper_left, upper_right] : [lower_left, upper_right, lower_right]
    end
end

function Makie.plot!(plot::SplitTile)
    Makie.map!(_split_geometry, plot, [:category_x, :category_y, :width, :height, :half], :tile_polygons)
    Makie.poly!(plot, plot.tile_polygons;
        body_options(plot, Makie.Poly; exclude=(:space, :model, :transformation))...)
    return plot
end

function AoGRecipeUtil.recipe_contract(::Type{<:SplitTile})
    return RecipeContract(
        inputs=(InputRole(:category_x; kind=:coordinate), InputRole(:category_y; kind=:coordinate)),
        aesthetics=Dict(1 => :x, 2 => :y, :color => :color),
        legend=Makie.Poly, updates=(:style, :values, :length),
        notes="Numeric inputs are coordinates. Direct categorical overlays must share a CategoryDomain. AoG owns its own scales.")
end

AlgebraOfGraphics.aesthetic_mapping(::Type{SplitTile}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) = recipe_aesthetics(SplitTile)
AlgebraOfGraphics.mandatory_attributes(::Type{SplitTile}) = recipe_defaults(SplitTile)
AlgebraOfGraphics.mergeable(::Type{SplitTile}, primary) = recipe_mergeable(SplitTile)
AlgebraOfGraphics.legend_elements(::Type{SplitTile}, attributes, scales::AlgebraOfGraphics.MixedArguments) = recipe_legend(SplitTile, attributes, scales)
