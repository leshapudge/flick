import { Ionicons } from "@expo/vector-icons";
import { StyleSheet, TouchableOpacity, View } from "react-native";
import type { SwipeAction } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { hapticLight } from "@/utils/haptics";

interface ActionButtonsProps {
  onAction: (action: SwipeAction) => void;
  disabled?: boolean;
}

const ACTIONS: {
  action: SwipeAction;
  icon: keyof typeof Ionicons.glyphMap;
  color: string;
  bg: string;
  size: number;
}[] = [
  { action: "dislike", icon: "close", color: "#FF453A", bg: "rgba(255,69,58,0.15)", size: 28 },
  { action: "watched", icon: "eye", color: "#64D2FF", bg: "rgba(100,210,255,0.15)", size: 24 },
  { action: "interested", icon: "heart", color: "#FF375F", bg: "rgba(255,55,95,0.2)", size: 32 },
  { action: "favorite", icon: "star", color: COLORS.gold, bg: "rgba(245,197,24,0.15)", size: 26 },
];

export function ActionButtons({ onAction, disabled }: ActionButtonsProps) {
  return (
    <View style={styles.row}>
      {ACTIONS.map(({ action, icon, color, bg, size }) => {
        const isMain = action === "interested";
        return (
          <TouchableOpacity
            key={action}
            style={[
              styles.button,
              { backgroundColor: bg },
              isMain && styles.buttonMain,
            ]}
            onPress={async () => {
              await hapticLight();
              onAction(action);
            }}
            disabled={disabled}
            activeOpacity={0.7}
          >
            <Ionicons name={icon} size={size} color={color} />
          </TouchableOpacity>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  row: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 16,
    paddingVertical: 8,
  },
  button: {
    width: 56,
    height: 56,
    borderRadius: 28,
    alignItems: "center",
    justifyContent: "center",
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  buttonMain: {
    width: 68,
    height: 68,
    borderRadius: 34,
    borderColor: "rgba(255,55,95,0.4)",
  },
});
