///|
pub struct TokenBranch[T] {
  condition : When
  value : @values.TokenValue[T]
}

///|
pub fn[T] token_when(
  condition : When,
  value : @values.TokenValue[T],
) -> TokenBranch[T] {
  { condition, value, }
}

///|
pub fn[T] token_definition(
  token : @values.Token[T],
  value? : @values.TokenValue[T],
  branches~ : Array[TokenBranch[T]] = [],
) -> @ir.TokenRule {
  {
    variable: token.variable_use(),
    value: value.map(v => v.expression()),
    branches: branches.map(branch => {
      conditions: branch.condition.to_conditions(),
      expression: branch.value.expression(),
    }),
  }
}

///|
/// Attach this class to an element inside the queried container.
pub fn token_scope_class(scope : String) -> String {
  "moonstyle-scope-" + scope
}
