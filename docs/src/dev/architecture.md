# Choose the right extension layer

Before writing a recipe, answer four questions:

1. What is the statistical unit: independent observations, paired objects, or counts?
2. Where does the comparison family end: facet, condition, or entire input?
3. When do raw values become visual encodings? Inference must precede that step.
4. Does the graphic need independent axes? If so, prefer a template.

| Responsibility | Owner | Not responsible for |
| :--- | :--- | :--- |
| Category domains, native attributes, AoG contracts | AoGRecipeUtil | Guessing study design |
| Sample and cell inference | AsteroG statistics | Inferring keys from positions |
| Position, shape, fill | Makie recipe | Changing comparison families |
| Raw mappings → derived fields | AoG analysis | Testing scaled colors |
| Axes, layout, identity alignment | Template | Pretending to be one visual |

AoG `+` overlays layers. A Makie recipe may own several primitives, but that does
not make it the appropriate owner of several independently scaled axes.

## Two recipe pipelines

```text
groups + observations + test/alpha/result + aligned attributes
  → one missing-row mask + type narrowing
  → prepare_statistics! → SampleContext
  → sample_positions + sample_values → body
  → GroupAnchors → draw_statmarks!

rows + columns + counts + test/result
  → prepare_cells! → CellContext
  → body + CellAnchors + fill colors
  → draw_cellmarks!
```

Inherit `statistical_attributes()`, prepare the inputs, draw the body, and attach
marks. If error intervals or density tails exceed raw observations, supply matching
`GroupAnchors`; annotation layout must not assume every body is a boxplot.

## Reactive boundaries

Register statistics as an upstream computation and style/layout as downstream nodes.
Read `clean_color`, `clean_markersize` and other available cleaned attribute nodes
when consuming row-aligned styles. A style update that changes only colors reuses
the context; introducing or removing a missing style value changes the retained
sample and therefore recomputes inference. Custom sample recipes must declare their
argument types before Makie's dimension conversion, as shown in the sample tutorial.
Update related inputs atomically with `Makie.update!` to avoid inconsistent lengths.
Preserve the original argument form: a matrix-only bubble uses
`Makie.update!(plot; arg1=new_matrix)`, while a three-argument bubble must update its
three corresponding inputs. Do not change argument arity on an existing plot.

Multi-panel templates rebuild on structural changes. Ordinary style changes remain
available through returned axis/plot handles. This explicit boundary avoids hidden
state synchronization across multiple axes.

## Adapter, analysis, or template?

Use an AoG aesthetic/merge contract for sample recipes receiving valid categories
and numerical observations. Use an **analysis** when inference produces a new field
that should train color/size scales. Use a **template** for independently ordered axes.
Start with [a mean-and-spread sample recipe](sample_recipe.md) to learn the shared
statistical protocol and its AoG contract. Then build [a cell recipe using the
SBubble design](statistical_recipe.md), where inference supplies visual channels,
and [a rank-shift template](composite_recipe.md), where several axes form one figure.
