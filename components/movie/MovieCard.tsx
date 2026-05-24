import { Image } from "expo-image";
import { LinearGradient } from "expo-linear-gradient";
import { Pressable, StyleSheet, Text, View } from "react-native";
import Animated, {
  interpolate,
  useAnimatedStyle,
  type SharedValue,
} from "react-native-reanimated";
import type { Movie } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { formatYear, truncateText } from "@/utils/format";
import { posterUrl } from "@/utils/images";
import { GenreTags } from "./GenreTags";
import { RatingBadge } from "./RatingBadge";

interface MovieCardProps {
  movie: Movie;
  index: number;
  translateX?: SharedValue<number>;
  isTop?: boolean;
  onPress?: () => void;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function MovieCard({
  movie,
  index,
  translateX,
  isTop,
  onPress,
}: MovieCardProps) {
  const uri = posterUrl(movie.poster_path, "w500");

  const stackStyle = useAnimatedStyle(() => {
    if (!translateX || !isTop) {
      const scale = 1 - index * 0.04;
      const translateY = index * 10;
      return {
        transform: [{ scale }, { translateY }],
        opacity: 1 - index * 0.15,
      };
    }

    const rotate = interpolate(
      translateX.value,
      [-200, 0, 200],
      [-12, 0, 12]
    );

    return {
      transform: [
        { translateX: translateX.value },
        { rotate: `${rotate}deg` },
      ],
    };
  });

  const likeOpacity = useAnimatedStyle(() => {
    if (!translateX || !isTop) return { opacity: 0 };
    return {
      opacity: interpolate(translateX.value, [0, 80], [0, 1]),
    };
  });

  const nopeOpacity = useAnimatedStyle(() => {
    if (!translateX || !isTop) return { opacity: 0 };
    return {
      opacity: interpolate(translateX.value, [-80, 0], [1, 0]),
    };
  });

  return (
    <AnimatedPressable
      style={[styles.card, stackStyle]}
      onPress={isTop ? onPress : undefined}
      disabled={!isTop}
    >
      <View style={styles.posterWrap}>
        {uri ? (
          <Image
            source={{ uri }}
            style={styles.poster}
            contentFit="cover"
            transition={300}
            cachePolicy="memory-disk"
          />
        ) : (
          <View style={[styles.poster, styles.placeholder]} />
        )}
        <LinearGradient
          colors={["transparent", "rgba(10,10,15,0.4)", "rgba(10,10,15,0.95)"]}
          locations={[0.3, 0.6, 1]}
          style={StyleSheet.absoluteFill}
        />

        {isTop && translateX ? (
          <>
            <Animated.View style={[styles.stamp, styles.likeStamp, likeOpacity]}>
              <Text style={[styles.stampText, styles.likeText]}>WANT</Text>
            </Animated.View>
            <Animated.View style={[styles.stamp, styles.nopeStamp, nopeOpacity]}>
              <Text style={[styles.stampText, styles.nopeText]}>NOPE</Text>
            </Animated.View>
          </>
        ) : null}
      </View>

      <View style={styles.content}>
        <View style={styles.headerRow}>
          <Text style={styles.title} numberOfLines={2}>
            {movie.title}
          </Text>
          <RatingBadge rating={movie.vote_average} />
        </View>
        <Text style={styles.meta}>
          {formatYear(movie.release_date)}
          {movie.recommendationScore != null && movie.recommendationScore > 0
            ? `  ·  Match ${Math.round(movie.recommendationScore)}`
            : ""}
        </Text>
        <GenreTags genreIds={movie.genre_ids} />
        <Text style={styles.overview} numberOfLines={3}>
          {truncateText(movie.overview || "No overview available.", 160)}
        </Text>
      </View>
    </AnimatedPressable>
  );
}

const styles = StyleSheet.create({
  card: {
    position: "absolute",
    width: "100%",
    height: "100%",
    borderRadius: 24,
    overflow: "hidden",
    backgroundColor: COLORS.card,
    shadowColor: "#000",
    shadowOffset: { width: 0, height: 12 },
    shadowOpacity: 0.45,
    shadowRadius: 24,
    elevation: 12,
  },
  posterWrap: {
    flex: 1,
    minHeight: 380,
  },
  poster: {
    width: "100%",
    height: "100%",
  },
  placeholder: {
    backgroundColor: COLORS.surface,
  },
  content: {
    padding: 20,
    paddingTop: 12,
    gap: 8,
  },
  headerRow: {
    flexDirection: "row",
    alignItems: "flex-start",
    justifyContent: "space-between",
    gap: 12,
  },
  title: {
    flex: 1,
    color: COLORS.text,
    fontSize: 26,
    fontWeight: "800",
    letterSpacing: -0.5,
  },
  meta: {
    color: COLORS.textSecondary,
    fontSize: 14,
    fontWeight: "500",
  },
  overview: {
    color: COLORS.textSecondary,
    fontSize: 14,
    lineHeight: 20,
    marginTop: 4,
  },
  stamp: {
    position: "absolute",
    top: 48,
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderWidth: 4,
    borderRadius: 8,
  },
  likeStamp: {
    left: 24,
    borderColor: COLORS.success,
    transform: [{ rotate: "-12deg" }],
  },
  nopeStamp: {
    right: 24,
    borderColor: COLORS.accent,
    transform: [{ rotate: "12deg" }],
  },
  stampText: {
    fontSize: 28,
    fontWeight: "900",
    letterSpacing: 2,
  },
  likeText: {
    color: COLORS.success,
  },
  nopeText: {
    color: COLORS.accent,
  },
});
