using Test, AsteroG, GLM, MixedModels, DataFrames, StatsModels, Distributions, AlgebraOfGraphics, CairoMakie
import StatsAPI
import Makie

@testset "Formula regression inference" begin
    table = DataFrame(x=repeat(collect(1.:16.), 2), group=repeat(["A", "B"], inner=16),
        y=[2 + 3value + group * value + sin(value) for group in 0:1 for value in 1:16])
    formula = @formula(y ~ x * group)
    result = compute_regression(table, formula)
    native = GLM.lm(formula, table)
    @test result.coefficients.estimate ≈ StatsAPI.coef(native)
    @test result.coefficients.stderr ≈ StatsAPI.stderror(native)
    @test result.coefficients.lower ≈ StatsAPI.confint(native)[:, 1]
    @test result.coefficients.upper ≈ StatsAPI.confint(native)[:, 2]
    @test result.rows == collect(1:32)
    @test nrow(statistical_results(result; format=:table)) == 4
    @test occursin("unadjusted", sprint(show, MIME"text/plain"(), result))
    @test compute_regression(table, formula; result) === result
    changed = copy(table)
    changed.y[1] += 1
    @test_throws ArgumentError compute_regression(changed, formula; result)
    grid = DataFrame(x=[2., 4, 6], group=fill("A", 3))
    predicted = predict_regression(result, grid)
    backend_predictions = StatsAPI.predict(native, grid; interval=:confidence)
    @test predicted.prediction ≈ backend_predictions.prediction
    @test predicted.lower ≈ backend_predictions.lower
    @test predicted.upper ≈ backend_predictions.upper
    @test_throws ArgumentError predict_regression(result, grid; prediction_kind=:conditional)
    interaction = last(result.coefficients.term)
    contrast = regression_test(result; coefficients=interaction)
    @test contrast.pvalue ≈ last(result.coefficients.pvalue)
    @test contrast.estimate ≈ [1.0]
    @test_throws ArgumentError regression_test(result; coefficients="absent")
    @test_throws ArgumentError regression_test(result; contrast=zeros(4))
    @test_throws ArgumentError regression_test(result; coefficients="x", contrast=ones(4))
    reduced = compute_regression(table, @formula(y ~ x + group))
    comparison = compare_models(reduced, result)
    @test comparison.test == :f
    @test comparison.pvalue ≈ contrast.pvalue
    @test_throws ArgumentError compare_models(result, reduced)
    @test_throws ArgumentError compare_models(result, result)
    @test_throws ArgumentError compute_regression(table, formula; model=:auto)
    @test_throws ArgumentError compute_regression(table, formula; model=:glm)
    @test_throws ArgumentError compute_regression(table, formula; offset=zeros(32))
    @test_throws ArgumentError compute_regression(table, formula; weights=zeros(32))
    weights = collect(range(0.5, 2.; length=32))
    weighted = compute_regression(table, formula; weights)
    @test weighted.coefficients.estimate ≈ StatsAPI.coef(GLM.lm(formula, table; wts=weights))
    incomplete = copy(table)
    incomplete.unused = fill(missing, 32)
    @test compute_regression(incomplete, formula).rows == result.rows
    allowmissing!(incomplete, :x)
    incomplete.x[2] = missing
    missing_result = @test_logs (:warn, r"Removed 1") compute_regression(incomplete, formula)
    @test missing_result.metadata.dropped_rows == [2]
    @test length(missing_result.rows) == 31
    @test_throws ArgumentError compute_regression(incomplete, formula; dropmissing=false)
    table.duplicate = copy(table.x)
    @test_throws ArgumentError compute_regression(table, @formula(y ~ x + duplicate))
end

@testset "GLM scales and offsets" begin
    table = DataFrame(x=collect(range(-2., 2.; length=60)),
        y=Float64[mod(index, 5) < (index / 60 * 3 + 0.5) for index in 1:60])
    formula = @formula(y ~ x)
    result = compute_regression(table, formula; model=:glm, family=Binomial())
    native = GLM.glm(formula, table, Binomial(), LogitLink())
    @test result.coefficients.estimate ≈ StatsAPI.coef(native)
    grid = DataFrame(x=[-1., 0, 1])
    predictions = predict_regression(result, grid)
    expected = StatsAPI.predict(native, grid; interval=:confidence)
    @test predictions.prediction ≈ expected.prediction
    @test predictions.lower ≈ expected.lower
    @test predictions.upper ≈ expected.upper
    @test all(0 .< predictions.lower .< predictions.upper .< 1)
    link_predictions = predict_regression(result, grid; scale=:link)
    @test 1 ./ (1 .+ exp.(-link_predictions.prediction)) ≈ predictions.prediction
    @test regression_test(result; coefficients="x").pvalue ≈ result.coefficients.pvalue[2]
    reduced = compute_regression(table, @formula(y ~ 1); model=:glm, family=Binomial())
    comparison = compare_models(reduced, result)
    @test comparison.statistic ≈ 2 * (StatsAPI.loglikelihood(native) - StatsAPI.loglikelihood(reduced.backend))
    @test_throws ArgumentError compare_models(reduced, result; test=:f)
    table.exposure = collect(range(0.1, 0.3; length=60))
    offset = compute_regression(table, formula; model=:glm, family=Binomial(), offset=:exposure)
    offset_grid = DataFrame(x=[0.], exposure=[0.2])
    @test only(predict_regression(offset, offset_grid).prediction) ≈ only(StatsAPI.predict(offset.backend, offset_grid; offset=[0.2]))
    @test_throws Exception predict_regression(offset, grid)
