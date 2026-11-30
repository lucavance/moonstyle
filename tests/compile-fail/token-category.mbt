///|
fn invalid() -> @moonstyle.TokenRule {
  let length = @moonstyle.variable_scope("demo").length_token("gap", @moonstyle.px(8))
  @moonstyle.token_definition(length, value=@moonstyle.token_value(@moonstyle.rgb(1, 2, 3)))
}
