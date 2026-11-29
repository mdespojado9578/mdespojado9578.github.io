// === START OF PART 1 ===
import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

void main() {
  runApp(const URLensApp());
}

// ── API Service ───────────────────────────────────────────────────────────────
class ApiService {
  static const String baseUrl = 'https://lexterfosho-urlens-api.hf.space';

  static Future<Map<String, dynamic>> analyzeUrl(
    String url, {
    required http.Client client,
  }) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'url': url}),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Connection failed: $e');
    }
  }
}

// ── Scan Result Model ─────────────────────────────────────────────────────────
class ScanResult {
  final String url;
  final int trustScore;
  final String riskLevel;
  final String recommendation;
  final Map<String, dynamic> results;
  final Map<String, dynamic> gate;
  final Map<String, dynamic> safeBrowsing;
  final Map<String, dynamic> verdict;

  ScanResult({
    required this.url,
    required this.trustScore,
    required this.riskLevel,
    required this.recommendation,
    required this.results,
    required this.gate,
    required this.safeBrowsing,
    required this.verdict,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      url: json['url'] ?? '',
      trustScore: json['trust_score'] ?? 0,
      riskLevel: json['risk_level'] ?? 'Unknown',
      recommendation: json['recommendation'] ?? 'Unknown',
      results: json['results'] ?? {},
      gate: json['gate'] ?? {},
      safeBrowsing: json['safe_browsing'] ?? {},
      verdict: json['verdict'] ?? {},
    );
  }

  // ── Gate accessors ────────────────────────────────────────────────────
  bool get isAccepted {
    if (gate.isEmpty) return true;
    return gate['accepted'] ?? false;
  }

  String get rejectionReason => gate['rejection_reason'] ?? '';
  String get gatePhase => gate['passed_phase'] ?? '';
  String get gateToolType => gate['tool_type'] ?? '';
  String? get gateRedirectUrl => gate['redirect_url'] as String?;

  // ── Safe Browsing accessors ───────────────────────────────────────────
  bool get hasThreats => safeBrowsing['threats_detected'] ?? false;
  bool get isBlocked => safeBrowsing['block'] ?? false;
  String get safeBrowsingStatus => safeBrowsing['status'] ?? 'Unknown';
  List<dynamic> get threats => safeBrowsing['threats'] ?? [];
  String? get safeBrowsingCons => safeBrowsing['cons'] as String?;

  // ── Verdict accessors ─────────────────────────────────────────────────
  String get verdictType => verdict['verdict'] ?? 'INCONCLUSIVE';
  String get verdictSummary => verdict['summary'] ?? '';
  List<dynamic> get keyConcerns => verdict['key_concerns'] ?? [];
  List<dynamic> get positiveSignals => verdict['positive_signals'] ?? [];
  String get finalRecommendation => verdict['final_recommendation'] ?? '';

  // ── Checker accessors ─────────────────────────────────────────────────
  Map<String, dynamic> get ssl => results['ssl'] ?? {};
  Map<String, dynamic> get securityHeaders =>
      results['security_headers'] ?? results['headers'] ?? {};
  Map<String, dynamic> get domain => results['domain'] ?? {};
  Map<String, dynamic> get badges => results['badges'] ?? {};
  Map<String, dynamic> get privacyPolicy =>
      results['privacy_policy'] ?? results['privacy'] ?? {};
  Map<String, dynamic> get reddit => results['reddit'] ?? {};

  Color get scoreColor {
    if (trustScore >= 80) return const Color(0xFF4ECDC4);
    if (trustScore >= 50) return const Color(0xFFDADC7D);
    return const Color(0xFFE07A5F);
  }

  Color get verdictColor {
    switch (verdictType) {
      case 'TRUSTWORTHY':
        return const Color(0xFF4ECDC4);
      case 'PROCEED_WITH_CAUTION':
        return const Color(0xFFDADC7D);
      case 'AVOID':
      case 'BLOCKED':
        return const Color(0xFFE07A5F);
      default:
        return const Color(0xFFBFC1CC);
    }
  }

  String get verdictEmoji {
    switch (verdictType) {
      case 'TRUSTWORTHY':
        return '✅';
      case 'PROCEED_WITH_CAUTION':
        return '⚠️';
      case 'AVOID':
        return '🔴';
      case 'BLOCKED':
        return '🚫';
      default:
        return '❓';
    }
  }

  String get verdictDisplayText {
    switch (verdictType) {
      case 'TRUSTWORTHY':
        return 'Trustworthy — good security signals';
      case 'PROCEED_WITH_CAUTION':
        return 'Proceed with Caution — some concerns found';
      case 'AVOID':
        return 'Avoid — serious concerns found';
      case 'BLOCKED':
        return 'BLOCKED — Malicious site detected';
      default:
        return 'Inconclusive — insufficient data';
    }
  }

  /// Plain-language summary of the scan (for users and panel presentations).
  String generateProcessLog() {
    const line = '────────────────────────────────────────────────';
    final buffer = StringBuffer();
    final when = DateTime.now().toLocal();
    final dateStr =
        '${when.year}-${when.month.toString().padLeft(2, '0')}-${when.day.toString().padLeft(2, '0')} '
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';

    buffer.writeln('URLENS — HOW THIS SITE WAS CHECKED');
    buffer.writeln('Report date: $dateStr');
    buffer.writeln('Website scanned: $url');
    buffer.writeln(line);

    // ── Gate Checker section ────────────────────────────────────────────
    buffer.writeln('');
    buffer.writeln('STEP 1: AI PLATFORM VALIDATION (GATE CHECKER)');
    if (isAccepted) {
      buffer.writeln('Result: PASSED — This is a recognized AI platform.');
      if (gateToolType.isNotEmpty) {
        buffer.writeln('Detected tool type: $gateToolType');
      }
      if (gatePhase.isNotEmpty) {
        buffer.writeln('Validated via: $gatePhase');
      }
      if (gateRedirectUrl != null && gateRedirectUrl!.isNotEmpty) {
        buffer.writeln('Auto-redirected to: $gateRedirectUrl');
      }
    } else {
      buffer.writeln('Result: REJECTED — This is not an AI platform.');
      if (rejectionReason.isNotEmpty) {
        buffer.writeln('Reason: $rejectionReason');
      }
    }

    // ── Safe Browsing section ───────────────────────────────────────────
    buffer.writeln('');
    buffer.writeln('STEP 2: GOOGLE SAFE BROWSING CHECK');
    buffer.writeln('Status: $safeBrowsingStatus');
    if (hasThreats) {
      buffer.writeln('⚠️ THREATS DETECTED!');
      for (final threat in threats) {
        if (threat is Map) {
          final type = threat['type'] ?? 'Unknown threat';
          buffer.writeln('  - $type');
        }
      }
      if (safeBrowsingCons != null && safeBrowsingCons!.isNotEmpty) {
        buffer.writeln('Details: $safeBrowsingCons');
      }
    } else {
      buffer.writeln('No threats detected by Google Safe Browsing.');
    }

    buffer.writeln('');
    buffer.writeln('SUMMARY');
    buffer.writeln(
      'URLens checked this website in six ways: connection security, '
      'website protections, how long the domain has existed, trust badges on '
      'the page, the privacy policy, and what people say online. Each check '
      'can lower the score if something looks risky. You started at 100 points.',
    );
    buffer.writeln('');
    buffer.writeln('Your final trust score: $trustScore out of 100');
    buffer.writeln('Risk level: ${_plainRisk(riskLevel)}');
    buffer.writeln('Our advice: ${_plainRecommendation(recommendation)}');

    buffer.writeln('');
    buffer.writeln('HOW YOUR SCORE WAS BUILT');
    var running = 100;
    final steps = <(String name, Map<String, dynamic> data)>[
      ('Connection security (lock icon / certificate)', ssl),
      ('Website security settings', securityHeaders),
      ('Domain age and registration', domain),
      ('Trust badges on the page', badges),
      ('Privacy policy review', privacyPolicy),
      ('Online community reports', reddit),
    ];
    buffer.writeln('   Starting score: 100 points');
    for (final step in steps) {
      final deduction = (step.$2['deduction'] as num?)?.toInt() ?? 0;
      running = (running + deduction).clamp(0, 100);
      buffer.writeln(
        '   • ${step.$1}: ${_scoreChangePhrase(deduction)} → score now $running',
      );
    }
    buffer.writeln('   Final score shown in the app: $trustScore');

    buffer.writeln('');
    buffer.writeln('DETAILED RESULTS FOR EACH CHECK');
    buffer.writeln(line);

    _writeSslSection(buffer, ssl);
    _writeHeadersSection(buffer, securityHeaders);
    _writeDomainSection(buffer, domain);
    _writeBadgesSection(buffer, badges);
    _writePrivacySection(buffer, privacyPolicy);
    _writeCommunitySection(buffer, reddit);

    buffer.writeln('');
    buffer.writeln(line);
    buffer.writeln(
      'This report explains what URLens looked at and why your score looks '
      'the way it does. For questions during a demo, walk through each '
      'section above in order.',
    );

    return buffer.toString();
  }

  static String _plainRisk(String risk) {
    switch (risk.toLowerCase()) {
      case 'low risk':
        return 'Low risk — fewer serious concerns were found';
      case 'medium risk':
        return 'Medium risk — some concerns; proceed carefully';
      case 'high risk':
        return 'High risk — several serious concerns were found';
      default:
        return risk;
    }
  }

  static String _plainRecommendation(String rec) {
    final normalized = rec
        .toLowerCase()
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (normalized == 'generally safe' || normalized == 'generallysafe') {
      return 'This site looks generally safe to use, but always use your own judgment.';
    }
    if (normalized == 'proceed with caution' ||
        normalized == 'proceedwithcaution') {
      return 'Use caution — verify before sharing personal information.';
    }
    if (normalized == 'avoid') {
      return 'We recommend avoiding this site or verifying it through other trusted sources first.';
    }
    return rec;
  }

  static String _scoreChangePhrase(int deduction) {
    if (deduction == 0) return 'no points removed';
    final points = deduction.abs();
    return '$points point${points == 1 ? '' : 's'} removed';
  }

  static void _writeLine(StringBuffer b, String text, {String indent = '   '}) {
    b.writeln('$indent$text');
  }

  static void _writeProsCons(StringBuffer b, Map<String, dynamic> data) {
    final pros = data['pros'];
    final cons = data['cons'];
    if (pros != null && pros.toString().trim().isNotEmpty) {
      _writeLine(b, 'Good sign: $pros');
    }
    if (cons != null && cons.toString().trim().isNotEmpty) {
      _writeLine(b, 'Concern: $cons');
    }
  }