end

@testset "regmark scope, reuse, and plots" begin
    table = DataFrame(x=repeat(collect(1.:12.), 4), group=repeat(["A", "B"], inner=12, outer=2),
        site=repeat(["north", "south"], inner=24),
        y=[site + 2 + 3value + group * value + sin(value) for site in 1:2 for group in 0:1 for value in 1:12])
    formula = @formula(y ~ x * group)
    spec = data(table) * mapping(:x, :y; color=:group, col=:site) * regmark(formula)
    results = analysis(spec)
    @test results isa AnalysisCollection
    @test length(results) == 2
    @test all(result -> length(result.rows) == 24, results.results)
    @test results[(col="south",)].rows == collect(25:48)
    @test nrow(statistical_table(results)) == 8
    reused = analysis(data(table) * mapping(:x, :y; color=:group, col=:site) * regmark(formula; result=results))
    @test reused === results
    shared_spec = data(table) * mapping(:x, :y; color=:group, col=:site) * regmark(@formula(y ~ x * group + site); fit_scope=:all)
    shared = analysis(shared_spec)
    @test shared isa RegressionResult
    @test length(shared.rows) == 48
    @test_throws ArgumentError analysis(spec * visual(SRegression))
    @test_throws ArgumentError regmark(formula; unsupported=true)
    @test_throws ArgumentError draw(spec)
    @test_throws ArgumentError draw(spec * visual(SBoxPlot))
    figure = draw(spec * visual(SRegression; result=results))
    plots = [plot for entry in figure.grid for plot in entry.axis.scene.plots if plot isa SRegression]
    @test length(plots) == 4
    @test all(plot -> any(result -> statistical_results(plot; format=:raw) === result, results.results), plots)
    @test count(plot -> !isempty(plot.regression_label[]), plots) == 2
    @test all(plot -> length(plot.observed_x[]) == 12, plots)
    shared_figure = draw(shared_spec * visual(SRegression; result=shared))
    @test sum(count(plot -> plot isa SRegression, entry.axis.scene.plots) for entry in shared_figure.grid) == 4
    result = results[(col="north",)]
    _, _, regression = sregression(table.x[1:24], table.y[1:24]; result, predictor=:x, at=(group="A",))
    @test statistical_results(regression; format=:raw) === result
    backend = result.backend
    regression.color = :orange
    @test statistical_results(regression; format=:raw).backend === backend
    _, axis, coefficient = scoefficient(result; show_intercept=false)
    @test length(coefficient.coefficient_estimates[]) == 3
    @test statistical_results(coefficient; format=:raw) === result
    @test axis.yticks[][2] == result.coefficients.term[2:end]
    @test_throws Exception sregression(table.x, table.y; result, predictor=:x)
    mktempdir() do directory
        Makie.save(joinpath(directory, "regression.svg"), figure)
        @test filesize(joinpath(directory, "regression.svg")) > 1000
    end
    missing_table = copy(table)
    missing_table.covariate = Union{Missing,Float64}[cos(index) for index in 1:48]
    missing_table.covariate[2] = missing
    missing_spec = data(missing_table) * mapping(:x, :y; color=:group, col=:site) *
        regmark(@formula(y ~ x * group + covariate))
    missing_figure = @test_logs (:warn, r"Removed 1") draw(missing_spec * visual(SRegression; at=(covariate=0.,)))
    @test sum(length(plot.observed_x[]) for entry in missing_figure.grid for plot in entry.axis.scene.plots if plot isa SRegression) == 47
end

@testset "LMM fixed-effect inference" begin
    table = DataFrame(subject=repeat(string.(1:10), inner=8), x=repeat(collect(1.:8.), 10),
        y=[3 + 1.5value + 0.8subject + sin(value * subject) for subject in 1:10 for value in 1:8])
    formula = @formula(y ~ x + (1 | subject))
    result = compute_regression(table, formula; model=:lmm)
    @test result.coefficients.estimate ≈ StatsAPI.coef(result.backend)
    @test result.metadata.reml == false
    grid = DataFrame(x=[2., 4., 6.])
    predictions = predict_regression(result, grid)
    @test predictions.prediction ≈ result.coefficients.estimate[1] .+ result.coefficients.estimate[2] .* grid.x
    @test all(predictions.lower .< predictions.prediction .< predictions.upper)
    @test regression_test(result; coefficients="x").pvalue ≈ result.coefficients.pvalue[2]
    reduced = compute_regression(table, @formula(y ~ 1 + (1 | subject)); model=:lmm)
    @test compare_models(reduced, result).test == :lr
    reml = compute_regression(table, formula; model=:lmm, fit_options=(REML=true,))
    @test_throws ArgumentError compare_models(reduced, reml)
end
