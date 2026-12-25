# API Reference

These entries come directly from exported source docstrings. For a guided reading
order, start with [results](../concepts/results.md), then
[statistical controls](../analysis/controls.md), [sigmark](../analysis/sigmark.md),
and [regression](../analysis/regression.md). Recipe-specific pages include their
parameter reference beside executed examples and rendered output.

## Find an Interface

| Responsibility | Main entry points |
|---|---|
| Declare and consume | `sigmark`, `regmark`, `analysis` |
| Compute inference | `compute_stats`, `compute_cell_stats`, `compute_regression`, `compute_correlation` |
| Inspect results | `statistical_results`, `statistical_table`, `statistical_report`, `AnalysisResult`, `AnalysisCollection` |
| Extend sample methods | `TestAdapter`, `register_test!`, `test_info`, `list_tests` |
| Model inference and prediction | `regression_test`, `compare_models`, `predict_regression` |
| Model effects and diagnostics | `regression_effects`, `regression_contrast`, `regression_diagnostics`, `regdiagnostics` |
| Build statistical bodies | `statistical_attributes`, `prepare_statistics!`, `draw_statmarks!` |
| Build cell bodies | `cell_attributes`, `prepare_cells!`, `draw_cellmarks!` |
| Compose figures | `statbubble`, `count_bubbles`, `srankshift`, `sscatterstats`, `criteria_panel` |
| Prepare geometry | `sample_context`, `sample_anchors`, `cell_context`, `prepare_rankshift` |
| Appearance and cleaning | `theme_asterog`, `mapclean`, `format_pvalue`, `p_to_stars` |

The page outline and site search also include the concrete recipe types and their
non-mutating/mutating plotting functions.

## Exported interfaces

```@autodocs
Modules = [AsteroG]
Order = [:module, :type, :function, :constant]
Private = false
```

## [Makie.Linestyle](@id Makie.Linestyle)

Inherited native attributes refer to this Makie type, not an AsteroG type.
Prefer `linestyle=:solid`, `:dash`, or `:dot` for ordinary use. Native recipe
attributes remain governed by Makie's documented rendering contracts.
