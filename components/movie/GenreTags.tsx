import { ScrollView, StyleSheet, Text, View } from "react-native";
import { TMDB_GENRES } from "@/constants/genres";
import { COLORS } from "@/constants/theme";

interface GenreTagsProps {
  genreIds: number[];
  max?: number;
  compact?: boolean;
}

export function GenreTags({ genreIds, max = 3, compact }: GenreTagsProps) {
  const names = genreIds
    .map((id) => TMDB_GENRES.find((g) => g.id === id)?.name)
    .filter(Boolean)
    .slice(0, max) as string[];

  if (names.length === 0) return null;

  return (
    <ScrollView
      horizontal
      showsHorizontalScrollIndicator={false}
      contentContainerStyle={styles.row}
    >
      {names.map((name) => (
        <View
          key={name}
          style={[styles.tag, compact && styles.tagCompact]}
        >
          <Text style={[styles.text, compact && styles.textCompact]}>{name}</Text>
        </View>
      ))}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  row: {
    flexDirection: "row",
    gap: 8,
  },
  tag: {
    backgroundColor: "rgba(255,255,255,0.12)",
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  tagCompact: {
    paddingHorizontal: 10,
    paddingVertical: 4,
  },
  text: {
    color: COLORS.text,
    fontSize: 13,
    fontWeight: "500",
  },
  textCompact: {
    fontSize: 11,
  },
});
