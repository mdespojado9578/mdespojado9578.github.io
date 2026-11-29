import 'package:flutter/material.dart';

class ScanResult {
  final String url;
  final int trustScore;
  final String riskLevel;
  final String recommendation;
  final Map<String, dynamic> results;

  ScanResult({
    required this.url,
    required this.trustScore,
    required this.riskLevel,
    required this.recommendation,
    required this.results,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    return ScanResult(
      url: json['url'] ?? '',
      trustScore: json['trust_score'] ?? 0,
      riskLevel: json['risk_level'] ?? 'Unknown',
      recommendation: json['recommendation'] ?? 'Unknown',
      results: json['results'] ?? {},
    );
  }

  // convenience getters
  Map<String, dynamic> get ssl => results['ssl'] ?? {};
  Map<String, dynamic> get securityHeaders => results['security_headers'] ?? {};
  Map<String, dynamic> get domain => results['domain'] ?? {};
  Map<String, dynamic> get badges => results['badges'] ?? {};
  Map<String, dynamic> get privacyPolicy => results['privacy_policy'] ?? {};
  Map<String, dynamic> get reddit => results['reddit'] ?? {};

  Color get scoreColor {
    if (trustScore >= 80) return const Color(0xFF4ECDC4);
    if (trustScore >= 50) return const Color(0xFFDADC7D);
    return const Color(0xFFE07A5F);
  }
}
