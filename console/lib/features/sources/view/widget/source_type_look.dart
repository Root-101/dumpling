import 'package:console/app_exporter.dart';

/// How each type of source shows: product names, not translated
abstract class SourceTypeLook {
  static final Map<String, (String label, String tool, TypeLook look)> _types =
      {
        SourceTypes.postgres: (
          'PostgreSQL',
          'pg_dump',
          TypeLook('PG', app.colors.brand.postgres, _logos.postgresql),
        ),
        SourceTypes.dumpling: (
          'Dumpling',
          '',
          TypeLook('DP', app.colors.primary.primaryFaded, _logos.dumpling),
        ),
        'mysql': (
          'MySQL',
          'mysqldump',
          TypeLook('MY', app.colors.brand.mysql, _logos.mysql),
        ),
        'mariadb': (
          'MariaDB',
          'mariadb-dump',
          TypeLook('MA', app.colors.brand.mysql, _logos.mariadb),
        ),
        'mongodb': (
          'MongoDB',
          'mongodump',
          TypeLook('MG', app.colors.brand.mongodb, _logos.mongodb),
        ),
        'redis': (
          'Redis',
          'redis-cli --rdb',
          TypeLook('RD', app.colors.brand.redis),
        ),
      };

  static const SourcesIcons _logos = SourcesIcons();

  static String labelOf(String type) => _types[type]?.$1 ?? type;

  /// The dump tool, under the label in the type picker
  static String toolOf(String type) => type == SourceTypes.dumpling
      ? app.intl.sources.dumplingTool
      : _types[type]?.$2 ?? '';

  /// `pg-prod-01.internal:5432/orders`, or *This Dumpling*
  static String addressOf(SourceModel source) =>
      source.postgres?.address ??
      (source.type == SourceTypes.dumpling
          ? app.intl.sources.thisDumpling
          : '—');

  /// `PostgreSQL 16`, `Dumpling 0.1.8`: the type and what its last check
  /// found (the major of a database, the whole version of Dumpling)
  static String versionOf(String type, ConnectionCheckModel? check) => [
    labelOf(type),
    ?(type == SourceTypes.dumpling ? check?.serverVersion : check?.serverMajor),
  ].join(' ');

  /// Under a test that connected: who it signed in as (a database), the
  /// version and the dump tool
  static String connectedSub(
    String type,
    ConnectionCheckModel check, {
    String? user,
  }) => [
    if (type != SourceTypes.dumpling && user != null)
      app.intl.sources.connectedAs(user: user),
    if (check.serverVersion != null) '${labelOf(type)} ${check.serverVersion}',
    ?check.toolVersion,
  ].join(' · ');

  static TypeLook lookOf(String type) =>
      _types[type]?.$3 ??
      TypeLook(type.substring(0, 2).toUpperCase(), app.colors.neutral.grey3);
}
