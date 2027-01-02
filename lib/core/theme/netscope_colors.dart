import 'package:flutter/material.dart';

/// Four-color tuple for a semantic role (`color`, `onColor`, `container`,
/// `onContainer`).
@immutable
class SemanticRolePalette {
  final Color color;
  final Color onColor;
  final Color container;
  final Color onContainer;

  const SemanticRolePalette({
    required this.color,
    required this.onColor,
    required this.container,
    required this.onContainer,
  });
}

/// Complete Light and Dark Material [ColorScheme] definitions from
/// `netscope_design_system.md`.
abstract final class NetScopeColorSchemes {
  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3525CD),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE2DFFF),
    onPrimaryContainer: Color(0xFF0F0069),
    secondary: Color(0xFF712AE2),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFEADDFF),
    onSecondaryContainer: Color(0xFF25005A),
    tertiary: Color(0xFF004F63),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFB7EAFF),
    onTertiaryContainer: Color(0xFF001F28),
    error: Color(0xFFBF0715),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    surface: Color(0xFFF5F7FC),
    onSurface: Color(0xFF0B1C30),
    surfaceDim: Color(0xFFE2E8F5),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF3FA),
    surfaceContainer: Color(0xFFE7ECF6),
    surfaceContainerHigh: Color(0xFFDCE4F2),
    surfaceContainerHighest: Color(0xFFD1DCEF),
    onSurfaceVariant: Color(0xFF464B59),
    outline: Color(0xFF727786),
    outlineVariant: Color(0xFFD0D5E2),
    inverseSurface: Color(0xFF213145),
    onInverseSurface: Color(0xFFEAF1FF),
    inversePrimary: Color(0xFFC3C0FF),
  );

  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFC3C0FF),
    onPrimary: Color(0xFF1D00A5),
    primaryContainer: Color(0xFF3323CC),
    onPrimaryContainer: Color(0xFFE2DFFF),
    secondary: Color(0xFFD2BBFF),
    onSecondary: Color(0xFF3F008E),
    secondaryContainer: Color(0xFF5A00C6),
    onSecondaryContainer: Color(0xFFEADDFF),
    tertiary: Color(0xFF6CD3F7),
    onTertiary: Color(0xFF003543),
    tertiaryContainer: Color(0xFF004E61),
    onTertiaryContainer: Color(0xFFB7EAFF),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000B),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0B111E),
    onSurface: Color(0xFFE2E8F5),
    surfaceDim: Color(0xFF070C16),
    surfaceBright: Color(0xFF1E293B),
    surfaceContainerLowest: Color(0xFF070C16),
    surfaceContainerLow: Color(0xFF11192A),
    surfaceContainer: Color(0xFF162033),
    surfaceContainerHigh: Color(0xFF1E2A40),
    surfaceContainerHighest: Color(0xFF27354F),
    onSurfaceVariant: Color(0xFFB8C1D4),
    outline: Color(0xFF8B95AA),
    outlineVariant: Color(0xFF2A3447),
    inverseSurface: Color(0xFFE2E8F5),
    onInverseSurface: Color(0xFF11192A),
    inversePrimary: Color(0xFF4D44E3),
  );
}

/// Typed [ThemeExtension] for NetScope custom semantic color roles not covered
/// by Material [ColorScheme]: Warning, Monitoring, Download, Upload, Analytics,
/// and explicit background/surface-variant tokens.
@immutable
class NetScopeSemanticColors extends ThemeExtension<NetScopeSemanticColors> {
  final Color background;
  final Color onBackground;
  final Color surfaceVariant;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color monitoring;
  final Color onMonitoring;
  final Color monitoringContainer;
  final Color onMonitoringContainer;

  final Color download;
  final Color onDownload;
  final Color downloadContainer;
  final Color onDownloadContainer;

  final Color upload;
  final Color onUpload;
  final Color uploadContainer;
  final Color onUploadContainer;

  final Color analytics;
  final Color onAnalytics;
  final Color analyticsContainer;
  final Color onAnalyticsContainer;

  const NetScopeSemanticColors({
    required this.background,
    required this.onBackground,
    required this.surfaceVariant,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.monitoring,
    required this.onMonitoring,
    required this.monitoringContainer,
    required this.onMonitoringContainer,
    required this.download,
    required this.onDownload,
    required this.downloadContainer,
    required this.onDownloadContainer,
    required this.upload,
    required this.onUpload,
    required this.uploadContainer,
    required this.onUploadContainer,
    required this.analytics,
    required this.onAnalytics,
    required this.analyticsContainer,
    required this.onAnalyticsContainer,
  });

