import { useState } from "react";
import {
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { useRouter } from "expo-router";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import Animated, { FadeInDown } from "react-native-reanimated";
import { LinearGradient } from "expo-linear-gradient";
import { COLORS } from "@/constants/theme";
import { ONBOARDING_GENRES } from "@/constants/genres";
import { useAuthStore } from "@/store/authStore";
import { useMovieStore } from "@/store/movieStore";
import { hapticSelection } from "@/utils/haptics";

export function OnboardingScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const completeOnboarding = useAuthStore((s) => s.completeOnboarding);
  const seedOnboardingGenres = useMovieStore((s) => s.seedOnboardingGenres);
  const [selected, setSelected] = useState<number[]>([]);

  const toggle = async (id: number) => {
    await hapticSelection();
    setSelected((prev) =>
      prev.includes(id) ? prev.filter((g) => g !== id) : [...prev, id]
    );
  };

  const finish = () => {
    if (selected.length < 3) return;
    seedOnboardingGenres(selected);
    completeOnboarding(selected);
    router.replace("/(tabs)");
  };

  return (
    <View style={[styles.container, { paddingTop: insets.top + 20 }]}>
      <Animated.View entering={FadeInDown.duration(600)}>
        <Text style={styles.step}>Step 1 of 1</Text>
        <Text style={styles.title}>What do you love?</Text>
        <Text style={styles.subtitle}>
          Pick at least 3 genres to personalize your feed
        </Text>
      </Animated.View>

      <View style={styles.grid}>
        {ONBOARDING_GENRES.map((genre, i) => {
          const isSelected = selected.includes(genre.id);
          return (
            <Animated.View
              key={genre.id}
              entering={FadeInDown.delay(i * 50).duration(400)}
            >
              <TouchableOpacity
                style={[styles.chip, isSelected && styles.chipSelected]}
                onPress={() => toggle(genre.id)}
                activeOpacity={0.8}
              >
                <Text
                  style={[styles.chipText, isSelected && styles.chipTextSelected]}
                >
                  {genre.name}
                </Text>
              </TouchableOpacity>
            </Animated.View>
          );
        })}
      </View>

      <TouchableOpacity
        style={[styles.cta, selected.length < 3 && styles.ctaDisabled]}
        onPress={finish}
        disabled={selected.length < 3}
        activeOpacity={0.9}
      >
        <LinearGradient
          colors={[COLORS.accent, COLORS.accentSoft]}
          start={{ x: 0, y: 0 }}
          end={{ x: 1, y: 0 }}
          style={styles.ctaGradient}
        >
          <Text style={styles.ctaText}>
            Start swiping ({selected.length}/3+)
          </Text>
        </LinearGradient>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
    paddingHorizontal: 24,
    paddingBottom: 40,
  },
  step: {
    color: COLORS.accent,
    fontSize: 13,
    fontWeight: "600",
    textTransform: "uppercase",
    letterSpacing: 1,
  },
  title: {
    color: COLORS.text,
    fontSize: 34,
    fontWeight: "900",
    marginTop: 8,
    letterSpacing: -0.5,
  },
  subtitle: {
    color: COLORS.textSecondary,
    fontSize: 16,
    marginTop: 8,
    lineHeight: 22,
  },
  grid: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: 10,
    marginTop: 32,
    flex: 1,
    alignContent: "flex-start",
  },
  chip: {
    paddingHorizontal: 18,
    paddingVertical: 12,
    borderRadius: 24,
    backgroundColor: COLORS.card,
    borderWidth: 1.5,
    borderColor: COLORS.border,
  },
  chipSelected: {
    borderColor: COLORS.accent,
    backgroundColor: "rgba(229,9,20,0.15)",
  },
  chipText: {
    color: COLORS.textSecondary,
    fontSize: 15,
    fontWeight: "600",
  },
  chipTextSelected: {
    color: COLORS.text,
  },
  cta: {
    borderRadius: 28,
    overflow: "hidden",
    marginTop: 16,
  },
  ctaDisabled: {
    opacity: 0.45,
  },
  ctaGradient: {
    paddingVertical: 18,
    alignItems: "center",
  },
  ctaText: {
    color: COLORS.text,
    fontSize: 17,
    fontWeight: "700",
  },
});
