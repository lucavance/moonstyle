///|
let scope : @moonstyle.VariableScope = @moonstyle.variable_scope("palette")

///|
pub let brand : @moonstyle.ColorToken = scope.color_token(
  "brand",
  @moonstyle.rgb(24, 80, 136),
)

///|
pub let space : @moonstyle.LengthToken = scope.length_token(
  "space",
  @moonstyle.px(4),
)

///|
pub fn definitions() -> Array[@moonstyle.TokenRule] {
  [
    @moonstyle.token_definition(brand, branches=[
      @moonstyle.token_when(
        @moonstyle.prefers_color_scheme(ColorSchemeDark),
        @moonstyle.token_value(@moonstyle.rgb(120, 180, 240)),
      ),
    ]),
    @moonstyle.token_definition(space, branches=[
      @moonstyle.token_when(
        @moonstyle.when_all([
          @moonstyle.supports_property("display", "grid"),
          @moonstyle.container_min_width(@moonstyle.px(320)),
        ]),
        @moonstyle.token_value(@moonstyle.px(8)),
      ),
    ]),
  ]
}
