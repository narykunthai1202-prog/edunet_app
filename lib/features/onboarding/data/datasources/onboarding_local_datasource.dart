
import 'package:shared_preferences/shared_preferences.dart';
import '../../../onboarding/domain/entities/feature_intro.dart';

class OnboardingLocalDatasource {
  String _key(FeatureIntro feature) {
    return 'feature_intro_${feature.name}_completed';
  }

  Future<bool> isCompleted(FeatureIntro feature) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(feature)) ?? false;
  }

  Future<void> markCompleted(FeatureIntro feature) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(feature), true);
  }

  Future<void> reset(FeatureIntro feature) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(feature));
  }
}
