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

  testWidgets(
      'Welcome -> Guest has zero sample data, no Admin Studio, and prompts sign-up on actions',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp());
    await tester.pumpAndSettle();

    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
    expect(find.text('Admin Studio'), findsNothing);
    expect(find.text('Open Admin Studio'), findsNothing);

    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    expect(find.text('What will you print today?'), findsOneWidget);
    expect(find.text('Browsing as Guest'), findsOneWidget);
    // Guest sees zero sample customer orders
    expect(find.text('Campus tee'), findsNothing);

    await tester.ensureVisible(find.text('Browse all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse all'));
    await tester.pumpAndSettle();

    expect(find.text('Ready-made shop'), findsOneWidget);
    expect(find.text('Cyber Ronin Tee'), findsOneWidget);

    // Attempting to add to bag as Guest prompts sign-up
    await tester.ensureVisible(find.text('Bag').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bag').first);
    await tester.pumpAndSettle();
    expect(find.text('Sign up to order from the shop'), findsOneWidget);
    expect(find.text('Create free account'), findsOneWidget);
  });

  testWidgets('New Print 3-step wizard opens quote confirm dialog and chat',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/print'));
    await tester.pumpAndSettle();

    expect(find.text('What are you printing?'), findsOneWidget);
    await tester.ensureVisible(find.text('Choose a saved design'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a saved design'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a design'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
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
      const MmrPrintingApp(
        initialLocation: '/admin/orders',
        initialAsAdmin: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin orders'), findsOneWidget);
    expect(find.text('Apokon Print Studio'), findsOneWidget);

    await tester.ensureVisible(find.text('Open proof review').first);
    await tester.pumpAndSettle();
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

    // 1. Desktop Auth Split Layout (no Admin Studio shortcut)
    await tester.pumpWidget(const MmrPrintingApp(initialLocation: '/welcome'));
    await tester.pumpAndSettle();
    expect(find.text('Custom prints made in Tagum'), findsOneWidget);
    expect(find.text('Open Admin Studio'), findsNothing);

    await tester.tap(find.text('Continue as Guest'));
    await tester.pumpAndSettle();

    // 2. Desktop Home with persistent 240px VFX Sidebar as Guest
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(find.text('Admin Studio'), findsNothing);
    expect(find.text('Guest'), findsWidgets);
    expect(find.text('Browsing as Guest'), findsOneWidget);
    expect(find.text('What will you print today?'), findsOneWidget);

    // 3. Desktop Ready-Made Shop + Print Bag sidebar (signed-in customer session)
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('desktop_shop_customer'),
        initialLocation: '/shop',
      ),
    );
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
        initialAsAdmin: true,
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
        initialAsAdmin: true,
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

  test('StlMeshParser parses Wavefront OBJ meshes and sample rover STL', () {
    const obj = '''
v 0 0 0
v 100 0 0
v 100 50 0
v 0 50 40
f 1 2 3 4
''';
    final parsedObj = StlMeshParser.parseObj(Uint8List.fromList(obj.codeUnits));
    expect(parsedObj, isNotNull);
    expect(parsedObj!.totalTriangleCount, 2);
    expect(parsedObj.formattedDimensions, '100 × 40 × 50 mm');

    final roverBytes = StlMeshParser.buildSampleRoverStlBytes();
    final roverMesh = StlMeshParser.parse(roverBytes);
    expect(roverMesh, isNotNull);
    expect(roverMesh!.totalTriangleCount, greaterThan(20));
  });

  testWidgets(
      '3D Design & Polish flow: Customer inspects Blender 3D revision & agrees',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Service selection shows 3D Design & Polish (.blend)
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('polish_service'),
        initialLocation: '/print',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3D Design & Polish'), findsOneWidget);
    await tester.tap(find.text('3D Design & Polish'));
    await tester.pumpAndSettle();
    expect(find.text('How 3D Design & Polish works'), findsOneWidget);

    // 2. Customer Order Chat for seeded .blend order shows revision & agreement
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('polish_chat'),
        initialLocation: '/chat/ord_0243',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Capstone_Rover_Draft.blend'), findsOneWidget);
    expect(find.text('Capstone Rover Chassis · Rev v1'), findsOneWidget);

    await tester.ensureVisible(find.text('Approve Design Agreement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve Design Agreement'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Design Agreement?'), findsOneWidget);
    await tester.tap(find.text('Approve Agreement'));
    await tester.pumpAndSettle();

    expect(find.text('Design Agreement confirmed'), findsOneWidget);
  });

  testWidgets(
      'Admin Blender Workbench downloads .blend, uploads revision & delivers final 3D model',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('admin_blender_workbench'),
        initialLocation: '/admin/orders/ord_0243/proof',
        initialAsAdmin: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Blender Studio Workflow'), findsOneWidget);
    expect(find.text('Download .blend'), findsOneWidget);

    // Upload a new Blender 3D revision (.stl)
    await tester.ensureVisible(find.text('Upload 3D revision'));
    await tester.tap(find.text('Upload 3D revision'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Rev v2'), findsWidgets);

    // Deliver final 3D model to customer
    await tester.ensureVisible(find.text('Send final 3D model to customer'));
    await tester.tap(find.text('Send final 3D model to customer'));
    await tester.pumpAndSettle();

    expect(find.text('Send final 3D model to customer?'), findsOneWidget);
    await tester.tap(find.text('Deliver 3D model'));
    await tester.pumpAndSettle();

    expect(find.text('3D model sent'), findsOneWidget);
  });

  testWidgets(
      'Tapping a Ready-Made Shop product opens full individual preview & bag flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // 1. Open Ready-Made Shop and tap Cyber Ronin Tee
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('shop_to_detail'),
        initialLocation: '/shop',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cyber Ronin Tee').first);
    await tester.pumpAndSettle();

    expect(find.text('Studio photo'), findsOneWidget);
    expect(find.text('Apparel mockup'), findsOneWidget);
    expect(find.text('More ready-made designs'), findsOneWidget);

    // Switch to interactive Apparel mockup preview
    await tester.tap(find.text('Apparel mockup'));
    await tester.pumpAndSettle();
    expect(find.text('Front · Jet Black'), findsOneWidget);

    // Add to Print Bag from detail screen
    await tester.ensureVisible(find.text('Add to Print Bag · ₱399'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to Print Bag · ₱399'));
    await tester.pumpAndSettle();
    expect(find.text('1 in bag'), findsOneWidget);

    // 2. Open a 3D product directly (/shop/prod_iot_case) & inspect 3D view
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('shop_3d_detail'),
        initialLocation: '/shop/prod_iot_case',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('IoT Sensor Case'), findsWidgets);
    expect(find.text('3D view'), findsOneWidget);
    await tester.tap(find.text('3D view'));
    await tester.pumpAndSettle();
    expect(find.text('Drag to rotate · Ice Blue PLA'), findsOneWidget);
  });

  testWidgets(
      'Admin Studio requires dedicated admin account and blocks unauthenticated /admin access',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Direct /admin/orders without Admin login redirects cleanly to /sign-in
    await tester.pumpWidget(
      const MmrPrintingApp(
        key: ValueKey('admin_route_guard'),
        initialLocation: '/admin/orders',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin orders'), findsNothing);
    expect(find.text('Sign in as Studio Admin'), findsNothing);
    expect(find.text('Sign in'), findsWidgets);

    // Wrong password for admin account is rejected
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin@mmrprinting.ph');
    await tester.enterText(fields.at(1), 'wrongpass');
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.text('Admin orders'), findsNothing);

    // Valid dedicated admin credentials unlock Admin Studio
    await tester.enterText(fields.at(1), 'mmrprint2026');
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('Admin orders'), findsOneWidget);
    expect(find.text('STUDIO OPS'), findsOneWidget);

    // Open Admin Studio Settings sheet (GCash, Apokon info, Password, Demo Reset)
    await tester.tap(find.text('Studio settings'));
    await tester.pumpAndSettle();
    expect(find.text('GCash & Pickup Details'), findsOneWidget);
    await tester.drag(
      find.text('GCash & Pickup Details'),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin Account Password'), findsOneWidget);
    await tester.drag(
      find.text('Admin Account Password'),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('Production Launch Reset'), findsOneWidget);
  });
}
