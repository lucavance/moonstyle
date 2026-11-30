///|
/// A literal, token reference, or computed expression of one token category.
pub struct TokenValue[T] {
  expression : Expression
  marker : T?
}

///|
pub fn[T : CssValue] token_value(value : T) -> TokenValue[T] {
  {
    expression: literal_expression(
      value.css_value(),
      value.value_category().name(),
    ),
    marker: None,
  }
}

///|
pub fn[T] Token::as_token_value(self : Token[T]) -> TokenValue[T] {
  { expression: reference_expression(self.variable_use()), marker: None, }
}

///|
pub fn[T] MathExpr::token_value(self : MathExpr[T]) -> TokenValue[T] {
  { expression: self.expression(), marker: None, }
}

///|
pub fn ColorExpr::token_value(self : ColorExpr) -> TokenValue[Color] {
  { expression: self.expression(), marker: None, }
}

///|
pub fn[T] TokenValue::expression(self : TokenValue[T]) -> Expression {
  self.expression
}

///|
pub fn ValueCategory::from_name(name : String) -> ValueCategory? {
  let categories : Array[ValueCategory] = [
    LengthCategory,
    ColorCategory,
    NumberCategory,
    PercentageCategory,
    LengthPercentageCategory,
    IntegerCategory,
    TimeCategory,
    AngleCategory,
    ResolutionCategory,
    UrlCategory,
  ]
  categories.iter().find_first(category => category.name() == name)
}

///|
fn token_literal_valid(css : String) -> Bool {
  let mut quote = -1
  let mut depth = 0
  let mut escaped = false
  for index = 0; index < css.length(); index = index + 1 {
    let code = css.unsafe_get(index).to_int()
    if escaped {
      escaped = false
    } else if code == 92 {
      escaped = true
    } else if quote >= 0 {
      if code == quote {
        quote = -1
      }
    } else {
      match code {
        34 | 39 => quote = code
        40 => {
          if index >= 3 && css[index - 3:index].to_owned().to_lower() == "var" {
            return false
          }
          depth += 1
        }
        41 => {
          depth -= 1
          if depth < 0 {
            return false
          }
        }
        59 if depth == 0 => return false
        123 | 125 => return false
        _ => ()
      }
    }
  }
  quote < 0 && depth == 0 && !escaped && !css.trim().is_empty()
}

///|
/// Restore the same structured operands used by the authoring API.
/// Variable declarations are resolved against their owners during bundle linking.
pub fn token_expression_from_json(identity : Json) -> Expression? {
  fn node(value : Json) -> ValueNode? {
    match value {
      ["literal", String(css)] if token_literal_valid(css) => Some(Literal(css))
      ["token", String(name), String(kind)] => {
        guard ValueCategory::from_name(kind) is Some(category) &&
          name.has_prefix("--") else {
          return None
        }
        Some(
          Reference({
            scope: "",
            local_name: "",
            role: TokenRole,
            definition: { name, category, default_css: "", registration: None, },
          }),
        )
      }
      ["constraint", String(constraint), child] =>
        node(child).map(v => Constrained(constraint, v))
      ["group", String(open), Array(children), String(separator), String(close)] => {
        let valid = match (open, separator, close) {
          ("", " ", "") => !children.is_empty()
          ("calc(", " + " | " - " | " * " | " / ", ")") =>
            children.length() == 2
          ("clamp(" | "color-mix(", ", ", ")") => children.length() == 3
          ("min(" | "max(", ", ", ")") => !children.is_empty()
          _ => false
        }
        if !valid {
          return None
        }
        let nodes = []
        for child in children {
          guard node(child) is Some(v) else { return None }
          nodes.push(v)
        }
        Some(Group(open, nodes, separator, close))
      }
      _ => None
    }
  }
  guard identity is [String(category), value] &&
    ValueCategory::from_name(category) is Some(_) &&
    node(value) is Some(parsed) else {
    return None
  }
  Some({ category, node: parsed, })
}
