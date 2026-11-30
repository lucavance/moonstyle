///|
test "conditional token defaults, aliases and expression order survive the artifact" {
  let scope = @moonstyle.variable_scope("brand")
  let color = scope.color_token("color", @moonstyle.named_color("red"))
  let accent = scope.color_token("accent", @moonstyle.named_color("black"))
  let dark = @moonstyle.prefers_color_scheme(ColorSchemeDark)
  let branch = @moonstyle.token_when(
    dark,
    @moonstyle.token_value(@moonstyle.named_color("blue")),
  )
  let nested = @moonstyle.token_when(
    dark.and_when(@moonstyle.supports_property("display", "grid")),
    @moonstyle.token_value(@moonstyle.named_color("green")),
  )
  let mix = @moonstyle.color_mix(Oklab, color, @moonstyle.named_color("white")).token_value()
  let build = branches => {
    @extract.compile_registry(
      @moonstyle.registry("brand/palette", [], tokens=[
        @moonstyle.token_definition(accent, value=mix),
        @moonstyle.token_definition(color, branches~),
      ]),
    )
  }
  let first = build([branch, nested])
  assert_true(
    first.diagnostics.is_empty(),
    msg=@extract.render_diagnostics_text(first.diagnostics),
  )
  assert_eq(first, build([branch, nested]))
  assert_true(first.semantic_digest != build([nested, branch]).semantic_digest)
  assert_true(
    first.css.contains(
      "@media (prefers-color-scheme:dark){@supports (display:grid){:root{--brand-color:green}}}",
    ),
    msg=first.css,
  )
  assert_true(first.css.contains("color-mix("))
  assert_true(first.css.contains("var(--brand-color)"))
  let restored = @extract.decode_bundle(first.manifest).unwrap()
  assert_true(@extract.validate_bundle(restored).is_empty())
}

///|
test "missing, conflicting, cyclic and runtime token references carry diagnostics" {
  let scope = @moonstyle.variable_scope("graph")
  let a = scope.length_token("a", @moonstyle.px(1))
  let b = scope.length_token("b", @moonstyle.px(2))
  let wrong = scope.color_token("b", @moonstyle.named_color("red"))
  let slot = scope.length_slot("slot", @moonstyle.px(1))
  let intermediate = @moonstyle.token_definition(a, value=b.as_token_value())
  let cases = [
    ([intermediate], "STYLE_TOKEN_MISSING"),
    ([intermediate, @moonstyle.token_definition(wrong)], "STYLE_TOKEN_CATEGORY"),
    ([intermediate, intermediate], "STYLE_TOKEN_CONFLICT"),
    (
      [
        @moonstyle.token_definition(
          a,
          value=@moonstyle.math_length(slot).token_value(),
        ),
      ],
      "STYLE_TOKEN_DYNAMIC",
    ),
    (
      [
        @moonstyle.token_definition(a, branches=[
          @moonstyle.token_when(@moonstyle.hover, b.as_token_value()),
        ]),
      ],
      "STYLE_TOKEN_CONDITION",
    ),
  ]
  for (rules, code) in cases {
    let out = @extract.compile_registry(
      @moonstyle.registry("graph/errors", [], tokens=rules),
    )
    assert_true(
      out.diagnostics.any(d => d.code == code),
      msg=@extract.render_diagnostics_text(out.diagnostics),
    )
  }
  let cycle = @extract.compile_registry(
    @moonstyle.registry("graph/errors", [], tokens=[
      intermediate,
      @moonstyle.token_definition(b, value=a.as_token_value()),
    ]),
  )
  assert_true(
    cycle.diagnostics.any(d => {
      d.code == "STYLE_TOKEN_CYCLE" &&
      d.message.contains("--graph-a -> --graph-b -> --graph-a")
    }),
  )
}

///|
test "three modules link dependencies, rebind transitive aliases and invalidate stale inputs" {
  let scope = @moonstyle.variable_scope("link")
  let base = scope.length_token("base", @moonstyle.px(2))
  let intermediate = scope.length_token("intermediate", @moonstyle.px(2))
  let result = scope.length_token("result", @moonstyle.px(4))
  let leaf = @extract.compile_registry(
    @moonstyle.registry("test/palette", [], tokens=[
      @moonstyle.token_definition(base),
    ]),
  )
  let palette = @extract.decode_bundle(leaf.manifest).unwrap()
  let component = @extract.compile_registry(
    @moonstyle.registry(
      "test/button",
      [],
      tokens=[
        @moonstyle.token_definition(intermediate, value=base.as_token_value()),
        @moonstyle.token_definition(
          result,
          value=@moonstyle.math_length(intermediate)
            .add(@moonstyle.math_length(intermediate))
            .token_value(),
        ),
      ],
      dependencies=[
        @moonstyle.dependency_ref("test/palette", leaf.semantic_digest),
      ],
    ),
  )
  let button = @extract.merge_bundles(component, [palette]).unwrap()
  let app = @extract.compile_registry(
    @moonstyle.registry(
      "test/app",
      [],
      themes=[@moonstyle.theme("compact", [base.with_value(@moonstyle.px(1))])],
      dependencies=[
        @moonstyle.dependency_ref("test/button", button.semantic_digest),
      ],
    ),
  )
  let input = @extract.decode_bundle(button.manifest).unwrap()
  let merged = @extract.merge_bundles(app, [input]).unwrap()
  assert_eq(merged, @extract.merge_bundles(app, [input]).unwrap())
  assert_true(merged.mappings.contains(merged.semantic_digest))
  assert_true(
    merged.css.split("--link-intermediate:var(--link-base)").count() >= 3,
    msg=merged.css,
  )
  let changed = @extract.compile_registry(
    @moonstyle.registry("test/palette", [], tokens=[
      @moonstyle.token_definition(
        base,
        value=@moonstyle.token_value(@moonstyle.px(3)),
      ),
    ]),
  )
  assert_true(changed.semantic_digest != leaf.semantic_digest)
  assert_true(
    @extract.merge_bundles(component, [
      @extract.decode_bundle(changed.manifest).unwrap(),
    ])
    is Err(_),
  )
}
