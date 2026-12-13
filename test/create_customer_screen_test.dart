import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salon_booking_mobile/features/customers/data/customer_repository.dart';
import 'package:salon_booking_mobile/features/customers/models/customer_model.dart';
import 'package:salon_booking_mobile/features/customers/screens/create_customer_screen.dart';
import 'package:salon_booking_mobile/features/customers/screens/customers_screen.dart';
import 'package:salon_booking_mobile/features/dashboard/screens/dashboard_screen.dart';
import 'package:salon_booking_mobile/features/dashboard/widgets/quick_action_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openCreate(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: CustomersScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Amanda Silva'), findsOneWidget);
    await tester.tap(find.text('Add Customer'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('create customer form on a wide layout', (tester) async {
    await openCreate(tester, const Size(1280, 900));

    expect(find.text('Create Customer'), findsWidgets);
    expect(field('Customer Code'), findsOneWidget);
    expect(field('First Name'), findsOneWidget);
    expect(field('Last Name'), findsOneWidget);
    expect(field('Mobile Number'), findsOneWidget);
    expect(field('Email'), findsOneWidget);
    expect(find.widgetWithText(DropdownButtonFormField<String>, 'Gender'), findsOneWidget);
    expect(field('Date of Birth'), findsOneWidget);
    expect(field('Address'), findsOneWidget);
    expect(field('Notes'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Customer code is required'), findsOneWidget);
    expect(find.text('First name is required'), findsOneWidget);
    expect(find.text('Last name is required'), findsOneWidget);
    expect(find.text('Phone number is required.'), findsOneWidget);
    expect(find.text('Create Customer'), findsWidgets);

    await tester.enterText(field('Mobile Number'), '12345');
    await tester.enterText(field('Email'), 'not-an-email');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid phone number.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(field('Customer Code'), 'CUS-099');
    await tester.enterText(field('First Name'), 'Nimal');
    await tester.enterText(field('Last Name'), 'Perera');
    await tester.enterText(field('Mobile Number'), '0771234567');
    await tester.enterText(field('Email'), 'nimal@example.com');
    await tester.enterText(field('Address'), 'Colombo');
    await tester.enterText(field('Notes'), 'New customer');

    final genderField = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(genderField);
    await tester.tap(genderField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Male').last);
    await tester.pumpAndSettle();
    expect(tester.state<FormFieldState<String>>(genderField).value, 'Male');

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.ensureVisible(field('Date of Birth'));
    await tester.tap(field('Date of Birth'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(find.textContaining('/'), findsWidgets);

    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Nimal Perera was saved.'), findsOneWidget);
    expect(find.text('Manage customer records and relationships'), findsOneWidget);
    expect(find.text('Amanda Silva'), findsOneWidget);
  });

  testWidgets('cancel returns to the customers list', (tester) async {
    await openCreate(tester, const Size(1280, 900));

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Manage customer records and relationships'), findsOneWidget);
    expect(find.text('Add Customer'), findsOneWidget);
    expect(find.text('Amanda Silva'), findsOneWidget);
  });

  testWidgets('narrow layout does not overflow', (tester) async {
    await openCreate(tester, const Size(360, 800));

    expect(find.text('Create Customer'), findsWidgets);
    expect(field('First Name'), findsOneWidget);
    expect(field('Last Name'), findsOneWidget);

    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard opens create customer', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(home: DashboardScreen()));
    await tester.pumpAndSettle();

    final customersModule = find.widgetWithText(QuickActionCard, 'Customer');
    await tester.ensureVisible(customersModule);
    await tester.tap(customersModule);
    await tester.pumpAndSettle();

    expect(find.text('Add Customer'), findsOneWidget);
    await tester.tap(find.text('Add Customer'));
    await tester.pumpAndSettle();

    expect(find.text('Customer Code'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create screen builds directly without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: CreateCustomerScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Customer Code'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved account stays when WhatsApp fails and save cannot run twice', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _OnboardingRepository();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CreateCustomerScreen(repository: repository),
            ));
          },
          child: const Text('Open'),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('whatsapp-opt-in')), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byKey(const Key('whatsapp-opt-in'))).value, isFalse);
    await tester.enterText(field('First Name'), 'Nimal');
    await tester.enterText(field('Last Name'), 'Perera');
    await tester.enterText(field('Mobile Number'), '0771234567');
    await tester.ensureVisible(find.byKey(const Key('whatsapp-opt-in')));
    await tester.tap(find.byKey(const Key('whatsapp-opt-in')));
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(repository.creates, 1);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    repository.release();
    await tester.pumpAndSettle();
    expect(repository.lastOptIn, isTrue);
    expect(
      find.text('The customer account was created, but the WhatsApp message was not sent.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('resend-whatsapp')), findsOneWidget);
    expect(find.text('Create Customer'), findsWidgets);
  });

  testWidgets('editing customer can save consent and send WhatsApp onboarding', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _EditingOnboardingRepository();
    final customer = Customer(
      id: 8,
      customerCode: 'CUS000008',
      firstName: 'Nimal',
      lastName: 'Perera',
      mobileNumber: '0771234567',
      whatsAppOptIn: true,
      createdDate: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CreateCustomerScreen(
                repository: repository,
                customer: customer,
              ),
            ));
          },
          child: const Text('Open'),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final consent = find.byKey(const Key('whatsapp-opt-in'));
    expect(tester.widget<CheckboxListTile>(consent).value, isTrue);
    expect(find.byKey(const Key('save-and-send-whatsapp')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('save-and-send-whatsapp')));
    await tester.tap(find.byKey(const Key('save-and-send-whatsapp')));
    await tester.pumpAndSettle();

    expect(repository.updatedOptIn, isTrue);
    expect(repository.sentCustomerId, 8);
    expect(repository.sentOptIn, isTrue);
    expect(tester.takeException(), isNull);
  });
}

class _OnboardingRepository extends CustomerRepository {
  _OnboardingRepository() : super();

  final Completer<void> _gate = Completer<void>();
  int creates = 0;
  bool? lastOptIn;

  void release() {
    if (!_gate.isCompleted) _gate.complete();
  }

  @override
  bool get isApiBacked => true;

  @override
  Future<Customer> create({
    required String firstName,
    required String lastName,
    required String mobileNo,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? remarks,
    bool whatsAppOptIn = false,
  }) async {
    creates++;
    lastOptIn = whatsAppOptIn;
    await _gate.future;
    return Customer(
      id: 3,
      customerCode: 'CUS000003',
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      mobileNumber: mobileNo.trim(),
      createdDate: DateTime(2026, 1, 1),
      onboarding: const CustomerOnboardingNotice(
        accountCreated: true,
        pendingActivation: true,
        status: 'Failed',
        message: 'The customer account was created, but the WhatsApp message was not sent.',
      ),
    );
  }
}

class _EditingOnboardingRepository extends CustomerRepository {
  _EditingOnboardingRepository() : super();

  bool? updatedOptIn;
  bool? sentOptIn;
  int? sentCustomerId;

  @override
  bool get isApiBacked => true;

  @override
  Future<Customer> update(Customer customer) async {
    updatedOptIn = customer.whatsAppOptIn;
    return customer;
  }

  @override
  Future<Customer> resendOnboarding(
    int customerId, {
    required bool whatsAppOptIn,
  }) async {
    sentCustomerId = customerId;
    sentOptIn = whatsAppOptIn;
    return Customer(
      id: customerId,
      customerCode: 'CUS000008',
      firstName: 'Nimal',
      lastName: 'Perera',
      mobileNumber: '0771234567',
      whatsAppOptIn: whatsAppOptIn,
      createdDate: DateTime(2026, 1, 1),
      onboarding: const CustomerOnboardingNotice(
        accountCreated: true,
        pendingActivation: false,
        status: 'Sent',
        message: 'WhatsApp onboarding was sent.',
      ),
    );
  }
}
