import 'package:crypto/crypto.dart';

/// A group SRP-6a computes in: a safe prime [n], a generator [g] of it, and
/// the [hash] every step uses. The same groups as halkyone_base_client's
/// (`lib/src/srp/srp_group.dart`), which the interoperability test holds
/// them to.
final class SrpGroup {
  SrpGroup({required this.n, required this.g, required this.hash});

  /// RFC 5054's 3072-bit group (generator 5) with SHA-256: what Halkyon signs
  /// in with.
  static final rfc5054Group3072 = SrpGroup(
    n: BigInt.parse(_n3072, radix: 16),
    g: BigInt.from(5),
    hash: sha256,
  );

  /// RFC 5054's 1024-bit group (generator 2) with SHA-1: only for the test
  /// vectors of RFC 5054's Appendix B, never to sign in with.
  static final rfc5054TestVectorGroup = SrpGroup(
    n: BigInt.parse(_n1024, radix: 16),
    g: BigInt.two,
    hash: sha1,
  );

  /// The safe prime N.
  final BigInt n;

  /// The generator g.
  final BigInt g;

  /// H, SHA-256 in production.
  final Hash hash;

  /// How many bytes N takes: what PAD() fills to.
  int get length => (n.bitLength + 7) ~/ 8;
}

/// RFC 5054, Appendix A, the 3072-bit group's N.
const _n3072 =
    'FFFFFFFFFFFFFFFFC90FDAA22168C234C4C6628B80DC1CD129024E088A67CC74'
    '020BBEA63B139B22514A08798E3404DDEF9519B3CD3A431B302B0A6DF25F1437'
    '4FE1356D6D51C245E485B576625E7EC6F44C42E9A637ED6B0BFF5CB6F406B7ED'
    'EE386BFB5A899FA5AE9F24117C4B1FE649286651ECE45B3DC2007CB8A163BF05'
    '98DA48361C55D39A69163FA8FD24CF5F83655D23DCA3AD961C62F356208552BB'
    '9ED529077096966D670C354E4ABC9804F1746C08CA18217C32905E462E36CE3B'
    'E39E772C180E86039B2783A2EC07A28FB5C55DF06F4C52C9DE2BCBF695581718'
    '3995497CEA956AE515D2261898FA051015728E5A8AAAC42DAD33170D04507A33'
    'A85521ABDF1CBA64ECFB850458DBEF0A8AEA71575D060C7DB3970F85A6E1E4C7'
    'ABF5AE8CDB0933D71E8C94E04A25619DCEE3D2261AD2EE6BF12FFA06D98A0864'
    'D87602733EC86A64521F2B18177B200CBBE117577A615D6C770988C0BAD946E2'
    '08E24FA074E5AB3143DB5BFCE0FD108E4B82D120A93AD2CAFFFFFFFFFFFFFFFF';

/// RFC 5054, Appendix A, the 1024-bit group's N.
const _n1024 =
    'EEAF0AB9ADB38DD69C33F80AFA8FC5E86072618775FF3C0B9EA2314C9C256576'
    'D674DF7496EA81D3383B4813D692C6E0E0D5D8E250B98BE48E495C1D6089DAD1'
    '5DC7D7B46154D6B6CE8EF4AD69B15D4982559B297BCF1885C529F566660E57EC'
    '68EDBC3C05726CC02FD4CBF4976EAA9AFD5138FE8376435B9FC61D2FC0EB06E3';
