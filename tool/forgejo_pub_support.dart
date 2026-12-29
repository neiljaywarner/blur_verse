import 'dart:convert';

/// Default Forgejo Pub registry for this package.
const String kForgejoPubUrl = 'https://pub.refugesite.com/api/packages/refuge/pub';

/// Whether [output] from `dart pub publish` explicitly reports a duplicate.
bool forgejoOutputSaysDuplicate(String output) {
  final lower = output.toLowerCase();
  return output.contains('409') || lower.contains('already');
}

/// Whether a failed publish can be treated as "this version is already there".
bool forgejoFailureIsIdempotentDuplicate(String output, {required bool versionAlreadyListed}) {
  if (forgejoOutputSaysDuplicate(output)) {
    return true;
  }
  if (!versionAlreadyListed) {
    return false;
  }
  return output.toLowerCase().contains('failed to upload the package');
}

/// Pub protocol URL for one [version] of [package] under a Forgejo [baseUrl].
Uri forgejoPackageVersionUri(String baseUrl, String package, String version) {
  final base = _stripTrailingSlash(baseUrl);
  return Uri.parse('$base/api/packages/$package/versions/$version');
}

/// Pub protocol metadata URL for [package] under a Forgejo [baseUrl].
Uri forgejoPackageMetadataUri(String baseUrl, String package) {
  final base = _stripTrailingSlash(baseUrl);
  return Uri.parse('$base/api/packages/$package');
}

/// Name and version from a `pubspec.yaml` body.
({String name, String version}) readPubspecIdentity(String pubspec) {
  String? name;
  String? version;
  for (final line in LineSplitter.split(pubspec)) {
    final trimmed = line.trim();
    if (name == null && trimmed.startsWith('name:')) {
      name = trimmed.substring('name:'.length).trim();
    } else if (version == null && trimmed.startsWith('version:')) {
      version = trimmed.substring('version:'.length).trim().replaceAll('"', '').replaceAll("'", '');
    }
  }
  if (name == null || name.isEmpty || version == null || version.isEmpty) {
    throw StateError('pubspec is missing name or version');
  }
  return (name: name, version: version);
}

String _stripTrailingSlash(String baseUrl) =>
    baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
