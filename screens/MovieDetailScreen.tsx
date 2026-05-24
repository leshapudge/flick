import { Image } from "expo-image";
import { LinearGradient } from "expo-linear-gradient";
import { useLocalSearchParams, useRouter } from "expo-router";
import {
  ActivityIndicator,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import Animated, {
  FadeInDown,
  useAnimatedScrollHandler,
  useAnimatedStyle,
  useSharedValue,
  interpolate,
  Extrapolation,
} from "react-native-reanimated";
import { Ionicons } from "@expo/vector-icons";
import { BlurView } from "expo-blur";
import { COLORS } from "@/constants/theme";
import { useMovieDetails } from "@/hooks/useMovieDetails";
import { useMovieStore } from "@/store/movieStore";
import { backdropUrl } from "@/utils/images";
import {
  formatGenreNames,
  formatRating,
  formatRuntime,
  formatYear,
} from "@/utils/format";
import { TrailerPlayer } from "@/components/movie/TrailerPlayer";
import { CastRow } from "@/components/movie/CastRow";
import { RecommendationSection } from "@/components/movie/RecommendationSection";
import { hapticSelection } from "@/utils/haptics";

const AnimatedScrollView = Animated.createAnimatedComponent(ScrollView);

export function MovieDetailScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const movieId = Number(id);
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const scrollY = useSharedValue(0);

  const { details, cast, trailer, similar, providers, isLoading, error } =
    useMovieDetails(movieId);
  const toggleFavorite = useMovieStore((s) => s.toggleFavorite);
  const isFavorite = useMovieStore((s) => s.isFavorite(movieId));

  const scrollHandler = useAnimatedScrollHandler({
    onScroll: (e) => {
      scrollY.value = e.contentOffset.y;
    },
  });

  const headerStyle = useAnimatedStyle(() => ({
    opacity: interpolate(
      scrollY.value,
      [0, 120],
      [1, 0],
      Extrapolation.CLAMP
    ),
    transform: [
      {
        translateY: interpolate(
          scrollY.value,
          [0, 200],
          [0, -40],
          Extrapolation.CLAMP
        ),
      },
    ],
  }));

  if (isLoading) {
    return (
      <View style={[styles.loading, { paddingTop: insets.top }]}>
        <ActivityIndicator size="large" color={COLORS.accent} />
      </View>
    );
  }

  if (error || !details) {
    return (
      <View style={[styles.loading, { paddingTop: insets.top }]}>
        <Text style={styles.errorText}>{error ?? "Movie not found"}</Text>
        <TouchableOpacity onPress={() => router.back()}>
          <Text style={styles.backLink}>Go back</Text>
        </TouchableOpacity>
      </View>
    );
  }

  const backdrop = backdropUrl(details.backdrop_path, "w780");

  return (
    <View style={styles.container}>
      <AnimatedScrollView
        onScroll={scrollHandler}
        scrollEventThrottle={16}
        showsVerticalScrollIndicator={false}
        contentContainerStyle={{ paddingBottom: insets.bottom + 40 }}
      >
        <Animated.View style={[styles.hero, headerStyle]}>
          {backdrop ? (
            <Image
              source={{ uri: backdrop }}
              style={styles.backdrop}
              contentFit="cover"
              cachePolicy="memory-disk"
            />
          ) : (
            <View style={[styles.backdrop, styles.placeholder]} />
          )}
          <LinearGradient
            colors={["transparent", COLORS.background]}
            style={StyleSheet.absoluteFill}
          />
        </Animated.View>

        <Animated.View entering={FadeInDown.duration(500)} style={styles.body}>
          <Text style={styles.title}>{details.title}</Text>
          {details.tagline ? (
            <Text style={styles.tagline}>{details.tagline}</Text>
          ) : null}

          <View style={styles.metaRow}>
            <MetaPill icon="star" label={formatRating(details.vote_average)} />
            <MetaPill icon="calendar-outline" label={formatYear(details.release_date)} />
            <MetaPill icon="time-outline" label={formatRuntime(details.runtime)} />
          </View>

          <Text style={styles.genres}>
            {formatGenreNames(details.genres)}
          </Text>

          <View style={styles.actions}>
            <TouchableOpacity
              style={[styles.favButton, isFavorite && styles.favButtonActive]}
              onPress={async () => {
                await hapticSelection();
                toggleFavorite(details);
              }}
            >
              <Ionicons
                name={isFavorite ? "star" : "star-outline"}
                size={22}
                color={isFavorite ? COLORS.gold : COLORS.text}
              />
              <Text style={styles.favText}>
                {isFavorite ? "Saved" : "Favorite"}
              </Text>
            </TouchableOpacity>
          </View>

          {trailer ? (
            <View style={styles.section}>
              <Text style={styles.sectionTitle}>Trailer</Text>
              <TrailerPlayer video={trailer} />
            </View>
          ) : null}

          <View style={styles.section}>
            <Text style={styles.sectionTitle}>Overview</Text>
            <Text style={styles.overview}>{details.overview}</Text>
          </View>

          {providers.length > 0 ? (
            <View style={styles.section}>
              <Text style={styles.sectionTitle}>Where to watch</Text>
              <ScrollView horizontal showsHorizontalScrollIndicator={false}>
                <View style={styles.providers}>
                  {providers.map((p) => (
                    <View key={p.provider_id} style={styles.providerChip}>
                      <Text style={styles.providerName}>{p.provider_name}</Text>
                    </View>
                  ))}
                </View>
              </ScrollView>
            </View>
          ) : null}

          <CastRow cast={cast} />
          <RecommendationSection title="Similar films" movies={similar} />
        </Animated.View>
      </AnimatedScrollView>

      <BlurView
        intensity={60}
        tint="dark"
        style={[styles.navBar, { paddingTop: insets.top }]}
      >
        <TouchableOpacity
          style={styles.backBtn}
          onPress={() => router.back()}
        >
          <Ionicons name="chevron-back" size={28} color={COLORS.text} />
        </TouchableOpacity>
      </BlurView>
    </View>
  );
}

