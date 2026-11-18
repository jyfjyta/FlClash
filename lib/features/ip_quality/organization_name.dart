import 'package:flutter/widgets.dart';
import 'package:fl_clash/common/context.dart';

String? organizationDisplayName(BuildContext context, Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final labels = context.appLocalizations;
  final key = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[.,]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');
  const prefix = 'amazon data services ';
  if (key.startsWith(prefix)) {
    final region = key.substring(prefix.length);
    final regionName = switch (region) {
      'japan' => labels.pcOrgRegionJapan,
      'singapore' => labels.pcOrgRegionSingapore,
      'hong kong' => labels.pcOrgRegionHongKong,
      'korea' => labels.pcOrgRegionKorea,
      'india' => labels.pcOrgRegionIndia,
      'ireland' => labels.pcOrgRegionIreland,
      'uk' => labels.pcOrgRegionUK,
      'france' => labels.pcOrgRegionFrance,
      'canada' => labels.pcOrgRegionCanada,
      'brazil' => labels.pcOrgRegionBrazil,
      'sweden' => labels.pcOrgRegionSweden,
      'spain' => labels.pcOrgRegionSpain,
      'italy' => labels.pcOrgRegionItaly,
      'australia' => labels.pcOrgRegionAustralia,
      'germany' => labels.pcOrgRegionGermany,
      _ => value.trim().split(RegExp(r'\s+')).skip(3).join(' '),
    };
    return labels.pcOrgAmazonData(regionName);
  }
  return switch (key) {
    'amazoncom' || 'amazoncom inc' => labels.pcOrgAmazon,
    'amazon technologies inc' => labels.pcOrgAmazonTech,
    'amazon web services' || 'amazon web services inc' => labels.pcOrgAws,
    'google llc' => labels.pcOrgGoogle,
    'microsoft corporation' => labels.pcOrgMicrosoft,
    'china telecom' => labels.pcOrgChinaTelecom,
    'china unicom' => labels.pcOrgChinaUnicom,
    'china mobile' => labels.pcOrgChinaMobile,
    'alibaba cloud' => labels.pcOrgAlibaba,
    'tencent cloud' => labels.pcOrgTencent,
    _ => value,
  };
}
