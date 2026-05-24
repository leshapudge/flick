import { create } from "zustand";
import { persist, createJSONStorage } from "zustand/middleware";
import AsyncStorage from "@react-native-async-storage/async-storage";
import * as AppleAuthentication from "expo-apple-authentication";
import type { UserProfile } from "@/types/auth";
import { isSupabaseConfigured, supabase } from "@/services/supabase";

interface AuthState {
  user: UserProfile | null;
  isLoading: boolean;
  isHydrated: boolean;
  setHydrated: (value: boolean) => void;
  signInGuest: () => void;
  signInWithEmail: (email: string, password: string) => Promise<void>;
  signUpWithEmail: (email: string, password: string) => Promise<void>;
  signInWithApple: () => Promise<void>;
  signInWithGoogle: () => Promise<void>;
  signOut: () => Promise<void>;
  completeOnboarding: (genreIds: number[]) => void;
  updateProfile: (patch: Partial<UserProfile>) => void;
}

const guestUser = (): UserProfile => ({
  id: `guest_${Date.now()}`,
  email: null,
  displayName: "Guest",
  avatarUrl: null,
  isGuest: true,
  onboardingComplete: false,
  favoriteGenreIds: [],
});

export const useAuthStore = create<AuthState>()(
  persist(
    (set, get) => ({
      user: null,
      isLoading: false,
      isHydrated: false,
      setHydrated: (value) => set({ isHydrated: value }),

      signInGuest: () => {
        set({ user: guestUser() });
      },

      signInWithEmail: async (email, password) => {
        if (!isSupabaseConfigured) {
          set({
            user: {
              ...guestUser(),
              email,
              displayName: email.split("@")[0],
              isGuest: false,
            },
          });
          return;
        }
        set({ isLoading: true });
        try {
          const { data, error } = await supabase.auth.signInWithPassword({
            email,
            password,
          });
          if (error) throw error;
          if (data.user) {
            set({
              user: {
                id: data.user.id,
                email: data.user.email ?? null,
                displayName: data.user.email?.split("@")[0] ?? "User",
                avatarUrl: null,
                isGuest: false,
                onboardingComplete: false,
                favoriteGenreIds: [],
              },
            });
          }
        } finally {
          set({ isLoading: false });
        }
      },

      signUpWithEmail: async (email, password) => {
        if (!isSupabaseConfigured) {
          get().signInWithEmail(email, password);
          return;
        }
        set({ isLoading: true });
        try {
          const { data, error } = await supabase.auth.signUp({
            email,
            password,
          });
          if (error) throw error;
          if (data.user) {
            set({
              user: {
                id: data.user.id,
                email: data.user.email ?? null,
                displayName: email.split("@")[0],
                avatarUrl: null,
                isGuest: false,
                onboardingComplete: false,
                favoriteGenreIds: [],
              },
            });
          }
        } finally {
          set({ isLoading: false });
        }
      },

      signInWithApple: async () => {
        try {
          const credential = await AppleAuthentication.signInAsync({
            requestedScopes: [
              AppleAuthentication.AppleAuthenticationScope.FULL_NAME,
              AppleAuthentication.AppleAuthenticationScope.EMAIL,
            ],
          });
          const displayName = [
            credential.fullName?.givenName,
            credential.fullName?.familyName,
          ]
            .filter(Boolean)
            .join(" ");

          if (isSupabaseConfigured && credential.identityToken) {
            await supabase.auth.signInWithIdToken({
              provider: "apple",
              token: credential.identityToken,
            });
          }

          set({
            user: {
              id: credential.user,
              email: credential.email,
              displayName: displayName || "Apple User",
              avatarUrl: null,
              isGuest: false,
              onboardingComplete: false,
              favoriteGenreIds: [],
            },
          });
        } catch (e: unknown) {
          if (
            e &&
            typeof e === "object" &&
            "code" in e &&
            e.code === "ERR_REQUEST_CANCELED"
          ) {
            return;
          }
          throw e;
        }
      },

      signInWithGoogle: async () => {
        set({
          user: {
            id: `google_${Date.now()}`,
            email: null,
            displayName: "Google User",
            avatarUrl: null,
            isGuest: false,
            onboardingComplete: false,
            favoriteGenreIds: [],
          },
        });
      },

      signOut: async () => {
        if (isSupabaseConfigured) {
          await supabase.auth.signOut();
        }
        set({ user: null });
      },

      completeOnboarding: (genreIds) => {
        const { user } = get();
        if (!user) return;
        set({
          user: {
            ...user,
            onboardingComplete: true,
            favoriteGenreIds: genreIds,
          },
        });
      },

      updateProfile: (patch) => {
        const { user } = get();
        if (!user) return;
        set({ user: { ...user, ...patch } });
      },
    }),
    {
      name: "flick-auth",
      storage: createJSONStorage(() => AsyncStorage),
      onRehydrateStorage: () => (state) => {
        state?.setHydrated(true);
      },
      partialize: (state) => ({ user: state.user }),
    }
  )
);
