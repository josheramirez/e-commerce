import 'package:e_commerce/data/repositories/adress/address_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/models/address_model.dart';
import 'package:e_commerce/features/personalization/screens/address/add_new_address.dart';
import 'package:e_commerce/features/personalization/screens/address/address.dart';
import 'package:e_commerce/utils/helpers/network_manager.dart';
import 'package:e_commerce/utils/theme/theme.dart';
import 'package:e_commerce/utils/validators/validator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

class FakeRepository extends AddressRepository {
  final saved = <AddressModel>[];
  bool fail = false;

  @override
  Future<String> addAddress(AddressModel address) async {
    if (fail) throw 'No se pudo guardar';
    saved.add(address..id = 'nueva');
    return address.id;
  }

  @override
  Future<void> updateAddress(AddressModel address) async => saved[saved.indexWhere((a) => a.id == address.id)] = address;

  @override
  Future<void> deleteAddress(String addressId, {String? selectId}) async {
    saved.removeWhere((a) => a.id == addressId);
    for (final address in saved) {
      if (address.id == selectId) address.selectedAddress = true;
    }
  }

  @override
  Future<List<AddressModel>> fetchUserAddress() async => saved;
}

class FakeNetwork extends NetworkManager {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  // ignore: must_call_super
  void onClose() {}

  @override
  Future<bool> isConnected() async => true;
}

class TestController extends AddressController {
  @override
  // ignore: must_call_super
  void onInit() => myFuture = Future.value([]);
}

void main() {
  late FakeRepository repository;
  late AddressController controller;

  Future<void> openForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();

    Get.reset();
    repository = Get.put<AddressRepository>(FakeRepository()) as FakeRepository;
    Get.put<NetworkManager>(FakeNetwork());
    controller = Get.put<AddressController>(TestController());

    await tester.pumpWidget(GetMaterialApp(theme: AppTheme.lightTheme, home: const Scaffold(body: Text('Anterior'))));
    Get.to(() => const AddNewAddressScreen());
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(ElevatedButton, 'Guardar'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> fill(WidgetTester tester) async {
    for (final (label, text) in [
      ('Nombre', ' Casa '), ('Teléfono', '912345678'), ('Calle', '19 de mayo 900'),
    ]) {
      await tester.enterText(find.widgetWithText(TextFormField, label), text);
    }
    for (final (label, option) in [('Región', 'Atacama'), ('Comuna', 'Copiapó')]) {
      await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }
  }

  Future<void> closeMessages(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('empty fields show what is missing and nothing is saved', (tester) async {
    await openForm(tester);
    await save(tester);
    expect(find.text('Ingresa la calle'), findsOneWidget);
    expect(find.text('Ingresa tu teléfono'), findsOneWidget);
    expect(repository.saved, isEmpty);
  });

  testWidgets('a valid address is saved, selected, and the form is closed and emptied', (tester) async {
    await openForm(tester);
    await fill(tester);
    await save(tester);

    expect(repository.saved.single.name, 'Casa');
    expect(repository.saved.single.country, 'Chile');
    expect((repository.saved.single.state, repository.saved.single.city), ('Atacama', 'Copiapó'));
    expect(controller.selectedAddress.value.id, 'nueva');
    expect(find.text('Anterior'), findsOneWidget);
    expect(find.byType(AddNewAddressScreen), findsNothing);
    expect(controller.street.text, isEmpty);
    await closeMessages(tester);
  });

  testWidgets('if saving fails, the form stays open with the text', (tester) async {
    await openForm(tester);
    repository.fail = true;
    await fill(tester);
    await save(tester);

    expect(find.byType(AddNewAddressScreen), findsOneWidget);
    expect(find.text('Guardando Dirección'), findsNothing);
    expect(controller.street.text, '19 de mayo 900');
    await closeMessages(tester);
  });

  AddressModel address(String id, {bool selected = false}) => AddressModel(
    id: id, name: 'Casa $id', phoneNumber: '912345678', street: 'Calle', city: 'Copiapó', state: 'Atacama',
    postalCode: '', country: 'Chile', selectedAddress: selected,
  );

  testWidgets('an address is edited from its card', (tester) async {
    await openForm(tester);
    Get.back();
    await tester.pumpAndSettle();
    repository.saved.addAll([address('1', selected: true), address('2')]);
    controller.reloadAddresses();
    Get.to(() => const UserAddressScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar').last);
    await tester.pumpAndSettle();

    expect(find.text('Editar Dirección'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Trabajo');
    await save(tester);
    expect(repository.saved.map((a) => (a.id, a.name)), [('1', 'Casa 1'), ('2', 'Trabajo')]);
    expect(controller.selectedAddress.value.id, '1');
    await closeMessages(tester);
  });

  testWidgets('deleting the selected address selects another one', (tester) async {
    await openForm(tester);
    Get.back();
    await tester.pumpAndSettle();
    repository.saved.addAll([address('1', selected: true), address('2')]);
    controller.reloadAddresses();
    Get.to(() => const UserAddressScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar').first);
    await tester.pumpAndSettle();
    expect(repository.saved, hasLength(2)); // Not before confirming
    await tester.tap(find.text('Eliminar').last);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repository.saved.single.id, '2');
    expect(controller.selectedAddress.value.id, '2');
    await closeMessages(tester);
  });

  testWidgets('an old address with a commune written by hand has to choose it', (tester) async {
    await openForm(tester);
    Get.back();
    await tester.pumpAndSettle();
    final old = AddressModel(
      id: '1', name: 'Casa', phoneNumber: '912345678', street: 'Calle', city: 'santiago', state: '', postalCode: '', country: 'Chile',
    );
    repository.saved.add(old);
    controller.openForm(old);
    await tester.pumpAndSettle();
    await save(tester);
    expect(find.text('Elige la región'), findsOneWidget);
    expect(repository.saved.single, old);
  });

  test('phones', () {
    for (final phone in ['912345678', '+56 9 1234 5678', '56912345678']) {
      expect(Validator.validatePhoneNumber(phone), isNull, reason: phone);
    }
    for (final phone in ['', '12345', 'abcdefghi']) {
      expect(Validator.validatePhoneNumber(phone), isNotNull, reason: phone);
    }
  });
}
