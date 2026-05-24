import { Image } from "expo-image";
import { ScrollView, StyleSheet, Text, View } from "react-native";
import type { TMDBCastMember } from "@/types/movie";
import { COLORS } from "@/constants/theme";
import { profileUrl } from "@/utils/images";

interface CastRowProps {
  cast: TMDBCastMember[];
}

export function CastRow({ cast }: CastRowProps) {
  if (cast.length === 0) return null;

  return (
    <View style={styles.section}>
      <Text style={styles.title}>Cast</Text>
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        contentContainerStyle={styles.scroll}
      >
        {cast.map((member) => {
          const uri = profileUrl(member.profile_path);
          return (
            <View key={member.id} style={styles.item}>
              {uri ? (
                <Image source={{ uri }} style={styles.avatar} contentFit="cover" />
              ) : (
                <View style={[styles.avatar, styles.placeholder]}>
                  <Text style={styles.initials}>
                    {member.name.charAt(0)}
                  </Text>
                </View>
              )}
              <Text style={styles.name} numberOfLines={1}>
                {member.name}
              </Text>
              <Text style={styles.character} numberOfLines={1}>
                {member.character}
              </Text>
            </View>
          );
        })}
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  section: {
    marginBottom: 24,
  },
  title: {
    color: COLORS.text,
    fontSize: 18,
    fontWeight: "700",
    paddingHorizontal: 20,
    marginBottom: 12,
  },
  scroll: {
    paddingHorizontal: 20,
    gap: 16,
  },
  item: {
    width: 80,
    alignItems: "center",
  },
  avatar: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: COLORS.surface,
  },
  placeholder: {
    alignItems: "center",
    justifyContent: "center",
  },
  initials: {
    color: COLORS.textSecondary,
    fontSize: 24,
    fontWeight: "600",
  },
  name: {
    color: COLORS.text,
    fontSize: 12,
    fontWeight: "600",
    marginTop: 8,
    textAlign: "center",
  },
  character: {
    color: COLORS.textMuted,
    fontSize: 11,
    textAlign: "center",
    marginTop: 2,
  },
});
