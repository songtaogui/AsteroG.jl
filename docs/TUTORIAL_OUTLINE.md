# AsteroG Documentation: Tutorial Structure

**Explicit statistics. Composable graphics.**

This outline defines a user-facing learning journey, chapter contents, worked
examples, and visual deliverables. It is a documentation blueprint, not a claim
that the proposed pages already exist. Page paths below are proposed destinations.

## Learning Paths

| Reader's goal | Recommended path |
|---|---|
| Make a useful statistical figure now | Quick Start → Choose a Statistical Graphic → the relevant recipe |
| Understand exactly what a figure tests | Why AsteroG? → The Analysis Lifecycle → Statistical Decisions → the relevant analysis chapter |
| Explore before choosing a visualization | Results You Can Inspect and Reuse → Exploring with `sigmark` → Plotting the Same Analysis |
| Compare fitted relationships | Formula-Based Regression → Comparing Slopes → Regression Graphics |
| Add a statistical method | The Analysis Lifecycle → Registering a Test → Adapter Validation |
| Build a reusable visualization | Statistical Recipe Design → A Minimal Sample Recipe → Cell Recipes or Composite Templates |

The registry tutorial is an early, optional hands-on branch. Users do not need to
register a test, construct result structs, or write a recipe to use AsteroG.

## Site Navigation

```text
Home
Quick Start
Understand AsteroG
Statistical Analysis
Statistical Graphics
Extend AsteroG
Reference
```

The home page provides a short introduction, a compact installation block,
selected figures, and clear routes to Quick Start, Analysis, Graphics, and
Extension tutorials. It does not repeat a general Makie installation or export
manual. Preserve the existing logo and user-edited installation instructions.

## Quick Start — A Small Tour with Real Results

**Page:** `tutorials/quickstart.md`

**Outcome:** Load Palmer penguins, explore an analysis, inspect its result, and
reuse it in several expressive graphics without changing the statistical question.

1. **Meet the Penguins** — load the table and introduce the columns used in the tour.
2. **Your First Statistical Boxplot** — compare body mass across species with an
   explicit primary test and compatible post-hoc method.
3. **Explore First, Draw Second** — build `data * mapping * sigmark`, consume it
   with `analysis`, inspect the REPL output, then reuse the result in a visual.
4. **One Question per Panel** — compare female and male penguins within each
   species using facets; inspect the three keyed results.
5. **Change the Graphic, Keep the Analysis** — switch from boxes to rainclouds
   or bars with independent black swarm points.
6. **Look Inside a Distribution** — show a density with mean and median lines;
   distinguish descriptive summaries from a test against an explicit reference.
7. **From Counts to Cells** — construct an island-by-species count display and
   demonstrate a statistical bubble encoding with clear channel meanings.
8. **Compare Relationships, Not Separate p-Values** — fit a joint interaction
   model with `regmark`, inspect coefficients, and draw group-specific curves.
9. **Where to Go Next** — links organized by the reader's scientific question.

**Visuals:** A compact opening gallery plus the resulting figure beside each
example. Keep the main route short; put alternative parameters in expandable
examples. Explain missing-row reports without requiring an initial blanket
`dropmissing`. Penguin analyses are illustrations, not causal conclusions.

## Part I — Understand AsteroG

### 1. Why Statistical Graphics Need More Than Stars

**Page:** `concepts/why-asterog.md`

- The gap between a plotted distribution and a precisely defined comparison.
- Why inference belongs in the AlgebraOfGraphics workflow.
- What AsteroG adds to Makie, AoG, and statistical backends.
- Explicit comparison families, reusable results, and extensible graphics.
- What AsteroG does not do: validate a study design or make assumptions disappear.

**Visual:** One dataset shown as an unannotated distribution, a clearly specified
comparison, and a reusable result rendered with a different geometry.

### 2. A Grammar for Data, Questions, Results, and Graphics

**Page:** `concepts/architecture.md`

- Data columns, visual mappings, and statistical roles are different concepts.
- The lifecycle: declare → prepare → plan → execute → inspect → render.
- `sigmark` and `regmark` declare questions; `analysis` consumes declarations.
- `compute_stats`, `compute_cell_stats`, and `compute_regression` provide direct entry points.
- Recipes consume statistical context; composition does not invent hypotheses.
- Responsibilities of AsteroG, AoG, AoGRecipeUtil, Makie, and backend packages.
- Result types: `AnalysisResult`, `ConditionalResult`, `AnalysisCollection`,
  `CellResult`, `CellCLDResult`, and `RegressionResult`.
