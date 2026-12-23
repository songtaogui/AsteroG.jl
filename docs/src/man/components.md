# Drawing components

Statistical templates also reuse nonstatistical geometry.

## RankLinks

### Arguments
`left_slots` and `right_slots` are nonempty equally sized vectors. Each contains
unique finite positive display positions, in the same ID order on both sides.

### Keyword Arguments
- `change=nothing`: One actual rank difference per ID. Positive means improvement (smaller rank). Defaults to left minus right display slots; supply average-rank changes when ties are present.
- `color=automatic`: Classify by change, or supply a fixed color / one color per ID.
- `increase_color=:seagreen`, `decrease_color=:indianred`, `unchanged_color=:gray55`: Classification colors.
- `linewidth=1.5`, `alpha=0.8`: Native line width and opacity. This nonstatistical component uses native visual alpha.
- `visible=true`: Link visibility.
The body uses `Makie.linesegments`; only the listed style controls are exposed.
Endpoints lie at x=0 and x=1. Use a reversed rank y axis if rank one belongs on top.

### Returns
Makie's figure/axis/plot result. `ranklinks!(axis, ...)` adds to an existing axis;
`srankshift` combines this component with statistical distribution panels.

### Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = ranklinks([1, 2, 3], [3, 1, 2]; axis=(yreversed=true,))
```

## SplitTile

### Arguments
`category_x` and `category_y` are aligned coordinate vectors. Numeric coordinates
must be finite; categorical coordinates use first-appearance order. Direct overlays
must share category domains; AoG coordinates are managed by its scales.

### Keyword Arguments
- `width=1.0`, `height=1.0`: Positive finite cell dimensions in data coordinates.
- `half=:upper`: `:upper` or `:lower` triangle along the lower-left to upper-right diagonal.
- `color`: Fixed or mapped polygon fill, using native `Makie.poly` defaults.
- `visible=true`: Visibility.
Compatible native `Makie.poly` appearance attributes are forwarded, including
stroke, colormap and colorrange. Space/model/transformation internals are excluded.

### Returns
Makie's figure/axis/plot result. Use `splittile!` for an existing axis or `splitcells`
for an AoG composition mapping two fields into complementary halves.

### Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = splittile([1, 2], [1, 1]; half=:upper, color=:teal)
splittile!(axis, [1, 2], [1, 1]; half=:lower, color=:coral)
```

## Rendered components

```@example components
using AsteroG, CairoMakie
figure = Figure(size=(900, 340))
links = Axis(figure[1, 1]; title="Identity-preserving connections", yreversed=true)
ranklinks!(links, [1, 2, 3], [3, 1, 2])
tiles = Axis(figure[1, 2]; title="Two fields in each cell", aspect=DataAspect())
splittile!(tiles, [1, 2, 1, 2], [1, 1, 2, 2]; half=:upper,
    color=[:teal, :coral, :teal, :coral])
splittile!(tiles, [1, 2, 1, 2], [1, 1, 2, 2]; half=:lower,
    color=[:gold, :steelblue, :steelblue, :gold])
save("components.svg", figure)
nothing # hide
```

![Rank connections and complementary split cells](components.svg)