  static void _writeSslSection(StringBuffer b, Map<String, dynamic> data) {
    b.writeln('');
    b.writeln('1. CONNECTION SECURITY');
    _writeLine(
      b,
      'What we checked: Is the connection to this site encrypted and is its security certificate valid?',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');
    if (data['tls_version'] != null) {
      _writeLine(b, 'Encryption level: ${data['tls_version']}');
    }
    if (data['expires'] != null) {
      _writeLine(b, 'Certificate expires: ${data['expires']}');
    }
    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }

  static const _headerFriendlyNames = <String, String>{
    'Strict-Transport-Security':
        'Forces the browser to use a secure (HTTPS) connection',
    'Content-Security-Policy':
        'Helps block harmful scripts and injected content',
    'X-Content-Type-Options':
        'Stops the browser from misreading file types (a common attack trick)',
    'Referrer-Policy':
        'Controls how much browsing information is shared with other sites',
    'Permissions-Policy':
        'Limits access to sensitive features like camera and microphone',
  };

  static void _writeHeadersSection(StringBuffer b, Map<String, dynamic> data) {
    b.writeln('');
    b.writeln('2. WEBSITE SECURITY SETTINGS');
    _writeLine(
      b,
      'What we checked: Does the site use recommended security settings that protect visitors from common online attacks?',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');

    final present = data['present_headers'];
    if (present is List && present.isNotEmpty) {
      _writeLine(b, 'Protections found on this site:');
      for (final item in present) {
        if (item is Map) {
          final name = item['header']?.toString() ?? 'Unknown';
          final friendly = _headerFriendlyNames[name] ?? name;
          _writeLine(b, '   ✓ $friendly', indent: '      ');
        }
      }
    }

    final missing = data['missing_headers'];
    if (missing is List && missing.isNotEmpty) {
      _writeLine(b, 'Protections missing on this site:');
      for (final item in missing) {
        if (item is Map) {
          final name = item['header']?.toString() ?? 'Unknown';
          final friendly = _headerFriendlyNames[name] ?? name;
          final lost = (item['deduction'] as num?)?.toInt().abs() ?? 0;
          _writeLine(
            b,
            lost > 0
                ? '   ✗ $friendly ($lost point${lost == 1 ? '' : 's'} removed)'
                : '   ✗ $friendly',
            indent: '      ',
          );
        }
      }
    }

    final missingCount = data['missing_count'];
    if (missingCount != null) {
      _writeLine(b, 'Total missing protections: $missingCount out of 5');
    }
    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }

  static void _writeDomainSection(StringBuffer b, Map<String, dynamic> data) {
    b.writeln('');
    b.writeln('3. DOMAIN AGE AND REGISTRATION');
    _writeLine(
      b,
      'What we checked: How long has this website\'s domain name existed? Brand-new domains are often used for scams.',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');
    if (data['domain'] != null) _writeLine(b, 'Domain name: ${data['domain']}');
    if (data['creation_date'] != null) {
      _writeLine(b, 'First registered: ${data['creation_date']}');
    }
    if (data['age_days'] != null) {
      final days = (data['age_days'] as num).toInt();
      final years = days ~/ 365;
      final remainder = days % 365;
      if (years > 0) {
        _writeLine(
          b,
          'Age: about $years year${years == 1 ? '' : 's'} and $remainder day${remainder == 1 ? '' : 's'}',
        );
      } else {
        _writeLine(b, 'Age: $days day${days == 1 ? '' : 's'} (very new)');
      }
    }
    if (data['registrar'] != null) {
      _writeLine(b, 'Registered through: ${data['registrar']}');
    }
    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }

  static void _writeBadgesSection(StringBuffer b, Map<String, dynamic> data) {
    b.writeln('');
    b.writeln('4. TRUST BADGES ON THE PAGE');
    _writeLine(
      b,
      'What we checked: Does the site display “secure” or “verified” badges? Some sites use fake badges to look trustworthy.',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');

    final total = data['total_badges'];
    if (total != null) _writeLine(b, 'Security-style badges found: $total');

    final legit = data['legitimate_count'];
    final fake = data['fake_count'];
    if (legit != null || fake != null) {
      _writeLine(
        b,
        'Breakdown: ${legit ?? 0} look legitimate, ${fake ?? 0} look fake or unverified',
      );
    }

    void writeBadgeList(String title, dynamic list) {
      if (list is! List || list.isEmpty) return;
      _writeLine(b, title);
      for (final item in list) {
        if (item is Map) {
          final label = item['alt_text'] ?? item['verdict'] ?? 'Badge';
          final verdict = item['verdict'];
          final note = item['pros'] ?? item['cons'];
          _writeLine(
            b,
            verdict != null ? '   • $label — $verdict' : '   • $label',
            indent: '      ',
          );
          if (note != null) _writeLine(b, '     $note', indent: '      ');
        }
      }
    }

    writeBadgeList('Legitimate badges:', data['legitimate_badges']);
    writeBadgeList('Questionable badges:', data['fake_badges']);

    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }

  static void _writePrivacySection(StringBuffer b, Map<String, dynamic> data) {
    b.writeln('');
    b.writeln('5. PRIVACY POLICY REVIEW');
    _writeLine(
      b,
      'What we checked: Can we find a privacy policy, and does it explain clearly how your data is collected, used, and shared?',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');
    if (data['privacy_url'] != null) {
      _writeLine(b, 'Policy page found at: ${data['privacy_url']}');
    }
    if (data['verdict'] != null) {
      final verdict = data['verdict'].toString();
      final plain = verdict == 'Safe'
          ? 'The policy appears clear and respectful of user rights'
          : verdict == 'Deceptive'
          ? 'The policy may hide risky data practices'
          : verdict;
      _writeLine(b, 'Overall reading: $plain');
    }
    if (data['reason'] != null && data['reason'].toString().trim().isNotEmpty) {
      _writeLine(b, 'Summary: ${data['reason']}');
    }
    final flags = data['red_flags'];
    if (flags is List && flags.isNotEmpty) {
      _writeLine(b, 'Warning signs spotted in the policy:');
      for (final flag in flags) {
        _writeLine(b, '   • $flag', indent: '      ');
      }
    }
    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }

  static void _writeCommunitySection(
    StringBuffer b,
    Map<String, dynamic> data,
  ) {
    b.writeln('');
    b.writeln('6. ONLINE COMMUNITY REPORTS');
    _writeLine(
      b,
      'What we checked: What are people saying on forums and the web about this platform — scams, data leaks, or positive reviews?',
    );
    if (data.isEmpty) {
      _writeLine(b, 'Result: This check could not be completed.');
      return;
    }
    _writeLine(b, 'Result: ${data['status'] ?? 'Unknown'}');
    if (data['platform'] != null) {
      _writeLine(b, 'Platform searched: ${data['platform']}');
    }
    if (data['sentiment'] != null) {
      final s = data['sentiment'].toString();
      final plain = switch (s) {
        'Safe' =>
          'Mostly positive or neutral — no major red flags in public discussions',
        'Concerning' => 'Some worrying reports — worth being careful',
        'Highly Negative' => 'Many serious complaints or scam warnings found',
        _ => s,
      };
      _writeLine(b, 'What people are saying: $plain');
    }
    if (data['reason'] != null && data['reason'].toString().trim().isNotEmpty) {
      _writeLine(b, 'Summary: ${data['reason']}');
    }
    final sources = data['total_sources'];
    if (sources != null) {
      _writeLine(b, 'Sources reviewed: $sources web pages and discussions');
    }
    final incidents = data['incidents'];
    if (incidents is List && incidents.isNotEmpty) {
      _writeLine(b, 'Specific issues mentioned online:');
      for (final incident in incidents) {
        _writeLine(b, '   • $incident', indent: '      ');
      }
    }
    _writeLine(b, 'Risk for this check: ${data['risk'] ?? 'Unknown'}');
    _writeLine(
      b,
      'Impact on score: ${_scoreChangePhrase((data['deduction'] as num?)?.toInt() ?? 0)}',
    );
    _writeProsCons(b, data);
  }
}
// === END OF PART 1 ===
// === START OF PART 2 ===

// ── App ───────────────────────────────────────────────────────────────────────
class URLensApp extends StatelessWidget {
  const URLensApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'URLens',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Georgia',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4ECDC4),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Color(0xFF4ECDC4),
          selectionColor: Color(0x444ECDC4),
          selectionHandleColor: Color(0xFF4ECDC4),
        ),
      ),
      home: const LandingPage(),
    );
  }
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage>
    with TickerProviderStateMixin {
  final ValueNotifier<Offset> _mousePositionNotifier = ValueNotifier(
    const Offset(0.5, 0.5),
  );
  late AnimationController _glowController;
  late AnimationController _scanController;
  late AnimationController _blinkController;
  Timer? _blinkTimer;
  final TextEditingController _urlController = TextEditingController();
  bool _isHoveringButton = false;

  // ── Video player ──────────────────────────────────────────────────────────
  late VideoPlayerController _videoController;
  bool _videoReady = false;
  final GlobalKey _backgroundKey = GlobalKey();

  // ── Feature card hover state ──────────────────────────────────────────────
  int _hoveredFeatureIndex = 0;

  // ── Team card hover state ───────────────────────────────────────────────
  int _hoveredTeamIndex = -1;

  // ── Scan state ────────────────────────────────────────────────────────────
  bool _isScanning = false;
  bool _scanDialogVisible = false;
  int _scanDialogTicket = 0;
  bool _scanMinimized = false;
  int _scanGeneration = 0;
  http.Client? _scanClient;
  ScanResult? _scanResult;
  Map<String, dynamic>? _lastApiPayload;
  String? _scanError;
  final ScrollController _pageScrollController = ScrollController();
  Timer? _scanProgressTimer;
  ValueNotifier<double>? _scanProgress;
  ValueNotifier<String>? _scanStatus;

  static const _scanActivityLines = <String>[
    'Resolving the hostname',
    'Opening a secure connection',
    'Reading the TLS certificate chain',
    'Checking certificate expiry and issuer',
    'Inspecting HSTS and security headers',
    'Reviewing the content-security policy',
    'Looking up domain age',
    'Checking registration history',
    'Searching documented incidents',
    'Matching known risk patterns',
    'Running badge verification',
    'Fetching the privacy policy',
    'Scanning policy text for deceptive clauses',
    'Collecting community reports',
    'Scoring platform risk',
  ];

  static const _scanWaitingLines = <String>[
    'Analysis engine is still processing this URL',
    'Cross-checking findings across scan layers',
    'Merging security, policy, and community signals',
    'Still working — this URL is taking a little longer',
  ];

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // ── Blink controller (drives 0 → 1 → 0 over 260 ms) ──────────────────
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    // Trigger a blink immediately after 1 s so the user notices it, then
    // every 8 seconds thereafter.
    _blinkTimer = Timer(const Duration(seconds: 1), () {
      _triggerBlink();
      _blinkTimer = Timer.periodic(const Duration(seconds: 8), (_) {
        _triggerBlink();
      });
    });

    _videoController = VideoPlayerController.asset('assets/loopvid.mp4')
      ..initialize().then((_) {
        _videoController.setLooping(true);
        _videoController.setVolume(0);
        _videoController.play();
        if (mounted) setState(() => _videoReady = true);
      });
  }

  void _triggerBlink() {
    if (!mounted) return;
    // Forward (close) then reverse (open) — natural blink
    _blinkController.forward(from: 0).then((_) {
      _blinkController.reverse();
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _scanGeneration++;
    _scanClient?.close();
    _releaseScanNotifiers();
    _pageScrollController.dispose();
    _glowController.dispose();
    _scanController.dispose();
    _blinkController.dispose();
    _urlController.dispose();
    _videoController.dispose();
    _mousePositionNotifier.dispose();
    super.dispose();
  }

  // ── Scan function ─────────────────────────────────────────────────────────
  Future<void> _startScan() async {
    final url = _urlController.text.trim();
    if (url.isEmpty || _isScanning) return;

    final scanGeneration = ++_scanGeneration;
    final client = http.Client();
    _scanClient = client;

    final progressNotifier = ValueNotifier<double>(0.04);
    final statusNotifier = ValueNotifier<String>(_scanActivityLines.first);
    _scanProgress = progressNotifier;
    _scanStatus = statusNotifier;
    _scanMinimized = false;

    setState(() {
      _isScanning = true;
      _scanResult = null;
      _lastApiPayload = null;
      _scanError = null;
    });

    unawaited(_showScanDialog());

    var requestFinished = false;
    final startedAt = DateTime.now();
    var activityIndex = 0;
    var waitingIndex = 0;
    var lastActivityChange = startedAt;

    _scanProgressTimer?.cancel();
    _scanProgressTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      if (!_isCurrentScan(scanGeneration) || requestFinished) return;

      final elapsed =
          DateTime.now().difference(startedAt).inMilliseconds / 1000.0;
      final crept = _creepScanProgress(elapsed);
      if (crept > progressNotifier.value) {
        progressNotifier.value = crept;
      }

      final now = DateTime.now();
      final waiting = progressNotifier.value >= 0.88;
      final gap = waiting
          ? const Duration(milliseconds: 2800)
          : const Duration(milliseconds: 2200);
      if (now.difference(lastActivityChange) < gap) return;
      lastActivityChange = now;

      if (waiting) {
        waitingIndex = (waitingIndex + 1) % _scanWaitingLines.length;
        statusNotifier.value = _scanWaitingLines[waitingIndex];
        return;
      }

      final cap = (progressNotifier.value * (_scanActivityLines.length - 1))
          .floor()
          .clamp(0, _scanActivityLines.length - 1);
      if (activityIndex < cap) activityIndex += 1;
      statusNotifier.value = _scanActivityLines[activityIndex];
    });

    try {
      final data = await ApiService.analyzeUrl(url, client: client);
      requestFinished = true;
      _scanProgressTimer?.cancel();
      if (!_isCurrentScan(scanGeneration)) return;

      await _animateScanToComplete(
        scanGeneration,
        progressNotifier,
        statusNotifier,
      );
      if (!_isCurrentScan(scanGeneration)) return;

      _dismissScanDialog();

      _scanClient = null;
      setState(() {
        _lastApiPayload = data;
        _scanResult = ScanResult.fromJson(data);
        _isScanning = false;
        _scanMinimized = false;
      });
      _scrollPageToTop();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_videoReady && mounted) _videoController.play();
      });
    } catch (e) {
      requestFinished = true;
      _scanProgressTimer?.cancel();
      if (!_isCurrentScan(scanGeneration)) return;
      _dismissScanDialog();

      _scanClient = null;
      setState(() {
        _scanError = e.toString();
        _isScanning = false;
        _scanMinimized = false;
      });
      _scrollPageToTop();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_videoReady && mounted) _videoController.play();
      });
    } finally {
      if (identical(_scanClient, client)) _scanClient = null;
      client.close();
      if (identical(_scanProgress, progressNotifier)) {
        _releaseScanNotifiers();
      }
    }
  }

  /// Moves quickly through the early checks, then eases toward 92% so the
  /// bar keeps advancing while the analysis request is still in flight.
  double _creepScanProgress(double seconds) {
    if (seconds <= 0) return 0.04;
    if (seconds < 10) {
      return 0.04 + (seconds / 10) * 0.58;
    }
    final tail = 1 - math.exp(-(seconds - 10) / 16);
    return (0.62 + tail * 0.34).clamp(0.04, 0.96);
  }

  Future<void> _animateScanToComplete(
    int generation,
    ValueNotifier<double> progress,
    ValueNotifier<String> status,
  ) async {
    final start = progress.value;
    const frames = 16;
    for (var i = 1; i <= frames; i++) {
      if (!_isCurrentScan(generation)) return;
      final t = Curves.easeOutCubic.transform(i / frames);
      progress.value = start + (1 - start) * t;
      if (i < frames * 0.5) {
        status.value = 'Scoring platform risk';
      } else if (i < frames) {
        status.value = 'Compiling the assessment';
      } else {
        status.value = 'Scan complete';
      }
      await Future.delayed(const Duration(milliseconds: 70));
    }
    await Future.delayed(const Duration(milliseconds: 220));
  }

  Future<void> _showScanDialog() async {
    if (!mounted || !_isScanning || _scanDialogVisible) return;
    final progress = _scanProgress;
    final status = _scanStatus;
    if (progress == null || status == null) return;

    final ticket = ++_scanDialogTicket;
    _scanDialogVisible = true;
    if (_scanMinimized && mounted) {
      setState(() => _scanMinimized = false);
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ScanningDialog(
        progressNotifier: progress,
        statusNotifier: status,
        onCancel: _cancelScan,
        onMinimize: _minimizeScan,
      ),
    );

    if (ticket == _scanDialogTicket) {
      _scanDialogVisible = false;
      if (mounted && _isScanning) {
        setState(() => _scanMinimized = true);
      }
    }
  }

  void _minimizeScan() {
    if (!_isScanning || !_scanDialogVisible) return;
    setState(() => _scanMinimized = true);
    _dismissScanDialog();
  }

  void _dismissScanDialog() {
    if (!_scanDialogVisible || !mounted) return;
    _scanDialogVisible = false;
    _scanDialogTicket++;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _scrollPageToTop() {
    if (!_pageScrollController.hasClients) return;
    _pageScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _releaseScanNotifiers() {
    _scanProgressTimer?.cancel();
    _scanProgressTimer = null;
    final progress = _scanProgress;
    final status = _scanStatus;
    if (progress == null && status == null) return;
    _scanProgress = null;
    _scanStatus = null;
    Future<void>.delayed(const Duration(milliseconds: 800), () {
      progress?.dispose();
      status?.dispose();
    });
  }

  bool _isCurrentScan(int generation) =>
      mounted && _isScanning && generation == _scanGeneration;

  void _cancelScan() {
    if (!_isScanning) return;

    _scanGeneration++;
    _scanProgressTimer?.cancel();
    _scanClient?.close();
    _scanClient = null;
    _dismissScanDialog();
    setState(() {
      _isScanning = false;
      _scanMinimized = false;
    });
  }

  void _showResultDetails(String title, List<(String, String)> sections) {
    final visibleSections = sections
        .where((section) => section.$2.trim().isNotEmpty)
        .toList();
    if (visibleSections.isEmpty) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0B121A),
        title: Text(title, style: const TextStyle(color: Color(0xFFE6E8F0))),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final section in visibleSections) ...[
                Text(
                  section.$1,
                  style: const TextStyle(
                    color: Color(0xFF4ECDC4),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  section.$2,
                  style: const TextStyle(color: Color(0xFFBFC1CC), height: 1.5),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width >= 862 && size.width < 1024;
    final isMobile = size.width < 862;

    return Scaffold(
      backgroundColor: const Color(0xFF050F0E),
      body: Stack(
        children: [
          MouseRegion(
        onHover: (event) {
          _mousePositionNotifier.value = Offset(
            event.position.dx / size.width,
            event.position.dy / size.height,
          );
        },
        child: SingleChildScrollView(
          controller: _pageScrollController,
          child: Column(
            children: [
              // When no results: original full-screen layout with hero+stats flush
              // When results: flexible layout that grows to fit
              if (_scanResult == null && _scanError == null) ...[
                SizedBox(
                  height: size.height,
                  child: Column(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            _buildBackgroundPlaceholder(size),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.25),
                                    Colors.black.withOpacity(0.60),
                                    const Color(0xFF050F0E),
                                  ],
                                  stops: const [0.0, 0.7, 1.0],
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    Colors.black.withOpacity(0.5),
                                    Colors.transparent,
                                    Colors.transparent,
                                    Colors.black.withOpacity(0.5),
                                  ],
                                  stops: const [0.0, 0.2, 0.8, 1.0],
                                ),
                              ),
                            ),
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(height: 20),
                                  _buildEyeLogo(isMobile),
                                  SizedBox(height: isMobile ? 20 : 28),
                                  _buildSiteName(isMobile, isTablet),
                                  SizedBox(height: isMobile ? 8 : 12),
                                  _buildHeadline(isMobile, isTablet),
                                  SizedBox(height: isMobile ? 10 : 16),
                                  _buildDescription(isMobile, isTablet, size),
                                  SizedBox(height: isMobile ? 24 : 36),
                                  _buildScanInput(isMobile, isTablet, size),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // ── Hero with results ────────────────────
                Stack(
                  children: [
                    Positioned.fill(child: _buildBackgroundPlaceholder(size)),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.25),
                              Colors.black.withOpacity(0.60),
                              const Color(0xFF050F0E),
                            ],
                            stops: const [0.0, 0.7, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.black.withOpacity(0.5),
                              Colors.transparent,
                              Colors.transparent,
                              Colors.black.withOpacity(0.5),
                            ],
                            stops: const [0.0, 0.2, 0.8, 1.0],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 20),
                              _buildEyeLogo(isMobile),
                              SizedBox(height: isMobile ? 20 : 28),
                              _buildSiteName(isMobile, isTablet),
                              SizedBox(height: isMobile ? 8 : 12),
                              _buildHeadline(isMobile, isTablet),
                              SizedBox(height: isMobile ? 10 : 16),
                              _buildDescription(isMobile, isTablet, size),
                              SizedBox(height: isMobile ? 24 : 36),
                              _buildScanInput(isMobile, isTablet, size),
                              if (_scanResult != null) ...[
                                SizedBox(height: isMobile ? 40 : 60),
                                RepaintBoundary(
                                  child: _buildResultsSection(
                                    _scanResult!,
                                    isMobile,
                                    isTablet,
                                    size,
                                  ),
                                ),
                              ],
                              if (_scanError != null) ...[
                                SizedBox(height: isMobile ? 40 : 60),
                                RepaintBoundary(
                                  child: _buildErrorSection(
                                    _scanError!,
                                    isMobile,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // ── Features Section ──────────────────────────────────────
              _buildFeaturesSection(isMobile, isTablet, size),

              // ── Team Section ──────────────────────────────────────────
              _buildTeamSection(isMobile, isTablet, size),

              // ── Footer Section ────────────────────────────────────────
              _buildFooter(isMobile, isTablet),
            ],
          ),
        ),
      ),
          if (_isScanning &&
              _scanMinimized &&
              _scanProgress != null &&
              _scanStatus != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: _ScanMiniBar(
                    progressNotifier: _scanProgress!,
                    statusNotifier: _scanStatus!,
                    onExpand: _showScanDialog,
                    onCancel: _cancelScan,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Error Section ─────────────────────────────────────────────────────────
  Widget _buildErrorSection(String error, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 40 : 60,
        horizontal: isMobile ? 24 : 80,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xFF03070A)],
          stops: [0.0, 0.4],
        ),
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFE07A5F),
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Scan Failed',
              style: TextStyle(
                color: const Color(0xFFE07A5F),
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(
                color: const Color(0xFFBFC1CC).withOpacity(0.5),
                fontSize: isMobile ? 11 : 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ── Results Section ───────────────────────────────────────────────────────
  Widget _buildResultsSection(
    ScanResult result,
    bool isMobile,
    bool isTablet,
    Size size,
  ) {
    // ── CASE 1: Gate rejected — not an AI platform ──────────────────────
    if (!result.isAccepted) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 24 : (isTablet ? 40 : 80),
          vertical: isMobile ? 40 : 60,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xFF03070A)],
            stops: [0.0, 0.25],
          ),
        ),
        child: _buildGateRejectedCard(result, isMobile, isTablet),
      );
    }

    // ── CASE 2: Safe Browsing threat detected ────────────────────────────
    if (result.hasThreats && result.isBlocked) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 24 : (isTablet ? 40 : 80),
          vertical: isMobile ? 40 : 60,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xFF03070A)],
            stops: [0.0, 0.25],
          ),
        ),
        child: _buildSafeBrowsingThreatCard(result, isMobile, isTablet),
      );
    }

    // ── CASE 3: Normal scan results ──────────────────────────────────────
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 24 : (isTablet ? 40 : 80),
        vertical: isMobile ? 40 : 60,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xFF03070A)],
          stops: [0.0, 0.25],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTrustScore(result, isMobile, isTablet),
              SizedBox(height: isMobile ? 40 : 60),
              _buildVerdictCard(result, isMobile, isTablet),
              SizedBox(height: isMobile ? 32 : 48),
              _buildCheckerResults(result, isMobile, isTablet),
            ],
          ),
        ),
      ),
    );
  }

  // ── Gate Rejected Card ───────────────────────────────────────────────────
  Widget _buildGateRejectedCard(
    ScanResult result,
    bool isMobile,
    bool isTablet,
  ) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        padding: EdgeInsets.all(isMobile ? 24 : 40),
        decoration: BoxDecoration(
          color: const Color(0xFF2D1B1B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFE07A5F).withOpacity(0.4),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE07A5F).withOpacity(0.15),
              blurRadius: 40,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(
              Icons.block_rounded,
              color: const Color(0xFFE07A5F),
              size: isMobile ? 48 : 64,
            ),
            const SizedBox(height: 20),
            Text(
              'NOT AN AI PLATFORM',
              style: TextStyle(
                color: const Color(0xFFE07A5F),
                fontSize: isMobile ? 20 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'URLens only scans AI platforms that users interact with directly. '
              'This URL does not appear to be an AI tool.',
              style: TextStyle(
                color: const Color(0xFFBFC1CC).withOpacity(0.8),
                fontSize: isMobile ? 13 : 15,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            if (result.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF03070A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE07A5F).withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reason:',
                      style: TextStyle(
                        color: const Color(0xFFE07A5F).withOpacity(0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.rejectionReason,
                      style: const TextStyle(
                        color: Color(0xFFBFC1CC),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Try scanning an AI platform like:',
              style: TextStyle(
                color: const Color(0xFFBFC1CC).withOpacity(0.5),
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children:
                  [
                    'claude.ai',
                    'chatgpt.com',
                    'gemini.google.com',
                    'perplexity.ai',
                  ].map((url) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4ECDC4).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF4ECDC4).withOpacity(0.25),
                        ),
                      ),
                      child: Text(
                        url,
                        style: TextStyle(
                          color: const Color(0xFF4ECDC4).withOpacity(0.8),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Safe Browsing Threat Card ───────────────────────────────────────────
  Widget _buildSafeBrowsingThreatCard(
    ScanResult result,
    bool isMobile,
    bool isTablet,
  ) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 800),
        padding: EdgeInsets.all(isMobile ? 24 : 40),
        decoration: BoxDecoration(
          color: const Color(0xFF2D0F0F),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFD62828).withOpacity(0.6),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD62828).withOpacity(0.3),
              blurRadius: 60,
              spreadRadius: 10,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(
              Icons.dangerous_rounded,
              color: const Color(0xFFD62828),
              size: isMobile ? 56 : 72,
            ),
            const SizedBox(height: 20),
            Text(
              'MALICIOUS SITE DETECTED',
              style: TextStyle(
                color: const Color(0xFFD62828),
                fontSize: isMobile ? 20 : 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Google Safe Browsing has flagged this site for known threats. '
              'Do not visit this site.',
              style: TextStyle(
                color: const Color(0xFFBFC1CC).withOpacity(0.9),
                fontSize: isMobile ? 13 : 15,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ...result.threats.map((threat) {
              final type = threat is Map
                  ? (threat['type'] ?? 'Unknown')
                  : threat.toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD62828).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFD62828).withOpacity(0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_rounded,
                      color: Color(0xFFD62828),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      type.toString(),
                      style: const TextStyle(
                        color: Color(0xFFFF6B6B),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (result.safeBrowsingCons != null &&
                result.safeBrowsingCons!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF03070A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFD62828).withOpacity(0.2),
                  ),
                ),
                child: Text(
                  result.safeBrowsingCons!,
                  style: TextStyle(
                    color: const Color(0xFFBFC1CC).withOpacity(0.8),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Verdict Card ─────────────────────────────────────────────────────────
  Widget _buildVerdictCard(ScanResult result, bool isMobile, bool isTablet) {
    final concerns = result.keyConcerns;
    final positives = result.positiveSignals;
    final hasAiError =
        result.verdictType == 'INCONCLUSIVE' &&
        result.verdictSummary.toLowerCase().contains('ai error');

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 1000),
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: const Color(0xFF0B121A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: result.verdictColor.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: result.verdictColor.withOpacity(0.1),
            blurRadius: 30,
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: result.verdictColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: result.verdictColor.withOpacity(0.4),
                  ),
                ),
                child: Text(
                  result.verdictEmoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI-GENERATED VERDICT',
                      style: TextStyle(
                        color: const Color(0xFFBFC1CC).withOpacity(0.5),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.verdictDisplayText,
                      style: TextStyle(
                        color: result.verdictColor,
                        fontSize: isMobile ? 15 : 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Summary
          if (result.verdictSummary.isNotEmpty && !hasAiError) ...[
            Text(
              result.verdictSummary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: const Color(0xFFBFC1CC).withOpacity(0.85),
                fontSize: isMobile ? 13 : 14,
                height: 1.6,
              ),
            ),
            if (result.verdictSummary.length > 200)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _showResultDetails('Verdict summary', [
                    ('Summary', result.verdictSummary),
                  ]),
                  child: const Text('Read full summary'),
                ),
              ),
            const SizedBox(height: 20),
          ],

          if (hasAiError) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFDADC7D).withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFDADC7D).withOpacity(0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFDADC7D),
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'The AI verdict could not be generated (backend API key '
                      'issue). All other checks — SSL, headers, domain, badges — '
                      'still ran and are shown below.',
                      style: TextStyle(
                        color: const Color(0xFFDADC7D).withOpacity(0.9),
                        fontSize: isMobile ? 11.5 : 12.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          _buildVerdictSignalSection(
            title: 'KEY CONCERNS',
            signals: concerns,
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFE07A5F),
            isMobile: isMobile,
          ),
          _buildVerdictSignalSection(
            title: 'POSITIVE SIGNALS',
            signals: positives,
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF4ECDC4),
            isMobile: isMobile,
          ),

          // Final recommendation
          if (result.finalRecommendation.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: result.verdictColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: result.verdictColor.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Color(0xFFDADC7D),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.finalRecommendation,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFFDADC7D).withOpacity(0.9),
                            fontSize: isMobile ? 12.5 : 13.5,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (result.finalRecommendation.length > 180)
                          TextButton(
                            onPressed: () => _showResultDetails(
                              'Recommendation',
                              [('Recommendation', result.finalRecommendation)],
                            ),
                            child: const Text('Read recommendation'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVerdictSignalSection({
    required String title,
    required List<dynamic> signals,
    required IconData icon,
    required Color color,
    required bool isMobile,
  }) {
    if (signals.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color.withOpacity(0.9),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          ...signals
              .take(2)
              .map(
                (signal) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => _showResultDetails(title, [
                      ('Details', signal.toString()),
                    ]),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: color, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            signal.toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color.withOpacity(0.9),
                              fontSize: isMobile ? 12 : 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          if (signals.length > 2)
            TextButton(
              onPressed: () => _showResultDetails(
                title,
                List.generate(
                  signals.length,
                  (index) => ('Signal ${index + 1}', signals[index].toString()),
                ),
              ),
              child: Text('View all ${signals.length}'),
            ),
        ],
      ),
    );
  }

  // ── Safe Browsing Clean Indicator ──────────────────────────────────────
  Widget _buildSafeBrowsingCleanCard(ScanResult result, bool isMobile) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF4ECDC4).withOpacity(0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF4ECDC4).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_rounded,
            color: Color(0xFF4ECDC4),
            size: 18,
          ),
          const SizedBox(width: 10),
          Text(
            'Safe Browsing: Clean',
            style: TextStyle(
              color: const Color(0xFF4ECDC4).withOpacity(0.9),
              fontSize: isMobile ? 11 : 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ── Trust Score ───────────────────────────────────────────────────────────
  Widget _buildTrustScore(ScanResult result, bool isMobile, bool isTablet) {
    return Center(
      child: Column(
        children: [
          // score circle
          Container(
            width: isMobile ? 160 : 200,
            height: isMobile ? 160 : 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: result.scoreColor.withOpacity(0.4),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: result.scoreColor.withOpacity(0.2),
                  blurRadius: 40,
                  spreadRadius: 5,
                ),
              ],
              gradient: RadialGradient(
                colors: [
                  result.scoreColor.withOpacity(0.15),
                  const Color(0xFF03070A),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${result.trustScore}',
                  style: TextStyle(
                    color: result.scoreColor,
                    fontSize: isMobile ? 52 : 68,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
                Text(
                  'TRUST SCORE',
                  style: TextStyle(
                    color: const Color(0xFFBFC1CC).withOpacity(0.6),
                    fontSize: isMobile ? 9 : 11,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // risk badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: result.scoreColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: result.scoreColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Text(
              result.riskLevel.toUpperCase(),
              style: TextStyle(
                color: result.scoreColor,
                fontSize: isMobile ? 12 : 14,
                fontWeight: FontWeight.w700,
                letterSpacing: 2,
              ),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            result.recommendation,
            style: TextStyle(
              color: const Color(0xFFBFC1CC).withOpacity(0.7),
              fontSize: isMobile ? 13 : 15,
              letterSpacing: 0.5,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            result.url,
            style: TextStyle(
              color: const Color(0xFFBFC1CC).withOpacity(0.35),
              fontSize: isMobile ? 10 : 12,
              letterSpacing: 0.3,
            ),
          ),

          // ── Safe Browsing clean indicator ─────────────────────────────
          if (!result.hasThreats) ...[
            const SizedBox(height: 12),
            _buildSafeBrowsingCleanCard(result, isMobile),
          ],

          if (_lastApiPayload != null) ...[
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: () => _showProcessLogPreview(result),
              icon: const Icon(
                Icons.description_outlined,
                size: 18,
                color: Color(0xFF4ECDC4),
              ),
              label: Text(
                isMobile
                    ? 'How We Scanned This Site'
                    : 'See How We Scanned This Site',
                style: TextStyle(
                  color: const Color(0xFF4ECDC4).withOpacity(0.9),
                  fontSize: isMobile ? 12 : 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                backgroundColor: const Color(0xFF4ECDC4).withOpacity(0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: const Color(0xFF4ECDC4).withOpacity(0.25),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showProcessLogPreview(ScanResult result) {
    if (_lastApiPayload == null) return;

    final logText = result.generateProcessLog();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final dialogWidth = MediaQuery.of(dialogContext).size.width;
        final isNarrow = dialogWidth < 600;

        return Dialog(
          backgroundColor: const Color(0xFF0B121A),
          insetPadding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 16 : 48,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: const Color(0xFF4ECDC4).withOpacity(0.2)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 760,
              maxHeight: MediaQuery.of(dialogContext).size.height * 0.82,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.article_outlined,
                        color: Color(0xFF4ECDC4),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'How We Scanned This Site',
                          style: TextStyle(
                            color: Color(0xFFE6E8F0),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFFBFC1CC),
                        ),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Plain-language summary for your presentation',
                    style: TextStyle(
                      color: const Color(0xFFBFC1CC).withOpacity(0.55),
                      fontSize: 11,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF03070A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF4ECDC4).withOpacity(0.12),
                      ),
                    ),
                    child: Scrollbar(
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        child: SelectableText(
                          logText,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.55,
                            color: Color(0xFFBFC1CC),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4ECDC4),
                        foregroundColor: const Color(0xFF03070A),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Checker Results Grid ──────────────────────────────────────────────────
  Widget _buildCheckerResults(ScanResult result, bool isMobile, bool isTablet) {
    final checkers = [
      _CheckerCard(
        title: 'SSL / TLS Certificate',
        icon: Icons.lock_rounded,
        data: result.ssl,
        accentColor: const Color(0xFFDADC7D),
      ),
      _CheckerCard(
        title: 'Security Headers',
        icon: Icons.security_rounded,
        data: result.securityHeaders,
        accentColor: const Color(0xFF7B8CDE),
      ),
      _CheckerCard(
        title: 'Domain Age',
        icon: Icons.public_rounded,
        data: result.domain,
        accentColor: const Color(0xFF95D5B2),
      ),
      _CheckerCard(
        title: 'Badge Verification',
        icon: Icons.verified_rounded,
        data: result.badges,
        accentColor: const Color(0xFFE07A5F),
      ),
      _CheckerCard(
        title: 'Privacy Policy',
        icon: Icons.policy_rounded,
        data: result.privacyPolicy,
        accentColor: const Color(0xFF4ECDC4),
      ),
      _CheckerCard(
        title: 'Community Reports',
        icon: Icons.forum_rounded,
        data: result.reddit,
        accentColor: const Color(0xFFBFC1CC),
      ),
    ];

    if (isMobile) {
      return Column(
        children: checkers.map((c) => _buildCheckerCard(c, isMobile)).toList(),
      );
    }

    return GridView.count(
      crossAxisCount: isTablet ? 2 : 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: isTablet ? 1.4 : 1.3,
      children: checkers.map((c) => _buildCheckerCard(c, isMobile)).toList(),
    );
  }

  // ── Single Checker Card ───────────────────────────────────────────────────
  Widget _buildCheckerCard(_CheckerCard checker, bool isMobile) {
    final deduction = checker.data['deduction'] ?? 0;
    final risk = checker.data['risk'] ?? 'Low Risk';
    final pros = checker.data['pros'];
    final cons = checker.data['cons'];
    final status = checker.data.isEmpty
        ? 'Check unavailable'
        : checker.data['status'] ?? 'Checked';
    final summary = cons?.toString().trim().isNotEmpty == true
        ? cons.toString()
        : pros?.toString();

    Color riskColor;
    if (risk == 'High Risk') {
      riskColor = const Color(0xFFE07A5F);
    } else if (risk == 'Medium Risk') {
      riskColor = const Color(0xFFDADC7D);
    } else {
      riskColor = const Color(0xFF4ECDC4);
    }

    return Container(
      margin: EdgeInsets.only(bottom: isMobile ? 12 : 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0B121A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: checker.accentColor.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: checker.accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(checker.icon, color: checker.accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  checker.title,
                  style: const TextStyle(
                    color: Color(0xFFE6E8F0),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: riskColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: riskColor.withOpacity(0.3)),
                ),
                child: Text(
                  deduction == 0 ? '0 pts' : '$deduction pts',
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            status,
            style: TextStyle(
              color: const Color(0xFFBFC1CC).withOpacity(0.5),
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),

          const SizedBox(height: 8),

          if (summary != null && summary.trim().isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  cons?.toString().trim().isNotEmpty == true
                      ? Icons.info_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: cons?.toString().trim().isNotEmpty == true
                      ? const Color(0xFFDADC7D)
                      : const Color(0xFF4ECDC4),
                  size: 14,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xFFBFC1CC).withOpacity(0.8),
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),

          if ((pros != null && pros.toString().trim().isNotEmpty) ||
              (cons != null && cons.toString().trim().isNotEmpty))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _showResultDetails(checker.title, [
                  ('Result', status.toString()),
                  ('Positive signal', pros?.toString() ?? ''),
                  ('Needs attention', cons?.toString() ?? ''),
                ]),
                child: const Text('View details'),
              ),
            ),
        ],
      ),
    );
  }

  // ── Background ────────────────────────────────────────────────────────────
  Widget _buildBackgroundPlaceholder(Size size) {
    return Stack(
      key: _backgroundKey,
      fit: StackFit.expand,
      children: [
        if (_videoReady)
          RepaintBoundary(
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController.value.size.width,
                  height: _videoController.value.size.height,
                  child: VideoPlayer(_videoController),
                ),
              ),
            ),
          )
        else
          Container(color: const Color(0xFF0C0C1A)),
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.2,
              colors: [
                const Color(0xFFE0F7F5).withOpacity(0.04),
                const Color(0xFFBFC1CC).withOpacity(0.18),
                const Color(0xFF050F0E).withOpacity(0.50),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0D3330).withOpacity(0.12),
                Colors.transparent,
                const Color(0xFF050F0E).withOpacity(0.55),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
        ),
      ],
    );
  }

  // ── Eye Logo ──────────────────────────────────────────────────────────────
  Widget _buildEyeLogo(bool isMobile) {
    final eyeSize = isMobile ? 70.0 : 100.0;
    return AnimatedBuilder(
      animation: Listenable.merge([
        _glowController,
        _blinkController,
        _mousePositionNotifier,
      ]),
      builder: (context, child) {
        final glow = 0.5 + _glowController.value * 0.5;
        // Use a curved blink value so the close is slightly faster than open
        final blinkRaw = _blinkController.value;
        final blinkAmount = Curves.easeInOut.transform(blinkRaw);
        return Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFBFC1CC).withOpacity(0.35 * glow),
                blurRadius: 30 * glow,
                spreadRadius: 4 * glow,
              ),
              BoxShadow(
                color: const Color(0xFFBFC1CC).withOpacity(0.12 * glow),
                blurRadius: 60 * glow,
                spreadRadius: 8 * glow,
              ),
            ],
          ),
          child: SizedBox(
            width: eyeSize,
            height: eyeSize,
            child: CustomPaint(
              painter: EyePainter(
                mouseOffset: _mousePositionNotifier.value,
                blinkAmount: blinkAmount,
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Site Name ─────────────────────────────────────────────────────────────
  Widget _buildSiteName(bool isMobile, bool isTablet) {
    final fontSize = isMobile
        ? 42.0
        : isTablet
        ? 64.0
        : 80.0;
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFFE6E8F0), Color(0xFFBFC1CC), Color(0xFFF4F5F9)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(bounds),
      child: Text(
        'URLens',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: isMobile ? 4 : 8,
          height: 1.0,
        ),
      ),
    );
  }

  // ── Headline ──────────────────────────────────────────────────────────────
  Widget _buildHeadline(bool isMobile, bool isTablet) {
    final fontSize = isMobile
        ? 14.0
        : isTablet
        ? 18.0
        : 22.0;
    return Text(
      'YOUR LENS INTO AI SAFETY',
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w300,
        color: const Color(0xFFE0F7F5).withOpacity(0.80),
        letterSpacing: isMobile ? 2 : 4,
      ),
      textAlign: TextAlign.center,
    );
  }

  // ── Description ───────────────────────────────────────────────────────────
  Widget _buildDescription(bool isMobile, bool isTablet, Size size) {
    final fontSize = isMobile
        ? 11.0
        : isTablet
        ? 12.5
        : 13.5;
    final maxWidth = isMobile
        ? size.width * 0.8
        : isTablet
        ? 480.0
        : 560.0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Text(
        'Analyze AI service URLs instantly to ensure they are safe, secure, and\nfree from malicious or deceptive content. Safeguard your digital presence.',
        style: TextStyle(
          fontSize: fontSize,
          color: const Color(0xFFBFC1CC).withOpacity(0.55),
          height: 1.65,
          letterSpacing: 0.3,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ── Scan Input ────────────────────────────────────────────────────────────
  Widget _buildScanInput(bool isMobile, bool isTablet, Size size) {
    final inputWidth = isMobile
        ? size.width * 0.88
        : isTablet
        ? size.width * 0.7
        : 620.0;

    return SizedBox(
      width: inputWidth,
      height: isMobile ? 50 : 58,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D3330).withOpacity(0.55),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(6),
                ),
                border: Border.all(
                  color: const Color(0xFFBFC1CC).withOpacity(0.30),
                  width: 1,
                ),
              ),
              child: TextField(
                controller: _urlController,
                cursorColor: const Color(0xFFBFC1CC),
                onSubmitted: (_) => _isScanning ? null : _startScan(),
                style: TextStyle(
                  color: const Color(0xFFE0F7F5).withOpacity(0.90),
                  fontSize: isMobile ? 12 : 13.5,
                  letterSpacing: 0.3,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter AI Link (e.g., https://...) for scan...',
                  hintStyle: TextStyle(
                    color: const Color(0xFFBFC1CC).withOpacity(0.35),
                    fontSize: isMobile ? 11.5 : 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 14 : 20,
                    vertical: isMobile ? 14 : 18,
                  ),
                ),
              ),
            ),
          ),
          MouseRegion(
            onEnter: (_) => setState(() => _isHoveringButton = true),
            onExit: (_) => setState(() => _isHoveringButton = false),
            child: GestureDetector(
              onTap: _isScanning ? _cancelScan : _startScan,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isMobile ? 52 : 62,
                height: isMobile ? 50 : 58,
                decoration: BoxDecoration(
                  color: _isHoveringButton
                      ? const Color(0xFFE0F7F5)
                      : const Color(0xFFBFC1CC),
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(6),
                  ),
                  boxShadow: _isHoveringButton
                      ? [
                          BoxShadow(
                            color: const Color(0xFFBFC1CC).withOpacity(0.45),
                            blurRadius: 18,
                            spreadRadius: 1,
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: _isScanning
                      ? Icon(
                          Icons.close_rounded,
                          color: const Color(0xFF050F0E),
                          size: isMobile ? 20 : 24,
                        )
                      : Icon(
                          Icons.radar_rounded,
                          color: const Color(0xFF050F0E),
                          size: isMobile ? 20 : 24,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  // === END OF PART 2 ===// === START OF PART 3 ===

  // ── Features Section ──────────────────────────────────────────────────────
  List<_FeatureData> get _features => [
    _FeatureData(
      icon: Icons.lock_rounded,
      title: 'SSL / TLS Validation',
      subtitle: 'Encrypted Connection Check',
      description:
          'We perform deep SSL/TLS certificate validation to ensure the AI platform '
          'uses properly encrypted connections. This includes checking certificate '
          'authority chains, expiration dates, cipher strength, and verifying the '
          'domain matches the certificate. Weak or expired certificates are '
          'immediately flagged as high-risk indicators.',
      gradient: const [Color(0xFF0D3330), Color(0xFF144D48)],
      accentColor: const Color(0xFFDADC7D),
      detailItems: [
        'Certificate chain verification',
        'Cipher suite strength analysis',
        'HSTS & security header checks',
        'Domain-certificate match validation',
      ],
    ),
    _FeatureData(
      icon: Icons.policy_rounded,
      title: 'Privacy Policy Analysis',
      subtitle: 'NLP-Powered Assessment',
      description:
          'Our NLP engine scans privacy policies for deceptive data practices, '
          'hidden data-sharing clauses, and vague consent language. We analyze '
          'readability scores and compare against GDPR/CCPA standards to ensure '
          'the AI service is transparent about how your personal information '
          'is collected, stored, and used.',
      gradient: const [Color(0xFF1A1A3E), Color(0xFF2A2A5E)],
      accentColor: const Color(0xFF7B8CDE),
      detailItems: [
        'Deceptive clause detection',
        'GDPR / CCPA compliance check',
        'Data-sharing transparency score',
        'Readability & consent analysis',
      ],
    ),
    _FeatureData(
      icon: Icons.shield_rounded,
      title: 'Threat Intelligence',
      subtitle: 'Real-Time Cross-Referencing',
      description:
          'We cross-reference every URL against global threat intelligence feeds, '
          'malware blacklists, and phishing databases in real time. Domain '
          'registration history is analyzed to identify suspicious newly-created '
          'domains — a common tactic used by malicious actors to impersonate '
          'legitimate AI services.',
      gradient: const [Color(0xFF2D1B1B), Color(0xFF3D2828)],
      accentColor: const Color(0xFFE07A5F),
      detailItems: [
        'Global threat feed cross-referencing',
        'Domain age & registration analysis',
        'Phishing & malware blacklist check',
        'User review & incident history scan',
      ],
    ),
    _FeatureData(
      icon: Icons.dashboard_rounded,
      title: 'Trust Score Dashboard',
      subtitle: 'Intuitive Risk Visualization',
      description:
          'All findings are compiled into an intuitive Trust Score Dashboard. '
          'Each scanned URL receives a clear risk assessment: High Risk, '
          'Medium Risk, or Low Risk — along with actionable recommendations '
          '(Avoid / Proceed with Caution / Generally Safe). No cybersecurity '
          'expertise required — results are delivered within minutes.',
      gradient: const [Color(0xFF1B2D1B), Color(0xFF283D28)],
      accentColor: const Color(0xFF95D5B2),
      detailItems: [
        'High / Medium / Low risk rating',
        'Actionable safety recommendations',
        'Visual breakdown of all scan layers',
        'Instant results — no expertise needed',
      ],
    ),
  ];

  Widget _buildFeaturesSection(bool isMobile, bool isTablet, Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : (isTablet ? 36 : 80),
        vertical: isMobile ? 60 : (isTablet ? 72 : 100),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF03070A),
        border: Border(
          top: BorderSide(
            color: const Color(0xFFBFC1CC).withOpacity(0.05),
            width: 1,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: (isMobile || isTablet)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildSectionHeader(isMobile, isTablet),
                    SizedBox(height: isMobile ? 14 : 20),
                    _buildSectionSubtitle(isMobile, isTablet, size),
                    SizedBox(height: isMobile ? 36 : 48),
                    _buildResponsiveFeatureCards(isMobile, isTablet),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 5, child: _buildFeatureGrid(isMobile)),
                    const SizedBox(width: 80),
                    Expanded(
                      flex: 6,
                      child: _buildFeatureDetails(isMobile, isTablet),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFeatureGrid(bool isMobile) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: isMobile ? 12 : 24,
      crossAxisSpacing: isMobile ? 12 : 24,
      childAspectRatio: 1.0,
      children: List.generate(_features.length, (index) {
        return _buildHoverCard(index, isMobile);
      }),
    );
  }

  Widget _buildHoverCard(int index, bool isMobile) {
    final feature = _features[index];
    final isHovered = _hoveredFeatureIndex == index;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredFeatureIndex = index),
      child: GestureDetector(
        onTap: () => setState(() => _hoveredFeatureIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isHovered
                ? feature.gradient[0].withOpacity(0.3)
                : const Color(0xFF0B121A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isHovered
                  ? feature.accentColor.withOpacity(0.4)
                  : const Color(0xFFBFC1CC).withOpacity(0.03),
              width: 1.5,
            ),
            boxShadow: isHovered
                ? [
                    BoxShadow(
                      color: feature.accentColor.withOpacity(0.15),
                      blurRadius: 30,
                      spreadRadius: -2,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isHovered
                      ? feature.accentColor.withOpacity(0.2)
                      : const Color(0xFFBFC1CC).withOpacity(0.05),
                  border: Border.all(
                    color: isHovered
                        ? feature.accentColor.withOpacity(0.5)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Icon(
                  feature.icon,
                  color: isHovered
                      ? feature.accentColor
                      : const Color(0xFFBFC1CC).withOpacity(0.7),
                  size: isMobile ? 28 : 36,
                ),
              ),
              SizedBox(height: isMobile ? 16 : 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  feature.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFFE6E8F0),
                    fontSize: isMobile ? 13 : 16,
                    fontWeight: isHovered ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureDetails(bool isMobile, bool isTablet) {
    final safeIndex = _hoveredFeatureIndex < 0 ? 0 : _hoveredFeatureIndex;
    final feature = _features[safeIndex];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return Stack(
          alignment: Alignment.topLeft,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey<int>(safeIndex),
        constraints: BoxConstraints(
          minHeight: isMobile ? 450 : (isTablet ? 480 : 560),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFBFC1CC).withOpacity(0.2),
                ),
                color: Colors.transparent,
              ),
              child: const Text(
                'OUR SERVICES',
                style: TextStyle(
                  color: Color(0xFF4ECDC4),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 24 : 32),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: isMobile ? 40 : (isTablet ? 42 : 54),
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                  letterSpacing: -1,
                ),
                children: const [
                  TextSpan(text: 'Cybersecurity\n'),
                  TextSpan(
                    text: 'Solutions',
                    style: TextStyle(color: Color(0xFF4ECDC4)),
                  ),
                ],
              ),
            ),
            SizedBox(height: isMobile ? 20 : 30),
            Text(
              feature.title,
              style: TextStyle(
                fontSize: isMobile ? 18 : 22,
                fontWeight: FontWeight.w600,
                color: feature.accentColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              feature.description,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: isMobile ? 14 : 15,
                color: const Color(0xFFBFC1CC).withOpacity(0.8),
                height: 1.7,
              ),
            ),
            SizedBox(height: isMobile ? 24 : 32),
            ...feature.detailItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: feature.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: const Color(0xFFE6E8F0).withOpacity(0.9),
                          fontSize: isMobile ? 13 : 14,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(bool isMobile, bool isTablet) {
    return Column(
      children: [
        Container(
          width: isMobile ? 40 : 56,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [Color(0xFF4ECDC4), Color(0xFFBFC1CC)],
            ),
          ),
        ),
        SizedBox(height: isMobile ? 16 : 24),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFE6E8F0), Color(0xFFBFC1CC), Color(0xFFF4F5F9)],
            stops: [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: Text(
            'How We Protect You',
            style: TextStyle(
              fontSize: isMobile
                  ? 24
                  : isTablet
                  ? 32
                  : 40,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: isMobile ? 1 : 2,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionSubtitle(bool isMobile, bool isTablet, Size size) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isMobile
            ? size.width * 0.85
            : isTablet
            ? 500
            : 620,
      ),
      child: Text(
        'URLens runs a comprehensive multi-layer security analysis on every AI platform URL. '
        'Tap each capability below to learn exactly what we check.',
        style: TextStyle(
          fontSize: isMobile
              ? 11.5
              : isTablet
              ? 13
              : 14,
          color: const Color(0xFFBFC1CC).withOpacity(0.50),
          height: 1.7,
          letterSpacing: 0.3,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  // ── Premium responsive feature cards (mobile + tablet) ────────────────────
  Widget _buildResponsiveFeatureCards(bool isMobile, bool isTablet) {
    final features = _features;
    if (isTablet) {
      // Tablet: 2-column grid of premium cards
      return Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildPremiumFeatureCard(features[0], 0, false, true),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPremiumFeatureCard(features[1], 1, false, true),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildPremiumFeatureCard(features[2], 2, false, true),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildPremiumFeatureCard(features[3], 3, false, true),
              ),
            ],
          ),
        ],
      );
    }
    // Mobile: full-width premium accordion
    return Column(
      children: List.generate(
        features.length,
        (index) =>
            _buildPremiumFeatureCard(features[index], index, true, false),
      ),
    );
  }

  Widget _buildPremiumFeatureCard(
    _FeatureData feature,
    int index,
    bool isMobile,
    bool isTablet,
  ) {
    final isExpanded = _hoveredFeatureIndex == index;
    final numberLabel = '0${index + 1}';

    return GestureDetector(
      onTap: () {
        setState(() {
          _hoveredFeatureIndex = isExpanded ? -1 : index;
        });
      },
      child: Container(
        margin: EdgeInsets.only(bottom: isMobile ? 14 : 0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOutCubic,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isExpanded
                  ? [
                      feature.gradient[0].withOpacity(0.95),
                      feature.gradient[1].withOpacity(0.85),
                    ]
                  : [
                      const Color(0xFF0B1318).withOpacity(0.95),
                      const Color(0xFF0E1820).withOpacity(0.90),
                    ],
            ),
            border: Border.all(
              color: isExpanded
                  ? feature.accentColor.withOpacity(0.45)
                  : const Color(0xFFBFC1CC).withOpacity(0.10),
              width: isExpanded ? 1.5 : 1,
            ),
            boxShadow: [
              if (isExpanded)
                BoxShadow(
                  color: feature.accentColor.withOpacity(0.12),
                  blurRadius: 40,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top gradient accent line ──────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isExpanded
                        ? [
                            feature.accentColor,
                            feature.accentColor.withOpacity(0.3),
                          ]
                        : [
                            feature.accentColor.withOpacity(0.25),
                            Colors.transparent,
                          ],
                  ),
                ),
              ),
              // ── Card header ──────────────────────────────────────
              Padding(
                padding: EdgeInsets.all(isMobile ? 20 : 22),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Number badge
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      width: isMobile ? 40 : 44,
                      height: isMobile ? 40 : 44,
                      decoration: BoxDecoration(
                        color: isExpanded
                            ? feature.accentColor.withOpacity(0.18)
                            : feature.accentColor.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: feature.accentColor.withOpacity(
                            isExpanded ? 0.50 : 0.20,
                          ),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          numberLabel,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            color: feature.accentColor,
                            fontSize: isMobile ? 13 : 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isMobile ? 14 : 16),
                    // Icon badge
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      padding: EdgeInsets.all(isMobile ? 10 : 11),
                      decoration: BoxDecoration(
                        color: isExpanded
                            ? feature.accentColor.withOpacity(0.22)
                            : feature.accentColor.withOpacity(0.09),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: feature.accentColor.withOpacity(
                            isExpanded ? 0.45 : 0.15,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        feature.icon,
                        color: feature.accentColor,
                        size: isMobile ? 20 : 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Title + subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature.title,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              color: const Color(0xFFF0F2FA),
                              fontSize: isMobile ? 15.5 : 16.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            feature.subtitle,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              color: feature.accentColor.withOpacity(0.75),
                              fontSize: isMobile ? 11 : 11.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Chevron
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 350),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: feature.accentColor.withOpacity(
                            isExpanded ? 0.18 : 0.07,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: feature.accentColor.withOpacity(
                              isExpanded ? 0.40 : 0.15,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: feature.accentColor,
                          size: isMobile ? 18 : 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Expanded content ─────────────────────────────────
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: _buildPremiumExpandedContent(
                  feature,
                  isMobile,
                  isTablet,
                ),
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 380),
                sizeCurve: Curves.easeInOutCubic,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumExpandedContent(
    _FeatureData feature,
    bool isMobile,
    bool isTablet,
  ) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 20 : 22,
        0,
        isMobile ? 20 : 22,
        isMobile ? 22 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Separator with gradient
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  feature.accentColor.withOpacity(0.35),
                  const Color(0xFFBFC1CC).withOpacity(0.08),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          SizedBox(height: isMobile ? 18 : 20),
          // Description
          Text(
            feature.description,
            style: TextStyle(
              fontFamily: 'Inter',
              color: const Color(0xFFBFC1CC).withOpacity(0.78),
              fontSize: isMobile ? 13 : 13.5,
              height: 1.75,
              letterSpacing: 0.15,
            ),
          ),
          SizedBox(height: isMobile ? 20 : 22),
          // Detail items with premium style
          ...List.generate(feature.detailItems.length, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: feature.accentColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: feature.accentColor,
                      size: 10,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      feature.detailItems[i],
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: const Color(0xFFE0E4F0).withOpacity(0.80),
                        fontSize: isMobile ? 12.5 : 13,
                        height: 1.5,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          // Active badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: feature.accentColor.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: feature.accentColor.withOpacity(0.30),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: feature.accentColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: feature.accentColor.withOpacity(0.6),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Active in every scan',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: feature.accentColor.withOpacity(0.90),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Team Section ──────────────────────────────────────────────────────────
  List<_TeamMemberData> get _teamMembers => [
    const _TeamMemberData(
      name: 'Tristan Aaron Catapang',
      role: 'Lead Security Engineer',
      birthday: 'August 12',
      contact: '+1 (555) 019-8234',
      email: 'jane@urlens.com',
      imagePath: 'assets/tepu.jpg',
      color: Color(0xFFDADC7D),
    ),
    const _TeamMemberData(
      name: 'Mark Lexter Despojado',
      role: 'Full Stack Developer',
      birthday: 'June 28',
      contact: '+63 9273366483',
      email: 'mark100110111@gmail.com',
      imagePath: 'assets/markigop.jpg',
      color: Color(0xFF4ECDC4),
    ),
    const _TeamMemberData(
      name: 'Adrian Mendoza',
      role: 'Vulnerability Analyst',
      birthday: 'January 25',
      contact: '+1 (555) 017-9102',
      email: 'john@urlens.com',
      imagePath: 'assets/adrianbabadingbading.jpg',
      color: Color(0xFFE07A5F),
    ),
  ];

  Widget _buildTeamSection(bool isMobile, bool isTablet, Size size) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : (isTablet ? 36 : 80),
        vertical: isMobile ? 60 : (isTablet ? 72 : 100),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF03070A),
        border: Border(
          top: BorderSide(
            color: const Color(0xFFBFC1CC).withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildTeamHeader(isMobile, isTablet),
              SizedBox(height: isMobile ? 14 : 20),
              _buildTeamSubtitle(isMobile, isTablet, size),
              SizedBox(height: isMobile ? 36 : 48),
              if (isMobile)
                Column(
                  children: List.generate(
                    _teamMembers.length,
                    (i) => _buildTeamCard(i, isMobile, isTablet),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_teamMembers.length, (i) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isTablet ? 8 : 16,
                        ),
                        child: _buildTeamCard(i, isMobile, isTablet),
                      ),
                    );
                  }),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeamHeader(bool isMobile, bool isTablet) {
    return Column(
      children: [
        Container(
          width: isMobile ? 40 : 56,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
              colors: [Color(0xFF4ECDC4), Color(0xFFBFC1CC)],
            ),
          ),
        ),
        SizedBox(height: isMobile ? 16 : 24),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFE6E8F0), Color(0xFFBFC1CC), Color(0xFFF4F5F9)],
            stops: [0.0, 0.5, 1.0],
          ).createShader(bounds),
          child: Text(
            'Meet The Team',
            style: TextStyle(
              fontSize: isMobile
                  ? 24
                  : isTablet
                  ? 32
                  : 40,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: isMobile ? 1 : 2,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamSubtitle(bool isMobile, bool isTablet, Size size) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isMobile
            ? size.width * 0.85
            : isTablet
            ? 500
            : 620,
      ),
      child: Text(
        'We are the dedicated group of researchers and engineers working behind URLens to ensure '
        'AI platform safety and security globally.',
        style: TextStyle(
          fontSize: isMobile
              ? 11.5
              : isTablet
              ? 13
              : 14,
          color: const Color(0xFFBFC1CC).withOpacity(0.50),
          height: 1.7,
          letterSpacing: 0.3,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildTeamCard(int index, bool isMobile, bool isTablet) {
    return _PokemonTeamCard(
      member: _teamMembers[index],
      isMobile: isMobile,
      isTablet: isTablet,
    );
  }

  // ── Footer Section ────────────────────────────────────────────────────────
  Widget _buildFooter(bool isMobile, bool isTablet) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 24 : (isTablet ? 40 : 80),
        vertical: isMobile ? 40 : 60,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF020505),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF4ECDC4).withOpacity(0.15),
            width: 1,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              if (isMobile) ...[
                _buildFooterBrandContent(isMobile),
                const SizedBox(height: 40),
                _buildFooterLinks(isMobile),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildFooterBrandContent(isMobile),
                    ),
                    Expanded(flex: 3, child: _buildFooterLinks(isMobile)),
                  ],
                ),
              SizedBox(height: isMobile ? 40 : 60),
              Container(
                width: double.infinity,
                height: 1,
                color: const Color(0xFFBFC1CC).withOpacity(0.1),
              ),
              SizedBox(height: isMobile ? 20 : 30),
              isMobile
                  ? Column(
                      children: [
                        Text(
                          '© ${DateTime.now().year} URLens. All rights reserved.',
                          style: TextStyle(
                            color: const Color(0xFFBFC1CC).withOpacity(0.5),
                            fontSize: 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            _HoverIcon(icon: Icons.facebook_rounded),
                            SizedBox(width: 16),
                            _HoverIcon(icon: Icons.link_rounded),
                            SizedBox(width: 16),
                            _HoverIcon(icon: Icons.flutter_dash_rounded),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '© ${DateTime.now().year} URLens. All rights reserved.',
                          style: TextStyle(
                            color: const Color(0xFFBFC1CC).withOpacity(0.5),
                            fontSize: 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: const [
                            _HoverIcon(icon: Icons.facebook_rounded),
                            SizedBox(width: 16),
                            _HoverIcon(icon: Icons.link_rounded),
                            SizedBox(width: 16),
                            _HoverIcon(icon: Icons.flutter_dash_rounded),
                          ],
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooterBrandContent(bool isMobile) {
    return Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.remove_red_eye_rounded,
              color: Color(0xFF4ECDC4),
              size: 28,
            ),
            SizedBox(width: 12),
            Text(
              'URLens',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Empowering users with AI-driven insights to navigate the web safely and securely. Your first line of defense against online threats.',
          style: TextStyle(
            color: const Color(0xFFBFC1CC).withOpacity(0.6),
            fontSize: 13,
            height: 1.6,
            letterSpacing: 0.3,
          ),
          textAlign: isMobile ? TextAlign.center : TextAlign.left,
        ),
      ],
    );
  }

  Widget _buildFooterLinks(bool isMobile) {
    return Row(
      mainAxisAlignment: isMobile
          ? MainAxisAlignment.spaceAround
          : MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFooterLinkColumn('Quick Links', const [
          'Home',
          'Features',
          'Team',
          'Scan',
        ], isMobile),
        SizedBox(width: isMobile ? 0 : 80),
        _buildFooterLinkColumn('Legal', const [
          'Privacy Policy',
          'Terms of Service',
          'Cookie Policy',
        ], isMobile),
        if (!isMobile) ...[
          const SizedBox(width: 80),
          _buildFooterLinkColumn('Contact', const [
            'Support',
            'Partnerships',
            'Media',
          ], isMobile),
        ],
      ],
    );
  }

  Widget _buildFooterLinkColumn(
    String title,
    List<String> links,
    bool isMobile,
  ) {
    return Column(
      crossAxisAlignment: isMobile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 20),
        ...links.map(
          (link) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _HoverText(text: link),
          ),
        ),
      ],
    );
  }
}

// ── Hover Text Widget ────────────────────────────────────────────────────────
class _HoverText extends StatefulWidget {
  final String text;
  const _HoverText({required this.text});

  @override
  State<_HoverText> createState() => _HoverTextState();
}

class _HoverTextState extends State<_HoverText> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: TextStyle(
          color: _isHovered
              ? const Color(0xFF4ECDC4)
              : const Color(0xFFBFC1CC).withOpacity(0.6),
          fontSize: 13,
          letterSpacing: 0.3,
        ),
        child: Text(widget.text),
      ),
    );
  }
}

// ── Hover Icon Widget ────────────────────────────────────────────────────────
class _HoverIcon extends StatefulWidget {
  final IconData icon;
  const _HoverIcon({required this.icon});

  @override
  State<_HoverIcon> createState() => _HoverIconState();
}

class _HoverIconState extends State<_HoverIcon> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isHovered
              ? const Color(0xFF4ECDC4).withOpacity(0.15)
              : const Color(0xFFBFC1CC).withOpacity(0.05),
          border: Border.all(
            color: _isHovered
                ? const Color(0xFF4ECDC4).withOpacity(0.3)
                : const Color(0xFFBFC1CC).withOpacity(0.1),
          ),
        ),
        child: Icon(
          widget.icon,
          color: _isHovered
              ? const Color(0xFF4ECDC4)
              : const Color(0xFFBFC1CC).withOpacity(0.7),
          size: 18,
        ),
      ),
    );
  }
}

// ── Pokemon Style Team Card ──────────────────────────────────────────────────
class _PokemonTeamCard extends StatefulWidget {
  final _TeamMemberData member;
  final bool isMobile;
  final bool isTablet;

  const _PokemonTeamCard({
    required this.member,
    required this.isMobile,
    required this.isTablet,
  });

  @override
  State<_PokemonTeamCard> createState() => _PokemonTeamCardState();
}

class _PokemonTeamCardState extends State<_PokemonTeamCard>
    with SingleTickerProviderStateMixin {
  Offset _mousePosition = Offset.zero;
  bool _isHovered = false;

  late AnimationController _restController;
  late Animation<double> _restAnimation;

  @override
  void initState() {
    super.initState();
    _restController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _restAnimation = CurvedAnimation(
      parent: _restController,
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _restController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final isMobile = widget.isMobile;
    final isTablet = widget.isTablet;

    final cardHeight = isMobile ? 360.0 : (isTablet ? 380.0 : 420.0);

    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        _restController.stop();
      },
      onHover: (event) {
        final size = context.size;
        if (size != null) {
          setState(() {
            _mousePosition = Offset(
              (event.localPosition.dx / size.width) * 2 - 1,
              (event.localPosition.dy / size.height) * 2 - 1,
            );
          });
        }
      },
      onExit: (_) {
        setState(() {
          _isHovered = false;
        });
        _restController.value = 0.0;
        _restController.forward();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _restAnimation,
            builder: (context, child) {
              double rotateX = 0;
              double rotateY = 0;

              if (_isHovered) {
                rotateX = -_mousePosition.dy * 0.2;
                rotateY = _mousePosition.dx * 0.2;
              } else {
                final t = 1.0 - _restAnimation.value;
                rotateX = -_mousePosition.dy * 0.2 * t;
                rotateY = _mousePosition.dx * 0.2 * t;
              }

              final transform = Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateX(rotateX)
                ..rotateY(rotateY);

              return Transform(
                alignment: Alignment.center,
                transform: transform,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  curve: Curves.linear,
                  height: cardHeight,
                  margin: EdgeInsets.only(bottom: isMobile ? 24 : 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _isHovered
                          ? member.color.withOpacity(0.8)
                          : member.color.withOpacity(0.2),
                      width: _isHovered ? 2 : 1,
                    ),
                    boxShadow: [
                      if (_isHovered)
                        BoxShadow(
                          color: member.color.withOpacity(0.3),
                          blurRadius: 40,
                          spreadRadius: 2,
                          offset: Offset(
                            -_mousePosition.dx * 15,
                            -_mousePosition.dy * 15 + 10,
                          ),
                        ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          member.imagePath,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0.0, 0.2),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                const Color(0xFF03070A).withOpacity(0.8),
                                const Color(0xFF03070A),
                              ],
                              stops: const [0.45, 0.75, 1.0],
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            isMobile ? 18 : 22,
                            isMobile ? 18 : 22,
                            isMobile ? 18 : 22,
                            18,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  member.name,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: member.color.withOpacity(0.6),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: member.color.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: member.color.withOpacity(0.5),
                                    ),
                                  ),
                                  child: Text(
                                    member.role.toUpperCase(),
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: member.color,
                                      letterSpacing: 1.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              _buildAttackRow(
                                Icons.phone_rounded,
                                'Contact',
                                member.contact,
                                member.color,
                              ),
                              const SizedBox(height: 8),
                              _buildAttackRow(
                                Icons.email_rounded,
                                'Email',
                                member.email,
                                member.color,
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Illus. URLens Team',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Colors.white54,
                                      fontWeight: FontWeight.w600,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black87,
                                          blurRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.cake_rounded,
                                        size: 11,
                                        color: Colors.white54,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        member.birthday,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white70,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black87,
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Icon(
                                    Icons.star,
                                    size: 14,
                                    color: member.color,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_isHovered)
                          Positioned.fill(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 50),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withOpacity(0.0),
                                    Colors.white.withOpacity(0.05),
                                    Colors.white.withOpacity(0.25),
                                    member.color.withOpacity(0.15),
                                    Colors.white.withOpacity(0.0),
                                  ],
                                  stops: [
                                    0.0,
                                    _getGlareStop() - 0.2,
                                    _getGlareStop(),
                                    _getGlareStop() + 0.1,
                                    1.0,
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  double _getGlareStop() {
    double diagonal = (_mousePosition.dx + _mousePosition.dy) / 2.0;
    return ((diagonal + 1.0) / 2.0).clamp(0.0, 1.0);
  }

  Widget _buildAttackRow(
    IconData icon,
    String moveName,
    String value,
    Color typeColor,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: typeColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: typeColor.withOpacity(0.4), blurRadius: 6),
            ],
          ),
          child: Icon(icon, size: 13, color: Colors.black87),
        ),
        const SizedBox(width: 10),
        Text(
          moveName,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.5,
            shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white70,
            shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
          ),
        ),
      ],
    );
  }
}

// ── Eye Painter ───────────────────────────────────────────────────────────────
class EyePainter extends CustomPainter {
  final Offset mouseOffset;

  /// 0 = fully open, 1 = fully closed (blink)
  final double blinkAmount;
  const EyePainter({required this.mouseOffset, this.blinkAmount = 0.0});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.48;
    // Scale vertical radius by (1 - blinkAmount) so it collapses to 0 at full blink
    final ryFull = size.height * 0.30;
    final ry = ryFull * (1.0 - blinkAmount);

    // Don't draw anything if completely closed (avoids degenerate paths)
    if (ry < 0.5) {
      // Draw a thin closed-eye line instead
      final linePaint = Paint()
        ..color = const Color(0xFFBFC1CC).withOpacity(0.75)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(cx - rx, cy), Offset(cx + rx, cy), linePaint);
      return;
    }

    final glowPaint = Paint()
      ..color = const Color(0xFFBFC1CC).withOpacity(0.20)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: rx * 2.3,
        height: ry * 2.3,
      ),
      glowPaint,
    );

    final scleraPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFFA0EBE6).withOpacity(0.92),
              const Color(0xFF2BA39D).withOpacity(0.30),
            ],
          ).createShader(
            Rect.fromCenter(
              center: Offset(cx, cy),
              width: rx * 2,
              height: ry * 2,
            ),
          )
      ..style = PaintingStyle.fill;
    final eyePath = Path()
      ..moveTo(cx - rx, cy)
      ..quadraticBezierTo(cx, cy - ry, cx + rx, cy)
      ..quadraticBezierTo(cx, cy + ry, cx - rx, cy)
      ..close();
    canvas.drawPath(eyePath, scleraPaint);

    final maxOffset = math.min(rx * 0.25, ry * 0.25);
    final pupilDx = (mouseOffset.dx - 0.5) * 2 * maxOffset;
    final pupilDy = (mouseOffset.dy - 0.5) * 2 * maxOffset;
    final pupilCx = cx + pupilDx;
    final pupilCy = cy + pupilDy;
    final pupilR = size.width * 0.16;

    final irisPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [const Color(0xFF0D3330), const Color(0xFFBFC1CC)],
          ).createShader(
            Rect.fromCircle(center: Offset(pupilCx, pupilCy), radius: pupilR),
          );
    canvas.save();
    canvas.clipPath(eyePath);
    canvas.drawCircle(Offset(pupilCx, pupilCy), pupilR, irisPaint);

    final pupilPaint = Paint()..color = const Color(0xFF050F0E);
    canvas.drawCircle(Offset(pupilCx, pupilCy), pupilR * 0.5, pupilPaint);

    final highlightPaint = Paint()..color = Colors.white.withOpacity(0.7);
    canvas.drawCircle(
      Offset(pupilCx - pupilR * 0.18, pupilCy - pupilR * 0.18),
      pupilR * 0.12,
      highlightPaint,
    );
    canvas.restore();

    final outlinePaint = Paint()
      ..color = const Color(0xFFBFC1CC).withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(eyePath, outlinePaint);

    // Lashes — fade them out as the eye closes
    final lashOpacity = (1.0 - blinkAmount) * 0.45;
    final lashPaint = Paint()
      ..color = const Color(0xFFBFC1CC).withOpacity(lashOpacity)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 5; i++) {
      final t = i / 4.0;
      final lx = cx - rx + t * 2 * rx;
      final ly1 = cy - ry * math.sqrt(1 - math.pow((lx - cx) / rx, 2));
      canvas.drawLine(Offset(lx, ly1), Offset(lx, ly1 - 6), lashPaint);
    }
  }

  @override
  bool shouldRepaint(EyePainter oldDelegate) =>
      oldDelegate.mouseOffset != mouseOffset ||
      oldDelegate.blinkAmount != blinkAmount;
}

