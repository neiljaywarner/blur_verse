import 'package:flutter_test/flutter_test.dart';

import '../tool/forgejo_pub_support.dart';

void main() {
  test('explicit duplicate text is idempotent even before a registry read', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'HTTP 409 version already exists',
        versionAlreadyListed: false,
      ),
      isTrue,
    );
    expect(forgejoOutputSaysDuplicate('Failed to upload the package.'), isFalse);
  });

  test('a generic upload failure is not a duplicate when the version is absent', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'Failed to upload the package.\nCommand: dart pub publish --force',
        versionAlreadyListed: false,
      ),
      isFalse,
    );
  });

  test('a generic upload failure is idempotent when the version is already listed', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'Publishing blur_verse 0.0.2\nFailed to upload the package.',
        versionAlreadyListed: true,
      ),
      isTrue,
    );
  });

  test('package version URL follows the pub protocol under the hosted base', () {
    expect(
      forgejoPackageVersionUri('$kForgejoPubUrl/', 'blur_verse', '0.0.2'),
      Uri.parse('$kForgejoPubUrl/api/packages/blur_verse/versions/0.0.2'),
    );
    expect(
      forgejoPackageMetadataUri(kForgejoPubUrl, 'blur_verse'),
      Uri.parse('$kForgejoPubUrl/api/packages/blur_verse'),
    );
  });

  test('pubspec identity reads name and version', () {
    final identity = readPubspecIdentity('name: blur_verse\nversion: "0.0.2"\n');
    expect(identity.name, 'blur_verse');
    expect(identity.version, '0.0.2');
  });
}
