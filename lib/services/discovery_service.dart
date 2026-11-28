import 'dart:convert';
import 'dart:io';

class DiscoveryService {
  static const int discoveryPort = 45678;
  static const String probeMessage = 'ANNUNCI_DISCOVER';

  Future<RawDatagramSocket> start(int httpPort) async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      discoveryPort,
      reuseAddress: true,
    );

    socket.listen((RawSocketEvent event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null) return;

      final message = utf8.decode(datagram.data, allowMalformed: true).trim();
      if (message == probeMessage) {
        final payload = jsonEncode({
          'service': 'annunci_server',
          'port': httpPort,
        });
        socket.send(utf8.encode(payload), datagram.address, datagram.port);
      }
    });

    return socket;
  }
}