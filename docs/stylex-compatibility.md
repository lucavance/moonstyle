# StyleX compatibility

Reviewed on 2026-11-29 against the published
[StyleX 0.19.2 release](https://github.com/meta/stylex/releases/tag/0.19.2),
commit `d7e6174c5384c64b87bc5fde1f57eedd7c11c5aa`. The isolated oracle pins this
release. Upstream main changes are reviewed separately and do not silently
change the compiler baseline, semantic lock or CSS data dependencies.

## API families and evidence

These rows map concepts to executable MoonBit behavior. An available entry
point does not imply support for every upstream option or CSS grammar.

| StyleX family | MoonStyle behavior | Scope and repository evidence |
| --- | --- | --- |
| `create` | `rule`, `sheet`, `registry` | Native extraction; [property tests](../tools/check-codegen.mbtx), [Rabbita example](../validation/examples/styles/styles.mbt) |
| `props` | `compose`, checked dynamic mappings | Application-order composition; [runtime tests](../src/runtime/runtime_wbtest.mbt) |
| `attrs` | Rabbita `attrs` / `try_attrs` | Rabbita is Tier-1; [adapter tests](../src/rabbita/rabbita_wbtest.mbt) |
| `defineVars` | `VariableScope`, `token_definition` | Typed defaults, aliases, computed values and ordered media, supports and container conditions. [Cross-package tests](../src/token_graph_test.mbt) |
| `createTheme` | `theme`, `Token::with_value`, `tokens=` | Literal, computed and conditional overrides with scoped recomputation. [Three-browser example](../validation/examples/theme_button/button.mbt) |
| `when.*` | Typed pseudo, media, supports, container and marker conditions | Reviewed selectors; [condition regressions](../src/upstream_regressions_test.mbt); arbitrary selector parity is not claimed |
| `keyframes` | Typed `frame` / `keyframes` | [Animation and value examples](../src/common_values.mbt.md) |
| `viewTransitionClass` | Stable identifiers and four pseudo style groups | [View-transition tests](../src/view_transition_test.mbt) |
| `positionTry` | `position_try_rule` | 39 reviewed descriptors; [tests](../src/position_try_test.mbt) |
| `firstThatWorks` | Ordered typed fallback builders | [Fallback and identity tests](../src/theme_paint_test.mbt) |
| `types.*` | Explicit `Token::registered` / `DynamicSlot::registered` | Partial: Color, Length, Number; [registration tests](../src/property_registration_test.mbt), [cross-module checks](../src/extract/property_registration_wbtest.mbt) |
| `defineConsts` | Ordinary MoonBit constants and functions | Native language alternative; no JavaScript evaluator |
| `env.*` | Explicit MoonBit parameters / build inputs | Native language alternative; no implicit JavaScript build environment |
| `@stylexjs/atoms` | Outside the authoring target | MoonBit Rule/IR remains the single extraction path |

Eleven API families have corresponding entry points, two use native language
alternatives, and one is outside scope. This is a classification of 14 families,
not a project completion percentage. For example, registration implements three
of the thirteen syntax categories currently listed in the
[StyleX types reference](https://stylexjs.com/docs/api/javascript/types).

## CSS and resolution boundaries

The generated metadata covers **392 of 842 WebRef properties (46.6%)**.
The remaining classifications are 216 unsupported grammars, 227 unsafe-only
properties and seven deprecated properties. This measures property names,
not the fraction of all valid CSS values or browser support.

The `daily-css-v1` profile adds `isolation`, `vertical-align`, `white-space`,
`text-wrap`, `will-change` and `font-variation-settings`. Its metadata explicitly
records excluded syntax. Vertical offsets and font axes are static;
will-change accepts reviewed hints; compound whitespace/wrapping grammars are
not exposed wholesale. Data versions stay fixed independently of StyleX.

The semantic lock tests 392 typed property representatives and one supplemental
font shorthand using **application-order**. StyleX 0.19.2 defaults to
property-specificity. On November 19 upstream main switched the default to
application-order. MoonStyle selects application-order explicitly in its
released-compiler tests. [Upstream change](https://github.com/meta/stylex/pull/2056)
Per-declaration named layers exist, while a global layer-order configuration
and layer-prefix policy remain unimplemented. React, JSX/TSX, Babel plugins
and atoms are not MoonBit authoring APIs.

## Upstream main review

The reviewed main revision is `30618e370f108bcd85da06c04dae06a20d5c00fa`,
21 commits after the 0.19.2 release. The upstream `props-and-merge` fixture
applies a selector-first hover rule. The inactive class is `x1e2nbdu` and
the active classes are `x1e2nbdu x17z2mba`. In MoonStyle the equivalent
active rule declares both the base color and its hover value. A separately
composed hover-only color replaces the base color slot, matching StyleX's
property-first form. The MoonBit and Babel tests assert these exact class names.
[Upstream fixture](https://github.com/meta/stylex/tree/30618e370f108bcd85da06c04dae06a20d5c00fa/packages/compiler-conformance/fixtures/props-and-merge) · [MoonBit regression](../src/style_wbtest.mbt) · [Pinned Babel comparison](../tools/stylex-oracle/tests/release-contract.test.mjs)

Upstream also fixed empty class tokens from dynamically bound padding.
MoonStyle records eight null longhand resets for that shorthand. The regression
composes it with `padding-left` in both orders and checks the dynamic binding.
[Upstream fix](https://github.com/meta/stylex/pull/2055) · [Executable case](../src/style_wbtest.mbt)

| Area | Decision and executable evidence |
| --- | --- |
| URL and quoted payload normalization | Regression coverage already preserves URL paths, query strings, fragments and content; [tests](../src/upstream_regressions_test.mbt) and browser resource requests |
| Unitless values and dimensional zero inside functions | Existing normalization and math tests cover both; [common values](../src/common_values_test.mbt), [expressions](../src/expressions_test.mbt) |
| Reused conditions and conditional priority | Existing reused/inline condition equivalence and native priority tests; [regressions](../src/upstream_regressions_test.mbt) |
| Application-order and extraction performance reports | Retain the existing 100 / 6,000 / 10,000-rule budgets; profile before changing deduplication, sorting or cache thresholds |
| New APIs and framework-specific integrations | Review against MoonBit usage and the support policy before adopting; no automatic API replication |

The official [1.0 roadmap](https://github.com/meta/stylex/issues/1356) identifies
convenience, theme and tooling directions but supplies no release date. A
roadmap checkbox or bug report alone does not establish released behavior.
Adoption priorities and acceptance criteria are in the [roadmap](roadmap.md).

## Following upstream

For each published release, compare release notes, API docs and relevant source
changes; classify each as adopt, adapt, defer or outside scope. Add regression
tests for applicable fixes, then explicitly refresh the oracle and dependency
artifacts. Run source, consumer, browser, audit and performance gates together.
Review main fixes between releases without presenting them as a new release.
Update this matrix and the status guide when implementation boundaries change.