- Recognizing a Makie recipe, an AoG layer, and a multi-axis `PanelResult`.

**Visuals:** A lifecycle diagram and a responsibility diagram. Use public
interfaces as landmarks rather than turning the chapter into a source-code tour.

### 3. Results You Can Inspect, Keep, and Reuse

**Page:** `concepts/results.md`

- Obtain a result through computation rather than constructing its fields manually.
- Read the REPL summary, analysis plan, backend objects, and row provenance.
- Retrieve one panel with `results[(col="Adelie",)]`.
- Use `statistical_results` and `statistical_table`; select supported components.
- Keep a result in a variable and reuse it across compatible graphics.
- Understand validation: sample-result keys/counts are checked, but they do not
  prove that observation values are unchanged; regression reuse checks more inputs.
- Separate result reuse from persistence: export portable tables and retain the
  data, formula, settings, and package versions needed to reproduce a fit.
- Do not imply a version-stable on-disk serialization format for backend objects.

**Example:** One analysis, a table, two plots, and one deliberately incompatible
reuse attempt with an explained error.

### 4. The Suspiciously Optimistic Test

**Page:** `tutorials/register-a-test.md`

**Subtitle:** “Congratulations: everything is significant. Unfortunately, our test is imaginary.”

1. State that a constant small p-value is not a valid statistical test.
2. Define a tiny demonstration backend that records sample sizes.
3. Create a `TestAdapter` with `kind=:twosample`, `run`, and `summarize`.
4. Return the fabricated `pvalue`; use `missing` for quantities not computed.
5. Register a distinctive name such as `:demo_always_significant`, with a display
   name, description, and alias that clearly identify it as a demonstration.
6. Discover it through `list_tests` and `test_info`.
7. Run it through `compute_stats`, then through `sigmark |> analysis`.
8. Reuse the result in a plot labeled **“Demonstration only — fabricated p-values.”**
9. Show that schema validation cannot establish statistical validity.
10. Replace the toy callbacks with a genuine backend adapter and explain its contract.
11. Remove the demonstration registration in a `finally` block.

**Output:** Formatted result, exported table, and visibly labeled demonstration
figure. Keep this example out of the scientific gallery and default registry.

## Part II — Statistical Analysis

### 5. Statistical Decisions and Shared Controls

**Page:** `analysis/controls.md`

- `test` specifies the primary method; `posthoc` specifies a compatible follow-up.
- Explain the implemented `:auto` decision table, including one-sample behavior
  without a null. Automatic dispatch is not automatic assumption checking.
- `siglevel` controls rejection; `conflevel` controls interval coverage.
- `alternative`, `null`, `order`, `reference`, `paired`, and `id` express the question.
- `comparisons` defines a family; `adjust` controls supported corrections.
- Separate raw and adjusted p-values, effects, statistics, and interval scopes.
- `test_options` forwards documented backend-specific controls.
- Precedence: explicit result → explicit visual statistical controls → declaration
  controls → defaults; explain warnings and validation that still applies.
- Distinguish sample controls, cell-specific controls, and regression controls;
  a common workflow does not mean every keyword fits every input kind.

**Examples:** Parameter contrasts that change one decision at a time, with result
tables showing the change. Link to HypothesisTestsExtra for method details.

### 6. Exploring with `sigmark`

**Page:** `analysis/sigmark.md`

- Build a lazy declaration and consume it with `analysis`.
- Refine the question, inspect the result, then attach a compatible visual.
- Compare direct vector/table calls with AoG declarations.
- Reuse a result explicitly rather than implying that `draw` caches a prior `analysis` call.
- Distinguish inference controls from bracket, label, color, and geometry controls.
- Explain supported mapping transformations and unsupported wide/pregrouped inputs.

### 7. Missing Observations and Statistical Identity

**Page:** `analysis/missing-data.md`

- `dropmissing=true`, synchronized filtering, and strict `dropmissing=false`.
- Used columns versus irrelevant columns containing missing values.
- `mapclean` for post-mapping cleaning, including ordinary AoG visuals.
- Paired observations require identity alignment, not positional truncation.
- Regression complete cases follow formula, weight, and offset inputs.
- Missing facet identifiers, empty groups, and nonfinite values have distinct rules.
- Inspect retained and dropped rows where the result exposes them.

