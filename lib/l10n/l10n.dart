import 'package:flutter/widgets.dart';

import '../core/models.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Short access to the translated texts: `context.l10n.continueAction`.
extension AppL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The translated texts that belong to each [UserMode].
extension UserModeText on UserMode {
  String titleOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => l10n.modeStudentTitle,
        UserMode.professional => l10n.modeProfessionalTitle,
      };

  String taglineOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => l10n.modeStudentTagline,
        UserMode.professional => l10n.modeProfessionalTagline,
      };

  List<String> benefitsOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => [
            l10n.modeStudentBenefit1,
            l10n.modeStudentBenefit2,
            l10n.modeStudentBenefit3,
          ],
        UserMode.professional => [
            l10n.modeProfessionalBenefit1,
            l10n.modeProfessionalBenefit2,
            l10n.modeProfessionalBenefit3,
          ],
      };
}
