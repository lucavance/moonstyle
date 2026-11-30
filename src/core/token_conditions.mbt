///|
pub fn token_conditions(
  conditions : Array[@ir.Condition],
) -> Result[Array[String], Diagnostic] {
  if conditions.is_empty() {
    return Err(
      error_diagnostic(
        "STYLE_TOKEN_CONDITION", "A token branch needs a condition",
      ),
    )
  }
  if validate_declaration(@ir.declaration("color", Text("red"), conditions~))
    is Some(issue) {
    return Err(issue)
  }
  let rules = []
  for condition in conditions {
    match condition {
      Media(q) => rules.push("@media " + media_query_css(q))
      Supports(q) => rules.push("@supports " + supports_condition_css(q))
      Container(q) => rules.push("@container " + container_query_css(q))
      ContainerStyle(q) =>
        rules.push("@container style(" + container_style_css(q) + ")")
      _ =>
        return Err(
          error_diagnostic(
            "STYLE_TOKEN_CONDITION", "Token branches accept media, supports and container queries",
          ),
        )
    }
  }
  Ok(rules)
}

///|
pub fn valid_token_condition(text : String) -> Bool {
  ["@media ", "@supports ", "@container "].any(prefix => {
    text.has_prefix(prefix) &&
    !invalid_condition_text(text[prefix.length():].to_owned())
  })
}
