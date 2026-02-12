"use client";

import {
  createContext,
  type ReactNode,
  useCallback,
  useContext,
  useState,
} from "react";
import type { BottomBarDisplayMode } from "@/lib/types/preferences";

interface BottomBarDisplayModeContextValue {
  mode: BottomBarDisplayMode;
  setMode: (mode: BottomBarDisplayMode) => void;
}

const BottomBarDisplayModeContext =
  createContext<BottomBarDisplayModeContextValue>({
    mode: "text_and_icons",
    setMode: () => {},
  });

interface BottomBarDisplayModeProviderProps {
  children: ReactNode;
  initialMode: BottomBarDisplayMode;
}

export function BottomBarDisplayModeProvider({
  children,
  initialMode,
}: BottomBarDisplayModeProviderProps) {
  const [mode, setModeState] = useState(initialMode);

  const setMode = useCallback((newMode: BottomBarDisplayMode) => {
    setModeState(newMode);
  }, []);

  return (
    <BottomBarDisplayModeContext.Provider value={{ mode, setMode }}>
      {children}
    </BottomBarDisplayModeContext.Provider>
  );
}

export function useBottomBarDisplayMode(): BottomBarDisplayMode {
  return useContext(BottomBarDisplayModeContext).mode;
}

export function useSetBottomBarDisplayMode(): (
  mode: BottomBarDisplayMode,
) => void {
  return useContext(BottomBarDisplayModeContext).setMode;
}
