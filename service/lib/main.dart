import 'dart:io';

import 'dumpling.dart';

// Handy commands:
// - dependencies: fvm dart pub outdated / fvm dart pub upgrade --major-versions
// - analysis: fvm dart analyze
// - i18n messages: fvm dart run slang
//
// Winter.run: an asynchronous error nobody awaits is logged, instead of ending
// the service with the backups in progress
void main() => Winter.run(() async {
  // .env (and .env.<WINTER_PROFILE>) under the variables of the process, for
  // local development; in a container only the process ones exist
  Winter.context.setUp(env: Env.load());
  await Dumpling.start(port: env.port);
});

class Dumpling {
  /// The longest a request can take.
  static Duration requestTimeout = const Duration(minutes: 2);

  /// Serves the API (and the console's build, if it is there) on [port].
  static Future<void> start({int port = 8080, AppDatabase? database}) async {
    final app = await setUp(database: database);
    await Winter.start(
      config: ServerConfig(
        port: port,
        trustedProxies: app.trustedProxies,
        requestTimeout: app.requestTimeout,
      ),
      globalFilterConfig: app.filters,
      securityConfig: app.security,
      router: app.router,
      scheduler: app.scheduler,
    );
  }

  /// The context, the dependencies and the pieces of the server, without
  /// opening a port: the tests serve them in memory (`WinterTestClient`).
  /// [database] lets them use an in-memory database instead of the file.
  static Future<DumplingApp> setUp({AppDatabase? database}) async {
    // Every missing variable in one error, before anything is created
    env.requireAll(requiredEnvVariables);

    //--------------- Context ---------------\\
    Winter.context.setUp(
      logger: env.serviceLogger,
      localeConfig: serviceLocales(),
    );
    // Only the name of the variable, never its value
    for (final name in env.shortSecrets) {
      logger.warning(
        '$name is shorter than ${recommendedSecretLengths[name]} characters: '
        'use a long random value',
        fields: {'variable': name},
      );
    }

    //--------------- OM ---------------\\
    om
      ..addDeserializer(Deserializer<LoginRequest>.json(LoginRequest.fromJson))
      ..addDeserializer(
        Deserializer<WorkspaceRequest>.json(WorkspaceRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<SourceRequest>.json(SourceRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<DestinationRequest>.json(DestinationRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<ConfigRequest>.json(ConfigRequest.fromJson),
      )
      ..addDeserializer(Deserializer<OrderRequest>.json(OrderRequest.fromJson))
      ..addDeserializer(
        Deserializer<ApiKeyRequest>.json(ApiKeyRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<RunNowRequest>.json(RunNowRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<CanvasRequest>.json(CanvasRequest.fromJson),
      )
      ..addDeserializer(
        Deserializer<ImportRequest>.json(ImportRequest.fromJson),
      )
      ..addDeserializer(Deserializer<AlertRequest>.json(AlertRequest.fromJson))
      ..addDeserializer(
        Deserializer<AlertEnabledRequest>.json(AlertEnabledRequest.fromJson),
      );

    //--------------- DB ---------------\\
    di.put<AppDatabase>(database ?? AppDatabase());

    //--------------- Credentials ---------------\\
    // Of sources and destinations, stored encrypted with SECRETS_ENCRYPTION_KEY
    di.put(SecretCipher(env.secretsEncryptionKey));

    //--------------- Repos, services, controllers ---------------\\
    registerDependencies();

    //--------------- Backups ---------------\\
    // Each enabled config is a task on its cron; Winter starts the scheduler
    // once the port is open. A stop cuts the runs in progress: the next start
    // fails them and aborts their uploads
    final scheduler = Scheduler();
    di.put(scheduler);
    final engine = BackupEngine();
    di.put(engine);
    await engine.start();
    // A run that ends failed goes to the alerts of its workspace
    di.find<AlertService>().listenTo(engine.events);
    // Events and runs are kept 90 days: deleted now and every day
    await di.find<EventService>().startPruning(scheduler);

    //--------------- Auth ---------------\\
    di.put(JwtService());
    di.put(
      LoginRateLimiter(
        maxFailures: env.loginMaxFailures,
        lockDuration: Duration(seconds: env.loginLockSeconds),
        failureDelay: Duration(milliseconds: env.loginFailureDelayMs),
      ),
    );

    //--------------- Routes ---------------\\
    final staticFiles = _webBuild();
    final router = WinterRouter(
      routes: [
        ApiController().routing,
        // The console, when its build is next to the service (the release
        // image); in development it runs on its own
        if (staticFiles != null)
          Route.get(
            path: '/{path|.*}',
            handler: (request) async {
              final path = request.pathParams['path'] ?? '';
              // An unknown route of the API is a 404, not the console
              if (path == 'api' || path.startsWith('api/')) {
                throw NotFoundException();
              }
              try {
                return await staticFiles.serve(request, path);
              } on NotFoundException {
                // Every route of the console works on reload
                return await staticFiles.serve(request, 'index.html');
              }
            },
          ),
      ],
    );

    return (
      router: router,
      // Behind your own proxies, clientIp and the scheme of requestedUri
      // come from their X-Forwarded-* (ignored without them)
      trustedProxies: env.trustedProxies > 0
          ? TrustedProxies(env.trustedProxies)
          : null,
      // A client that sends its body slowly (or never) can't hold a
      // request forever; above the slowest route, a connection test (the
      // console waits 90 s for it)
      requestTimeout: requestTimeout,
      filters: FilterConfig([
        // First: stops a flood before reading bodies or checking tokens
        if (env.rateLimitRequests > 0)
          RateLimiterFilter(
            maxRequests: env.rateLimitRequests,
            window: Duration(seconds: env.rateLimitWindowSeconds),
            clientId: clientIdOf,
          ),
        // Method, path, status and time of every request
        LoggingFilter(),
      ]),
      // In development the console runs on another origin; the token goes in
      // `Authorization`, never in a cookie, so any origin is fine
      security: SecurityConfig(
        // Retry-After: the console says how long a locked sign-in waits
        cors: const CorsConfig(exposedHeaders: ['Retry-After']),
        // Winter always adds nosniff and X-Frame-Options: DENY; no URL leaves
        // in a Referer either. Not its CSP for APIs: the same server serves
        // the console, and Flutter Web needs inline scripts and WebAssembly
        securityHeaders: const SecurityHeaders(contentSecurityPolicy: null),
      ),
      scheduler: scheduler,
    );
  }

  static StaticFiles? _webBuild() {
    const candidatePaths = [
      '../console/build/web',
      'console/build/web',
      'build/web',
    ];
    for (final path in candidatePaths) {
      if (Directory(path).existsSync()) {
        logger.info(
          'Serving the console',
          fields: {'path': Directory(path).absolute.path},
        );
        // Flutter Web keeps the same file names on every build: the browser
        // revalidates each one (a 304 by its ETag), so a deploy shows on reload
        return StaticFiles(path, cacheControl: 'no-cache');
      }
    }
    return null;
  }
}

/// What [Dumpling.setUp] builds: everything the server needs but the port.
typedef DumplingApp = ({
  WinterRouter router,
  FilterConfig filters,
  SecurityConfig security,
  TrustedProxies? trustedProxies,
  Duration requestTimeout,
  Scheduler scheduler,
});