**Visual:** A row-alignment diagram and before/after sample-size tables.

### 8. One Sample: Compare a Distribution with a Reference

**Page:** `analysis/one-sample.md`

- `:one_sample_t`, `:sign`, and `:one_sample_signed_rank`.
- Mean, median, and symmetric-location questions are not interchangeable.
- Explicit null values, alternatives, intervals, and minimum sample sizes.
- Descriptive-only mode and one-variable `sigmark` declarations.
- Connect results to `SDensity` and `SHistogram`.

**Examples:** A clearly hypothetical reference mass and a synthetic asymmetric
sample. Do not advertise unimplemented variance or goodness-of-fit adapters.

### 9. Two Samples: Independent and Paired Comparisons

**Page:** `analysis/two-sample.md`

- Independent means: `:welch_t` and `:student_t`.
- Independent ranks: `:mann_whitney`.
- Matched observations: `:paired_t`, `:wilcoxon_signed_rank`, and `:paired_sign`.
- Explicit IDs, shuffled rows, unmatched observations, and duplicate-ID failures.
- Directional hypotheses and the role of comparison order.
- Distinguish a distributional test from a universal “median test.”

**Examples:** Penguin sex comparisons and synthetic before/after measurements.

### 10. Several Groups: Omnibus Tests and Follow-Up Questions

**Page:** `analysis/multiple-groups.md`

- `:anova`, `:welch_anova`, and `:kruskal_wallis`.
- Supported follow-ups: `:tukey`, `:tamhane`, `:dunn_bonferroni`,
  `:dunn_sidak`, and `:nemenyi`, with compatibility and interval availability.
- Omnibus-only versus explicit post-hoc analysis; explain the implemented policy
  rather than implying a hidden significance gate.
- CLD letters summarize non-rejections; shared letters do not establish equivalence.

**Visual:** The same species comparison shown with an overall annotation,
pairwise brackets, and a CLD where supported.

### 11. Compare Exactly the Groups You Mean

**Page:** `analysis/comparison-families.md`

- Explicit key pairs, `:pairwise`, `:adjacent`, `:reference`, and `:none`.
- Reference-group selection and the consequences of group order.
- Multiple two-sample comparisons versus an omnibus-plus-post-hoc workflow.
- Correction scope, duplicate pairs, and empty families.
- Jonckheere–Terpstra via `:jonckheere_terpstra`: ordered trends are a different question.
- Ordered categorical responses versus ordered comparison groups.
- Require experimental order for trends and adjacent comparisons; never infer it
  from alphabetical display order.

**Visual:** A comparison graph beside each family and its result table.

### 12. Facets, Dodge, and Conditional Questions

**Page:** `analysis/partitions.md`

- Facets partition observations; category and dodge roles define within-panel comparisons.
- `compare=:groups` versus `compare=:dodge`, with matching `within` semantics.
- Three penguin species panels, each containing a sex comparison.
- A synthetic crossed design demonstrating both comparison directions.
- Categorical color partitions a one-sample analysis but is styling for grouped samples.
- Keyed collections, conditional families, and reuse in drawings.
- Corrections apply within families, not automatically across facets.
- Reject missing panel keys, insufficient comparison groups, and ambiguous graphical `group` mappings.

**Visual:** A facet/category/dodge diagram and two plots of the same crossed design.

### 13. Counts, Contingency Cells, and Component Comparisons

**Page:** `analysis/contingency.md`

- Count-table identities, margins, and integer-count requirements.
- `compute_cell_stats` and the matrix entry point of `compute_stats`.
- Cell-wise inference versus component-wise row-proportion comparisons.
- `CellResult` versus `CellCLDResult`; raw/adjusted values and valid exports.
- Why a CLD result has no unique per-cell p-value.
- Distinguish contingency analysis from classifier accuracy metrics.

**Visual:** A keyed count table rendered as a heatmap, bubble plot, and proportion
plot, with captions explaining which encodings are statistically comparable.

### 14. Formula-Based Regression with `regmark`

**Page:** `analysis/regression.md`

