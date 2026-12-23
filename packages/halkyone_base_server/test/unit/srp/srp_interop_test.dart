import 'dart:convert';
import 'dart:math';

import 'package:halkyone_base_client/src/srp/srp_math.dart' as client_math;
import 'package:halkyone_base_client/srp.dart' as client;
import 'package:halkyone_base_server/src/srp/srp_group.dart';
import 'package:halkyone_base_server/src/srp/srp_math.dart';
import 'package:halkyone_base_server/src/srp/srp_server.dart';
import 'package:test/test.dart';

/// The register's half (this package) against the device's
/// (halkyone_base_client) in the group Halkyon signs in with: both compute
/// alike, a right password signs in, and nothing else does.
void main() {
  final production = SrpGroup.rfc5054Group3072;
  final clientGroup = client.SrpGroup.rfc5054Group3072;
  final random = Random(20261020);
  final identity = utf8.encode('3f2a9c1e-account');
  final salt = List.generate(16, (_) => random.nextInt(256));
  // x as halkyone_keys makes it: 256 bits from the password's Argon2id.
  final privateValue = client_math.numberOf(
    List.generate(32, (_) => random.nextInt(256)),
  );
  final verifier = client.srpVerifier(clientGroup, privateValue);

  /// One sign-in up to the client's proof: the client, the register's
  /// challenge, and what the client answered.
  ({
    client.SrpClient device,
    SrpChallenge challenge,
    client.SrpClientProof proof,
  })
  signIn({BigInt? withPrivateValue}) {
    final device = client.SrpClient(clientGroup);
    final challenge = srpChallenge(production, verifier);
    final step = device.respond(
      identity: identity,
      salt: salt,
      privateValue: withPrivateValue ?? privateValue,
      serverValue: challenge.publicValue,
    );
    return (
      device: device,
      challenge: challenge,
      proof: step as client.SrpClientProof,
    );
  }

  SrpVerification verify(
    SrpChallenge challenge, {
    required BigInt clientValue,
    required List<int> clientProof,
  }) => srpVerify(
    production,
    identity: identity,
    salt: salt,
    verifier: verifier,
    challenge: challenge,
    clientValue: clientValue,
    clientProof: clientProof,
  );

  group('both halves compute alike', () {
    test('the same group: N, g and H', () {
      expect(production.n, clientGroup.n);
      expect(production.g, clientGroup.g);
      expect(production.hash, same(clientGroup.hash));
      expect(
        SrpGroup.rfc5054TestVectorGroup.n,
        client.SrpGroup.rfc5054TestVectorGroup.n,
      );
    });

    test('k, u, K, M1 and M2 alike for the same values', () {
      final clientValue = client.SrpClient(clientGroup).publicValue;
      final serverValue = srpChallenge(production, verifier).publicValue;
      final secret = client_math.numberOf(
        List.generate(48, (_) => random.nextInt(256)),
      );
      expect(
        multiplierOf(production),
        client_math.multiplierOf(clientGroup),
      );
      expect(
        scramblerOf(production, clientValue, serverValue),
        client_math.scramblerOf(clientGroup, clientValue, serverValue),
      );
      final key = sessionKeyOf(production, secret);
      expect(key, client_math.sessionKeyOf(clientGroup, secret));
      final m1 = clientProofOf(
        production,
        identity: identity,
        salt: salt,
        clientValue: clientValue,
        serverValue: serverValue,
        sessionKey: key,
      );
      expect(
        m1,
        client_math.clientProofOf(
          clientGroup,
          identity: identity,
          salt: salt,
          clientValue: clientValue,
          serverValue: serverValue,
          sessionKey: key,
        ),
      );
      expect(
        serverProofOf(
          production,
          clientValue: clientValue,
          clientProof: m1,
          sessionKey: key,
        ),
        client_math.serverProofOf(
          clientGroup,
          clientValue: clientValue,
          clientProof: m1,
          sessionKey: key,
        ),
      );
    });
  });

  test('the right password signs in: the register accepts M1, the client '
      'M2, and both share K', () {
    final (:device, :challenge, :proof) = signIn();
    final verification = verify(
      challenge,
      clientValue: device.publicValue,
      clientProof: proof.proof,
    );
    expect(verification, isA<SrpAccepted>());
    final accepted = verification as SrpAccepted;
    expect(proof.verifiesServer(accepted.serverProof), isTrue);
    expect(accepted.sessionKey, proof.sessionKey);
    // SHA-256: 32 bytes each.
    expect(proof.proof, hasLength(32));
    expect(accepted.serverProof, hasLength(32));
  });

  test('every sign-in has new secrets: another A, B and K', () {
    final first = signIn();
    final second = signIn();
    expect(first.device.publicValue, isNot(second.device.publicValue));
    expect(
      first.challenge.publicValue,
      isNot(second.challenge.publicValue),
    );
    expect(first.proof.sessionKey, isNot(second.proof.sessionKey));
  });

  group('refused', () {
    test('a wrong password', () {
      final (:device, :challenge, :proof) = signIn(
        withPrivateValue: privateValue + BigInt.one,
      );
      expect(
        verify(
          challenge,
          clientValue: device.publicValue,
          clientProof: proof.proof,
        ),
        isA<SrpRefused>().having(
          (refused) => refused.reason,
          'reason',
          SrpRefusal.wrongProof,
        ),
      );
    });

    test('an A tampered with on the way', () {
      final (:device, :challenge, :proof) = signIn();
      expect(
        verify(
          challenge,
          clientValue: device.publicValue + BigInt.one,
          clientProof: proof.proof,
        ),
        isA<SrpRefused>().having(
          (refused) => refused.reason,
          'reason',
          SrpRefusal.wrongProof,
        ),
      );
    });

    test("a B tampered with on the way: the client's proof then fails", () {
      final device = client.SrpClient(clientGroup);
      final challenge = srpChallenge(production, verifier);
      final proof = device.respond(
        identity: identity,
        salt: salt,
        privateValue: privateValue,
        serverValue: challenge.publicValue + BigInt.one,
      ) as client.SrpClientProof;
      expect(
        verify(
          challenge,
          clientValue: device.publicValue,
          clientProof: proof.proof,
        ),
        isA<SrpRefused>(),
      );
    });

    test('an M1 tampered with', () {
      final (:device, :challenge, :proof) = signIn();
      final tampered = [...proof.proof]..[0] ^= 1;
      expect(
        verify(
          challenge,
          clientValue: device.publicValue,
          clientProof: tampered,
        ),
        isA<SrpRefused>().having(
          (refused) => refused.reason,
          'reason',
          SrpRefusal.wrongProof,
        ),
      );
      expect(
        verify(
          challenge,
          clientValue: device.publicValue,
          clientProof: proof.proof.sublist(1),
        ),
        isA<SrpRefused>(),
      );
    });

    test("an M2 tampered with: the client doesn't trust the register", () {
      final (:device, :challenge, :proof) = signIn();
      final accepted = verify(
        challenge,
        clientValue: device.publicValue,
        clientProof: proof.proof,
      ) as SrpAccepted;
      final tampered = [...accepted.serverProof]..[31] ^= 0x80;
      expect(proof.verifiesServer(tampered), isFalse);
      expect(proof.verifiesServer(accepted.serverProof.sublist(1)), isFalse);
    });

    for (final (name, value) in [
      ('zero', BigInt.zero),
      ('N', production.n),
      ('a multiple of N', production.n * BigInt.from(3)),
      ('above N', production.n + BigInt.two),
      ('negative', -BigInt.one),
    ]) {
      test('an A that is $name (which, ≡ 0 mod N, would sign anyone in)', () {
        final (:device, :challenge, :proof) = signIn();
        expect(
          verify(challenge, clientValue: value, clientProof: proof.proof),
          isA<SrpRefused>().having(
            (refused) => refused.reason,
            'reason',
            SrpRefusal.invalidClientValue,
          ),
        );
      });
    }

    test("an attacker's A ≡ 0 can't make a proof that passes: with S = 0 "
        "the proof it would make is refused before it's looked at", () {
      final challenge = srpChallenge(production, verifier);
      final forgedKey = sessionKeyOf(production, BigInt.zero);
      final forgedProof = clientProofOf(
        production,
        identity: identity,
        salt: salt,
        clientValue: BigInt.zero,
        serverValue: challenge.publicValue,
        sessionKey: forgedKey,
      );
      expect(
        verify(challenge, clientValue: production.n, clientProof: forgedProof),
        isA<SrpRefused>(),
      );
      expect(
        verify(challenge, clientValue: BigInt.zero, clientProof: forgedProof),
        isA<SrpRefused>(),
      );
    });
  });
}
