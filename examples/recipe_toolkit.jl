using AsteroG
using AlgebraOfGraphics
using DataFrames
import CairoMakie as CM

table = cell_table(
    ["control", "control", "treated", "treated"],
    ["yes", "no", "yes", "no"], [30, 10, 12, 33];
    row_order=["treated", "control"], column_order=["no", "yes"])

count_figure = draw(contingency(table) *
    subvisual(:points, color=:steelblue, alpha=0.65) *
    subvisual(:labels, fontsize=18), scales(MarkerSize=(; sizerange=(25, 60), ticks=[10, 20, 30]));
    axis=(; title="Counts: independent named layers"), legend=(; patchsize=(65, 65)))

genotypes = DataFrame(
    column=repeat(["locus 1", "locus 2", "locus 3"], inner=3),
    row=repeat(["sample A", "sample B", "sample C"], outer=3),
    upper=["A", "A", "G", "C", "T", "C", "G", "A", "G"],
    lower=["A", "G", "G", "T", "T", "C", "A", "A", "G"])

genotype_figure = draw(data(genotypes) * splitcells() *
    subvisual(:upper, strokewidth=0.6, strokecolor=:white) *
    subvisual(:lower, strokewidth=0.6, strokecolor=:white);
    axis=(; title="Split cells: shared allele colors", yreversed=true))

criteria_figure = criteria_panel(
    ["sample A", "sample B", "sample C"], ["coverage", "quality", "complete"],
    Bool[1 1 0; 0 1 1; 1 0 1]; row_order=["sample C", "sample A", "sample B"],
    metrics=(; score=[0.8, 0.5, 0.9], abundance=[12., 30., 21.]),
    figure=(; size=(1050, 450)), axis=(; title="Explicit conditions"))

toolkit_examples = (; counts=count_figure, genotype=genotype_figure, criteria=criteria_figure)
