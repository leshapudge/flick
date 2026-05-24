import { BlurView } from "expo-blur";
import { StyleSheet, View, type ViewProps } from "react-native";
import { COLORS } from "@/constants/theme";

interface GlassViewProps extends ViewProps {
  intensity?: number;
  tint?: "dark" | "light" | "default";
}

export function GlassView({
  children,
  style,
  intensity = 40,
  tint = "dark",
  ...props
}: GlassViewProps) {
  return (
    <View style={[styles.container, style]} {...props}>
      <BlurView intensity={intensity} tint={tint} style={StyleSheet.absoluteFill} />
      <View style={styles.overlay} />
      {children}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    overflow: "hidden",
    borderRadius: 20,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  overlay: {
    ...StyleSheet.absoluteFillObject,
    backgroundColor: COLORS.glass,
  },
});
