using AsteroG, AlgebraOfGraphics, CairoMakie, DataFrames, GLM, StatsModels

set_theme!(theme_asterog())

observations = DataFrame(
    dose=repeat(collect(1.0:12.0), 4),
    treatment=repeat(["Control", "Treatment"], inner=12, outer=2),
    site=repeat(["North", "South"], inner=24),
    response=[site + 2 + 0.8dose + 0.45treatment * dose + sin(dose)
        for site in 1:2 for treatment in 0:1 for dose in 1:12],
)

comparisons = data(observations) *
    mapping(:treatment, :response; col=:site, color=:treatment) *
    sigmark(test=:welch_t)
comparison_results = analysis(comparisons)
show(stdout, MIME"text/plain"(), comparison_results)
println()
comparison_figure = draw(comparisons * visual(SBoxPlot; result=comparison_results);
    figure=(size=(950, 440),), axis=(ylabel="Response",))

regression = data(observations) *
    mapping(:dose, :response; color=:treatment, col=:site) *
    regmark(@formula(response ~ dose * treatment))
models = analysis(regression)
show(stdout, MIME"text/plain"(), models)
println()
interaction = only(filter(term -> occursin(" & ", term), models[(col="North",)].coefficients.term))
slope_test = regression_test(models[(col="North",)]; coefficients=interaction)
println("North slope-difference test: ", slope_test)
regression_figure = draw(regression * visual(SRegression; result=models,
    annotation_coefficient=interaction, label_format=(:formula, :effect, :pvalue));
    figure=(size=(1100, 480),), axis=(xlabel="Dose", ylabel="Response"))
coefficient_figure, _, _ = scoefficient(models[(col="North",)]; show_intercept=false,
    figure=(size=(880, 360),))

output = get(ENV, "ASTEROG_EXAMPLE_OUTPUT", mktempdir())
mkpath(output)
save(joinpath(output, "partitioned-comparisons.svg"), comparison_figure)
save(joinpath(output, "partitioned-regression.svg"), regression_figure)
save(joinpath(output, "regression-coefficients.svg"), coefficient_figure)
save(joinpath(output, "partitioned-regression.png"), regression_figure)
save(joinpath(output, "regression-coefficients.png"), coefficient_figure)
println("Figures saved to ", output)