- `compute_regression` and `data * mapping * regmark |> analysis`.
- Formula terms, categorical contrasts, interactions, and explicit model choice.
- LM, GLM family/link selection, weights, offsets, and backend fitting options.
- `fit_scope=:panel` versus `:all`; color selects curves, not independent fits.
- Inspect `RegressionResult`, coefficient tables, and fitted backend objects.
- Reuse validation and the cost of silently changing complete-case samples.

**Examples:** Penguin measurements for LM; clearly synthetic binary/count data
for GLM examples. Explain backend package requirements at first use.

### 15. Are the Slopes Different?

**Page:** `analysis/regression-comparisons.md`

- Common slopes versus `x * group` interactions.
- `regression_test` with exact coefficient names and contrast matrices.
- `compare_models` for nested models on matching observations.
- LM F tests and GLM likelihood-ratio comparisons.
- Why “significant in A, not significant in B” is not a difference test.

**Visual:** Fitted group curves alongside the interaction coefficient and its interval.

### 16. Mixed Models and Prediction Boundaries

**Page:** `analysis/mixed-models-and-prediction.md`

- Synthetic repeated observations and an explicit random-intercept formula.
- `model=:lmm`, ML versus REML, and valid fixed-effect model comparisons.
- Fixed-effect asymptotic inference, optimizer checks, and singular-fit warnings.
- `predict_regression`, explicit grids, covariate settings, and new offsets.
- Response/link scales and pointwise mean confidence intervals.
- Population LMM predictions are not conditional subject predictions.
- No claim of GLMM, simultaneous bands, future-observation prediction intervals,
  or random-variance boundary testing.

## Part III — Statistical Graphics

### 17. Choose a Statistical Graphic

**Page:** `graphics/overview.md`

- Choose the question first, then the geometry and annotation.
- A shared result can support several compatible graphical representations.
- Separate observations, statistical summaries, and annotation layers.
- Explain when to use a recipe, a layer composition, or a multi-axis template.
- A visual selection matrix linking every recipe to its data shape and result type.

### 18. Plotting the Same Analysis

**Page:** `graphics/shared-interface.md`

- Direct Makie functions and AoG `visual` entry points.
- Shared statistical controls, explicit `result`, and retrieval from plots.
- Brackets, CLD, overall labels, `label_format`, and `show_ns` where supported.
- Statistical decisions versus display filtering.
- Orientation, group positions, independent swarm colors, and annotation sizes.
- Cell text contrast and distinct statistical/aesthetic encodings.
- A short recipe-protocol diagram; link to the full extension walkthrough.

### 19. Recipe Atlas

Each recipe receives its own searchable page, not merely a gallery thumbnail.

| Family | Pages and public entry points | Essential demonstrations |
|---|---|---|
| One-variable distributions | `graphics/recipes/density.md`: `SDensity`; `histogram.md`: `SHistogram` | Mean/median guides, explicit reference tests, annotation choices |
| Grouped distributions | `boxplot.md`: `SBoxPlot`; `violin.md`: `SViolin` | Overall versus brackets/CLD; facets and orientation |
| Individual observations | `beeswarm.md`: `SBeeSwarm`; `bar-swarm.md`: `SBarSwarm`; `rainclouds.md`: `SRainClouds` | Independent point styling, summaries, readable marks |
| Group summaries | `barplot.md`: `SBarPlot`; `errorbar.md`: `SErrorBar` | Explain the actual summary/error definition and avoid confusing it with test CIs |
| Cell graphics | `heatmap.md`: `SHeatmap`; `proportion.md`: `SProportion`; `sankey.md`: `SSankey` | Counts, cell inference, component CLD, contrast-aware labels |
| Statistical bubbles | `bubble.md`: `SBubble`, `statbubble`, `count_bubbles` | Swap size/color/text encodings; marker controls; invalid CLD p-value channels |
| Fitted relationships | `regression.md`: `SRegression` | Joint group curves, prediction grids, bands, coefficient-specific annotations |
| Coefficient inference | `coefficient.md`: `SCoefficient` | Term selection, intercept visibility, reference line, link-scale coefficients |

**Standard page structure:**

1. Question and suitable data.
2. A complete minimal example and its rendered result.
3. Statistical inputs, result compatibility, and default behavior.
4. Recipe-specific parameters with defaults, valid choices, and meaning.
5. Two or three controlled variations showing important options.
6. Facets, orientation, and AoG integration where supported.
7. Retrieving results and avoiding common interpretation mistakes.
8. Relevant Makie primitive documentation and a self-contained API docstring.

