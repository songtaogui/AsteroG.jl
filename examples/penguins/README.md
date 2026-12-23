# PalmerPenguins gallery

Run from the workspace root using Julia 1.12 or later:

```powershell
julia AsteroG/examples/penguins/setup.jl
$env:DATADEPS_ALWAYS_ACCEPT = "true"
julia --project=AsteroG/examples/penguins AsteroG/examples/penguins/gallery.jl
```

Setup creates a separate example environment and uses the three sibling local
packages. The first run downloads dependencies and the PalmerPenguins dataset.
The script writes five PNG/SVG figures and pairwise CSV tables to `output/`.
Existing output files with the same names are overwritten.

For interactive exploration, activate this environment and include `gallery.jl`.
The returned `gallery` contains `figures`, `plots`, `tables`, `penguins` and `cell_results`.
The environment variable above accepts the dataset download notice for a
non-interactive run. Omit it when loading the data interactively if you prefer
to read and answer the notice. For example:

```julia
display(gallery.figures["01_distributions"])
gallery.plots["boxplot"].marks = :cld
statistical_results(gallery.plots["boxplot"]; format=:table)
```

## Figures

- Six native recipes: SBoxPlot, SViolin, SBeeSwarm, SRainClouds, SBarSwarm, SErrorBar.
- AoG color/dodge: compare sexes separately within each species.
- AoG facets: compare species separately within each sex, using Dunn?Bonferroni.
- Horizontal boxplot with a log axis and a no-recomputation assertion.
- Species ? sex counts: SHeatmap, SProportion and SSankey.

Numeric positions in the six-panel figure are translated back to species names
in exported CSVs. Use the saved tables rather than treating position codes as
original species labels. Cell results are computed explicitly and retained:
the current `statistical_results` accessor supports sample recipes, not Cell
recipes or entire AoG grids. This example does not pretend otherwise.

## Interpretation

This is a visual smoke test, not a biological analysis. Rows with missing values
in any selected column are explicitly removed. Species comparisons pool sexes;
the conditional/faceted examples illustrate different comparison families.
Families are corrected separately, not jointly across panels. Tukey and Dunn
have different assumptions; do not choose a test solely by its appearance.
Non-significant results are expected, particularly for sex proportions. CLD
sharing means non-rejection, not equivalence. SEM bars are not 95% confidence
intervals. The log axis changes rendering, not the raw values tested.

The backend reports unequal-variance warnings for the Tukey demonstration.
They are intentionally not suppressed; change `test` to `:tamhane`
to explore the available unequal-variance alternative (and adjust plot titles).
The current bar/swarm renderer can obscure points behind opaque bars; compare
it with the beeswarm and raincloud panels when reviewing rendering behavior.
