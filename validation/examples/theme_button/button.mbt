///|
let scope : @moonstyle.VariableScope = @moonstyle.variable_scope("theme-button")

///|
let fill : @moonstyle.ColorToken = scope.color_token(
  "fill",
  @moonstyle.rgb(24, 80, 136),
)

///|
let inset : @moonstyle.LengthToken = scope.length_token(
  "inset",
  @moonstyle.px(8),
)

///|
pub fn definitions() -> Array[@moonstyle.TokenRule] {
  [
    @moonstyle.token_definition(fill, value=@palette.brand.as_token_value()),
    @moonstyle.token_definition(
      inset,
      value=@moonstyle.math_length(@palette.space)
        .add(@moonstyle.math_length(@palette.space))
        .token_value(),
      branches=[
        @moonstyle.token_when(
          @moonstyle.media(@moonstyle.media_query([], media_type=Some(Print))),
          @palette.space.as_token_value(),
        ),
      ],
    ),
  ]
}

///|
pub fn button() -> @moonstyle.Rule {
  @moonstyle.rule("themeButton").background_color(fill).padding(inset)
}
