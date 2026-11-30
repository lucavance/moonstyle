///|
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
struct BundleTokenBranch {
  conditions : Array[String]
  expression : Json
}

///|
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
struct BundleToken {
  owner : String
  scope : String
  name : String
  category : String
  theme : String
  legacy : Bool
  value : Json
  branches : Array[BundleTokenBranch]
}

///|
fn sort_tokens(tokens : Array[BundleToken]) -> Unit {
  tokens.sort_by((a, b) => {
    let selector = a.theme.compare(b.theme)
    if selector != 0 {
      return selector
    }
    let name = a.name.compare(b.name)
    if name != 0 {
      name
    } else {
      a.owner.compare(b.owner)
    }
  })
}

///|
fn registry_tokens(
  registry : @ir.Registry,
  diagnostics : Array[@core.Diagnostic],
) -> Array[BundleToken] {
  let tokens = []
  fn lower(rule : @ir.TokenRule, theme : String) -> Unit {
    let def = rule.variable.definition
    if rule.variable.role != TokenRole {
      diagnostics.push(
        bundle_diagnostic(
          "STYLE_TOKEN_DYNAMIC",
          def.name + " is a runtime slot",
          module_name=registry.module_name,
        ),
      )
    }
    fn encode(value : @values.Expression) -> Json {
      if value.is_dynamic() {
        diagnostics.push(
          bundle_diagnostic(
            "STYLE_TOKEN_DYNAMIC",
            def.name + " refers to a runtime slot",
            module_name=registry.module_name,
          ),
        )
      }
      for issue in value.issues("") {
        diagnostics.push(
          bundle_diagnostic(
            issue.code,
            def.name + ": " + issue.label,
            module_name=registry.module_name,
          ),
        )
      }
      value.identity_json()
    }
    let value = match rule.value {
      Some(expr) => encode(expr)
      None if theme.is_empty() =>
        [def.category.name(), ["literal", def.default_css]]
      None => Json::null()
    }
    let branches = []
    for branch in rule.branches {
      match @core.token_conditions(branch.conditions) {
        Ok(conditions) =>
          branches.push({ conditions, expression: encode(branch.expression), })
        Err(issue) => diagnostics.push(issue)
      }
    }
    tokens.push({
      owner: registry.module_name,
      scope: rule.variable.scope,
      name: def.name,
      category: def.category.name(),
      theme,
      legacy: false,
      value,
      branches,
    })
  }
  for rule in registry.tokens {
    lower(rule, "")
  }
  for theme in registry.themes {
    let selector = @core.theme_class_name(registry.module_name, theme)
    for rule in theme.tokens {
      lower(rule, selector)
    }
    for override_ in theme.overrides {
      let category = override_.category.name()
      let value : Json = [category, ["literal", override_.value_css]]
      tokens.push({
        owner: registry.module_name,
        scope: theme.base.scope,
        name: override_.name,
        category,
        theme: selector,
        legacy: true,
        value,
        branches: [],
      })
    }
  }
  sort_tokens(tokens)
  tokens
}

///|
fn decode_tokens(input : Json) -> Result[Array[BundleToken], @core.Diagnostic] {
  let tokens : Array[BundleToken] = @json.from_json(input) catch {
    _ =>
      return Err(
        bundle_diagnostic("STYLE_TOKEN_SHAPE", "Invalid token records"),
      )
  }
  if Json(tokens) != input {
    return Err(
      bundle_diagnostic("STYLE_TOKEN_SHAPE", "Unexpected token record fields"),
    )
  }
  Ok(tokens)
}

///|
priv struct TokenCase {
  conditions : Array[String]
  value : @values.Expression
}

///|
priv struct LinkedToken {
  record : BundleToken
  cases : Array[TokenCase]
  refs : Array[String]
}

///|
fn token_identifier(name : String) -> Bool {
  !name.is_empty() && name.iter().all(c => c is ('a'..<='z' | '0'..<='9' | '-'))
}

