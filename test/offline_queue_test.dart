import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:telcabo/demo/demo_mode.dart';
import 'package:telcabo/offline/offline_queue.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this.root);
  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => "$root/docs";

  @override
  Future<String?> getTemporaryPath() async => "$root/tmp";
}

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync("queue_test");
    Directory("${root.path}/docs").createSync();
    Directory("${root.path}/tmp").createSync();
    PathProviderPlatform.instance = _FakePathProvider(root.path);
    DemoMode.enabled = false;
  });

  tearDown(() => root.deleteSync(recursive: true));

  test("photos are copied to app storage and survive cache cleanup", () async {
    final photo = File("${root.path}/tmp/picked.jpg")..writeAsBytesSync([1, 2, 3]);
    final ok = await OfflineQueue.enqueue(
      QueueSource.intervention,
      {"demande_id": "1001", "Traitement[etat_id]": "8"},
      {"p_routeur_allume": XFile(photo.path, name: "picked.jpg")},
    );
    expect(ok, isTrue);
    photo.deleteSync(); // Android purges the cache

    final items = await OfflineQueue.items();
    expect(items, hasLength(1));
    final stored = (items.first.payload["p_routeur_allume"] as String).split(";;");
    expect(File(stored.first).existsSync(), isTrue);
    expect(stored.first, contains("offline_media"));
    expect(items.first.payload["client_ref"], items.first.id);
    expect(OfflineQueue.pending.value, 1);
    expect(OfflineQueue.pendingDemandes.value, contains("1001"));
  });

  test("concurrent saves are all kept", () async {
    await Future.wait([
      for (var i = 0; i < 20; i++)
        OfflineQueue.enqueue(QueueSource.planification,
            {"demande_id": "$i", "date_rdv": "2026-12-03 10:00:00"}, const {}),
    ]);
    final items = await OfflineQueue.items();
    expect(items, hasLength(20));
    expect(items.map((e) => e.id).toSet(), hasLength(20));
  });

  test("non-JSON values (e.g. MultipartFile) are dropped, not crashing", () async {
    final ok = await OfflineQueue.enqueue(QueueSource.annulation,
        {"demande_id": "5", "commentaire": "x", "blob": Object()}, const {});
    expect(ok, isTrue);
    final item = (await OfflineQueue.items()).single;
    expect(item.payload.containsKey("blob"), isFalse);
    expect(item.payload["commentaire"], "x");
  });

  test("legacy queue file is migrated", () async {
    File("${root.path}/docs/fileTraitementList.json").writeAsStringSync(json.encode({
      "traitementList": [
        json.encode({"data_source": "ANNULATION", "demande_id": "7"}),
        json.encode({"data_source": "BLOCkAGE", "demande_id": "8"}),
      ]
    }));
    final items = await OfflineQueue.items();
    expect(items.map((e) => e.source),
        [QueueSource.annulation, QueueSource.blockage]);
    expect(items.map((e) => e.demandeId), ["7", "8"]);
  });

  test("nothing is sent while demo mode is on", () async {
    await OfflineQueue.enqueue(
        QueueSource.annulation, {"demande_id": "9"}, const {});
    DemoMode.enabled = true;
    final r = await OfflineQueue.sync();
    expect(r.skipped, isTrue);
    expect(await OfflineQueue.items(), hasLength(1));
  });
}
