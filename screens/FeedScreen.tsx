import { useCallback, useRef, useState } from "react";
import { StyleSheet, Text, TouchableOpacity, View } from "react-native";
import { Ionicons } from "@expo/vector-icons";
import { useRouter } from "expo-router";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import Animated, { FadeIn } from "react-native-reanimated";
import type { Movie, SwipeAction } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { useMovies } from "@/hooks/useMovies";
import { SwipeDeck } from "@/components/movie/SwipeDeck";
import { ActionButtons } from "@/components/movie/ActionButtons";
import { MovieCardSkeleton } from "@/components/ui/Skeleton";
import { EmptyState } from "@/components/ui/EmptyState";

export function FeedScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const { feed, isLoading, isRefreshing, error, refresh, swipe } = useMovies();
  const swipeTriggerRef = useRef<((action: SwipeAction) => void) | null>(null);

  const handleSwipe = useCallback(
    (movie: Movie, action: SwipeAction) => {
      swipe(movie, action);
    },
    [swipe]
  );

  const handleCardPress = useCallback(
    (movie: Movie) => {
      router.push(`/movie/${movie.id}`);
    },
    [router]
  );

  const handleAction = useCallback((action: SwipeAction) => {
    swipeTriggerRef.current?.(action);
  }, []);

  const registerTrigger = useCallback((trigger: (action: SwipeAction) => void) => {
    swipeTriggerRef.current = trigger;
  }, []);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <View style={styles.header}>
        <View>
          <Text style={styles.logo}>Flick</Text>
          <Text style={styles.tagline}>Discover your next watch</Text>
        </View>
        <TouchableOpacity
          style={styles.refreshBtn}
          onPress={refresh}
          disabled={isRefreshing}
        >
          <Ionicons
            name="refresh"
            size={22}
            color={isRefreshing ? COLORS.textMuted : COLORS.text}
          />
        </TouchableOpacity>
      </View>

      <View style={styles.feedArea}>
        {isLoading && feed.length === 0 ? (
          <MovieCardSkeleton />
        ) : error && feed.length === 0 ? (
          <EmptyState
            icon="cloud-offline-outline"
            title="Couldn't load movies"
            subtitle={error}
            actionLabel="Try again"
            onAction={refresh}
          />
        ) : feed.length === 0 ? (
          <EmptyState
            icon="checkmark-circle-outline"
            title="You're all caught up!"
            subtitle="Pull to refresh for more films"
            actionLabel="Refresh"
            onAction={refresh}
          />
        ) : (
          <Animated.View entering={FadeIn.duration(400)} style={styles.deckWrap}>
            <SwipeDeck
              movies={feed}
              onSwipe={handleSwipe}
              onCardPress={handleCardPress}
              onRegisterTrigger={registerTrigger}
            />
          </Animated.View>
        )}
      </View>

      {feed.length > 0 ? (
        <View style={[styles.actions, { paddingBottom: insets.bottom + 8 }]}>
          <ActionButtons onAction={handleAction} />
        </View>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  header: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    paddingHorizontal: 24,
    paddingTop: 8,
    paddingBottom: 4,
  },
  refreshBtn: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: COLORS.card,
    alignItems: "center",
    justifyContent: "center",
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  logo: {
    color: COLORS.text,
    fontSize: 32,
    fontWeight: "900",
    letterSpacing: -1,
  },
  tagline: {
    color: COLORS.textSecondary,
    fontSize: 14,
    marginTop: 2,
  },
  feedArea: {
    flex: 1,
    minHeight: 480,
  },
  deckWrap: {
    flex: 1,
    height: 520,
  },
  actions: {
    paddingHorizontal: 16,
  },
});
