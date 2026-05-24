import { ScrollView, StyleSheet, Text, TouchableOpacity, View } from "react-native";
import { useRouter } from "expo-router";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { Ionicons } from "@expo/vector-icons";
import { COLORS } from "@/constants/theme";
import { GENRE_KEY_MAP, TMDB_GENRES } from "@/constants/genres";
import { useAuthStore } from "@/store/authStore";
import { useMovieStore } from "@/store/movieStore";
import { getTopGenres } from "@/utils/recommendation";
import { GlassView } from "@/components/ui/GlassView";

export function ProfileScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const user = useAuthStore((s) => s.user);
  const signOut = useAuthStore((s) => s.signOut);
  const genrePreferences = useMovieStore((s) => s.genrePreferences);
  const swipeHistory = useMovieStore((s) => s.swipeHistory);
  const favorites = useMovieStore((s) => s.favorites);
  const interested = useMovieStore((s) => s.interested);

  const topGenres = getTopGenres(genrePreferences, 6);

  const genreName = (key: string) => {
    const found = TMDB_GENRES.find((g) => GENRE_KEY_MAP[g.id] === key);
    return found?.name ?? key.replace(/_/g, " ");
  };

  return (
    <ScrollView
      style={[styles.container, { paddingTop: insets.top }]}
      contentContainerStyle={styles.content}
    >
      <View style={styles.header}>
        <View style={styles.avatar}>
          <Ionicons name="person" size={36} color={COLORS.textSecondary} />
        </View>
        <Text style={styles.name}>{user?.displayName ?? "Guest"}</Text>
        <Text style={styles.email}>{user?.email ?? "Not signed in"}</Text>
      </View>

      <View style={styles.statsRow}>
        <StatCard label="Swipes" value={swipeHistory.length} />
        <StatCard label="Want to watch" value={interested.length} />
        <StatCard label="Favorites" value={favorites.length} />
      </View>

      <GlassView style={styles.section}>
        <Text style={styles.sectionTitle}>Your taste profile</Text>
        {topGenres.length === 0 ? (
          <Text style={styles.empty}>
            Start swiping to build your taste profile
          </Text>
        ) : (
          topGenres.map(({ key, score }) => (
            <View key={key} style={styles.genreRow}>
              <Text style={styles.genreName}>{genreName(key)}</Text>
              <View style={styles.barTrack}>
                <View
                  style={[
                    styles.barFill,
                    {
                      width: `${Math.min(Math.max((score + 10) * 5, 8), 100)}%`,
                      backgroundColor:
                        score >= 0 ? COLORS.accent : COLORS.textMuted,
                    },
                  ]}
                />
              </View>
              <Text style={styles.score}>{score > 0 ? `+${score}` : score}</Text>
            </View>
          ))
        )}
      </GlassView>

      <TouchableOpacity
        style={styles.signOut}
        onPress={async () => {
          await signOut();
          router.replace("/(auth)/login");
        }}
      >
        <Ionicons name="log-out-outline" size={20} color={COLORS.accent} />
        <Text style={styles.signOutText}>Sign out</Text>
      </TouchableOpacity>
    </ScrollView>
  );
}

function StatCard({ label, value }: { label: string; value: number }) {
  return (
    <View style={styles.statCard}>
      <Text style={styles.statValue}>{value}</Text>
      <Text style={styles.statLabel}>{label}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  content: {
    padding: 24,
    paddingBottom: 120,
  },
  header: {
    alignItems: "center",
    marginBottom: 28,
  },
  avatar: {
    width: 88,
    height: 88,
    borderRadius: 44,
    backgroundColor: COLORS.surface,
    alignItems: "center",
    justifyContent: "center",
    marginBottom: 12,
    borderWidth: 2,
    borderColor: COLORS.border,
  },
  name: {
    color: COLORS.text,
    fontSize: 24,
    fontWeight: "800",
  },
  email: {
    color: COLORS.textSecondary,
    fontSize: 14,
    marginTop: 4,
  },
  statsRow: {
    flexDirection: "row",
    gap: 12,
    marginBottom: 24,
  },
  statCard: {
    flex: 1,
    backgroundColor: COLORS.card,
    borderRadius: 16,
    padding: 16,
    alignItems: "center",
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  statValue: {
    color: COLORS.text,
    fontSize: 24,
    fontWeight: "800",
  },
  statLabel: {
    color: COLORS.textSecondary,
    fontSize: 11,
    marginTop: 4,
    textAlign: "center",
  },
  section: {
    padding: 20,
    marginBottom: 24,
  },
  sectionTitle: {
    color: COLORS.text,
    fontSize: 18,
    fontWeight: "700",
    marginBottom: 16,
  },
  empty: {
    color: COLORS.textSecondary,
    fontSize: 14,
  },
  genreRow: {
    flexDirection: "row",
    alignItems: "center",
    marginBottom: 12,
    gap: 10,
  },
  genreName: {
    color: COLORS.text,
    fontSize: 13,
    width: 90,
    fontWeight: "500",
  },
  barTrack: {
    flex: 1,
    height: 6,
    backgroundColor: COLORS.surface,
    borderRadius: 3,
    overflow: "hidden",
  },
  barFill: {
    height: "100%",
    borderRadius: 3,
  },
  score: {
    color: COLORS.textSecondary,
    fontSize: 12,
    width: 32,
    textAlign: "right",
  },
  signOut: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 8,
    padding: 16,
  },
  signOutText: {
    color: COLORS.accent,
    fontSize: 16,
    fontWeight: "600",
  },
});
