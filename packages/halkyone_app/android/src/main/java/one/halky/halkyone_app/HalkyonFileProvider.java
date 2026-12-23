package one.halky.halkyone_app;

import androidx.core.content.FileProvider;

/**
 * halkyone_app's own FileProvider (ADR 0043): a class of its own, since a
 * manifest may name a provider class once, and an app (Taygete's GPX) or another
 * plugin may declare androidx's own.
 */
public final class HalkyonFileProvider extends FileProvider {}