function MetaPill({
  icon,
  label,
}: {
  icon: keyof typeof Ionicons.glyphMap;
  label: string;
}) {
  return (
    <View style={styles.pill}>
      <Ionicons name={icon} size={14} color={COLORS.gold} />
      <Text style={styles.pillText}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  loading: {
    flex: 1,
    backgroundColor: COLORS.background,
    alignItems: "center",
    justifyContent: "center",
  },
  errorText: {
    color: COLORS.textSecondary,
    fontSize: 16,
  },
  backLink: {
    color: COLORS.accent,
    marginTop: 16,
    fontSize: 16,
  },
  hero: {
    height: 320,
  },
  backdrop: {
    width: "100%",
    height: "100%",
  },
  placeholder: {
    backgroundColor: COLORS.surface,
  },
  body: {
    marginTop: -60,
    paddingHorizontal: 20,
  },
  title: {
    color: COLORS.text,
    fontSize: 32,
    fontWeight: "900",
    letterSpacing: -0.5,
  },
  tagline: {
    color: COLORS.textSecondary,
    fontSize: 15,
    fontStyle: "italic",
    marginTop: 6,
  },
  metaRow: {
    flexDirection: "row",
    flexWrap: "wrap",
    gap: 8,
    marginTop: 16,
  },
  pill: {
    flexDirection: "row",
    alignItems: "center",
    gap: 6,
    backgroundColor: COLORS.surface,
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  pillText: {
    color: COLORS.text,
    fontSize: 13,
    fontWeight: "600",
  },
  genres: {
    color: COLORS.textSecondary,
    fontSize: 14,
    marginTop: 12,
  },
  actions: {
    marginTop: 20,
  },
  favButton: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 8,
    backgroundColor: COLORS.surface,
    paddingVertical: 14,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  favButtonActive: {
    borderColor: "rgba(245,197,24,0.5)",
    backgroundColor: "rgba(245,197,24,0.1)",
  },
  favText: {
    color: COLORS.text,
    fontSize: 16,
    fontWeight: "600",
  },
  section: {
    marginTop: 28,
  },
  sectionTitle: {
    color: COLORS.text,
    fontSize: 18,
    fontWeight: "700",
    marginBottom: 12,
  },
  overview: {
    color: COLORS.textSecondary,
    fontSize: 15,
    lineHeight: 24,
  },
  providers: {
    flexDirection: "row",
    gap: 8,
  },
  providerChip: {
    backgroundColor: COLORS.card,
    paddingHorizontal: 14,
    paddingVertical: 10,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  providerName: {
    color: COLORS.text,
    fontSize: 13,
    fontWeight: "500",
  },
  navBar: {
    position: "absolute",
    top: 0,
    left: 0,
    right: 0,
    paddingHorizontal: 8,
    paddingBottom: 8,
  },
  backBtn: {
    width: 44,
    height: 44,
    alignItems: "center",
    justifyContent: "center",
  },
});