  static const NetScopeSemanticColors light = NetScopeSemanticColors(
    background: Color(0xFFF5F7FC),
    onBackground: Color(0xFF0B1C30),
    surfaceVariant: Color(0xFFE3E5EF),
    warning: Color(0xFF8F4A00),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFDCBE),
    onWarningContainer: Color(0xFF2E1500),
    monitoring: Color(0xFF006E2D),
    onMonitoring: Color(0xFFFFFFFF),
    monitoringContainer: Color(0xFFDCFCE7),
    onMonitoringContainer: Color(0xFF002109),
    download: Color(0xFF006398),
    onDownload: Color(0xFFFFFFFF),
    downloadContainer: Color(0xFFE0F2FE),
    onDownloadContainer: Color(0xFF001D31),
    upload: Color(0xFFA73A00),
    onUpload: Color(0xFFFFFFFF),
    uploadContainer: Color(0xFFFFEDD5),
    onUploadContainer: Color(0xFF370E00),
    analytics: Color(0xFF732EE4),
    onAnalytics: Color(0xFFFFFFFF),
    analyticsContainer: Color(0xFFF3E8FF),
    onAnalyticsContainer: Color(0xFF25005A),
  );

  static const NetScopeSemanticColors dark = NetScopeSemanticColors(
    background: Color(0xFF0B111E),
    onBackground: Color(0xFFE2E8F5),
    surfaceVariant: Color(0xFF2B3447),
    warning: Color(0xFFFFB870),
    onWarning: Color(0xFF4A2400),
    warningContainer: Color(0xFF6D3700),
    onWarningContainer: Color(0xFFFFDCBE),
    monitoring: Color(0xFF62DF7D),
    onMonitoring: Color(0xFF003914),
    monitoringContainer: Color(0xFF005320),
    onMonitoringContainer: Color(0xFFC5FFC8),
    download: Color(0xFF93CCFF),
    onDownload: Color(0xFF003351),
    downloadContainer: Color(0xFF004B73),
    onDownloadContainer: Color(0xFFCCE5FF),
    upload: Color(0xFFFFB599),
    onUpload: Color(0xFF5A1C00),
    uploadContainer: Color(0xFF7F2B00),
    onUploadContainer: Color(0xFFFFDBCE),
    analytics: Color(0xFFD2BBFF),
    onAnalytics: Color(0xFF3F008E),
    analyticsContainer: Color(0xFF5A00C6),
    onAnalyticsContainer: Color(0xFFEADDFF),
  );

  SemanticRolePalette get warningPalette => SemanticRolePalette(
        color: warning,
        onColor: onWarning,
        container: warningContainer,
        onContainer: onWarningContainer,
      );

  SemanticRolePalette get monitoringPalette => SemanticRolePalette(
        color: monitoring,
        onColor: onMonitoring,
        container: monitoringContainer,
        onContainer: onMonitoringContainer,
      );

  SemanticRolePalette get downloadPalette => SemanticRolePalette(
        color: download,
        onColor: onDownload,
        container: downloadContainer,
        onContainer: onDownloadContainer,
      );

  SemanticRolePalette get uploadPalette => SemanticRolePalette(
        color: upload,
        onColor: onUpload,
        container: uploadContainer,
        onContainer: onUploadContainer,
      );

  SemanticRolePalette get analyticsPalette => SemanticRolePalette(
        color: analytics,
        onColor: onAnalytics,
        container: analyticsContainer,
        onContainer: onAnalyticsContainer,
      );

  @override
  NetScopeSemanticColors copyWith({
    Color? background,
    Color? onBackground,
    Color? surfaceVariant,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? monitoring,
    Color? onMonitoring,
    Color? monitoringContainer,
    Color? onMonitoringContainer,
    Color? download,
    Color? onDownload,
    Color? downloadContainer,
    Color? onDownloadContainer,
    Color? upload,
    Color? onUpload,
    Color? uploadContainer,
    Color? onUploadContainer,
    Color? analytics,
    Color? onAnalytics,
    Color? analyticsContainer,
    Color? onAnalyticsContainer,
  }) {
    return NetScopeSemanticColors(
      background: background ?? this.background,
      onBackground: onBackground ?? this.onBackground,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      monitoring: monitoring ?? this.monitoring,
      onMonitoring: onMonitoring ?? this.onMonitoring,
      monitoringContainer: monitoringContainer ?? this.monitoringContainer,
      onMonitoringContainer:
          onMonitoringContainer ?? this.onMonitoringContainer,
      download: download ?? this.download,
      onDownload: onDownload ?? this.onDownload,
      downloadContainer: downloadContainer ?? this.downloadContainer,
      onDownloadContainer: onDownloadContainer ?? this.onDownloadContainer,
      upload: upload ?? this.upload,
      onUpload: onUpload ?? this.onUpload,
      uploadContainer: uploadContainer ?? this.uploadContainer,
      onUploadContainer: onUploadContainer ?? this.onUploadContainer,
      analytics: analytics ?? this.analytics,
      onAnalytics: onAnalytics ?? this.onAnalytics,
      analyticsContainer: analyticsContainer ?? this.analyticsContainer,
      onAnalyticsContainer: onAnalyticsContainer ?? this.onAnalyticsContainer,
    );
  }

  @override
  NetScopeSemanticColors lerp(
    covariant ThemeExtension<NetScopeSemanticColors>? other,
    double t,
  ) {
    if (other is! NetScopeSemanticColors) return this;
    return NetScopeSemanticColors(
      background: Color.lerp(background, other.background, t)!,
      onBackground: Color.lerp(onBackground, other.onBackground, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      monitoring: Color.lerp(monitoring, other.monitoring, t)!,
      onMonitoring: Color.lerp(onMonitoring, other.onMonitoring, t)!,
      monitoringContainer:
          Color.lerp(monitoringContainer, other.monitoringContainer, t)!,
      onMonitoringContainer:
          Color.lerp(onMonitoringContainer, other.onMonitoringContainer, t)!,
      download: Color.lerp(download, other.download, t)!,
      onDownload: Color.lerp(onDownload, other.onDownload, t)!,
      downloadContainer:
          Color.lerp(downloadContainer, other.downloadContainer, t)!,
      onDownloadContainer:
          Color.lerp(onDownloadContainer, other.onDownloadContainer, t)!,
      upload: Color.lerp(upload, other.upload, t)!,
      onUpload: Color.lerp(onUpload, other.onUpload, t)!,
      uploadContainer: Color.lerp(uploadContainer, other.uploadContainer, t)!,
      onUploadContainer:
          Color.lerp(onUploadContainer, other.onUploadContainer, t)!,
      analytics: Color.lerp(analytics, other.analytics, t)!,
      onAnalytics: Color.lerp(onAnalytics, other.onAnalytics, t)!,
      analyticsContainer:
          Color.lerp(analyticsContainer, other.analyticsContainer, t)!,
      onAnalyticsContainer:
          Color.lerp(onAnalyticsContainer, other.onAnalyticsContainer, t)!,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NetScopeSemanticColors &&
        other.background == background &&
        other.onBackground == onBackground &&
        other.surfaceVariant == surfaceVariant &&
        other.warning == warning &&
        other.onWarning == onWarning &&
        other.warningContainer == warningContainer &&
        other.onWarningContainer == onWarningContainer &&
        other.monitoring == monitoring &&
        other.onMonitoring == onMonitoring &&
        other.monitoringContainer == monitoringContainer &&
        other.onMonitoringContainer == onMonitoringContainer &&
        other.download == download &&
        other.onDownload == onDownload &&
        other.downloadContainer == downloadContainer &&
        other.onDownloadContainer == onDownloadContainer &&
        other.upload == upload &&
        other.onUpload == onUpload &&
        other.uploadContainer == uploadContainer &&
        other.onUploadContainer == onUploadContainer &&
        other.analytics == analytics &&
        other.onAnalytics == onAnalytics &&
        other.analyticsContainer == analyticsContainer &&
        other.onAnalyticsContainer == onAnalyticsContainer;
  }

  @override
  int get hashCode => Object.hashAll([
        background,
        onBackground,
        surfaceVariant,
        warning,
        onWarning,
        warningContainer,
        onWarningContainer,
        monitoring,
        onMonitoring,
        monitoringContainer,
        onMonitoringContainer,
        download,
        onDownload,
        downloadContainer,
        onDownloadContainer,
        upload,
        onUpload,
        uploadContainer,
        onUploadContainer,
        analytics,
        onAnalytics,
        analyticsContainer,
        onAnalyticsContainer,
      ]);
}

extension NetScopeColorsBuildContext on BuildContext {
  /// Resolves [NetScopeSemanticColors] from the active [Theme], falling back to
  /// the brightness-appropriate palette if an extension was omitted in a test.
  NetScopeSemanticColors get netScopeColors {
    final theme = Theme.of(this);
    return theme.extension<NetScopeSemanticColors>() ??
        (theme.brightness == Brightness.dark
            ? NetScopeSemanticColors.dark
            : NetScopeSemanticColors.light);
  }
}