///|
fn link_token(record : BundleToken) -> Result[LinkedToken, @core.Diagnostic] {
  let name = record.name
  fn issue(code : String, reason : String) -> @core.Diagnostic {
    bundle_diagnostic(code, name + ": " + reason, module_name=record.owner)
  }
  let prefix = "--" + record.scope + "-"
  guard token_identifier(record.scope) &&
    name.has_prefix(prefix) &&
    token_identifier(name[prefix.length():].to_owned()) &&
    (record.theme.is_empty() || token_identifier(record.theme)) &&
    @values.ValueCategory::from_name(record.category) is Some(_) else {
    return Err(
      issue("STYLE_TOKEN_SHAPE", "invalid scope, identifier or category"),
    )
  }
  let cases : Array[TokenCase] = []
  let branches = record.branches.copy()
  if record.value != Json::null() {
    branches.insert(0, { conditions: [], expression: record.value, })
  } else if record.theme.is_empty() || branches.is_empty() {
    return Err(issue("STYLE_TOKEN_VALUE", "missing default or theme override"))
  }
  if record.branches.any(branch => {
      branch.conditions.is_empty() ||
      !branch.conditions.every(@core.valid_token_condition)
    }) {
    return Err(issue("STYLE_TOKEN_CONDITION", "invalid conditional branch"))
  }
  if record.legacy &&
    (
      record.theme.is_empty() ||
      !record.branches.is_empty() ||
      !(record.value is [_, ["literal", _]])
    ) {
    return Err(issue("STYLE_TOKEN_SHAPE", "invalid literal theme override"))
  }
  let refs = []
  for branch in branches {
    guard @values.token_expression_from_json(branch.expression) is Some(value) else {
      return Err(
        issue("STYLE_TOKEN_EXPRESSION", "invalid static token expression"),
      )
    }
    if value.value_category() != record.category {
      return Err(
        issue(
          "STYLE_TOKEN_CATEGORY",
          "expected " + record.category + ", received " + value.value_category(),
        ),
      )
    }
    let css = value.to_css()
    if !@values.value_issues(css).is_empty() {
      return Err(issue("STYLE_TOKEN_VALUE", "invalid CSS value"))
    }
    for use_ in value.variables() {
      let reference = use_.variable.definition.name
      if !refs.contains(reference) {
        refs.push(reference)
      }
    }
    cases.push({ conditions: branch.conditions, value, })
  }
  Ok({ record, cases, refs, })
}

///|
fn token_block(
  selector : String,
  declarations : String,
  conditions : Array[String],
) -> String {
  let mut block = selector + "{" + declarations + "}"
  for i = conditions.length() - 1; i >= 0; i = i - 1 {
    block = conditions[i] + "{" + block + "}"
  }
  block
}

///|
fn collect_token_records(
  groups : Array[Array[BundleToken]],
) -> Result[Array[BundleToken], @core.Diagnostic] {
  let records : Map[(String, String), BundleToken] = Map([])
  for group in groups {
    let within_group : Set[(String, String)] = Set([])
    for record in group {
      let key = (record.theme, record.name)
      if within_group.contains(key) ||
        (records.get(key) is Some(other) && other != record) {
        return Err(
          bundle_diagnostic(
            "STYLE_TOKEN_CONFLICT",
            "Conflicting definitions for " + record.name,
            module_name=record.owner,
          ),
        )
      }
      within_group.insert(key)
      records[key] = record
    }
  }
  let result = records.values().to_array()
  sort_tokens(result)
  Ok(result)
}

