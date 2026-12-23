# Gallery

These are real AsteroG outputs, generated from the code below whenever the manual
builds. The datasets are deterministic so examples remain reproducible without
relying on random seeds. Use the figures as a starting point, not as a substitute
for checking the assumptions of a test on your own data.

## One result, four sample bodies

The same observations and precomputed Tukey result drive every panel. Geometry
changes; the comparison family does not. CLDs express nonrejected comparisons,
not equivalence. Bars summarize mean ± SEM, not confidence intervals.

```@example gallery
using AsteroG, CairoMakie, SwarmMakie, Statistics
CairoMakie.activate!(type="svg")
groups = repeat(["Baseline", "Moderate", "Strong"], inner=24)
values = [offset + 0.7sin(index * 1.7) + 0.3cos(index * 0.6)
    for offset in (2.0, 3.1, 4.6) for index in 1:24]
result = compute_stats(groups, values; test=:tukey)
figure = Figure(size=(1080, 780), fontsize=15)
bodies = (sboxplot!, sviolin!, sbarswarm!, serrorbar!)
titles = ("A  Distribution · boxplot", "B  Density · violin",
    "C  Mean + observations · bar swarm", "D  Precision · mean ± SEM")
palette = (:steelblue, :teal, :coral, :mediumpurple)
for (index, body) in enumerate(bodies)
    row, column = cld(index, 2), mod1(index, 2)
    axis = Axis(figure[row, column]; title=titles[index],
        xticks=(1:3, ["Baseline", "Moderate", "Strong"]), ylabel="Response",
        xgridvisible=false)
    body(axis, groups, values; result, marks=:cld, color=palette[index])
end
save("sample_gallery.svg", figure)
nothing # hide
```

![Four sample bodies sharing one statistical result](sample_gallery.svg)

Swarm observations are black by default, independently of the coral bar fill.
Set `swarm_color` to change them without changing the bars.

## One count table, four encodings

Heatmap and bubble panels use cell-wise adjusted residual tests. Proportion and
flow panels instead use component-wise row-proportion CLDs; these are deliberately
different statistical questions. Normalization changes the body, not the raw counts
supplied to inference.

```@example gallery
rows = ["Control", "Treatment A", "Treatment B"]
columns = ["Early", "Intermediate", "Late"]
counts = [42 18 10; 16 38 16; 10 20 40]
cell_result = compute_cell_stats(counts; rows, columns,
    test=:asr_bh)
cld_result = compute_cell_stats(counts; rows, columns, test=:chisq_bonferroni, cld=true)
figure = Figure(size=(1140, 840), fontsize=14)
heat_axis = Axis(figure[1, 1]; title="A  Count intensity + cell evidence",
    xticks=(1:3, rows), yticks=(1:3, columns), xgridvisible=false, ygridvisible=false)
heat = sheatmap!(heat_axis, rows, columns, counts; result=cell_result,
    colormap=:viridis, show_ns=true)
Colorbar(figure[1, 2], first(heat.plots); label="Count", width=14)
bubble_axis = Axis(figure[1, 3]; title="B  Count area + adjusted p",
    xticks=(1:3, rows), yticks=(1:3, columns), xgridvisible=false, ygridvisible=false,
    limits=(0.5, 3.5, 0.5, 3.5))
bubble = sbubble!(bubble_axis, rows, columns, counts; result=cell_result,
    size_range=(0, 76), text_by=:count, color_by=:adjusted_p, colormap=:plasma)
Colorbar(figure[1, 4], first(bubble.plots); label="Adjusted p", width=14)
proportion_axis = Axis(figure[2, 1:2]; title="C  Composition + component-wise CLD",
    xticks=(1:3, rows), ylabel="Proportion", xgridvisible=false)
component_colors = [:steelblue, :coral, :teal]
sproportion!(proportion_axis, rows, columns, counts; result=cld_result,
    colormap=component_colors)
Legend(figure[3, 1:2], [PolyElement(color=color) for color in component_colors],
    columns; orientation=:horizontal, framevisible=false)
flow_axis = Axis(figure[2, 3:4]; title="D  Flow + component-wise CLD")
ssankey!(flow_axis, rows, columns, counts; result=cld_result,
    node_width=0.24, node_label_size=11)
hidedecorations!(flow_axis)
hidespines!(flow_axis)
save("cell_gallery.svg", figure)
nothing # hide
```

![Heatmap, bubble, proportion and flow encodings](cell_gallery.svg)

Cell text chooses black or white from its fill by default. Literal inversion is
available with `mark_color=:inverse`, but usually gives less reliable readability.
For the bubble panel, area has a zero origin and uses a single shape; for mixed
shapes, do not assume equal marker size means equal filled area.
The proportion legend identifies components; flow colors instead identify source
rows, with destination names on the right nodes. Explicit axis padding keeps large
bubbles inside the panel, and wider flow nodes accommodate their text labels.

## Align conditions with independent metrics

Not every useful composition needs a test. A criteria panel aligns Boolean decisions
with separately scaled metrics by row identity. Explicit thresholds keep the meaning
of each filled cell transparent.

```@example gallery
panel = criteria_panel(["Candidate A", "Candidate B", "Candidate C", "Candidate D"],
    ["Coverage", "Stability", "Budget"],
    Bool[1 1 0; 1 1 1; 0 1 1; 1 0 1];
    metrics=(quality=[0.91, 0.85, 0.71, 0.78], cost=[78, 42, 30, 38]),
    figure=(size=(1100, 390), fontsize=15),
    axis=(title="Explicit criteria",), metric_style=(color=:teal,))
save("criteria_gallery.svg", panel.figure)
nothing # hide
```

![Criteria and separately scaled metrics aligned by candidate](criteria_gallery.svg)

For a statistical multi-axis composition, continue to [Rank shift](rankshift.md).