### 20. Rank Shifts and Coordinated Panels

**Page:** `graphics/rank-shift.md`

- `prepare_rankshift`, `RankLinks`, `srankshift`, and `srankshift!`.
- Stable identities, summary/ranking choices, ties, and missing items.
- Select supported left/right distribution bodies and inspect side-specific results.
- Inward-facing category axes, labels, and connection endpoints.
- Explain the actual statistical scope: ranking links do not themselves test rank changes.
- Distinguish a `PanelResult` from an ordinary AoG layer.

**Visual:** Box/box and mixed-body panels with matching identities highlighted.

### 21. Building Figures from Existing Components

**Page:** `graphics/composition.md`

- `cell_annotations`, `contingency_layers`, and `contingency`.
- `SplitTile` and `splitcells` for coordinated cell displays.
- `prepare_criteria` and `criteria_panel` for explicitly evaluated conditions.
- Align identities before positions; keep legends and color meanings consistent.
- Do not imply statistical inference for descriptive components.

### 22. Themes, Legibility, and Honest Encodings

**Page:** `graphics/appearance.md`

- `theme_asterog`, classic-style axes, readable text, and local overrides.
- Independent distribution/point/annotation colors.
- Color, marker shape, area, and text as different channels.
- Consistent scales across panels and accessible alternatives to color alone.
- Emphasize scientific legibility rather than a generic Makie styling manual.

## Part IV — Extend AsteroG

### 23. The Statistical Recipe Contract

**Page:** `extending/recipe-contract.md`

- Reuse preparation, inference, result retrieval, and annotation machinery.
- `StatisticalRecipeSpec`, `statistical_spec`, and shared attribute helpers.
- `prepare_statistics!`, `SampleContext`, `sample_anchors`, and `draw_statmarks!`.
- Data updates versus style updates: when computation should run.
- AoG aesthetics, mandatory attributes, and explicit comparison roles.
- Show the shared sample and cell protocols without pretending regression fitting
  uses exactly the same preparation function.

### 24. Build a Minimal Statistical Sample Recipe

**Page:** `extending/sample-recipe.md`

**Worked project:** A simple group-summary dot recipe with reusable statistical marks.

Define the body → add shared attributes → prepare statistics → draw the body →
place marks → declare AoG roles → retrieve results → test updates and partitions.

**Visuals:** The plain body, its statistical version, and a faceted example.
Keep each code increment runnable and end with the complete implementation.

### 25. Build a Cell Recipe: From Tables to Statistical Bubbles

**Page:** `extending/bubble-recipe.md`

- Stable cell keys and `CellTable` rather than implicit matrix positions.
- `CellContext`, `prepare_cells!`, cell anchors, and `draw_cellmarks!`.
- Validate and route count/p-value/label encodings separately from the test.
- Explain size, shape, and color controls and CLD-specific restrictions.
- Use AoGRecipeUtil contracts for the applicable preparation/composition stages.
- Keep count aggregation in a wrapper instead of coupling it to bubble geometry.

**Visual:** A progression from raw counts to keyed cells, statistical results,
bubbles, and an AoG count-aggregation wrapper.

### 26. Build a Composite Template: Rank Shift

**Page:** `extending/rank-shift-template.md`

- Decide why this is a multi-axis template, not one oversized Makie recipe.
- Prepare identities and rankings once; compute each side's statistics explicitly.
- Reuse distribution bodies and `RankLinks` without duplicating their logic.
- Coordinate axes, inward labels, connection geometry, and style ownership.
- Return a structured `PanelResult` with accessible handles and results.
- Test reordering, ties, unequal membership, supported body choices, and resizing.

**Visual:** An exploded panel diagram followed by the assembled figure.

### 27. Extension Validation and Custom Backends

**Page:** `extending/validation.md`

- Revisit the optimistic test as an example of schema validity without scientific validity.
- Check p-value ranges, unavailable fields, method metadata, and aliases.
- Compare real adapters against their backend on controlled inputs.
- Test missing values, paired alignment, invalid keys, ordering, facets, and reuse.
- Test reactive updates: a color change must not silently refit a model.
- Explain regression backend responsibilities and optional-package extensions
  separately from `register_test!`; the sample registry is not a model registry.
