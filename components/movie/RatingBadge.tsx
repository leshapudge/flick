import { Ionicons } from "@expo/vector-icons";
import { StyleSheet, Text, View } from "react-native";
import { COLORS } from "@/constants/theme";
import { formatRating } from "@/utils/format";

interface RatingBadgeProps {
  rating: number;
  size?: "sm" | "md";
}

export function RatingBadge({ rating, size = "md" }: RatingBadgeProps) {
  const isSm = size === "sm";
  return (
    <View style={[styles.badge, isSm && styles.badgeSm]}>
      <Ionicons name="star" size={isSm ? 12 : 14} color={COLORS.gold} />
      <Text style={[styles.text, isSm && styles.textSm]}>
        {formatRating(rating)}
      </Text>
    </View>
  );
}

const styles = StyleSheet.create({
  badge: {
    flexDirection: "row",
    alignItems: "center",
    gap: 4,
    backgroundColor: "rgba(245,197,24,0.15)",
    paddingHorizontal: 10,
    paddingVertical: 6,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: "rgba(245,197,24,0.3)",
  },
  badgeSm: {
    paddingHorizontal: 8,
    paddingVertical: 4,
  },
  text: {
    color: COLORS.gold,
    fontSize: 14,
    fontWeight: "700",
  },
  textSm: {
    fontSize: 12,
  },
});
