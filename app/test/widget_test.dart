import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mmr_printing/domain/services/stl_mesh_parser.dart';
import 'package:mmr_printing/main.dart';

void main() {
  testWidgets('Root URL / redirects cleanly to Welcome for Chrome web',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/'));
    await tester.pumpAndSettle();

    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
  });

  testWidgets('Welcome -> Guest -> Home -> Ready-Made Shop flow works',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp());
    await tester.pumpAndSettle();

    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    expect(find.text('What will you print today?'), findsOneWidget);
    expect(find.text('Campus tee'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Browse all'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Browse all'));
    await tester.pumpAndSettle();

    expect(find.text('Ready-made shop'), findsOneWidget);
    expect(find.text('Cyber Ronin Tee'), findsOneWidget);
  });

  testWidgets('New Print 3-step wizard opens quote confirm dialog and chat',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/print'));
    await tester.pumpAndSettle();

    expect(find.text('What are you printing?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Choose a saved design'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Choose a saved design'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a design'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Continue'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Review your quote request'), findsOneWidget);
    await tester.ensureVisible(find.text('Draft quote message'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Draft quote message'));
    await tester.pumpAndSettle();

    expect(find.text('Send quote request?'), findsOneWidget);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(find.text('MMR Printing'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Admin Studio orders and workflow stages render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MmrPrintingApp(initialLocation: '/admin/orders'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin orders'), findsOneWidget);
    expect(find.text('Apokon Print Studio'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Open proof review'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Open proof review').first);
    await tester.pumpAndSettle();

    expect(find.text('Proof review'), findsOneWidget);
    expect(find.text('Pre-flight checks'), findsOneWidget);
  });

  testWidgets('3D interactive preview canvas renders & switches presets',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MmrPrintingApp(initialLocation: '/designs/des_wave/preview-3d'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Interactive 3D model preview'), findsOneWidget);
    expect(find.text('Live canvas'), findsOneWidget);
    await tester.tap(find.text('Top'));
    await tester.pumpAndSettle();
    expect(find.text('18° / 72°'), findsOneWidget);
  });

  testWidgets('T-Shirt apparel mockup canvas renders & switches sides',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MmrPrintingApp(
        initialLocation: '/designs/des_campus_tee/preview-tee',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Apparel print mockup'), findsOneWidget);
    await tester.tap(find.text('Back').first);
    await tester.pumpAndSettle();
    expect(find.text('Back · Chest'), findsOneWidget);
  });

  test('StlMeshParser parses both ASCII and Binary STL meshes accurately', () {
    const ascii = '''
solid cube
  facet normal 0 0 1
    outer loop
      vertex 0 0 0
      vertex 120 0 0
      vertex 120 66 54
    endloop
  endfacet
endsolid cube
''';
    final parsedAscii =
        StlMeshParser.parse(Uint8List.fromList(ascii.codeUnits));
    expect(parsedAscii, isNotNull);
    expect(parsedAscii!.isBinary, isFalse);
    expect(parsedAscii.totalTriangleCount, 1);
    expect(parsedAscii.formattedDimensions, '120 × 66 × 54 mm');

    // Minimal valid Binary STL (80-byte header + 4-byte count=1 + 50-byte triangle)
    final bytes = Uint8List(84 + 50);
    final bd = ByteData.sublistView(bytes);
    bd.setUint32(80, 1, Endian.little);
    bd.setFloat32(84 + 12, 0, Endian.little);
    bd.setFloat32(84 + 16, 0, Endian.little);
    bd.setFloat32(84 + 20, 0, Endian.little);
    bd.setFloat32(84 + 24, 96, Endian.little);
    bd.setFloat32(84 + 28, 72, Endian.little);
    bd.setFloat32(84 + 32, 0, Endian.little);
    bd.setFloat32(84 + 36, 0, Endian.little);
    bd.setFloat32(84 + 40, 0, Endian.little);
    bd.setFloat32(84 + 44, 84, Endian.little);

    final parsedBin = StlMeshParser.parse(bytes);
    expect(parsedBin, isNotNull);
    expect(parsedBin!.isBinary, isTrue);
    expect(parsedBin.totalTriangleCount, 1);
    expect(parsedBin.formattedDimensions, '96 × 72 × 84 mm');
  });

  testWidgets('Order Chat opens GCash QR payment sheet',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MmrPrintingApp(initialLocation: '/chat/ord_0241'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send GCash QR'));
    await tester.pumpAndSettle();

    expect(find.text('Pay via GCash'), findsOneWidget);
    expect(find.text('MMR PRINTING TAGUM'), findsOneWidget);
  });

  testWidgets('Pickup ready order opens Apokon Studio Pickup Pass sheet',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/orders'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pickup ready').first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Pickup pass').first);
    await tester.tap(find.text('Pickup pass').first);
    await tester.pumpAndSettle();

    expect(find.text('APOKON STUDIO PICKUP PASS'), findsOneWidget);
    expect(find.text('#0235'), findsWidgets);
  });

  testWidgets('Mobile viewport (390x844) uses bottom NavigationBar cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/home'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('WORKSPACE'), findsNothing);
    expect(find.text('What will you print today?'), findsOneWidget);
  });

  testWidgets('Tablet viewport (800x900) uses compact VFX rail cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/home'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('WORKSPACE'), findsNothing);
    expect(find.text('What will you print today?'), findsOneWidget);
  });

  testWidgets('Desktop viewport (1366x900) renders VFX sidebar & split screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Desktop Auth Split Layout
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/welcome'));
    await tester.pumpAndSettle();
    expect(find.text('Custom prints made in Tagum'), findsOneWidget);

    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    // 2. Desktop Home with persistent 240px VFX Sidebar
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(find.text('Admin Studio'), findsOneWidget);
    expect(find.text('What will you print today?'), findsOneWidget);

    // 3. Desktop Ready-Made Shop + Print Bag sidebar
    await tester.tap(find.text('Ready-made shop').first);
    await tester.pumpAndSettle();
    expect(find.text('Cyber Ronin Tee'), findsOneWidget);
    await tester.tap(find.text('Bag').first);
    await tester.pumpAndSettle();
    expect(find.text('Your Print Bag'), findsOneWidget);

    // 4. Desktop Admin Studio Sidebar + KPI + Split Shop Editor
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('desktop_admin_orders'),
        initialLocation: '/admin/orders',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('STUDIO OPS'), findsOneWidget);
    expect(find.text('Admin orders'), findsOneWidget);
    expect(find.text('Pickup ready'), findsWidgets);

    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('desktop_admin_shop'),
        initialLocation: '/admin/shop',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add new product'), findsOneWidget);
    expect(find.text('Published items'), findsOneWidget);

    // 5. Desktop 3D Preview & Order Chat split panes
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('desktop_preview_3d'),
        initialLocation: '/designs/des_wave/preview-3d',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Interactive 3D model preview'), findsOneWidget);

    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('desktop_order_chat'),
        initialLocation: '/chat/ord_0241',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pay via GCash QR'), findsOneWidget);
  });
}