- Distinguish tests of inference from tests of geometry and rendering.

## Part V — Reference

### 28. Cheat Sheet

**Page:** `reference/cheatsheet.md`

Two compact sheets: **Everyday Analysis** and **Recipe Development**.

- Task → minimal idiom → result type → next step.
- One-sample, two-sample, paired, post-hoc, selected pairs, facets, and dodge.
- `sigmark`/`regmark` → `analysis` → compatible visual.
- Result/table extraction, missing controls, and explicit group order.
- Regression formulas, interaction tests, prediction grids, and coefficient plots.
- Sample, cell, and template extension entry points.
- A small “Do not confuse” box: `siglevel`/opacity, omnibus/post-hoc,
  group/subject identity, fitted-mean CI/prediction interval, CLD/equivalence.

### 29. Supported Methods and Capabilities

**Page:** `reference/capabilities.md`

- Generate sample-test names, aliases, and metadata from `list_tests`/`test_info`.
- Separate sample adapters, post-hoc methods, cell methods, and regression backends.
- Tabulate input shapes, pairing, alternatives, required controls, and result types.
- List supported plotting/composition routes and explicit limitations.
- Do not equate backend availability with an implemented AsteroG adapter.

### 30. Troubleshooting and Interpretation

**Page:** `reference/troubleshooting.md`

- Wrong input kind, incompatible follow-up, unsupported mapping, and missing group.
- Duplicate subject IDs, inconsistent order, and mismatched reusable results.
- Missing prediction covariates, incompatible model comparisons, and singular fits.
- Dependency/precompilation issues: fresh processes and a consistent environment.
- Warnings explain a decision; they are not proof that an analysis is appropriate.

### 31. Glossary

**Page:** `reference/glossary.md`

Observation, subject ID, comparison group, family, partition, facet, dodge,
omnibus test, post-hoc comparison, adjusted p-value, effect, CLD, link scale,
fixed effect, prediction grid, statistical recipe, composition, and template.

### 32. API Reference

**Pages:** `reference/api/analysis.md`, `results.md`, `registry.md`,
`regression.md`, `recipes.md`, `composition.md`, and `extensions.md`.

Group public docstrings by task, retain full parameter documentation, and link
to the relevant tutorial. Cover every exported function/type, including mutating
plotting variants. The API reference complements, rather than replaces, worked tutorials.

## Example and Figure Strategy

- **Recurring datasets:** Palmer penguins for independent-group examples;
  synthetic matched observations for pairing; an explicit ordered-dose dataset
  for trends; count tables for cell analyses; synthetic repeated subjects for LMM.
- **Reproducible execution:** Evaluate examples in the documentation environment,
  with deterministic data or fixed seeds and explicit optional backend imports.
- **Paired code and output:** Show code, a rendered figure or result excerpt,
  and a short interpretation together. Every recipe page has an actual figure.
- **Parameter studies:** Hold data and analysis fixed when illustrating geometry;
  hold geometry fixed when illustrating statistical choices.
- **Output formats:** Prefer SVG for plots and diagrams; use PNG where rendering
  density warrants it. Provide descriptive captions and meaningful alternative text.
- **No output drift:** Generate displayed results and figures from the shown code;
  do not hand-type p-values or fabricate example screenshots.
- **Isolated demonstrations:** Clean up custom registrations and theme changes;
  no later example should depend on an earlier page's hidden mutable state.
- **Evidence boundaries:** Caption simulated data, hypothetical nulls, fabricated
  tests, unadjusted results, and conditional versus marginal interpretations clearly.

## Editorial and Coverage Checklist

- Use English throughout, including figure labels and explanatory comments.
- Begin each chapter with a user question and end with a concrete outcome.
- Introduce each concept before requiring it in a longer example.
- Keep the Quick Start a guided tour; reserve exhaustive choices for topic pages.
- Explain defaults, statistical scope, and important failure cases alongside options.
- Keep all recipe pages at least as informative as their docstrings.
- Cross-link backend method documentation without outsourcing AsteroG usage instructions.
- Preserve the existing logo and installation wording when building the new home page.
- Verify public API coverage and current support before publishing capability tables.
- Publish complete chapters, not empty navigation targets; this outline alone does
  not replace the current site's navigation or create broken links.