// ── Data Models ───────────────────────────────────────────────────────────────
class _TeamMemberData {
  final String name;
  final String role;
  final String birthday;
  final String contact;
  final String email;
  final String imagePath;
  final Color color;

  const _TeamMemberData({
    required this.name,
    required this.role,
    required this.birthday,
    required this.contact,
    required this.email,
    required this.imagePath,
    required this.color,
  });
}

class _FeatureData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final List<Color> gradient;
  final Color accentColor;
  final List<String> detailItems;

  const _FeatureData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.gradient,
    required this.accentColor,
    required this.detailItems,
  });
}

class _CheckerCard {
  final String title;
  final IconData icon;
  final Map<String, dynamic> data;
  final Color accentColor;

  const _CheckerCard({
    required this.title,
    required this.icon,
    required this.data,
    required this.accentColor,
  });
}

// ── Minimized scan bar ───────────────────────────────────────────────────────
class _ScanMiniBar extends StatelessWidget {
  final ValueNotifier<double> progressNotifier;
  final ValueNotifier<String> statusNotifier;
  final VoidCallback onExpand;
  final VoidCallback onCancel;

  const _ScanMiniBar({
    required this.progressNotifier,
    required this.statusNotifier,
    required this.onExpand,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 340,
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF080F17).withOpacity(0.96),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF4ECDC4).withOpacity(0.28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ValueListenableBuilder<double>(
          valueListenable: progressNotifier,
          builder: (context, progress, _) {
            final percent = (progress * 100).clamp(0.0, 100.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF4ECDC4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'SCANNING',
                        style: TextStyle(
                          color: Color(0xFFE6E8F0),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                    Text(
                      '${percent.toStringAsFixed(percent >= 100 ? 0 : 1)}%',
                      style: TextStyle(
                        color: const Color(0xFF4ECDC4).withOpacity(0.85),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      onPressed: onExpand,
                      tooltip: 'Show scan details',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.open_in_full_rounded, size: 16),
                      color: const Color(0xFFBFC1CC),
                    ),
                    IconButton(
                      onPressed: onCancel,
                      tooltip: 'Cancel scan',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.close_rounded, size: 16),
                      color: const Color(0xFFBFC1CC),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 4,
                    backgroundColor: const Color(0xFF4ECDC4).withOpacity(0.12),
                    color: const Color(0xFF4ECDC4),
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: statusNotifier,
                  builder: (context, status, _) => Text(
                    status,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xFFBFC1CC).withOpacity(0.62),
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Scanning Dialog ──────────────────────────────────────────────────────────
class _ScanningDialog extends StatefulWidget {
  final ValueNotifier<double> progressNotifier;
  final ValueNotifier<String> statusNotifier;
  final VoidCallback onCancel;
  final VoidCallback onMinimize;

  const _ScanningDialog({
    super.key,
    required this.progressNotifier,
    required this.statusNotifier,
    required this.onCancel,
    required this.onMinimize,
  });

  @override
  State<_ScanningDialog> createState() => _ScanningDialogState();
}

class _ScanningDialogState extends State<_ScanningDialog>
    with TickerProviderStateMixin {
  static const _checkItems = [
    (Icons.lock_rounded, 'Verifying SSL / TLS Certificate'),
    (Icons.security_rounded, 'Analyzing Security Headers'),
    (Icons.public_rounded, 'Checking Domain Age & History'),
    (Icons.report_rounded, 'Looking for Documented Incidents'),
    (Icons.verified_rounded, 'Running Badge Verification'),
    (Icons.policy_rounded, 'Scanning Privacy Policy'),
    (Icons.forum_rounded, 'Collecting Community Reports'),
  ];

  late final AnimationController _pulseController;
  final List<String> _activityLog = [];

  @override
  void initState() {
    super.initState();

    // Glow pulse on the bar
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    final initial = widget.statusNotifier.value;
    if (initial.isNotEmpty) _activityLog.add(initial);
    widget.statusNotifier.addListener(_onStatus);
  }

  void _onStatus() {
    if (!mounted) return;
    final text = widget.statusNotifier.value.trim();
    if (text.isEmpty) return;
    if (_activityLog.isNotEmpty && _activityLog.last == text) return;
    setState(() {
      _activityLog.add(text);
      if (_activityLog.length > 3) _activityLog.removeAt(0);
    });
  }

  @override
  void dispose() {
    widget.statusNotifier.removeListener(_onStatus);
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        width: 460,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
        decoration: BoxDecoration(
          color: const Color(0xFF080F17),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF4ECDC4).withOpacity(0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4ECDC4).withOpacity(0.08),
              blurRadius: 60,
              spreadRadius: 10,
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: ValueListenableBuilder<double>(
          valueListenable: widget.progressNotifier,
          builder: (context, rawProgress, _) {
            final progress = rawProgress.clamp(0.0, 1.0);
            final doneCount = progress >= 0.999
                ? _checkItems.length
                : (progress * _checkItems.length)
                      .floor()
                      .clamp(0, _checkItems.length - 1);
            final activeIndex = progress >= 0.999 ? -1 : doneCount;
            final percent = progress * 100;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ────────────────────────────────────────────────
                Row(
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (_, __) => Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF4ECDC4),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF4ECDC4,
                              ).withOpacity(0.3 + 0.4 * _pulseController.value),
                              blurRadius: 10 + 8 * _pulseController.value,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'SCANNING URL',
                      style: TextStyle(
                        color: Color(0xFFE6E8F0),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: widget.onMinimize,
                      tooltip: 'Minimize and keep browsing',
                      icon: const Icon(Icons.horizontal_rule_rounded),
                      color: const Color(0xFFBFC1CC),
                    ),
                    IconButton(
                      onPressed: widget.onCancel,
                      tooltip: 'Cancel scan',
                      icon: const Icon(Icons.close_rounded),
                      color: const Color(0xFFBFC1CC),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── Progress Bar ──────────────────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Stack(
                        children: [
                          // Track
                          Container(
                            height: 5,
                            width: double.infinity,
                            color: const Color(0xFF4ECDC4).withOpacity(0.12),
                          ),
                          // Fill
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOut,
                                height: 5,
                                width: constraints.maxWidth * progress,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF4ECDC4).withOpacity(0.6),
                                      const Color(0xFF4ECDC4),
                                      Colors.white.withOpacity(0.6),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          // Pulse effect overlay
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              return Positioned.fill(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withOpacity(
                                            0.1 * _pulseController.value,
                                          ),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.5, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${percent.toStringAsFixed(percent >= 100 ? 0 : 1)}%',
                      style: TextStyle(
                        color: const Color(0xFF4ECDC4).withOpacity(0.7),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'WHAT\'S HAPPENING',
                      style: TextStyle(
                        color: const Color(0xFFBFC1CC).withOpacity(0.45),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < _activityLog.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          _activityLog[i],
                          style: TextStyle(
                            color: const Color(0xFFBFC1CC).withOpacity(
                              i == _activityLog.length - 1 ? 0.72 : 0.38,
                            ),
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: i == _activityLog.length - 1
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── Step List ─────────────────────────────────────────────
                ...List.generate(_checkItems.length, (i) {
                  final (icon, label) = _checkItems[i];
                  final done = i < doneCount;
                  final active = i == activeIndex;
                  final highlighted = done || active;
                  return AnimatedOpacity(
                    duration: const Duration(milliseconds: 400),
                    opacity: highlighted ? 1.0 : 0.28,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: highlighted
                                  ? const Color(0xFF4ECDC4).withOpacity(0.15)
                                  : const Color(0xFF4ECDC4).withOpacity(0.04),
                              border: Border.all(
                                color: highlighted
                                    ? const Color(0xFF4ECDC4).withOpacity(0.5)
                                    : const Color(0xFF4ECDC4).withOpacity(0.1),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              done ? Icons.check_rounded : icon,
                              color: done || active
                                  ? const Color(0xFF4ECDC4)
                                  : const Color(0xFFBFC1CC).withOpacity(0.4),
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: done || active
                                        ? const Color(0xFFE6E8F0)
                                        : const Color(0xFFBFC1CC).withOpacity(0.4),
                                    fontSize: 13,
                                    fontWeight: done || active
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                if (active)
                                  Text(
                                    'Working…',
                                    style: TextStyle(
                                      color: const Color(0xFFBFC1CC).withOpacity(0.5),
                                      fontSize: 11,
                                      height: 1.3,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          },
          ),
        ),
      ),
    );
  }
}

// === END OF PART 3 ===
// === END OF FILE ===
