import 'dart:convert';
import 'dart:io';

import 'forgejo_pub_support.dart';

/// Publishes this package to the Forgejo Pub registry.
///
/// Reads `FORGEJO_PUB_TOKEN` from the environment or `--token`. The token is
/// registered in a temporary `PUB_CACHE` and is never printed. The committed
/// `pubspec.yaml` does not set `publish_to`, so a later pub.dev release stays
/// possible. This command publishes with `--server` and treats an already
/// published version as success.
Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.writeln('''
Usage: dart run tool/forgejo_pub_cli.dart [options]

Options:
  --url <url>      Forgejo Pub endpoint (or FORGEJO_PUB_URL)
  --token <token>  Forgejo access token (or FORGEJO_PUB_TOKEN)
  --dry-run        Validate against the registry without uploading
  -h, --help       Show this help message
''');
    return;
  }

  final baseUrl =
      _argValue(args, '--url') ?? Platform.environment['FORGEJO_PUB_URL'] ?? kForgejoPubUrl;
  final token = _argValue(args, '--token') ?? Platform.environment['FORGEJO_PUB_TOKEN'] ?? '';
  final dryRun = args.contains('--dry-run');

  if (token.isEmpty) {
    stderr.writeln('FORGEJO_PUB_TOKEN or --token is required.');
    exitCode = 64;
    return;
  }

  await publishToForgejo(baseUrl: baseUrl, token: token, dryRun: dryRun);
}

String? _argValue(List<String> args, String flag) {
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == flag) {
      return args[i + 1];
    }
  }
  return null;
}

/// Publishes the package in the current directory to [baseUrl].
Future<void> publishToForgejo({
  required String baseUrl,
  required String token,
  bool dryRun = false,
}) async {
  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    throw StateError('pubspec.yaml not found in the current directory');
  }
  final identity = readPubspecIdentity(await pubspecFile.readAsString());

  final credentialCache = await Directory.systemTemp.createTemp('blur_verse_pub_credentials_');
  try {
    final publishEnv = <String, String>{
      ...Platform.environment,
      'FORGEJO_PUB_TOKEN': token,
      'PUB_CACHE': credentialCache.path,
    };

    final tokenResult = await Process.run('dart', <String>[
      'pub',
      'token',
      'add',
      baseUrl,
      '--env-var=FORGEJO_PUB_TOKEN',
    ], environment: publishEnv);
    if (tokenResult.exitCode != 0) {
      throw ProcessException(
        'dart',
        <String>['pub', 'token', 'add'],
        '${tokenResult.stdout}\n${tokenResult.stderr}',
        tokenResult.exitCode,
      );
    }

    final publishArgs = <String>[
      'pub',
      'publish',
      '--server',
      baseUrl,
      if (dryRun) '--dry-run' else '--force',
    ];
    final publishResult = await Process.run('dart', publishArgs, environment: publishEnv);
    final output = '${publishResult.stdout}\n${publishResult.stderr}';
    stdout.write(publishResult.stdout);
    stderr.write(publishResult.stderr);

    if (publishResult.exitCode == 0) {
      stdout.writeln(dryRun ? 'Dry-run succeeded for $baseUrl' : 'Published to $baseUrl');
      return;
    }

    if (!dryRun) {
      final listed = await _versionAlreadyListed(
        baseUrl: baseUrl,
        token: token,
        packageName: identity.name,
        version: identity.version,
      );
      if (forgejoFailureIsIdempotentDuplicate(output, versionAlreadyListed: listed)) {
        stdout.writeln('Version ${identity.version} is already published; treating as success.');
        return;
      }
    }

    throw ProcessException('dart', publishArgs, output, publishResult.exitCode);
  } finally {
    if (credentialCache.existsSync()) {
      await credentialCache.delete(recursive: true);
    }
  }
}

Future<bool> _versionAlreadyListed({
  required String baseUrl,
  required String token,
  required String packageName,
  required String version,
}) async {
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 15);
  try {
    final versionUri = forgejoPackageVersionUri(baseUrl, packageName, version);
    if (await _authedStatus(client, versionUri, token) == 200) {
      return true;
    }
    final metaUri = forgejoPackageMetadataUri(baseUrl, packageName);
    final meta = await _authedGet(client, metaUri, token);
    if (meta.status != 200) {
      return false;
    }
    return meta.body.contains(version);
  } on SocketException {
    return false;
  } on HttpException {
    return false;
  } finally {
    client.close(force: true);
  }
}

Future<int> _authedStatus(HttpClient client, Uri uri, String token) async {
  final loaded = await _authedGet(client, uri, token);
  return loaded.status;
}

Future<({int status, String body})> _authedGet(HttpClient client, Uri uri, String token) async {
  final request = await client.getUrl(uri);
  request.followRedirects = false;
  request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  final response = await request.close().timeout(const Duration(seconds: 15));
  final body = await response.transform(utf8.decoder).join();
  return (status: response.statusCode, body: body);
}
