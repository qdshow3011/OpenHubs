import 'package:shtong/common/common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('foreign DNS fallback is routed by rules, lazily', () {
    final dns = normalizeDnsForTun({
      'enable': true,
      'nameserver': ['https://doh.pub/dns-query'],
      'fallback': ['https://dns.cloudflare.com/dns-query'],
      'nameserver-policy': {
        '+.google.com': 'https://dns.cloudflare.com/dns-query',
      },
    });

    expect(dns['respect-rules'], true);
    expect(dns['fallback-lazy-query'], true);
    expect(dns['proxy-server-nameserver'], ['223.5.5.5', '119.29.29.29']);
  });

  test('explicit DNS choices and domestic-only DNS are left alone', () {
    final explicit = normalizeDnsForTun({
      'enable': true,
      'respect-rules': false,
      'fallback': ['https://dns.google/dns-query'],
    });
    expect(explicit['respect-rules'], false);

    final domestic = normalizeDnsForTun({
      'enable': true,
      'nameserver': ['https://doh.pub/dns-query'],
    });
    expect(domestic.containsKey('respect-rules'), isFalse);
  });

  test('sniffing is enabled so bare-IP apps still match domain rules', () {
    final sniffer = normalizeSnifferForTun(null);

    expect(sniffer['enable'], true);
    expect(sniffer['override-destination'], false);
    expect(
      (sniffer['sniff'] as Map).keys,
      containsAll(['TLS', 'QUIC', 'HTTP']),
    );

    final explicit = normalizeSnifferForTun({'enable': true, 'sniff': {}});
    expect(explicit['sniff'], isEmpty);
  });
}