///|
fn render_tokens(
  records : Array[BundleToken],
  partial~ : Bool = false,
) -> Result[String, @core.Diagnostic] {
  let roots : Map[String, LinkedToken] = Map([])
  let themes : Map[String, Array[LinkedToken]] = Map([])
  let ordered : Array[LinkedToken] = []
  for record in records {
    let token = match link_token(record) {
      Ok(v) => v
      Err(e) => return Err(e)
    }
    ordered.push(token)
    if record.theme.is_empty() {
      roots[record.name] = token
    } else {
      themes.get_or_init(record.theme, () => []).push(token)
    }
  }
  let downstream : Map[String, Array[String]] = Map([])
  let choices : Map[String, Array[String]] = Map([])
  for token in ordered {
    let r = token.record
    if !r.theme.is_empty() {
      if roots.get(r.name) is Some(base) {
        if base.record.category != r.category {
          return Err(
            bundle_diagnostic(
              "STYLE_TOKEN_CATEGORY",
              r.name + " has a different declared type",
              module_name=r.owner,
            ),
          )
        }
      } else if !r.legacy && !partial {
        return Err(
          bundle_diagnostic(
            "STYLE_TOKEN_MISSING",
            "Missing token definition " + r.name,
            module_name=r.owner,
          ),
        )
      }
    }
    for branch in token.cases {
      for use_ in branch.value.variables() {
        let ref_ = use_.variable.definition
        match roots.get(ref_.name) {
          Some(base) if base.record.category != ref_.category.name() =>
            return Err(
              bundle_diagnostic(
                "STYLE_TOKEN_CATEGORY",
                r.name +
                " references " +
                ref_.name +
                " as " +
                ref_.category.name() +
                ", defined as " +
                base.record.category,
                module_name=r.owner,
              ),
            )
          None if !partial =>
            return Err(
              bundle_diagnostic(
                "STYLE_TOKEN_MISSING",
                r.name + " references missing token " + ref_.name,
                module_name=r.owner,
              ),
            )
          _ => ()
        }
      }
    }
    for source in token.refs {
      downstream.get_or_init(source, () => []).push(r.name)
    }
    for branch in token.cases {
      let alternatives = choices.get_or_init(r.name, () => [])
      let css = @core.variable_value_css(
        @values.ValueCategory::from_name(r.category).unwrap(),
        branch.value.to_css(),
      )
      if !alternatives.contains(css) {
        alternatives.push(css)
      }
    }
  }
  fn cycle(overrides : Map[String, LinkedToken]) -> @core.Diagnostic? {
    let done : Set[String] = Set([])
    let visiting : Set[String] = Set([])
    let path : Array[String] = []
    for token in ordered {
      if done.contains(token.record.name) {
        continue
      }
      let stack = [(token.record.name, false)]
      while stack.pop() is Some((name, leaving)) {
        if leaving {
          ignore(path.pop())
          visiting.remove(name)
          done.insert(name)
          continue
        }
        if done.contains(name) {
          continue
        }
        if visiting.contains(name) {
          let chain = [..path, name]
          return Some(
            bundle_diagnostic(
              "STYLE_TOKEN_CYCLE",
              "Token cycle: " + chain.join(" -> "),
              module_name=token.record.owner,
              dependency_chain=chain,
            ),
          )
        }
        visiting.insert(name)
        path.push(name)
        stack.push((name, true))
        let refs = match (roots.get(name), overrides.get(name)) {
          (Some(base), Some(replacement)) if replacement.record.value is Null =>
            base.refs + replacement.refs
          (_, Some(replacement)) => replacement.refs
          (Some(base), None) => base.refs
          _ => []
        }
        for i = refs.length() - 1; i >= 0; i = i - 1 {
          stack.push((refs[i], false))
        }
      }
    }
    None
  }
  if cycle(Map([])) is Some(e) {
    return Err(e)
  }
  let output : Array[String] = []
  // For a conditional or overridable derived expression, inherit the choice
  // separately from its substituted value. This preserves an ancestor's
  // selected expression when a nested theme changes one of its operands.
  let switchable : Set[String] = Set([])
  for token in ordered {
    if !token.refs.is_empty() && choices[token.record.name].length() > 1 {
      switchable.insert(token.record.name)
    }
  }
  fn assign(token : LinkedToken, branch : TokenCase) -> String {
    let name = token.record.name
    let css = @core.variable_value_css(
      @values.ValueCategory::from_name(token.record.category).unwrap(),
      branch.value.to_css(),
    )
    let declarations = [name + ":" + css]
    if switchable.contains(name) {
      for index, candidate in choices[name] {
        let flag = "--MoonStyle" + name + "-f" + index.to_string()
        declarations.push(
          flag + (if css == candidate { ": " } else { ":initial" }),
        )
      }
    }
    declarations.join(";")
  }
  fn rebound(name : String) -> String {
    let candidates = choices[name]
    if !switchable.contains(name) {
      return name + ":" + candidates[0]
    }
    let declarations = []
    let mut fallback = ""
    for i = candidates.length() - 1; i >= 0; i = i - 1 {
      let prefix = "--MoonStyle" + name
      let variable = prefix + "-v" + i.to_string()
      declarations.push(
        variable +
        ":var(" +
        prefix +
        "-f" +
        i.to_string() +
        ") " +
        candidates[i],
      )
      fallback = "var(" +
        variable +
        (if fallback.is_empty() { "" } else { "," + fallback }) +
        ")"
    }
    declarations.push(name + ":" + fallback)
    declarations.join(";")
  }
  // Inherited CSS variables are already substituted. Reapply all dependent
  // expressions where a theme or container changes one of their inputs.
  fn rebind(
    names : Array[String],
    selector : String,
    conditions : Array[String],
  ) -> Unit {
    let queue = names.copy()
    let seen : Set[String] = Set([])
    for i = 0; i < queue.length(); i = i + 1 {
      for name in downstream.get(queue[i]).unwrap_or([]) {
        if seen.contains(name) {
          continue
        }
        seen.insert(name)
        queue.push(name)
        output.push(token_block(selector, rebound(name), conditions))
      }
    }
  }
  for token in ordered {
    if !token.record.theme.is_empty() {
      continue
    }
    for index, branch in token.cases {
      let container = branch.conditions.any(q => q.has_prefix("@container "))
      let selector = if container {
        ".moonstyle-scope-" + token.record.scope
      } else {
        ":root"
      }
      if container {
        rebind([token.record.name], selector, branch.conditions)
      }
      output.push(
        token_block(selector, assign(token, branch), branch.conditions),
      )
      if container {
        for later in token.cases[index + 1:] {
          if !later.conditions.any(q => q.has_prefix("@container ")) {
            output.push(
              token_block(
                selector,
                assign(token, later),
                branch.conditions + later.conditions,
              ),
            )
          }
        }
      }
    }
  }
  let selectors = themes.keys().to_array()
  selectors.sort()
  for theme in selectors {
    let tokens = themes[theme]
    let overrides : Map[String, LinkedToken] = Map([])
    for token in tokens {
      overrides[token.record.name] = token
    }
    if cycle(overrides) is Some(e) {
      return Err(e)
    }
    let selector = "." + theme
    for token in tokens {
      for branch in token.cases {
        rebind([token.record.name], selector, branch.conditions)
      }
    }
    for token in tokens {
      // Literal theme declarations already exist as legacy globals. Repeat
      // them here when explicit defaults participate in the final cascade.
      if token.record.legacy {
        continue
      }
      for branch in token.cases {
        output.push(
          token_block(selector, assign(token, branch), branch.conditions),
        )
      }
    }
  }
  Ok(output.join("\n"))
}
