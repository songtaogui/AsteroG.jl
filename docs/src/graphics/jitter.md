# Show the Observations: Jitter and Swarms

A box or violin summarizes a distribution, but overlapping observations can hide
sample size, ties, and unusual values. After choosing the [shared plotting
interface](shared-interface.md), decide how individuals should occupy the space
around a category. Spreading points is a display operation, not a new test.

SwarmMakie is a regular AsteroG dependency: `using AsteroG` is sufficient for
`sbeeswarm` and `sbarswarm`. You only need `import SwarmMakie` if you want to
construct one of its algorithm objects explicitly. Regression backends, in
contrast, remain optional extensions.

## Six layouts, one analysis

The `algorithm` keyword in `SBeeSwarm` and `SBarSwarm` accepts these symbols:

| Symbol | Placement | When it helps |
|---|---|---|
| `:none` | No lateral offsets | Reveal how much overplotting occurs |
| `:default` | Simple collision-aware swarm in display space | Modest samples where individual points should separate |
| `:wilkinson` | Binned dot-histogram stacking | Emphasize local counts; displayed values can be binned rather than exact |
| `:uniform` | Uniform random lateral jitter | Spread points without imposing a density envelope |
| `:pseudorandom` | Random offsets weighted by estimated density | Let denser response regions occupy more lateral space |
| `:quasirandom` | Density-weighted low-discrepancy offsets | A more regular, deterministic density-shaped arrangement |

Jitter ignores marker collisions: it does **not** guarantee that points do not
overlap. Collision-aware swarms depend on marker size and available display
space; resizing a figure can change their arrangement. Jitter widths are in
data space. None of these choices changes the raw observations passed to the
statistical adapter, including when Wilkinson placement bins displayed points.

```@example jitter
using AsteroG, CairoMakie
groups = repeat(["Control", "Treatment"], inner=70)
values = [offset + sin(index * 1.7) + cos(index * 0.37) / 2
    for offset in (0., 0.7) for index in 1:70]
result = compute_stats(groups, values; test=:welch_t)
figure = Figure(size=(1140, 720))
algorithms = (:none, :default, :wilkinson, :uniform, :pseudorandom, :quasirandom)
for (index, algorithm) in enumerate(algorithms)
    axis = Axis(figure[fld(index - 1, 3) + 1, mod(index - 1, 3) + 1];
        title=string(algorithm), xticks=([1, 2], ["Control", "Treatment"]),
        ylabel="Response")
    sbeeswarm!(axis, groups, values; result, algorithm, seed=23,
        markersize=5, color=(:steelblue, 0.75), label_format=:pvalue)
end
save("algorithms.svg", figure)
nothing # hide
```

![Six swarm and jitter layouts with the same data and Welch result](algorithms.svg)

## Width, marker size, and reproducibility

`width=0.6` is the category allocation before `gap`/dodge spacing. For jitter,
larger widths spread points laterally; `markersize` controls glyph diameter,
not the underlying distribution. With many observations, smaller markers and a
larger figure are often more honest than deleting points for a tidy picture.

`seed=123` gives repeatable symbolic uniform/pseudorandom jitter by default.
Set a different integer for another realization or `nothing` for fresh randomness.
An explicitly constructed algorithm object owns its own algorithm-specific
options; do not expect the outer `seed` to override that object's seed.

```@example jitter
figure = Figure(size=(1100, 390))
for (index, width) in enumerate((0.3, 0.6, 0.9))
    axis = Axis(figure[1, index]; title="width = $width",
        xticks=([1, 2], ["Control", "Treatment"]), ylabel="Response")
    sbarswarm!(axis, groups, values; result, algorithm=:quasirandom,
        width, markersize=4, color=(:steelblue, 0.3), swarm_color=:black,
        label_format=:pvalue)
end
save("widths.svg", figure)
nothing # hide
```

![Bar-and-swarm widths change the display but not the analysis](widths.svg)

The point and bar colors are independent. This keeps observations visible even
over a filled bar. AoG uses the same controls through
`visual(SBeeSwarm; algorithm=:quasirandom)` or
`visual(SBarSwarm; algorithm=:uniform, seed=23)`.

`SRainClouds` currently uses Makie's native raincloud jitter; it does not expose
this SwarmMakie `algorithm` interface. Choose a swarm recipe when comparing
these algorithms, or layer existing components for a custom composition.

For algorithm constructors, binning details, and lower-level controls, see the
[SwarmMakie algorithm guide](https://makieorg.github.io/SwarmMakie.jl/dev/algorithms)
and its [API reference](https://makieorg.github.io/SwarmMakie.jl/dev/api).
Continue to [bars with observations](recipes/bar-swarm.md) or
[rainclouds](recipes/rainclouds.md) to combine individuals with summaries.
