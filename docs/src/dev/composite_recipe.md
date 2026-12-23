# Build a composite template: rank shift

A ranked-distribution graphic combines three different views: a distribution on
the left, identity-preserving connections in the middle, and another distribution
on the right. Each side can have its own category order. Build this as a template
with three axes rather than encoding layout inside one axis's data coordinates.

Here you will prepare the data, draw the reusable connection component, and assemble
a complete template. The same pattern works for many comparative dashboards.

## 1. Prepare identities, ranks, and results

```@example rankdev
using AsteroG, CairoMakie, DataFrames, PalmerPenguins, Statistics
penguins = DataFrame(PalmerPenguins.load())
bills = dropmissing(penguins, [:species, :sex, :bill_depth_mm])
prepared = prepare_rankshift(bills; id=:species, condition=:sex, value=:bill_depth_mm,
    conditions=["female", "male"], test=:tamhane)
DataFrame(species=prepared.ids,
    female_rank=prepared.left.ranks, male_rank=prepared.right.ranks)
```

`prepare_rankshift` returns one `RankShiftData`. Each side contains raw groups and
observations, a keyed result, summary scores, stable order, unique display slots,
and tied average ranks. Compute it once and drive all three axes from that object.

| Field | Meaning | Join by this field? |
| :--- | :--- | :--- |
| ID | Species identity | Yes |
| score | Ranking summary | No: values may coincide |
| rank | Statistical rank, including ties | No: ranks may be tied |
| slot | Unique drawing position | Geometry only |

The test compares species within each sex; the summary controls ranking, not test
inputs. A connection describes rank change, not a test of between-sex differences.

## 2. Draw only the connections

```@example rankdev
figure, axis, links = ranklinks(prepared.left.slots, prepared.right.slots;
    change=prepared.left.ranks .- prepared.right.ranks,
    axis=(yreversed=true, yticks=(1:3, string.(1:3)),
        xticks=([0, 1], ["Female", "Male"]), ylabel="Rank slot"),
    figure=(size=(560, 340),))
save("rank_links.svg", figure)
nothing # hide
```

![Rank connection component derived from prepared penguin data](rank_links.svg)

`RankLinks` needs no observations or test method. Positive `change` means a smaller
numerical rank on the right. Pass average-rank differences so tied objects do not
appear to change rank merely because they occupy distinct display slots.

## 3. Adapt a side without losing statistical identity

Each distribution body needs numerical group positions corresponding to its display
slots. The test result still refers to original IDs. Rekey both together while
keeping backend comparison indices in their original order:

```@example rankdev
function draw_rank_body!(axis, prepared, side, body; color)
    slots = Dict(zip(prepared.ids, side.slots))
    groups = [slots[key] for key in side.groups]
    result = PairwiseResult([slots[key] for key in side.result.groups],
        side.result.counts, side.result.method, side.result.alpha, side.result.backend)
    return body(axis, groups, side.values; result, marks=:cld,
        orientation=:horizontal, color)
end
nothing # hide
```

This adapter does not rerun inference or reorder comparisons. It changes only the
keys used by the body; the prepared object retains original-ID results for export.
A compatible body accepts the shared sample protocol, including `result` and
`orientation`. Do not pass an arbitrary nonstatistical function and assume those
contracts will be honored.

## 4. Assemble a complete figure

```@example rankdev
function ranked_distributions(table; id, condition, value, test,
        conditions=nothing, left_body=sviolin!, right_body=sboxplot!)
    prepared = prepare_rankshift(table; id, condition, value, test, conditions)
    figure = Figure(size=(1080, 450), fontsize=14)
    count = length(prepared.ids)
    ticks(side) = (1:count, string.(prepared.ids[side.order]))
    left_axis = Axis(figure[1, 1]; title=string(prepared.conditions[1]),
        yticks=ticks(prepared.left), yreversed=true, xlabel="Bill depth (mm)",
        yaxisposition=:right, leftspinevisible=false, rightspinevisible=true)
    link_axis = Axis(figure[1, 2]; title="Species rank", yreversed=true)
    right_axis = Axis(figure[1, 3]; title=string(prepared.conditions[2]),
        yticks=ticks(prepared.right), yreversed=true, xlabel="Bill depth (mm)")
    left_plot = draw_rank_body!(left_axis, prepared, prepared.left, left_body; color=:teal)
    right_plot = draw_rank_body!(right_axis, prepared, prepared.right, right_body; color=:coral)
    links = ranklinks!(link_axis, prepared.left.slots, prepared.right.slots;
        change=prepared.left.ranks .- prepared.right.ranks)
    linkyaxes!(left_axis, link_axis, right_axis)
    linkxaxes!(left_axis, right_axis)
    ylims!(link_axis, count + 0.5, 0.5)
    xlims!(link_axis, 0, 1)
    hidedecorations!(link_axis)
    hidespines!(link_axis)
    colsize!(figure.layout, 2, Relative(0.22))
    colgap!(figure.layout, 8)
    axes = (; left=left_axis, links=link_axis, right=right_axis)
    plots = (; left=left_plot, links, right=right_plot)
    return PanelResult(figure, axes, plots, prepared)
end

panel = ranked_distributions(bills; id=:species, condition=:sex, value=:bill_depth_mm,
    conditions=["female", "male"], test=:tamhane)
@assert statistical_results(panel; format=:raw).left === panel.prepared.left.result
save("custom_rank_template.svg", panel.figure)
nothing # hide
```

![A complete ranked-distribution template assembled from reusable components](custom_rank_template.svg)

The figure owns three coordinate systems. Y limits align display slots; x limits
are linked only between the two response axes. The link axis keeps its own x domain
from zero to one. The returned `PanelResult` exposes every axis and plot, along with
the original prepared data, so the caller can inspect and style the figure.

The left y axis is on the right of its distribution, so both sets of category labels
face the connections. Its visible spine follows that axis. The eight-pixel column
gap is added outside the labels' measured layout space: links approach the labels
without passing through them. This is a layout decision, not a change to rank slots.

The example labels its response axes for bill depth. For a reusable application
function, accept axis options or a response label rather than hard-coding that text.
Use the [sample-recipe tutorial](sample_recipe.md) to create other compatible bodies.

## 5. Use the same design through `srankshift`

`srankshift` provides a configurable template for the supported AsteroG sample
bodies. Choose `left=(recipe=SViolin, options=(; ...))` and an independent `right`
configuration. `srankshift!` embeds it into an existing figure position.

The template owns statistical settings, orientation, and rank-axis alignment.
Body options own styling; `shared_scale=false` permits independent response ranges.
Structural changes require rebuilding, while returned handles support ordinary styling.

AoG composes layers **within** an axis; Makie layouts compose axes. An AoG visual
is therefore not the appropriate abstraction for the entire three-panel figure.
If you repeat this template for several datasets, specify the family for each
instance explicitly: a common page or figure does not combine their corrections.

## 6. Check the invariants of your composition

Reordering an ID must move its observations and annotation together. Ties need
average ranks but unique drawing positions. Missing ID sets need an explicit
matching policy. A style change must not silently change inference. These checks
are more informative than simply verifying that a figure can be saved.
