import { useCallback, useEffect, useState } from "react";
import { RefreshControl, ScrollView, StyleSheet, Text, View } from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import type { TMDBMovie } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { tmdb } from "@/services/tmdb";
import { useAuthStore } from "@/store/authStore";
import { useMovieStore } from "@/store/movieStore";
import { rankMovies } from "@/utils/recommendation";
import { RecommendationSection } from "@/components/movie/RecommendationSection";
import { MovieCardSkeleton } from "@/components/ui/Skeleton";

export function RecommendationsScreen() {
  const insets = useSafeAreaInsets();
  const genrePreferences = useMovieStore((s) => s.genrePreferences);
  const getSeenIds = useMovieStore((s) => s.getSeenIds);
  const favoriteGenreIds = useAuthStore((s) => s.user?.favoriteGenreIds ?? []);

  const [forYou, setForYou] = useState<TMDBMovie[]>([]);
  const [trending, setTrending] = useState<TMDBMovie[]>([]);
  const [byGenre, setByGenre] = useState<TMDBMovie[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);

  const load = useCallback(async () => {
    try {
      const [popular, trend, discover] = await Promise.all([
        tmdb.getPopularMovies({ page: 1 }),
        tmdb.getTrendingMovies("week"),
        tmdb.discoverMovies(1, favoriteGenreIds.slice(0, 3)),
      ]);

      const trendingSet = new Set(trend.map((m) => m.id));
      const ranked = rankMovies(
        [...popular, ...discover],
        genrePreferences,
        getSeenIds(),
        trendingSet
      );

      setForYou(ranked.slice(0, 12));
      setTrending(trend.slice(0, 12));
      setByGenre(discover.slice(0, 12));
    } finally {
      setIsLoading(false);
      setRefreshing(false);
    }
  }, [genrePreferences, getSeenIds, favoriteGenreIds]);

  useEffect(() => {
    void load();
  }, [load]);

  const onRefresh = () => {
    setRefreshing(true);
    void load();
  };

  return (
    <ScrollView
      style={[styles.container, { paddingTop: insets.top }]}
      contentContainerStyle={styles.content}
      refreshControl={
        <RefreshControl
          refreshing={refreshing}
          onRefresh={onRefresh}
          tintColor={COLORS.accent}
        />
      }
    >
      <View style={styles.header}>
        <Text style={styles.title}>For You</Text>
        <Text style={styles.subtitle}>Personalized picks based on your swipes</Text>
      </View>

      {isLoading ? (
        <View style={styles.skeleton}>
          <MovieCardSkeleton />
        </View>
      ) : (
        <>
          <RecommendationSection
            title="Top picks"
            subtitle="Matched to your taste"
            movies={forYou}
          />
          <RecommendationSection
            title="Trending now"
            subtitle="What everyone's watching"
            movies={trending}
          />
          <RecommendationSection
            title="Based on your genres"
            movies={byGenre}
          />
        </>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  content: {
    paddingBottom: 120,
  },
  header: {
    padding: 24,
    paddingBottom: 8,
  },
  title: {
    color: COLORS.text,
    fontSize: 28,
    fontWeight: "800",
  },
  subtitle: {
    color: COLORS.textSecondary,
    fontSize: 14,
    marginTop: 4,
  },
  skeleton: {
    padding: 20,
    height: 300,
  },
});
