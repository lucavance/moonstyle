///|
#derive(Eq, Debug)
pub(all) struct TokenBranch {
  conditions : Array[Condition]
  expression : @values.Expression
}

///|
#derive(Eq, Debug)
pub(all) struct TokenRule {
  variable : @values.VariableUse
  value : @values.Expression?
  branches : Array[TokenBranch]
}
