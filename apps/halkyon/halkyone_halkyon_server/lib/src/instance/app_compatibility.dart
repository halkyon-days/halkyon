/// The oldest build of the app this server still works with: the number after
/// `+` in the app's version (`halkyone_halkyon_flutter/pubspec.yaml`). Older apps
/// stop syncing and ask to be updated.
///
/// Published apps can't be made to update, so raise it in the commit that
/// breaks older ones (an endpoint they call changes or goes, for example), to
/// the build of the first app that works again. A change to the synced tables
/// needs no raise: an app whose synced tables differ from the server's finds
/// out when it syncs.
///
/// 21 since sign-in, the account's endpoints and their refusals moved into
/// halkyone_base (ADR 0014, decided 2026-10-19): builds up to 20 (v0.17.0) call
/// endpoints that are gone and can't read the module's refusals, so the server
/// with the module deploys only together with a release of build 21.
///
/// 22 since codes by mail stopped signing in (ADR 0017, decided 2026-10-20):
/// builds up to 21 sign in with `emailCode.verifyCode` and
/// `emailSignIn.signIn`, which are gone; 22 signs in with a password and
/// TOTP.
///
/// 23 since no account is anonymous any more (ADR 0020, D25, decided
/// 2026-10-24): builds up to 22 (v0.19.0) start with an anonymous account
/// (`anonymousIdp.login`) and add GitHub to it (`gitHubUpgrade.upgrade`),
/// both gone; 23 starts with SimpleLogin, gone too since ADR 0055, or a
/// password.
///
/// 24 since GitHub signs nobody in (ADR 0020, D36, decided 2026-10-25):
/// builds up to 23 (v0.20.0) read whether an account has GitHub
/// (`SignInWays.gitHub`), which is gone; 24 doesn't.
///
/// 25 since a budget is a person's, not each grant's (ADR 0021, D58,
/// decided 2026-10-26): builds up to 24 (v0.21.0) read each assistant's
/// limits from `assistant.offered` and grant with `assistantOperator.grant`
/// per assistant, both changed; 25 reads the person's budget.
///
/// 35 since SimpleLogin signs nobody in (ADR 0055, D8, decided 20 Nov
/// 2026): builds up to 34 (v0.31.0) ask for the ways in SimpleLogin
/// offered and the keys of its accounts, both gone; 35 signs in with a
/// password alone.
const minimumAppBuild = 35;
