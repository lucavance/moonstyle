///|
async fn main {
  @signal.set_global_cancellation_signals([@signal.SIGINT, @signal.SIGTERM])
  let status = @async.handle_cancellation(async fn() {
    @cli.run(@env.args()[1:].to_owned())
  })
  @env.exit(status.unwrap_or(0))
}
