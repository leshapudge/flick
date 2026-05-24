import { Image } from "expo-image";
import { useRouter } from "expo-router";
import {
  FlatList,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { Ionicons } from "@expo/vector-icons";
import { COLORS } from "@/constants/theme";
import { useMovieStore } from "@/store/movieStore";
import { posterUrl } from "@/utils/images";
import { formatYear } from "@/utils/format";
import { RatingBadge } from "@/components/movie/RatingBadge";
import { EmptyState } from "@/components/ui/EmptyState";

export function FavoritesScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const favorites = useMovieStore((s) => s.favorites);

  return (
    <View style={[styles.container, { paddingTop: insets.top }]}>
      <View style={styles.header}>
        <Text style={styles.title}>Favorites</Text>
        <Text style={styles.count}>{favorites.length} saved</Text>
      </View>

      <FlatList
        data={favorites}
        keyExtractor={(item) => String(item.id)}
        contentContainerStyle={[
          styles.list,
          favorites.length === 0 && styles.listEmpty,
        ]}
        ListEmptyComponent={
          <EmptyState
            icon="star-outline"
            title="No favorites yet"
            subtitle="Swipe up on a film or tap the star to save it here"
            actionLabel="Discover films"
            onAction={() => router.push("/(tabs)")}
          />
        }
        renderItem={({ item }) => {
          const uri = posterUrl(item.poster_path, "w185");
          return (
            <TouchableOpacity
              style={styles.row}
              onPress={() => router.push(`/movie/${item.id}`)}
              activeOpacity={0.8}
            >
              {uri ? (
                <Image source={{ uri }} style={styles.poster} contentFit="cover" />
              ) : (
                <View style={[styles.poster, styles.placeholder]} />
              )}
              <View style={styles.info}>
                <Text style={styles.movieTitle} numberOfLines={2}>
                  {item.title}
                </Text>
                <Text style={styles.year}>{formatYear(item.release_date)}</Text>
                <RatingBadge rating={item.vote_average} size="sm" />
              </View>
              <Ionicons name="chevron-forward" size={20} color={COLORS.textMuted} />
            </TouchableOpacity>
          );
        }}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  header: {
    padding: 24,
    paddingBottom: 12,
  },
  title: {
    color: COLORS.text,
    fontSize: 28,
    fontWeight: "800",
  },
  count: {
    color: COLORS.textSecondary,
    fontSize: 14,
    marginTop: 4,
  },
  list: {
    paddingHorizontal: 20,
    paddingBottom: 100,
  },
  listEmpty: {
    flexGrow: 1,
  },
  row: {
    flexDirection: "row",
    alignItems: "center",
    backgroundColor: COLORS.card,
    borderRadius: 16,
    padding: 12,
    marginBottom: 12,
    borderWidth: 1,
    borderColor: COLORS.border,
    gap: 14,
  },
  poster: {
    width: 56,
    height: 84,
    borderRadius: 10,
    backgroundColor: COLORS.surface,
  },
  placeholder: {
    backgroundColor: COLORS.surface,
  },
  info: {
    flex: 1,
    gap: 6,
  },
  movieTitle: {
    color: COLORS.text,
    fontSize: 16,
    fontWeight: "600",
  },
  year: {
    color: COLORS.textSecondary,
    fontSize: 13,
  },
});
