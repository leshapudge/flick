import { Image } from "expo-image";
import { useRouter } from "expo-router";
import {
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import type { TMDBMovie } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { posterUrl } from "@/utils/images";
import { RatingBadge } from "./RatingBadge";

interface RecommendationSectionProps {
  title: string;
  subtitle?: string;
  movies: TMDBMovie[];
}

export function RecommendationSection({
  title,
  subtitle,
  movies,
}: RecommendationSectionProps) {
  const router = useRouter();

  if (movies.length === 0) return null;

  return (
    <View style={styles.section}>
      <Text style={styles.title}>{title}</Text>
      {subtitle ? <Text style={styles.subtitle}>{subtitle}</Text> : null}
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.scroll}
      >
        {movies.map((movie) => {
          const uri = posterUrl(movie.poster_path, "w342");
          return (
            <TouchableOpacity
              key={movie.id}
              style={styles.card}
              onPress={() => router.push(`/movie/${movie.id}`)}
              activeOpacity={0.85}
            >
              {uri ? (
                <Image
                  source={{ uri }}
                  style={styles.poster}
                  contentFit="cover"
                  cachePolicy="memory-disk"
                />
              ) : (
                <View style={[styles.poster, styles.placeholder]} />
              )}
              <View style={styles.cardMeta}>
                <Text style={styles.cardTitle} numberOfLines={2}>
                  {movie.title}
                </Text>
                <RatingBadge rating={movie.vote_average} size="sm" />
              </View>
            </TouchableOpacity>
          );
        })}
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  section: {
    marginBottom: 28,
  },
  title: {
    color: COLORS.text,
    fontSize: 20,
    fontWeight: "700",
    paddingHorizontal: 20,
    marginBottom: 4,
  },
  subtitle: {
    color: COLORS.textSecondary,
    fontSize: 14,
    paddingHorizontal: 20,
    marginBottom: 12,
  },
  scroll: {
    paddingHorizontal: 20,
    gap: 12,
  },
  card: {
    width: 130,
  },
  poster: {
    width: 130,
    height: 195,
    borderRadius: 12,
    backgroundColor: COLORS.surface,
  },
  placeholder: {
    backgroundColor: COLORS.card,
  },
  cardMeta: {
    marginTop: 8,
    gap: 6,
  },
  cardTitle: {
    color: COLORS.text,
    fontSize: 13,
    fontWeight: "600",
  },
});
