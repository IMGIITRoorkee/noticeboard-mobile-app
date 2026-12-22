import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noticeboard/services/shared_http.dart' as http;

void main() {
  test('gets share one connection and keep their own headers', () async {
    final ports = <int>{};
    final server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((r) {
      ports.add(r.connectionInfo!.remotePort);
      r.response.write(r.headers.value('authorization'));
      r.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/');

    for (final user in ['a', 'b', 'a', 'c', 'b']) {
      final response = await http.get(url, headers: {'authorization': user});
      expect(response.body, user);
    }
    expect(ports.length, 1);

    final many = await Future.wait(List.generate(
        8, (i) => http.get(url, headers: {'authorization': 'u$i'})));
    expect(many.map((r) => r.body), List.generate(8, (i) => 'u$i'));
    await server.close(force: true);
  });

  test('posts still use their own connection', () async {
    final ports = <int>{};
    final server = await HttpServer.bind('127.0.0.1', 0);
    server.listen((r) async {
      ports.add(r.connectionInfo!.remotePort);
      r.response.write(await utf8.decodeStream(r));
      r.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/');
    for (var i = 0; i < 3; i++) {
      expect((await http.post(url, body: 'n$i')).body, 'n$i');
    }
    expect(ports.length, 3);
    await server.close(force: true);
  });

  test('a dropped connection is retried once', () async {
    var connections = 0;
    final server = await ServerSocket.bind('127.0.0.1', 0);
    server.listen((socket) {
      connections++;
      var requests = 0;
      socket.listen((_) {
        // Answer the first request, then hang up on the next.
        if (++requests == 1) {
          socket.write('HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok');
        } else {
          socket.destroy();
        }
      }, onError: (_) {});
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/');
    expect((await http.get(url)).body, 'ok');
    expect((await http.get(url)).body, 'ok');
    expect(connections, 2);
    await server.close();
  });

  test('an unreachable server still fails, and errors pass through', () async {
    final server = await HttpServer.bind('127.0.0.1', 0);
    var hits = 0;
    server.listen((r) {
      hits++;
      r.response.statusCode = 401;
      r.response.close();
    });
    final url = Uri.parse('http://127.0.0.1:${server.port}/');
    expect((await http.get(url)).statusCode, 401);
    expect(hits, 1);
    await server.close(force: true);
    await expectLater(http.get(url), throwsA(isA<http.ClientException>()));
  });
}
