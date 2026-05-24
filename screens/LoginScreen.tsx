import { useState } from "react";
import {
  ActivityIndicator,
  KeyboardAvoidingView,
  Platform,
  StyleSheet,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from "react-native";
import { useRouter } from "expo-router";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { LinearGradient } from "expo-linear-gradient";
import { Ionicons } from "@expo/vector-icons";
import * as AppleAuthentication from "expo-apple-authentication";
import Animated, { FadeInDown } from "react-native-reanimated";
import { COLORS } from "@/constants/theme";
import { useAuthStore } from "@/store/authStore";

export function LoginScreen() {
  const insets = useSafeAreaInsets();
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [isSignUp, setIsSignUp] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const {
    signInWithEmail,
    signUpWithEmail,
    signInWithApple,
    signInWithGoogle,
    signInGuest,
    isLoading,
  } = useAuthStore();

  const navigateAfterAuth = () => {
    const currentUser = useAuthStore.getState().user;
    if (currentUser?.onboardingComplete) {
      router.replace("/(tabs)");
    } else {
      router.replace("/onboarding");
    }
  };

  const handleEmail = async () => {
    setError(null);
    try {
      if (isSignUp) {
        await signUpWithEmail(email.trim(), password);
      } else {
        await signInWithEmail(email.trim(), password);
      }
      navigateAfterAuth();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Authentication failed");
    }
  };

  const handleApple = async () => {
    try {
      await signInWithApple();
      navigateAfterAuth();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Apple Sign In failed");
    }
  };

  return (
    <KeyboardAvoidingView
      style={[styles.container, { paddingTop: insets.top + 40 }]}
      behavior={Platform.OS === "ios" ? "padding" : undefined}
    >
      <Animated.View entering={FadeInDown.duration(600)} style={styles.header}>
        <Text style={styles.logo}>Flick</Text>
        <Text style={styles.tagline}>
          Swipe. Discover. Watch.
        </Text>
      </Animated.View>

      <Animated.View entering={FadeInDown.delay(100).duration(500)} style={styles.form}>
        <TextInput
          style={styles.input}
          placeholder="Email"
          placeholderTextColor={COLORS.textMuted}
          value={email}
          onChangeText={setEmail}
          autoCapitalize="none"
          keyboardType="email-address"
          autoComplete="email"
        />
        <TextInput
          style={styles.input}
          placeholder="Password"
          placeholderTextColor={COLORS.textMuted}
          value={password}
          onChangeText={setPassword}
          secureTextEntry
          autoComplete="password"
        />

        {error ? <Text style={styles.error}>{error}</Text> : null}

        <TouchableOpacity
          onPress={handleEmail}
          disabled={isLoading || !email || !password}
          activeOpacity={0.9}
        >
          <LinearGradient
            colors={[COLORS.accent, "#B20710"]}
            style={styles.primaryBtn}
          >
            {isLoading ? (
              <ActivityIndicator color={COLORS.text} />
            ) : (
              <Text style={styles.primaryBtnText}>
                {isSignUp ? "Create account" : "Sign in"}
              </Text>
            )}
          </LinearGradient>
        </TouchableOpacity>

        <TouchableOpacity onPress={() => setIsSignUp(!isSignUp)}>
          <Text style={styles.switchMode}>
            {isSignUp
              ? "Already have an account? Sign in"
              : "New here? Create account"}
          </Text>
        </TouchableOpacity>
      </Animated.View>

      <View style={styles.divider}>
        <View style={styles.line} />
        <Text style={styles.or}>or</Text>
        <View style={styles.line} />
      </View>

      <View style={styles.social}>
        {Platform.OS === "ios" ? (
          <AppleAuthentication.AppleAuthenticationButton
            buttonType={AppleAuthentication.AppleAuthenticationButtonType.SIGN_IN}
            buttonStyle={AppleAuthentication.AppleAuthenticationButtonStyle.WHITE}
            cornerRadius={14}
            style={styles.appleBtn}
            onPress={handleApple}
          />
        ) : null}

        <TouchableOpacity
          style={styles.socialBtn}
          onPress={async () => {
            await signInWithGoogle();
            navigateAfterAuth();
          }}
        >
          <Ionicons name="logo-google" size={20} color={COLORS.text} />
          <Text style={styles.socialBtnText}>Continue with Google</Text>
        </TouchableOpacity>

        <TouchableOpacity
          style={styles.guestBtn}
          onPress={() => {
            signInGuest();
            navigateAfterAuth();
          }}
        >
          <Text style={styles.guestText}>Continue as Guest</Text>
        </TouchableOpacity>
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: COLORS.background,
    paddingHorizontal: 24,
    paddingBottom: 40,
  },
  header: {
    marginBottom: 40,
  },
  logo: {
    color: COLORS.text,
    fontSize: 48,
    fontWeight: "900",
    letterSpacing: -2,
  },
  tagline: {
    color: COLORS.textSecondary,
    fontSize: 18,
    marginTop: 8,
  },
  form: {
    gap: 12,
  },
  input: {
    backgroundColor: COLORS.card,
    borderRadius: 14,
    paddingHorizontal: 18,
    paddingVertical: 16,
    color: COLORS.text,
    fontSize: 16,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  error: {
    color: COLORS.accent,
    fontSize: 14,
  },
  primaryBtn: {
    borderRadius: 14,
    paddingVertical: 16,
    alignItems: "center",
    marginTop: 8,
  },
  primaryBtnText: {
    color: COLORS.text,
    fontSize: 17,
    fontWeight: "700",
  },
  switchMode: {
    color: COLORS.textSecondary,
    textAlign: "center",
    marginTop: 16,
    fontSize: 14,
  },
  divider: {
    flexDirection: "row",
    alignItems: "center",
    marginVertical: 28,
    gap: 12,
  },
  line: {
    flex: 1,
    height: 1,
    backgroundColor: COLORS.border,
  },
  or: {
    color: COLORS.textMuted,
    fontSize: 13,
  },
  social: {
    gap: 12,
  },
  appleBtn: {
    width: "100%",
    height: 52,
  },
  socialBtn: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 10,
    backgroundColor: COLORS.card,
    paddingVertical: 16,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: COLORS.border,
  },
  socialBtnText: {
    color: COLORS.text,
    fontSize: 16,
    fontWeight: "600",
  },
  guestBtn: {
    paddingVertical: 16,
    alignItems: "center",
  },
  guestText: {
    color: COLORS.textSecondary,
    fontSize: 15,
    fontWeight: "500",
  },
});
